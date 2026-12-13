"""Contrôle le pack Godot et produit une archive Windows sans fichiers de travail."""
import argparse
import hashlib
from pathlib import Path
import re
import subprocess
import tempfile
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
OUT = ROOT / "builds/windows"
NOTICES = [
    "assets/fonts/bricolage_grotesque_OFL.txt",
    "assets/fonts/inter_OFL.txt",
    "assets/fonts/jetbrainsmono_OFL.txt",
    "assets/ui/icons/Lucide_LICENSE.txt",
]
SENSITIVE = re.compile(
    rb"-----BEGIN [A-Z ]*PRIVATE KEY-----|github_pat_[A-Za-z0-9_]{20,}|gh[pousr]_[A-Za-z0-9]{30,}"
)


def check_pack(path):
    with ZipFile(path) as pack:
        if "project.binary" not in pack.namelist():
            raise ValueError("project.binary absent")
        for name in pack.namelist():
            parts = name.lower().split("/")
            if ("tests" in parts or ".git" in parts or parts[-1].startswith(".env")
                    or name.lower().endswith((".key", ".pem", ".pfx", ".p12", ".keystore"))
                    or "export_credentials" in name.lower()):
                raise ValueError(f"Fichier interdit dans le pack {name}")
            if SENSITIVE.search(pack.read(name)):
                raise ValueError(f"Secret potentiel dans {name}")
        print(len(pack.namelist()), "entrées vérifiées")


def package(exe, archive):
    with exe.open("rb") as binary:
        if exe.stat().st_size < 6 or binary.read(2) != b"MZ":
            raise ValueError("Exécutable Windows invalide")
        binary.seek(-4, 2)
        if binary.read() != b"GDPC":
            raise ValueError("Pack Godot intégré absent")
    with ZipFile(archive, "w", ZIP_DEFLATED) as output:
        output.write(exe, "VibeValley.exe")
        for notice in NOTICES:
            output.write(GAME / notice, "licences/" + Path(notice).name)
    with ZipFile(archive) as check:
        if check.testzip() is not None:
            raise ValueError("Archive illisible")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default="godot4")
    parser.add_argument("--audit-only", action="store_true")
    args = parser.parse_args()
    command = [args.godot, "--headless", "--path", str(GAME)]
    version = subprocess.check_output([args.godot, "--version"], text=True).strip()
    if not version.startswith("4.7.2."):
        raise ValueError("Godot 4.7.2 requis")
    OUT.mkdir(exist_ok=True, parents=True)
    subprocess.run(command + ["--editor", "--import"], check=True)
    with tempfile.TemporaryDirectory(dir=OUT) as directory:
        folder = Path(directory)
        pack = folder / "audit.zip"
        subprocess.run(command + ["--export-pack", "Windows Desktop", str(pack)], check=True)
        check_pack(pack)
        if args.audit_only:
            return
        exe = folder / "VibeValley.exe"
        subprocess.run(command + ["--export-release", "Windows Desktop", str(exe)], check=True)
        archive = folder / "VibeValley-Windows.zip"
        package(exe, archive)
        checksum = hashlib.sha256(archive.read_bytes()).hexdigest()
        archive.replace(OUT / archive.name)
        print(OUT / archive.name, "SHA-256", checksum)


if __name__ == "__main__":
    main()

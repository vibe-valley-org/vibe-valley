"""Contrôle le pack Godot et produit une archive Windows sans fichiers de travail."""
import argparse
import hashlib
from pathlib import Path
import re
import struct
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


def check_entry(name, content):
    parts = name.lower().split("/")
    if ("tests" in parts or ".git" in parts or parts[-1].startswith(".env")
            or name.lower().endswith((".key", ".pem", ".pfx", ".p12", ".keystore"))
            or "export_credentials" in name.lower()):
        raise ValueError(f"Fichier interdit dans le pack {name}")
    if SENSITIVE.search(content):
        raise ValueError(f"Secret potentiel dans {name}")


def check_pack(path):
    with ZipFile(path) as pack:
        if "project.binary" not in pack.namelist():
            raise ValueError("project.binary absent")
        for name in pack.namelist():
            check_entry(name, pack.read(name))
        print(len(pack.namelist()), "entrées vérifiées")


def check_embedded_pack(exe):
    """Audite le PCK v4 relatif et non chiffré du preset Godot 4.7.2."""
    with exe.open("rb") as binary:
        exe_size = binary.seek(0, 2)
        binary.seek(0)
        if exe_size < 124 or binary.read(2) != b"MZ":
            raise ValueError("Exécutable Windows invalide")
        binary.seek(-12, 2)
        pack_size, magic = struct.unpack("<Q4s", binary.read(12))
        if magic != b"GDPC" or not 112 <= pack_size <= exe_size - 14:
            raise ValueError("Pack Godot intégré absent")
        binary.seek(-12 - pack_size, 2)
        pack = binary.read(pack_size)

    magic, version, major, minor, patch, flags, base, directory = struct.unpack_from(
        "<4s5I2Q", pack
    )
    if (magic, version, major, minor, patch, flags) != (b"GDPC", 4, 4, 7, 2, 2):
        raise ValueError("Format du pack embarqué non pris en charge")
    if not 112 <= base <= directory <= pack_size - 4:
        raise ValueError("Répertoire du pack embarqué invalide")
    count, = struct.unpack_from("<I", pack, directory)
    position = directory + 4
    seen = set()
    for _ in range(count):
        if position + 4 > pack_size:
            raise ValueError("Répertoire du pack embarqué tronqué")
        name_length, = struct.unpack_from("<I", pack, position)
        position += 4
        if not name_length or position + name_length + 36 > pack_size:
            raise ValueError("Entrée du pack embarqué tronquée")
        name = pack[position:position + name_length].rstrip(b"\0").decode("utf-8")
        position += name_length
        offset, size, digest, entry_flags = struct.unpack_from("<QQ16sI", pack, position)
        position += 36
        start = base + offset
        if not name or name in seen or entry_flags or start + size > directory:
            raise ValueError(f"Entrée invalide dans le pack embarqué : {name}")
        payload = pack[start:start + size]
        if hashlib.md5(payload, usedforsecurity=False).digest() != digest:
            raise ValueError(f"Entrée corrompue dans le pack embarqué : {name}")
        check_entry(name, payload)
        seen.add(name)
    if "project.binary" not in seen:
        raise ValueError("project.binary absent du pack embarqué")
    print(len(seen), "entrées embarquées vérifiées")


def package(exe, archive):
    check_embedded_pack(exe)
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

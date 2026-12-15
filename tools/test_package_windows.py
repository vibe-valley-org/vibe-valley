import tempfile
import unittest
import hashlib
import struct
from pathlib import Path
from zipfile import ZipFile

from package_windows import check_pack, package


def write_fixture(exe, entries):
    data = b""
    directory = struct.pack("<I", len(entries))
    for name, payload in entries:
        field = name.encode("utf-8") + b"\0"
        field += b"\0" * (-len(field) % 4)
        directory += struct.pack("<I", len(field)) + field
        directory += struct.pack("<QQ16sI", len(data), len(payload),
                                 hashlib.md5(payload, usedforsecurity=False).digest(), 0)
        data += payload
    header = struct.pack("<4s5I2Q", b"GDPC", 4, 4, 7, 2, 2, 112, 112 + len(data))
    pack = header.ljust(112, b"\0") + data + directory
    exe.write_bytes(b"MZ" + pack + struct.pack("<Q4s", len(pack), b"GDPC"))


class WindowsPackageTests(unittest.TestCase):
    def test_bad_pack(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "pack.zip"
            for name, content in [("tests/a.gdc", b""), ("a/.env", b""),
                                  ("a.dat", b"-----BEGIN PRIVATE KEY-----")]:
                with ZipFile(path, "w") as archive:
                    archive.writestr("project.binary", b"")
                    archive.writestr(name, content)
                with self.assertRaises(ValueError):
                    check_pack(path)

    def test_archive(self):
        with tempfile.TemporaryDirectory() as folder:
            exe = Path(folder) / "VibeValley.exe"
            output = Path(folder) / "run.zip"
            exe.write_bytes(b"MZ")
            with self.assertRaises(ValueError):
                package(exe, output)
            exe.write_bytes(b"MZfixtureGDPC")
            with self.assertRaises(ValueError):
                package(exe, output)
            write_fixture(exe, [("project.binary", b"project")])
            package(exe, output)
            with ZipFile(output) as archive:
                self.assertEqual(len(archive.namelist()), 5)
                self.assertIn("VibeValley.exe", archive.namelist())
                self.assertEqual(len([s for s in archive.namelist() if s.startswith("licences/")]), 4)

    def test_bad_embedded_pack_blocks_zip(self):
        with tempfile.TemporaryDirectory() as folder:
            exe = Path(folder) / "VibeValley.exe"
            output = Path(folder) / "run.zip"
            for name, payload in [("tests/fixture.gdc", b""), ("a.dat", b"-----BEGIN PRIVATE KEY-----")]:
                with self.subTest(name=name):
                    write_fixture(exe, [("project.binary", b"project"), (name, payload)])
                    with self.assertRaises(ValueError):
                        package(exe, output)
                    self.assertFalse(output.exists())


if __name__ == "__main__":
    unittest.main()

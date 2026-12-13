import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

from package_windows import check_pack, package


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
            package(exe, output)
            with ZipFile(output) as archive:
                self.assertEqual(len(archive.namelist()), 5)
                self.assertIn("VibeValley.exe", archive.namelist())
                self.assertEqual(len([s for s in archive.namelist() if s.startswith("licences/")]), 4)


if __name__ == "__main__":
    unittest.main()

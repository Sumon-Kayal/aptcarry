# SPDX-License-Identifier: GPL-3.0-or-later
import base64
import io
import os
import stat
import subprocess
import tarfile
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GENERATOR = ROOT / "src/console/share/aptcarry-gen.py"


class InstallerGenerationTests(unittest.TestCase):
    def run_generator(self, root, *extra):
        work = root / "installer" / "files"
        work.mkdir(parents=True, exist_ok=True)
        packages = root / "installer" / "packages"
        packages.mkdir(parents=True, exist_ok=True)
        (packages / "selected.list").write_text("vim\n", encoding="utf-8")
        debs = root / "installer" / "debs" / "files"
        debs.mkdir(parents=True, exist_ok=True)
        (debs / "local-package.deb").write_bytes(b"deb fixture")
        parent_debs = root / "debs" / "files"
        parent_debs.mkdir(parents=True, exist_ok=True)
        (parent_debs / "legacy-package.deb").write_bytes(b"legacy deb fixture")
        parent_files = root / "files" / "data"
        parent_files.mkdir(parents=True, exist_ok=True)
        (parent_files / "custom-file.tar.gz").write_bytes(b"custom file fixture")
        parent_scripts = root / "scripts" / "files"
        parent_scripts.mkdir(parents=True, exist_ok=True)
        (parent_scripts / "legacy-setup.sh").write_text("#!/bin/sh\necho legacy\n", encoding="utf-8")
        scripts = root / "installer" / "scripts" / "files"
        scripts.mkdir(parents=True, exist_ok=True)
        (scripts / "setup.sh").write_text("#!/bin/sh\necho reviewed\n", encoding="utf-8")
        output = root / "out"
        result = subprocess.run(
            ["python3", str(GENERATOR), "--pack", "--appname", "Test migration",
             "--outname", "test.run", "--outpath", str(output), "--basepath", str(work), *extra],
            text=True, capture_output=True, check=False,
        )
        return result, output / "test.run"

    def test_builds_executable_bundle_with_backup_payload(self):
        with tempfile.TemporaryDirectory() as directory:
            result, output = self.run_generator(Path(directory))
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertTrue(os.access(output, os.X_OK))
            self.assertEqual(stat.S_IMODE(output.stat().st_mode), 0o700)
            syntax = subprocess.run(
                ["sh", "-n", str(output)], text=True, capture_output=True, check=False
            )
            self.assertEqual(syntax.returncode, 0, syntax.stderr)
            content = output.read_text(encoding="utf-8")
            self.assertIn("set -- --restore-all --redist --scripted --basepath", content)
            self.assertIn('aptcarry "$@" || status=$?', content)
            self.assertIn("--allow-scripts", content)
            payload_line = next(
                int(line.split("=", 1)[1]) for line in content.splitlines()
                if line.startswith("PAYLOAD_LINE=")
            )
            encoded = "".join(content.splitlines()[payload_line - 1:])
            archive_bytes = base64.b64decode(encoded)
            with tarfile.open(fileobj=io.BytesIO(archive_bytes), mode="r:gz") as archive:
                names = archive.getnames()
            self.assertIn("packages/selected.list", names)
            self.assertIn("debs/files/local-package.deb", names)
            self.assertIn("debs/files/legacy-package.deb", names)
            self.assertIn("files/data/custom-file.tar.gz", names)
            self.assertFalse(any(name == "cache" or name.startswith("cache/") for name in names))
            self.assertFalse(any(name == "users" or name.startswith("users/") for name in names))
            self.assertFalse(any(name == "groups" or name.startswith("groups/") for name in names))
            self.assertIn("scripts/files/setup.sh", names)
            self.assertIn("scripts/files/legacy-setup.sh", names)
            self.assertIn("aptcarry-installer.json", names)

    def test_can_exclude_post_restore_scripts(self):
        with tempfile.TemporaryDirectory() as directory:
            result, output = self.run_generator(Path(directory), "--exclude-scripts")
            self.assertEqual(result.returncode, 0, result.stderr)
            content = output.read_text(encoding="utf-8")
            payload_line = next(
                int(line.split("=", 1)[1]) for line in content.splitlines()
                if line.startswith("PAYLOAD_LINE=")
            )
            archive_bytes = base64.b64decode("".join(content.splitlines()[payload_line - 1:]))
            with tarfile.open(fileobj=io.BytesIO(archive_bytes), mode="r:gz") as archive:
                names = archive.getnames()
            self.assertFalse(any(name == "scripts" or name.startswith("scripts/") for name in names))

    def test_rejects_output_path_traversal(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            work = root / "installer" / "files"
            work.mkdir(parents=True)
            (root / "installer" / "packages").mkdir()
            result = subprocess.run(
                ["python3", str(GENERATOR), "--pack", "--outname", "../escape.run",
                 "--outpath", str(root), "--basepath", str(work)],
                text=True, capture_output=True, check=False,
            )
            self.assertNotEqual(result.returncode, 0)
            self.assertFalse((root.parent / "escape.run").exists())

    def test_rejects_symlinks_in_installer_payload(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            work = root / "installer" / "files"
            work.mkdir(parents=True)
            packages = root / "installer" / "packages"
            packages.mkdir()
            (packages / "unsafe-link").symlink_to("/etc/passwd")
            result, output = self.run_generator(root)
            self.assertNotEqual(result.returncode, 0)
            self.assertFalse(output.exists())


if __name__ == "__main__":
    unittest.main()

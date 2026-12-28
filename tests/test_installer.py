# SPDX-License-Identifier: GPL-3.0-or-later
"""Non-destructive installer target selection fixtures."""
import subprocess
import tempfile
import unittest
from pathlib import Path

SELECTOR = Path(__file__).resolve().parents[1] / "packaging/appimage/select-target.sh"


class InstallerTargetTests(unittest.TestCase):
    def test_matching_linux_targets(self):
        cases = {
            "ID=ubuntu\nVERSION_ID=24.04\n": "noble",
            "ID=ubuntu\nVERSION_CODENAME=resolute\n": "resolute",
            "ID=debian\nVERSION_ID=13\n": "trixie",
            'ID=linuxmint\nID_LIKE="ubuntu debian"\nUBUNTU_CODENAME=noble\n': "noble",
            'ID=linuxmint\nID_LIKE=debian\nVERSION_ID=7\n': "trixie",
            "ID=arch\n": "arch",
            "ID=endeavouros\nID_LIKE=arch\n": "arch",
            "ID=fedora\nVERSION_ID=45\n": "fedora",
        }
        for metadata, expected in cases.items():
            with self.subTest(metadata=metadata), tempfile.TemporaryDirectory() as directory:
                fixture = Path(directory) / "os-release"
                fixture.write_text(metadata, encoding="utf-8")
                result = subprocess.run(["sh", str(SELECTOR), str(fixture)],
                                        capture_output=True, text=True, check=True)
                self.assertEqual(result.stdout.strip(), expected)

    def test_reject_unmatched_linux_targets(self):
        for metadata in ("ID=fedora\nVERSION_ID=44\n", "ID=debian\nVERSION_ID=12\n",
                         "ID=opensuse\nID_LIKE=suse\n", "ID=rocky\nID_LIKE=rhel\n"):
            with self.subTest(metadata=metadata), tempfile.TemporaryDirectory() as directory:
                fixture = Path(directory) / "os-release"
                fixture.write_text(metadata, encoding="utf-8")
                result = subprocess.run(["sh", str(SELECTOR), str(fixture)],
                                        capture_output=True, text=True, check=False)
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(result.stdout.strip(), "")

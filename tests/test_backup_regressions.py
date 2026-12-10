# SPDX-License-Identifier: GPL-3.0-or-later
import importlib.util
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
HELPER = ROOT / "src/console/share/aptcarry-archives.py"
SPEC = importlib.util.spec_from_file_location("archives", HELPER)
archives = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(archives)


class HomeGenerationTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name).resolve()
        self.active = self.root / "files"
        self.staged = self.root / ".home-generation-test"
        self.active.mkdir(mode=0o700)
        self.staged.mkdir(mode=0o700)
        (self.active / "alice").mkdir(mode=0o700)
        (self.active / "alice/data.tar.gz").write_bytes(b"old alice")
        (self.active / "bob").mkdir(mode=0o700)
        (self.active / "bob/data.tar.gz").write_bytes(b"old bob")
        (self.staged / "alice").mkdir(mode=0o700)
        (self.staged / "alice/data.tar.gz").write_bytes(b"new alice")

    def test_publish_selected_generation_keeps_previous(self):
        archives.publish_home_generation(self.staged, self.active)
        self.assertEqual((self.active / "alice/data.tar.gz").read_bytes(), b"new alice")
        self.assertFalse((self.active / "bob").exists())
        self.assertEqual((self.staged / "alice/data.tar.gz").read_bytes(), b"old alice")
        self.assertEqual((self.staged / "bob/data.tar.gz").read_bytes(), b"old bob")

    def test_failed_sync_keeps_active_generation(self):
        with patch.object(archives.os, "fsync", side_effect=OSError("simulated disk error")):
            with self.assertRaises(OSError):
                archives.publish_home_generation(self.staged, self.active)
        self.assertEqual((self.active / "alice/data.tar.gz").read_bytes(), b"old alice")
        self.assertTrue((self.active / "bob/data.tar.gz").exists())
        self.assertEqual((self.staged / "alice/data.tar.gz").read_bytes(), b"new alice")

    def test_invalid_staging_symlink_refused(self):
        self.staged.rename(self.root / "real-stage")
        self.staged.symlink_to(self.root / "real-stage", target_is_directory=True)
        with self.assertRaises(ValueError):
            archives.publish_home_generation(self.staged, self.active)
        self.assertTrue((self.active / "bob/data.tar.gz").exists())

    def test_unrelated_target_refused(self):
        with self.assertRaises(ValueError):
            archives.publish_home_generation(self.staged, self.root / "other")


class RestoreCategoryTests(unittest.TestCase):
    def test_category_guards(self):
        source = (ROOT / "src/console/Console/AptCarryConsole.vala").read_text()
        for method, kind in (("restore_fonts", "FONTS"), ("restore_dconf_settings", "DCONF")):
            with self.subTest(method=method):
                body = source.split("public bool " + method + "(){", 1)[1].split("public bool ", 1)[0]
                self.assertIn("check_backup_dir_exists(BackupType." + kind + ")", body)
        self.assertRegex(source, r'case BackupType\.DCONF:\s*backup_path = path_combine\(basepath, "dconf"\);\s*break;')


@unittest.skipUnless(shutil.which("valac"), "Vala compiler required")
class OperationLogTests(unittest.TestCase):
    def test_bounded_log_keeps_final_status(self):
        logger = ROOT / "src/console/Utility/Console/TeeJee.Logging.vala"
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            harness = root / "harness.vala"
            harness.write_text("""
namespace TeeJee.Misc {
    public string timestamp(bool local = false) { return "test"; }
}
int main(string[] args) {
    TeeJee.Logging.enable_logging(args[1]);
    for (int i = 0; i < 100; i++) {
        TeeJee.Logging.log_to_file(string.nfill(40000, 'x'));
    }
    TeeJee.Logging.finish_operation_log(false);
    return 0;
}
""")
            binary = root / "log-test"
            subprocess.run(["valac", "--pkg", "gio-2.0", "--pkg", "posix",
                            "-X", '-DGETTEXT_PACKAGE="aptcarry"', "-o", str(binary),
                            str(harness), str(logger)], check=True, cwd=root,
                           capture_output=True, text=True)
            logs = root / "logs"
            subprocess.run([str(binary), str(logs)], check=True)
            files = list(logs.glob("*.log"))
            self.assertEqual(len(files), 1)
            data = files[0].read_bytes()
            self.assertLessEqual(len(data), 2 * 1024 * 1024)
            self.assertEqual(data.count(b"Operation log size limit reached"), 1)
            self.assertTrue(data.rstrip().endswith(b"ERROR Operation returned failure"))


class NonPackageMigrationTests(unittest.TestCase):
    def setUp(self):
        self.cli = (ROOT / "src/console/Console/AptCarryConsole.vala").read_text()

    def test_offline_restore_guard(self):
        body = self.cli.split("public bool restore_all(){", 1)[1].split("public bool ", 1)[0]
        self.assertRegex(body, r'if \(!skip_packages \|\| \(!skip_repos && dir_exists\(path_combine\(basepath, "repos"\)\)\)\)\{\s*check_network_connection\(\);')

    def test_data_only_disables_package_categories(self):
        body = self.cli.split("if (data_only){", 1)[1].split("operation_command = command;", 1)[0]
        for category in ("repos", "cache", "packages", "scripts"):
            self.assertIn("skip_" + category + " = true;", body)

    def test_restore_script_preserves_scope(self):
        body = self.cli.split("public void copy_restore_script(){", 1)[1].split("public void ", 1)[0]
        for category in ("repos", "cache", "packages", "users", "groups", "home", "mounts", "icons", "themes", "fonts", "dconf", "cron", "files"):
            self.assertIn('if (skip_' + category + '){ s += " --skip-' + category + '"; }', body)
        self.assertIn('Shell.quote(userlist)', body)
        self.assertIn(' --skip-scripts', body)

    def test_encrypted_home_never_installs_packages(self):
        source = (ROOT / "src/console/Console/UserHomeDataManager.vala").read_text()
        self.assertNotIn("PackageManager.install_package", source)

    def test_theme_archive_formats(self):
        source = (ROOT / "src/console/Console/ThemeManager.vala").read_text()
        body = source.split("public void add_archived_themes_from_path", 1)[1].split("private void ", 1)[0]
        self.assertIn('has_suffix(".tar.gz")', body)
        self.assertIn('has_suffix(".tar.xz")', body)

    def test_font_backup_propagates_failure(self):
        source = (ROOT / "src/console/Console/FontManager.vala").read_text()
        body = source.split("public bool backup_fonts(){", 1)[1].split("public bool ", 1)[0]
        self.assertIn("bool status = backup_fonts_from_path(system_path);", body)
        self.assertIn("return status;", body)

# SPDX-License-Identifier: GPL-3.0-or-later
import importlib.util
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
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
        with patch.object(archives.os, "fsync", side_effect=OSError("simulated disk error")), \
                self.assertRaises(OSError):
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


class LinuxGuiCompatibilityTests(unittest.TestCase):
    def test_family_classifier_matches_in_both_frontends(self):
        paths = [ROOT / "src/console/Console/LinuxDistro.vala",
                 ROOT / "src/gtk/Utility/Console/LinuxDistro.vala"]
        def classifier(path):
            return path.read_text().split("public static string classify_family", 1)[1].split("public bool has_package_backend", 1)[0].strip()
        self.assertEqual(classifier(paths[0]), classifier(paths[1]))
        if shutil.which("valac") is None:
            self.skipTest("Vala compiler unavailable")
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "family.vala"
            exe = Path(tmp) / "family"
            src.write_text("public static string classify_family" + classifier(paths[0]) + """\nint main() {
    assert(classify_family("linuxmint", "ubuntu debian") == "debian");
    assert(classify_family("ubuntu", "debian") == "debian");
    assert(classify_family("debian", "") == "debian");
    assert(classify_family("fedora", "") == "unknown");
    assert(classify_family("arch", "") == "unknown");
    assert(classify_family("opensuse-tumbleweed", "suse") == "unknown");
    assert(classify_family("void", "") == "unknown");
    assert(classify_family("alpine", "") == "unknown");
    return 0;
}
""")
            subprocess.run(["valac", "-o", str(exe), str(src)], check=True, cwd=tmp,
                           capture_output=True, text=True)
            subprocess.run([str(exe)], check=True)

    def test_unsupported_repository_and_cache_backends_are_gated(self):
        for path in ("src/console/Console/LinuxDistro.vala", "src/gtk/Utility/Console/LinuxDistro.vala"):
            text = (ROOT / path).read_text()
            for method in ("has_repo_backend", "has_cache_backend"):
                body = text.split("public bool " + method + "(){", 1)[1].split("}", 1)[0]
                self.assertIn('dist_type == "debian"', body)
        cli = (ROOT / "src/console/Console/AptCarryConsole.vala").read_text()
        self.assertIn("!distro.has_repo_backend() && (repo_action", cli)
        self.assertIn("!distro.has_cache_backend() && (cache_action", cli)
        self.assertIn("!skip_cache && distro.has_cache_backend()", cli)

    def test_gui_sidebar_and_selections_respect_capabilities(self):
        window = (ROOT / "src/gtk/Gtk/MainWindow.vala").read_text()
        app = (ROOT / "src/gtk/Gtk/AptCarryGtk.vala").read_text()
        options = (ROOT / "src/gtk/Gtk/SettingsBox.vala").read_text()
        self.assertIn("if (!App.category_available(page_name)){ return; }", window)
        self.assertIn("App.apply_host_capabilities();", app)
        self.assertIn('chk_cache.sensitive = !App.redist && App.category_available("cache")', options)
        self.assertNotIn("chk_scripts.active = (App.mode == Mode.RESTORE)", options)
        self.assertIn("include_scripts = false;", app.split("public void load_settings(){", 1)[1])

    def test_gui_terminal_stays_unprivileged(self):
        terminal = (ROOT / "src/gtk/Gtk/TermBox.vala").read_text()
        window = (ROOT / "src/gtk/Gtk/MainWindow.vala").read_text()
        body = terminal.split("public void start_shell(){", 1)[1].split("public void init_bash", 1)[0]
        self.assertNotIn('"pkexec"', body)
        self.assertIn("Environment.get_home_dir()", body)
        self.assertNotIn('"/root"', body)
        self.assertNotIn('"/tmp/aptcarry-last-status"', terminal)
        self.assertNotIn("exit(1)", window.split("private void on_term_shell_exited(){", 1)[1].split("private void ", 1)[0])


class BackupHardeningRegressionTests(unittest.TestCase):
    def test_selection_parser_preserves_names_and_rejects_empty_files(self):
        source = (ROOT / "src/console/Console/BackupManager.vala").read_text()
        body = source.split("public bool read_selections(){", 1)[1].split("public virtual bool update_permissions", 1)[0]
        self.assertIn('include_list.add(name.substring(2));', body)
        self.assertIn('exclude_list.add(name.substring(2));', body)
        self.assertIn('if (!has_entries){', body)
        self.assertIn('selections_valid = false;', body)

    def test_restore_selection_validation_covers_fonts(self):
        source = (ROOT / "src/console/Console/FontManager.vala").read_text()
        body = source.split("public bool restore_fonts(){", 1)[1].split("public bool ", 1)[0]
        self.assertIn("if (!read_selections()) { return false; }", body)

    def test_passwd_and_shadow_backups_use_restrictive_creation_umask(self):
        source = (ROOT / "src/console/Console/UserManager.vala").read_text()
        body = source.split("public bool backup_users", 1)[1].split("// restore", 1)[0]
        self.assertEqual(body.count("Posix.umask(0077)"), 2)
        self.assertEqual(body.count("Posix.umask(old_umask)"), 2)
        self.assertEqual(body.count("Posix.chmod(backup_file, 0600)"), 2)

    def test_mount_table_replacement_preserves_symlink_target_and_rolls_back(self):
        source = (ROOT / "src/console/Console/MountEntryManager.vala").read_text()
        self.assertIn('resolve_system_file_path("/etc/fstab")', source)
        self.assertIn('resolve_system_file_path("/etc/crypttab")', source)
        self.assertIn('Posix.chmod(backup_file, 0600)', source)
        self.assertIn("Failed to restore the original fstab after a write failure", source)
        self.assertIn("Failed to restore the original crypttab after a write failure", source)

    def test_backup_hardening_runs_before_dispatch_and_covers_cron(self):
        source = (ROOT / "src/console/Console/AptCarryConsole.vala").read_text()
        self.assertIn('new string[] { "users", "groups", "mounts", "repos", "cron" }', source)
        self.assertIn('Shell.quote(home_files)', source)
        parse = source.split("public bool parse_arguments(string[] args)", 1)[1].split("// process command", 1)[0]
        self.assertIn("if (uses_backup_layout(operation_command) && !protect_backup_layout()){ return false; }", parse)

    def test_mount_rollback_restores_original_metadata_or_removes_new_file(self):
        source = (ROOT / "src/console/Console/MountEntryManager.vala").read_text()
        fstab = source.split("public static bool save_fstab_file", 1)[1].split("public static bool save_crypttab_file", 1)[0]
        crypttab = source.split("public static bool save_crypttab_file", 1)[1].split("// list", 1)[0]
        self.assertIn("Posix.chown(file_path, uid, gid)", fstab)
        self.assertIn("Posix.chmod(file_path, mode)", fstab)
        self.assertIn("else{\n\t\t\t\t\tFileUtils.unlink(file_path);", fstab)
        self.assertIn("Posix.chown(file_path, orig_uid, orig_gid)", crypttab)
        self.assertIn("Posix.chmod(file_path, orig_mode)", crypttab)
        self.assertIn("else{\n\t\t\t\tFileUtils.unlink(file_path);", crypttab)

    def test_archive_tree_walk_keeps_scandir_descriptor_separate(self):
        source = HELPER.read_text()
        self.assertIn("with os.scandir(os.dup(directory_fd)) as entries:", source)

    def test_gui_selection_loading_fails_closed_on_unreadable_legacy_file(self):
        source = (ROOT / "src/gtk/Gtk/ManagerBox.vala").read_text()
        body = source.split("public void load_selections(){", 1)[1].split("public virtual void parse_backend_stdout", 1)[0]
        self.assertIn("string? selections_content = file_read(selections_list);", body)
        self.assertIn("selection_load_failed = true;", body)
        self.assertIn("selections_content.split", body)
        self.assertIn("if (selection_load_failed)", source)

    def test_repository_restore_preflights_all_credentials_before_writes(self):
        source = (ROOT / "src/console/share/aptcarry-repositories.py").read_text()
        body = source.split("def restore(base", 1)[1].split("\ndef main", 1)[0]
        preflight = body.index("for record in records:")
        restore_loop = body.index("for record, entry in prepared:")
        first_write = body.index("with dest.open('x')", restore_loop)
        self.assertIn("has_embedded_credentials(entry)", body[:body.index("existing = []")])
        self.assertIn("fingerprints(data)", body[:body.index("existing = []")])
        self.assertLess(preflight, body.index("existing = []"))
        self.assertLess(restore_loop, first_write)

    def test_selection_dump_errors_reach_cli_exit_status(self):
        package = (ROOT / "src/console/Console/PackageManager.vala").read_text()
        group = (ROOT / "src/console/Console/GroupManager.vala").read_text()
        font = (ROOT / "src/console/Console/FontManager.vala").read_text()
        cron = (ROOT / "src/console/Console/CronTaskManager.vala").read_text()
        cli = (ROOT / "src/console/Console/AptCarryConsole.vala").read_text()
        self.assertIn("public bool dump_info(bool include_foreign, bool exclude_icons, bool exclude_themes, bool exclude_fonts){", package)
        self.assertIn("public bool dump_info(){", group)
        self.assertIn("public bool dump_info(){", font)
        self.assertIn("public bool dump_info_backup(){", font)
        self.assertIn("public bool dump_info(){", cron)
        self.assertIn("public bool dump_info_backup(){", cron)
        self.assertIn("public bool dump_cron(){", cli)
        self.assertIn("return mgr.dump_info();", cli)
        self.assertIn("return mgr.dump_info_backup();", cli)
        self.assertIn("return mgr.dump_info_backup();", cli)



class DonationFreeTests(unittest.TestCase):
    def test_no_donation_ui_or_payment_links(self):
        root = Path(__file__).resolve().parents[1]
        gtk = root / "src" / "gtk"
        self.assertFalse((gtk / "Utility/Gtk/DonationWindow.vala").exists())
        self.assertFalse((gtk / "share/aptcarry-gtk/images/donate.svg").exists())
        for path in gtk.rglob("*.vala"):
            with self.subTest(path=path.relative_to(root)):
                source = path.read_text(encoding="utf-8").casefold()
                for marker in ("donationwindow", "paypal.com", "patreon.com", "buy %s a coffee", "donation features", "_donations", "donate with paypal"):
                    self.assertNotIn(marker, source)


class ReviewRegressionTests(unittest.TestCase):
    def test_account_selection_reaches_backup_add_and_update(self):
        cli = (ROOT / "src/console/Console/AptCarryConsole.vala").read_text()
        manager = (ROOT / "src/console/Console/UserManager.vala").read_text()
        self.assertIn("us_mgr.backup_users(userlist)", cli)
        self.assertIn("usr_mgr.restore_users(userlist)", cli)
        self.assertIn("selected_names[u] = selected_names[u].strip()", cli)
        self.assertIn("!user_selected(user.name, userlist)", manager.split("public bool backup_users(", 1)[1].split("public bool restore_users(", 1)[0])
        self.assertIn("!user_selected(user.name, userlist)", manager.split("private bool add_missing_users_from_backup(", 1)[1].split("private bool update_users_from_backup(", 1)[0])
        self.assertIn("!user_selected(old_user.name, userlist)", manager.split("private bool update_users_from_backup(", 1)[1])

    def test_partial_font_copy_still_normalizes_and_refreshes(self):
        source = (ROOT / "src/console/Console/FontManager.vala").read_text()
        self.assertIn("bool ok = (status == 0);", source)
        self.assertIn("if (!update_permissions_for_restored_files(system_path)){ ok = false; }", source)
        self.assertIn("if (!update_font_cache()){ ok = false; }", source)

    def test_theme_failure_cleanup_and_cache_retry(self):
        source = (ROOT / "src/console/Console/ThemeManager.vala").read_text()
        restore = source.split("public bool restore_themes(){", 1)[1].split("//Theme.fix_nested_folders", 1)[0]
        self.assertNotIn("if (theme.is_installed){ continue; }", restore)
        self.assertIn("if (!theme.is_installed){", restore)
        unzip = source.split("public bool unzip(bool dry_run)", 1)[1].split("//enums and helpers", 1)[0]
        self.assertIn("status != 0 && !existed_before && !dir_delete(theme_path)", unzip)
        self.assertIn("if (!dry_run && !dir_create(theme_path))", unzip)

    def test_terminal_status_with_noclobber(self):
        source = (ROOT / "src/gtk/Gtk/TermBox.vala").read_text()
        self.assertIn(' >| " + Shell.quote(status_path)', source)
        with tempfile.TemporaryDirectory() as directory:
            marker = Path(directory) / "status"
            marker.touch()
            for command, expected in (("true", "0"), ("false", "1")):
                subprocess.run(["bash", "-c", 'set -C; { '+command+'; }; printf "%s\\n" "$?" >| "$1"', "bash", str(marker)], check=True)
                self.assertEqual(marker.read_text().strip(), expected)

    def test_file_replace_uses_mkstemp_descriptor(self):
        source = (ROOT / "src/console/Utility/Console/TeeJee.FileSystem.vala").read_text()
        body = source.split("private bool file_replace_keeping_attributes(", 1)[1].split("public bool file_copy", 1)[0]
        self.assertIn("FileUtils.mkstemp(temp_path)", body)
        self.assertIn("new UnixOutputStream(fd, false)", body)
        self.assertIn("Posix.fchown(fd,", body)
        self.assertIn("Posix.fchmod(fd,", body)
        self.assertNotIn("append_to(", body)
        self.assertNotIn("Posix.chown(temp_path", body)
        self.assertNotIn("Posix.chmod(temp_path", body)
        self.assertLess(body.index("Posix.fchown(fd,"), body.index("Posix.fchmod(fd,"))
        self.assertLess(body.index("Posix.fchmod(fd,"), body.index("FileUtils.rename(temp_path, file_path)"))

    def test_protect_backup_layout_gated_on_validated_commands(self):
        cli = (ROOT / "src/console/Console/AptCarryConsole.vala").read_text()
        main_body = cli.split("public static int main (string[] args) {", 1)[1].split("private bool uses_backup_layout", 1)[0]
        self.assertNotIn("protect_backup_layout", main_body)
        self.assertIn("arguments_validated = true;", cli.split("if (!check_dependencies(command)){ return false; }", 1)[1].split("// process command", 1)[0])
        protect_body = cli.split("public bool protect_backup_layout(){", 1)[1].split("private static bool real_dir", 1)[0]
        self.assertIn("if (!arguments_validated || !uses_backup_layout(operation_command)){ return true; }", protect_body)
        self.assertIn('string home_files = path_combine(home, "files");', protect_body)
        self.assertIn("if (real_dir(home) && real_dir(home_files)){", protect_body)
        self.assertIn('--protect-tree %s', protect_body)
        self.assertIn('--protect %s 755', protect_body)
        self.assertIn('--protect %s 711', protect_body)
        self.assertNotIn("Posix.chmod(home", protect_body)
        uses_body = cli.split("private bool uses_backup_layout(string cmd){", 1)[1].split("public void protect_backup_layout", 1)[0]
        self.assertIn('!cmd.has_prefix("--list-installed")', uses_body)
        self.assertIn('cmd != "--list-available"', uses_body)

    def test_save_fstab_preserves_existing_permissions(self):
        source = (ROOT / "src/console/Console/MountEntryManager.vala").read_text()
        body = source.split("public static bool save_fstab_file(", 1)[1].split("public static bool save_crypttab_file(", 1)[0]
        self.assertIn("Posix.stat(file_path, out orig_info)", body)
        self.assertIn("Posix.mode_t mode = has_orig ? (orig_info.st_mode & 0777) : 0600;", body)
        self.assertIn("Posix.S_ISREG(orig_info.st_mode)", body)
        self.assertIn('resolve_system_file_path("/etc/fstab")', body)
        self.assertIn("Posix.chown(file_path, uid, gid) == 0 && Posix.chmod(file_path, mode) == 0;", body)
        self.assertNotIn("Posix.chmod(file_path, 0644)", body)
        self.assertLess(body.index('resolve_system_file_path("/etc/fstab")'), body.index("Posix.stat(file_path, out orig_info)"))
        self.assertIn("FileUtils.rename(file_path, backup_file)", body)
        self.assertIn("Posix.chmod(backup_file, 0600)", body)

    def test_legacy_repo_restore_rejects_embedded_credentials(self):
        source = (ROOT / "src/console/Console/RepoManager.vala").read_text()
        self.assertIn("if (has_embedded_repo_credentials(txt)){", source)
        self.assertLess(
            source.index("if (has_embedded_repo_credentials(txt)){"),
            source.index("ok = file_copy(backup_file, list_file, false);"),
        )
        helper = source.split("private static bool has_embedded_repo_credentials(", 1)[1].split("public bool check_package_installed_debian", 1)[0]
        self.assertIn('uri.index_of("://")', helper)
        self.assertIn("authority.index_of_char('@') >= 0", helper)

    def test_smoke_script_replaces_and_restores_fstab_fixture(self):
        script = (ROOT / "scripts/restore-permissions-smoke.sh").read_text()
        self.assertNotIn("[[ -e /etc/fstab ]] || printf", script)
        self.assertIn('cp -a /etc/fstab "$work/fstab"', script)
        self.assertIn('if ((had_fstab)); then cp -a "$work/fstab" /etc/fstab; else rm -f /etc/fstab; fi', script)
        self.assertIn("if ((fstab_replaced)); then", script)
        self.assertIn("trap cleanup EXIT", script)
        self.assertIn("printf 'UUID=0000-0000 / ext4 defaults 0 1\\n' >/etc/fstab", script)



class ReviewHardeningFollowupTests(unittest.TestCase):
    def test_selection_loading_is_cached_and_fails_closed(self):
        source = (ROOT / "src/console/Console/BackupManager.vala").read_text()
        self.assertIn("public bool read_selections()", source)
        self.assertIn("if (selections_loaded){ return selections_valid; }", source)
        self.assertIn("if (!file_exists(selections_list))", source)
        self.assertIn("selections_valid = false;", source)
        self.assertIn("Invalid selection entry", source)
        self.assertIn("Selection file contains no entries", source)
        self.assertIn("selections_content == null", source)

    def test_backup_managers_read_selections_before_destructive_init(self):
        cases = [
            ("GroupManager.vala", "backup_groups"),
            ("RepoManager.vala", "save_repos"),
            ("PackageManager.vala", "save_package_list"),
            ("ThemeManager.vala", "save_themes"),
            ("MountEntryManager.vala", "backup_mount_entries"),
            ("CronTaskManager.vala", "backup_cron_tasks"),
            ("PackageCacheManager.vala", "backup_cache"),
            ("DconfManager.vala", "backup_dconf_settings"),
            ("FontManager.vala", "backup_fonts"),
        ]
        for filename, method in cases:
            source = (ROOT / "src/console/Console" / filename).read_text()
            start = source.index("public bool " + method + "(")
            body = source[start:source.index("\n\tpublic ", start + 1)]
            self.assertLess(body.index("read_selections()"), body.index("init_backup_path"))

    def test_backup_hardening_failure_and_cron_are_propagated(self):
        source = (ROOT / "src/console/Console/AptCarryConsole.vala").read_text()
        self.assertIn("public bool protect_backup_layout()", source)
        self.assertIn("if (uses_backup_layout(operation_command) && !protect_backup_layout()){ return false; }", source)
        body = source.split("public bool protect_backup_layout()", 1)[1].split("private static bool real_dir", 1)[0]
        self.assertIn('"cron"', body)
        self.assertIn("return status;", body)

    def test_fstab_inline_credentials_force_private_mode(self):
        source = (ROOT / "src/console/Console/MountEntryManager.vala").read_text()
        body = source.split("public static bool save_fstab_file(", 1)[1].split("public static bool save_crypttab_file(", 1)[0]
        self.assertIn("has_inline_fstab_credentials(txt)", body)
        self.assertIn("mode &= 0600;", body)
        self.assertIn("resolve_system_file_path(\"/etc/fstab\")", body)
        self.assertIn("Posix.chmod(backup_file, 0600)", body)
        for marker in ("credentials=", "password=", "passwd=", "username=", "keyfile="):
            self.assertIn(marker, source)

    def test_cache_permissions_only_follow_successful_deb_restore(self):
        source = (ROOT / "src/console/Console/PackageCacheManager.vala").read_text()
        body = source.split("public bool restore_cache()", 1)[1]
        self.assertIn("if (!dry_run && status == 0)", body)
        self.assertIn("-name '*.deb'", body)
        self.assertIn("permission_status = Posix.system", body)
        self.assertIn("if (status != 0)", body)
        self.assertLess(body.index("if (status != 0)"), body.index("Messages.RESTORE_OK"))

    def test_legacy_repo_parser_accepts_ascii_whitespace_separators(self):
        source = (ROOT / "src/console/Console/RepoManager.vala").read_text()
        body = source.split("private static bool has_embedded_repo_credentials(", 1)[1].split("public bool check_package_installed_debian", 1)[0]
        self.assertIn('line.has_prefix("deb\\v")', body)
        self.assertIn('line.has_prefix("deb-src\\f")', body)
        self.assertIn("rest[i] == '\\v'", body)


class SelectionCallsiteCoverageTests(unittest.TestCase):
    def test_all_manager_selection_calls_check_the_result(self):
        for filename in (
            "GroupManager.vala", "RepoManager.vala", "PackageManager.vala",
            "ThemeManager.vala", "MountEntryManager.vala", "CronTaskManager.vala",
            "PackageCacheManager.vala", "UserManager.vala", "DconfManager.vala",
            "FontManager.vala", "UserHomeDataManager.vala",
        ):
            source = (ROOT / "src/console/Console" / filename).read_text()
            self.assertNotIn("read_selections();", source, filename)
            self.assertGreaterEqual(source.count("if (!read_selections())"), 1, filename)


class SystemConfigBackupPermissionTests(unittest.TestCase):
    def test_fstab_and_crypttab_backups_are_private(self):
        source = (ROOT / "src/console/Console/MountEntryManager.vala").read_text()
        for method, next_method in (
            ("save_fstab_file", "save_crypttab_file"),
            ("save_crypttab_file", "// list"),
        ):
            body = source.split("public static bool " + method, 1)[1].split(next_method, 1)[0]
            self.assertIn("Posix.chmod(backup_file, 0600)", body)

    def test_fstab_symlink_target_is_resolved_before_replacement(self):
        source = (ROOT / "src/console/Console/MountEntryManager.vala").read_text()
        self.assertIn('resolve_system_file_path("/etc/fstab")', source)
        self.assertIn("resolve_realpath(path, null)", source)


class BackupTreeProtectionTests(unittest.TestCase):
    def test_protect_tree_keeps_directory_descriptors_open_during_walk(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory) / "backup"
            nested = root / "nested"
            nested.mkdir(parents=True, mode=0o777)
            payload = nested / "secret"
            payload.write_text("private")
            archives.protect_tree(root)
            self.assertEqual(root.stat().st_mode & 0o777, 0o700)
            self.assertEqual(nested.stat().st_mode & 0o777, 0o700)
            self.assertEqual(payload.stat().st_mode & 0o777, 0o600)

    def test_restore_hardening_runs_before_command_dispatch(self):
        source = (ROOT / "src/console/Console/AptCarryConsole.vala").read_text()
        parse = source.split("arguments_validated = true;", 1)[1].split("// process command", 1)[0]
        self.assertIn("uses_backup_layout(operation_command) && !protect_backup_layout()", parse)
        main = source.split("public static int main (string[] args) {", 1)[1].split("private bool uses_backup_layout", 1)[0]
        self.assertNotIn("protect_backup_layout", main)

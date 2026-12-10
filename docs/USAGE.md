# Usage

[Back to README](../README.md)

AptCarry provides both a GTK interface and a command-line interface, distributed together in native Debian packages and installed from source on experimental Arch/Fedora hosts. See [Installation](INSTALLATION.md) and [Non-Debian Linux](NON-DEBIAN.md).

### Graphical Interface

Launch AptCarry from your application menu or execute:

```bash
aptcarry-gtk
```

To inspect the current session output, select **Logs** in the sidebar. The page is accessible without choosing a backup directory and displays the terminal scrollback, including backup and restore output. Use **Refresh** to reload the output, **Copy Logs** to copy it, or **Save Logs** to export it for troubleshooting. The viewer itself is session-only. Privileged CLI operations additionally create private timestamped files in `/var/log/aptcarry/` (2 MiB maximum per file, with space reserved for the final status); these contain application messages and normal exit status, not all subprocess output. Review logs for private information before sharing.

AptCarry is independently maintained and does not solicit donations in the application.

#### Guided backup and restore

1. Open **Overview**, choose an existing backup directory under **Choose location and preferences**, and check the reported free space and filesystem. Storage usage is not an estimate of the size of the next backup.
2. Choose **Create backup** or **Restore backup**. Select a profile, then adjust available categories manually. **Personal data / home** selects home data; **Desktop migration** selects home, dconf, icons, themes and fonts; **Software migration** selects repositories, cache and packages where supported; **Complete migration** selects available categories, except scripts. **Custom selection** retains manual selections. Scripts are never automatically selected by a profile.
3. Optionally enter comma-separated login names without spaces (for example `alice,bob`) under **Selected users** (blank means all applicable users). This limits account, home, dconf and cron operations, not system-wide groups or other categories. For backup, choose XZ compression if available, and optionally select one existing absolute custom file or folder outside the backup destination. Restore uses the existing custom archive selection, not a new source path.
4. Use **Review Backup** or **Review Restore** to check the selected categories, location, destination host and applicable users before confirming. Restore can overwrite files; repository source OS metadata, when present, is unverified and may not describe every category in a reused backup directory. The review is not a dry run or compatibility guarantee.
5. Watch **Progress**, **Terminal** and **Logs**. Progress is indeterminate until the command returns; completion reflects command status, not verification of every archive or category. Privileged operations request authorization individually via PolicyKit.

**History** records up to 50 recent GUI command outcomes on the local computer and shows visible active or retained/incomplete home generations at the chosen location. It is read-only, not an archive integrity check, retention manager or rollback control. **Overview** also shows host/backend details and the most recent recorded operation.

Navigation is grouped and searchable, with capability-aware pages in Easy, Advanced and Expert modes. Keyboard shortcuts: Ctrl+F searches navigation, Ctrl+O opens Overview, Ctrl+B opens guided Backup, Ctrl+R opens guided Restore and Ctrl+L opens Logs. Some navigation is disabled while an operation is running.

### Command-Line Interface

Display available commands and options:

```bash
aptcarry --help
```

Display the installed version:

```bash
aptcarry --version
```

Administrative privileges may be required for backup and restoration operations.

For additional information, see the [User Manual](../MANUAL.md).

### Non-package migration

In GTK, use **Exclude package migration** in the combined backup/restore options. This deselects repositories, package cache, packages and scripts without changing other category selections. Overview and Preferences show host/backend information; unavailable categories are disabled or hidden. Guided Backup and Restore open the selected-categories page in all three interface modes. APT is not required for non-package migration. Review all selected categories before starting, and leave scripts disabled unless explicitly required and inspected.

For the CLI, choose an existing backup directory on a suitable filesystem:

```bash
sudo aptcarry --backup-all --data-only --basepath /path/to/backup
sudo aptcarry --restore-all --data-only --basepath /path/to/backup
```

The data-only option skips repositories, caches, packages and post-restore scripts. It is accepted with backup/restore-all and backup/restore-home. It does not automatically exclude accounts, mounts, cron or other system settings. Additional `--skip-*` options can exclude categories that are not needed or supported on the destination. A home-only backup can instead use `--backup-home --users username`; a matching restore uses `--restore-home --users username`. Custom paths can be added separately using `--backup-files --add /path/to/file`; combined backup also accepts one explicit `--add` path when files are not skipped. Generated category-specific and combined restore scripts can coexist in a reused backup directory; inspect the exact script and do not assume older scripts or archive categories are removed. The generated restore scripts retain the operation scope, selected users and skip options; always inspect them before execution.

The combined non-package restore does not require network access. All required tools must already be installed, including dconf or cron when those categories are selected and eCryptfs utilities for encrypted home restoration. Backup content is not guaranteed compatible across desktop environments, application versions, account layouts or hardware. Arch Linux and Fedora have passed experimental source-build and X11 GUI smoke tests but remain outside the native package and validated migration matrix. ACLs, extended attributes and SELinux labels are not guaranteed to be preserved. Test on disposable systems before relying on migration. See [Non-Debian Linux](NON-DEBIAN.md) for experimental source builds, feature scope and conservative personal-data workflows.

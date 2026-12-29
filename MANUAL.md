## AptCarry User Manual

AptCarry is an independently maintained fork of Tony George's Aptik. The only supported systems are Ubuntu 24.04, Ubuntu 26.04 and Debian 13 (AMD64). Run `aptcarry --help` for the exact options in your installed build.

This is a development build for testing only. The supported targets are Ubuntu 24.04, Ubuntu 26.04 and Debian 13 (AMD64); other distributions and derivatives are not supported. See the [release policy](RELEASES.md) for versioning, release gates and known limitations.

New sensitive user/group, mount, repository and cron backup files are stored with owner-only permissions. Existing sensitive backup trees are tightened only after validation by an eligible, non-dry-run command using the selected backup layout with administrator privileges; unrelated commands such as `--list-installed`, dry runs and other backup directories are unaffected. Restore preserves metadata for selected account/configuration files and `/etc/fstab`, subject to credential handling. `/etc/crypttab` is written as `root:root` mode `0600`; cron restore normalizes cron.d files to `root:root` mode `0644`, other cron scripts to `root:root` mode `0755`, and the top-level cron directories to `root:root` mode `0755`, so previously private cron files may become readable by other local users. Repository restore rejects embedded username/password credentials. These safeguards do not encrypt backups or replace independent backups; see [Backup Safety](docs/SECURITY.md).

### Graphical Interface and Logs

Launch `aptcarry-gtk`. Use **Overview** to choose a location and start guided Backup or Restore; select a profile, adjust categories and review before confirming. See [guided backup and restore](docs/USAGE.md#guided-backup-and-restore) for profiles, custom paths, storage, history, progress and keyboard shortcuts. Progress and history report command outcomes, not archive verification. Select **Logs** in the sidebar in Easy, Advanced or Expert mode. No backup directory is required. The read-only page displays the current terminal scrollback, including backup and restore output. It refreshes on entry; use **Refresh** to reload, **Copy Logs** to copy the displayed text or **Save Logs** to export it. The viewer is session-only and bounded by terminal scrollback.

Privileged backup, restore, removal and script commands also write a separate root-owned log to `/var/log/aptcarry/`. Each operation log contains UTC timestamps and application messages with INFO/WARNING/ERROR severity. The 2 MiB cap reserves space for the truncation warning and final status on normal return. Inspect these files with administrator privileges. Abrupt termination may omit the final status, and raw external subprocess output is not fully captured. Debug command output is not persisted by default. Logs may contain sensitive paths or other personal information; review before sharing. Automatic log retention is not yet implemented.

AptCarry does not include donation or payment links. Upstream credits remain available in the About dialog and documentation.

### Command Reference

```
AptCarry v1.0.0~dev4 by Tony George (teejeetech@gmail.com)

Usage: aptcarry <command> [options]

Package operations require a supported host backend. Non-package migration does not; selected categories still require their own tools.

Software Repositories -----------------------------------

Commands:
  --list-repos                   List software repositories
  --backup-repos                 Save list of software repositories
  --restore-repos                Add missing software repositories from backup
  --import-missing-keys          Find and import missing keys for apt repos (requires --legacy-repos)
  --legacy-repos                 Opt in to legacy unscoped repository restoration

Backends: apt (Debian & Ubuntu)

Downloaded Packages -----------------------------------

Commands:
  --backup-cache                 Copy downloaded packages from system cache
  --restore-cache                Copy packages to system cache from backup
  --clear-cache                  Remove downloaded packages from system cache

Backends: apt (Debian & Ubuntu)

Installed Software -----------------------------------

Commands:
  --list-installed               List all installed packages
  --list-installed-dist          List base packages installed by Linux distribution
  --list-installed-user          List packages installed by user
  --list-installed-auto          List packages auto-installed to satisfy dependencies
  --list-installed-foreign       List installed non-native packages
  --backup-packages              Save list of installed packages
  --restore-packages             Install missing packages from backup

Options (--backup-packages):
  --include-pkg-foreign          Include non-native packages (excluded by default)
  --exclude-pkg-icons            Exclude icon-theme packages (included by default)
  --exclude-pkg-themes           Exclude theme packages (included by default)
  --exclude-pkg-fonts            Exclude font packages (included by default)

Backends: apt (Debian & Ubuntu)

User Accounts -----------------------------------

Commands:
  --list-users                   List users
  --list-users-all               List all users (including system user accounts)
  --backup-users                 Backup users
  --restore-users                Restore users from backup

User Groups -----------------------------------

Commands:
  --list-groups                  List groups
  --list-groups-all              List all groups (including system groups)
  --backup-groups                Backup groups
  --restore-groups               Restore groups from backup

Home Directory Data -----------------------------------

Commands:
  --backup-home                  Backup data in users' home directories
  --restore-home                 Restore data in users' home directories from backup
  --fix-ownership                Updates ownership for users' home directory contents

Options:
  --users <usr1,usr2,..>         Users to backup and restore
                                 (default: all users)

  --exclude-home-hidden          Exclude hidden files and directories (app configs)
                                 (default: include)
  --exclude-from <file>          Exclude files which match patterns in specified file

Mount Entries -----------------------------------

Commands:
  --list-mounts                  List /etc/fstab and /etc/crypttab entries
  --backup-mounts                Backup /etc/fstab and /etc/crypttab entries
  --restore-mounts               Restore /etc/fstab and /etc/crypttab entries from backup

Icons -----------------------------------

Commands:
  --list-icons                   List installed icon themes
  --backup-icons                 Backup installed icon themes
  --restore-icons                Restore missing icon themes from backup

Themes -----------------------------------

Commands:
  --list-themes                  List installed themes
  --backup-themes                Backup installed themes
  --restore-themes               Restore missing themes from backup

Fonts -----------------------------------

Commands:
  --list-fonts                   List installed fonts
  --backup-fonts                 Backup installed fonts
  --restore-fonts                Restore missing fonts from backup

Dconf Settings -----------------------------------

Commands:
  --list-dconf                   List dconf settings changed by user
  --backup-dconf                 Backup dconf settings changed by user
  --restore-dconf                Restore dconf settings from backup

Options:
  --users <usr1,usr2,..>         Users to backup and restore
                                 (default: all users)

Scheduled Tasks -----------------------------------

Commands:
  --list-cron                    List cron tasks
  --backup-cron                  Backup cron tasks
  --restore-cron                 Restore cron tasks

Options:
  --users <usr1,usr2,..>         Users to backup and restore
                                 (default: all users)

Files and Directories -----------------------------------

Commands:
  --list-files                   List files from backup
  --backup-files                 Backup files and directories (specify with --add)
  --restore-files                Restore files and directories from backup

Options:
  --add <path>                   Add file or directory to backups

All Items -----------------------------------

Commands:
  --backup-all                   Backup all items
  --restore-all                  Restore all items from backup
  --remove-all                   Remove all items from backup
  --sysinfo                      Show system information

Options:
  --users <usr1,usr2,..>         Users to backup and restore
                                 (default: all users)
  --skip-repos                   Skip item: repos
  --skip-cache                   Skip item: cache
  --data-only                    Skip repositories, package caches, packages and post-restore scripts
  --skip-packages                Skip item: packages
  --skip-fonts                   Skip item: fonts
  --skip-themes                  Skip item: themes
  --skip-icons                   Skip item: icons
  --skip-users                   Skip item: users
  --skip-groups                  Skip item: groups
  --skip-home                    Skip item: home
  --skip-mounts                  Skip item: mounts
  --skip-dconf                   Skip item: dconf
  --skip-cron                    Skip item: cron
  --skip-files                   Skip copying files in $basepath/files
  --skip-scripts                 Skip post-restore scripts (default)
  --allow-scripts                Explicitly trust and execute backup scripts

Note: Options for individual items listed in previous sections can also be used

Common Options -----------------------------------

  --basepath <dir>               Backup directory (default: current directory)
  --scripted                     Run in non-interactive mode
  --dry-run                      Validate custom archives or list scripts without execution
  --version                      Show version and exit
  --help                         Show all options
```

### Backup & Restore All Items

`sudo aptcarry --backup-all` and `sudo aptcarry --restore-all` run the combined backup and restore operations. Review the selected items and use a non-critical test system before restoring. Keep independent copies of important data; successful backup output does not prove a complete migration.

#### Backup

Usage: `aptcarry --backup-all`

For non-package migration, add `--data-only` to combined backup and restore commands. This skips package repositories, caches, packages and post-restore scripts. Explicit category exclusions still apply. Combined non-package restoration does not require network connectivity. Dependencies for selected operations must be installed beforehand. The option is accepted with backup/restore-all and backup/restore-home; it does not exclude users, groups, mounts or other system settings. See [non-package migration](docs/USAGE.md#non-package-migration) for examples.

This backs up selected categories listed below. Custom files require an explicit `--add <path>` (one path per invocation); previously archived custom files may remain in the backup directory. Backups are saved in the current directory unless an existing `--basepath <path>` is specified.

#### Restore

Usage: `aptcarry --restore-all`

This restores selected categories from the backup. Package categories can be skipped for local offline restoration; missing category backups may cause failures. Backups are restored from the current directory unless `--basepath <path>` is specified. Use a clean backup directory for each intended migration scope.

#### Remove

Usage: `aptcarry --remove-all`

This will remove all backups in backup folder that were created by AptCarry.

> Backups are saved and restored from current working directory unless `--basepath <path>` is specified.

### Software Repositories

#### Backup

Usage: `aptcarry --backup-repos`

Following actions are executed for backup:

1. Debian-based distros

   1. Launchpad PPA names are read from files in `/etc/apt/sources.list.d`. Names are saved to file `<basepath>/repos/launchpad-ppas.list`.  This file can be edited to comment-out or remove lines for unwanted repos.
   2. Raw third-party `.list` files are saved for legacy restore; eligible HTTPS sources with file-based `Signed-By` are also saved in `<basepath>/repos/files/scoped-repositories.json`. Deleting a raw `.list` file alone does not exclude its scoped repository. Deselect the repository in the restore GUI (or add its name to the repository exclusion list), or remove the corresponding record from the manifest after making a copy. Otherwise a same-release restore with a matching installed vendor key can still restore it.
   3. Legacy APT keys are exported when `apt-key` is available; global key import is opt-in.


#### Restore

Usage: `aptcarry --restore-repos`

Following actions are executed for restore:

1. Debian-based distros
   1. Missing Launchpad PPAs are added using `add-apt-repository` on Ubuntu-based systems only.
   2. Eligible scoped sources are restored from the manifest only on matching distribution releases with independently installed, matching vendor keys. Raw `.list` copying and global APT key import require explicit `--legacy-repos` opt-in and a system with `apt-key`.
   3. Package information is updated by running `apt update`.
   4. Install AptCarry and its dependencies on the target before running a generated `restore-all.sh` (or a category-specific `restore-*.sh`). Review the script and the backup contents before running it. The script invokes the installed program, not the executable bundled in the backup.

### Downloaded Packages

#### Backup

Usage: `aptcarry --backup-cache`

Following actions are executed for backup:

1. Downloaded packages are copied from system cache to backup location `<basepath>/cache` using `rsync` command
   * Debian-based distros - Copied from `/var/cache/apt/archives`


#### Restore

Usage: `aptcarry --restore-cache`

Following actions are executed for restore:

1. Packages are copied from backup location to system cache using `rsync`

### Installed Packages

#### Backup

Usage: `aptcarry --backup-packages`

Following actions are executed for backup:

1. List of installed packages are saved to `<basepath>/packages/installed.list`. This file is saved only for reference and is not used during restore.

2. List of installed packages are filtered to **remove** the following:

   *  Kernel packages - `linux-headers*`, `linux-signed*`, `linux-tools*`, `linux-image*`
   *  Library packages - `lib*` - These are usually dependencies for other software and will be installed automatically if needed.
   *  Non-native (foreign) packages. For example,  `i386` packages on an `amd64` system. Can be included in list with option `--include-pkg-foreign` but not recommended to include.
   *  Theme packages - `*-theme` are excluded if option `--exclude-pkg-themes` is specified. You can use this option if you restore themes using command `--restore-themes`, and do not wish to receive updates for the packages.
   *  Icon theme packages - `*-icon-theme` are excluded if option `--exclude-pkg-icons` is specified. You can use this option if you restore icon themes using command `--restore-icons`, and do not wish to receive updates for the packages.
   *  Font packages - `fonts-*` are excluded if option `--exclude-pkg-fonts` is specified. You can use this option if you restore fonts using command `--restore-fonts`, and do not wish to receive updates for the packages.
   *  Packages that were auto-installed as dependencies for other packages. 
      * *Debian-based distros* - Determined using `aptitude` and will be filtered out
   *  Packages that are part of the Linux distribution base.
      * *Debian-based* - Read `/var/log/installer/initial-status.gz`, falling back to `/var/log/installer/initial-status` when the compressed file is absent. If installer history is absent or unreadable, a warning is reported and distribution-package filtering is skipped; other selection rules still apply. Review `selected.list` before restore.

3. List of filtered packages are saved to `<basepath>/packages/selected.list`. This file can be further edited to comment-out or remove lines for unwanted packages.

#### Restore

Usage: `aptcarry --restore-packages`

Following actions are executed for restore:
      1. List of packages are read from `<basepath>/packages/selected.list`. Packages that are not installed, but available in repositories, will be installed using the package manager.
      * Debian-based distros - Installed using `aptitude`, `apt-fast`, `apt-get` or `apt` in order of preference
      2. Debian-based distros - Any deb files in backup folder `<basepath>/debs` will be installed using `apt` or `gdebi` in order of preference.
      3. Newly downloaded packages will be copied back to the backup location `<basepath>/cache`. This is useful if you use same backups to restore to another machine. The next restore will have all required packages in cache, and download will not be required while reinstalling packages.
      4. Package manager cache is cleaned after restoring packages. This removes downloaded packages which are no longer required, and saves disk space on the system.


### User Accounts

#### Backup

Usage: `aptcarry --backup-users`

Following actions are executed for backup:

1. Entries in `/etc/passwd` and `/etc/shadow` are saved to backup folder  `<basepath>/users` for human users (UID = 0 or UID >= 1000 and UID != 65534). User's line in both files are saved as `<username>.passwd` and `<username>.shadow` in the backup folder. You can delete the files for any users that you do not wish to restore.

#### Restore

Usage: `aptcarry --restore-users`

Following actions are executed for restore:

1. *Missing users* are added from backup folder `<basepath>/users`
   1. Missing users are added using `useradd` command
   2. User's full name, home directory path, and other fields are updated in `/etc/passwd`. User's UID will not be updated and remains same as the value generated by `useradd` command.
   3. User's password field and password expiry rules are updated in `/etc/shadow`



### User Groups

#### Backup

Usage: `aptcarry --backup-groups`

Following actions are executed for backup:

1. Entries in `/etc/group` and `/etc/gshadow` are saved to backup folder  `<basepath>/groups` for non-system groups (GID >= 1000 and GID != 65534). Group's line in both files are saved as `<groupname>.group` and `<groupname>.gshadow` in the backup folder. You can delete the files for any groups that you do not wish to restore.
2. For all groups, the list of users in the group are saved in file `<basepath>/groups/memberships.list`.

#### Restore

Usage: `aptcarry --restore-groups`

Following actions are executed for restore:

1. *Missing groups* are added from backup folder `<basepath>/groups`
   1. Missing users are added using `groupadd` command
   2. Group's password and users field are updated in `/etc/group`. Group's GID will not be updated and remains same as the value generated by `groupadd` command.
   3. Group's password, admin and member fields are updated in `/etc/gshadow`
2. *Missing members* are added to groups
   1. Missing members are added to groups by reading the file `<basepath>/groups/memberships.list`. Members are added directly by updating `/etc/group`

### Home Directory Data

#### Backup

Usage: `aptcarry --backup-home`

Following actions are executed for backup:

1. For each user, the contents of home directory are archived using TAR + GZIP/XZ and saved to file  `<basepath>/home/files/<username>/data.tar.gz`. A full backup is created every time (the extension is `.xz` when XZ compression is selected). The pipeline status and compressed archive integrity are checked before publishing the temporary archive. Close browsers and other applications writing to the home directory before backup. If `tar` reports changed files and exits unsuccessfully, the backup is marked failed. Unix sockets may still be skipped with a warning. For ordinary home backups, all selected users are staged together in a unique private directory. After archive verification and synchronization, the complete generation is published using atomic Linux directory exchange. The previous generation is retained in `<basepath>/home/.home-generation-*`; deselected users are not included in the new active `home/files/` directory. Failure before publication preserves the active generation. If publication was interrupted and its outcome is uncertain, both generations are retained for inspection. The filesystem must support atomic directory exchange, and retained generations consume extra disk space. Redistribution mode uses per-archive publication. Keep independent backups: this is not a transaction across all backup components.

2. Backups can be created for specific users with option `--users <user1,user2...>`. Specify a comma-separated list of user logins without space.

3. Some directories are excluded by default to save space and avoid issues after restore.

   ```
   ~/.thumbnails
   ~/.cache
   ~/.dbus
   ~/.gvfs
   ~/.config/dconf/user
   ~/.local/share/Trash
   ~/.local/share/trash
   ~/.mozilla/firefox/*.default/Cache
   ~/.mozilla/firefox/*.default/Cache2
   ~/.mozilla/firefox/*.default/OfflineCache
   ~/.mozilla/firefox/*.default/startupCache
   ~/.opera/cache
   ~/.kde/share/apps/kio_http/cache
   ~/.kde/share/cache/http
   ~/.gksu.lock
   ~/.temp
   ~/.xsession-errors*
   ~/.Xauthority
   ~/.ICEauthority
   ~/.sudo_as_admin_successful
   ```

4. You can specify a text file with names of additional files and directories to be excluded from backup. For example, `aptcarry --backup-home --exclude-from 'exclude.txt'`

  Sample file:
  ```
  .steam
  .java
  ```
  Paths should be relative to user's home directory. It will be applied to every user's home directory. Do not specify full paths, or paths specific to a user.

5. Hidden files and folders (with names starting with a dot) can be excluded with option `--exclude-home-hidden` . These files and folders contain *user-specific application and system settings*. These can be excluded if you wish to only migrate your data, without migrating your application settings. Its recommended to keep these files and folders since they contain configuration changes that users have made to different applications.

#### Restore

Usage: `aptcarry --restore-home`

Following actions are executed for restore:

1. For each matching target user, the TAR file backup `<basepath>/home/files/<username>/data.tar.gz` (or `.xz`) is validated and extracted into the existing home directory. Ordinary file modes and timestamps are restored subject to archive validation; group and other write bits are removed (for example, `0664` becomes `0644`). Reapply shared write access separately after review. ACLs, extended attributes, SELinux labels, unsupported links and special files are not guaranteed to be preserved.
2. Ownership is recursively updated for the user's home directory, including existing contents. Failure is reported. Ensure the intended accounts already exist and retain an independent backup. For legacy eCryptfs archives, the target must have eCryptfs utilities installed beforehand.
3. Backups can be restored for specific users with option `--users <user1,user2...>`. Specify a comma-separated list of user names without space.

### DConf Settings

dconf database stores application settings for users. AptCarry can backup and restore any changes that were made to default settings. The changes are applied over default settings on the new system.

Note: The dconf database is present as a single file `~/.config/dconf/user` in each users' home directory. This file will be excluded when taking backup of user's home directories.

#### Backup

Usage: `aptcarry --backup-dconf`

Following actions are executed for backup:

1. For each user, dconf settings that are different from defaults are dumped to backup file `<basepath>/dconf/<username>.dconf-settings`

#### Restore

Usage: `aptcarry --restore-dconf`

Dconf settings can be restored only when users are logged-in. The restore operation will copy backup files to each user's home directory and create an autostart entry to restore settings on first user login.

Following actions are executed for restore:

1. Backup file `<basepath>/dconf/<username>.dconf-settings` will be copied to the user's home directory -  `$HOME/.config/aptcarry/dconf.settings`

2. A script is created which will restore the settings from backup file when executed:

    `$HOME/.config/aptcarry/restore-dconf.sh`

3. An autostart entry is created at path `$HOME/.config/autostart/aptcarry_restore-dconf.desktop` which will launch the script after user login.

4. The script will restore the dconf settings and delete the autostart entry when it executes on the first user login.



Note: Only settings changed by the user on the previous system are migrated. These changes are applied over the default settings on the new system.

### Scheduled Tasks (Cron Jobs)

#### Backup

Usage: `aptcarry --backup-cron`

Following actions are executed for backup:

1. For each user, crontab entries are dumped to backup file `<basepath>/cron/<username>.crontab`
2. Script files in system directories `/etc/cron.*` are saved to backup folders `<basepath>/cron/cron.*`

#### Restore

Usage: `aptcarry --restore-cron`

Following actions are executed for restore:

1. For each user, crontab file is replaced from backup file `<basepath>/cron/<username>.crontab`. 
2. Script files are copied from backup folders  `<basepath>/cron/cron.*` to system directories `/etc/cron.*` 
3. Permissions are updated to 644 for files in folder `/etc/cron.d`
4. Permissions are updated to 755 for files in folder `/etc/cron.{daily,hourly,monthly,weekly}`

### Mount Entries

#### Backup

Usage: `aptcarry --backup-mounts`

Following actions are executed for backup:

1. Entries in `/etc/fstab` and `/etc/crypttab` are saved to backup folder  `<basepath>/mounts` . Entries are saved individually as `<mount-point>.fstab` and `<dev-name>.crypttab`. You can delete files for any mount entries that you do not wish to restore.
2. Device names like `/dev/sda1` and `/dev/mapper/sd2_crypt` will be replaced by UUIDs like `UUID=576be21b-3c3a-4287-b971-40b8e8b39823` while saving backup files. This makes the entries portable so that they can be used on other systems where the device names may be different.
3. System mount entries for `/, /home, /boot, /boot/efi` will be ignored since these are system specific, and not applicable to the new system where restore will be executed. Existing entries if any will remain unchanged.
4. `tmpfs` and `bind` mounts will also be saved to backup location
5. When generating an installer for redistribution, all device specific entries are ignored, and only `tmpfs` and `bind` mounts are included.

#### Restore

Usage: `aptcarry --restore-mounts`

Following actions are executed for restore:

1. Backups are created for  `/etc/fstab` and `/etc/crypttab` by moving existing files to  `/etc/fstab.bkup.<timestamp>` and `/etc/crypttab.bkup.<timestamp>`
2. *New entries* in backup folder are *added* to `/etc/fstab` and `/etc/crypttab` .  New entries are determined by comparing field `<mount_point>` for fstab file and `<device-name>` for crypttab file.
3. System mount entries for `/, /home, /boot, /boot/efi ` will remain unchanged
4. All entries are sorted on mount point field before fstab file is written to disk. This ensures that base directories are populated before mounting sub-directories.
5. New entries added to `/etc/crypttab` will have `nofail` appended to `<options>` if not already present. This allows the system to boot successfully even if device is missing at boot time.
6. It's recommended to **review changes** before rebooting the system. Run `sudo aptcarry --list-mounts` to view updated entries after restore completes. Replace the backup files in case of any issues. These backups can be found in `/etc` folder with names - `/etc/fstab.bkup.<timestamp>` and `/etc/crypttab.bkup.<timestamp>`.


### Files & Directories (Advanced)

This option is for advanced users. It will simply backup files and directories and dump them on the target system during restore. Ordinary file permissions and timestamps are retained subject to archive validation, except group and other write bits are removed (for example, `0664` becomes `0644`). Review and reapply shared write access separately. ACLs, extended attributes and security labels are not guaranteed to be preserved.

#### Backup

Usage: `aptcarry --backup-files --add <path>`

Following actions are executed for backup:

1. The file or directory specified by `<path>` will be archived with TAR and saved to backup folder  `<basepath>/files/data`

2. You can add more files and directories by executing this command multiple times. There should be only one `--add <path>` argument per invocation.

3. This is useful for saving files and directories that are not directly supported by AptCarry. For example, you can use the following command to backup virtual machines created by Virt-Manager:

   `aptcarry --backup-files --add "/var/lib/libvirt/images/"`

#### Restore

Usage: `aptcarry --restore-files`

Following actions are executed for restore:

1. Custom archives are validated before extraction to the root filesystem (`/`). Unsafe member paths, links in system archives, unsupported special files and unsafe existing destination paths are rejected. Valid archives may overwrite existing regular files; review their contents and test before restoring. Use `aptcarry --restore-files --dry-run` to validate without extracting.

### Post-Restore Scripts (Advanced)

Scripts can be placed in `<basepath>/scripts` for post-restore actions. They are disabled by default because they can execute arbitrary code. Review every script, then explicitly opt in with `aptcarry --restore-all --allow-scripts` or `aptcarry --exec-scripts --allow-scripts`. Use `--dry-run` to list scripts without executing them.

Scripts will be sorted alphanumerically on file name and executed one by one. Scripts should be numbered or named in the order in which they need to be executed.

Scripts having file name ending with tilde character `~` will be ignored. This can be used to disable individual scripts.

# AptCarry Migration Installer

AptCarry includes `aptcarry-gen`, which is installed with the native package. In GTK, choose **Create Installer**, create the redistribution backup categories, then select **Generate Installer**. The generator creates a self-extracting `.run` migration bundle from the contents of `<basepath>/installer`.

The bundle includes available repository, package selections, local DEB archives, home, mount, icon, theme, font, dconf, cron, custom-file and script backup categories. Redistribution mode intentionally omits package cache, user accounts and groups. Existing local DEB archives, custom-file backups and post-restore scripts from the parent backup are merged into the installer workspace without overwriting newer installer-specific files. Use the Installer page's script checkbox to omit scripts from the generated bundle.

**Target requirement:** the generated bundle contains the backup payload, not the AptCarry runtime. Install the matching AptCarry package on the target Ubuntu/Debian system before running the bundle. The bundle requests administrator access, displays a confirmation prompt, and runs `aptcarry --restore-all --redist`. Use `--dry-run` to validate and preview the restore without applying changes. Generated bundles are owner-only (`0700`) by default because they may contain personal data; change permissions to make a bundle readable or executable by other users only when you intentionally share it.

Post-restore scripts may contain arbitrary commands. They are included as data but are **not executed by default**. Review them before running the generated bundle with `--allow-scripts`. Do not distribute a bundle until you have inspected its home data, custom files, repository definitions and scripts.
### Software Repositories

No changes to backup and restore steps

### Downloaded Packages

Backup and restore is skipped to reduce installer size.

### Installed Packages

No changes to backup and restore steps

### User Accounts

Backup and restore is skipped since the installer is meant for distribution.

### User Groups

Backup and restore is skipped since the installer is meant for distribution.

### Home Directory Data

**Backup**

1. Backup is taken only for current user account from which installer is generated.

2. Data is saved to file  `<basepath>/home/data.tar.gz`

3. Some additional files and directories are excluded by default to avoid sharing personal data. 
   ```
   ~/.bazaar/bazaar.conf
   ~/.gitconfig
   ~/.gnupg
   ~/.ssh
   ~/.config/google-chrome/Default/Login Data
   ```
4. Always use a fresh installation or user account for generating the installer. This ensures that your personal data does not end up in the installer that you are going to distribute.



**Restore**

1. Same backup is restored for all users on the target system. Other steps remain the same.
2. Data will be unpacked to `/etc/skel` so that files are copied to new user accounts created in future.

### Mount Entries

All device-specific entries are ignored in fstab file, and only `tmpfs` and `bind` mounts are included. Crypttab entries will be ignored since they are device specific.

### DConf Settings

**Backup**

1. Backup is taken only for current user account from which installer is generated.
2. Data is saved to file `<basepath>/dconf/user.dconf-settings`

**Restore**

1. Same backup is restored for all users on the target system. Other steps remain the same.

### Scheduled Tasks

**Backup**

1. Backup is taken only for current user account from which installer is generated.
2. Data is saved to file `<basepath>/cron/user.crontab`

**Restore**

1. Same backup is restored for all users on the target system. Other steps remain the same.


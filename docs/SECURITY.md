# Backup safety and security

[Back to README](../README.md)

AptCarry is designed to help migrate Linux systems, not to replace an independent disaster-recovery backup. Please review the following limitations before restoring system data.

## Security and Backup Safety

AptCarry performs operations that may modify system packages, software repositories, user accounts, and configuration files.

> [!WARNING]
> Always maintain an independent backup of important data before performing system restoration. Test migration operations in a virtual machine or non-critical environment whenever possible.

### Repository Migration

Modern APT repository handling on the supported Ubuntu 24.04, Ubuntu 26.04 and Debian 13 targets includes:

- Support for scoped repository signing keys.
- Protection against restoring official distribution repositories.
- Cross-release compatibility checks for scoped repositories.
- Prevention of automatic Ubuntu PPA restoration on Debian.
- Independent verification of installed vendor signing keys.
- Avoidance of automatic global signing-key imports by default.

Legacy repository restoration requires explicit `--legacy-repos` opt-in. Legacy global key operations are unavailable on systems where `apt-key` has been removed.

Deleting a raw backed-up `.list` file does not exclude its scoped manifest entry. Use repository exclusions or remove the corresponding manifest record. Install the matching AptCarry package and its dependencies on the destination before using a generated `restore-all.sh`.

### Non-package and cross-distribution restoration

Data-only mode excludes package operations and post-restore scripts, but still permits privileged account, mount, cron and configuration changes. Select only necessary categories; prefer a home-only trial before attempting broader migration. Verify target users, device identifiers and desktop/application versions. Install prerequisites in advance; encrypted eCryptfs restore no longer attempts package installation. Existing home ownership correction can affect all contents of the target user's home. Metadata and security-label preservation are not guaranteed. Generated scripts must be inspected, especially when reusing a backup directory.

### Guided GTK review boundaries

The guided review summarizes selected categories and users, destination host and reported storage. It does not estimate required backup size, perform a dry run, verify archive contents or certify compatibility. Repository source-OS metadata is unverified and may describe only one category. Local GUI history and completion status are not proof of archive integrity; inspect detailed logs and test restoration. Home-generation listing is read-only and does not provide automated rollback. Scripts remain opt-in; inspect them before execution.

### Home Backups and Archive Safety

Close browsers and other applications that write to the home directory before backing up. A failed archive pipeline or compression check is reported as a backup failure instead of publishing the incomplete temporary archive. Socket warnings may still occur. For ordinary home backups, AptCarry stages all selected users in a private sibling directory, verifies each archive, synchronizes files, and publishes the completed generation using an atomic Linux directory exchange. A failed generation leaves the active backup untouched; the previous generation is retained under a hidden `.home-generation-*` directory inside `home/`. This requires filesystem support for atomic directory exchange, and retained generations consume disk space. Redistribution mode uses per-archive publication. This is not a transaction across all backup categories, nor a substitute for independent backups.

Custom file restoration validates archive paths and members before extraction. System archives containing links or unsupported special files are rejected. Post-restore scripts are disabled by default and require explicit `--allow-scripts` opt-in after review.

### Backup Privacy

Backup archives and directories may contain personal information, application settings, account data, and other sensitive files.

New backup files containing user/group account data, mount entries, repository definitions and cron data are created with owner-only permissions. Existing sensitive backup trees are tightened only after argument validation when an eligible, non-dry-run command using the selected backup layout runs with administrator privileges. Commands such as `--list-installed`, dry runs and other backup directories do not trigger or receive this protection. This protects backup contents from other local users; it does not encrypt them.

Restore preserves existing ownership and permission metadata for selected account/configuration files and `/etc/fstab`, subject to credential handling. `/etc/crypttab` is written as `root:root` with mode `0600`; `/etc/fstab` is made more restrictive when restored entries contain inline credentials. Cron restore normalizes `cron.d` files to `root:root` mode `0644`, other cron scripts to `root:root` mode `0755`, and the top-level cron directories to `root:root` mode `0755`. This can make a previously private cron file readable by other local users, so do not assume restrictive cron permissions survive restore. Repository restore rejects source entries with embedded username/password credentials and directs users to protected APT authentication. These safeguards do not make an untrusted backup safe to restore.

Backups are not encrypted by default. Store them securely and review their contents before sharing or transferring them.

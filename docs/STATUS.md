# Project status

[Back to README](../README.md)

AptCarry is at the development stage (`1.0.0~dev4`). The supported build targets are Ubuntu 24.04 LTS, Ubuntu 26.04 LTS and Debian 13 (AMD64). No other distribution family or derivative is a supported target. Stable approval remains blocked until full migration validation and licensing checks are complete.

| Area | Current status |
| --- | --- |
| Native builds | Ubuntu 24.04, Ubuntu 26.04 and Debian 13 AMD64 package builds share one native distribution matrix. PR #14's required native build/regression jobs completed before merge; later workflow refactoring is being validated on PR #15. |
| Backup privacy | New sensitive user/group, mount, repository and cron backup files are owner-only. Existing sensitive backup trees are tightened only after validation by an eligible, non-dry-run command using the selected backup layout with administrator privileges; unrelated commands, dry runs and other backup directories are unaffected. |
| Restore permissions | Restore preserves metadata for selected account/configuration files and `/etc/fstab`, subject to credential handling. `/etc/crypttab` is written as `root:root` mode `0600`; cron restore normalizes cron.d files to `root:root` mode `0644`, other cron scripts to `root:root` mode `0755`, and the top-level cron directories to `root:root` mode `0755`. Existing restrictive cron permissions may not survive restore; inline mount credentials cause `/etc/fstab` to be made more restrictive. |
| Repository restore | Embedded username/password credentials are rejected; protected APT authentication is the recommended alternative. |
| Backup selection | Selections are persisted in the user's configuration directory and passed explicitly. Operations stop when selections cannot be saved or the supplied backup is missing, empty or invalid. |
| GTK restore loading | Administrative access is requested only when the backup cannot be read; failed loading is reported rather than displayed as an empty selection. |
| Guided GTK workspace | Overview, profiles, category review, storage summary, history, progress, terminal and logs are implemented. Full interactive desktop and privileged round-trip testing remain outstanding. |
| Home generations and logs | Atomic publication for ordinary home generations and bounded private operation logs are implemented; filesystem limitations, retention and abrupt termination still require care. |
| CI workflows | Five workflows: Build and test (native matrix and regression gate), Release (four-asset test/public bundles), Test release (manual branch/architecture DEB bundle with 73-hour verifier), CodeQL and Code quality. Third-party actions are pinned to commit SHAs. |
| Installer generation | The package installs `aptcarry-gen` for self-extracting migration-bundle generation. This is not a universal cross-distribution installer. |
| Artwork and attribution | 27 replacement UI SVGs and the restored original application icon are present. The original icon's individual provenance remains unresolved. |
| Licensing | Native dependency evidence has been collected for the three build targets. Free-form notice interpretation and exact-release clearance remain pending. |
| Full migration | Not certified. Complete backup/restore round trips, failure injection, low-space and interrupted-operation testing remain required. |

PR [#14](https://github.com/Sumon-Kayal/aptcarry/pull/14) merged as [`ce81445`](https://github.com/Sumon-Kayal/aptcarry/commit/ce81445b1431a227d35ec29f75c4a026ac2b9ca9). Its automated checks passed for the Ubuntu 24.04, Ubuntu 26.04 and Debian 13 targets, along with the configured regression and security checks. CodeRabbit did not complete an independent full review of the final rapid-commit state; do not describe that as a completed review.

See [release policy](../RELEASES.md), [regression review](../REGRESSION-REVIEW.md), [license audit](legal/AUDIT.md) and [current CI](https://github.com/Sumon-Kayal/aptcarry/actions). Historical reports describe only the commits and tests they explicitly identify; they are not certification of the current branch.

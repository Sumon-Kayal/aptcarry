# Upstream reference review

AptCarry remains a Vala/GTK3 application. This review uses the seven source ZIP snapshots supplied by the maintainer; their precise upstream commit IDs have not been established. The existing Aptik-derived source notices remain intact. The new code adapts design patterns rather than copying entire external implementations.

| Reference | Source inspected | Decision |
| --- | --- | --- |
| [Aptik](https://github.com/teejee2008/aptik) | `src/Utility/Console/TeeJee.Logging.vala`, `AppLock.vala` | Extend the inherited logger and preserve its public interface. Do not reuse the PID-file lock without race-condition review. |
| [Timeshift](https://github.com/linuxmint/timeshift) | `src/Utility/TeeJee.Logging.vala`, `src/Gtk/RsyncLogBox.vala`, `RsyncLogWindow.vala`, `RsyncSpaceCheckTask.vala` | Persistent diagnostics and GTK log viewing/export. Space estimation and safe operation locking remain future work. |
| [MintBackup](https://github.com/linuxmint/mintbackup) | `usr/lib/linuxmint/mintbackup/mintbackup.py` | Adopt partial-archive naming and publication only after successful verification. Do not copy its legacy extraction logic. |
| [Restic](https://github.com/restic/restic) | `cmd/restic/cmd_backup.go`, `cmd/restic/cmd_check.go` | Model failed backups as failures, retain old data, and plan independent verification. No Go backend incorporated. |
| [Pika Backup](https://gitlab.gnome.org/World/pika-backup) | `pika-backup-common/src/config/history.rs`, `src/borg/log_json.rs` under that crate | Bounded diagnostic history and separate status/progress concepts. Per-file output cap implemented; searchable history and retention remain pending. |
| [Debark](https://github.com/inferops/debark) | `core/install/evidencelog.go`, `api/schema/manifest.v1.schema.json` | Local operation evidence and future versioned manifests. No Go code or manifest schema copied. |
| [APT Offline](https://github.com/rickysarraf/apt-offline) | `tests/test_download_checksum.py` | Require integrity verification before accepting downloads in a future offline-package implementation. No package resolver ported yet. |

## Credits and attribution

| Project | Authors and community | Contribution to AptCarry's development |
| --- | --- | --- |
| [Aptik](https://github.com/teejee2008/aptik) | Tony George and Aptik contributors | Original inherited migration engine, GTK frontend and logging infrastructure |
| [Timeshift](https://github.com/linuxmint/timeshift) | Tony George, Linux Mint XApp team and contributors | Reference for persistent diagnostics and graphical log viewing |
| [MintBackup](https://github.com/linuxmint/mintbackup) | Clement Lefebvre, Linux Mint team and contributors | Reference for personal-data backup and safe archive publication |
| [Restic](https://github.com/restic/restic) | Alexander Neumann and Restic contributors | Reference for failure handling, backup integrity and verification |
| [Pika Backup](https://gitlab.gnome.org/World/pika-backup) | Sophie Herold, Fina Wilke, Small Mammal Collective and Pika Backup contributors | Reference for bounded diagnostics and backup history |
| [Debark](https://github.com/inferops/debark) | InferOps and Debark contributors | Reference for operation evidence, manifests and planned offline bundles |
| [APT Offline](https://github.com/rickysarraf/apt-offline) | Ritesh Raj Sarraf and APT Offline contributors | Reference for planned offline APT migration and download verification |

Names are based on the supplied snapshots' AUTHORS, copyright, Cargo workspace metadata, README and project identifiers. These acknowledgments distinguish inherited code from design references; they do not assert direct contributions or endorsement. Preserve original notices and applicable license texts for any future direct code imports.

## Implemented in dev3

- Private root-owned operation logs under `/var/log/aptcarry/` for privileged backup/restore/remove/script operations, with UTC timestamps and INFO/WARNING/ERROR records. Each operation file is capped at 2 MiB, reserving space for the truncation warning and final normal-return status; debug command text is not written by default. Normal command exit records success/failure. Abrupt exit may leave no final status. External subprocess output and GTK-only events are not comprehensively captured.
- GTK Logs page exports its displayed terminal scrollback through an explicit Save Logs action. Root operation files are separate and can be inspected by an administrator. No automatic upload; logs can still contain sensitive data and should be reviewed before sharing.
- Home backup initialization preserves existing files. Ordinary home backup generations stage all selected users, verify compression, and use atomic directory exchange to publish the complete generation, retaining the prior generation separately. Redistribution mode uses per-archive publication. This is not a fully transactional whole-system backup engine; independent backups remain necessary.

## Dev4 follow-up

Non-package migration separates selected backup/restore categories from package repositories, caches and package selections, and suppresses the combined restore network precheck when those package operations are excluded. The inherited Pacman and DNF/YUM backends remain. No offline APT resolver or new third-party implementation has been imported; the non-Debian guide describes experimental source builds, not expanded release support.

## License review

See the [Third-party licenses and notices subsection of Acknowledgements](docs/ACKNOWLEDGEMENTS.md#third-party-licenses-and-notices) for the consolidated license inventory, upstream copyright credits, Debark engine and GUI NOTICE links, and the retained Aptik LGPL text.

The seven supplied archives were reopened and their 26 README documents (seven root README files and 19 nested README documents) checked for licensing and attribution. Related LICENSE, COPYING, AUTHORS, NOTICE, Debian copyright, Cargo metadata, AppStream declarations, SVG metadata and selected source headers were checked. The dedicated acknowledgements guide includes the separate Creative Commons metadata/artwork terms, Debark trademark policy, APT Offline mixed GPL headers, and the Timeshift icon-font provenance limitation.

| Snapshot | Evidence checked for credits and licenses |
| --- | --- |
| aptik-master.zip | README.md; AUTHORS; COPYING; LICENSE.md; debian/copyright |
| timeshift-master.zip | README.md; AUTHORS; debian/copyright; debian/com.linuxmint.timeshift.metainfo.xml; icons/README |
| mintbackup-master.zip | README.md; debian/copyright (README says GPLv2; copyright grants version 2 or later) |
| restic-master.zip | README.md; LICENSE (BSD-2-Clause) |
| pika-backup-main.zip | README.md; Cargo.toml; LICENSE; data/app.metainfo.xml.in; data/org.gnome.World.PikaBackup.Source.svg |
| debark-main.zip | README.md; gui/README.md; LICENSE; NOTICE; TRADEMARK.md; gui/LICENSE; gui/NOTICE; gui/packaging/copyright; gui/packaging/metainfo/io.github.inferops.Debark.metainfo.xml |
| apt-offline-master.zip | README.md; LICENSE; apt-offline; apt_offline_core/AptOfflineCoreLib.py; apt_offline_core/AptOfflineLib.py |

This is a reference-source review, not a complete transitive dependency or inherited-asset audit. No Restic or Debark implementation is bundled by the dev3 adaptations. Component-specific and dependency licenses must be verified separately before any future direct imports. No third-party source files or assets are vendored by this change.

## Deferred

Full JSON/JSONL logging, log rotation and historical GTK browsing; transaction-wide commits and rollback across backup categories beyond ordinary home generations; disk-space checks, retention policy and concurrency locks; checksum manifests; dependency-aware native Debian package bundles. Implement and test independently before promoting beyond development status.

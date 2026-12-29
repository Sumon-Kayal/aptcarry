# Feature regression review — dev3 and dev4

Reviewed branch `fix/donation-and-logs`, code baseline [92f6eec](https://github.com/Sumon-Kayal/aptcarry/commit/92f6eec330ef5db47fed97efffc8cb87705abea8), compared with `main` (1bfa350c364ec84e72c84872691e8f444f242204). The audited package artifacts were built from 7f82aa553c3cd37b714277cf4f8e4871e00d97c8; the subsequent seven Vala changes were comment-only license notices. This is a feature regression assessment, not an end-to-end migration certification.

## Confirmed tests

- [Run 48514254445](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48514254445): Noble, Resolute and Trixie native compilation, package installation, 20 repository tests plus two artwork tests, executable/desktop checks, license evidence collection and upload all passed.
- CodeQL run [48514267482](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48514267482) passed on the same artwork-enabled commit.
- Verified the checksum and extracted the Trixie package artifact 16386133666. Ran its shipped Python archive helper against isolated temporary fixtures. Twelve assertions passed: valid archive dry run without writes; gzip and XZ content round-trip; rejection of traversal, absolute paths, hard links, FIFOs, escaping symbolic links, duplicate member paths, existing destination symbolic links and symbolic-link archive inputs; private directory/file permissions. These test the archive helper, not the full Vala backup pipeline.
- The local container lacks libgee and VTE runtime libraries, so neither a full CLI run nor a graphical session could be tested locally. CI installation/version tests provide narrower evidence.

## Feature matrix (original reviewed snapshot)

| Feature | Evidence |
| --- | --- |
| Modern APT repository inventory, scoped keys, release safeguards | Existing automated regression suite passed |
| Native CLI/GTK package | Built and installation-verified on 3/3 |
| New SVG assets | Set/structure/license tests passed, 29 shipped files; visual layout not tested |
| Archive extraction and private permissions | Twelve isolated helper checks passed |
| Home backup and old archive retention | Source review only; full pipeline failure injection and restore needed |
| GTK Logs refresh/copy/save and donation link | Source present, compilation passes; interaction test pending |
| Persistent administrative logging | Source present, compilation passes; actual logging, cap/exit marker, error paths need test |
| Package selection/cache, users/groups, mounts, cron, icons/themes | Existing feature paths remain, no full runtime round-trip |
| Fonts-only and dconf-only restore | Known inherited defects, below |
| Full system migration | Not verified |

## Historical source-level defects (present on main as well)

1. `AptCarryConsole.restore_fonts()` checks `BackupType.ICONS` rather than `BackupType.FONTS`, causing valid font-only backups to be rejected when the icons directory is absent.
2. `restore_dconf_settings()` checks `BackupType.MOUNTS`, not dconf. `check_backup_dir_exists()` has no `BackupType.DCONF` switch case even though the enum contains DCONF. A dconf-only restore can therefore fail its unrelated directory check.

These are inherited defects, not demonstrated regressions introduced by the license/asset changes. No destructive system restore was attempted. No feature logic was modified by this review.

## Original risk areas (before subsequent fixes)

- Existing home archives are retained by initialization and published after compression verification; user-directory/exclude-list handling still merits fault injection and permission review. The custom archive path still uses a predictable .temp filename. Test interruption, insufficient disk space, empty selections, simultaneous processes, and restore to a disposable user.
- Persistent logging uses a 2 MiB per-file cap; a final status may be absent when the cap has been reached or an operation exits abruptly. Rotation and full subprocess capture remain pending.
- GTK export, terminal scrollback, icon fallback and theme rendering require a real or virtual graphical session test.
- Build/installation success and static review cannot establish that all privileged migrations are regression-free.

## Follow-up validation — dev3

The original findings above describe the earlier reviewed snapshot. Subsequent commits implement the following corrections:

| Finding | Follow-up |
| --- | --- |
| Font and dconf category checks | Fixed in [9302f89](https://github.com/Sumon-Kayal/aptcarry/commit/9302f8920fafca6d6e7d8380f9ed315e7d92ad23) |
| Mixed and stale home archives | Ordinary selected-user generations stage and publish atomically; older generations are retained separately |
| Log cap and final status | Reserved space for warning and final status on normal return |
| Predictable custom archive temporary filename | Replaced with unique non-clobbering partial paths |
| Interrupted publication | Cleanup checks generation identity; uncertain outcomes retain both directories |
| Original application icon | Restored from main; exact blob identity tested separately |

[Native build 48517815556](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48517815556) passed after backup fixes. [Native build 48518736800](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48518736800) passed after the original icon and documentation changes. All three target jobs passed compilation, installation and regression checks. The dev3 suite contained 20 repository, 3 artwork and 6 backup/log test methods. The additional archive-helper checks above were performed on the earlier Trixie artifact, not repeated on every later build.

At the time of this follow-up, the release remained dev3. Full privileged backup/restore, GTK interactions, concurrency, interruption and low-space testing remain necessary. Atomic directory exchange requires filesystem support and retained generations consume space. Log rotation and complete subprocess capture remain outstanding.

## Follow-up validation — dev4

PR #7's final dev3 commit [f090cc2](https://github.com/Sumon-Kayal/aptcarry/commit/f090cc2f924ba8ff843744382f526c50fedc81d1) was merged as [1ec872a](https://github.com/Sumon-Kayal/aptcarry/commit/1ec872a898a14c71090dc57221c42fe5f989c806). Initial dev4 entered main as [831a67c](https://github.com/Sumon-Kayal/aptcarry/commit/831a67c47cd39d4b10513f9ded9bd98b531af966); `updatea` adds [b489351](https://github.com/Sumon-Kayal/aptcarry/commit/b489351f5e28e214a92662054f279fd3739afc2d) and the documentation synchronization.

- [Initial dev4 native CI 48524856775](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48524856775) and [CodeQL 48524856781](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48524856781) completed successfully.
- [Follow-up native CI 48526230626](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48526230626) completed all three native jobs successfully at `ccfc50c`.
- Six additional source-level checks cover the network guard, data-only skip flags, generated script scope, eCryptfs package installation removal, gzip/xz theme discovery and font backup status propagation. The suite has 35 test methods. These checks are not actual offline restore tests.
- The GTK non-package shortcut, home restore reporting, font and theme restore reporting require interactive and privileged round-trip testing. Theme archive safety, full home ownership handling, ACL/xattr/SELinux metadata, account layout differences, cron semantics and cross-family restores require independent verification. No native Arch or Fedora build is claimed.

## Host-aware GUI follow-up — dev4

Native runs [48528109152](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48528109152) and [48528594726](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48528594726) passed all three distribution jobs. The latter includes four new compatibility tests (compiled family classifier, backend guards, GUI selection source checks and Arch zstd cache filters), bringing the suite to 39 methods. The separate experimental Linux GUI smoke workflow (since removed) builds on Arch and Fedora and exercises window startup and sidebar construction under X11 as an unprivileged user. It is not a test of PolicyKit authorization, Wayland interaction, package restoration or privileged cross-distribution migration. Those tests remain outstanding. Fedora repository and cache operations are explicitly unavailable; other unrecognized Linux families expose only compatible non-package categories.

The initial Arch/Fedora run [48529024712](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48529024712) compiled and installed both programs and passed 39 tests in both containers. GUI startup exited with status 1 before the smoke marker. Source inspection identified startup of a pkexec shell in /root and application termination when that shell exited. The follow-up starts an ordinary user shell, retains explicit per-operation pkexec calls, keeps GTK open when the shell exits and uses a private temporary status file. A fifth GUI regression test covers this privilege boundary; subsequent native and X11 startup runs must pass before claiming validation.


## Guided GTK workspace follow-up — dev4

At [5220796](https://github.com/Sumon-Kayal/aptcarry/commit/52207962b04898258789df8e60b944daa94fc8bc), [native CI 48534240046](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48534240046) and [Arch/Fedora GUI CI 48534240042](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48534240042) completed successfully. These results cover native build/test and experimental source-build/X11 capability smoke checks, not end-to-end privileged migration.

The workspace adds grouped searchable navigation, host and storage summaries, profile-based category selection, backup/restore review, selected users, optional XZ/custom backup path, bounded local GUI history and read-only home-generation listing. Progress reports command completion rather than per-category completion or estimated remaining time. The latest fixes handle empty history on startup and preserve restore-side custom file selection separately from backup-path controls. The suite retains 40 source/helper test methods; the GUI workflow separately exercises startup and capability smoke checks. Full interactive desktop, PolicyKit authorization, Wayland and privileged backup/restore testing remain outstanding.


## Donation removal — dev4

The inherited terminal donation button, dialog and PayPal/Patreon links, unused About donations field and donation SVG have been removed. The release-information dialog, original contributor attribution and existing license notices are retained. The current artwork inventory contains 27 replacement UI SVGs plus the original application icon. A source-level regression test checks for the removed dialog, icon and payment-link markers, bringing the suite to 41 methods. Earlier test evidence and artwork counts refer to their reviewed snapshots; this change requires fresh build and GUI validation.


## Regression gate and platform documentation — dev4

The new native regression gate requires every selected build to pass its configured checks. Installed-package jobs and experimental Arch/Fedora source-install jobs check CLI command availability and real GTK X11 startup, profiles, navigation, search and terminal exit status. Debug-only jobs run the source/helper suite and compile binaries; they do not run the installed GUI smoke contract. The expanded checks have not yet been validated by completed CI. Public releases require all three native targets, both experimental GUI jobs and the existing tag/version approval checks. Manual candidate builds can select any native target or pair without publishing. Repository branch protection is separate and remains to be configured. The CLI help and manuals now distinguish experimental package-selection backends from repository/cache support; no migration behavior was changed by the documentation synchronization.


## Seven-file release bundle and universal installer — dev4

Full test and tagged public releases share one assembly workflow. It requires three independent Debian-family package builds, experimental Arch/Fedora 45 native package installation and GUI regressions, three source archives, and a universal AMD64 AppImage. Arch and Fedora binaries are internal installer inputs, not separate public release assets. The installer has two non-destructive selection tests (43 source/helper test methods overall), and the build smoke checks extraction and host selection. Full authenticated installer execution, FUSE and desktop interaction across every target, migration round-trips, and exact runtime licensing evidence remain to be validated.


## Post-merge security and documentation follow-up — PR #14

PR [#14](https://github.com/Sumon-Kayal/aptcarry/pull/14) merged as [`ce81445`](https://github.com/Sumon-Kayal/aptcarry/commit/ce81445b1431a227d35ec29f75c4a026ac2b9ca9). The merged changes include:

- Owner-only permissions for newly created sensitive user/group, mount, repository and cron backup files; existing sensitive backup trees are tightened only after validation by eligible, non-dry-run commands using the selected backup layout with administrator privileges.
- Preservation of metadata for selected account/configuration files and `/etc/fstab`, subject to credential handling. `/etc/crypttab` is written as `root:root` mode `0600`; cron restore normalizes cron.d files to `root:root` mode `0644`, other cron scripts to `root:root` mode `0755`, and the top-level cron directories to `root:root` mode `0755`, so existing restrictive cron permissions may not survive restore.
- Explicit persistence and validation of backup selections, with fail-closed handling for unsaved, missing, empty or invalid selections.
- Rejection of repository restore entries containing embedded username/password credentials.
- GTK restore loading that requests administrative access only when needed and reports load failures rather than presenting an empty list.

The PR's configured Ubuntu 24.04, Ubuntu 26.04 and Debian 13 native jobs and the repository's configured regression/security checks completed successfully on the reviewed PR head before merge. These automated checks are not full privileged backup/restore round trips. CodeRabbit skipped the final rapid-commit review; no independent full CodeRabbit review is claimed here.

The supported release matrix is now limited to Ubuntu 24.04, Ubuntu 26.04 and Debian 13 (AMD64). Earlier sections describing experimental Arch/Fedora GUI smoke tests, source builds or installer payloads are historical records of those development snapshots, not current support or release targets. The current public release bundle contains three DEB packages, one source archive and a SHA256SUMS manifest; no universal AppImage is produced.

No complete system migration certification is implied. Disposable-VM round trips, interruption and low-space fault injection, and interactive privileged GTK testing remain outstanding.


## Post-merge maintenance and CI follow-up — PR #16

PR [#16](https://github.com/Sumon-Kayal/aptcarry/pull/16) merged into `main` as [`acb9cb9`](https://github.com/Sumon-Kayal/aptcarry/commit/acb9cb954fa376a8c2e35c3d96044d226d108ad8). The merge includes GTK/GLib/VTE API modernization, asynchronous VTE shell spawning, queued terminal input until the PTY is ready, explicit spawn-failure handling, multi-monitor window-position restoration (including monitors with negative coordinates), safe handling of `/proc/PID/cmdline` files without a trailing NUL, build diagnostics and regression-workflow fixes.

The four configured PR checks—Build and test, CodeQL, Code quality and Regression test bot—passed before merge. This confirms the configured automated checks on the merged PR; it does not replace interactive GTK/Wayland testing, terminal behavior testing on physical desktops, privileged backup/restore round trips, failure injection or full migration certification. The earlier sections above remain historical records of their explicitly named snapshots and test runs.

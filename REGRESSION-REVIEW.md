# Feature regression review — dev3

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

[Native build 48517815556](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48517815556) passed after backup fixes. [Native build 48518736800](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48518736800) passed after the original icon and documentation changes. All three target jobs passed compilation, installation and regression checks. The current suite contains 20 repository, 3 artwork and 6 backup/log test methods. The additional archive-helper checks above were performed on the earlier Trixie artifact, not repeated on every later build.

Release remains dev3. Full privileged backup/restore, GTK interactions, concurrency, interruption and low-space testing remain necessary. Atomic directory exchange requires filesystem support and retained generations consume space. Log rotation and complete subprocess capture remain outstanding.

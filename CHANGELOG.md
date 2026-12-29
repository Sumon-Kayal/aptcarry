# Changelog

## Unreleased

- Consolidate the Ubuntu 24.04, Ubuntu 26.04 and Debian 13 package jobs into a single native distribution matrix; keep full release assembly in `release.yml` and retain independent CodeQL and code-quality workflows. Remove redundant release wrapper workflows.
- Add a dedicated manual `test-release.yml` workflow with branch and architecture selection, regression tests, native DEB packaging, a `.tar.gz` bundle, archive and inner SHA256 checksums, and an exact 73-hour expiry verifier. GitHub artifact storage is configured for four days because retention is day-granular; ARM64 is experimental and not a supported release target.
- Pin third-party GitHub Actions to verified release commits and synchronize the README, build, installation, release and project-status documentation with the five-workflow layout.
- Keep the Release workflow's four deliverables (Ubuntu 24.04/26.04 and Debian 13 DEBs plus a complete source tar.gz) for test-artifact and public-release modes; preserve tag and approval checks.
- Require immutable source checkout, tag revalidation and GPG signing of the four-asset checksum manifest through isolated GitHub Actions signing secrets. The separate Test release workflow remains unsigned.

- Remove Fedora, Arch and universal AppImage support. The only supported targets are Ubuntu 24.04, Ubuntu 26.04 and Debian 13 (AMD64).
- Create new sensitive backup files with owner-only permissions; conditionally tighten existing sensitive backup trees only when an eligible, non-dry-run command using the selected backup layout runs. Preserve metadata for selected restore targets with documented mount and cron exceptions; reject embedded repository credentials, validate persisted backup selections and report GTK restore-load failures (PR #14).

## 1.0.0-dev4 — development (2026-12-10)

- Add `--data-only` and a GTK shortcut to exclude package migration; retain current native OS targets and inherited backends.
- Scope combined restore internet checks and backup/restore command dependency checks; preserve restore script options and user selection.
- Require preinstalled eCryptfs utilities rather than automatically installing packages during encrypted home restoration.
- Recognize both gzip and xz theme archives; propagate theme, icon and font operation failures and check home restoration results.
- Add six source-level regression checks for non-package migration, bringing the suite to 35 test methods. Native dev4 CI passed on all three targets; full privileged and cross-distribution runtime validation remains pending.
- Historical dev4 documentation described experimental Arch and Fedora source builds; those platforms have since been removed and are not supported targets.
- Detect host Linux families from os-release, expose available GTK categories and preserve selections across interface modes. Disable unsupported Fedora repository/cache paths and avoid package cache operations when excluded.
- Historical dev4 work added host-aware category selection and temporary cross-family smoke tests. The experimental Arch/Fedora support and tests have since been removed; only the three native Debian-family targets remain supported.

- Redesign the GTK workspace with an overview, grouped searchable navigation, guided backup/restore profiles, selected-user and XZ controls, optional custom backup path, and pre-execution review.
- Add storage information, cautious repository source-OS display, bounded local operation history, read-only home-generation listing, indeterminate progress, keyboard shortcuts and terminal/log access. Keep scripts opt-in and preserve restore selection independently of custom backup path controls; fix startup with empty history.
- At [5220796](https://github.com/Sumon-Kayal/aptcarry/commit/52207962b04898258789df8e60b944daa94fc8bc), the three native build/test jobs completed successfully. Historical experimental GUI smoke evidence is not a supported-platform claim and is not part of the current release matrix.

- Keep the root GPLv3 LICENSE as the sole repository-level license document; relocate the inherited LGPL text and provenance audit under `docs/legal/` without changing any license grants or notices.

- Remove inherited donation button, payment dialog, PayPal/Patreon destinations, About donation section and donation artwork. Preserve original contributor credits and license notices. Add donation-free source regression coverage (41 test methods; 27 replacement UI SVGs plus the original application icon remain).

- Add installed CLI feature contracts, GTK workspace/navigation smoke coverage in Easy, Advanced and Expert modes, critical-error detection, diagnostic logs and a fail-closed CI regression gate. Manual build dispatch supports individual native targets, pairs or all, with packages/debug/both; release dispatch supports test artifacts and gated full-matrix publication.

- Synchronize system requirements, installation and source-build instructions, CLI help and manual with host-dependent package backends. Clarify that APT is not required for non-package migration and that Fedora/RPM repository/cache operations are unavailable.



- Harden release trust boundaries: remove caller-controlled checkout refs, bind builds to the triggering commit, disable Actions caches, and require tag-only publication from default-branch history.
- Retire the legacy Jammy development build. Keep the three supported DEB targets and all regression gates.
- Standardize all GitHub-hosted jobs on `ubuntu-latest` and isolate each native DEB and debug build in its matching distribution container; preserve release targets, regression gates and signing.

## 1.0.0-dev3 — development (2026-12-10)

- Remove nine obsolete packaging, metadata and helper files; retain the native Debian builder, APT-managed uninstallation and the GTK JSON helper.

- Replace historical UI artwork with 28 GPL-3.0-or-later SVGs and remove obsolete screenshots; restore the original main-branch application icon at the maintainer's request, with its individual provenance still open. Add artwork regression tests and ensure the SVG loader is installed.
- Simplify the README and separate installation, usage, build, safety, status and acknowledgements guides.

- Adopt the fixed Debian-native release policy and synchronize public CLI, GTK and Debian package versions.
- Mark development, alpha, beta and release-candidate tags as GitHub prereleases; require version-specific approval for stable publication.
- Historical partial backup functionality was observed on Linux Mint; Linux Mint is not a supported target. Full migration verification remains pending.
- Adapt inherited logging for private, bounded per-operation administrative log files and add explicit GTK log export.
- Stage ordinary home backups as a complete selected-user generation, verify archives, synchronize files and publish atomically on supported Linux filesystems. Retain previous generations separately; redistribution mode retains per-archive publication.
- Reserve space within the 2 MiB operation log limit for the truncation warning and final normal-return status.
- Correct font and dconf restore category checks and add the missing dconf directory mapping.
- Replace predictable custom archive temporary filenames with unique, non-clobbering partial files.
- Restore seven inherited Vala license notices and add native dependency evidence collection; retain unresolved icon provenance and free-form copyright interpretation as stable-release blockers.
- Add six backup/log regression tests and a separate original-icon identity test; the suite contains 29 test methods.
- Review all seven supplied reference projects and document adaptation scope and licensing in `UPSTREAM-REFERENCES.md`.

- Attribute the donation link and donation dialog explicitly to Tony George; retain original donation destinations.
- Add a read-only Logs sidebar page in all GTK modes with Refresh and Copy Logs for current-session terminal output.
- Request `standard::type` alongside `standard::name` in five theme/icon directory enumerations to address GLib-GIO critical warnings.
- Report actual theme and icon archive success or failure.
- Read compressed or uncompressed installer package history directly; warn when unavailable and skip distribution-specific filtering and empty package file-list generation.
- Detect failed home archive pipelines, verify compression integrity before publication and remove unsuccessful temporary archives.
- Ordinary home-generation publication is transactional on supported filesystems; whole-system rollback, log rotation and full privileged failure-injection validation remain pending. Retained generations require additional storage. Keep independent backups.
- Synchronize the README, user manual, package changelog and issue templates with the branch. Runtime migration validation remains outstanding.

## 1.0.0-dev2 — 2026-12-09

- Synchronize with the merged ReAptik source on main, retaining one combined CLI/GTK Debian package.
- Adopt the AptCarry name, SVG launcher icon and isolated executable, configuration, resource and PolicyKit identifiers.
- Port modern Vala/VTE compatibility, deb822 repository support, scoped signing-key migration, Debian archive safeguards and cross-release checks.
- Add 15 repository regression fixtures, a native AMD64 build workflow and manual test-release target selection for Ubuntu 24.04, Ubuntu 26.04 and Debian 13.
- Synchronize application and Debian package versions.
- Preserve original license files, attribution, source notices and upstream release history.
- Ubuntu 24.04, Ubuntu 26.04 and Debian 13 native package builds, installation checks and all 20 regression tests passed on main.
- Fix Debian container packaging by using a private builder-owned staging directory; remove arbitrary checkout-ref inputs and isolate tag publication from source execution.
- Address CodeRabbit review: scoped inventory, private manifest ownership, complete repository coverage, stale dconf restore cleanup, fork release/support links, and installed-package prerequisites for portable restoration.
- Expand repository regression tests from 15 to 20 and rebuild the GitHub README and manual.
- Reject release tags that do not match the Debian changelog version before native builds and publication (CodeAnt review).
- Consolidate six GitHub Actions workflows into Build and test, Release, and CodeQL; retain automatic CI, manual distribution selection, standalone debug binaries and reusable release builds.
- Consolidate root licensing files under one primary GPL-3.0-or-later license, preserve the inherited LGPL text as supplemental material, and align Debian metadata and debug artifacts without changing upstream source notices.
- Upgrade all external GitHub Actions to pinned Node.js 24 releases; the verified main-branch package builds completed without Node.js deprecation warnings.
- Synchronize README, Debian release notes and the graphical About dialog with the primary GPL-3.0-or-later application license and verified CI status.
- Full runtime migration validation remains outstanding.

## Earlier modernization baseline

- Modern4: Debian 13 / APT 3 safeguards.
- Modern3: Ubuntu 24.04 deb822 and repository selection improvements.
- Modern2: Modern Vala/VTE fixes, legacy APT repository behavior behind explicit opt-in.
- Modern1: Initial build and migration safety updates.

The original release history remains in [debian/changelog](debian/changelog).

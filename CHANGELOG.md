# Changelog

## Unreleased

- Complete PR #16 maintenance: modernize deprecated GTK/GLib/VTE APIs, make VTE shell startup asynchronous and queue commands until PTY readiness, report spawn failures, preserve saved window positions across multiple monitors (including negative coordinates), handle `/proc/PID/cmdline` EOF without a trailing NUL, and tighten build and regression-workflow diagnostics. PR #16 merged as `acb9cb954fa376a8c2e35c3d96044d226d108ad8`; its Build and test, CodeQL, Code quality and Regression test bot checks passed.

- Add a dedicated pull-request regression bot that runs the complete Python/Vala regression suite and Python/shell syntax checks on Ubuntu 24.04, Ubuntu 26.04 and Debian 13. Publish per-environment job summaries and retain test logs for diagnosis.
- Modernize deprecated GTK3/GLib/VTE call sites in the CLI and GTK frontend, improve terminal startup handling and secondary-monitor window restoration, and pass compiler debug information to Debian packaging. Document the API-maintenance approach and local build diagnostics; remaining compiler warnings still require review against a fresh build log.

- Add a shared local build logger for `make` and Debian package builds. Stream output to the terminal and timestamped private logs, preserve command exit status, and document log location/configuration.
- Consolidate the Ubuntu 24.04, Ubuntu 26.04 and Debian 13 package jobs into a single native distribution matrix; keep full release assembly in `release.yml` and retain independent CodeQL and code-quality workflows. Remove redundant release wrapper workflows.
- Add a dedicated manual `test-release.yml` workflow with branch and architecture selection, regression tests, native DEB packaging, a `.tar.gz` bundle, archive and inner SHA256 checksums, and an exact 73-hour expiry verifier. GitHub artifact storage is configured for four days because retention is day-granular; ARM64 is experimental and not a supported release target.
- Pin third-party GitHub Actions to verified release commits and synchronize the README, build, installation, release and project-status documentation with the six-workflow layout.
- Keep the Release workflow's four deliverables (Ubuntu 24.04/26.04 and Debian 13 DEBs plus a complete source tar.gz) for test-artifact and public-release modes; preserve tag and approval checks.
- Require immutable source checkout, tag revalidation and GPG signing of the four-asset checksum manifest through isolated GitHub Actions signing secrets. The separate Test release workflow remains unsigned.

- Remove Fedora, Arch and universal AppImage support. The only supported targets are Ubuntu 24.04, Ubuntu 26.04 and Debian 13 (AMD64).
- Create new sensitive backup files with owner-only permissions; conditionally tighten existing sensitive backup trees only when an eligible, non-dry-run command using the selected backup layout runs. Preserve metadata for selected restore targets with documented mount and cron exceptions; reject embedded repository credentials, validate persisted backup selections and report GTK restore-load failures (PR #14).

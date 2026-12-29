# Release policy

AptCarry follows a fixed release cycle. Dates are targets, not permission to ship a build with known data-loss or migration defects.

## Current status

Development version: **1.0.0~dev4**. The only supported build targets are Ubuntu 24.04, Ubuntu 26.04 and Debian 13 (AMD64). PR [#14](https://github.com/Sumon-Kayal/aptcarry/pull/14) merged backup/restore hardening: new sensitive backup files are owner-only, eligible, non-dry-run commands using the selected backup layout conditionally tighten existing sensitive backup trees after validation, repository credentials embedded in source entries are rejected, backup selections are validated and persisted, and GTK restore loading reports failures. Restore metadata preservation is limited to selected account/configuration files and `/etc/fstab`; `/etc/crypttab` is written as `root:root` mode `0600`, while cron restore normalizes cron files to `root:root` modes `0644`/`0755` and the top-level cron directories to mode `0755`. Its configured native, regression and security checks passed before merge. These checks do not establish complete privileged migration correctness. Guided GTK profiles, review, storage, history and progress are implemented. Private CLI operation logging, GTK export, atomic ordinary home-generation publication and corrected font/dconf restore checks are implemented. Full privileged runtime validation, failure injection, log rotation, whole-system transaction recovery and final licensing clearance remain outstanding. PR [#16](https://github.com/Sumon-Kayal/aptcarry/pull/16) is merged into `main` as [`acb9cb9`](https://github.com/Sumon-Kayal/aptcarry/commit/acb9cb954fa376a8c2e35c3d96044d226d108ad8). It includes GTK/GLib/VTE API modernization, asynchronous terminal startup with queued input until PTY readiness, safer terminal spawn-failure handling, multi-monitor window-position restoration, `/proc/PID/cmdline` EOF handling, build diagnostics and regression-workflow maintenance. Its four configured CI checks (Build and test, CodeQL, Code quality and Regression test bot) passed. This is build and automated-test evidence, not certification of interactive GTK behavior or full privileged migration.

Development builds are for testing only.

Approved stable version: none

## Cadence

| Release type | Target cadence |
| --- | --- |
| Development builds | Every two weeks, starting 10 December 2026 |
| Alpha and beta milestones | Monthly during active development, subject to readiness |
| Stable feature releases | Every six months (June and December release windows) |
| Maintenance releases | Monthly when fixes are needed |
| Critical security fixes | As soon as a validated fix is available |
| Distribution compatibility review | Every six months |

Missed quality gates defer publication; they do not justify calling an incomplete build stable. The cadence is a maintainer policy, not an unattended release schedule. Tags are created deliberately after review.

## Native package versions

The authoritative package version is in `debian/changelog`; Debian source format remains `3.0 (native)`. Keep the public CLI and GTK version constants and documentation synchronized. The inherited internal CLI compatibility identifier is separate from the public version. Native versions have no Debian revision suffix. Git tags replace the Debian prerelease tilde with a hyphen.

| Debian version | Git tag | Channel |
| --- | --- | --- |
| `1.0.0~dev3` | `v1.0.0-dev3` | Previous development |
| `1.0.0~dev4` | `v1.0.0-dev4` | Development |
| `1.0.0~alpha1` | `v1.0.0-alpha1` | Alpha |
| `1.0.0~beta1` | `v1.0.0-beta1` | Beta |
| `1.0.0~rc1` | `v1.0.0-rc1` | Release candidate |
| `1.0.0` | `v1.0.0` | Stable |
| `1.0.1` | `v1.0.1` | Maintenance |

All prereleases are published as GitHub prereleases. Do not promote a development build to stable by renaming it.

## Native build matrix

The **Release** workflow's `test-artifacts` mode and public `publish` mode produce the same four deliverables plus `SHA256SUMS`: Ubuntu 24.04 AMD64 DEB, Ubuntu 26.04 AMD64 DEB, Debian 13 AMD64 DEB and complete source tar.gz. The Release workflow assembles both modes and requires all three DEB builds and the source archive to succeed. Manual `test-artifacts` mode uploads an unsigned four-asset bundle without publication. The separate **Test release** workflow instead builds one selected branch and architecture for targeted testing; it is an unsigned test artifact only, does not use the release-signing key, does not publish a GitHub Release and does not expand the supported release matrix. Its `.tar.gz` includes the selected DEB, build metadata, an inner SHA256 manifest and a portable verifier enforcing an exact 73-hour expiry; a detached SHA256 sidecar also protects the archive itself. The GitHub artifact itself has four-day storage retention because Actions retention is day-granular. Public release requires a matching tag and existing approval rules. All four assets produced by either Release mode correspond to the same selected commit. Public releases also include `SHA256SUMS.asc`, a detached OpenPGP signature covering all four deliverables through the checksum manifest. Full migration validation remains outstanding; derivatives are not supported targets.

## Milestones and planned exit criteria

| Version | Exit criteria |
| --- | --- |
| 1.0.0~dev3 | Diagnose partial backups; implement persistent logging and close remaining reliability defects |
| 1.0.0~dev4 | Validate data-only backup and offline restoration, including category failure reporting and portability limitations |
| 1.0.0~alpha1 | Validate ordinary home-generation transactions and extend transactional backup creation, safe retention and failure recovery across other categories |
| 1.0.0~alpha2 | Integrity verification and versioned manifests |
| 1.0.0~beta1 | Native APT/dpkg application migration and offline dependency handling |
| 1.0.0~beta2 | Restore preview and compatibility checks |
| 1.0.0~rc1 | Feature freeze, security review, full migration tests |
| 1.0.0 | First stable release after all gates pass |

## Stable release gates

- All native builds, regression tests and security checks pass.
- Complete backup and restore verified in disposable VMs on each of the three supported targets.
- Verify package, repository, configuration and home-data restoration, failure injection, insufficient disk space, interrupted backup and previous-backup retention.
- No known data-loss, archive-integrity or critical security defects.
- Review release notes, package version, checksums and supported-platform claims.
- Complete the [license and provenance audit](docs/legal/AUDIT.md), including original or demonstrably licensed distributed artwork and exact native dependency copyright evidence. Do not grant stable approval while unresolved redistribution issues remain.
- Record links to actual test evidence and maintainer review in this document for the exact version being released, then change the approval line above to `Approved stable version: X.Y.Z`. Do not approve a version without evidence. The release workflow rejects stable tags without that exact approval line; this is a manual attestation, not proof that runtime tests ran.

No new features after RC; bug fixes, security fixes and documentation corrections only. For local testing use **Build and test** for selected native/debug jobs, **Test release → Run workflow** for a branch/architecture-specific DEB bundle with a 73-hour validity check, or **Release → Run workflow** with `test-artifacts` for the complete unsigned release bundle without creating a public release tag.

## Manual tag selection and release signing

Open **Actions → Release → Run workflow**. Choose `test-artifacts` for an unsigned full test bundle from the selected branch or tag. For a single-architecture, short-lived package, use **Actions → Test release → Run workflow** instead; that workflow does not publish a GitHub Release. Pushing a matching `v*` tag automatically starts the workflow in `publish` mode; it can publish after all checks and signing-environment protections pass. Alternatively, to publish manually, dispatch the workflow on the actual existing version tag (for example `v1.0.0-dev4`) and choose `publish`. The optional `release_tag` input confirms that exact tag; it cannot redirect checkout to another ref. If the UI does not offer tag selection, run `gh workflow run release.yml --ref v1.0.0-dev4 -f release_mode=publish -f release_tag=v1.0.0-dev4`. All reusable jobs check out the triggering event commit; the publication commit must already be an ancestor of the default branch. The tag must match the package version and still resolve to the same commit immediately before publication. Protect release tags from creation, modification and deletion by untrusted actors through repository rulesets. Actions cache access is disabled throughout this pipeline.

Configure the GitHub Actions environment named `release-signing` (Settings → Environments) and add these **environment secrets** (do not store signing credentials as repository-wide secrets):

| Secret | Value |
| --- | --- |
| `RELEASE_GPG_PRIVATE_KEY` | ASCII-armored private OpenPGP signing key or signing subkey export |
| `RELEASE_GPG_PASSPHRASE` | Key passphrase; optional for an unencrypted signing key |
| `RELEASE_GPG_FINGERPRINT` | Full fingerprint of the intended signing key (no spaces) |

Use a dedicated release-signing key. In the `release-signing` environment, set deployment branches and tags to **Selected branches and tags**, add only a **Tag** rule `v*`, and configure required reviewers where supported. Do not allow branch deployments. These repository-side settings are required in addition to workflow checks; YAML cannot enforce who can change repository rulesets or environments. Do not commit key material or enter it in workflow inputs. Signing is performed only in the isolated publication job, after verification of all four assets. Missing or invalid signing credentials or failed signature verification block publication. Manual `test-artifacts` runs do not need the private key. The signature authenticates the checksum manifest, not an embedded native package signature. Distribute the trusted public signing key and fingerprint independently of the release download.

Verify the downloaded release using an independently trusted public key:

```sh
gpg --verify SHA256SUMS.asc SHA256SUMS
sha256sum -c SHA256SUMS
```

Check the expected signing-key fingerprint before installing. The updated manual workflow must be present on the default branch before GitHub can dispatch it normally.

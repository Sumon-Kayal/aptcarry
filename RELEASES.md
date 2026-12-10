# Release policy

AptCarry follows a fixed release cycle. Dates are targets, not permission to ship a build with known data-loss or migration defects.

## Current status

Development version: **1.0.0~dev4**. The data-only migration option and scoped offline restore are implemented; follow-up restore fixes passed [native CI](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48526230626), but privileged runtime validation remains outstanding. At [5220796](https://github.com/Sumon-Kayal/aptcarry/commit/52207962b04898258789df8e60b944daa94fc8bc), [native CI 48534240046](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48534240046) and [Arch/Fedora GUI CI 48534240042](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48534240042) completed successfully. These results cover native build/test and experimental source-build/X11 capability smoke checks, not end-to-end privileged migration. Guided GTK profiles, review, storage, history and progress are implemented. Initial backup operations have been observed to work partially on Linux Mint. Private CLI operation logging, GTK export, atomic ordinary home-generation publication and corrected font/dconf restore checks are implemented. Native builds and automated regression tests have passed; full privileged runtime validation, log rotation, whole-system transaction recovery and final licensing clearance remain outstanding. Donation removal and the expanded regression gate have been implemented; fresh CI validation is pending. Development builds are for testing only.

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

Every full test release and public release produces the same seven deliverables plus SHA256SUMS: Ubuntu 24.04 AMD64 DEB, Ubuntu 26.04 AMD64 DEB, Debian 13 AMD64 DEB, Fedora 45 source tar.gz, Arch rolling source tar.gz, AptCarry-Universal-AMD64.AppImage, and complete source tar.gz. Fedora/Arch internal binary packages are used by the installer, not separately published. Both workflows use the same assembly job and require all three DEB builds, experimental package/GUI checks, source archives and installer checks to succeed. Manual Test release is artifact-only; public release requires a matching tag and existing approval rules. All archives correspond to the same selected commit. Public releases also include `SHA256SUMS.asc`, a detached OpenPGP signature covering all seven deliverables through the checksum manifest. Full migration and derivative validation remain outstanding.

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
- Complete backup and restore verified in disposable VMs on each supported base, plus Linux Mint before claiming Mint runtime support.
- Verify package, repository, configuration and home-data restoration, failure injection, insufficient disk space, interrupted backup and previous-backup retention.
- No known data-loss, archive-integrity or critical security defects.
- Review release notes, package version, checksums and supported-platform claims.
- Complete the [license and provenance audit](docs/legal/AUDIT.md), including original or demonstrably licensed distributed artwork and exact native dependency copyright evidence. Do not grant stable approval while unresolved redistribution issues remain.
- Record links to actual test evidence and maintainer review in this document for the exact version being released, then change the approval line above to `Approved stable version: X.Y.Z`. Do not approve a version without evidence. The release workflow rejects stable tags without that exact approval line; this is a manual attestation, not proof that runtime tests ran.

No new features after RC; bug fixes, security fixes and documentation corrections only. For local testing use the Build and test workflow on a branch without creating a public release tag.

## Manual tag selection and release signing

Open **Actions → Release → Run workflow**. Choose `test-artifacts` for an unsigned test bundle from the selected branch or tag. Pushing a matching `v*` tag automatically starts the workflow in `publish` mode; it can publish after all checks and signing-environment protections pass. Alternatively, to publish manually, dispatch the workflow on the actual existing version tag (for example `v1.0.0-dev4`) and choose `publish`. The optional `release_tag` input confirms that exact tag; it cannot redirect checkout to another ref. If the UI does not offer tag selection, run `gh workflow run release.yml --ref v1.0.0-dev4 -f release_mode=publish -f release_tag=v1.0.0-dev4`. All reusable jobs check out the triggering event commit; the publication commit must already be an ancestor of the default branch. The tag must match the package version and still resolve to the same commit immediately before publication. Protect release tags from creation, modification and deletion by untrusted actors through repository rulesets. Actions cache access is disabled throughout this pipeline.

Configure the GitHub Actions environment named `release-signing` (Settings → Environments) and add these **environment secrets** (do not store signing credentials as repository-wide secrets):

| Secret | Value |
| --- | --- |
| `RELEASE_GPG_PRIVATE_KEY` | ASCII-armored private OpenPGP signing key or signing subkey export |
| `RELEASE_GPG_PASSPHRASE` | Key passphrase; optional for an unencrypted signing key |
| `RELEASE_GPG_FINGERPRINT` | Full fingerprint of the intended signing key (no spaces) |

Use a dedicated release-signing key. In the `release-signing` environment, set deployment branches and tags to **Selected branches and tags**, add only a **Tag** rule `v*`, and configure required reviewers where supported. Do not allow branch deployments. These repository-side settings are required in addition to workflow checks; YAML cannot enforce who can change repository rulesets or environments. Do not commit key material or enter it in workflow inputs. Signing is performed only in the isolated publication job, after verification of all seven assets. Missing or invalid signing credentials or failed signature verification block publication. Test releases do not need the private key. The signature authenticates the checksum manifest, not an embedded native package or AppImage signature. Distribute the trusted public signing key and fingerprint independently of the release download.

Verify the downloaded release using an independently trusted public key:

```sh
gpg --verify SHA256SUMS.asc SHA256SUMS
sha256sum -c SHA256SUMS
```

Check the expected signing-key fingerprint before installing. The updated manual workflow must be present on the default branch before GitHub can dispatch it normally.

# Installation

[Back to README](../README.md)

AptCarry provides one combined CLI and GTK package per native distribution. Choose the matching AMD64 package; do not mix packages from different base releases.

## Supported Distributions

| Distribution | Release | Architecture | Build Status |
| --- | --- | --- | --- |
| Ubuntu | 24.04 LTS — Noble Numbat | AMD64 | Passing |
| Ubuntu | 26.04 LTS — Resolute Raccoon | AMD64 | Passing |
| Debian | 13 — Trixie | AMD64 | Passing |

Ubuntu 24.04, Ubuntu 26.04 and Debian 13 are the only supported targets. Each package is built and tested in its matching native environment by GitHub Actions. See the [current workflow runs](https://github.com/Sumon-Kayal/aptcarry/actions) for the latest results. Derivative distributions are not supported or validated targets, even when they share an APT base. Other Linux families are not supported.

The native package includes the CLI and GTK frontend. It also installs the `aptcarry-gen` helper used to create self-extracting migration bundles; this helper is distinct from a universal Linux installer.

## System Requirements

| Component | Requirement |
| --- | --- |
| Processor | AMD64 / x86-64 |
| Operating System | Ubuntu 24.04, Ubuntu 26.04 or Debian 13 only |
| Package Manager | APT |
| Graphical Toolkit | GTK3 |
| Authentication | PolicyKit |
| Administrative Access | Required for system migration |
| Storage | Sufficient space for selected backup data |

Both Intel and AMD processors supporting the x86-64 architecture are compatible with AMD64 packages.

## Installing AptCarry

### Install native Debian packages from GitHub Releases

1. Visit the [Releases](https://github.com/Sumon-Kayal/aptcarry/releases) page.
2. Download the DEB matching your distribution, `SHA256SUMS` and `SHA256SUMS.asc` from the same tagged release.
3. Obtain the release public key and fingerprint from an independently trusted source; see [release signing](../RELEASES.md#manual-tag-selection-and-release-signing). Import the key, check its full fingerprint against that trusted value, and verify the signed manifest before checking the package.
4. In the download directory, replace the example filename with the exact downloaded asset name and run the following commands. Stop on any verification failure. Only the selected package needs to be present.

```bash
gpg --import AptCarry-public-key.asc
gpg --fingerprint
gpg --verify SHA256SUMS.asc SHA256SUMS
```

Confirm the valid signature belongs to the independently trusted fingerprint, then run:

```bash
package='AptCarry-1.0.0-dev4-ubuntu-24.04-amd64.deb'
set -o pipefail
awk -v name="$package" '$2 == name {print; found++} END {exit found != 1}' SHA256SUMS | sha256sum --check --strict - && sudo apt install "./$package"
```

The exact filename varies by release and distribution. Unsigned development artifacts follow the separate procedure below.

### Install a native development package

Development packages are available through [GitHub Actions](https://github.com/Sumon-Kayal/aptcarry/actions).

Download and extract the artifact corresponding to your distribution.

| Artifact | Distribution |
| --- | --- |
| `aptcarry-noble-amd64` | Ubuntu 24.04 LTS |
| `aptcarry-resolute-amd64` | Ubuntu 26.04 LTS |
| `aptcarry-trixie-amd64` | Debian 13 |

Verify the package checksum:

```bash
sha256sum -c SHA256SUMS
```

Install the package:

```bash
sudo apt install ./aptcarry_*.deb
```

> [!IMPORTANT]
> Always install the package built for your distribution. Packages compiled for different distribution releases may have incompatible library dependencies.

### Short-lived manual test package

For targeted testing of an unreleased branch, use **Actions → Test release → Run workflow**. Select the branch in GitHub's workflow branch selector (or supply the optional `branch` override), then choose `amd64` or `arm64`. Both architecture options build on Ubuntu 24.04; the architecture choice does not select Debian 13 or Ubuntu 26.04. Use the matching native build from **Build and test** or **Release** for those distributions. ARM64 is an experimental CI test target only; AptCarry's supported release packages remain AMD64 for Ubuntu 24.04, Ubuntu 26.04 and Debian 13.

Download the resulting `aptcarry-test-...` artifact. It contains a `.tar.gz` bundle and a detached `.sha256` checksum file. Verify the archive before extracting it. If checksum verification fails, stop: do not extract the archive or run its `verify.sh`:

```bash
sha256sum -c AptCarry-test-*.tar.gz.sha256 && tar -xzf AptCarry-test-*.tar.gz
```

Run the bundle's verifier before installing the DEB:

```bash
./verify.sh
```

The verifier checks the inner SHA256 manifest and rejects the bundle after its exact 73-hour validity window. GitHub's artifact retention is four days because Actions retention accepts whole-day values; the embedded expiry check, not the storage expiry, defines the package's test validity. This workflow does not create a GitHub Release or sign a production package. The sidecar is an integrity checksum, not a digital signature; it can detect accidental corruption but does not independently authenticate the publisher.

### Native Debian package uninstallation

```bash
sudo apt remove aptcarry
```

To remove the package and its system-wide package configuration:

```bash
sudo apt purge aptcarry
```

Existing personal backups and user configuration files should be managed separately.

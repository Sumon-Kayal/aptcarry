# Installation

[Back to README](../README.md)

AptCarry provides one combined CLI and GTK package per native distribution. Choose the matching AMD64 package; do not mix packages from different base releases.

## Supported Distributions

| Distribution | Release | Architecture | Build Status |
| --- | --- | --- | --- |
| Ubuntu | 24.04 LTS — Noble Numbat | AMD64 | Passing |
| Ubuntu | 26.04 LTS — Resolute Raccoon | AMD64 | Passing |
| Debian | 13 — Trixie | AMD64 | Passing |
| Linux Mint | 22.x | AMD64 | Targeted |
| LMDE | 7 | AMD64 | Targeted |
| Ubuntu Cinnamon | 24.04 / 26.04 | AMD64 | Targeted |

Ubuntu and Debian builds are independently compiled and installation-tested through GitHub Actions. The [dev4 build and test run at 5220796](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48534240046) passed on all three targets; see current workflow runs for later revisions.

Partial backup functionality has been observed on Linux Mint. Complete backup and restore validation on Linux Mint and the other derivative distributions remains outstanding.

Other Linux families are not supported. The optional installer-generation interface depends on a separately available `aptcarry-gen` executable, which is not bundled.

## System Requirements

| Component | Requirement |
| --- | --- |
| Processor | AMD64 / x86-64 |
| Operating System | Ubuntu 24.04, Ubuntu 26.04 or Debian 13; Debian-family derivatives are unvalidated |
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

### Native Debian package uninstallation

```bash
sudo apt remove aptcarry
```

To remove the package and its system-wide package configuration:

```bash
sudo apt purge aptcarry
```

Existing personal backups and user configuration files should be managed separately.

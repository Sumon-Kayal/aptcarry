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
| Arch Linux | Rolling | AMD64 | Experimental source-build/X11 smoke |
| Fedora | 45 | AMD64 | Experimental source-build/X11 smoke |

Ubuntu and Debian builds are independently compiled and installation-tested through GitHub Actions. The [dev4 build and test run at 5220796](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48534240046) passed on all three targets; see current workflow runs for later revisions.

Partial backup functionality has been observed on Linux Mint. Complete backup and restore validation on Linux Mint and the other derivative distributions remains outstanding.

### Inherited compatibility

The Pacman and DNF/YUM backends are retained for compatibility with the original codebase. Arch Linux and Fedora have passed experimental source-build/X11 GUI smoke tests, but remain outside the native Debian-package matrix and validated migration targets; their public standalone deliverables are source archives; the universal installer includes experimental internal binary packages. The external `aptcarry-gen` integration and redistribution mode are also retained. The optional installer-generation interface depends on a separately available `aptcarry-gen` executable, which is not bundled in the current package.

For experimental non-Debian compilation and manual installation, see [Non-Debian Linux](NON-DEBIAN.md). No standalone RPM or Arch package is published, and source installation is not tracked by the host package manager.

## System Requirements

| Component | Requirement |
| --- | --- |
| Processor | AMD64 / x86-64 for native packages and currently tested source builds |
| Operating System | Debian-family native packages; experimental Arch/Fedora source builds; other Linux hosts require separate validation |
| Package Manager | Host-dependent for package migration: APT (Debian/Ubuntu), Pacman (Arch), DNF/YUM (Fedora/RPM); no supported package backend required for non-package migration when category prerequisites are available |
| Graphical Toolkit | GTK3 |
| Authentication | PolicyKit |
| Administrative Access | Required for system migration |
| Storage | Sufficient space for selected backup data |

APT is required for native Debian package installation and APT-specific migration, not for all AptCarry operations. Non-Debian package backends remain experimental; Fedora/RPM repository and cache migration are unavailable. See [non-Debian compatibility and source builds](NON-DEBIAN.md).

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

### Universal AMD64 installer

Download `AptCarry-Universal-AMD64.AppImage` from the full release bundle, make executable and run as the desktop user. It selects the correct embedded Ubuntu 24.04/26.04, Debian 13, current Arch or Fedora 45 package, requests authorization and launches AptCarry after installation. The package manager resolves dependencies, potentially using the network. No separate AptCarry package download is required. Unsupported releases are rejected. If FUSE is unavailable, use `./AptCarry-Universal-AMD64.AppImage --appimage-extract-and-run`.

### Experimental source installation and removal

Arch and Fedora use their own package managers to install development and runtime prerequisites, followed by a staged source build and installation. Follow [Non-Debian Linux](NON-DEBIAN.md) for the host-specific commands. Do not use the Debian package installation or uninstallation commands on a source-installed copy. Other Linux families require separate build and runtime validation.

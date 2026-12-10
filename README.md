<div align="center">

<img src="src/gtk/share/pixmaps/aptcarry-gtk.svg" width="128" alt="AptCarry Logo">

# AptCarry

### Linux Backup & Migration Manager

*New installation. Same environment.*

[![Build and Test](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/build.yml/badge.svg?branch=updatea)](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/build.yml)
[![CodeQL](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/codeql.yml/badge.svg?branch=updatea)](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/codeql.yml)
[![Version](https://img.shields.io/badge/version-1.0.0--dev4-blue)](CHANGELOG.md)
[![License](https://img.shields.io/badge/license-GPL--3.0--or--later-green)](LICENSE)
[![Architecture](https://img.shields.io/badge/architecture-amd64-orange)](#system-requirements)
[![GTK](https://img.shields.io/badge/GTK-3-blue)](https://www.gtk.org/)
[![Vala](https://img.shields.io/badge/language-Vala-7239b3)](https://vala.dev/)

[Download](https://github.com/Sumon-Kayal/aptcarry/releases) · [Documentation](#documentation) · [Changelog](CHANGELOG.md) · [Report an Issue](https://github.com/Sumon-Kayal/aptcarry/issues)

</div>

---

## About

AptCarry is a free and open-source continuation of Tony George's Aptik and Aptik GTK, through ReAptik. It simplifies the migration of applications, configurations and personal data, with separate native Debian-family packages, experimental Arch/Fedora source releases, and a universal AMD64 installer.

The project combines a Vala command-line interface and GTK3 frontend, distributed as a single Debian package on native targets and built from source on experimental Linux targets. It includes modern APT repository handling, host-aware package operations and safer backup workflows.

> [!IMPORTANT]
> AptCarry is currently at `1.0.0~dev4`. Native package builds have passed, but complete backup and restoration testing remains outstanding. Keep independent backups and test restoration in a disposable environment.

## Table of Contents

- [Features](#features)
- [Supported Distributions](#supported-distributions)
- [System Requirements](#system-requirements)
- [Installation](#installation)
- [Usage](#usage)
- [Building from Source](#building-from-source)
- [GitHub Actions](#github-actions)
- [Project Structure](#project-structure)
- [Security and Backup Safety](#security-and-backup-safety)
- [Project Status](#project-status)
- [Documentation](#documentation)
- [Contributing](#contributing)
- [Acknowledgements](#acknowledgements)
- [License](#license)

## Features

### Applications and Packages

- Back up and restore package selections using the host backend: APT on Debian/Ubuntu, experimental Pacman on Arch and experimental DNF/YUM on Fedora/RPM.
- Back up and restore package caches on Debian/Ubuntu and experimental Arch; Fedora/RPM cache and repository migration are unavailable.
- Migrate repositories using APT or the experimental Arch backend. deb822 definitions and scoped signing keys are APT-specific.

### System Configuration

- Migrate users, groups, cron tasks, mounts and dconf settings.
- Back up fonts, themes, icons and selected configuration files.

### Personal Data

- Back up selected home directories and custom files.
- Stage ordinary home backups as a complete generation before publication, retaining the previous generation.

### Application Architecture

- GTK3 frontend and Vala CLI, shipped together in native Debian packages or installed from source on experimental Linux hosts.
- PolicyKit authentication and independent application resources.
- Guided GTK backup and restore profiles, category review, searchable navigation, storage overview, operation history and progress.
- GTK Logs page with refresh, copy and save actions; private CLI operation logs.

### Modernization

- Updated Vala and VTE compatibility, APT 3 support and native AMD64 builds.
- Cross-release repository safeguards, installer-history fallback and archive integrity checks.
- Automated regression tests, installed CLI feature checks, GTK navigation and command-status smoke tests, and a fail-closed release gate.

## Supported Distributions

| Distribution | Release | Architecture | Build Status |
| --- | --- | --- | --- |
| Ubuntu | 24.04 LTS — Noble Numbat | AMD64 | Passing on tested builds |
| Ubuntu | 26.04 LTS — Resolute Raccoon | AMD64 | Passing on tested builds |
| Debian | 13 — Trixie | AMD64 | Passing on tested builds |
| Linux Mint | 22.x | AMD64 | Targeted; partial backup tested |
| LMDE | 7 | AMD64 | Targeted |
| Ubuntu Cinnamon | 24.04 / 26.04 | AMD64 | Targeted |
| Arch Linux | Rolling | AMD64 | Experimental source-build/X11 smoke |
| Fedora | 45 | AMD64 | Experimental source-build/X11 smoke |

Ubuntu and Debian packages are built independently in their native environments. Complete migration testing on these and derivative distributions is still required. The inherited Pacman and DNF/YUM backends remain in the source tree, and experimental Arch/Fedora source-build and X11 GUI smoke tests have passed; the current release workflow now includes their source archives and internal installer payloads; full migration remains unvalidated. See the [installation and compatibility guide](docs/INSTALLATION.md) and [experimental non-Debian build and feature guide](docs/NON-DEBIAN.md).

## System Requirements

| Component | Requirement |
| --- | --- |
| Processor | AMD64 / x86-64 for native packages and currently tested source builds |
| Operating System | Debian-family native packages; experimental Arch/Fedora source builds; other Linux hosts require separate validation |
| Package Manager | Host-dependent for package migration: APT (Debian/Ubuntu), Pacman (Arch), DNF/YUM (Fedora/RPM); no supported package backend required for non-package migration when category prerequisites are available |
| Graphical Toolkit | GTK3 |
| Authentication | PolicyKit |
| Administrative Access | Required for system migration |
| Storage | Sufficient space for backup data and retained generations |

APT is required for native Debian package installation and APT-specific migration, not for all AptCarry operations. Non-Debian package backends remain experimental; Fedora/RPM repository and cache migration are unavailable. See [non-Debian compatibility and source builds](docs/NON-DEBIAN.md).

## Installation

### Install native Debian packages from GitHub Releases

Download the package for your distribution from [Releases](https://github.com/Sumon-Kayal/aptcarry/releases) when a tagged release is available. Verify the supplied checksums, and install the matching package.

### Install a native development package

Extract the appropriate artifact from a successful [GitHub Actions build](https://github.com/Sumon-Kayal/aptcarry/actions). In the extracted directory containing only the intended package, run:

```bash
sha256sum -c SHA256SUMS
sudo apt install ./aptcarry_*.deb
```

For artifact names, tagged release filenames and removal instructions, see [Installation](docs/INSTALLATION.md).

### Universal installer

Download `AptCarry-Universal-AMD64.AppImage`, make it executable and run it as your desktop user. It automatically selects and installs the matching bundled package for Ubuntu 24.04/26.04, Debian 13, current Arch or Fedora 45, using the host package manager and authorization. No separate AptCarry download is required. Host dependencies may need network access. Unsupported releases are rejected; FUSE or the AppImage extraction fallback may be needed.

### Install from source on Arch or Fedora

Use the host-specific dependency recipes, staged installation and removal instructions in [Non-Debian Linux](docs/NON-DEBIAN.md). Do not install a `.deb` or a foreign package manager on these hosts. Other Linux families require separate validation.

## Usage

### Graphical Interface

```bash
aptcarry-gtk
```

Start at **Overview**, select a backup location, then choose **Create backup** or **Restore backup**. Choose a profile, adjust categories and review the operation before confirming. Use **Progress**, **History**, **Terminal** and **Logs** to monitor and troubleshoot. See [guided usage](docs/USAGE.md#guided-backup-and-restore).

### Command-Line Interface

```bash
aptcarry --help
aptcarry --version
```

See [Usage](docs/USAGE.md) and the [User Manual](MANUAL.md) for backup and restore options.

For non-package migration, use **Exclude package migration** in GTK (repositories, package caches, packages and scripts) or use `--data-only` with `--backup-all` or `--restore-all`. See [Usage](docs/USAGE.md#non-package-migration). Cross-distribution restoration requires separate validation.

## Building from Source

For native Debian/Ubuntu package builds:

```bash
git clone https://github.com/Sumon-Kayal/aptcarry.git
cd aptcarry
./build-packages.sh --install-deps
```

For Arch/Fedora, use the native development dependencies and `make` described in [Non-Debian Linux](docs/NON-DEBIAN.md). The project includes native package builds and automated regression tests. See [Building from Source](docs/BUILDING.md) for dependencies, compilation, checksums and test commands. To build an unreleased branch, check out that branch before building.

## GitHub Actions

| Workflow | Purpose |
| --- | --- |
| [Build and test](.github/workflows/build.yml) | Native AMD64 builds, CLI/GTK regression gate, GUI diagnostics and manual multi-target packages/debug/both |
| [Release](.github/workflows/release.yml) | Manual candidate artifacts or version-tagged publication gated on all regression checks |
| [CodeQL](.github/workflows/codeql.yml) | Security analysis |
| [Linux GUI smoke tests](.github/workflows/linux-gui.yml) | Experimental Arch/Fedora internal package builds and X11 startup |
| [Test release](.github/workflows/test-release.yml) | Manual full seven-file release bundle without publication |

**Test release** (manual) and **Release** share the same seven-file bundle plus SHA256SUMS: separate Ubuntu 24.04, Ubuntu 26.04 and Debian 13 AMD64 DEBs, Fedora 45 and Arch rolling source archives, universal AMD64 AppImage and complete source tar.gz. Arch/Fedora binaries are internal installer payloads, not standalone release assets. Individual native/debug builds remain available in Build and test. A matching `v*` tag push automatically starts publication; manual dispatch on the actual tag is also supported. Publication requires all checks, an existing matching tag whose commit is merged into the default branch (`release_tag` optionally confirms the tag), and a valid GPG signature of SHA256SUMS. See [release signing setup](RELEASES.md#manual-tag-selection-and-release-signing). Development, alpha, beta and release-candidate tags are published as prereleases. Stable versions require exact-version approval and validation. See the [build guide](docs/BUILDING.md) and [release policy](RELEASES.md).

## Project Structure

```text
aptcarry/
├── .github/workflows/
├── debian/
├── docs/
│   └── legal/
├── scripts/
├── src/
│   ├── console/
│   └── gtk/
├── tests/
├── AUTHORS
├── CHANGELOG.md
├── LICENSE
├── MANUAL.md
├── README.md
├── REGRESSION-REVIEW.md
├── RELEASES.md
└── UPSTREAM-REFERENCES.md
```

## Security and Backup Safety

> [!WARNING]
> AptCarry can modify system repositories, packages, accounts and configuration files. Always keep an independent backup. Backups are not encrypted by default.

Ordinary home backups use atomic directory exchange where the filesystem supports it. Older generations are retained separately. This is not a transaction across every system backup category. Review [Backup Safety](docs/SECURITY.md) before restoration, especially repository migration and post-restore scripts.

## Project Status

AptCarry is currently under active development at `1.0.0~dev4`. At [5220796](https://github.com/Sumon-Kayal/aptcarry/commit/52207962b04898258789df8e60b944daa94fc8bc), [native CI 48534240046](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48534240046) and [Arch/Fedora GUI CI 48534240042](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48534240042) completed successfully. These results cover native build/test and experimental source-build/X11 capability smoke checks, not end-to-end privileged migration. [Initial dev4 CodeQL](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48524856781) also passed on its earlier commit. The subsequent donation removal and expanded regression gate have been implemented; fresh CI results for those changes are pending. Compilation and automated tests do not guarantee complete migration compatibility.

See [Project Status](docs/STATUS.md), [Regression Review](REGRESSION-REVIEW.md) and [Release Policy](RELEASES.md) for evidence and remaining work.

## Documentation

| Guide | Contents |
| --- | --- |
| [Installation](docs/INSTALLATION.md) | Compatibility, packages and removal |
| [Usage](docs/USAGE.md) | GTK, CLI and operation logs |
| [Non-Debian Linux](docs/NON-DEBIAN.md) | Host-aware GUI, experimental Arch/Fedora builds and feature portability |
| [User Manual](MANUAL.md) | Detailed backup and restore commands |
| [Building from Source](docs/BUILDING.md) | Build dependencies, tests and CI |
| [Backup Safety](docs/SECURITY.md) | Safeguards and limitations |
| [Project Status](docs/STATUS.md) | Validation and outstanding work |
| [Release Policy](RELEASES.md) | Release cycle and stable gates |
| [Acknowledgements](docs/ACKNOWLEDGEMENTS.md) | Credits and third-party notices |
| [License Audit](docs/legal/AUDIT.md) | Source, artwork and dependency evidence |
| [Upstream References](UPSTREAM-REFERENCES.md) | Adaptation scope |
| [Regression Review](REGRESSION-REVIEW.md) | Feature test results |

## Contributing

Contributions are welcome, including bug reports, compatibility fixes, translations, documentation and focused regression tests. Please open an [issue](https://github.com/Sumon-Kayal/aptcarry/issues) or submit a [pull request](https://github.com/Sumon-Kayal/aptcarry/pulls). Preserve original attribution and keep changes focused.

## Acknowledgements

AptCarry acknowledges **Tony George**, the original Aptik and Aptik GTK developer, and the Aptik, ReAptik, Timeshift, MintBackup, Restic, Pika Backup, Debark and APT Offline contributors for their work and reference designs. Additional thanks go to the GTK, Vala, Debian, Ubuntu and Linux Mint communities.

AptCarry does not solicit donations or include payment links in the application. Upstream contributors are acknowledged without financial solicitation.

Original project: [teejee2008/aptik](https://github.com/teejee2008/aptik)

AptCarry is independently maintained by [Sumon Kayal](https://github.com/Sumon-Kayal).

### Third-party licenses and notices

Detailed upstream credits, non-GPL licenses, copyright statements and NOTICE references are preserved in [Acknowledgements](docs/ACKNOWLEDGEMENTS.md#third-party-licenses-and-notices). Reference projects are distinguished from bundled code.

## License

The combined application is distributed under GPL-3.0-or-later, preserving the original GPL-2.0-or-later permissions and other applicable component-specific terms.

- [LICENSE](LICENSE) — primary GPL version 3 text.
- [Supplemental licensing information](docs/legal/README.md) — inherited licenses and scope.
- [AUTHORS](AUTHORS) — upstream attribution.
- [Debian copyright](debian/copyright) — package licensing metadata.

The original main-branch application icon is restored unchanged; its individual licensing provenance remains under review. See the [License Audit](docs/legal/AUDIT.md).

---

<div align="center">

<img src="src/gtk/share/pixmaps/aptcarry-gtk.svg" width="48" alt="AptCarry">

**AptCarry**

*New installation. Same environment.*

Made for the Linux community.

[GitHub](https://github.com/Sumon-Kayal/aptcarry) · [Issues](https://github.com/Sumon-Kayal/aptcarry/issues) · [Releases](https://github.com/Sumon-Kayal/aptcarry/releases)

</div>

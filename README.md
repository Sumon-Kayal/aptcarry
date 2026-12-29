<div align="center">

<img src="src/gtk/share/pixmaps/aptcarry-gtk.svg" width="128" alt="AptCarry Logo">

# AptCarry

### Linux Backup & Migration Manager

*New installation. Same environment.*

[![Build and Test](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/build.yml/badge.svg?branch=main)](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/build.yml)
[![CodeQL](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/codeql.yml/badge.svg?branch=main)](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/codeql.yml)
[![Version](https://img.shields.io/badge/version-1.0.0--dev4-blue)](CHANGELOG.md)
[![License](https://img.shields.io/badge/license-GPL--3.0--or--later-green)](LICENSE)
[![Architecture](https://img.shields.io/badge/architecture-amd64-orange)](#system-requirements)
[![GTK](https://img.shields.io/badge/GTK-3-blue)](https://www.gtk.org/)
[![Vala](https://img.shields.io/badge/language-Vala-7239b3)](https://vala.dev/)

[Download](https://github.com/Sumon-Kayal/aptcarry/releases) · [Documentation](#documentation) · [Changelog](CHANGELOG.md) · [Report an Issue](https://github.com/Sumon-Kayal/aptcarry/issues)

</div>

---

## About

AptCarry is a free and open-source continuation of Tony George's Aptik and Aptik GTK, through ReAptik. It simplifies the migration of applications, configurations and personal data on Ubuntu and Debian.

The project combines a Vala command-line interface and GTK3 frontend, distributed as a single Debian package. It includes modern APT repository handling and safer backup workflows.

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

- Back up and restore package selections with APT.
- Back up and restore the APT package cache.
- Migrate APT repositories, including deb822 definitions and scoped signing keys.

### System Configuration

- Migrate users, groups, cron tasks, mounts and dconf settings.
- Back up fonts, themes, icons and selected configuration files.

### Personal Data

- Back up selected home directories and custom files.
- Stage ordinary home backups as a complete generation before publication, retaining the previous generation.

### Application Architecture

- GTK3 frontend and Vala CLI, shipped together in native Debian packages.
- PolicyKit authentication and independent application resources.
- Guided GTK backup and restore profiles, category review, searchable navigation, storage overview, operation history and progress.
- GTK Logs page with refresh, copy and save actions; private CLI operation logs
- Packaged self-extracting migration-bundle generator with explicit consent for post-restore scripts.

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

Ubuntu 24.04, Ubuntu 26.04 and Debian 13 are the only supported build targets. Packages are built independently in their matching native environments. Derivative distributions may be technically compatible but are not supported or validated targets; do not infer support from a shared APT base. Full migration testing remains outstanding. See the [installation and compatibility guide](docs/INSTALLATION.md).

## System Requirements

| Component | Requirement |
| --- | --- |
| Processor | AMD64 / x86-64 |
| Operating System | Ubuntu 24.04, Ubuntu 26.04 or Debian 13; Only the three listed releases are supported |
| Package Manager | APT |
| Graphical Toolkit | GTK3 |
| Authentication | PolicyKit |
| Administrative Access | Required for system migration |
| Storage | Sufficient space for backup data and retained generations |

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

The project includes native package builds and automated regression tests. Local builds stream output to the terminal and save a timestamped, owner-only log under `build-logs/` by default; set `APT_CARRY_BUILD_LOG_DIR` to choose another location. See [Building from Source](docs/BUILDING.md) for dependencies, log behavior, compilation, checksums and test commands. To build an unreleased branch, check out that branch before building.

## GitHub Actions

| Workflow | Purpose |
| --- | --- |
| [Regression test bot](.github/workflows/regression-bot.yml) | Pull-request regression suite on Ubuntu 24.04, Ubuntu 26.04 and Debian 13; Python/Vala tests, syntax checks, summaries and retained logs |\n| [Build and test](.github/workflows/build.yml) | Native AMD64 builds, installed CLI/GTK smoke tests, GUI diagnostics and manual multi-target packages/debug/both |
| [Release](.github/workflows/release.yml) | Manual full release bundle or version-tagged publication gated on all regression checks |
| [Test release](.github/workflows/test-release.yml) | Manual branch and architecture selection; native DEB in a checksummed 73-hour test bundle |
| [CodeQL](.github/workflows/codeql.yml) | Security analysis |
| [Code quality](.github/workflows/code-quality.yml) | Lint, workflow security and secret scanning |

**Release** provides a manual `test-artifacts` mode and tagged publication using the same four-file bundle plus SHA256SUMS: separate Ubuntu 24.04, Ubuntu 26.04 and Debian 13 AMD64 DEBs and a complete source tar.gz. Individual native/debug builds remain available in Build and test. **Test release** separately builds one selected branch and architecture (`amd64` or experimental `arm64`) and uploads a `.tar.gz` DEB bundle with an archive checksum, an inner SHA256 manifest and an exact 73-hour expiry check; GitHub stores the artifact for four days because its retention setting is day-granular. ARM64 is an experimental test-only runner target, not a supported AptCarry release architecture. A matching `v*` tag push automatically starts publication; manual dispatch on the actual tag is also supported. Publication requires all checks, an existing matching tag whose commit is merged into the default branch (`release_tag` optionally confirms the tag), and a valid GPG signature of SHA256SUMS. See [release signing setup](RELEASES.md#manual-tag-selection-and-release-signing). Development, alpha, beta and release-candidate tags are published as prereleases. Stable versions require exact-version approval and validation. See the [build guide](docs/BUILDING.md) and [release policy](RELEASES.md).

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

AptCarry is currently under active development at `1.0.0~dev4`. Compilation and automated tests do not guarantee complete migration compatibility; see the current [GitHub Actions results](https://github.com/Sumon-Kayal/aptcarry/actions).

See [Project Status](docs/STATUS.md), [Regression Review](REGRESSION-REVIEW.md) and [Release Policy](RELEASES.md) for evidence and remaining work.

## Documentation

| Guide | Contents |
| --- | --- |
| [Installation](docs/INSTALLATION.md) | Compatibility, packages and removal |
| [Usage](docs/USAGE.md) | GTK, CLI and operation logs |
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



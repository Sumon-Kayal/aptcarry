<div align="center">

<img src="src/gtk/share/pixmaps/aptcarry-gtk.svg" width="128" alt="AptCarry Logo">

# AptCarry

### Linux Backup & Migration Manager

*New installation. Same environment.*

[![Build and Test](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/build.yml/badge.svg)](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/build.yml)
[![CodeQL](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/codeql.yml/badge.svg)](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/codeql.yml)
[![Version](https://img.shields.io/badge/version-1.0.0--dev3-blue)](CHANGELOG.md)
[![License](https://img.shields.io/badge/license-GPL--3.0--or--later-green)](LICENSE)
[![Architecture](https://img.shields.io/badge/architecture-amd64-orange)](#system-requirements)
[![GTK](https://img.shields.io/badge/GTK-3-blue)](https://www.gtk.org/)
[![Vala](https://img.shields.io/badge/language-Vala-7239b3)](https://vala.dev/)

[Download](https://github.com/Sumon-Kayal/aptcarry/releases) · [Documentation](MANUAL.md) · [Changelog](CHANGELOG.md) · [Report an Issue](https://github.com/Sumon-Kayal/aptcarry/issues)

</div>

---

## About

AptCarry is a free and open-source Linux backup and migration utility designed to simplify the process of moving your applications, configurations, and personal environment to a fresh Linux installation.

Originally derived from Aptik by Tony George, AptCarry continues the development of the original project with modern distribution support, updated dependencies, improved repository handling, and independent development.

The project combines a command-line interface and a GTK3 graphical frontend into a single Debian package.

> [!IMPORTANT]
> AptCarry is currently at the `1.0.0~dev3` development stage. Native package builds pass, but backup and restoration are not yet fully validated. Use independent backups and test restoration in a disposable environment.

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
- [Release Policy](RELEASES.md)
- [Contributing](#contributing)
- [Acknowledgements](#acknowledgements)
- [License](#license)

## Features

### Applications and Packages

- Backup and restore installed package selections.
- Backup downloaded package caches.
- Restore applications using the system package manager.
- Manage third-party software repositories.
- Support modern deb822 repository definitions.
- Support repository-specific signing keys.

### System Configuration

- User accounts and groups.
- Scheduled cron tasks.
- Desktop settings and dconf configurations.
- Mount configuration entries.
- Fonts, themes, and icons.
- Selected system configuration files.

### Personal Data

- Selected home directory contents.
- Application configuration files.
- User preferences.
- Custom backup and restore selections.

### Application Architecture

- Native GTK3 graphical interface.
- Command-line interface written in Vala.
- Single Debian installation package.
- Independent application configuration and resources.
- PolicyKit-based administrative authentication.
- Local backup and restoration.
- Read-only GTK Logs page in Easy, Advanced and Expert modes, with Refresh, Copy Logs and Save Logs.
- Private timestamped administrative operation logs under `/var/log/aptcarry/`.

### Modernization

- Updated Vala and VTE compatibility.
- Ubuntu 24.04 and 26.04 build targets.
- Debian 13 and APT 3 compatibility improvements.
- Improved distribution detection.
- Scoped repository migration.
- Cross-distribution and cross-release repository safeguards.
- Automated package building and validation.
- Correct file-type enumeration for theme and icon discovery.
- Graceful handling of absent installer package history.
- Home archive pipeline failure detection and compression integrity checks.

## Supported Distributions

| Distribution | Release | Architecture | Build Status |
| --- | --- | --- | --- |
| Ubuntu | 24.04 LTS — Noble Numbat | AMD64 | Passing |
| Ubuntu | 26.04 LTS — Resolute Raccoon | AMD64 | Passing |
| Debian | 13 — Trixie | AMD64 | Passing |
| Linux Mint | 22.x | AMD64 | Targeted |
| LMDE | 7 | AMD64 | Targeted |
| Ubuntu Cinnamon | 24.04 / 26.04 | AMD64 | Targeted |

Ubuntu and Debian builds are independently compiled and installation-tested through GitHub Actions. Passing status refers to the verified [dev3 build and test run](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48510790594); see current workflow runs for subsequent revisions.

Partial backup functionality has been observed on Linux Mint. Complete backup and restore validation on Linux Mint and the other derivative distributions remains outstanding.

## System Requirements

| Component | Requirement |
| --- | --- |
| Processor | AMD64 / x86-64 |
| Operating System | Supported Debian-based distribution |
| Package Manager | APT |
| Graphical Toolkit | GTK3 |
| Authentication | PolicyKit |
| Administrative Access | Required for system migration |
| Storage | Sufficient space for selected backup data |

Both Intel and AMD processors supporting the x86-64 architecture are compatible with AMD64 packages.

## Installation

### Install from GitHub Releases

1. Visit the [Releases](https://github.com/Sumon-Kayal/aptcarry/releases) page.
2. When a tagged release is available, download the Debian package corresponding to your distribution.
3. Open a terminal in the download directory.
4. Install the downloaded package using APT.

```bash
sudo apt install ./aptcarry_*.deb
```

For tagged release assets with a distribution prefix, use the corresponding filename instead.

### Install a Development Build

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

### Uninstallation

```bash
sudo apt remove aptcarry
```

To remove the package and its system-wide package configuration:

```bash
sudo apt purge aptcarry
```

Existing personal backups and user configuration files should be managed separately.

## Usage

### Graphical Interface

Launch AptCarry from your application menu or execute:

```bash
aptcarry-gtk
```

To inspect the current session output, select **Logs** in the sidebar. The page is accessible without choosing a backup directory and displays the terminal scrollback, including backup and restore output. Use **Refresh** to reload the output, **Copy Logs** to copy it, or **Save Logs** to export it for troubleshooting. The viewer itself is session-only. Privileged CLI operations additionally create private timestamped files in `/var/log/aptcarry/` (approximately 2 MiB maximum per file); these contain application messages and normal exit status, not all subprocess output. Review logs for private information before sharing.

The **Buy Tony George a coffee** link supports the original Aptik developer; AptCarry is independently maintained.

### Command-Line Interface

Display available commands and options:

```bash
aptcarry --help
```

Display the installed version:

```bash
aptcarry --version
```

Administrative privileges may be required for backup and restoration operations.

For additional information, see the [User Manual](MANUAL.md).

## Building from Source

### Clone the Repository

```bash
git clone https://github.com/Sumon-Kayal/aptcarry.git
cd aptcarry
```

### Install Build Dependencies

```bash
sudo apt update

sudo apt install \
    build-essential \
    dpkg-dev \
    debhelper \
    pkg-config \
    valac \
    libglib2.0-dev \
    libgee-0.8-dev \
    libjson-glib-dev \
    libgtk-3-dev \
    libvte-2.91-dev \
    python3 \
    gettext \
    desktop-file-utils
```

### Compile the Application

```bash
make
```

### Build the Debian Package

The repository includes an automated package builder:

```bash
./build-packages.sh
```

Alternatively, install the build dependencies and build in one step:

```bash
./build-packages.sh --install-deps
```

The resulting package and checksum file will be available in the `dist/` directory.

```text
dist/
├── aptcarry_1.0.0~dev3_amd64.deb
└── SHA256SUMS
```

### Verify and Install

```bash
cd dist
sha256sum -c SHA256SUMS
sudo apt install ./aptcarry_*.deb
```

### Run Regression Tests

```bash
python3 -m unittest discover -s tests -v
```

The repository includes regression tests for modern APT repository configurations and migration safeguards.

## GitHub Actions

AptCarry uses three GitHub Actions workflows for automated compilation, package verification, regression testing, and security analysis. External actions are pinned to exact release commits and use Node.js 24.

| Workflow | Purpose |
| --- | --- |
| `build.yml` | Automatic CI, manual AMD64 package/debug builds, and reusable native builds |
| `release.yml` | Tagged public releases |
| `codeql.yml` | Automated workflow security analysis |

### Manual Test Release

1. Open the repository's **Actions** tab.
2. Select **Build and test**.
3. Click **Run workflow**.
4. Select the desired source branch.
5. Select a distribution and choose `packages` as the artifact type.
6. Run the workflow.

Available build targets:

- All distributions
- Ubuntu 24.04 LTS
- Ubuntu 26.04 LTS
- Debian 13

Each distribution is built independently using its native build environment.

| Distribution | Build Environment |
| --- | --- |
| Ubuntu 24.04 LTS | `ubuntu-24.04` |
| Ubuntu 26.04 LTS | `ubuntu-26.04` |
| Debian 13 | `debian:13` container |

Each successful package build produces a combined AMD64 Debian package and SHA256 checksums. To build standalone development binaries instead, choose `debug` as the artifact type. Debug builds use Ubuntu 24.04 AMD64 regardless of the distribution selector and upload the CLI, GTK binary, README and license files.

### Build Validation

The automated build process verifies:

- Source compilation.
- Repository regression tests.
- Debian package generation.
- Package architecture.
- Package integrity.
- Package installation.
- Installed application version.
- Desktop launcher validity.
- Application icon availability.
- Runtime dependency availability.

### Public Releases

Public releases are generated using version tags matching `debian/changelog`. Prefix the Debian version with `v` and replace any `~` with `-` because Git does not permit `~` in tag names. For example, `1.0.0~dev3` requires `v1.0.0-dev3`, and `1.0.0` requires `v1.0.0`. Mismatched tags fail before native package builds or release publication.

The release workflow independently builds packages for supported distributions and publishes the packages, source archive, and checksums. All prerelease tags are marked as GitHub prereleases. Stable tags require version-specific maintainer approval in [RELEASES.md](RELEASES.md) after the documented runtime and security gates are met. Manual release dispatch must target an existing version tag; branch dispatches do not publish releases.

The fixed release cadence targets fortnightly development builds, monthly alpha/beta milestones during active development, and six-monthly stable feature releases when quality gates pass. AptCarry remains a development build: partial backup functionality has been observed on Linux Mint, but full migration is not yet verified.

## Project Structure

```text
aptcarry/
├── .github/
│   └── workflows/
├── debian/
├── src/
│   ├── console/
│   └── gtk/
├── tests/
├── AUTHORS
├── BUILD_CONFIG
├── CHANGELOG.md
├── LICENSE
├── LICENSE-AUDIT.md
├── licenses/
├── MANUAL.md
├── README.md
├── RELEASES.md
├── UPSTREAM-REFERENCES.md
├── build.sh
├── build-packages.sh
└── makefile
```

The command-line application and GTK frontend are maintained together and distributed as a single package.

## Security and Backup Safety

AptCarry performs operations that may modify system packages, software repositories, user accounts, and configuration files.

> [!WARNING]
> Always maintain an independent backup of important data before performing system restoration. Test migration operations in a virtual machine or non-critical environment whenever possible.

### Repository Migration

Modern APT repository handling includes:

- Support for scoped repository signing keys.
- Protection against restoring official distribution repositories.
- Cross-release compatibility checks for scoped repositories.
- Prevention of automatic Ubuntu PPA restoration on Debian.
- Independent verification of installed vendor signing keys.
- Avoidance of automatic global signing-key imports by default.

Legacy repository restoration requires explicit `--legacy-repos` opt-in. Legacy global key operations are unavailable on systems where `apt-key` has been removed.

Deleting a raw backed-up `.list` file does not exclude its scoped manifest entry. Use repository exclusions or remove the corresponding manifest record. Install the matching AptCarry package and its dependencies on the destination before using a generated `restore-all.sh`.

### Home Backups and Archive Safety

Close browsers and other applications that write to the home directory before backing up. A failed archive pipeline or compression check is reported as a backup failure instead of publishing the incomplete temporary archive. Socket warnings may still occur. The home backup initializer now preserves existing archives, and the replacement is written to a unique partial file before publication. This does not provide a whole-backup transaction or protection against all interruptions; keep independent backups.

Custom file restoration validates archive paths and members before extraction. System archives containing links or unsupported special files are rejected. Post-restore scripts are disabled by default and require explicit `--allow-scripts` opt-in after review.

### Backup Privacy

Backup archives and directories may contain personal information, application settings, account data, and other sensitive files.

Backups are not encrypted by default. Store them securely and review their contents before sharing or transferring them.

## Project Status

AptCarry is currently under active development.

| Component | Status |
| --- | --- |
| Command-line application | Compiled successfully |
| GTK3 frontend | Compiled successfully |
| Ubuntu 24.04 package | Build and installation passed |
| Ubuntu 26.04 package | Build and installation passed |
| Debian 13 package | Build and installation passed |
| Repository regression tests | 20/20 passed on all three native build targets |
| SVG application icon | Implemented |
| Independent application identity | Implemented |
| Automated build workflows | Three workflows; Node.js 24 actions |
| CodeQL workflow | Passed |
| GTK Logs page and donation attribution | Implemented; [initial CI passed](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48503036311) |
| Backup reliability fixes | Implemented; [branch CI](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48505171886) |
| Full migration testing | Pending |

Successful compilation and installation do not guarantee that every backup and restoration operation is fully compatible with every target distribution.

See [upstream reference review](UPSTREAM-REFERENCES.md) for implemented adaptations, license considerations and deferred work.

## Contributing

Contributions are welcome.

You can help by:

- Reporting bugs.
- Testing supported Linux distributions.
- Improving documentation.
- Adding regression tests.
- Improving translations.
- Reviewing migration safety.
- Submitting compatibility fixes.

Please open an [issue](https://github.com/Sumon-Kayal/aptcarry/issues) or submit a [pull request](https://github.com/Sumon-Kayal/aptcarry/pulls).

Keep contributions focused, preserve existing attribution, and avoid unnecessary architectural changes.

## Acknowledgements

AptCarry builds upon **Tony George's original Aptik and Aptik GTK code**, through ReAptik. We are grateful to the following open-source developers and communities for the code and design references that inform AptCarry's development.

| Project | Authors and community | Contribution to AptCarry's development |
| --- | --- | --- |
| [Aptik](https://github.com/teejee2008/aptik) | Tony George and Aptik contributors | Original inherited migration engine, GTK frontend and logging infrastructure |
| [Timeshift](https://github.com/linuxmint/timeshift) | Tony George, Linux Mint XApp team and contributors | Reference for persistent diagnostics and graphical log viewing |
| [MintBackup](https://github.com/linuxmint/mintbackup) | Clement Lefebvre, Linux Mint team and contributors | Reference for personal-data backup and safe archive publication |
| [Restic](https://github.com/restic/restic) | Alexander Neumann and Restic contributors | Reference for failure handling, backup integrity and verification |
| [Pika Backup](https://gitlab.gnome.org/World/pika-backup) | Sophie Herold, Fina Wilke, Small Mammal Collective and Pika Backup contributors | Reference for bounded diagnostics and backup history |
| [Debark](https://github.com/inferops/debark) | InferOps and Debark contributors | Reference for operation evidence, manifests and planned offline bundles |
| [APT Offline](https://github.com/rickysarraf/apt-offline) | Ritesh Raj Sarraf and APT Offline contributors | Reference for planned offline APT migration and download verification |

Aptik is the inherited codebase; the other projects are credited for design references and adaptations, including features still planned. This does not imply that their complete implementations are bundled, that their authors contribute directly to AptCarry, or that they endorse this fork. See [UPSTREAM-REFERENCES.md](UPSTREAM-REFERENCES.md) for scope and licensing details.

Thanks also to the ReAptik, GTK, Vala, Debian, Ubuntu and Linux Mint communities.

AptCarry is independently maintained by [Sumon Kayal](https://github.com/Sumon-Kayal).

### Third-party licenses and notices

The following licensing information is based on the upstream source archives reviewed for AptCarry. These acknowledgements do not change AptCarry's GPL-3.0-or-later application license or relicense any upstream work.

| Project or material | Original license / notice | Scope in AptCarry |
| --- | --- | --- |
| Restic | [BSD-2-Clause](https://github.com/restic/restic/blob/master/LICENSE); Copyright (c) 2014, Alexander Neumann. All rights reserved. | Reference for backup verification and failure handling; no Restic source or binaries bundled. |
| Debark and debark-gui | [Apache-2.0](https://github.com/inferops/debark/blob/main/LICENSE); Copyright 2026 The debark Authors; [engine NOTICE](https://github.com/inferops/debark/blob/main/NOTICE), [GUI LICENSE](https://github.com/inferops/debark/blob/main/gui/LICENSE) and [GUI NOTICE](https://github.com/inferops/debark/blob/main/gui/NOTICE). | References for operation evidence, manifests and offline package design; neither engine nor GUI is bundled. |
| Timeshift AppStream metadata | [CC-BY-SA-3.0](https://creativecommons.org/licenses/by-sa/3.0/); Copyright 2017 suve; [source metadata](https://github.com/linuxmint/timeshift/blob/master/debian/com.linuxmint.timeshift.metainfo.xml). | Reference material only; not imported. |
| Pika Backup AppStream metadata and SVG template | [CC-BY-SA-4.0](https://creativecommons.org/licenses/by-sa/4.0/); Small Mammal Collective is named as the app developer; the SVG metadata credits the GNOME Design Team for the Adwaita Icon Template. [AppStream source](https://gitlab.gnome.org/World/pika-backup/-/blob/main/data/app.metainfo.xml.in), [SVG source](https://gitlab.gnome.org/World/pika-backup/-/blob/main/data/org.gnome.World.PikaBackup.Source.svg). | Reference material only; no metadata or artwork imported. |
| Debark GUI AppStream metadata | [CC0-1.0](https://creativecommons.org/publicdomain/zero/1.0/); [source metadata](https://github.com/inferops/debark/blob/main/gui/packaging/metainfo/io.github.inferops.Debark.metainfo.xml). | Reference material only; not imported. |
| Inherited Aptik supplemental license | [LGPL-3.0 text](licenses/LGPL-3.0.txt), originally supplied as Aptik's LICENSE.md. | Retained unchanged for provenance; no specific LGPL-covered inherited component has yet been identified conclusively. |
| External libraries and tools | Their respective original licenses and copyright notices. | Distribution-provided dependencies are not relicensed by AptCarry. |
| AptCarry application artwork | GPL-3.0-or-later, explicitly marked in each SVG. | 29 newly drawn SVGs replace the historical assets; the original project credits are preserved for provenance. |

**Restic acknowledgement:** BSD 2-Clause License, Copyright (c) 2014, Alexander Neumann <alexander@bumpern.de>. All rights reserved. Direct redistribution of Restic code must retain the upstream copyright, conditions and warranty disclaimer in source and/or binary documentation as required by its license.

**Debark acknowledgement:** Copyright 2026 The debark Authors (https://github.com/inferops/debark). The upstream engine and GUI are both licensed under Apache License, Version 2.0. Any future redistribution of Apache-licensed material must include the applicable license, retain required attribution and NOTICE content, and identify modified files as required by that license. The upstream NOTICE files describe Debark itself, not software currently included in AptCarry. Debark also publishes a separate [trademark policy](https://github.com/inferops/debark/blob/main/TRADEMARK.md); factual attribution does not imply endorsement or permission to use the Debark name or logo as AptCarry branding.

The remaining reviewed projects have GPL-family licensing: Aptik and Timeshift's inherited/reference Vala notices and MintBackup's Debian copyright use GPL-2.0-or-later; Pika Backup declares GPL-3.0-only in its workspace metadata; APT Offline supplies GPL version 3 in its root LICENSE; its launcher and `apt_offline_core/AptOfflineCoreLib.py` explicitly grant GPL-3.0-or-later, while `apt_offline_core/AptOfflineLib.py` grants GPL-2.0-or-later. Check file-level terms before any direct port.

The Creative Commons entries above apply to the specified metadata or artwork, not to the projects' executable code. If that material is ever reused, preserve the required attribution, license and change notices and comply with applicable ShareAlike terms. The Timeshift `icons/README` identifies Mathjax_Fractur as its icon font but does not establish the font's license; its terms would need independent verification before reuse. Pika's README credits BorgBackup as its backend; AptCarry does not bundle that backend or its artwork. Upstream sponsorships and hosting providers are not AptCarry sponsors.

Debark's [engine dependency review](https://github.com/inferops/debark/blob/main/docs/security/dependency-review.md) and [GUI dependency review](https://github.com/inferops/debark/blob/main/gui/docs/dependency-review.md) identify additional upstream dependency terms, including MIT, BSD-3-Clause, Apache-2.0 and public-domain material. These are historical upstream review records, not an AptCarry dependency inventory. Do not infer that these dependencies are included in AptCarry from these references.

The [branch license and provenance audit](LICENSE-AUDIT.md) identified historical artwork with incomplete provenance, including three elementary Symbolic Icon Theme SVGs and three Timeshift-matching status PNGs. Thanks to the elementary icon-theme and Aptik/Timeshift contributors for their historical work. All 31 historical image files have been removed from the current tree or replaced by 29 newly drawn, explicitly GPL-3.0-or-later SVGs, including the application icon. Old screenshots were removed. The GTK icon lookup retains the existing icon names and uses the SVG fallback. The original audit and historical acknowledgements remain available; historical Git objects are not rewritten. Seven inherited Vala notices have since been restored from the original Aptik and Aptik GTK copyright evidence. Native dependency candidate inventories and copyright documents were collected and reviewed for all three native builds; remaining free-form notice interpretation and exact-release clearance are pending. See the [feature regression review](REGRESSION-REVIEW.md).

For inherited notices, preserved license texts, and detailed adaptation scope, see [supplemental licensing information](licenses/README.md) and [UPSTREAM-REFERENCES.md](UPSTREAM-REFERENCES.md). These references are not an exhaustive audit of every upstream dependency. If third-party code is incorporated later, retain its exact applicable license and notices alongside the distributed code, and update Debian copyright metadata. Credits alone do not replace those obligations.

## License

AptCarry's combined application is distributed under the GNU General Public License, version 3 or later (GPL-3.0-or-later). The inherited source files retain their original GPL-2.0-or-later notices; those permissions and original copyright notices are unchanged. The repository migration helper is GPL-3.0-or-later.

- [LICENSE](LICENSE) — primary GPL version 3 license text.
- [Supplementary licensing information](licenses/README.md) — inherited license material and scope.
- [AUTHORS](AUTHORS) — upstream attribution.
- [Debian copyright](debian/copyright) — package copyright and license information.

Individual inherited assets may have additional terms. Their original notices and metadata are retained; this cleanup does not relicense third-party material.

---

<div align="center">

<img src="src/gtk/share/pixmaps/aptcarry-gtk.svg" width="48" alt="AptCarry">

**AptCarry**

*New installation. Same environment.*

Made for the Linux community.

[GitHub](https://github.com/Sumon-Kayal/aptcarry) · [Issues](https://github.com/Sumon-Kayal/aptcarry/issues) · [Releases](https://github.com/Sumon-Kayal/aptcarry/releases)

</div>

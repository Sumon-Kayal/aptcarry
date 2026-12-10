<div align="center">
<img src="src/gtk/share/pixmaps/aptcarry-gtk.svg" width="112" alt="AptCarry logo">

# AptCarry

**Linux Backup & Migration Manager**

*New installation. Same environment.*

[![Build and Test](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/build.yml/badge.svg)](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/build.yml)
[![CodeQL](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/codeql.yml/badge.svg)](https://github.com/Sumon-Kayal/aptcarry/actions/workflows/codeql.yml)
[![License: GPL-3.0-or-later](https://img.shields.io/badge/license-GPL--3.0--or--later-green)](LICENSE)
[![Version](https://img.shields.io/badge/version-1.0.0--dev3-blue)](CHANGELOG.md)

[Releases](https://github.com/Sumon-Kayal/aptcarry/releases) · [User manual](MANUAL.md) · [Changelog](CHANGELOG.md) · [Issues](https://github.com/Sumon-Kayal/aptcarry/issues)

</div>

## About

I'm [Sumon Kayal](https://github.com/Sumon-Kayal). I maintain AptCarry as a free and open-source continuation of Tony George's Aptik project. My goal is to make moving to a fresh Debian-based Linux installation easier without rebuilding an entire personal environment from scratch.

I keep the native Vala command-line interface and GTK3 frontend in one Debian package, with modern APT repository handling and safer backup workflows.

> [!IMPORTANT]
> AptCarry is at `1.0.0~dev3`. Native builds have passed, but full backup and restore validation is still pending. Keep an independent backup and test restoration in a disposable environment.

## Features

- Back up and restore APT package selections, caches and third-party repositories.
- Migrate users, groups, cron tasks, mounts, dconf settings, fonts, themes and icons.
- Back up selected home data and custom files, with staged home backup generations.
- Use modern deb822 repositories and scoped signing keys, with cross-release safeguards.
- Inspect, copy and export GTK session logs; privileged CLI operations have private bounded logs.

## System requirements

I build AMD64 packages for **Ubuntu 24.04 LTS (Noble)**, **Ubuntu 26.04 LTS (Resolute)** and **Debian 13 (Trixie)**. Linux Mint 22.x, LMDE 7 and Ubuntu Cinnamon are compatibility targets; complete runtime validation is pending. AptCarry requires APT, GTK3 for the graphical interface and administrative access for system migration.

See [installation and compatibility](docs/INSTALLATION.md).

## Installation

Download the matching package from [Releases](https://github.com/Sumon-Kayal/aptcarry/releases) when available, or extract a development package from a successful [GitHub Actions build](https://github.com/Sumon-Kayal/aptcarry/actions).

From the extracted artifact directory:

```bash
sha256sum -c SHA256SUMS
sudo apt install ./aptcarry_*.deb
```

Choose a directory containing only the package intended for your distribution. See the [installation guide](docs/INSTALLATION.md) for release assets, artifact names and uninstall instructions.

## Usage

Launch AptCarry from the application menu or run:

```bash
aptcarry-gtk
```

For the command-line interface:

```bash
aptcarry --help
```

See the [usage guide](docs/USAGE.md) and [full user manual](MANUAL.md).

## Documentation

| Guide | Description |
| --- | --- |
| [Installation](docs/INSTALLATION.md) | Compatibility, downloads and uninstall |
| [Usage](docs/USAGE.md) | GTK, CLI and logs |
| [User manual](MANUAL.md) | Detailed backup and restoration options |
| [Building from source](docs/BUILDING.md) | Dependencies, builds, tests and CI |
| [Backup safety](docs/SECURITY.md) | Migration safeguards and limitations |
| [Project status](docs/STATUS.md) | Validation and outstanding work |
| [Release policy](RELEASES.md) | Native versioning, cadence and readiness gates |
| [Acknowledgements](docs/ACKNOWLEDGEMENTS.md) | Upstream credits and third-party notices |
| [License audit](LICENSE-AUDIT.md) | Source, asset and dependency evidence |
| [Regression review](REGRESSION-REVIEW.md) | Feature test results and limitations |

## Contributing

I welcome bug reports, compatibility fixes, translations and focused regression tests. Please open an [issue](https://github.com/Sumon-Kayal/aptcarry/issues) or a [pull request](https://github.com/Sumon-Kayal/aptcarry/pulls). Preserve upstream attribution and avoid unnecessary architectural changes.

## Acknowledgements

I thank **Tony George** for the original Aptik and Aptik GTK code, and the ReAptik, Timeshift, MintBackup, Restic, Pika Backup, Debark and APT Offline communities for their work and reference designs. The donation links support Tony George, not me.

### Third-party licenses and notices

I keep the full credits, non-GPL license inventory, copyright and NOTICE references in [Acknowledgements](docs/ACKNOWLEDGEMENTS.md#third-party-licenses-and-notices). See also [AUTHORS](AUTHORS) and [upstream references](UPSTREAM-REFERENCES.md).

## License

I distribute the combined application under [GPL-3.0-or-later](LICENSE), preserving original GPL-2.0-or-later source permissions and applicable component-specific terms. The restored application icon's individual provenance remains under review.

See [supplemental licensing](licenses/README.md) and [Debian copyright](debian/copyright).

# AptCarry

<img src="src/gtk/share/pixmaps/aptcarry-gtk.svg" alt="AptCarry icon" width="96" align="right">

**Linux Backup & Migration Manager**

*New installation. Same environment.*

AptCarry is an independent continuation of [Aptik](https://github.com/teejee2008/aptik) by Tony George, built on the combined ReAptik source from this repository. It helps you back up selected parts of a Linux installation and restore them on a compatible system.

**Development version:** `1.0.0~dev2`. Ubuntu 24.04 and 26.04 native package builds and installation checks passed in CI. Debian 13 compilation passed, with a packaging-permission fix pending CI verification. Full migration testing remains pending.

## Features

- Vala command-line application and GTK3 graphical interface, installed together by one `aptcarry` package.
- Backup and restore package selections, repositories, package caches, selected files, accounts, desktop settings, cron tasks, fonts and themes.
- Modern deb822 repository inventory, scoped signing keys and cross-release repository safeguards.
- Independent executables (`aptcarry`, `aptcarry-gtk`), configuration (`~/.config/aptcarry`), resources and PolicyKit identity.

## Target platforms

| Distribution | Architecture | Status |
| --- | --- | --- |
| Ubuntu 24.04 LTS (Noble) | AMD64 | Native build target |
| Ubuntu 26.04 LTS (Resolute) | AMD64 | Native build target |
| Debian 13 (Trixie) | AMD64 | Native build target |
| Linux Mint 22.x / LMDE 7 | AMD64 | Derivative targets, unverified |

## Download test builds

After the workflow reaches the default branch, open **Actions → Test Release (AMD64) → Run workflow**. Select the branch and either Ubuntu 24.04, Ubuntu 26.04, Debian 13 or all three. Download the matching artifact (`aptcarry-noble-amd64`, `aptcarry-resolute-amd64` or `aptcarry-trixie-amd64`).

Each artifact contains one combined Debian package and SHA256 checksums:

```bash
sha256sum -c SHA256SUMS
sudo apt install ./aptcarry_*.deb
aptcarry-gtk
```

Do not mix packages from different distribution releases. Manual test builds upload Actions artifacts; the separate Release workflow publishes tagged builds. Push a version tag (or dispatch the Release workflow against an existing version tag using `gh workflow run release.yml --ref v1.0.0`). Branch dispatches do not publish releases.

## Build locally

```bash
./build-packages.sh --install-deps
cd dist
sha256sum -c SHA256SUMS
sudo apt install ./aptcarry_*.deb
```

## Usage and safety

```bash
aptcarry-gtk
aptcarry --help
```

AptCarry performs privileged operations. Test backup and restore in a disposable VM. Backups can contain sensitive information and are not encrypted by default. Use a compatible distribution, release and architecture. Scoped repository restore requires independently installed matching vendor keys; legacy unscoped restore and global APT key trust are opt-in via `--legacy-repos` and are unavailable without `apt-key`. Ubuntu PPAs are skipped on Debian. Old backups and parallel installation are not yet runtime-tested.

See [MANUAL.md](MANUAL.md) for inherited usage details and [CHANGELOG.md](CHANGELOG.md) for development history.

## Development

```bash
python3 -m unittest discover -s tests -v
```

Automatic CI and manual test releases share the native build workflow. Each job checks package architecture, checksums, installed version, launcher and repository helper. The existing CodeQL workflow is retained.

## Credits and licensing

Based on Aptik and Aptik GTK by Tony George and contributors, and this repository's combined ReAptik source. The original LICENSE, COPYING, LICENSE.md, AUTHORS, Debian copyright file, source copyright notices and historical changelog are retained. No relicensing is intended.

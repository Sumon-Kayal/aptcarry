# AptCarry

<img src="components/gtk/src/share/pixmaps/aptcarry-gtk.svg" alt="AptCarry icon" width="96" align="right">

**Linux Backup & Migration Manager**

*New installation. Same environment.*

AptCarry is an independent continuation of [Aptik](https://github.com/teejee2008/aptik) by Tony George. It is designed to back up selected parts of a Linux installation and restore them on a compatible system, using a Vala CLI and GTK3 interface.

> **Source import pending:** this branch contains the initial AptCarry branding and build workflow setup. The complete 1.0.0-dev2 source snapshot must be imported before builds can succeed. See [IMPORT-SOURCE.md](IMPORT-SOURCE.md). Do not merge until the import and build checks are complete.

## Target platforms

| Distribution | Architecture |
| --- | --- |
| Ubuntu 24.04 LTS (Noble) | AMD64 |
| Ubuntu 26.04 LTS (Resolute) | AMD64 |
| Debian 13 (Trixie) | AMD64 |
| Linux Mint 22.x / LMDE 7 | Derivative targets; unverified |

## Test releases

After source import and merging the workflow into the default branch, open **Actions → Test Release (AMD64) → Run workflow**, select the branch and distribution, and download the matching artifact. Each target produces separate CLI and GTK Debian packages and SHA256 checksums.

## Licensing

The existing repository LICENSE is unchanged. Original Aptik source notices, license texts, authors and Debian changelogs must be retained during import. No relicensing is intended.

Native builds and runtime compatibility have not been verified.

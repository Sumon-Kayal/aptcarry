# Non-Debian Linux: experimental source builds and migration

[Back to README](../README.md) · [Build guide](BUILDING.md) · [Usage](USAGE.md)

AptCarry's native Debian-package release matrix remains Ubuntu 24.04, Ubuntu 26.04 and Debian 13 (AMD64). The source includes inherited Pacman and DNF/YUM backends and a host-aware GTK interface. Separate experimental Arch and Fedora source-build/X11 startup tests have passed at 5220796; these do not validate privileged backup/restore or expand the native release matrix. The instructions below are experimental, not a promise of runtime support.

## Distribution families

| Family | Distribution examples | Current scope |
| --- | --- | --- |
| Debian/Ubuntu | Debian, Ubuntu, Linux Mint, LMDE, Ubuntu Cinnamon | Native Debian packages for the three tested base releases; derivative runtime testing remains pending |
| Arch | Arch Linux, EndeavourOS, Manjaro | Experimental source build; inherited Pacman backend |
| Fedora/RPM | Fedora Workstation; Fedora derivatives | Experimental source build; inherited DNF/YUM backend |
| Enterprise RPM | RHEL, Rocky Linux, AlmaLinux, CentOS Stream | DNF/YUM detection exists; build dependencies and versions vary; no tested support |
| Other Linux | openSUSE, Gentoo, Void, Alpine, NixOS | No dedicated package backend or verified build/install procedure; source portability requires separate evaluation |

Distribution detection prefers ID and ID_LIKE from os-release, with executable detection as a fallback only when OS identity is absent. Package tools must also exist. This avoids classifying a known non-Debian system as Debian simply because dpkg is installed. Do not install a foreign package manager to force recognition. Public releases include Fedora 45 and Arch rolling source archives with manual build instructions. RPM and Arch packages are built internally and included in the universal AMD64 installer; they are not separate public release assets. No Flatpak is provided.

## Feature portability

The following is a source-level assessment, not a successful cross-distribution migration test.

| Category | Non-Debian source-build scope | Important limitations |
| --- | --- | --- |
| Home files and personal data | Intended to work without package migration | GNU tools, Python archive helper, existing target users and compatible filesystem required; ordinary backup publication needs atomic directory exchange |
| Application settings | Selected home files | Settings depend on application and desktop versions; caches and dconf database excluded by default |
| dconf | Separate optional category | Requires dconf and compatible schemas/user session; not a universal desktop-settings exporter |
| Fonts | System fonts in /usr/share/fonts | rsync and fontconfig required; user fonts follow home backup |
| GTK themes and icons | System theme/icon directories | GTK compatibility and valid archives required; icon cache utility may be needed; user themes follow home backup |
| Users and groups | Local account files and account tools | UID/GID, shells, group names and password policies differ; avoid blind cross-family restore |
| Cron | User crontabs and supported /etc/cron.* directories | Requires cron; systemd timers are not migrated by this category |
| Mount entries | fstab/crypttab entries | Device identifiers, encryption and filesystem layouts must match; review before restore |
| Custom files | Explicit paths, validated system archive restoration | System archives reject links and special files; restore can overwrite existing files |
| Package selections | Inherited Pacman and DNF/YUM backends | Experimental and opt-in by default outside Debian; no package-name translation between families |
| Package cache and repositories | Debian and Arch only | Fedora/RHEL cache and repository backends are incomplete and disabled; Arch recognizes gzip-independent legacy xz and modern zstd package archives; modern scoped APT handling is Debian/Ubuntu-specific |
| Encrypted home | Legacy eCryptfs support | Utilities must be installed beforehand; no automatic package installation and no general LUKS/fscrypt migration guarantee |

Home archives do not explicitly guarantee ACLs, extended attributes, SELinux labels or arbitrary link preservation. Do not copy live system configuration or package databases between distribution families. For Fedora, keep SELinux enforcing; test relabeling and permission behavior on a disposable system instead of disabling security controls.

## Build from source

Use a disposable native installation or VM with a supported modern Vala compiler (0.56 or newer), GNU build tools, GTK3, GLib/GIO, libgee, JSON-GLib and VTE GTK3 (`vte-2.91`). Python 3 must provide the tarfile extraction-filter API used by the archive helper (Python 3.12+ or a distribution backport). A writable conventional /usr installation is assumed; immutable systems and unusual filesystem layouts need separate packaging work.

### Arch Linux family

On a current Arch installation, update the system and install development libraries using the native package manager:

```bash
sudo pacman -Syu --needed base-devel git vala glib2 libgee json-glib gtk3 vte3
sudo pacman -S --needed python bash coreutils findutils grep gawk util-linux \
    tar gzip xz pv rsync polkit librsvg fontconfig dconf cronie which
```

Use the repositories appropriate to the specific Arch derivative. The package names are based on the [Arch package index](https://archlinux.org/packages/), including [Vala](https://archlinux.org/packages/extra/x86_64/vala/), [GTK3 VTE](https://archlinux.org/packages/extra/x86_64/vte3/) and [libgee](https://archlinux.org/packages/extra/x86_64/libgee/). Avoid partial Arch upgrades. Installing cron does not automatically guarantee an enabled scheduler; configure it only if needed.

### Fedora family

On a conventional Fedora Workstation installation:

```bash
sudo dnf install gcc make git pkgconf-pkg-config vala glib2-devel \
    libgee-devel json-glib-devel gtk3-devel vte291-devel
sudo dnf install python3 bash coreutils findutils grep gawk util-linux \
    tar gzip xz pv rsync polkit librsvg2 fontconfig dconf cronie \
    gtk-update-icon-cache shadow-utils which
```

Use the packages for the installed Fedora release. See Fedora's package indexes for [VTE GTK3 development files](https://packages.fedoraproject.org/pkgs/vte291/vte291-devel/), [libgee](https://packages.fedoraproject.org/pkgs/libgee/libgee-devel/), [JSON-GLib](https://packages.fedoraproject.org/pkgs/json-glib/json-glib-devel/) and [GTK3](https://packages.fedoraproject.org/pkgs/gtk3/gtk3-devel/). Enterprise RPM derivatives may need additional repositories or newer libraries; the Fedora command is not a verified RHEL/Rocky/AlmaLinux recipe.

Both examples include tools for optional dconf, cron, font and icon categories. Install an appropriate graphical PolicyKit authentication agent for GTK privileged operations, and verify that `pkexec` is available. Use the CLI if no graphical session is available. A full desktop installation normally already includes many of these tools. The package-manager backends may require additional tools, and are outside this guide's recommended non-package workflow.

### Compile and inspect installation

```bash
git clone --branch updatea https://github.com/Sumon-Kayal/aptcarry.git
cd aptcarry
valac --version
pkg-config --modversion glib-2.0 gio-unix-2.0 gee-0.8 json-glib-1.0 gtk+-3.0 vte-2.91
python3 -c 'import tarfile; assert hasattr(tarfile, "tar_filter")'
make
python3 -m unittest discover -s tests -v
stage="$(mktemp -d)"
make DESTDIR="$stage" install
find "$stage" -type f -print
```

The regression suite includes Debian repository fixtures; passing those tests is not evidence of native Pacman or DNF behavior. If compilation or tests fail, record the OS, tool versions and exact error. Do not bypass failing tests.

The source makefiles install into /usr by default. The CLI expects helpers under /usr/share/aptcarry and Python at /usr/bin/python3; arbitrary install prefixes are not currently supported for normal operation. The staged install allows inspection before modifying the host. On a disposable test host, after confirming there is no existing package-managed AptCarry installation or path collision:

```bash
sudo make install
aptcarry --version
aptcarry --sysinfo
aptcarry --help
aptcarry-gtk
```

The installation is not tracked by Pacman or DNF. Keep the exact checkout for removal; native packaging is preferable when it becomes available.

```bash
sudo make uninstall
```

Use that command only for the matching source installation, never to remove a package-managed copy. Do not use Debian's build-packages.sh or install a .deb on these distributions.

## Start with personal data

Use a separate existing backup directory outside the home being archived, preferably on a Linux filesystem supporting atomic exchange. Replace the example path with a dedicated, empty trial directory at the actual mounted backup location. A selected-user home backup publishes a new active generation containing only the selected users; older archives can remain in retained `.home-generation-*` directories but ordinary restore uses `home/files/`. Do not reuse an existing multi-user backup directory for this trial.

```bash
sudo aptcarry --backup-home --users "$USER" --basepath /path/to/backup
```

For the first restore test, use a disposable target with the matching login and an independent backup. Review the archive first; restoration is privileged and can overwrite files.

```bash
sudo aptcarry --restore-home --users "$USER" --basepath /path/to/backup
```

For a broader migration, use `--backup-all --data-only` and `--restore-all --data-only` with explicit `--skip-*` flags for unwanted categories. The combined mode skips packages, package caches, repositories and scripts, not accounts, mounts or system configuration. A conservative cross-family trial can skip users, groups, mounts, cron, dconf, fonts, icons, themes and custom files in addition to the data-only option. Use matching existing users and review archive compatibility before adding categories.

In GTK, **Overview** and **Preferences** display the detected host and backend scope. Start with the **Personal data / home** profile and review your categories and users before confirming. See [guided usage](USAGE.md#guided-backup-and-restore) for storage, history, progress and restore limitations. Guided Backup and Restore open the selected-categories page in Easy, Advanced and Expert modes. Missing tools and unavailable backends disable combined options and hide unsupported individual sidebar pages. **Exclude package migration** deselects the three package categories and scripts; other categories remain unchanged. Fedora/RHEL exposes the inherited package-selection page, not the unimplemented cache or repository pages. Other Linux hosts without a recognized backend can use the non-package GUI categories when prerequisites are present. The separate experimental workflow now checks the installed CLI feature contract, X11 startup, sidebar capabilities, profiles, navigation/search and command status; the expanded checks await fresh CI validation and do not test actual package enumeration, authorization or migration. The terminal starts as the desktop user in their home directory; privileged operations request PolicyKit authorization individually. No administrative terminal is started automatically. Offline restore means the selected local restore path does not require AptCarry's network precheck; it does not mean dependencies are bundled or all application data is portable.

## Validation boundary

The new internal non-Debian package and universal installer workflows require fresh CI validation; no successful privileged cross-family round-trip is claimed. The three DEB release targets are unchanged; release publication additionally requires experimental Arch/Fedora internal package and GUI jobs, and universal installer assembly. See the [experimental source GUI workflow](../.github/workflows/linux-gui.yml) and [Arch/Fedora GUI CI 48534240042](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48534240042) for startup test evidence. Report build and migration results with the exact commit, OS release, desktop, filesystem, category selections and sanitized logs. See [backup safety](SECURITY.md) and [regression review](../REGRESSION-REVIEW.md).

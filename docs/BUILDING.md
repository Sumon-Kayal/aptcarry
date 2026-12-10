# Building and development

[Back to README](../README.md)

The CLI and GTK frontend are maintained together, with native Debian packaging for each distribution. The commands below reproduce the build and test process.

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

The existing VTE compatibility fallback for versions older than 0.52 is retained for source compatibility. Current native build targets remain Ubuntu 24.04, Ubuntu 26.04 and Debian 13; the fallback does not imply support for older distributions.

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
├── aptcarry_1.0.0~dev4_amd64.deb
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

The regression suite includes 41 test methods: 20 repository tests, three artwork tests, six backup/log tests, six data-only checks, five Linux GUI compatibility checks and one donation-removal check. The bounded-log test requires the Vala compiler. It covers repository migration, artwork, atomic home generation publication, restore category checks and bounded operation logs. The suite does not replace end-to-end system migration testing.

## Experimental non-Debian source builds

The GNU makefiles compile and install the CLI, GTK frontend, Python helpers and PolicyKit policy independently of Debian packaging. See [Non-Debian Linux](NON-DEBIAN.md) for Arch/Pacman and Fedora/DNF dependency recipes, staged installation, source uninstallation and feature limitations. The separate experimental container workflow exercises related dependency recipes, compilation and X11 startup; [Arch/Fedora GUI CI 48534240042](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48534240042) passed at 5220796; this is not full runtime validation. The native package builder remains Debian-specific; no RPM or Arch package is generated.

## GitHub Actions

AptCarry uses four GitHub Actions workflows for automated compilation, package verification, regression testing, experimental GUI startup tests and security analysis. External actions are pinned to exact release commits and use Node.js 24.

| Workflow | Purpose |
| --- | --- |
| `build.yml` | Automatic CI, manual AMD64 package/debug builds, and reusable native builds |
| `release.yml` | Tagged public releases |
| `codeql.yml` | Automated workflow security analysis |
| `linux-gui.yml` | Separate experimental Arch and Fedora source builds, regression checks and X11 startup and GUI capability smoke tests |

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

Each successful package build produces a combined AMD64 Debian package and SHA256 checksums. Separate native license-evidence artifacts contain installed package versions, dependency candidates, copyright records and binary linkage for Noble, Resolute and Trixie. These are audit inputs, not an exhaustive SBOM or legal clearance. To build standalone development binaries instead, choose `debug` as the artifact type. Debug builds use Ubuntu 24.04 AMD64 regardless of the distribution selector and upload the CLI, GTK binary, README, documentation guides, original application icon, attribution and license files. Debug binaries are not a substitute for installing the native Debian package, which supplies privileged helpers, launchers and runtime dependencies.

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

Public releases are generated using version tags matching `debian/changelog`. Prefix the Debian version with `v` and replace any `~` with `-` because Git does not permit `~` in tag names. For example, `1.0.0~dev4` requires `v1.0.0-dev4`, and `1.0.0` requires `v1.0.0`. Mismatched tags fail before native package builds or release publication.

The release workflow independently builds packages for supported distributions and publishes the packages, source archive, and checksums. All prerelease tags are marked as GitHub prereleases. Stable tags require version-specific maintainer approval in [RELEASES.md](../RELEASES.md) after the documented runtime and security gates are met. Manual release dispatch must target an existing version tag; branch dispatches do not publish releases.

The fixed release cadence targets fortnightly development builds, monthly alpha/beta milestones during active development, and six-monthly stable feature releases when quality gates pass. AptCarry remains a development build: partial backup functionality has been observed on Linux Mint, but full migration is not yet verified.

## Project Structure

```text
aptcarry/
├── .github/
│   └── workflows/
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
├── UPSTREAM-REFERENCES.md
├── build.sh
├── build-packages.sh
└── makefile
```

The command-line application and GTK frontend are maintained together and distributed as a single package.

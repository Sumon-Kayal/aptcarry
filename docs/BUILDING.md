# Building and development

[Back to README](../README.md)

The CLI and GTK frontend are maintained together. The only supported build targets are Ubuntu 24.04, Ubuntu 26.04 and Debian 13 (AMD64).

## Building from Source

### Clone the Repository

```bash
git clone https://github.com/Sumon-Kayal/aptcarry.git
cd aptcarry
```

### Install native Debian-family build dependencies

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

### Build a Debian package locally for the current machine

The local package builder creates **one native DEB for the machine you are currently running**. It does not cross-build packages for the other supported distributions. Run it only on one of these supported AMD64 systems:

- Ubuntu 24.04 LTS (Noble)
- Ubuntu 26.04 LTS (Resolute)
- Debian 13 (Trixie, the current supported Debian stable release)

First, confirm the operating system release and architecture:

```bash
. /etc/os-release
printf 'System: %s %s (%s)\n' "$ID" "$VERSION_ID" "$VERSION_CODENAME"
printf 'Architecture: %s\n' "$(dpkg --print-architecture)"
```

Proceed only when the values identify Ubuntu `24.04` / `noble`, Ubuntu `26.04` / `resolute`, or Debian `13` / `trixie`, and the architecture is `amd64`. Do not use this procedure to produce a package for a different distribution or release.

From the repository root, install the required build dependencies and build the package:

```bash
./build-packages.sh --install-deps
```

The script installs the Debian packaging and application build dependencies, checks the declared package build dependencies, and invokes `dpkg-buildpackage -us -uc -b` on the current machine. It builds the native package without signing it. The resulting DEB and its SHA256 checksum are written to `dist/`.

Verify the generated checksum:

```bash
cd dist
sha256sum -c SHA256SUMS
```

Install the locally built package when ready:

```bash
sudo apt install ./aptcarry_*.deb
cd ..
```

Build on each target distribution separately if you need packages for all three supported systems. For cross-distribution release bundles, use the GitHub Actions native build/release workflows instead.

### Compile the Application

```bash
make
```

The root `make` target compiles the CLI and GTK frontend and automatically writes a timestamped build log to `build-logs/`. The same logger captures the full output from the local Debian package builder:

```text
build-logs/
└── aptcarry-build-20261229T120000Z-XXXXXX.log
```

Build output is still streamed to the terminal. Each log records the UTC start/end time, command, working directory, complete command output and final exit status. Log files are created with owner-only permissions and the directory is excluded from Git.

To choose another log directory, set `APT_CARRY_BUILD_LOG_DIR` before running the build:

```bash
APT_CARRY_BUILD_LOG_DIR="$HOME/aptcarry-build-logs" make
APT_CARRY_BUILD_LOG_DIR="$HOME/aptcarry-build-logs" ./build-packages.sh
```

A failed build retains its log and returns the original non-zero command exit status. If the logger cannot write the log, the build also fails rather than silently reporting an incomplete log. GitHub Actions continues to retain its own workflow and diagnostic logs independently.

### Compiler debug information

The Vala build rules pass `-g` to the generated C compiler so Debian's `dh_dwz` stage receives DWARF information instead of reporting missing `.debug_info` sections. The normal package pipeline strips the installed binaries. The current `build-packages.sh` wrapper sets `APT_CARRY_NO_DBGSYM=1`, so local builds and the native CI jobs that call this wrapper omit the separate `-dbgsym.ddeb` artifact while still producing the regular DEB. Release assembly reuses those native package artifacts; it does not independently regenerate debug-symbol packages.

### GTK, GLib and VTE API maintenance

The GTK frontend and CLI share several Vala utility modules, so API updates must be applied consistently to both copies where both are present. The current maintenance changes replace deprecated GTK layout and chooser APIs, use the current GLib thread and process-I/O interfaces, and use the current D-Bus proxy constructor. Keep the GTK3/VTE runtime target unchanged; replacing a deprecated API is not a promise of GTK4 compatibility.

The terminal starts its VTE child asynchronously so the GTK main loop is not blocked while the PTY is created. Treat the shell as usable only after the spawn callback supplies a valid child PID. A spawn error must leave the terminal unavailable and be reported in the application log. When changing this code, verify command submission, terminal exit/restart, and failure handling; do not add a synchronous spawn fallback to the UI path.

Compiler warnings should be reviewed by category rather than hidden globally. Do not suppress deprecation warnings project-wide: resolve supported API replacements individually, retain compatibility guards only where required, and record any intentional remaining warning with its reason. A successful build alone does not prove that every warning has been eliminated.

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

The regression suite covers repository migration, artwork, atomic home generation publication, restore category checks and bounded operation logs. The bounded-log test requires the Vala compiler. The suite does not replace end-to-end system migration testing.

## GitHub Actions

AptCarry uses six GitHub Actions workflows: Regression test bot, Build and test, Release, Test release, CodeQL and Code quality. Similar supported-distribution builds share a matrix in Build and test, while full release assembly is kept inside Release. Test release is a separate manual, single-branch and single-architecture package workflow. Third-party actions are pinned to exact commit SHAs, with their release versions noted in comments.

| Workflow | Purpose |
| --- | --- |
| `regression-bot.yml` | PR and branch regression suite across Ubuntu 24.04, Ubuntu 26.04 and Debian 13; Python/Vala tests, Python/shell syntax checks, job summaries and retained logs |
| `build.yml` | Automatic CI, manual AMD64 packages/debug/both, installed CLI and GTK regression checks, and an aggregate Regression gate |
| `release.yml` | Full test bundle or tagged public release |
| `test-release.yml` | Manual single-branch, single-architecture native DEB test bundle with checksum and 73-hour validity |
| `codeql.yml` | Automated workflow security analysis |
| `code-quality.yml` | Lint, workflow security and secret scanning |

### Regression gate

The GitHub Actions bot checks the installed CLI command contract and launches GTK as an isolated unprivileged user under Xvfb, with GLib critical messages treated as failures. It checks all three interface modes, workspace navigation, search filtering, profiles and command exit-status reporting. Native CI uploads GUI logs for diagnosis. Debug-only builds run the source/helper tests and compile binaries, but do not install or execute the GUI smoke contract. These are non-destructive tests, not visual pixel comparisons, Wayland tests or privileged migration certification.

The **Regression gate** job fails if any requested build, test or installation fails or is unexpectedly skipped. To enforce this on merges, make it a required status check in GitHub branch protection/rulesets. The workflows alone do not configure repository protection.

### Manual Build and Test

1. Open the repository's **Actions** tab.
2. Select **Build and test**.
3. Click **Run workflow**.
4. Select the desired source branch.
5. Select a distribution, combination (or `all`) and choose `packages`, `debug`, or `both` as the artifact type.
6. Run the workflow.

### Manual Test Release DEB

1. Open **Actions → Test release → Run workflow**.
2. Select the branch in GitHub's **Run workflow** branch selector. The optional `branch` input can override it when you need to build a different branch.
3. Select `amd64` or `arm64`. The ARM64 job is an experimental native test build and is not an officially supported release target.
4. Run the workflow. It executes the regression suite, builds one native DEB, and uploads a `.tar.gz` bundle plus a portable `.sha256` sidecar.
5. Extract the archive and run `./verify.sh` before using the package. It checks the inner SHA256 manifest and rejects the bundle after its exact 73-hour validity window.

GitHub artifact retention only accepts whole-day values, so the uploaded artifact is stored for four days; the embedded expiry check is the authoritative 73-hour validity limit. This workflow does not create a GitHub Release or sign/publish a production package. For the complete unsigned four-asset release candidate, use **Actions → Release → Run workflow** with `release_mode` set to `test-artifacts`.

Available build targets:

- All distributions
- Ubuntu 24.04 LTS
- Ubuntu 26.04 LTS
- Debian 13
- Ubuntu 24.04 + Ubuntu 26.04
- Ubuntu 24.04 + Debian 13
- Ubuntu 26.04 + Debian 13
- Ubuntu 24.04 + Ubuntu 26.04 + Debian 13 (`ubuntu-24.04,ubuntu-26.04,debian-13`; equivalent to `all` for packages)

The Build and test, Release, CodeQL and Code quality workflows use `ubuntu-latest` (rolling Ubuntu LTS) for their GitHub-hosted jobs. Distribution-specific package and debug builds run in native containers, so runner image updates cannot silently change the package target. The dedicated Test release workflow uses native Ubuntu 24.04 x86-64 or ARM64 hosted runners to match the selected package architecture. Each supported AMD64 release package is built independently using its matching native distribution environment.

| Distribution | Build Environment |
| --- | --- |
| Ubuntu 24.04 LTS | `ubuntu:24.04` container |
| Ubuntu 26.04 LTS | `ubuntu:26.04` container |
| Debian 13 | `debian:13` container |

Each successful package build produces a combined AMD64 Debian package and SHA256 checksums. Separate native license-evidence artifacts contain installed package versions, dependency candidates, copyright records and binary linkage for Noble, Resolute and Trixie. These are audit inputs, not an exhaustive SBOM or legal clearance. Choose `debug` for standalone development binaries only or `both` for native packages plus standalone debug binaries. Debug builds use an Ubuntu 24.04 AMD64 container regardless of the distribution selector and upload the CLI, GTK binary, README, documentation guides, original application icon, attribution and license files. Debug binaries are not a substitute for installing the native Debian package, which supplies privileged helpers, launchers and runtime dependencies.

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

Release workflows build three native AMD64 Debian packages (Ubuntu 24.04, Ubuntu 26.04 and Debian 13) plus one complete source archive. The assembled bundle contains exactly those four assets and `SHA256SUMS`; no AppImage or Arch/Fedora package is produced. All prerelease tags are marked as GitHub prereleases. Stable tags require version-specific maintainer approval in [RELEASES.md](../RELEASES.md) after the documented runtime and security gates are met. Use **Release → Run workflow** with `test-artifacts` (the default) for an unsigned artifact-only bundle. Use **Build and test** for selected individual native/debug builds. To publish, dispatch from the actual existing version tag and choose `publish`; `release_tag` is optional confirmation, not a checkout override. Every release build uses the triggering commit, and publication requires that commit to be merged into the default branch. Actions cache access is disabled. Configure the GPG signing environment and secrets in [RELEASES.md](../RELEASES.md#manual-tag-selection-and-release-signing); publication requires a verified detached signature of `SHA256SUMS`. Tag pushes publish only after all three native package builds, source archive assembly, exact four-asset validation and signature verification pass. No branch dispatch or partial build can publish.

AptCarry remains a development build. Full backup and restore migration has not yet been verified; derivative distributions are not supported targets.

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

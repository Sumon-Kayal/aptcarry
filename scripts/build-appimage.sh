#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Assemble a universal installer from verified native build artifacts.
set -euo pipefail
cd "$(dirname "$0")/.."
test "$(uname -m)" = x86_64
: "${APPIMAGETOOL:?Set APPIMAGETOOL to appimagetool executable}"
: "${APPIMAGE_RUNTIME:?Set APPIMAGE_RUNTIME to x86_64 type2 runtime}"
: "${APPIMAGE_RUNTIME_SOURCE:?Set APPIMAGE_RUNTIME_SOURCE to matching runtime source archive}"
: "${APPIMAGE_RUNTIME_NOTICES:?Set APPIMAGE_RUNTIME_NOTICES to matching runtime license evidence directory}"
packages="$(realpath "${1:?Pass downloaded artifact directory}")"
version="$(sed -n '1s/.*(\([^)]*\)).*/\1/p' debian/changelog)"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(~(dev|alpha|beta|rc)[0-9]+)?$ ]]
stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT
app="$stage/AptCarry.AppDir"
mkdir -p "$app/packages"
install -Dm755 packaging/appimage/AppRun "$app/AppRun"
install -Dm755 packaging/appimage/select-target.sh "$app/select-target.sh"
install -Dm644 src/gtk/aptcarry-gtk.desktop "$app/aptcarry-gtk.desktop"
sed -i -e 's/^Exec=.*/Exec=AppRun/' -e 's/^Terminal=.*/Terminal=true/' "$app/aptcarry-gtk.desktop"
install -Dm644 src/gtk/share/pixmaps/aptcarry-gtk.svg "$app/aptcarry-gtk.svg"
install -Dm644 LICENSE "$app/usr/share/doc/aptcarry-installer/LICENSE"
install -Dm644 AUTHORS "$app/usr/share/doc/aptcarry-installer/AUTHORS"
install -Dm644 debian/copyright "$app/usr/share/doc/aptcarry-installer/copyright"
cp -a docs "$app/usr/share/doc/aptcarry-installer/"
mkdir -p "$app/usr/share/doc/aptcarry-installer/runtime"
cp -a "$APPIMAGE_RUNTIME_NOTICES"/. "$app/usr/share/doc/aptcarry-installer/runtime/"
cp -- "$APPIMAGE_RUNTIME_SOURCE" "$app/usr/share/doc/aptcarry-installer/runtime/"
printf '%s\n' "$version" > "$app/version"
for target in noble resolute trixie arch fedora; do
    case "$target" in
        arch) dir="$packages/aptcarry-arch-x86_64"; pattern='aptcarry-*.pkg.tar.zst' ;;
        fedora) dir="$packages/aptcarry-fedora-x86_64"; pattern='aptcarry-*.x86_64.rpm' ;;
        *) dir="$packages/aptcarry-$target-amd64"; pattern='aptcarry_*.deb' ;;
    esac
    (cd "$dir" && sha256sum -c SHA256SUMS)
    mapfile -t matches < <(find "$dir" -maxdepth 1 -type f -name "$pattern" -print)
    test "${#matches[@]}" = 1
    mkdir "$app/packages/$target"
    cp -- "${matches[0]}" "$app/packages/$target/"
    (cd "$app/packages/$target" && sha256sum -- * > SHA256SUMS)
done
mkdir -p dist-appimage
output="$PWD/dist-appimage/AptCarry-Installer-${version//~/-}-x86_64.AppImage"
ARCH=x86_64 APPIMAGE_EXTRACT_AND_RUN=1 "$APPIMAGETOOL" --runtime-file "$APPIMAGE_RUNTIME" "$app" "$output"
chmod 755 "$output"
(cd dist-appimage && sha256sum -- *.AppImage > SHA256SUMS)
# Exercise extraction and host selection without installing or authenticating.
APTCARRY_INSTALLER_CHECK_ONLY=1 APPIMAGE_EXTRACT_AND_RUN=1 "$output"

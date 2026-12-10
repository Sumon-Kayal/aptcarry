#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail
cd "$(dirname "$0")/.."
test "$(uname -m)" = x86_64
: "${APPIMAGETOOL:?Set APPIMAGETOOL to an absolute path to appimagetool}"
: "${APPIMAGE_RUNTIME:?Set APPIMAGE_RUNTIME to the x86_64 type2 runtime}"
version="$(sed -n '1s/.*(\([^)]*\)).*/\1/p' debian/changelog)"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(~(dev|alpha|beta|rc)[0-9]+)?$ ]]
make
stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT
app="$stage/AptCarry.AppDir"
make -C src/gtk DESTDIR="$app" install
install -Dm755 packaging/appimage/AppRun "$app/AppRun"
install -Dm644 src/gtk/aptcarry-gtk.desktop "$app/aptcarry-gtk.desktop"
install -Dm644 src/gtk/share/pixmaps/aptcarry-gtk.svg "$app/aptcarry-gtk.svg"
install -Dm644 LICENSE "$app/usr/share/aptcarry-appimage/LICENSE"
install -Dm644 AUTHORS "$app/usr/share/aptcarry-appimage/AUTHORS"
install -Dm644 debian/copyright "$app/usr/share/aptcarry-appimage/copyright"
cp -a docs "$app/usr/share/aptcarry-appimage/"
printf '%s\n' "$version" > "$app/usr/share/aptcarry-appimage/version"
mkdir -p dist-appimage
output="$PWD/dist-appimage/AptCarry-${version//~/-}-x86_64.AppImage"
ARCH=x86_64 APPIMAGE_EXTRACT_AND_RUN=1 "$APPIMAGETOOL" --runtime-file "$APPIMAGE_RUNTIME" "$app" "$output"
chmod 755 "$output"
(cd dist-appimage && sha256sum -- *.AppImage > SHA256SUMS)

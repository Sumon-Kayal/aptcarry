#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail
cd "$(dirname "$0")/.."
packages="$(realpath "${1:?Pass downloaded artifact directory}")"
version="$(sed -n '1s/.*(\([^)]*\)).*/\1/p' debian/changelog)"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(~(dev|alpha|beta|rc)[0-9]+)?$ ]]
version="${version//~/-}"
mkdir release-artifacts
for entry in noble:ubuntu-24.04 resolute:ubuntu-26.04 trixie:debian-13; do
    target="${entry%%:*}"
    label="${entry#*:}"
    dir="$packages/aptcarry-$target-amd64"
    (cd "$dir" && sha256sum -c SHA256SUMS)
    files=("$dir"/aptcarry_*.deb)
    test "${#files[@]}" = 1
    test -f "${files[0]}"
    cp -- "${files[0]}" "release-artifacts/AptCarry-$version-$label-amd64.deb"
done
cp -- "$packages/aptcarry-release-source/AptCarry-$version-source.tar.gz" release-artifacts/
shopt -s nullglob
files=(release-artifacts/*)
test "${#files[@]}" = 4
(cd release-artifacts && sha256sum -- * > SHA256SUMS && sha256sum -c SHA256SUMS)

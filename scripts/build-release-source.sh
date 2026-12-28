#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail
cd "$(dirname "$0")/.."
version="$(sed -n '1s/.*(\([^)]*\)).*/\1/p' debian/changelog)"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(~(dev|alpha|beta|rc)[0-9]+)?$ ]]
version="${version//~/-}"
mkdir -p source-artifact
out="$PWD/source-artifact"
git archive --format=tar.gz --prefix="aptcarry-$version/" HEAD > "$out/AptCarry-$version-source.tar.gz"
stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT
for target in fedora-45 arch-rolling; do
    prefix="aptcarry-$version-$target"
    mkdir "$stage/$prefix"
    git archive HEAD | tar -xf - -C "$stage/$prefix"
    cp "packaging/$target-build.md" "$stage/$prefix/BUILD-FIRST.md"
    tar -C "$stage" -czf "$out/AptCarry-$version-$target-source.tar.gz" "$prefix"
done

#!/bin/bash
set -e
for prog in pbuilder-dist make dpkg-source; do
    command -v "$prog" >/dev/null 2>&1 || { echo "You don't have $prog, install it"; exit 1; }
done
backup=$(pwd)
DIR="$( cd "$( dirname "$0" )" && pwd )"
cd "$DIR"
. ./BUILD_CONFIG
rm -vf release/*.run release/*.deb
if [ -z "$1" ]; then arches="amd64"; else arches="$1"; fi
sh build-deb.sh "$arches"
for arch in $arches; do
    rm -rfv "release/${arch}/files"
    mkdir -pv "release/${arch}/files"
    dpkg-deb -x "release/${pkg_name}-v${pkg_version}-${arch}.deb" "release/${arch}/files"
    rm -rfv "release/${arch}/${pkg_name}"*.*
    cp -pv --no-preserve=ownership release/sanity.config "release/${arch}/sanity.config" 2>/dev/null || true
done
cd "$backup"

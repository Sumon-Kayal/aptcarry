#!/bin/bash
set -e
for prog in pbuilder-dist make dpkg-source; do
    command -v "$prog" >/dev/null 2>&1 || { echo "You don't have $prog, install it"; exit 1; }
done
backup=$(pwd)
DIR="$( cd "$( dirname "$0" )" && pwd )"
cd "$DIR"
. ./BUILD_CONFIG
sh build-source.sh
rm -fv release/${pkg_name}-*.deb

build_deb_for_dist() {
    dist=$1
    arch=$2
    rm -rfv "release/${arch}"
    mkdir -pv "release/${arch}"
    pbuilder-dist "$dist" "$arch" build release/source/${pkg_name}*.dsc --buildresult "release/$arch"
    cp -pv --no-preserve=ownership release/${arch}/${pkg_name}*.deb "release/${pkg_name}-v${pkg_version}-${arch}.deb"
}

if [ -z "$1" ]; then
    arches="amd64"
else
    arches="$1"
fi
for arch in $arches; do
    build_deb_for_dist xenial "$arch"
done
cd "$backup"

#!/bin/bash
set -e
backup=$(pwd)
DIR="$( cd "$( dirname "$0" )" && pwd )"
cd "$DIR"
. ./BUILD_CONFIG

rm -rfv /tmp/builds
mkdir -pv /tmp/builds
make clean

rm -rfv release/source
mkdir -pv release/source

dpkg-source --build ./
mv -vf ../$pkg_name*.dsc release/source/
mv -vf ../$pkg_name*.tar.xz release/source/
ls -l release/source
cd "$backup"

#!/bin/bash
set -euo pipefail
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
if [[ ${APT_CARRY_BUILD_LOG_ACTIVE:-0} != 1 ]]; then
    exec bash "$script_dir/scripts/build-log.sh" "$0" "$@"
fi
cd -- "$script_dir"
if [[ ${1:-} == --install-deps ]]; then
    shift
    elevate=()
    if (( EUID != 0 )); then elevate=(sudo); fi
    "${elevate[@]}" apt-get update
    "${elevate[@]}" apt-get install -y build-essential dpkg-dev debhelper pkg-config valac libglib2.0-dev libgee-0.8-dev libjson-glib-dev libgtk-3-dev libvte-2.91-dev python3 gettext desktop-file-utils
fi
if (( $# != 0 )); then
    echo "Usage: $0 [--install-deps]" >&2
    exit 2
fi
dpkg-checkbuilddeps
version=$(dpkg-parsechangelog --show-field Version)
arch=$(dpkg --print-architecture)
# Keep local builds lean: omit the separate automatic -dbgsym package.
# This opt-in is scoped to this script; CI/release builds keep default behavior.
APT_CARRY_NO_DBGSYM=1 dpkg-buildpackage -us -uc -b
package="../aptcarry_${version}_${arch}.deb"
test -f "$package"
mkdir -p dist
rm -f dist/aptcarry_*.deb dist/aptcarry-*.ddeb dist/SHA256SUMS
cp "$package" dist/
(cd dist && sha256sum aptcarry_*.deb > SHA256SUMS)

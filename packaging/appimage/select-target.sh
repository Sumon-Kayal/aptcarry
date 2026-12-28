#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu
fail() { printf '%s\n' "$*" >&2; exit 1; }
# os-release is system-owned distribution metadata.
. "$1"
family=" ${ID:-} ${ID_LIKE:-} "
case "$family" in
    *" arch "*) target=arch; manager=pacman; suffix=.pkg.tar.zst ;;
    *" fedora "*)
        [ "${VERSION_ID:-}" = 45 ] || fail "This release contains a Fedora 45 package only."
        target=fedora; manager=dnf; suffix=.x86_64.rpm ;;
    *" ubuntu "*|*" debian "*|*" linuxmint "*)
        codename="${UBUNTU_CODENAME:-${DEBIAN_CODENAME:-${VERSION_CODENAME:-}}}"
        case "$codename" in
            noble|resolute|trixie) target="$codename" ;;
            *)
                case "${ID:-}:${VERSION_ID:-}" in
                    ubuntu:24.04) target=noble ;;
                    ubuntu:26.04) target=resolute ;;
                    debian:13) target=trixie ;;
                    linuxmint:7|lmde:7) target=trixie ;;
                    *) fail "No matching native package for this Debian-family release." ;;
                esac ;;
        esac
        manager=apt-get; suffix=.deb ;;
    *) fail "No matching installer package for this Linux family. This release supports Ubuntu 24.04/26.04, Debian 13, Arch and Fedora 45." ;;
esac
printf '%s\n' "$target"

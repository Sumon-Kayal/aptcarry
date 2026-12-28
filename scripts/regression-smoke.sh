#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Run only on a disposable CI runner/container after installing AptCarry.
set -euo pipefail
export LC_ALL=C
expected_family="${1:-debian}"
out="${2:-/tmp/aptcarry-ci-gui.log}"
help="$(aptcarry --help)"
for category in repos cache packages users groups home mounts icons themes fonts dconf cron files all; do
    for operation in backup restore; do
        grep -Eq -- "(^|[[:space:]])--${operation}-${category}([[:space:]]|$)" <<< "$help"
    done
done
for option in --data-only --basepath --users --add --skip-repos --skip-cache --skip-packages --skip-home --skip-scripts --allow-scripts --dry-run --version --list-installed --sysinfo; do
    grep -Eq -- "(^|[[:space:]])${option}([[:space:]]|$)" <<< "$help"
done
echo 'CLI feature contract: OK'
if [[ "$(id -u)" == 0 ]]; then
    useradd --create-home --shell /bin/bash aptcarry-ci
    trap 'userdel -r aptcarry-ci >/dev/null 2>&1 || true' EXIT
    runuser -u aptcarry-ci -- env HOME=/home/aptcarry-ci GDK_BACKEND=x11 G_DEBUG=fatal-criticals dbus-run-session -- xvfb-run -a timeout 45s /usr/bin/aptcarry-gtk --display-smoke-test 2>&1 | tee "$out"
else
    echo 'Run as root in an isolated CI environment to create the unprivileged smoke-test user.' >&2
    exit 1
fi
grep -Fx "AptCarry host family: $expected_family" "$out"
grep -Fx 'GUI capability smoke: OK' "$out"
grep -Fx 'GUI navigation smoke: OK' "$out"
grep -Fx 'GUI command status smoke: OK' "$out"

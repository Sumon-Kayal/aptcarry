#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -Eeuo pipefail

if [[ ${APT_CARRY_BUILD_LOG_ACTIVE:-0} == 1 ]]; then
    exec "$@"
fi

if (( $# == 0 )); then
    echo "Usage: $0 command [argument ...]" >&2
    exit 2
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(cd -- "$script_dir/.." && pwd)
log_dir=${APT_CARRY_BUILD_LOG_DIR:-"$repo_root/build-logs"}

# Keep the log private without changing the build command's umask.
original_umask=$(umask)
umask 077
mkdir -p -- "$log_dir"
timestamp=$(date -u +%Y%m%dT%H%M%SZ)
log_file=$(mktemp --tmpdir="$log_dir" "aptcarry-build-${timestamp}-XXXXXX.log")
umask "$original_umask"

{
    printf '[%s] AptCarry build started\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    printf 'Command:'
    printf ' %q' "$@"
    printf '\n'
    printf 'Working directory: %s\n' "$PWD"
    printf 'Log file: %s\n\n' "$log_file"
} | tee -a "$log_file"

set +e
APT_CARRY_BUILD_LOG_ACTIVE=1 "$@" 2>&1 | tee -a "$log_file"
pipeline_status=("${PIPESTATUS[@]}")
set -e

command_status=${pipeline_status[0]}
tee_status=${pipeline_status[1]}
if (( command_status == 0 )); then
    result=SUCCESS
else
    result=FAILED
fi

printf '\n[%s] Build %s (exit code: %s)\n' \
    "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$result" "$command_status" | tee -a "$log_file"

if (( tee_status != 0 )); then
    printf 'Build logger could not write the complete log (tee exit code: %s).\n' "$tee_status" >&2
    exit "$tee_status"
fi

exit "$command_status"

#!/usr/bin/env bash
# Backup/restore permission regressions. DESTRUCTIVE: rewrites system files.
# Run only as root in a disposable container, after `make install`.
set -euo pipefail

[[ $(id -u) == 0 && ${APTCARRY_DISPOSABLE:-} == 1 ]] || {
    echo "Refusing: run as root in a disposable system with APTCARRY_DISPOSABLE=1" >&2
    exit 2
}

work=$(mktemp -d)
mkdir "$work/backup"
user=aptcarry-perm
group=aptcarry-permgrp
had_fstab=0
fstab_replaced=0
had_crypttab=0
crypttab_replaced=0
if [[ -e /etc/crypttab || -L /etc/crypttab ]]; then
    cp -a /etc/crypttab "$work/crypttab"
    had_crypttab=1
fi
cleanup() {
    if ((crypttab_replaced)); then
        if ((had_crypttab)); then cp -a "$work/crypttab" /etc/crypttab; else rm -f /etc/crypttab; fi
    fi
    if ((fstab_replaced)); then
        if ((had_fstab)); then cp -a "$work/fstab" /etc/fstab; else rm -f /etc/fstab; fi
    fi
    userdel -r "$user" 2>/dev/null || true
    groupdel "$group" 2>/dev/null || true
    rm -rf "$work"
}
trap cleanup EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
cli() { aptcarry "$@" --basepath "$work/backup" --scripted >"$work/log" 2>&1 || { cat "$work/log"; fail "aptcarry $*"; }; }

if [[ -e /etc/fstab || -L /etc/fstab ]]; then
    cp -a /etc/fstab "$work/fstab"
    had_fstab=1
fi
fstab_replaced=1
rm -f /etc/fstab
printf 'UUID=0000-0000 / ext4 defaults 0 1\n' >/etc/fstab
snapshot() { stat -c '%a %U:%G %n' /etc /etc/passwd /etc/group /etc/shadow /etc/gshadow /etc/fstab; }

# Listing must survive a missing, empty and comment-only crypttab.
crypttab_replaced=1
rm -f /etc/crypttab; cli --list-mounts
: >/etc/crypttab; cli --list-mounts
echo '# comment' >/etc/crypttab; cli --list-mounts

useradd -m "$user"
groupadd "$group"
usermod -aG "$group" "$user"
before=$(snapshot)

for item in users groups mounts cron; do cli "--backup-$item"; done
for file in "$work"/backup/{users,groups}/files/*; do
    [[ $(stat -c %a "$file") == 600 ]] || fail "$file is not private"
done

# Loose modes left by older releases are tightened on the next root run.
chmod 666 "$work"/backup/users/files/*.shadow
cli --list-users
[[ $(stat -c %a "$work/backup/users/files/$user.shadow") == 600 ]] || fail "old hash file stayed loose"

userdel -r "$user"
groupdel "$group"
for item in users groups mounts cron; do
    cli "--restore-$item"
    after=$(snapshot)
    [[ $after == "$before" ]] || fail "--restore-$item changed system permissions:"$'\n'"$after"
done
id "$user" >/dev/null || fail "user was not restored"

# An unchecked item stays unrestored, and a missing list is an error.
userdel -r "$user"
printf -- '- %s\n' "$user" >"$work/selections"
cli --restore-users --selections-file "$work/selections"
! id "$user" >/dev/null 2>&1 || fail "unchecked user was restored"
if aptcarry --restore-users --basepath "$work/backup" --scripted --selections-file "$work/absent" >/dev/null 2>&1; then
    fail "missing selections file was accepted"
fi
! id "$user" >/dev/null 2>&1 || fail "restore ran without its selections"

echo "Restore permission smoke: OK"

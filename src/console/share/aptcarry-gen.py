#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build a self-extracting AptCarry migration bundle.

The generated bundle contains the selected AptCarry backup tree. The target
system must have AptCarry installed; post-restore scripts are never run unless
the recipient explicitly passes --allow-scripts to the generated installer.
"""
from __future__ import annotations

import argparse
import base64
import io
import json
import os
import pwd
import shlex
import shutil
import sys
import tarfile
import tempfile
from pathlib import Path

CATEGORIES = (
    "repos", "packages", "debs", "home", "mounts", "icons", "themes", "fonts",
    "dconf", "cron", "files", "scripts",
)


def safe_tree_filter(info: tarfile.TarInfo) -> tarfile.TarInfo:
    if not (info.isdir() or info.isfile()):
        raise ValueError(f"links and special files are not allowed: {info.name}")
    info.uid = 0
    info.gid = 0
    info.uname = ""
    info.gname = ""
    return info


def merge_tree_no_clobber(source: Path, destination: Path) -> None:
    if source.is_symlink():
        raise ValueError(f"refusing symlink in parent backup: {source}")
    if not source.exists():
        return
    if not source.is_dir():
        raise ValueError(f"parent backup category is not a directory: {source}")
    if destination.is_symlink():
        raise ValueError(f"refusing symlink in installer workspace: {destination}")
    destination.mkdir(parents=True, exist_ok=True)

    for item in sorted(source.iterdir()):
        target = destination / item.name
        if item.is_symlink() or target.is_symlink():
            raise ValueError(f"symlinks are not allowed in installer payloads: {item}")
        if item.is_dir():
            if target.exists() and not target.is_dir():
                raise ValueError(f"installer path type conflict: {target}")
            merge_tree_no_clobber(item, target)
        elif item.is_file():
            if target.exists():
                if target.is_dir():
                    raise ValueError(f"installer path type conflict: {target}")
                continue
            shutil.copy2(item, target)
        else:
            raise ValueError(f"special files are not allowed in installer payloads: {item}")


def merge_parent_categories(backup_root: Path, exclude_scripts: bool) -> None:
    parent_root = backup_root.parent
    for category in ("debs", "files", "scripts"):
        if category == "scripts" and exclude_scripts:
            continue
        merge_tree_no_clobber(parent_root / category, backup_root / category)


def category_has_payload(source: Path) -> bool:
    for current, directories, files in os.walk(source, followlinks=False):
        for name in directories + files:
            if (Path(current) / name).is_symlink():
                raise ValueError(f"symlinks are not allowed in installer payloads: {name}")
        if files:
            return True
    return False


def make_payload(backup_root: Path, title: str, exclude_scripts: bool = False) -> tuple[bytes, list[str]]:
    present = []
    for name in CATEGORIES:
        source = backup_root / name
        if source.is_symlink():
            raise ValueError(f"refusing symlink backup category: {name}")
        if name == "scripts" and exclude_scripts:
            continue
        if not source.exists():
            continue
        if not source.is_dir():
            raise ValueError(f"backup category is not a directory: {name}")
        if category_has_payload(source):
            present.append(name)
    if not present:
        raise ValueError("no non-empty AptCarry backup categories were found in the installer work folder")

    stream = io.BytesIO()
    with tarfile.open(fileobj=stream, mode="w:gz", format=tarfile.PAX_FORMAT) as archive:
        manifest = {
            "format": 1,
            "application": "AptCarry",
            "title": title,
            "categories": present,
            "scripts_require_explicit_consent": True,
        }
        encoded = json.dumps(manifest, indent=2, sort_keys=True).encode("utf-8") + b"\n"
        item = tarfile.TarInfo("aptcarry-installer.json")
        item.size = len(encoded)
        item.mode = 0o600
        archive.addfile(item, io.BytesIO(encoded))

        for category in present:
            source = backup_root / category
            if source.is_symlink() or not source.is_dir():
                raise ValueError(f"backup category must be a real directory: {category}")
            archive.add(source, arcname=category, recursive=True, filter=safe_tree_filter)

    return stream.getvalue(), present


def build_header(title: str, payload_line: int) -> str:
    quoted_title = shlex.quote(title)
    return f"""#!/bin/sh
# AptCarry self-extracting migration installer
set -eu
APP_TITLE={quoted_title}
PAYLOAD_LINE={payload_line}

usage() {{
    echo "Usage: $0 [--dry-run] [--allow-scripts]"
    echo "  --dry-run       Validate and preview without changing the system"
    echo "  --allow-scripts Explicitly permit reviewed post-restore scripts"
}}

DRY_RUN=0
ALLOW_SCRIPTS=0
for arg in "$@"; do
    case "$arg" in
        --help|-h) usage; exit 0 ;;
        --dry-run) DRY_RUN=1 ;;
        --allow-scripts) ALLOW_SCRIPTS=1 ;;
        *) echo "Unknown option: $arg" >&2; usage >&2; exit 2 ;;
    esac
done

if [ "$(id -u)" -ne 0 ]; then
    if command -v pkexec >/dev/null 2>&1; then
        exec pkexec "$0" "$@"
    elif command -v sudo >/dev/null 2>&1; then
        exec sudo "$0" "$@"
    else
        echo "Administrator access is required (pkexec or sudo)." >&2
        exit 1
    fi
fi

if ! command -v aptcarry >/dev/null 2>&1; then
    echo "AptCarry CLI is required on the target system." >&2
    echo "Install the matching package from https://github.com/Sumon-Kayal/aptcarry/releases" >&2
    exit 1
fi
if ! command -v python3 >/dev/null 2>&1; then
    echo "Python 3 is required to unpack this migration bundle." >&2
    exit 1
fi

TMP_BASE="$(printenv TMPDIR 2>/dev/null || true)"
[ -n "$TMP_BASE" ] || TMP_BASE=/tmp
TMP_DIR="$(mktemp -d "$TMP_BASE/aptcarry-installer.XXXXXX")"
trap 'rm -rf -- "$TMP_DIR"' EXIT HUP INT TERM
mkdir -m 700 "$TMP_DIR/payload"

tail -n +"$PAYLOAD_LINE" "$0" | base64 -d > "$TMP_DIR/payload.tar.gz"
python3 - "$TMP_DIR/payload.tar.gz" "$TMP_DIR/payload" <<'PY_EXTRACT'
import pathlib
import sys
import tarfile

archive_path = pathlib.Path(sys.argv[1])
destination = pathlib.Path(sys.argv[2]).resolve()
with tarfile.open(archive_path, "r:gz") as archive:
    for member in archive.getmembers():
        name = pathlib.PurePosixPath(member.name)
        if name.is_absolute() or not name.parts or any(part in ("", ".", "..") for part in name.parts):
            raise SystemExit("Unsafe path in installer payload: " + member.name)
        if not (member.isdir() or member.isfile()):
            raise SystemExit("Unsupported object in installer payload: " + member.name)
        target = destination.joinpath(*name.parts)
        if not target.resolve().is_relative_to(destination):
            raise SystemExit("Installer payload path escapes destination: " + member.name)
        if member.isdir():
            target.mkdir(parents=True, exist_ok=True)
            target.chmod(member.mode & 0o755)
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        source = archive.extractfile(member)
        if source is None:
            raise SystemExit("Cannot read installer payload: " + member.name)
        with source, target.open("xb") as output:
            while True:
                chunk = source.read(1024 * 1024)
                if not chunk:
                    break
                output.write(chunk)
        target.chmod(member.mode & 0o755)
PY_EXTRACT

echo "AptCarry migration: $APP_TITLE"
echo "Restore may modify packages, repositories and system configuration."
echo "Keep an independent backup before continuing."
if [ "$DRY_RUN" -eq 0 ]; then
    printf "Continue with the migration? [y/N] "
    read -r answer </dev/tty
    case "$answer" in y|Y|yes|YES) ;; *) echo "Cancelled."; exit 0 ;; esac
fi

set -- --restore-all --redist --scripted --basepath "$TMP_DIR/payload"
if [ "$DRY_RUN" -eq 1 ]; then
    set -- "$@" --dry-run
fi
if [ "$ALLOW_SCRIPTS" -eq 1 ]; then
    echo "Post-restore scripts were explicitly enabled."
    set -- "$@" --allow-scripts
else
    echo "Post-restore scripts are disabled. Review them and rerun with --allow-scripts if appropriate."
fi
status=0
aptcarry "$@" || status=$?
exit "$status"
# APTCARRY_PAYLOAD_BELOW
"""


def output_owner(outpath: Path) -> tuple[int, int]:
    owner = os.environ.get("PKEXEC_UID") or os.environ.get("SUDO_UID")
    if owner:
        try:
            uid = int(owner)
            return uid, pwd.getpwuid(uid).pw_gid
        except (KeyError, ValueError):
            pass
    metadata = outpath.stat()
    return metadata.st_uid, metadata.st_gid


def create_installer(appname: str, outname: str, outpath: Path, basepath: Path, exclude_scripts: bool = False) -> Path:
    title = appname.strip()
    if not title or len(title) > 160 or any(ord(char) < 32 for char in title):
        raise ValueError("application title must contain 1-160 printable characters")
    if Path(outname).name != outname or outname in ("", ".", "..") or "/" in outname or chr(92) in outname:
        raise ValueError("output filename must be a plain filename without path separators")
    if not outname.endswith(".run"):
        raise ValueError("output filename must end in .run")
    if basepath.is_symlink():
        raise ValueError("installer work folder must not be a symlink")
    if basepath.exists() and not basepath.is_dir():
        raise ValueError("installer work folder is not a directory")
    basepath.mkdir(parents=True, exist_ok=True)

    backup_root = basepath.resolve().parent
    if backup_root == Path("/") or backup_root.parent == Path("/") or not backup_root.is_dir():
        raise ValueError("invalid installer backup root; do not use the filesystem root as a backup location")
    merge_parent_categories(backup_root, exclude_scripts)
    payload, categories = make_payload(backup_root, title, exclude_scripts)

    outpath.mkdir(parents=True, exist_ok=True)
    output = outpath.resolve() / outname
    if output.exists() or output.is_symlink():
        raise FileExistsError(f"refusing to overwrite existing installer: {output}")

    encoded = base64.encodebytes(payload).decode("ascii")
    template = build_header(title, 0)
    payload_line = template.count("\n") + 1
    header = build_header(title, payload_line)
    if header.count("\n") + 1 != payload_line:
        raise RuntimeError("installer payload offset calculation failed")

    fd, temporary_name = tempfile.mkstemp(prefix=".aptcarry-installer-", dir=str(outpath))
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as stream:
            stream.write(header)
            stream.write(encoded)
            stream.flush()
            os.fsync(stream.fileno())
        owner_uid, owner_gid = output_owner(outpath)
        current_uid = os.stat(temporary_name).st_uid
        if current_uid != owner_uid and os.geteuid() == 0:
            try:
                os.chown(temporary_name, owner_uid, owner_gid)
            except OSError:
                if os.stat(temporary_name).st_uid != owner_uid:
                    raise
        elif current_uid != owner_uid:
            raise PermissionError("installer output owner does not match the invoking user")
        os.chmod(temporary_name, 0o700)
        os.replace(temporary_name, output)
    except Exception:
        try:
            os.unlink(temporary_name)
        except OSError:
            pass
        raise

    print(f"Created: {output}")
    print(f"Included categories: {', '.join(categories)}")
    print("Target systems must have the matching AptCarry CLI installed.")
    print("Post-restore scripts are included but disabled unless --allow-scripts is passed.")
    return output


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Create a self-extracting AptCarry migration installer")
    parser.add_argument("--pack", action="store_true", help="build the installer bundle")
    parser.add_argument("--appname", default="AptCarry migration")
    parser.add_argument("--outname", default="aptcarry-migration.run")
    parser.add_argument("--outpath", default=".")
    parser.add_argument("--basepath", required=True, help="installer work folder (normally <backup-root>/files)")
    parser.add_argument("--exclude-scripts", action="store_true", help="omit post-restore scripts from the bundle")
    args = parser.parse_args(argv)
    if not args.pack:
        parser.error("--pack is required")
    try:
        create_installer(args.appname, args.outname, Path(args.outpath), Path(args.basepath), args.exclude_scripts)
    except (OSError, ValueError, tarfile.TarError) as error:
        print(f"aptcarry-gen: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

#!/usr/bin/python3
"""Conservative tar restoration for trusted AptCarry backups. GPL-3.0-or-later."""
import argparse
import ctypes
import errno
import os
import pwd
import stat
import tarfile
from pathlib import Path, PurePosixPath


def checked_name(name):
    p = PurePosixPath(name)
    if p.is_absolute() or '..' in p.parts or '\x00' in name:
        raise ValueError(f'Unsafe archive path: {name!r}')
    return p


def inspect_target(root, relative):
    current = root
    for part in relative.parts:
        current = current / part
        try:
            info = current.lstat()
        except FileNotFoundError:
            continue
        if stat.S_ISLNK(info.st_mode):
            raise ValueError(f'Existing symlink in restore path: {current}')
        if not (stat.S_ISDIR(info.st_mode) or stat.S_ISREG(info.st_mode)):
            raise ValueError(f'Existing special file in restore path: {current}')
        if stat.S_ISREG(info.st_mode) and info.st_nlink > 1:
            raise ValueError(f'Existing hard-linked file: {current}')


def validate(archive, root, inspect_destination=True):
    members = archive.getmembers()
    links = set()
    seen = set()
    for member in members:
        relative = checked_name(member.name)
        if relative == PurePosixPath('.') and (root == Path('/') or not member.isdir()):
            raise ValueError('Archive root must be a directory')
        if relative in seen:
            raise ValueError(f'Duplicate archive member: {member.name}')
        seen.add(relative)
        if member.mode & 0o7000:
            raise ValueError(f'Special permission bits are not supported: {member.name}')
        if member.issym() or member.islnk():
            # System restores intentionally target /; do not allow links in them.
            if root == Path('/'):
                raise ValueError(f'Link in system archive: {member.name}')
            if member.islnk():
                raise ValueError(f'Hard link is not supported: {member.name}')
            checked_name(member.linkname)
            links.add(relative)
        elif not (member.isfile() or member.isdir()):
            raise ValueError(f'Unsupported archive member: {member.name}')
        if inspect_destination:
            inspect_target(root, relative)
            tarfile.tar_filter(member, str(root))
    for relative in seen:
        if any(parent in links for parent in relative.parents):
            raise ValueError(f'Archive writes through symlink: {relative}')
    return members


def restore(source, destination, check=False, inspect_destination=True):
    if not inspect_destination and not check:
        raise ValueError('Destination inspection is required for extraction')
    root = Path(destination)
    if not root.is_absolute():
        raise ValueError('Destination must be absolute')
    if root.resolve(strict=True) != root or not root.is_dir():
        raise ValueError('Destination must be an existing, non-symlink directory')
    fd = os.open(source, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    with os.fdopen(fd, 'rb') as stream:
        if not stat.S_ISREG(os.fstat(stream.fileno()).st_mode):
            raise ValueError('Archive must be a regular file')
        with tarfile.open(fileobj=stream, mode='r:*') as archive:
            members = validate(archive, root, inspect_destination)
            if not check:
                def guarded(member, path):
                    inspect_target(root, checked_name(member.name))
                    return tarfile.tar_filter(member, path)
                # validate() checked every member, and guarded() re-checks each one.
                archive.extractall(root, members=members, filter=guarded)  # nosec B202
    print('Archive validated' if check else 'Archive restored')


def caller_identity():
    if os.geteuid() == 0:
        uid = int(os.environ.get('PKEXEC_UID') or os.environ.get('SUDO_UID') or '0')
        user = pwd.getpwuid(uid)
        return user.pw_uid, user.pw_gid
    return os.getuid(), os.getgid()


def protect(path, mode):
    """Restrict a regular file/directory using its open descriptor, not a symlink."""
    fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    try:
        info = os.fstat(fd)
        if not (stat.S_ISREG(info.st_mode) or stat.S_ISDIR(info.st_mode)):
            raise ValueError(f'Unexpected backup file type: {path}')
        if stat.S_ISREG(info.st_mode) and info.st_nlink != 1:
            raise ValueError(f'Hard-linked backup file: {path}')
        os.fchmod(fd, mode)
        if os.geteuid() == 0:
            os.fchown(fd, *caller_identity())
    finally:
        os.close(fd)


def protect_fd(fd, mode):
    """Apply ownership and mode to an already-open, verified object."""
    info = os.fstat(fd)
    if not (stat.S_ISREG(info.st_mode) or stat.S_ISDIR(info.st_mode)):
        raise ValueError('Unexpected backup file type')
    if stat.S_ISREG(info.st_mode) and info.st_nlink != 1:
        raise ValueError('Hard-linked backup file')
    if os.geteuid() == 0:
        os.fchown(fd, *caller_identity())
    os.fchmod(fd, mode)


def protect_tree(root):
    """Harden a tree using directory-relative, no-follow file descriptors."""
    root_fd = os.open(root, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW | os.O_CLOEXEC)
    try:
        protect_fd(root_fd, 0o700)

        def walk(directory_fd):
            with os.scandir(os.dup(directory_fd)) as entries:
                for entry in entries:
                    try:
                        child_fd = os.open(
                            entry.name,
                            os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK | os.O_CLOEXEC,
                            dir_fd=directory_fd,
                        )
                    except FileNotFoundError:
                        continue
                    except OSError as exc:
                        if exc.errno == errno.ELOOP:  # Skip symlinks without following them.
                            continue
                        raise
                    try:
                        info = os.fstat(child_fd)
                        if stat.S_ISDIR(info.st_mode):
                            protect_fd(child_fd, 0o700)
                            walk(child_fd)
                        elif stat.S_ISREG(info.st_mode):
                            protect_fd(child_fd, 0o600)
                        # Symlinks and special files are never followed or changed.
                    finally:
                        os.close(child_fd)

        walk(root_fd)
    finally:
        os.close(root_fd)


def publish_home_generation(staged, active):
    """Publish a complete sibling directory in one atomic Linux rename exchange."""
    staged, active = Path(staged), Path(active)
    if (staged.parent != active.parent or active.name != 'files'
            or not staged.name.startswith('.home-generation-')):
        raise ValueError('Invalid home generation paths')
    if not staged.is_absolute() or not active.is_absolute():
        raise ValueError('Home generation paths must be absolute')
    if active.parent.resolve(strict=True) != active.parent:
        raise ValueError('Home backup parent must not contain symlinks')
    parent_fd = os.open(active.parent, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        for name in (staged.name, active.name):
            info = os.stat(name, dir_fd=parent_fd, follow_symlinks=False)
            if not stat.S_ISDIR(info.st_mode) or info.st_mode & 0o077:
                raise ValueError('Home generation must be a private directory')
        # Give the invoking user access to the completed staged archives before publication.
        protect_tree(staged)
        # Flush all new archives and directory entries before the atomic switch.
        for root, dirs, files in os.walk(staged, topdown=False, followlinks=False):
            for name in files:
                fd = os.open(Path(root) / name, os.O_RDONLY | os.O_NOFOLLOW)
                try:
                    os.fsync(fd)
                finally:
                    os.close(fd)
            fd = os.open(root, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
            try:
                os.fsync(fd)
            finally:
                os.close(fd)
        libc = ctypes.CDLL(None, use_errno=True)
        exchange = getattr(libc, 'renameat2', None)
        if exchange is None:
            raise OSError('Atomic directory exchange is unavailable')
        exchange.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int,
                             ctypes.c_char_p, ctypes.c_uint]
        exchange.restype = ctypes.c_int
        if exchange(parent_fd, os.fsencode(staged.name), parent_fd,
                    os.fsencode(active.name), 2) != 0:  # RENAME_EXCHANGE
            error = ctypes.get_errno()
            raise OSError(error, os.strerror(error))
        # After exchange, staged contains the old active generation. Never report
        # failure to the caller after publication: it might delete that generation.
        try:
            os.fsync(parent_fd)
        except OSError as exc:
            print(f'Warning: home generation published but directory sync failed: {exc}')
    finally:
        os.close(parent_fd)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archive', nargs='?')
    parser.add_argument('destination', nargs='?')
    parser.add_argument('--protect', nargs=2, metavar=('PATH', 'MODE'))
    parser.add_argument('--protect-tree', metavar='PATH')
    parser.add_argument('--publish-home-generation', nargs=2, metavar=('STAGED', 'ACTIVE'))
    parser.add_argument('--check', action='store_true')
    parser.add_argument('--check-system-backup', metavar='ARCHIVE',
                        help='Validate new custom archive contents without checking live restore paths')
    args = parser.parse_args()
    try:
        if args.protect:
            path, mode = args.protect
            if mode not in ('600', '700', '711', '755'):
                raise ValueError('Invalid backup mode')
            protect(path, int(mode, 8))
        elif args.protect_tree:
            protect_tree(args.protect_tree)
        elif args.publish_home_generation:
            publish_home_generation(*args.publish_home_generation)
        elif args.check_system_backup:
            restore(args.check_system_backup, '/', check=True, inspect_destination=False)
        elif args.archive and args.destination:
            restore(args.archive, args.destination, args.check)
        else:
            parser.error('Archive and destination are required')
    except (OSError, ValueError, tarfile.TarError) as exc:
        parser.exit(1, f'Archive restore refused: {exc}\n')


if __name__ == '__main__':
    main()

#!/usr/bin/python3
"""Conservative scoped APT repository migration; GPL-3.0-or-later."""
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
from itertools import product
from pathlib import Path
from urllib.parse import urlparse


def digest(data):
    return hashlib.sha256(data).hexdigest()


def fingerprints(data):
    with tempfile.TemporaryDirectory() as home:
        result = subprocess.run(['gpg', '--batch', '--no-options', '--homedir', home,
                                 '--with-colons', '--show-keys'], input=data,
                                capture_output=True, check=True)
    values = sorted({line.split(':')[9] for line in result.stdout.decode().splitlines()
                     if line.startswith('fpr:')})
    if not values:
        raise ValueError('No fingerprints')
    return values


def release():
    values = dict(line.split('=', 1) for line in Path('/etc/os-release').read_text().splitlines() if '=' in line)
    return {k: values.get(k, '').strip('"') for k in ('ID', 'VERSION_CODENAME', 'UBUNTU_CODENAME')}


# Field names in deb822 are case-insensitive, and values can span lines.
FIELDS = {name.lower(): name for name in (
    'Types', 'URIs', 'Suites', 'Components', 'Signed-By', 'Architectures', 'Enabled')}


def entries(path):
    if path.suffix == '.list':
        for line in path.read_text().splitlines():
            line = line.split('#', 1)[0]
            m = re.fullmatch(r'\s*(deb(?:-src)?)\s+\[([^]]+)\]\s+(\S+)\s+(\S+)\s+(.+?)\s*', line)
            if not m:
                continue
            kind, opts, uri, suite, comps = m.groups()
            tokens = opts.split()
            if any('=' not in token for token in tokens):
                continue
            options = dict(x.split('=', 1) for x in tokens)
            if len(options) != len(tokens) or set(options) - {'signed-by', 'arch'}:
                continue
            yield {'Types': kind, 'URIs': uri, 'Suites': suite, 'Components': comps, 'Signed-By': options.get('signed-by', ''), **({'Architectures': options['arch'].replace(',', ' ')} if 'arch' in options else {})}
    else:
        fields, current, invalid = {}, None, False
        for line in path.read_text().splitlines() + ['']:
            if not line.strip():
                if fields and not invalid and fields.get('Enabled', 'yes').lower() == 'yes':
                    yield fields
                fields, current, invalid = {}, None, False
            elif line.startswith('#'):
                continue
            elif line[0].isspace():
                if current is None:
                    invalid = True
                else:
                    fields[current] += ' ' + line.strip()
            elif ':' in line:
                name, value = line.split(':', 1)
                current = FIELDS.get(name.lower(), name.lower())
                if current in fields:
                    invalid = True
                fields[current] = value.strip()
            else:
                invalid = True


PPA_HOSTS = ('ppa.launchpad.net', 'ppa.launchpadcontent.net')


def is_ppa(entry):
    """Launchpad PPAs are restored by aptcarry via add-apt-repository, not by this helper."""
    return any(urlparse(u).hostname in PPA_HOSTS for u in entry.get('URIs', '').split())


def official(entry):
    # Debian 13 uses canonical .pgp paths, with .gpg compatibility symlinks.
    # Also protect release-specific archive keys and official archive hosts.
    for token in entry.get('Signed-By', '').split():
        if token in {
            '/usr/share/keyrings/ubuntu-archive-keyring.gpg',
            '/usr/share/keyrings/linuxmint-keyring.gpg',
        } or re.fullmatch(r'/usr/share/keyrings/debian-archive-[a-z0-9-]+\.(?:gpg|pgp)', token):
            return True
    for uri in entry.get('URIs', '').split():
        host = urlparse(uri).hostname or ''
        if host in {'deb.debian.org', 'security.debian.org', 'archive.debian.org',
                    'snapshot.debian.org', 'ftp.debian.org'} or re.fullmatch(r'ftp\.[a-z]{2}\.debian\.org', host):
            return True
    return False


def source_paths():
    return sorted(Path('/etc/apt/sources.list.d').glob('*')) + [Path('/etc/apt/sources.list')]


def ppa_names(entry):
    for uri in entry.get('URIs', '').split():
        parsed = urlparse(uri)
        name = parsed.path.strip('/').removesuffix('/ubuntu')
        if parsed.hostname in PPA_HOSTS and re.fullmatch(r'[a-z0-9.+-]+/[a-z0-9.+-]+', name):
            yield name


def inventory():
    for path in source_paths():
        if not path.is_file() or path.suffix not in ('.list', '.sources'):
            continue
        for entry in entries(path):
            for name in ppa_names(entry):
                print('ppa:' + name)
            if is_ppa(entry) or official(entry):
                continue
            try:
                scoped(entry)
            except ValueError:
                continue
            if re.fullmatch(r'[A-Za-z0-9_.-]+', path.stem):
                print('source:' + path.stem)


def manifest_names(base):
    doc = json.loads((base / 'scoped-repositories.json').read_text())
    for name in sorted({record.get('name', '') for record in doc['records']}):
        if re.fullmatch(r'[A-Za-z0-9_.-]+', name):
            print(name)


def scoped(entry):
    if has_embedded_credentials(entry):
        raise ValueError('Repository URI contains embedded credentials; use protected APT auth.conf configuration instead')
    allowed = {'Types', 'URIs', 'Suites', 'Components', 'Signed-By', 'Architectures', 'Enabled'}
    if set(entry) - allowed or not all(entry.get(k) for k in ('Types','URIs','Suites','Signed-By')):
        raise ValueError('Unsupported or unscoped source')
    if official(entry) or is_ppa(entry):
        raise ValueError('Distribution archives and PPAs are not scoped migration sources')
    if not set(entry['Types'].split()) <= {'deb', 'deb-src'}:
        raise ValueError('Unsupported source types')
    if entry.get('Enabled', 'yes').lower() != 'yes':
        raise ValueError('Disabled source')
    if any('\n' in v or '\r' in v for v in entry.values()):
        raise ValueError('Invalid source field')
    key = Path(entry['Signed-By'])
    if '..' in key.parts or not key.is_absolute() or key.suffix not in ('.gpg', '.asc') or not any(key.is_relative_to(p) for p in (Path('/etc/apt/keyrings'), Path('/usr/share/keyrings'))):
        raise ValueError('Unsupported key reference')
    if not all(u.startswith('https://') for u in entry['URIs'].split()):
        raise ValueError('Only HTTPS sources supported')
    return key


def backup(base, exclude=frozenset()):
    records = []
    for path in source_paths():
        if not path.is_file() or path.suffix not in ('.list','.sources'):
            continue
        if path.stem in exclude:
            continue
        for entry in entries(path):
            if is_ppa(entry) or official(entry):
                continue
            try:
                key = scoped(entry)
                data = key.read_bytes()
                records.append({'name': path.stem, 'entry': entry, 'key': data.hex(), 'sha256': digest(data), 'fingerprints': fingerprints(data)})
            except (ValueError, OSError, subprocess.SubprocessError) as exc:
                print(f'Skipped {path}: {exc}', file=sys.stderr)
    base.mkdir(parents=True, exist_ok=True)
    # A root-run backup must remain readable by the invoking GUI user, not everyone.
    owner = base.stat()
    uid, gid = owner.st_uid, owner.st_gid
    if os.geteuid() == 0:
        import pwd
        caller = os.environ.get('PKEXEC_UID') or os.environ.get('SUDO_UID')
        if caller is not None:
            account = pwd.getpwuid(int(caller))
            uid, gid = account.pw_uid, account.pw_gid
    temporary = None
    try:
        with tempfile.NamedTemporaryFile(mode='w', dir=base, delete=False) as out:
            temporary = out.name
            json.dump({'release': release(), 'records': records}, out, indent=2)
            out.flush()
            if os.geteuid() == 0:
                os.fchown(out.fileno(), uid, gid)
            os.fchmod(out.fileno(), 0o600)
        os.replace(temporary, base / 'scoped-repositories.json')
    finally:
        if temporary is not None and os.path.exists(temporary):
            os.unlink(temporary)


def source_coverage(entry):
    """Compare source coverage without conflating types, components or architectures."""
    if entry.get('Enabled', 'yes').lower() != 'yes':
        return set()
    # Missing Architectures means APT's default, not an explicit architecture list.
    architectures = tuple(sorted(set(entry.get('Architectures', '').split())))
    key = entry.get('Signed-By', '')
    return {
        (kind, uri, suite, component, architectures, key)
        for kind, uri, suite, component in product(
            entry.get('Types', '').split(), entry.get('URIs', '').split(),
            entry.get('Suites', '').split(), entry.get('Components', '').split() or [''])
    }


def uncovered_sources(entry, existing):
    coverage = source_coverage(entry)
    covered = set().union(*(source_coverage(e) for e in existing))
    missing = coverage - covered
    if not missing:
        return []
    if missing == coverage:
        return [entry]
    # For partial overlap, emit only missing combinations with the same options.
    result = []
    for kind, uri, suite, component, _, _ in sorted(missing):
        piece = dict(entry, Types=kind, URIs=uri, Suites=suite)
        if component:
            piece['Components'] = component
        else:
            piece.pop('Components', None)
        result.append(piece)
    return result


def has_embedded_credentials(entry):
    for key, value in entry.items():
        if key.lower() != 'uris' or not isinstance(value, str):
            continue
        for uri in value.split():
            parsed = urlparse(uri)
            if parsed.username is not None or parsed.password is not None or '@' in parsed.netloc:
                return True
    return False


def restore(base, exclude=frozenset()):
    manifest = base / 'scoped-repositories.json'
    if not manifest.is_file():
        raise ValueError('Legacy backup: manual review required; no global keys imported')
    doc = json.loads(manifest.read_text())
    if not isinstance(doc, dict):
        raise TypeError('Invalid repository manifest')
    if doc['release'] != release():
        raise ValueError('Cross-release repository restoration requires vendor compatibility review; no changes made')
    records = doc.get('records')
    if not isinstance(records, list):
        raise TypeError('Invalid repository manifest records')

    # Preflight every record and key before writing any source. A later unsafe
    # or corrupt record must never leave an earlier repository partially restored.
    prepared = []
    for record in records:
        if not isinstance(record, dict):
            raise TypeError('Invalid repository manifest record')
        entry = record.get('entry')
        if not isinstance(entry, dict) or not all(
                isinstance(k, str) and isinstance(v, str) for k, v in entry.items()):
            raise ValueError('Invalid repository manifest entry')
        if has_embedded_credentials(entry):
            raise ValueError('Refusing repository URI with embedded credentials; use protected APT auth.conf configuration instead')
        # Older Aptik manifests may contain official archive entries without
        # the newer name/key metadata. Never import them; simply skip them.
        if official(entry):
            print('Skipped distribution archive')
            continue
        if is_ppa(entry):
            continue
        if not isinstance(record.get('name'), str):
            raise TypeError('Invalid repository manifest record')

        key = scoped(entry)
        try:
            data = bytes.fromhex(record['key'])
        except (KeyError, TypeError, ValueError) as exc:
            raise ValueError('Invalid repository key data') from exc
        expected_fingerprints = record.get('fingerprints')
        if (not isinstance(record.get('sha256'), str)
                or not isinstance(expected_fingerprints, list)
                or digest(data) != record['sha256']
                or fingerprints(data) != expected_fingerprints):
            raise ValueError('Backup key integrity failure')
        if not key.is_file() or fingerprints(key.read_bytes()) != expected_fingerprints:
            print(f'Skipped: install verified vendor key first: {key}', file=sys.stderr)
            continue
        prepared.append((record, entry))

    # Never trust a backup key automatically: require an independently installed matching key.
    existing = []
    for path in list(Path('/etc/apt/sources.list.d').glob('*')) + [Path('/etc/apt/sources.list')]:
        if path.is_file() and path.suffix in ('.list','.sources'):
            existing.extend(entries(path))
    for record, entry in prepared:
        if record.get('name') in exclude:
            continue
        missing = uncovered_sources(entry, existing)
        if not missing:
            print('Skipped duplicate repository'); continue
        for source in missing:
            content = ''.join(f'{k}: {v}\\n' for k,v in source.items())
            dest = Path('/etc/apt/sources.list.d') / ('aptik-' + digest(content.encode())[:24] + '.sources')
            with dest.open('x') as out:
                out.write(content)
                # APT reads sources as an unprivileged user; ignore our umask.
                os.fchmod(out.fileno(), 0o644)
            print(f'Installed: {dest}')
            existing.append(source)


def main(argv):
    if argv[1:] == ['inventory']:
        inventory(); return
    if len(argv) == 3 and argv[1] == 'manifest-names':
        manifest_names(Path(argv[2])); return
    if len(argv) < 3 or argv[1] not in ('backup', 'restore'):
        raise ValueError('usage: aptcarry-repositories.py backup|restore DIR [--exclude NAME]...')
    exclude, rest = set(), argv[3:]
    while rest:
        if rest[0] != '--exclude' or len(rest) < 2:
            raise ValueError(f'unknown argument: {rest[0]}')
        exclude.add(rest[1])
        rest = rest[2:]
    {'backup': backup, 'restore': restore}[argv[1]](Path(argv[2]), exclude)


if __name__ == '__main__':
    try:
        main(sys.argv)
    except (ValueError, OSError, KeyError, subprocess.SubprocessError) as exc:
        print(exc, file=sys.stderr); sys.exit(1)

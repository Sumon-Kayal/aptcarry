# SPDX-License-Identifier: GPL-3.0-or-later
# AptCarry repository migration regression tests.
import contextlib
import importlib.util
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

spec = importlib.util.spec_from_file_location('repositories', Path(__file__).resolve().parents[1] / 'src/console/share/aptcarry-repositories.py')
r = importlib.util.module_from_spec(spec)
spec.loader.exec_module(r)

VENDOR = '''Types: deb
URIs: https://example.org/apt/
Suites: noble
Components: main
Signed-By: /etc/apt/keyrings/vendor.gpg
'''

class Repositories(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.base = Path(self.temp.name)

    def fixture(self, name, data):
        p = self.base / name
        p.write_text(data)
        return p

    def test_folded_case_insensitive_fields(self):
        p = self.fixture('vendor.sources', VENDOR.replace('URIs:', 'uris:').replace('Suites: noble', 'Suites: noble\n noble-updates'))
        e, = r.entries(p)
        self.assertEqual(e['Suites'], 'noble noble-updates')
        self.assertEqual(r.scoped(e), Path('/etc/apt/keyrings/vendor.gpg'))

    def test_disabled_duplicate_and_inline(self):
        p = self.fixture('vendor.sources', VENDOR + 'enabled: no\n\n' + VENDOR + 'URIs: https://other.org\n\n' + VENDOR.replace('/etc/apt/keyrings/vendor.gpg', '\n -----BEGIN PGP PUBLIC KEY BLOCK-----\n .\n data\n -----END PGP PUBLIC KEY BLOCK-----'))
        e, = r.entries(p)
        with self.assertRaises(ValueError): r.scoped(e)

    def test_official_archive(self):
        p = self.fixture('ubuntu.sources', VENDOR.replace('/etc/apt/keyrings/vendor.gpg', '/usr/share/keyrings/ubuntu-archive-keyring.gpg'))
        e, = r.entries(p)
        self.assertTrue(r.official(e))
        with self.assertRaises(ValueError): r.scoped(e)
        with patch.object(r, 'source_paths', return_value=[p]):
            r.backup(self.base)
        self.assertEqual(json.loads((self.base/'scoped-repositories.json').read_text())['records'], [])

    def test_resolute_official_archive(self):
        archive = self.fixture('ubuntu.sources', VENDOR.replace('https://example.org/apt/', 'http://archive.ubuntu.com/ubuntu/').replace('Suites: noble', 'Suites: resolute resolute-updates resolute-backports').replace('/etc/apt/keyrings/vendor.gpg', '/usr/share/keyrings/ubuntu-archive-keyring.gpg'))
        entry, = r.entries(archive)
        self.assertTrue(r.official(entry))
        with patch.object(r, 'source_paths', return_value=[archive]):
            r.backup(self.base)
        self.assertEqual(json.loads((self.base/'scoped-repositories.json').read_text())['records'], [])

    def test_noble_to_resolute_restore_refused(self):
        self.fixture('scoped-repositories.json', json.dumps({'release':{'ID':'ubuntu','VERSION_CODENAME':'noble','UBUNTU_CODENAME':'noble'},'records':[]}))
        with patch.object(r, 'release', return_value={'ID':'ubuntu','VERSION_CODENAME':'resolute','UBUNTU_CODENAME':'resolute'}), \
                self.assertRaisesRegex(ValueError, 'Cross-release'):
            r.restore(self.base)

    def test_trixie_archive_keys(self):
        for key in ('debian-archive-keyring.pgp', 'debian-archive-keyring.gpg',
                    'debian-archive-trixie-security-automatic.pgp',
                    'debian-archive-trixie-stable.gpg'):
            with self.subTest(key=key):
                p = self.fixture('debian.sources', VENDOR.replace('noble', 'trixie').replace('/etc/apt/keyrings/vendor.gpg', '/usr/share/keyrings/' + key))
                entry, = r.entries(p)
                self.assertTrue(r.official(entry))
                with self.assertRaises(ValueError): r.scoped(entry)

    def test_trixie_official_hosts_with_custom_key(self):
        for host in ('deb.debian.org', 'security.debian.org', 'ftp.de.debian.org', 'archive.debian.org', 'snapshot.debian.org'):
            with self.subTest(host=host):
                p = self.fixture('debian.sources', VENDOR.replace('noble', 'trixie').replace('example.org', host))
                entry, = r.entries(p)
                self.assertTrue(r.official(entry))
        p = self.fixture('vendor.sources', VENDOR.replace('noble', 'trixie').replace('example.org', 'deb.debian.org.example.org'))
        entry, = r.entries(p)
        self.assertFalse(r.official(entry))
        self.assertEqual(r.scoped(entry), Path('/etc/apt/keyrings/vendor.gpg'))

    def test_trixie_deb822_inventory(self):
        archive = self.fixture('debian.sources', """Types: deb deb-src
URIs: https://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp

Types: deb
URIs: https://security.debian.org/debian-security
Suites: trixie-security
Components: main non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp
""")
        vendor = self.fixture('vendor.sources', VENDOR.replace('noble', 'trixie'))
        disabled = self.fixture('disabled.sources', VENDOR.replace('noble', 'trixie') + 'Enabled: no\n')
        out = io.StringIO()
        with patch.object(r, 'source_paths', return_value=[archive, vendor, disabled]), contextlib.redirect_stdout(out):
            r.inventory()
        self.assertEqual(out.getvalue(), 'source:vendor\n')

    def test_ubuntu_manifest_refused_on_debian(self):
        self.fixture('scoped-repositories.json', json.dumps({'release':{'ID':'ubuntu','VERSION_CODENAME':'noble','UBUNTU_CODENAME':'noble'},'records':[]}))
        with patch.object(r, 'release', return_value={'ID':'debian','VERSION_CODENAME':'trixie','UBUNTU_CODENAME':''}), \
                self.assertRaisesRegex(ValueError, 'Cross-release'):
            r.restore(self.base)

    def test_old_manifest_debian_archive_skipped(self):
        rel = {'ID':'debian','VERSION_CODENAME':'trixie','UBUNTU_CODENAME':''}
        entry = {'Types':'deb','URIs':'https://deb.debian.org/debian','Suites':'trixie','Components':'main','Signed-By':'/usr/share/keyrings/debian-archive-keyring.pgp'}
        self.fixture('scoped-repositories.json', json.dumps({'release':rel,'records':[{'entry':entry}]}))
        out = io.StringIO()
        with patch.object(r, 'release', return_value=rel), contextlib.redirect_stdout(out):
            r.restore(self.base)
        self.assertIn('Skipped distribution archive', out.getvalue())

    def test_inventory(self):
        vendor = self.fixture('vendor.sources', VENDOR)
        ppa = self.fixture('ppa.sources', VENDOR.replace('https://example.org/apt/', 'https://ppa.launchpadcontent.net/team/project/ubuntu/') + 'Enabled: yes\n')
        disabled = self.fixture('disabled.sources', VENDOR + 'Enabled: no\n')
        out = io.StringIO()
        with patch.object(r, 'source_paths', return_value=[vendor, ppa, disabled]), contextlib.redirect_stdout(out):
            r.inventory()
        self.assertEqual(out.getvalue().splitlines(), ['source:vendor', 'ppa:team/project'])

    def test_legacy_comments_and_options(self):
        p = self.fixture('vendor.list', 'deb [arch=amd64 signed-by=/etc/apt/keyrings/vendor.gpg] https://example.org/apt noble main # comment\n' + 'deb [trusted=yes signed-by=/etc/apt/keyrings/vendor.gpg] https://example.org/apt noble main\n')
        e, = r.entries(p)
        self.assertEqual(e['Components'], 'main')
        self.assertEqual(e['Architectures'], 'amd64')

    def test_manifest_names(self):
        self.fixture('scoped-repositories.json', json.dumps({'records':[{'name':'vendor'}, {'name':'vendor'}, {}, {'name':'bad\nname'}]}))
        out = io.StringIO()
        with contextlib.redirect_stdout(out): r.manifest_names(self.base)
        self.assertEqual(out.getvalue(), 'vendor\n')

    def test_path_traversal(self):
        p = self.fixture('vendor.sources', VENDOR.replace('/etc/apt/keyrings/vendor.gpg', '/etc/apt/keyrings/../trusted.gpg'))
        e, = r.entries(p)
        with self.assertRaises(ValueError): r.scoped(e)

    def test_cross_release_refused(self):
        self.fixture('scoped-repositories.json', json.dumps({'release':{'ID':'ubuntu','VERSION_CODENAME':'jammy'},'records':[]}))
        with patch.object(r, 'release', return_value={'ID':'ubuntu','VERSION_CODENAME':'noble'}), \
                self.assertRaisesRegex(ValueError, 'Cross-release'):
            r.restore(self.base)

    def test_inventory_includes_main_list_and_exclusions(self):
        p = self.fixture('sources.list', 'deb [signed-by=/etc/apt/keyrings/vendor.gpg] https://example.org/apt noble main\n')
        out = io.StringIO()
        with patch.object(r, 'source_paths', return_value=[p]), contextlib.redirect_stdout(out):
            r.inventory()
            r.backup(self.base, exclude={'sources'})
        self.assertEqual(out.getvalue(), 'source:sources\n')
        self.assertEqual(json.loads((self.base/'scoped-repositories.json').read_text())['records'], [])

    def test_published_manifest_is_private_and_readable_by_owner(self):
        import os
        import stat
        with patch.object(r, 'source_paths', return_value=[]), patch.dict(os.environ, {}, clear=True):
            r.backup(self.base)
        manifest = self.base/'scoped-repositories.json'
        self.assertEqual(stat.S_IMODE(manifest.stat().st_mode), 0o600)
        self.assertEqual(manifest.stat().st_uid, self.base.stat().st_uid)
        with contextlib.redirect_stdout(io.StringIO()):
            r.manifest_names(self.base)

    def test_root_manifest_ownership_uses_invoking_user(self):
        import os
        import pwd
        account = pwd.getpwuid(os.getuid())
        with patch.object(r, 'source_paths', return_value=[]), \
             patch.dict(os.environ, {'PKEXEC_UID': str(account.pw_uid)}, clear=True), \
             patch.object(r.os, 'geteuid', return_value=0), \
             patch.object(r.os, 'fchown') as chown:
            r.backup(self.base)
        chown.assert_called_once()
        self.assertEqual(chown.call_args.args[1:], (account.pw_uid, account.pw_gid))

    def test_coverage_distinct_components_types_and_architectures(self):
        p = self.fixture('vendor.sources', VENDOR)
        e, = r.entries(p)
        for variant in (dict(e, Components='extras'), dict(e, Types='deb-src'),
                        dict(e, Architectures='amd64'), dict(e, Architectures='arm64')):
            with self.subTest(variant=variant):
                self.assertEqual(r.uncovered_sources(variant, [e]), [variant])
        self.assertEqual(r.uncovered_sources(dict(e, Enabled='yes'), [e]), [])

    def test_partial_coverage_preserves_only_missing_combinations(self):
        p = self.fixture('vendor.sources', VENDOR)
        e, = r.entries(p)
        target = dict(e, Types='deb deb-src', Components='main extras')
        missing = r.uncovered_sources(target, [e])
        self.assertEqual(len(missing), 3)
        self.assertEqual(set().union(*(r.source_coverage(x) for x in missing)),
                         r.source_coverage(target) - r.source_coverage(e))
        self.assertEqual(r.uncovered_sources(target, [e] + missing), [])

    def test_scoped_rejects_embedded_credentials(self):
        for uri in (
            'https://user:secret@example.org/apt/',
            'https://token@example.org/apt/',
            'https://@example.org/apt/',
        ):
            with self.subTest(uri=uri):
                entry = {'Types':'deb','URIs':uri,'Suites':'noble','Components':'main','Signed-By':'/etc/apt/keyrings/vendor.gpg'}
                with self.assertRaisesRegex(ValueError, 'embedded credentials'):
                    r.scoped(entry)

    def test_embedded_credentials_refused_on_restore(self):
        rel = {'ID':'ubuntu','VERSION_CODENAME':'noble','UBUNTU_CODENAME':'noble'}
        for uri in (
            'https://user:secret@example.org/apt/',
            'https://token@example.org/apt/',
            'https://@example.org/apt/',
            'https://example.org/ok/ https://user:secret@other.example.org/apt/',
        ):
            with self.subTest(uri=uri):
                entry = {'Types':'deb','URIs':uri,'Suites':'noble','Components':'main','Signed-By':'/etc/apt/keyrings/vendor.gpg'}
                self.fixture('scoped-repositories.json', json.dumps({'release':rel,'records':[{'name':'vendor','entry':entry}]}))
                with patch.object(r, 'release', return_value=rel), \
                        self.assertRaisesRegex(ValueError, 'embedded credentials'):
                    r.restore(self.base)
        self.assertFalse(r.has_embedded_credentials({'URIs': 'https://example.org/@scope/apt/'}))
        self.assertTrue(r.has_embedded_credentials({'uris': 'https://user:secret@example.org/apt/'}))

if __name__ == '__main__': unittest.main()

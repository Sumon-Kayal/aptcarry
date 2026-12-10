# SPDX-License-Identifier: GPL-3.0-or-later
"""Check replacement UI artwork and the exact restored application icon."""
import hashlib
from pathlib import Path
import unittest
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
SHARE = ROOT / "src" / "gtk" / "share"
ICONS = SHARE / "aptcarry-gtk" / "images"
NAMES = ["action-error","action-ok","backup","checkbox-checked-symbolic","checkbox-symbolic","clock","config","config-users","donate","download","drive-harddisk","font-x-generic","help-info","item-blue","item-gray","item-green","item-pink","item-red","item-yellow","lock","package-x-generic","preferences-system","preferences-theme","restore","text-x-script","user-home","view-refresh-symbolic","x-system-software-sources"]


class ArtworkTests(unittest.TestCase):
    def test_complete_icon_set(self):
        self.assertEqual({p.name for p in ICONS.iterdir()},
                         {name + ".svg" for name in NAMES})
        self.assertFalse(list(ROOT.glob("images/*.png")))

    def test_license_and_svg_structure(self):
        paths = list(ICONS.glob("*.svg"))
        allowed = {"svg", "title", "rect", "circle", "path"}
        for path in paths:
            with self.subTest(path=path.name):
                data = path.read_text(encoding="utf-8")
                self.assertIn("SPDX-License-Identifier: GPL-3.0-or-later", data)
                self.assertNotIn("<!DOCTYPE", data)
                root = ET.fromstring(data)
                self.assertEqual(root.tag, "{http://www.w3.org/2000/svg}svg")
                for elem in root.iter():
                    self.assertIn(elem.tag.rsplit("}", 1)[-1], allowed)
                    for key, value in elem.attrib.items():
                        self.assertFalse(key.lower().startswith("on"))
                        self.assertNotIn("href", key.lower())
                        self.assertNotIn("url(", value.lower())

    def test_original_application_icon(self):
        data = (SHARE / "pixmaps" / "aptcarry-gtk.svg").read_bytes()
        blob = b"blob " + str(len(data)).encode("ascii") + b"\x00" + data
        self.assertEqual(hashlib.sha1(blob, usedforsecurity=False).hexdigest(),
                         "31c9eb7c7d717f3c653fc6b14a7a84378c7ac1a2")
        root = ET.fromstring(data)
        self.assertEqual(root.tag, "{http://www.w3.org/2000/svg}svg")

# License and provenance audit — AptCarry dev3

Audit date: 2026-12-10. Branch: `fix/donation-and-logs`. Immutable reviewed commit: [`fcadd9523580e95e47e0aeab1cab0ee1ac5736a8`](https://github.com/Sumon-Kayal/aptcarry/tree/fcadd9523580e95e47e0aeab1cab0ee1ac5736a8).

> Current location: `docs/legal/AUDIT.md`. Historical inventory paths below refer to their original audited snapshot. The inherited LGPL text is now at `docs/legal/LGPL-3.0.txt`; the primary root GPL text and all existing permissions remain unchanged.

**Disposition: open — not cleared for stable distribution.** This audit inventories the complete tracked tree and examines license evidence, rather than assuming all inherited materials are covered by the root GPL. It is not a legal opinion, a complete source similarity scan, or certification of license compliance.

## Scope and method

- Non-truncated recursive Git tree: 153 files, 80 Vala files, 3 Python files (including one test), 17 SVGs, 14 PNGs, and no Git submodules. No tracked Go/Rust backend, third-party dependency source directory, or binary library archive was found. No Flatpak implementation is present in the reviewed tree.
- Scan of all 80 Vala files for copyright, licensing and source attribution; all 17 SVGs for embedded metadata; all 14 PNGs for textual metadata; comparison of Git blob hashes for all 31 images with every file in all seven supplied ZIP snapshots. Exact hashes establish identical bytes, not necessarily the original author or the route by which a file was inherited.
- Inspected root license and supplementary license, executable helpers and test, build and packaging scripts, package dependency declarations, relevant release and licensing documentation, and pinned workflow-action license headers. Other project documentation/configuration is classified in the tree inventory; this is not a line-by-line review of every documentation sentence.
- Reference archives: aptik-master.zip, timeshift-master.zip, mintbackup-master.zip, restic-master.zip, pika-backup-main.zip, debark-main.zip and apt-offline-master.zip. ZIP snapshots are not pinned to a proven upstream revision.
- No native package dependency snapshot or installed copyright files from all three build environments were available during this static review. The exact installed transitive dependency graph, generated C/link artifacts and delivered Debian package contents still require inspection. Do not treat the dependency list below as an SBOM.

## Findings

| ID | Priority | Evidence and disposition |
| --- | --- | --- |
| LIC-01 | High | Three SVGs identify elementary Symbolic Icon Theme in RDF metadata: checkbox-checked-symbolic.svg, checkbox-symbolic.svg and view-refresh-symbolic.svg. No explicit license or copyright holder in those SVGs. Current elementary icon package is described as GPL-3.0-or-later ([Fedora package](https://packages.fedoraproject.org/pkgs/elementary-icon-theme/elementary-icon-theme/)), but the exact historical revision and license need verification. Credit elementary contributors without asserting a specific grant for these copies. |
| LIC-02 | High | 31 images reviewed: 3 exact Timeshift matches, 3 elementary title matches, 1 AptCarry-branded SVG and 24 other images (including 2 screenshots) with insufficient author/license metadata. Some PNGs only name Inkscape or Shutter. Some SVGs declare a Creative Commons XML namespace without a license assertion; a namespace is not a license. Trace original files and notices or replace unverified assets with original or demonstrably licensed alternatives. |
| LIC-03 | Medium | 72 Vala files contain Tony George's GPL-2.0-or-later notices. Seven lack individual headers; three are exact Aptik archive matches. The other four require provenance confirmation. One additional Vala file embeds the FSF GPLv3 text exactly; this is a license document, not a grant from the FSF covering the software wrapper. |
| LIC-04 | Medium | Both Python migration/restore helpers declare GPL-3.0-or-later; the previous Debian copyright file specifically covered only aptcarry-repositories.py. aptcarry-archives.py was introduced in commit 1bfa350c364ec84e72c84872691e8f444f242204 and must be included in the GPL-3+ entry. The repository regression test has no individual license header. Its first recorded commit is bb7969d4dbf11e228d608aad576e19229b7d444a (AptCarry modernization); commit attribution is evidence of repository history, not proof of sole authorship. |
| LIC-05 | High | Existing blanket Debian copyright entry attributes all files to Tony George under GPL-2+, too broad as an exhaustive representation of newly authored files, third-party artwork, and the FSF license texts. Preserve upstream blanket notice as historical evidence, document exceptions and uncertainty; do not invent a definitive copyright assignment for unidentified assets. |
| LIC-06 | Medium | GPLv3 text in the GUI matches the root LICENSE exactly; inherited LGPLv3 text is retained. GPL-2.0-or-later notices remain compatible with distributing the combined application under GPL-3.0-or-later. The LGPL text alone is not evidence that a particular inherited component is LGPL-licensed. Retain both texts and original notices. |
| LIC-07 | Medium | All four pinned GitHub action repositories have MIT license headers; the CodeQL CLI has separate [GitHub terms](https://github.com/github/codeql-action#license). Actions are fetched in CI, not bundled in the Debian package. Their transitive dependencies are not audited here. |
| LIC-08 | High | Native build/runtime dependencies come from target distributions. Exact package versions, license texts, alternatives and transitive dependencies vary by environment. Generate installed-environment evidence for Noble, Resolute and Trixie; inspect binary linkage, package manifests, missing copyright records and dependency relationships before closing this finding. |

## Inherited image provenance

Exact byte matches in Timeshift's supplied snapshot, under `src/share/timeshift/images/`:

| AptCarry file under src/gtk/share/aptcarry-gtk/images/ | Git blob SHA-1 |
| --- | --- |
| item-green.png | 7c77db516ebab953ebe6903c58d05caa74d5770b |
| item-red.png | d09e471ce20f5511621c370fe268a17ec20aa363 |
| item-yellow.png | da12bb671a3ff603da0189231f184171d1b45bdb |

Timeshift's supplied Debian copyright uses a project-wide GPL-2+ notice credited to Tony George; individual PNGs lack author/license metadata. Credit the shared Aptik/Timeshift lineage without claiming a recent direct port or independently established original authorship. None of the other 28 images matched any file in the seven supplied ZIPs. This does not rule out modified copies, or sources outside those archives.

The 3 elementary SVGs, 3 matching status PNGs, 1 AptCarry app icon and remaining 24 images are distinguished in the appendix. The AptCarry-branded SVG first appears at commit bb7969d4dbf11e228d608aad576e19229b7d444a, but its origin is not proven by commit attribution alone.

## Source files without individual notices

| Path | Evidence |
| --- | --- |
| src/console/Messages.vala | Exact Aptik src/Messages.vala blob b18ab33235cf6d6805462819faf0ed04910550f6 |
| src/console/Utility/Console/MountEntry.vala | Exact Aptik src/Utility/Console/MountEntry.vala blob 8abf388dd3b04b9845b2229539abecaf06a2fe75 |
| src/gtk/Utility/Console/MountEntry.vala | Same exact Aptik blob |
| src/console/Utility/Console/Startup.vala | Similar named Aptik source, different blob; inherited modifications |
| src/gtk/Messages.vala | Similar named Aptik source, different blob |
| src/gtk/Utility/Gtk/CellRendererProgress2.vala | Present since ReAptik import/rebrand c67a68395c3285b386c533398a12503779e99a51; prior provenance not proven |
| src/gtk/Utility/Gtk/GtkHelper.vala | Present since same rebrand; supplied Timeshift GtkHelper has a different blob |

No missing-header file is automatically relicensed. For exact matches, Aptik's supplied Debian copyright is supporting evidence of GPL-2+; for remaining files, establish corresponding upstream source and original notices before adding SPDX claims.

## Dependencies and third-party notices

### Compiled/link interfaces

The CLI makefile uses GLib, GIO (including gio-unix), POSIX/libc and Gee. The GTK build additionally uses GTK3, VTE and JSON-GLib. These are distribution-supplied libraries; their upstream packages use LGPL-family licensing for core libraries with component-specific terms. Consult the exact version's Debian/Ubuntu copyright file rather than assigning one blanket license to each complete source package.

| Dependency family | Source/copyright evidence entry point |
| --- | --- |
| GLib/GObject/GIO | https://sources.debian.org/src/glib2.0/ |
| GTK3 | https://sources.debian.org/src/gtk+3.0/ |
| Gee | https://sources.debian.org/src/libgee/ |
| JSON-GLib | https://sources.debian.org/src/json-glib/ |
| VTE | https://sources.debian.org/src/vte2.91/ |
| libc / libm | https://sources.debian.org/src/glibc/ |

Declared runtime packages in debian/control: Python 3, GnuPG, apt, aptitude, dconf-cli, pv, wget, rsync, cron or cron-daemon, 7zip or p7zip-full, pkexec, generated shlibs/misc dependencies, and recommended software-properties-common. Python and 7-Zip have non-GPL or mixed license components; they remain separately packaged system tools. The build toolchain includes Vala, debhelper, pkg-config, make, compiler/linker, gettext and desktop-file-utils, plus declared development libraries. Legacy build scripts refer to pbuilder-dist and dpkg-source. The project does not import the entire Restic, Pika, Debark or APT Offline software stack.

### CI action licenses (exact pinned commits)

| Action | Pin | License |
| --- | --- | --- |
| actions/checkout | 3d3c42e5aac5ba805825da76410c181273ba90b1 | [MIT](https://github.com/actions/checkout/blob/3d3c42e5aac5ba805825da76410c181273ba90b1/LICENSE); 2018 GitHub, Inc. and contributors |
| actions/upload-artifact | cf430e030ddbb5b0abf93d22962f4752f3646cd9 | [MIT](https://github.com/actions/upload-artifact/blob/cf430e030ddbb5b0abf93d22962f4752f3646cd9/LICENSE); 2018 GitHub, Inc. and contributors |
| actions/download-artifact | 9000827ccba6bdab643e8b6fd33ac0654aef8333 | [MIT](https://github.com/actions/download-artifact/blob/9000827ccba6bdab643e8b6fd33ac0654aef8333/LICENSE); 2018 GitHub, Inc. and contributors |
| github/codeql-action | 915412ff23e8b7659517e607487dbeae018f2934 | [MIT](https://github.com/github/codeql-action/blob/915412ff23e8b7659517e607487dbeae018f2934/LICENSE); 2020 GitHub; separate CodeQL CLI terms |

### Reference-only material

See README Acknowledgements and UPSTREAM-REFERENCES.md for Restic BSD-2-Clause, Debark Apache-2.0 and NOTICE/trademark policy, Pika and Timeshift Creative Commons metadata, and APT Offline's file-specific GPL permissions. Credit is not evidence of inclusion. No reference ZIP is itself included in the tracked AptCarry tree.

## Native dependency evidence collection

The post-audit branch adds `scripts/collect-license-evidence.py` to collect installed package/version records, Depends/Pre-Depends/Recommends/Provides fields, APT candidate dependency graph, installed package files, ELF linkage, available distribution copyright documents and common license texts. It deduplicates copyright texts by SHA-256 and explicitly indexes missing notices. Run after installation on a disposable native build:

```bash
python3 scripts/collect-license-evidence.py license-evidence \\
  --binary /usr/bin/aptcarry --binary /usr/bin/aptcarry-gtk
```

The native build workflow collects separate `license-evidence-noble`, `license-evidence-resolute`, and `license-evidence-trixie` artifacts. They are not release-package assets. The collector was smoke-tested on a local Debian environment using its installed Bash package; collection against the three AptCarry builds still requires CI validation and human review. The output includes unrelated installed runner packages as a superset and does not resolve virtual/alternative dependencies into a certified SBOM. Missing license documents must be investigated. The collector does not change installed packages or collect private home data.

## Artwork remediation — 2026-12-10

**LIC-01 and LIC-02: remediated in the current tracked tree by replacement/removal.** Commit [a15a2a2369fba48cd5b6247c464ab7f46840ef38](https://github.com/Sumon-Kayal/aptcarry/commit/a15a2a2369fba48cd5b6247c464ab7f46840ef38) removes or replaces every historical image in the audited snapshot. The 28 UI icons and one application logo are newly drawn geometric SVGs; all 29 carry explicit GPL-3.0-or-later source notices. The 12 runtime PNGs were replaced with SVGs of the same basename, 17 existing SVG paths were rewritten, and two unused historical screenshots were removed. GTK's application-icon fallback now selects SVG. The original 31 historical blobs and their provenance findings remain documented below; the Git history and existing published artifacts are not rewritten. No claim of retroactive clearance is made.

The new `tests/test_artwork.py` checks the expected icon set, individual license markers and SVG structure. Native package compilation and visual checks in GTK remain to be verified. The runtime SVG loader is declared separately in Debian package dependencies. LIC-05 is addressed for the current artwork and Python helpers, but the historical blanket notice still requires review for the remaining source files. Source and transitive dependency findings remain open.

## Follow-up: source notices and native dependency evidence — 2026-12-10

**LIC-03: seven missing Vala notices restored.** [Commit 92f6eec](https://github.com/Sumon-Kayal/aptcarry/commit/92f6eec330ef5db47fed97efffc8cb87705abea8) adds GPL-2.0-or-later SPDX declarations based on the original [Aptik](https://github.com/teejee2008/aptik) and [Aptik GTK](https://github.com/teejee2008/aptik-gtk) Debian copyright notices. No original code or copyright permission was replaced. The console Messages and both MountEntry copies match upstream blobs; the GTK Messages and CellRendererProgress2 also match Aptik GTK exactly. GtkHelper matched Aptik GTK before the SVG fallback edit; Startup is a modified Aptik source. The GUI's embedded FSF license text is separately preserved verbatim. The inherited source copyright entry is historical, not a claim of exclusive authorship.

**LIC-08: installed dependency evidence reviewed for the three specific builds.** [Successful CI run 48514254445](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48514254445) built commit 7f82aa553c3cd37b714277cf4f8e4871e00d97c8. The installed dpkg version, architecture, source, Provides, Depends, Pre-Depends and Recommends records were used to traverse installed candidates from AptCarry and its build roots, accounting for alternatives, virtual packages and version predicates. All matching installed alternatives are retained conservatively; uninstalled alternatives are not certified by this audit. Counts overlap across columns.

| Native environment | Required runtime | Runtime incl. installed recommended candidates | Build-required | Union | Missing copyright documents | Free-form notices requiring detailed interpretation |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Noble | 229 | 319 | 475 | 595 | 0 | 153 |
| Resolute | 228 | 332 | 477 | 605 | 0 | 133 |
| Trixie | 223 | 277 | 457 | 532 | 0 | 130 |

Evidence artifacts: [Noble](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48514254445/artifacts/16386498643), [Resolute](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48514254445/artifacts/16387288876), [Trixie](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48514254445/artifacts/16386878081). These may expire. Copyright blobs were indexed by SHA-256; the union includes build-only tools and separately installed libraries, not only deployed components. Free-form copyright texts exist, but their terms cannot be reduced safely to a single SPDX label. Package checksums and extracted file inventories were verified on all three package artifacts: two AptCarry ELF executables and 29 GPL-marked SVGs in each, no bundled third-party shared libraries. Package alternatives and future distro upgrades require fresh evidence. This completes evidence collection and dependency enumeration for these exact native builds, not a legal certification of every free-form notice or every possible target environment. A final interpretation/redistribution review remains necessary.

**Feature validation:** see [REGRESSION-REVIEW.md](../../REGRESSION-REVIEW.md). The artwork-enabled build and existing 22 tests passed on all three targets; additional archive-helper checks were executed on the extracted Trixie package. No full migration success is claimed.

## Original application icon restored

At the maintainer's request, `src/gtk/share/pixmaps/aptcarry-gtk.svg` is restored byte-for-byte from main (blob `31c9eb7c7d717f3c653fc6b14a7a84378c7ac1a2`). It was introduced by the AptCarry branding commit [bb7969d](https://github.com/Sumon-Kayal/aptcarry/commit/bb7969d4dbf11e228d608aad576e19229b7d444a). That history establishes repository provenance but not original authorship or an individual license grant. The 28 replacement UI SVGs remain explicitly GPL-3.0-or-later. LIC-01 remains remediated; LIC-02 is reopened only for the original application icon. The artwork regression test verifies its exact Git blob identity separately from the replacement icon license checks. This supersedes the historical artwork-remediation conclusion above for the current tree.

## Current synchronization status

The original inventory and evidence above remain tied to their reviewed commits. The later native build [48518736800](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48518736800) passed after restoring the original application icon and adding the home-generation regression suite. That suite and `tests/test_backup_regressions.py` declare GPL-3.0-or-later; Debian copyright metadata now explicitly includes the new test. The 28 replacement UI icons and the original application icon remain distinct licensing entries. The original icon's individual provenance, detailed free-form dependency notice interpretation and exact-release clearance are still open. No historical audit entry has been retroactively altered.

## Legacy-file cleanup

Nine obsolete files were removed from the dev3 branch: `NOTES`, `INSTALL`, `PACKAGE_INFO`, `build-deb.sh`, `build-installers.sh`, `build-source.sh`, `BUILD_CONFIG`, `src/gtk/aptcarry-gtk-uninstall` and `src/console/Utility/TeeJee.JsonHelper.vala`. The CLI copy of the JSON helper was outside the CLI compilation globs; the identical GTK copy and its original license notice remain. The native build and package-managed uninstall paths remain unchanged. Historical inventory entries below refer to the earlier audited snapshot, not the current tree.

## Dev4 documentation follow-up

The data-only implementation and six additional source-level checks modify existing AptCarry source and test files; no external implementation or artwork is introduced. The non-Debian source-build guide lists host-provided development and runtime packages. Their exact versions and copyright evidence have not been collected on Arch or Fedora; the native Debian dependency evidence above must not be interpreted as covering those distributions. The unresolved original icon provenance and exact-release dependency/license clearance remain open. The original dev3 inventory below is preserved as historical evidence.

## Stable-release checklist

- [x] Replace or remove historical UI images and preserve their credits.
- [ ] Confirm the restored main-branch application icon's individual license and provenance before stable approval.
- [x] Trace and restore seven missing Vala source notices using original Aptik/Aptik GTK copyright evidence.
- [x] Collect and review native installed dependency candidates and copyright evidence; inspect package checksums, file manifests and linkage for the three audited builds.
- [ ] Complete interpretation of remaining free-form copyright notices and refresh evidence for the exact release build and any other supported alternatives before stable approval.
- [ ] Review source-level provenance for any newly imported components, and any license compatibility or redistribution requirements, before direct reuse.
- [ ] Recheck Debian copyright coverage and installed acknowledgments after remediation.
- [ ] Record maintainer approval and evidence for the exact release commit.

## Appendix: tracked file inventory

The following 153 entries are the immutable audited snapshot, not the post-audit branch head. Source notices and metadata findings refer to evidence described above; generic project document/configuration entries are inventory classifications, not individual license certifications.

| Path | Git blob SHA-1 | Evidence / classification |
| --- | --- | --- |
| `.github/ISSUE_TEMPLATE/bug_report.md` | `3cb742612e024d70be8dc62dcebb8686288ff93f` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `.github/ISSUE_TEMPLATE/feature_request.md` | `9d9886ed77e0fa13aefaf13b72a6a4aef7f8e677` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `.github/workflows/build.yml` | `a5d77bff3eeb01b31db413570723904b972f70d1` | Project workflow; externally referenced actions, not vendored |
| `.github/workflows/codeql.yml` | `9d7ab0884f2239da2a6c40694ceccfa92da5b0bc` | Project workflow; externally referenced actions, not vendored |
| `.github/workflows/release.yml` | `7f7b27b684773ed0d30a02e53687d6c8463c52b4` | Project workflow; externally referenced actions, not vendored |
| `.gitignore` | `08f0bfdcf7a75cd99983aa476bbe4cd7c1f8e5f2` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `AUTHORS` | `241d33df929b6d473baab8293ed18f5b3539a0f0` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `BUILD_CONFIG` | `7261e069ae6e25048c08923f1ec48e64afb1c573` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `CHANGELOG.md` | `e91fa51ccb4b3ec1d2a4458b2f2f42b81c4cef7e` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `INSTALL` | `d13eccb193799d796e394d50de81c52335f4ce40` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `LICENSE` | `f288702d2fa16d3cdf0035b15a9fcbc552cd88e7` | FSF GPL version 3 license document |
| `MANUAL.md` | `0e9f4294ded459ca50702153bd172fb1cd206b16` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `NOTES` | `e69de29bb2d1d6434b8b29ae775ad8c2e48c5391` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `PACKAGE_INFO` | `347390681f38d27fb38d2bf7860222258cc361be` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `README.md` | `3fcd3681ab778698e9198021ddb67a5ac01ce8f2` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `RELEASES.md` | `e35a058aea199760545793452cc5960b0dcec63d` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `UPSTREAM-REFERENCES.md` | `542b5eebf8f47b95382853c054ca009608710d17` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `build-deb.sh` | `33d355acdb91e3c89533eaa3220f40be922ec3b3` | Project build/maintenance script; no separate third-party grant established |
| `build-installers.sh` | `1ea72d421838ff7f6ee07ded8bd076ab872d6905` | Project build/maintenance script; no separate third-party grant established |
| `build-packages.sh` | `9565438ca4976ed3cfdb4f13ad598d0cf53600d0` | Project build/maintenance script; no separate third-party grant established |
| `build-source.sh` | `0f5e2bee31ecefe11577fc7c563c80a33ac5e62d` | Project build/maintenance script; no separate third-party grant established |
| `build.sh` | `bb345823cab24564d9e7c2f4cc2332c6a2e61015` | Project build/maintenance script; no separate third-party grant established |
| `debian/changelog` | `df5d7ac2093885441abae58aa3f6ab1e79319a32` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `debian/control` | `78b5f99b1bd4ace3687cbb6e407bd01bd92ad055` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `debian/copyright` | `b03b14a74701841a0e732203a9b6a84707d00bb0` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `debian/docs` | `a2c7f13ab3b1ee70e2d94b8c7dd2d59bcb25f578` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `debian/rules` | `6d7099f359070dadcc1daeb6df67ce7f696ab452` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `debian/source/format` | `89ae9db8f88b823b6a7eabf55e203658739da122` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `images/main_window.png` | `0ac120b7f1c1dc4258b1c9c299fd14514876e4f2` | Screenshot; Shutter software metadata only; provenance unresolved |
| `images/main_window_dark.png` | `196582095f541d7b170d8b63502f2d4fb21bae18` | Screenshot; Shutter software metadata only; provenance unresolved |
| `licenses/LGPL-3.0.txt` | `5f5ff16a4a0f6104fadb6a5beef527573e46b425` | FSF LGPL version 3 supplemental license document |
| `licenses/README.md` | `8c88bfb6003cfc2b5fb380269987567f38b02bf5` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `makefile` | `bb170586962fed4250af7ad2b324677af8fd19fb` | Project build/maintenance script; no separate third-party grant established |
| `src/README` | `2c9b1d962f87f61cbd5ae0757b3c2344d7856b42` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `src/console/Console/AptCarryConsole.vala` | `5e9be5570633d6f96287d027cd1ed13b082052e4` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/BackupManager.vala` | `81a5aa0c9518a7e571742ca6e106fbdfd39c849e` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/CronTaskManager.vala` | `b5d3abc5467eea2b5643992f03c4d14c23c53060` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/CryptTabEntry.vala` | `853d9f1b21e8f60c689f2b284a11d47696a4a8ea` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/DconfManager.vala` | `5dd399a70e9cc888e195d1e4650400719b543ac1` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/FontManager.vala` | `7783654b48e154a606b8a63f71c5cfe612f0106e` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/FsTabEntry.vala` | `e3c5548342071745b5bc7d1dd21d61a3ef5b63e2` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/Group.vala` | `c8d5c044d61164727055b371eaade472ea82cd32` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/GroupManager.vala` | `5b18ef06557c3e89fed7b825f523528ec1021419` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/LinuxDistro.vala` | `e3bcaf3c97f2855a9897c84f9abb71597dd93391` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/MountEntryManager.vala` | `b637e4148c99ea96844522889ab6c695502b7910` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/Package.vala` | `61b7c52ab744c5fbd2b7f8877d8f9edb4633cb9a` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/PackageCacheManager.vala` | `126cf02a36a747168455e0efe3fe8c5cc00403bc` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/PackageManager.vala` | `ce2c30235c074e6aaaad9b5f1666138d43fbad16` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/Repo.vala` | `ed1b3d62cf52e74335392ad8dc931e6cb5fdee28` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/RepoManager.vala` | `8a7bc0cbf5b319a862688c8084f79b20aff6a3f6` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/ThemeManager.vala` | `e25c1493713704be9d968305d2fc5176ba4b9363` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/User.vala` | `b70fbcca515936245b9317b86f7fb48ddb55cbb6` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/UserHomeDataManager.vala` | `51a56d3a773b5d000ae9d2cbe1c7fbddec826358` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Console/UserManager.vala` | `82b2fa93863810630bfac22de96c33bd5fbdcbd7` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Messages.vala` | `b18ab33235cf6d6805462819faf0ed04910550f6` | Exact Aptik snapshot match; no file header, upstream Debian GPL-2+ blanket notice |
| `src/console/README` | `db8fb4db6855a5a518e1cb7b2243fc68fa5d8ec8` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `src/console/Utility/Console/AppLock.vala` | `85db02efca686d44fa15feb5a36494c968cef902` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Utility/Console/AsyncTask.vala` | `69ace9f528dc3770fe1e0c96fef90c70f3b93b3b` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Utility/Console/Device.vala` | `bb94201424ff4b51dccf0c5ffd9466974a1a0e95` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Utility/Console/MountEntry.vala` | `8abf388dd3b04b9845b2229539abecaf06a2fe75` | Exact Aptik snapshot match; no file header, upstream Debian GPL-2+ blanket notice |
| `src/console/Utility/Console/Startup.vala` | `1fdec6d384364041e8e17c5665296055a508d285` | No individual license header; inherited tree, exact origin/terms require confirmation |
| `src/console/Utility/Console/TeeJee.FileSystem.vala` | `877c7c532403642a503e03dee426584587511856` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Utility/Console/TeeJee.Logging.vala` | `08d9bead2da5b79ab8bb6e013be5c5105c36e38f` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Utility/Console/TeeJee.Misc.vala` | `26278adb3a7096bb630d5531fb87ff6e38a7b9aa` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Utility/Console/TeeJee.Process.vala` | `f1dd2edc1ac93b821179a120b5f6605b0d7e97d1` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Utility/Console/TeeJee.System.vala` | `b1919bab48e8f32eea39b01246ea160ed0931ca8` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Utility/Console/TimeoutCounter.vala` | `f3ffb227325d29d93be302a38c48904b21edbb55` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Utility/Console/Version.vala` | `e12a31facbfae94d0e4102d0959006adbaa590e8` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/Utility/TeeJee.JsonHelper.vala` | `6c5b0216986ce189e9be4384d9fa2a4cb65bdbc9` | Tony George copyright and GPL-2.0-or-later notice |
| `src/console/makefile` | `ca3527b82dd9394371750aa071cb540ed82c6d3b` | Project build/maintenance script; no separate third-party grant established |
| `src/console/share/aptcarry-archives.py` | `e5a5aa1817d6071c637d154a2118111aa8884df1` | AptCarry GPL-3.0-or-later declaration in docstring |
| `src/console/share/aptcarry-repositories.py` | `abfce7e41a0590c5cc7abbddae4611dfec11c7c5` | AptCarry GPL-3.0-or-later declaration in docstring |
| `src/console/share/polkit-1/actions/org.aptcarry.pkexec.policy` | `b5c7f88be980bed37d7e6a130d8b186ada5ab731` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `src/gtk/Gtk/AptCarryGtk.vala` | `c3b7b3b0aa5e3a05dd545f121da9e3e1ce4e47b4` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/CronManager.vala` | `0cc8512e3d8a23d2eaade605c428660f421822e6` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/DconfManager.vala` | `92df836486eb185a815740ae4af7c9a08a5e1e89` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/FilesManager.vala` | `fab6783425a18dfe19bf434146bca438f56d7b31` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/FontManager.vala` | `e06962dc2e5c5e6e71013029d00c353690ed7766` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/GeneralBox.vala` | `b23d7ba00e70a7e578beb077cf8d256f4e2e919c` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/GroupManager.vala` | `d080426d0b9c21bfd1bf75577cfe1a7b3c914756` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/InstallerBox.vala` | `73d6493e0889844e0fb97f0b4f4cc101136c5914` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/MainWindow.vala` | `a71da196b340a053f569696e3ebc30fe1cce715b` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/ManagerBox.vala` | `3c1eff2edc11c1d4249b618531cbce7a2b45547d` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/MountManager.vala` | `9a4e7b0405df500d49da2f90b3f36ae885a44ebd` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/PackageCacheManager.vala` | `4548e7225520cdc87476718e6dc236ff137e2b5f` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/PackageManager.vala` | `583a37423bb1212bd9e3f2e1282bda282d8dc1a7` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/ProgressWindow.vala` | `b9b469476d96a9bb0f5e259a02670937a6e1f50e` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/RepoManager.vala` | `e9e2b7ddda8fe5acbf62d541a4ce0fe204ecf769` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/ScriptManager.vala` | `1f6fe763b7f16beb37918e3ed1664f8eb35a0246` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/SettingsBox.vala` | `807ad5d38edd36709036704f491da07ebe578ce0` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/TermBox.vala` | `90f4024b0293d6a52a85c596bc4614d4d34249bd` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/ThemeManager.vala` | `ecdbbf7ee97a4d633cbb37b30aec6f48b761543f` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/UserHomeManager.vala` | `cc6357277ac8638c8a5e2b034b9471da6c6b4d25` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/UserManager.vala` | `6f721d3726c8aa88a0218b8d74e7b88751815321` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Gtk/VersionMessageWindow.vala` | `ba448e96c3f4be10112b2f4792db1dbaf3b773a0` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Messages.vala` | `7c879e0645888170cebe739c12bc0c4b6b3af8af` | No individual license header; inherited tree, exact origin/terms require confirmation |
| `src/gtk/README` | `db8fb4db6855a5a518e1cb7b2243fc68fa5d8ec8` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `src/gtk/Utility/Console/AppLock.vala` | `85db02efca686d44fa15feb5a36494c968cef902` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Console/AsyncTask.vala` | `94db0ddadfe8179c334ef37c3a44152cf0d4dae5` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Console/Device.vala` | `ce4df91b83bb994b656d81ef3680d00998954be0` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Console/LinuxDistro.vala` | `707a044dbc17780f9a90b4346b23f8e79efbdc97` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Console/MountEntry.vala` | `8abf388dd3b04b9845b2229539abecaf06a2fe75` | Exact Aptik snapshot match; no file header, upstream Debian GPL-2+ blanket notice |
| `src/gtk/Utility/Console/TeeJee.FileSystem.vala` | `918873eede8c5a4462cb1c4c34bd201e90065a4a` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Console/TeeJee.Logging.vala` | `c87111d4b963c2755d51e9296527603ebfdfdcb3` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Console/TeeJee.Misc.vala` | `28406a3c9c25bc9eb54105f52e5232b1d948c101` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Console/TeeJee.Process.vala` | `f1dd2edc1ac93b821179a120b5f6605b0d7e97d1` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Console/TeeJee.System.vala` | `a57d54af788b8c029718d03ec1df08aa8b13ea2a` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Console/TimeoutCounter.vala` | `f3ffb227325d29d93be302a38c48904b21edbb55` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Console/Version.vala` | `e12a31facbfae94d0e4102d0959006adbaa590e8` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Gtk/AboutWindow.vala` | `f14c94b404d75bac60295b133a3557f531d7e9ae` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Gtk/CellRendererProgress2.vala` | `775cf679733bab43b1c8324afab3cd898fbbb6d2` | No individual license header; inherited tree, exact origin/terms require confirmation |
| `src/gtk/Utility/Gtk/CustomMessageDialog.vala` | `db390d4bbe32d3ebed0185563d3c496e08df72ff` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Gtk/DonationWindow.vala` | `feac626414613aea4f7e8327215b3427d4edb559` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Gtk/ExtendedTreeView.vala` | `9caa41ad4d03f69e1f78140d662e6cd3416c368c` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Gtk/GtkHelper.vala` | `1e2b0b5552c29eb27003072fb9c1b19b704d1158` | No individual license header; inherited tree, exact origin/terms require confirmation |
| `src/gtk/Utility/Gtk/IconCache.vala` | `61bdce821e47d6d9e1cab64ff5ee5ffa0313ef79` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Gtk/IconManager.vala` | `ddcd322e73bc59f12b7777b4433d3168bb101c5b` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/Gtk/LoadingWindow.vala` | `5483380f9920c6920c1f1590713b96146330e2ba` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/Utility/LicenseText.vala` | `4935b030bbe72a85c1ee8f2cae88107979229ec5` | FSF GPLv3 license document embedded verbatim; wrapper has no individual SPDX notice |
| `src/gtk/Utility/TeeJee.JsonHelper.vala` | `6c5b0216986ce189e9be4384d9fa2a4cb65bdbc9` | Tony George copyright and GPL-2.0-or-later notice |
| `src/gtk/aptcarry-gtk-uninstall` | `b62ac12a5460740b1a682f02f1b6d7ddd0025b09` | Project build/maintenance script; no separate third-party grant established |
| `src/gtk/aptcarry-gtk.desktop` | `d88c3e723ad4d87433b6d5ae9632d6f4c213601c` | Project document, metadata, or configuration; inventory classification, repository-wide terms subject to provenance |
| `src/gtk/makefile` | `f267b5cd9c883aac42690241164dd2e5399fd965` | Project build/maintenance script; no separate third-party grant established |
| `src/gtk/share/aptcarry-gtk/images/action-error.svg` | `fe85f9cad92f46255b2082101396041d6ec7eacb` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/action-ok.svg` | `7f6a023fef0d7bd47f9118603f5236cb118b6f06` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/backup.svg` | `85f37fe17490555ab40557cdad7e5ff76a839339` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/checkbox-checked-symbolic.svg` | `c12495d352293710a8978b197187aa1e2761a665` | elementary Symbolic Icon Theme RDF title; historical terms unresolved |
| `src/gtk/share/aptcarry-gtk/images/checkbox-symbolic.svg` | `fb9691cce7b24fbdbd5d4d3e57f7a864267938f6` | elementary Symbolic Icon Theme RDF title; historical terms unresolved |
| `src/gtk/share/aptcarry-gtk/images/clock.png` | `6d5173bb168b089d525733175dcbeb45b0326c23` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/config-users.svg` | `a16601b3dd6ebd0669267724854599aaae9435f2` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/config.svg` | `072b3a45e44a17abd9c03c64f112f20f5809bb1d` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/donate.svg` | `28be2f6283cf67ef83f1aef0b83e50801dd6c654` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/download.svg` | `3426e47807165dcc0ede5a736f165355013e372f` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/drive-harddisk.png` | `3f42392a72952fccb491ad7606b0729a0de84b90` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/font-x-generic.png` | `d062643ec0d6eeff468b9a59be2bb53c9fa9a502` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/help-info.svg` | `5060514af59a06e37e3cd00230583dcc96d1232d` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/item-blue.png` | `72e0e5777b4db708f4a77ee741cb4af9bf37cc82` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/item-gray.png` | `6ec7a6dae8cc5f577cea5f0ca9c844cb8f8d31fc` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/item-green.png` | `7c77db516ebab953ebe6903c58d05caa74d5770b` | Exact Timeshift PNG match; upstream Debian GPL-2+ blanket notice; original artwork authorship unresolved |
| `src/gtk/share/aptcarry-gtk/images/item-pink.png` | `881de8a71f992d53b5bcbf80c2ac5ee4b10d0b59` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/item-red.png` | `d09e471ce20f5511621c370fe268a17ec20aa363` | Exact Timeshift PNG match; upstream Debian GPL-2+ blanket notice; original artwork authorship unresolved |
| `src/gtk/share/aptcarry-gtk/images/item-yellow.png` | `da12bb671a3ff603da0189231f184171d1b45bdb` | Exact Timeshift PNG match; upstream Debian GPL-2+ blanket notice; original artwork authorship unresolved |
| `src/gtk/share/aptcarry-gtk/images/lock.svg` | `6794afa12f55ba4c7435c75adde5d6b2b7e2e7e2` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/package-x-generic.png` | `33fe8d2429decfcfb95c9319a916fa3775fbd00f` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/preferences-system.png` | `e5d2e228874ff0c7c717248d6a79d62e1ee0ca6c` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/preferences-theme.svg` | `8b1688c8c3a0d78626a5815ec08cefea726ac967` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/restore.svg` | `6760316dd7fae6089ccbe14a7a975c6db63e4ee4` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/text-x-script.png` | `a7e770f74f7a4f1f610a006fb3376a95ac99a441` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/user-home.svg` | `86b199c899ad40aee0c1f3ccc5c99f2b296c965a` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/aptcarry-gtk/images/view-refresh-symbolic.svg` | `e631db32ffb73edc4daccf105a6fe0ce2ea864a5` | elementary Symbolic Icon Theme RDF title; historical terms unresolved |
| `src/gtk/share/aptcarry-gtk/images/x-system-software-sources.svg` | `7cec623f99fd346038085813c0763381089f9880` | No explicit copyright/license in inspected metadata; provenance unresolved |
| `src/gtk/share/pixmaps/aptcarry-gtk.svg` | `31c9eb7c7d717f3c653fc6b14a7a84378c7ac1a2` | AptCarry modernization commit; no explicit asset notice |
| `tests/test_repositories.py` | `6b75ec7dbee2d84be87274ebb726fac303fda043` | AptCarry modernization test, no individual license header |


## Donation removal follow-up — dev4

The inherited donation dialog and unused donation artwork were removed from the current tree, leaving 27 replacement GPL-3.0-or-later UI SVGs plus the restored original application icon. Financial solicitation was removed; retained source copyright notices and upstream contributor attribution remain intact. The historical inventory and earlier artwork counts above remain unchanged as evidence of the reviewed snapshots. This does not resolve the outstanding original application icon or exact-release dependency license findings.

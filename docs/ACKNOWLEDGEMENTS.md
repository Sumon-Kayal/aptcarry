# Acknowledgements

[Back to README](../README.md)

AptCarry is an independently maintained continuation of **Tony George's Aptik and Aptik GTK code**, through ReAptik. The following developers and communities are acknowledged for the work that informs this project.

| Project | Authors and community | Contribution to AptCarry's development |
| --- | --- | --- |
| [Aptik](https://github.com/teejee2008/aptik) | Tony George and Aptik contributors | Original inherited migration engine, GTK frontend and logging infrastructure |
| [Timeshift](https://github.com/linuxmint/timeshift) | Tony George, Linux Mint XApp team and contributors | Reference for persistent diagnostics and graphical log viewing |
| [MintBackup](https://github.com/linuxmint/mintbackup) | Clement Lefebvre, Linux Mint team and contributors | Reference for personal-data backup and safe archive publication |
| [Restic](https://github.com/restic/restic) | Alexander Neumann and Restic contributors | Reference for failure handling, backup integrity and verification |
| [Pika Backup](https://gitlab.gnome.org/World/pika-backup) | Sophie Herold, Fina Wilke, Small Mammal Collective and Pika Backup contributors | Reference for bounded diagnostics and backup history |
| [Debark](https://github.com/inferops/debark) | InferOps and Debark contributors | Reference for operation evidence, manifests and planned offline bundles |
| [APT Offline](https://github.com/rickysarraf/apt-offline) | Ritesh Raj Sarraf and APT Offline contributors | Reference for planned offline APT migration and download verification |

Aptik is the inherited codebase; the other projects are credited for design references and adaptations, including features still planned. This does not imply that their complete implementations are bundled, that their authors contribute directly to AptCarry, or that they endorse this fork. See [UPSTREAM-REFERENCES.md](../UPSTREAM-REFERENCES.md) for scope and licensing details.

Thanks also to the ReAptik, GTK, Vala, Debian, Ubuntu and Linux Mint communities.

AptCarry is independently maintained by [Sumon Kayal](https://github.com/Sumon-Kayal).

## Third-party licenses and notices

The following licensing information is based on the upstream source archives reviewed for AptCarry. These acknowledgements do not change AptCarry's GPL-3.0-or-later application license or relicense any upstream work.

| Project or material | Original license / notice | Scope in AptCarry |
| --- | --- | --- |
| Restic | [BSD-2-Clause](https://github.com/restic/restic/blob/master/LICENSE); Copyright (c) 2014, Alexander Neumann. All rights reserved. | Reference for backup verification and failure handling; no Restic source or binaries bundled. |
| Debark and debark-gui | [Apache-2.0](https://github.com/inferops/debark/blob/main/LICENSE); Copyright 2026 The debark Authors; [engine NOTICE](https://github.com/inferops/debark/blob/main/NOTICE), [GUI LICENSE](https://github.com/inferops/debark/blob/main/gui/LICENSE) and [GUI NOTICE](https://github.com/inferops/debark/blob/main/gui/NOTICE). | References for operation evidence, manifests and offline package design; neither engine nor GUI is bundled. |
| Timeshift AppStream metadata | [CC-BY-SA-3.0](https://creativecommons.org/licenses/by-sa/3.0/); Copyright 2017 suve; [source metadata](https://github.com/linuxmint/timeshift/blob/master/debian/com.linuxmint.timeshift.metainfo.xml). | Reference material only; not imported. |
| Pika Backup AppStream metadata and SVG template | [CC-BY-SA-4.0](https://creativecommons.org/licenses/by-sa/4.0/); Small Mammal Collective is named as the app developer; the SVG metadata credits the GNOME Design Team for the Adwaita Icon Template. [AppStream source](https://gitlab.gnome.org/World/pika-backup/-/blob/main/data/app.metainfo.xml.in), [SVG source](https://gitlab.gnome.org/World/pika-backup/-/blob/main/data/org.gnome.World.PikaBackup.Source.svg). | Reference material only; no metadata or artwork imported. |
| Debark GUI AppStream metadata | [CC0-1.0](https://creativecommons.org/publicdomain/zero/1.0/); [source metadata](https://github.com/inferops/debark/blob/main/gui/packaging/metainfo/io.github.inferops.Debark.metainfo.xml). | Reference material only; not imported. |
| Inherited Aptik supplemental license | [LGPL-3.0 text](legal/LGPL-3.0.txt), originally supplied as Aptik's LICENSE.md. | Retained unchanged for provenance; no specific LGPL-covered inherited component has yet been identified conclusively. |
| External libraries and tools | Their respective original licenses and copyright notices. | Distribution-provided dependencies are not relicensed by AptCarry. |
| AptCarry UI artwork | GPL-3.0-or-later, explicitly marked in each of the 27 replacement UI SVGs. | Original project credits are preserved. |
| Original AptCarry application icon | Restored unchanged from `main`; individual license and authorship not conclusively established. | Introduced in the AptCarry branding commit `bb7969d`; final provenance review remains pending. |

**Restic acknowledgement:** BSD 2-Clause License, Copyright (c) 2014, Alexander Neumann <alexander@bumpern.de>. All rights reserved. Direct redistribution of Restic code must retain the upstream copyright, conditions and warranty disclaimer in source and/or binary documentation as required by its license.

**Debark acknowledgement:** Copyright 2026 The debark Authors (https://github.com/inferops/debark). The upstream engine and GUI are both licensed under Apache License, Version 2.0. Any future redistribution of Apache-licensed material must include the applicable license, retain required attribution and NOTICE content, and identify modified files as required by that license. The upstream NOTICE files describe Debark itself, not software currently included in AptCarry. Debark also publishes a separate [trademark policy](https://github.com/inferops/debark/blob/main/TRADEMARK.md); factual attribution does not imply endorsement or permission to use the Debark name or logo as AptCarry branding.

The remaining reviewed projects have GPL-family licensing: Aptik and Timeshift's inherited/reference Vala notices and MintBackup's Debian copyright use GPL-2.0-or-later; Pika Backup declares GPL-3.0-only in its workspace metadata; APT Offline supplies GPL version 3 in its root LICENSE; its launcher and `apt_offline_core/AptOfflineCoreLib.py` explicitly grant GPL-3.0-or-later, while `apt_offline_core/AptOfflineLib.py` grants GPL-2.0-or-later. Check file-level terms before any direct port.

The Creative Commons entries above apply to the specified metadata or artwork, not to the projects' executable code. If that material is ever reused, preserve the required attribution, license and change notices and comply with applicable ShareAlike terms. The Timeshift `icons/README` identifies Mathjax_Fractur as its icon font but does not establish the font's license; its terms would need independent verification before reuse. Pika's README credits BorgBackup as its backend; AptCarry does not bundle that backend or its artwork. Upstream sponsorships and hosting providers are not AptCarry sponsors. AptCarry does not solicit donations in the application; all upstream credits and applicable licensing terms remain intact.

Debark's [engine dependency review](https://github.com/inferops/debark/blob/main/docs/security/dependency-review.md) and [GUI dependency review](https://github.com/inferops/debark/blob/main/gui/docs/dependency-review.md) identify additional upstream dependency terms, including MIT, BSD-3-Clause, Apache-2.0 and public-domain material. These are historical upstream review records, not an AptCarry dependency inventory. Do not infer that these dependencies are included in AptCarry from these references.

The [branch license and provenance audit](legal/AUDIT.md) identified historical artwork with incomplete provenance, including three elementary Symbolic Icon Theme SVGs and three Timeshift-matching status PNGs. Thanks to the elementary icon-theme and Aptik/Timeshift contributors for their historical work. The artwork remediation originally removed or replaced all 31 historical image files. Only the original main-branch application icon has been restored, byte-for-byte. 27 of the 28 newly drawn GPL-3.0-or-later UI SVGs remain in place after removal of the unused donation icon, and the obsolete screenshots remain removed. The icon's individual licensing provenance remains open; restoring it does not establish redistribution permission. The GTK icon lookup retains the existing icon names and uses the SVG fallback. The original audit and historical acknowledgements remain available; historical Git objects are not rewritten. Seven inherited Vala notices have since been restored from the original Aptik and Aptik GTK copyright evidence. Native dependency candidate inventories and copyright documents were collected and reviewed for all three native builds; remaining free-form notice interpretation and exact-release clearance are pending. See the [feature regression review](../REGRESSION-REVIEW.md).

For inherited notices, preserved license texts, and detailed adaptation scope, see [supplemental licensing information](legal/README.md) and [UPSTREAM-REFERENCES.md](../UPSTREAM-REFERENCES.md). These references are not an exhaustive audit of every upstream dependency. If third-party code is incorporated later, retain its exact applicable license and notices alongside the distributed code, and update Debian copyright metadata. Credits alone do not replace those obligations.

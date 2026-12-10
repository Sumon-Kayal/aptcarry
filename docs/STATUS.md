# Project status

[Back to README](../README.md)

AptCarry is currently at the development stage (`1.0.0~dev4`). Partial backup functionality has been observed on Linux Mint. Stable approval remains blocked until full migration and licensing checks are complete.

| Area | Evidence / status |
| --- | --- |
| Native builds and installation | [Dev4 native CI passed on all three targets](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48526230626); [initial dev4 CodeQL passed](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48524856781) |
| Repository and artwork regression checks | 35 test methods, including six source-level checks; native CI passed on all three targets |
| Home generation publication and log cap | Atomic publication and bounded logging fixes covered by helper and logger tests; full privileged runtime testing remains necessary |
| Fonts and dconf restore | Corrected category checks; full restore not yet verified |
| GTK Logs and export | Implemented; interactive verification pending |
| Source attribution | Seven missing Vala notices restored |
| Artwork | 28 replacement UI SVGs; original main-branch application icon restored, provenance confirmation pending |
| Dependency review | Installed evidence collected; free-form notice interpretation pending |
| Inherited Pacman and DNF/YUM backends | Retained; outside current native build and runtime validation targets |
| Installer-generation integration | Retained; external `aptcarry-gen` required, not bundled or validated |
| Legacy VTE fallback | Retained; older VTE versions are not independently tested |
| Data-only migration | CLI and GTK selection implemented; offline restore guard and category reporting revised; runtime validation pending |
| Non-Debian source builds | Experimental instructions documented; no native Arch/Fedora build or cross-family runtime test performed |
| Full migration | Not verified |

See [release policy](../RELEASES.md), [regression review](../REGRESSION-REVIEW.md), [license audit](../LICENSE-AUDIT.md) and [current CI](https://github.com/Sumon-Kayal/aptcarry/actions) for evidence and planned milestones. The older reports describe the commits they reviewed, not a certification of this branch.

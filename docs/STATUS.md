# Project status

[Back to README](../README.md)

AptCarry is currently at the development stage (`1.0.0~dev4`). Partial backup functionality has been observed on Linux Mint. Stable approval remains blocked until full migration and licensing checks are complete.

| Area | Evidence / status |
| --- | --- |
| Native builds and installation | [native CI 48534240046](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48534240046) passed at 5220796; [initial dev4 CodeQL passed](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48524856781) |
| Repository and artwork regression checks | 43 test methods, including five Linux GUI compatibility checks one donation-removal check and two installer selection checks; prior native workflow passed at 5220796 (40 methods); latest changes need validation |
| Home generation publication and log cap | Atomic publication and bounded logging fixes covered by helper and logger tests; full privileged runtime testing remains necessary |
| Fonts and dconf restore | Corrected category checks; full restore not yet verified |
| GTK Logs and export | Implemented; interactive verification pending |
| Source attribution | Seven missing Vala notices restored |
| Artwork | 27 replacement UI SVGs; original main-branch application icon restored, provenance confirmation pending |
| Dependency review | Installed evidence collected; free-form notice interpretation pending |
| Inherited Pacman and DNF/YUM backends | Experimental Arch/Fedora source builds and GUI smoke coverage; package migration not validated. Fedora/RPM repository and cache operations disabled |
| Installer-generation integration | Retained; external `aptcarry-gen` required, not bundled or validated |
| Legacy VTE fallback | Retained; older VTE versions are not independently tested |
| Data-only migration | CLI and GTK selection implemented; offline restore guard and category reporting revised; runtime validation pending |
| Non-Debian GUI | Host-aware sidebar, category selection and unprivileged startup; [Arch/Fedora GUI CI 48534240042](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48534240042) passed at 5220796; privileged migration and real desktop interaction remain unverified |
| Guided GTK workspace | Overview, profile/category review, storage and source summary, history and progress implemented; experimental GUI capability smoke passed; no full interactive or privileged round-trip validation |
| Other Linux | Non-package GUI capability fallback; no native package backend or validated runtime support |
| Donation-free application | Inherited donation UI, payment links and unused icon removed; source regression check added; contributor attribution preserved |
| Release assets | Shared seven-deliverable test/public release assembly implemented; new internal Arch/Fedora packages and universal installer await CI validation |
| Regression bot | Installed CLI feature contract and GTK navigation/search smoke checks added across native and experimental Linux targets; aggregate build gate and release gate implemented; new CI results pending; debug-only builds compile and run source/helper tests |
| Full migration | Not verified |

See [release policy](../RELEASES.md), [regression review](../REGRESSION-REVIEW.md), [license audit](legal/AUDIT.md) and [current CI](https://github.com/Sumon-Kayal/aptcarry/actions) for evidence and planned milestones. The older reports describe the commits they reviewed, not a certification of this branch.

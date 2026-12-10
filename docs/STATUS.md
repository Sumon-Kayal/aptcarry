# Project status

[Back to README](../README.md)

AptCarry is currently at the development stage (`1.0.0~dev3`). Partial backup functionality has been observed on Linux Mint. Stable approval remains blocked until full migration and licensing checks are complete.

| Area | Evidence / status |
| --- | --- |
| Native builds and installation | [Noble, Resolute and Trixie passed after the README/icon update](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48518736800) |
| Repository and artwork regression checks | 29 test methods in the current suite; all three native regression steps passed in run 48518736800 |
| Home generation publication and log cap | Atomic publication and bounded logging fixes covered by helper and logger tests; full privileged runtime testing remains necessary |
| Fonts and dconf restore | Corrected category checks; full restore not yet verified |
| GTK Logs and export | Implemented; interactive verification pending |
| Source attribution | Seven missing Vala notices restored |
| Artwork | 28 replacement UI SVGs; original main-branch application icon restored, provenance confirmation pending |
| Dependency review | Installed evidence collected; free-form notice interpretation pending |
| Full migration | Not verified |

See [release policy](../RELEASES.md), [regression review](../REGRESSION-REVIEW.md), [license audit](../LICENSE-AUDIT.md) and [current CI](https://github.com/Sumon-Kayal/aptcarry/actions) for evidence and planned milestones. The older reports describe the commits they reviewed, not a certification of this branch.

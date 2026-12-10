# Project status

[Back to README](../README.md)

I currently maintain AptCarry as a development build (`1.0.0~dev3`). I have observed partial backup functionality on Linux Mint, and I am keeping stable approval blocked until full migration and licensing checks are complete.

| Area | Evidence / status |
| --- | --- |
| Native builds and installation | [Noble, Resolute and Trixie passed before the README/icon update](https://github.com/Sumon-Kayal/aptcarry/actions/runs/48517815556) |
| Repository and artwork regression checks | Passing on previous tested builds |
| Home generation publication and log cap | Code fixes and regression tests added; full privileged runtime testing remains necessary |
| Fonts and dconf restore | Corrected category checks; full restore not yet verified |
| GTK Logs and export | Implemented; interactive verification pending |
| Source attribution | Seven missing Vala notices restored |
| Artwork | 28 replacement UI SVGs; original main-branch application icon restored, provenance confirmation pending |
| Dependency review | Installed evidence collected; free-form notice interpretation pending |
| Full migration | Not verified |

See [release policy](../RELEASES.md), [regression review](../REGRESSION-REVIEW.md), [license audit](../LICENSE-AUDIT.md) and [current CI](https://github.com/Sumon-Kayal/aptcarry/actions) for evidence and planned milestones. The older reports describe the commits they reviewed, not a certification of this branch.

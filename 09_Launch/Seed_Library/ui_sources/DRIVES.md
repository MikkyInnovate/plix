# UI (University of Ibadan) student Drives sent as links

Public Google Drive folders that UI students shared. Each is logged here **before** anything is downloaded. Files go to R2 `staging/ui/` with `permission: pending`. The earlier UI Drives (EEE 500L, Human Kinetics, Philosophy NAPS) are in `ui_manifest.csv`.

| # | Department | Drive link | Shared by | Mapped | Pulled | Permission |
|---|---|---|---|---|---|---|
| 1 | Mechanical Engineering | https://drive.google.com/drive/folders/10W0bASOaT8XwvBGS7_Uq2-rpvs1gdneO | ? (ask Mikky) | 2,942 files (100L 489, 200L 925, 300L 470, 400L 935, 500L 123); 17 folders locked → `mech_drive_tree.json` | done: 2,336 files, 9.35 GB | pending |

## Log
- 2026-11-16: Mikky sent the UI Mechanical Engineering Drive. Logged before mapping.
- 2026-11-16: Mapped 2,942 files. Mikky paused before the pull. To resume, run `python3 tools/seed_pull/pull_ui_drives.py`.
- 2026-11-17: Pull started (2,916 to do after 26 junk files skipped; 18 videos queued last). Log: /tmp/plix_ui_mech_pull.log.
- 2026-11-17: Pull done: 2,336 unique files (9.35 GB) in R2 `staging/ui/`. Of those, 1,383 lecture notes, 835 past questions, 79 textbooks, 39 study materials. Skipped: 566 duplicates, 26 junk files, 14 failed downloads. Manifest: `ui_sources/drives_manifest.csv`.

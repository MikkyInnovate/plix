# OAU student Drives (sent by Mikky, 2026-11-16)

Public Google Drive folders shared by OAU students. Logged here **before** anything is downloaded. Every file pulled from these goes to R2 `staging/oau/` with `permission: pending`; nothing is public until the sharer says yes.

| # | Department | Drive link | Shared by | Mapped | Pulled | Permission |
|---|---|---|---|---|---|---|
| 1 | Medicine (MBChB) | https://drive.google.com/drive/folders/1NUBWnhornSW_PaHpOVzgikiC7FZeTFYm | ? (ask Mikky) | 4,718 files (Part 1 ~1,700, Part 2 ~2,640, Part 3 ~390: Magna Medicos, Unicus Medicus PCL, Unconquerable Memories, CLI course folders, past questions); 10 subfolders locked → `medicine_drive_tree.json` | done | pending |
| 2 | Human Nutrition (and Dietetics) | https://drive.google.com/drive/folders/15I77WHfDR4jx5dk1uOboRvCVIbagph-7 | ? (ask Mikky) | 221 files (`Part 2` 187, `PART 3` 34) → `nutrition_drive_tree.json` | done | pending |
| 3 | Accounting (+ Business Admin) | https://drive.google.com/drive/folders/1uKNDZWkLFfoBROAdtpsqXxoMoZGyYH7_ | ? (ask Mikky) | 1,394 files (B.Sc Accounting Parts 1–4: 1,092; B.Sc Business Admin 241; Textbooks 22; ICAN study packs 20; Old PQs 8); 1 subfolder locked → `accounting_drive_tree.json` | done | pending |
| 4 | Chemical Engineering | https://drive.google.com/drive/folders/16H3T2D1lgdz0rlD0w6xvy9ed_Y0vldF2 | ? (ask Mikky) | 3,248 files (Part 5 ~2,300, mostly CHE 504 and CHE 503/504 experiments; Parts 2–3 ~490) → `cheme_drive_tree.json` | done | pending |
| 5 | Microbiology (class Drive: notes, lecture materials, past questions) | https://drive.google.com/drive/folders/1FCOjNJbNKv-pFzYO4Q5u8rSLpqzzVm2h | ? (ask Mikky) | 784 files (Parts 1–3 slides and sessions, special electives) → `microbiology_drive_tree.json` | done | pending |
| 6 | International Relations (**all levels**: Mikky first asked for Parts 3–4 only, then for all of it on 2026-11-16) | https://drive.google.com/drive/folders/1NhWMjs4g7X3lZf3BrqD_frJ2MSOa9ae1 | ? (ask Mikky) | 854 files mapped (`ir_drive_tree.json`); pulling 436 from `300 Level` + `400 Level` (`ir_p34_drive_tree.json`) | done | pending |
| 7 | Law, Part 1, First Semester | https://drive.google.com/drive/folders/1zpckhC1I5MbaBV3jV8OgFcGmoHwPgVZc | ? (ask Mikky) | 22 files → `law_p1_s1_drive_tree.json` | done | pending |
| 8 | Law, Part 1, Second Semester | https://drive.google.com/drive/folders/1M_TRSHpLJpfWZIKobaMfOUcvaTNdBSdm | ? (ask Mikky) | 29 files → `law_p1_s2_drive_tree.json` | done | pending |
| 9 | Mathematics | https://drive.google.com/drive/folders/11d1gA5zjHV6A9aQWXYeNHgK_22be-UEO | ? (ask Mikky) | 317 files (Parts 1–4, both semesters) → `maths_drive_tree.json` | done | pending |
| 10 | Industrial Chemistry, Part 2, First Semester | https://drive.google.com/drive/folders/1UyuIfLvbItp3FPdlBfYSnoOwBfs2z32L | ? (ask Mikky) | 21 files (CHM 201, CHM 203, MTH 201, PHY 205: slides, compiled notes, exams, tests) → `indchem_p2_s1_drive_tree.json` | done | pending |
| 11 | Industrial Chemistry, Part 4 | https://drive.google.com/drive/folders/1pt-GBh9SnFf2g2gHvcLM6cpg_5DQMMQf | ? (ask Mikky) | 447 files (ICH 401–413, CHM 304/406/408, TPD 503, Part 4 pure chemistry; 35 videos) → `indchem_p4_drive_tree.json` | done | pending |

## Flags before pulling
- **Textbooks (Mikky, 2026-11-16): include them.** Pull every textbook from every Drive (Accounting `3)Textbooks`, `4)ICAN STUDY PACKS`, and any textbook in the others) and tag it `textbooks` so it lands in its own Textbooks group. They're published, copyrighted material, so they stay `pending` in staging until there's a licence or publisher OK.
- Medicine: 10 subfolders are private (401). The owner would have to share them.
- Medicine is big (4,718 files, likely several GB). Pull it last, and check the size before uploading.

## Pull result (2026-11-16)

All uploads are in R2 `plix-library/staging/oau/<course>/<type>/`. Manifest: `drives_manifest.csv` (one row per unique file). Skipped files: `drives_failed.csv`.

| Drive | Unique files in R2 | Notes | Past Qs | Textbooks | Study mat. | Size | Skipped |
|---|---|---|---|---|---|---|---|
| Medicine | 3,686 | 3,045 | 595 | 39 | 7 | 15.3 GB | 1,027 dupes, 7 failed |
| Chemical Engineering | 2,105 | 1,487 | 543 | 45 | 30 | 14.2 GB | 850 dupes, 265 junk, 33 failed |
| Accounting + Bus. Admin | 1,180 | 894 | 169 | 101 | 16 | 5.2 GB | 214 dupes |
| Microbiology | 729 | 642 | 51 | 27 | 9 | 3.5 GB | 55 dupes |
| International Relations (all levels) | 777 | 617 | 147 | 11 | 2 | 2.3 GB | 71 dupes, 5 junk, 1 failed |
| Industrial Chemistry Part 4 | 425 | 296 | 120 | 5 | 4 | 2.5 GB | 22 dupes |
| Mathematics | 244 | 137 | 90 | 17 | 0 | 2.2 GB | 73 dupes |
| Human Nutrition | 203 | 182 | 20 | 1 | 0 | 0.8 GB | 15 dupes, 3 failed |
| Law Part 1 | 48 | 45 | 2 | 0 | 1 | 0.3 GB | 3 dupes |
| Industrial Chemistry Part 2 | 21 | 15 | 5 | 0 | 1 | 0.25 GB | none |
| **Total** | **9,418** | 7,360 | 1,742 | 246 | 70 | **46.5 GB** | |

Types are guessed from file and folder names. A cleanup pass is still needed: Chem Eng past questions look over-counted, `unsorted-*` holds files with no course code, the `-9JABAZ` files may carry a watermark, and some videos are other universities' lectures (Mikky to decide whether to keep them).

## Log
- 2026-11-16: Three links received from Mikky. Logged here first. Trees being mapped (read-only).
- 2026-11-16: Mikky added Chemical Engineering and Microbiology (class Drive). Logged before mapping.
- 2026-11-16: Mikky: include the textbooks and tag them `textbooks`.
- 2026-11-16: All five mapped: 10,365 files in total (Medicine 4,718, Chem Eng 3,248, Accounting 1,394, Microbiology 784, Nutrition 221).
- 2026-11-16: Pull started → R2 `staging/oau/`, manifest `drives_manifest.csv`, skips `drives_failed.csv`. Pre-count: 7,812 lecture notes, 2,224 past questions, 249 textbooks, 80 study materials.
- 2026-11-16: Mikky: textbooks are what the university gives its students, so treat them like any other resource. PM flagged that a publisher's copyright doesn't depend on who passes the file around. Mikky makes the final call before they go public.
- 2026-11-16: Mikky added International Relations: pull only the Part 3 and Part 4 slides.
- 2026-11-16: The uploader moved from wrangler to the R2 S3 API (keys in ~/.plix-r2.env, chmod 600, never in git). Test upload took 3.6 s instead of 46 s. Pull resumed with 9,774 to go.
- 2026-11-16: Mikky added OAU Law Part 1 (two Drives: first and second semester).
- 2026-11-16: Mikky added OAU Mathematics.
- 2026-11-16: Junk system files (.DS_Store, Thumbs.db, .ico and similar) are skipped and logged as 'junk system file'. Videos (Chem Eng has 94 at 150–220 MB, many YouTube rips) are queued last.
- 2026-11-16: Mikky added OAU Industrial Chemistry Part 2, First Semester.
- 2026-11-16: Mikky added OAU Industrial Chemistry Part 4.
- 2026-11-16: Mikky asked for all of International Relations (Parts 1–4 + French), not only Parts 3–4. The rest is being pulled.
- 2026-11-16: Main pull done: 9,075 unique files, 46 GB. The remaining International Relations levels are being pulled.
- 2026-11-16: International Relations finished (777 files across all levels). OAU Drives total: 9,418 files, 46.5 GB.

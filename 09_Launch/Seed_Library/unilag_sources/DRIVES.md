# UNILAG student Drives sent as links

Public Google Drive folders that UNILAG students shared. Each is logged here **before** anything is downloaded. Files go to R2 `staging/unilag/` with `permission: pending`. The earlier NAPHER-SD pull (Human Kinetics & Health Ed) is in `napher_manifest.csv`.

| # | Department | Drive link | Shared by | Mapped | Pulled | Permission |
|---|---|---|---|---|---|---|
| 1 | **Transport and Logistics Management, Year 1** (TMO; confirmed by Mikky 2026-11-17) | https://drive.google.com/drive/folders/1_srd85zWHZcMMLNk2NyQH7rk7DS81PJY | ? (ask Mikky) | 101 files → `csc_p1_drive_tree.json` | done: 99 in R2 (2 dupes/junk) | pending |
| 2 | **Finance, Year 2 First Semester** (FIN 233, FBA 231, BUS 251, ECN 231, ACC 221, INS 231, GST 201, "Accountairian PQ") | https://drive.google.com/drive/folders/1c1c0avJs5akNly4ah7W58RGaH7M05H_B | Zaynab (2026-11-21) | 444 files → `fin_y2_drive_tree.json` | done: 424 in R2 | pending |
| 3 | **Finance, 400 level** (FIN 417/418/420/421/422/433, FBA 411/414/420, BUS 420; overlaps row 4) | https://drive.google.com/drive/folders/1RmaDKCB6ejR8IHLPbVZSUtaDE58QXhs3 | Zaynab (2026-11-21) | 172 files → `fin_400l_drive_tree.json` | done: 94 in R2 (rest were copies of row 4) | pending |
| 4 | **Finance, Year 4** (~20 files at the top: FIN 420, FIN 421, FIN 429, FBA 429/BUS 420, Bank Lending, plus 1st/2nd semester, General, Quantitative Methods folders) | https://drive.google.com/drive/folders/1p9WJP8I0DPoT2ruGxs4Ap-8jk-v-sAZ_ | Zaynab (2026-11-21) | 270 files → `fin_y4_drive_tree.json` | done: 206 in R2 | pending |

## Log
- 2026-11-17: Mikky sent the UNILAG Computer Science Part 1 Drive. Logged before mapping.
- 2026-11-17: Mikky confirmed it's Transport and Logistics Management, not Computer Science.

- 2026-11-17: Transport & Logistics Year 1 DONE. 99 files in `staging/unilag/` (TRA 102, TRA 110 and others). 2 were skipped as duplicates or junk, 0 failed.
- 2026-11-24: Zaynab's three Finance Drives (UNILAG, confirmed by Mikky) logged as rows 2–4. Checked against every manifest: none of their files are in R2 yet. Notes for the pull: "Linear programming Amah" appears twice (same size); Investment Analysis and Marketing Financial Services look like full textbooks (skip or licence check); Bank Lending, FIN 420 and FIN 421 PDFs are over 50 MB.
- 2026-11-24: Finance rows 2–4 DONE. 724 files / 2.1 GB in `staging/unilag/` (200 level 420, 400 level 300; lecture notes 447, past questions 259, textbooks 14 flagged for a licence check, study materials 4). 160 exact duplicates and 1 junk file skipped; the ATSWA Quantitative Analysis study text ("42.pdf") skipped as a published book. 58 files have no course code (`unsorted-finance`). Four PDFs are over 50 MB (Bank Lending, FIN 420, FIN 421, Great's International Business). Josh's two "revised edition" notes were moved from textbooks to lecture notes. One Year 2 file is "BUS 251 MCQ C.A COMPILED BY MIKKY".

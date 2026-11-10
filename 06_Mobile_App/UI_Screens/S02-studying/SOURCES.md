# S02 course list: sources and gaps

`courses.js` holds 802 undergraduate degree programmes offered in Nigeria. One entry: `title`, `art` (the sticker file in `05b_Illustration/svg/subjects/`, always one of the 48 drawn subjects), `weight` (how many NUC accreditation rows name it, used to rank search), `aliases` (variants and short forms, lowercased and with punctuation removed). Everything between the `=` and the final `;` is plain JSON, so Flutter can read it as is. Checked 2026-11-09.

## Sources opened

| Source | What it gave | Link |
|---|---|---|
| NUC Accreditation Results 1990 to 2025 (official NUC PDF, 168 pages) | Every programme row at every university, 575 of the 802 titles, and all the weights | https://www.nuc.edu.ng/wp-content/uploads/2026/09/NUC_Accreditation_Results_1990_to_2025_PUBLICATIONS.pdf |
| JAMB degree brochure, 9 faculty PDFs (programme index on each faculty's first pages) | 506 titles (191 only here) | Copies on https://awajis.com/jamb-brochure/, files under `awajis.com/wp-content/uploads/2024/04/brochure-degree-<faculty>.pdf` |
| NUC CCMAS 2023, 17 discipline PDFs (titles read from degree-name lines and contents pages) | 28 titles only here, plus confirmation of many others | Listed at https://www.nuc.edu.ng/ccmas/ |
| NUC circular on 13 new programmes (October 2025), as reported by Legit.ng | 8 titles only here (Artificial Intelligence also comes from JAMB) | https://www.legit.ng/education/1680066-nuc-approves-13-courses-nigerian-universities |

Countries: `README.md` and `Agent_Deliverables.md` name no launch countries (Plix is global, the seed campus is OAU), so only Nigeria was researched.

## How it was cleaned

- Misprints fixed (Micribiology, Architechture, Busuness Administration and dozens more).
- Naming variants merged under one title, kept as search aliases: Accountancy to Accounting, Nursing Science to Nursing, Human Anatomy to Anatomy, Education Biology and Biology Education to Biology Education, and so on.
- The 48 original titles and their stickers are unchanged, so Popular and existing picks still match.

## Gaps and things to know

- **JAMB copies are not from jamb.gov.ng.** The official brochure is IBASS (https://ibass.jamb.gov.ng), a JavaScript app that doesn't serve files, so the PDFs are third-party copies. The upload path is dated 2024/04 even though the page calls it 2026/27, so a very recent JAMB addition could be missing.
- **The circular came through a news report**, not the NUC document.
- **CCMAS reading was partial.** Degree-name lines parsed well for Administration, Agriculture, Architecture, Arts, Communication, Computing, Education, Engineering and Sciences. Environmental Sciences and Allied Health needed their contents pages. Law, Pharmacy and Veterinary Medicine yielded no title lines, so their programmes come from the NUC list.
- **Dropped, not guessed:** four source entries too garbled to title, namely "Physics/Astrology", "Technology Chemistry", "Estate Management and Toxicology" and "Education/Technology/Introductoary Education". "B.Sc. Social Standards" in the Social Sciences CCMAS was also left out as a likely misprint.
- **Kept as printed:** "Crop, Soil and Environmental" (cut short in the JAMB index) and "Mathematics and Education Technology".
- **Degrees only.** Polytechnic (ND/HND) and College of Education (NCE) programmes are not in this list. A student on one of those can still add their course from the no-results state.
- **Short forms are assumed**, not sourced: CS, CSC, MBBS, Mass Comm and the like are search helpers written by hand from common student and departmental shorthand. They never appear as titles.
- **Stickers are family matches by keyword rule**, spot-checked rather than checked one by one, so a few may be loose fits. Anything without a clear family falls back to the plain book (`philosophy`).
- **One national list.** S02 comes before the university step (S04), so it can't be per-university.

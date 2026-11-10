# font-cash · Free font options (2026-11-09)

**Open:** http://localhost:10012/f/06_Mobile_App/Prototypes/versions/font-cash/index.html

One white specimen, cut down at Mikky's request ("just show me the font, I just need something neat"). The framed real screens and the Plix Sans switch were dropped. Nothing in the app changes until he picks.

| | Font | Licence | Source | Coverage (fontTools cmap) |
|---|---|---|---|---|
| A, top pick | SN Pro | OFL 1.1 | https://fonts.google.com/specimen/SN+Pro | All pass, ₦, tnum, mark + mkmk |
| B | TikTok Sans | OFL 1.1 | https://fonts.google.com/specimen/TikTok+Sans | All but ʼ (U+02BC), which falls back; ₦, tnum, mark + mkmk |
| C | Montserrat | OFL 1.1 | https://fonts.google.com/specimen/Montserrat | All pass, ₦, tnum, mark + mkmk |

- Files: `fonts/*.woff2`, one variable file per family (wght 400-800), from the Google Fonts CSS API with a `text=` subset of Latin, Latin Extended, the Yoruba/Igbo/Hausa letters and combining marks. These are preview subsets; the app build needs the full files.
- Licence read from each family's `OFL.txt` and `METADATA.pb` in google/fonts; specimen pages return 200.
- Marks: ẹ́ ọ̀ rendered at 96 px against a base-centre line. All three match their precomposed é ò placement. The same test shows Plix Sans's combining marks small and detached.
- Screened out: Elms Sans (full coverage, but wide word gaps at display size), Google Sans Flex (no ₦, detached accent on ṣ́), Inter Tight (Inter was rejected), Onest (no ₦, and it's the base of Plix Sans). Over 80 Google families were measured; most lack ɓ ɗ ƙ ƴ.
- Not verified: closeness to the Cash App type. His "Savings" and "All set!" images aren't in the project (one search), so the choice is on neatness and on general knowledge of the genre, not a side-by-side.
- SN Pro is new to Google Fonts (added 2025-12-03).
- Checked at 1280 and 390: all three faces report loaded and are the computed family, white background, no overflow, 0 console errors, lint clean. The final white version with Montserrat was checked by measurement only: the three screenshots allowed were used on the mark test and the earlier dark render.
- Pick buttons were tested with `fetch` stubbed, so no test picks reached Mikky's feed. The payloads match the brief; a real POST hasn't been sent.

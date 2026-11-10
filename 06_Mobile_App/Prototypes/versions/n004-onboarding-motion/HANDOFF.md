# n004 · Onboarding step-to-step motion (3 versions)

**Delivered:** `index.html`. Open it at http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n004-onboarding-motion/index.html

- A 402 × 874 phone running S02 → S03 → S04 with working chips, rows, Continue, Back and Skip. The content is cloned from the real screen pages, which load in hidden frames (`?proto=1`).
- An A / B / C switcher, Slow-mo ×4, Dark, a Reduced motion preview, and **Play the flow**, which plays S02 → S04 and back.
- **A · Hold the frame:** the chrome stays put and the content relays, with the title leading and staggered followers.
- **B · Deal the card:** the next step rises as a card while the old one sinks to 93 % and dims.
- **C · Rewrite the question:** shared title words hold, the other words blur across, and the slots cross-fade with a blur. **PM pick: C.** A is the fallback.
- All three versions: Back reverses the motion, Back mid-way reverses from the current point, a second Continue in the first 60 % is ignored, and Reduced motion gives a 150 ms cross-fade.

**Untouched:** `proto.js`, `wire.js`, the screens and `_shared`. Nothing goes into the prototype until Mikky picks a version.

**Next agent:**
1. Port the picked version into `proto.js` `task()`/`push` for the onboarding layer only. It needs a content-only transition: the qbar and footer stay put, which the current whole-page slide can't do.
2. Log its timings as DS motion tokens in `shared/TOKEN-REQUESTS.md`. The timings are in each version's `tm` line in `index.html`.

**Open:**
- S04's Continue stays disabled because the search isn't wired here, so S04 is the end of the demo.
- On budget Android, C's blur should drop to plain fades (`ImageFiltered` cost). This isn't tested on a device.
- The n002 S02 redesign changes S02's top bar. These transitions don't depend on it.

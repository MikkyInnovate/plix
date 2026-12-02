# Points test mode (live project vektibfoiwpbsqbjifjm)

Switched ON 2026-12-01 at Mikky's request ("let all work to test"): a published note earns its point after **1** other opener, with **no 7-day wait** for auto-live notes.

- `points_rules_TEST.sql`: what is live now (svc_try_award + svc_award_sweep with 1 opener / 0 days).
- `points_rules_ORIGINAL.sql`: the real rule (5 openers, 7 days), exported from live before the switch.

**Switch back (do this before real students arrive):**
`cd /private/tmp && ~/.local/bin/supabase db query --remote=vektibfoiwpbsqbjifjm --yes -f /Users/Shared/Projects/plix-app/07_Development/supabase/test-mode/points_rules_ORIGINAL.sql`
Points already awarded in test mode stay in the ledger (append-only); remove test points separately if needed.

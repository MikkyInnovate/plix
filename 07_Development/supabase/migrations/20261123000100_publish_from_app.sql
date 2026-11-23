-- =============================================================================
-- Plix · 2026-11-23 · Publishing from the app (upload_url + publish_resource on R2).
--
-- The catalogue that shipped (20261115000100, catalogue_courses) is organised by
-- institution → department → course, not by `subjects`. The app has no subject
-- IDs to send, and the live project already allows a null subject_id on
-- resources (seeded library rows have none). This brings the repo in line.
-- FR-PUB-03's "subject" is carried by the course code until subjects are mapped.
-- =============================================================================

alter table public.resources alter column subject_id drop not null;

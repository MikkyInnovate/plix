-- =============================================================================
-- Plix · migration 0100 · core: extensions, enums, helpers, catalogue,
-- profiles (the Tag), admin roles, installs.
--
-- Every rule cites its source. PRD = 02_PRD/Product_Requirements.md v0.6,
-- AC = 02_PRD/Acceptance_Criteria.md v0.6, FS = Feature_Specifications.md,
-- ARCH = 05_Design_System/App_Architecture.md, TF = 07_Development/Technical_Feasibility.md.
-- "ASSUMED" marks a choice the docs don't make. "OPEN Qn" points at the open
-- questions in 07_Development/Technical_Setup.md §9.
--
-- NOT RUN: written by hand on 2026-11-06; no Postgres or Supabase CLI on this
-- machine. First task after install: `supabase db reset` (see supabase/README.md).
-- =============================================================================

-- Extensions. On Supabase these live in the `extensions` schema.
create extension if not exists citext   with schema extensions;  -- case-insensitive handles (AC-ONB-07)
create extension if not exists pg_trgm  with schema extensions;  -- near-duplicate titles (FR-PUB-07), handle suggestions

-- Internal helpers and server-only functions are never callable by clients.
-- Postgres grants EXECUTE to PUBLIC by default; switch that off for this schema
-- (TF §8: "policies do not undo default grants").
alter default privileges in schema public revoke execute on functions from public;
alter default privileges in schema public revoke all on tables from anon, authenticated;

-- -----------------------------------------------------------------------------
-- Enums
-- -----------------------------------------------------------------------------
create type public.trust_level as enum ('new', 'trusted', 'suspended');         -- PRD §10 profiles.trust, §3 roles
create type public.resource_type as enum (                                       -- FR-PUB-02
  'past_questions', 'lecture_notes', 'study_materials', 'textbook', 'other');
-- PRD §10 lists in_review / live / hidden / removed / private.
-- 'needs_fix' comes from FR-PUB-08 ("One fix needed…") and FS S60 ("Needs a fix").
-- §10 omits it: OPEN Q1.
create type public.resource_status as enum (
  'in_review', 'live', 'hidden', 'removed', 'private', 'needs_fix');
create type public.licence_kind as enum ('open_licence', 'public_domain', 'own_work'); -- FR-PUB-04
create type public.doc_source as enum ('scan', 'import');                        -- PRD §10 documents.source
create type public.report_target as enum ('resource', 'sender');                 -- PRD §10 reports.target (v0.6)
create type public.report_reason as enum (                                       -- FR-MOD-02
  'sold_or_copyright', 'personal_info', 'wrong_details', 'unreadable',
  'inappropriate', 'spam_or_duplicate', 'other');
create type public.report_status as enum ('open', 'upheld', 'dismissed');        -- PRD §10
create type public.send_kind as enum ('doc_copy', 'resource_ref');               -- PRD §10 sends.kind, FR-SND-02/03
create type public.send_status as enum ('request', 'delivered', 'saved', 'declined', 'unsent'); -- PRD §10
create type public.contact_state as enum ('accepted', 'blocked');                -- PRD §10 contacts
create type public.who_can_send as enum ('anyone', 'accepted', 'none');          -- FR-SND-07
create type public.ledger_reason as enum (                                       -- FR-LDB-03
  'qualified',            -- +1: FR-LDB-02
  'admin_restore',        -- +1: ASSUMED, an admin undoing a mistaken removal
  'moderation_removed',   -- −1: FR-LDB-03 admin removal
  'report_upheld',        -- −1: FR-MOD-06, AC-MOD-06
  'takedown',             -- −1: FR-LDB-03; only when a takedown is UPHELD (Decision_Log 2026-11-06, takedown)
  'admin_reversal');      -- −1: A03 [Reverse point] (FS A03)
create type public.moment_kind as enum ('status', 'helped', 'top10', 'icon');    -- PRD §10 moments
create type public.earned_icon as enum (                                         -- FR-PRF-06 "Ship Six"
  'peek', 'blep', 'wink', 'dog_ear', 'chill', 'aww');
create type public.push_kind as enum (                                           -- FR-NOT-02 (the only six)
  'send_received', 'send_request', 'status_change', 'helped', 'top10', 'icon_earned');
-- Takedown lifecycle (Decision_Log 2026-11-06, "Takedown (dev Q-b)", PM, reversible):
-- open → hidden (a valid request: resource hidden within 48 h, FR-MOD-05, point paused)
--      → upheld (resource removed, point reversed in the ledger, FR-LDB-03)
--      | dismissed (resource restored with its point).
-- rejected = not a valid request, nothing was hidden. Value names ASSUMED (§10 only has "status").
create type public.takedown_status as enum ('open', 'hidden', 'upheld', 'dismissed', 'rejected');
create type public.institution_request_status as enum ('open', 'added', 'merged'); -- PRD §10
create type public.admin_role as enum ('admin');                                 -- PRD §3 "Admin: the Plix team". ASSUMED: one role

-- -----------------------------------------------------------------------------
-- Generic helpers
-- -----------------------------------------------------------------------------
create or replace function public.tg_set_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- Course code normalisation. FS "Key interaction specs": strip spaces and
-- hyphens, upper case. AC-EXP-02: "mth101" = "MTH 101" = "mth-101".
create or replace function public.normalise_course_code(p text)
returns text language sql immutable parallel safe set search_path = '' as $$
  select nullif(upper(regexp_replace(coalesce(p, ''), '[\s\-]', '', 'g')), '')
$$;
grant execute on function public.normalise_course_code(text) to anon, authenticated, service_role;

-- -----------------------------------------------------------------------------
-- Catalogue: subjects and institutions (PRD §10; FR-ONB-02/04; FR-MOD-04 A04)
-- -----------------------------------------------------------------------------
create table public.subjects (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (char_length(name) between 2 and 80),
  parent_id   uuid references public.subjects(id) on delete restrict,  -- PRD §10 "field → subject"
  created_at  timestamptz not null default now(),
  unique (parent_id, name)
);
comment on table public.subjects is 'Catalogue. Public read (guests pick subjects in S02, FR-ONB-01/02). Admin write only (A04, FR-MOD-04).';

create table public.institutions (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (char_length(name) between 2 and 160),
  short_name  text check (char_length(short_name) <= 24),
  country     text check (country ~ '^[A-Z]{2}$'),   -- ISO 3166-1 alpha-2. ASSUMED format
  verified    boolean not null default false,
  created_at  timestamptz not null default now()
);
comment on table public.institutions is 'Catalogue. Global, optional tag (PRD §8, C1). Public read, admin write (A04).';
create index institutions_name_trgm on public.institutions using gin (name extensions.gin_trgm_ops);

-- -----------------------------------------------------------------------------
-- Profiles: the Tag (handle + emoji + colour). FR-ONB-07, FR-PRF-01..03.
-- AC-PRF-03: NO real name, NO email, NO photo column. Ever. Google account
-- name and photo are never copied here.
-- id = auth.users.id at creation. Deliberately no FK to auth.users: when a
-- member deletes their account and keeps public resources as "Deleted user"
-- (FR-ONB-09), the profile row stays as a tombstone (deleted_at set, Tag
-- fields cleared) after the auth user is gone.
-- -----------------------------------------------------------------------------
create table public.profiles (
  id              uuid primary key,
  -- ASSUMED charset: ASCII letters, digits, underscore. Length 3–24
  -- (24 = PM default, Decision_Log 2026-11-05; 3 is ASSUMED). OPEN Q7 on diacritics.
  handle          extensions.citext unique
                    check (handle is null or handle::text ~ '^[A-Za-z0-9_]{3,24}$'),
  emoji           text check (emoji is null or char_length(emoji) between 1 and 16), -- curated set is enforced in the app (FR-ONB-07)
  avatar_colour   text check (avatar_colour is null or avatar_colour in (             -- the 10 Tag colours, tokens.json primitive.color.tag
                    'butter','apricot','coral','aqua','sky','iris','sand','teal','night','cocoa')),
  university_id   uuid references public.institutions(id) on delete set null,     -- FR-PRF-01 "optional university"
  subjects        uuid[] not null default '{}',                                     -- PRD §10 profiles.subjects[]
  trust           public.trust_level not null default 'new',                        -- §3, FR-MOD-01, FR-MOD-06
  approved_count  integer not null default 0 check (approved_count >= 0),           -- PRD §10; FR-MOD-01 "first 3 reviewed"
  upheld_count    integer not null default 0 check (upheld_count >= 0),             -- ASSUMED column for FR-MOD-06 "3 upheld reports suspend"
  send_paused     boolean not null default false,                                   -- FR-SND-07 Uphold pauses sending (PRD §10 v0.6)
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  deleted_at      timestamptz,                                                      -- FR-ONB-09 tombstone
  constraint profile_live_has_tag check (
    deleted_at is not null or (handle is not null and emoji is not null and avatar_colour is not null)) -- AC-ONB-07 "every profile has an emoji and a colour"
);
create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.tg_set_updated_at();

alter table public.profiles enable row level security;

-- Owner reads their own full row (S60, S62). Others read only through
-- public.public_profiles (display fields only), defined below.
create policy profiles_select_own on public.profiles
  for select to authenticated using (id = (select auth.uid()));
-- S06 Tag creation: a member inserts exactly their own row (FR-ONB-07).
create policy profiles_insert_own on public.profiles
  for insert to authenticated with check (id = (select auth.uid()) and deleted_at is null);
-- S06 edit mode / S62: owner edits their Tag. Column grants (migration 0700)
-- stop clients touching trust, approved_count, upheld_count, send_paused.
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = (select auth.uid()) and deleted_at is null)
  with check (id = (select auth.uid()) and deleted_at is null);
-- No delete policy: deletion goes through the delete_account Edge Function (FR-ONB-09).

-- -----------------------------------------------------------------------------
-- Admin roles (PRD §3 Admin; FR-MOD-04; AC-SEC-02 "non-admins can't call
-- admin endpoints"). ASSUMED: a table, not a JWT claim, so grants are
-- auditable and revocable without re-issuing tokens. Written only with the
-- service role / SQL editor.
-- -----------------------------------------------------------------------------
create table public.admin_roles (
  profile_id  uuid primary key references public.profiles(id) on delete cascade,
  role        public.admin_role not null default 'admin',
  granted_by  uuid references public.profiles(id),
  granted_at  timestamptz not null default now()
);
alter table public.admin_roles enable row level security;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.admin_roles a where a.profile_id = (select auth.uid()))
$$;
comment on function public.is_admin() is 'True when the caller holds an admin role. Used by RLS and the S60 "Review" row (FS Navigation "Admin"). UI hiding is never the control (PRD §6 Security).';
grant execute on function public.is_admin() to authenticated, service_role;

create policy admin_roles_select_admin on public.admin_roles
  for select to authenticated using ((select public.is_admin()));

-- Now that is_admin() exists: admins read every profile (A01–A03 need trust and counts).
create policy profiles_select_admin on public.profiles
  for select to authenticated using ((select public.is_admin()));

-- Catalogue RLS
alter table public.subjects enable row level security;
alter table public.institutions enable row level security;
create policy subjects_read_all on public.subjects for select to anon, authenticated using (true);
create policy subjects_admin_write on public.subjects for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));
create policy institutions_read_all on public.institutions for select to anon, authenticated using (true);
create policy institutions_admin_write on public.institutions for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

-- -----------------------------------------------------------------------------
-- "Not listed" university queue (FR-ONB-04, PRD §10 v0.6, AC-ONB-04b: "with
-- no name or email attached"). Guests can add to it, so anon may insert.
-- -----------------------------------------------------------------------------
create table public.institution_requests (
  id              uuid primary key default gen_random_uuid(),
  typed_name      text not null check (char_length(typed_name) between 2 and 160),
  install_id      uuid,                                 -- PRD §10 install_id?
  profile_id      uuid references public.profiles(id) on delete set null, -- PRD §10 profile_id?
  status          public.institution_request_status not null default 'open',
  resolved_to     uuid references public.institutions(id),  -- ASSUMED: which institution it was added as / merged into
  created_at      timestamptz not null default now()
);
alter table public.institution_requests enable row level security;
create policy inst_req_insert_any on public.institution_requests
  for insert to anon, authenticated
  with check (status = 'open' and resolved_to is null
              and (profile_id is null or profile_id = (select auth.uid())));
create policy inst_req_admin on public.institution_requests
  for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));

-- -----------------------------------------------------------------------------
-- Installs: the anonymous install ID (PRD §6 Privacy "guests are tracked only
-- by an anonymous install ID"; FR-LDB-04 distinct openers per install).
-- Written only by Edge Functions (record_open). Clients never read it.
-- onboarding_answers is in PRD §10, but FR-ONB-05 says answers are stored on
-- the device: OPEN Q2. Nullable and unused by the MVP client until decided.
-- -----------------------------------------------------------------------------
create table public.installs (
  install_id          uuid primary key,
  first_seen          timestamptz not null default now(),
  last_seen           timestamptz not null default now(),
  profile_id          uuid references public.profiles(id) on delete set null, -- ASSUMED: linked on sign-in, for opener de-duplication
  onboarding_answers  jsonb,
  farm_suspect        boolean not null default false,   -- FR-LDB-04, set by svc_flag_farm_install
  farm_checked_at     timestamptz
);
alter table public.installs enable row level security;
create policy installs_admin_read on public.installs
  for select to authenticated using ((select public.is_admin()));   -- A03 opener mix (FS A03)

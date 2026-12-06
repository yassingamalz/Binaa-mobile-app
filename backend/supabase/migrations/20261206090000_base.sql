-- BK-036 · Base: schemas, extensions, enum types.
-- Source: docs/11-database-model.md §11.1, docs/18-specialist-review.md §2.2 (option A), D48.
-- Supabase objects (auth, storage) are NOT created here. Local runs load
-- tests/stubs/supabase_stubs.sql first.

create schema if not exists private;      -- helper functions and internal tables; not exposed by the Data API
revoke all on schema private from public;
grant usage on schema private to authenticated;   -- RLS policies run as the caller and call private helpers

create schema if not exists extensions;   -- Supabase installs extensions here
create extension if not exists citext   with schema extensions;
create extension if not exists pgcrypto with schema extensions;   -- crypt()/gen_salt() for the PIN hash (D42)

create type public.app_role          as enum ('admin', 'specialist', 'guardian');
create type public.result_source     as enum ('game', 'specialist_observation', 'parent_report');
create type public.play_context      as enum ('home', 'center_session');
-- docs/18 §2.1/§2.2 option A. Only 'published' is assignable (D48).
create type public.review_status     as enum ('draft', 'in_review', 'changes_requested', 'approved', 'published', 'retired');
create type public.assignment_place  as enum ('center', 'home', 'both');
create type public.assignment_status as enum ('active', 'paused', 'ended', 'replaced');

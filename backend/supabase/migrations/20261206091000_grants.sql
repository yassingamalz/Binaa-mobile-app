-- BK-036 · RLS on every table, explicit API grants (docs/11 §12.5).
-- Supabase grants broad table privileges to anon/authenticated by default [Unverified];
-- this migration states them explicitly so plain Postgres and Supabase behave the same.
-- Every later migration that adds a table must enable RLS and repeat the grants;
-- the structural test tests/sql/01_structure.sql fails otherwise.

do $$
declare t record;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t.tablename);
  end loop;
end $$;
alter table private.staff_pins enable row level security;   -- no policies: unreadable through any API role

-- Schemas
grant usage on schema public to anon, authenticated, service_role;
revoke all on schema private from anon;

-- Tables: no anonymous access at all; no delete for API users.
revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon;
grant select on all tables in schema public to authenticated;
grant insert, update on
  public.centers, public.center_settings, public.profiles, public.memberships, public.invitations,
  public.children, public.child_admin_notes, public.guardian_links, public.case_assignments,
  public.child_comfort_settings, public.child_accommodations, public.free_practice_settings,
  public.child_avatars, public.consent_texts, public.consent_records,
  public.developmental_profile_entries, public.assessment_records, public.observations,
  public.staff_suggestions, public.review_marks, public.plans, public.goals, public.assignments,
  public.devices, public.parent_reports, public.releases,
  public.deletion_requests, public.export_requests
  to authenticated;
-- consent_records is append-only: insert yes, update no.
revoke update on public.consent_records from authenticated;
-- staff_suggestions are system-written: specialists may only update (dismiss).
revoke insert on public.staff_suggestions from authenticated;
-- No insert or update for: audit_log, result_events, play_sessions, trial_facts, skill_summaries,
-- assignment_history, plan_versions, content tables, rewards, child_progress (functions, triggers,
-- service role only).

-- The server-side role used by Edge Functions and CI (bypasses RLS on Supabase).
grant all on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to service_role;

-- Functions: nothing callable by anon. Helpers usable by policies; RPCs by authenticated.
revoke all on all functions in schema public from public, anon;
revoke all on all functions in schema private from public, anon;
grant execute on all functions in schema private to authenticated;
revoke execute on function private.write_audit(uuid, text, text, text, uuid, jsonb, text, text) from authenticated;
revoke execute on function private.pin_center(uuid) from authenticated;
grant execute on function
  public.ingest_events(uuid, jsonb, integer),
  public.guardian_completion(uuid, date, date),
  public.admin_read_child_clinical(uuid, text, text),
  public.set_staff_pin(text, uuid),
  public.verify_staff_pin(text, uuid),
  public.review_activity(text, integer, public.review_status, text, jsonb, text),
  public.save_plan_change(uuid, integer, text),
  public.log_profile_access(uuid)
  to authenticated;
grant execute on all functions in schema public to service_role;

-- Future objects created by this role: no default access for anon.
alter default privileges in schema public revoke all on tables from anon;
alter default privileges in schema public revoke execute on functions from public, anon;

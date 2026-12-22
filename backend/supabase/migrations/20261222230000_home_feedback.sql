-- BK-136 · "How it went": the parent's ready answers after a home activity (decision D82,
-- 2026-12-22; docs/08 FR-PA-12; docs/11 §7, §12.3).
--
--   * Fixed answers only, no free text (data minimisation). Optional. Never a measurement:
--     nothing here feeds skill_summaries, goal criteria or suggestions.
--   * One row per guardian, assignment and day; the parent can change or take back the
--     answers on the same day. Taking all of them back removes the row.
--   * Written only by public.guardian_home_feedback. API roles hold no write grant on the
--     table, so there is no insert, update or delete policy.
--   * Read by the assigned specialists and by the guardian who answered. Admins read it only
--     through public.admin_read_child_clinical (purpose and audit, D32).
--   * Kept, exported and deleted like public.parent_reports: with the child's record
--     (docs/11 §17), in public.admin_export_child_data.

create table public.home_feedback (
  id                  uuid primary key default gen_random_uuid(),
  center_id           uuid not null,
  child_id            uuid not null,
  assignment_id       uuid not null,
  answers             text[] not null
                      check (cardinality(answers) between 1 and 5
                             and answers <@ array['liked','tired','too_easy','too_difficult','needed_help']::text[]
                             and not (answers @> array['too_easy','too_difficult']::text[])),
  for_date            date not null,
  reported_by         uuid not null references public.profiles (id),
  device_time         timestamptz not null,
  server_received_at  timestamptz not null default now(),
  unique (assignment_id, for_date, reported_by),
  foreign key (center_id, child_id) references public.children (center_id, id),
  foreign key (center_id, assignment_id) references public.assignments (center_id, id)
);
comment on table public.home_feedback is
  'Ready answers of the parent after a home activity (D82). Said by the family, not a measurement.';
create index home_feedback_child on public.home_feedback (child_id, for_date desc);

create trigger home_feedback_child_check before insert or update on public.home_feedback
  for each row execute function private.check_child_consistency();

alter table public.home_feedback enable row level security;
create policy read_home_feedback on public.home_feedback
  for select to authenticated
  using (private.is_assigned_specialist(child_id)
         or (reported_by = (select auth.uid()) and private.is_linked_guardian(child_id)));

revoke all on public.home_feedback from anon, authenticated;
grant select on public.home_feedback to authenticated;
grant all on public.home_feedback to service_role;

------------------------------------------------------------------------------
-- The only write. Replaces the caller's answers of that day; an empty list takes them back.
-- Same rules as parent_reports: linked child, active consent, home assignment.
-- The day is the phone's local date, so one day around the server's UTC date is accepted;
-- older answers can no longer be changed.
------------------------------------------------------------------------------
create function public.guardian_home_feedback(p_child uuid, p_assignment uuid, p_answers text[], p_day date,
                                              p_device_time timestamptz default now())
returns text
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid    uuid := (select auth.uid());
  v_center uuid;
  v_today  date := (now() at time zone 'UTC')::date;
  v_answers text[];
begin
  if v_uid is null or not private.is_linked_guardian(p_child) or not private.has_active_consent(p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  select a.center_id into v_center from public.assignments a
   where a.id = p_assignment and a.child_id = p_child and a.place in ('home', 'both');
  if v_center is null then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_day is null or p_day not between v_today - 1 and v_today + 1 then
    raise exception 'answers can be given and changed on the same day only' using errcode = '22023';
  end if;

  select coalesce(array_agg(distinct x order by x), '{}') into v_answers from unnest(p_answers) x;
  if cardinality(v_answers) = 0 then
    delete from public.home_feedback f
     where f.assignment_id = p_assignment and f.for_date = p_day and f.reported_by = v_uid;
    return 'cleared';
  end if;
  insert into public.home_feedback (center_id, child_id, assignment_id, answers, for_date, reported_by, device_time)
  values (v_center, p_child, p_assignment, v_answers, p_day, v_uid, coalesce(p_device_time, now()))
  on conflict (assignment_id, for_date, reported_by)
  do update set answers = excluded.answers, device_time = excluded.device_time, server_received_at = now();
  return 'saved';
end $$;

revoke all on function public.guardian_home_feedback(uuid, uuid, text[], date, timestamptz) from public, anon;
grant execute on function public.guardian_home_feedback(uuid, uuid, text[], date, timestamptz) to authenticated, service_role;

------------------------------------------------------------------------------
-- Three existing reads get the new data. Each keeps its present definition (also when another
-- migration changed it) and gains one key in front of a known one; the migration stops when
-- the known key is not found exactly once.
------------------------------------------------------------------------------
create function private.add_json_key(p_function regprocedure, p_before text, p_added text) returns void
language plpgsql set search_path = '' as $$
declare v_def text := pg_catalog.pg_get_functiondef(p_function);
begin
  if (length(v_def) - length(replace(v_def, p_before, ''))) / length(p_before) <> 1 then
    raise exception 'key % not found exactly once in %', p_before, p_function;
  end if;
  execute replace(v_def, p_before, p_added || p_before);
end $$;

-- P01, P02: the caller's own answers of the period.
select private.add_json_key('public.guardian_overview(uuid, date, date)', $k$'releases', ($k$, $k$'feedback', (
      select coalesce(jsonb_agg(jsonb_build_object('assignmentId', f.assignment_id, 'day', f.for_date,
                                                   'answers', to_jsonb(f.answers))
                                order by f.for_date, f.assignment_id), '[]'::jsonb)
      from public.home_feedback f
      where f.child_id = p_child and f.reported_by = (select auth.uid())
        and f.for_date between p_from and p_to),
    $k$);

-- D32: the admin's audited read.
select private.add_json_key('public.admin_read_child_clinical(uuid, text, text)', $k$'parentReports', $k$,
  $k$'homeFeedback', (select coalesce(jsonb_agg(to_jsonb(f) order by f.for_date), '[]') from public.home_feedback f where f.child_id = p_child),
    $k$);

-- NFR-PRIV-07: export of everything stored about one child.
select private.add_json_key('public.admin_export_child_data(uuid)', $k$'parentReports', $k$,
  $k$'homeFeedback', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                     from public.home_feedback x where x.child_id = p_child),
    $k$);

drop function private.add_json_key(regprocedure, text, text);

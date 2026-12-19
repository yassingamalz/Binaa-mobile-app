-- BK-071 · Results aggregation per skill (docs/08 FR-RA-02 – FR-RA-06, FR-RA-08 MVP part, FR-RA-10,
-- FR-RA-11, FR-PL-05; docs/11 §6.7, §7, §12.4; D19, D23, D26, D27).
--
-- 1. private.refresh_skill_summaries: fills public.skill_summaries per child and device-local day
--    from result_events / trial_facts (source game) and parent_reports (source parent_report).
--    Triggers keep it current on every accepted event and every parent report.
-- 2. public.v_child_evidence: security-invoker union of the three sources (RLS of each table
--    applies, so a guardian gets no rows).
-- 3. public.child_skill_results: per skill (primary and secondary apart), context, source and
--    free-practice flag over a period, for an ASSIGNED specialist only (FR-RA-11). Independent and
--    assisted are separate columns, never merged (FR-RA-05); no cross-skill total exists (FR-RA-04).
-- 4. public.goal_criteria_status / public.refresh_goal_criteria: criteria met -> "ready for review"
--    (FR-PL-05) using only the specialist's criteria; never closes a goal or changes a level.
-- 5. public.guardian_overview: the parent area's one read (D26 option C): home assignments with
--    parent guidance, done / not done per day (game and parent report kept apart) and released,
--    not revoked items. No accuracy, hints, times, trial data or free practice (FR-PA-08).

------------------------------------------------------------------------------
-- 1. Skill summaries
------------------------------------------------------------------------------

-- Device-local date of a device timestamp (same rule as guardian_completion).
create function private.local_day(p_ts timestamptz, p_offset_min smallint) returns date
language sql immutable set search_path = '' as $$
  select ((p_ts at time zone 'UTC') + make_interval(mins => coalesce(p_offset_min, 0)))::date;
$$;

-- A correct trial counts as independent only when the engine says so, or (older payloads)
-- when no hint and no adult help was used. Everything else correct is assisted (FR-RA-05).
create function private.trial_is_independent(p_independent boolean, p_assisted boolean,
                                             p_adult boolean, p_hints smallint) returns boolean
language sql immutable set search_path = '' as $$
  select coalesce(p_independent,
                  not (coalesce(p_assisted, false) or coalesce(p_adult, false) or coalesce(p_hints, 0) > 0))
         and not coalesce(p_adult, false);
$$;

create function private.refresh_skill_summaries(p_child uuid, p_day date) returns void
language plpgsql volatile security definer set search_path = '' as $$
begin
  if p_child is null or p_day is null then return; end if;

  delete from public.skill_summaries s where s.child_id = p_child and s.day = p_day;

  -- Game data: one row per skill and role; the primary and every secondary skill of the event.
  insert into public.skill_summaries (center_id, child_id, skill_id, skill_role, day, context, source,
      is_free_practice, trials, correct_independent, correct_assisted, incorrect, timed_out, modelled,
      hints, median_response_ms, activities_completed, activities_stopped_early, refreshed_at)
  select e.center_id, e.child_id, k.skill_id, k.skill_role, p_day, e.context, 'game', e.is_free_practice,
         count(*) filter (where e.event_type = 'trial_result')::int,
         count(*) filter (where t.outcome = 'correct'
                            and private.trial_is_independent(t.independent, t.assisted, t.adult_assisted, t.hints_used))::int,
         count(*) filter (where t.outcome = 'correct'
                            and not private.trial_is_independent(t.independent, t.assisted, t.adult_assisted, t.hints_used))::int,
         count(*) filter (where t.outcome = 'incorrect')::int,
         count(*) filter (where t.outcome = 'timed_out')::int,
         count(*) filter (where t.outcome = 'modelled')::int,
         coalesce(sum(t.hints_used), 0)::int,
         (percentile_cont(0.5) within group (order by coalesce(t.response_ms_final, t.response_ms_first)))::int,
         count(*) filter (where e.event_type = 'activity_ended' and (e.payload->>'completed')::boolean)::int,
         count(*) filter (where e.event_type = 'activity_ended' and not (e.payload->>'completed')::boolean)::int,
         now()
  from public.result_events e
  left join public.trial_facts t on t.event_id = e.event_id
  cross join lateral (
    select e.primary_skill_id as skill_id, 'primary'::text as skill_role
    union all
    select x, 'secondary' from unnest(e.secondary_skill_ids) x where x <> e.primary_skill_id
  ) k
  where e.child_id = p_child
    and e.device_time between (p_day - 2)::timestamptz and (p_day + 3)::timestamptz
    and private.local_day(e.device_time, e.device_tz_offset_min) = p_day
    and e.event_type in ('trial_result', 'activity_ended')
  group by e.center_id, e.child_id, k.skill_id, k.skill_role, e.context, e.is_free_practice;

  -- Parent reports (FR-AS-09): their own source, never added to game figures (FR-RA-06).
  -- "done" counts as a completed activity; "not done" is kept in parent_reports only.
  insert into public.skill_summaries (center_id, child_id, skill_id, skill_role, day, context, source,
      is_free_practice, activities_completed, refreshed_at)
  select p.center_id, p.child_id, coalesce(a.skill_id, g.skill_id), 'primary', p_day, 'home', 'parent_report',
         false, count(*) filter (where p.outcome = 'done')::int, now()
  from public.parent_reports p
  join public.assignments a on a.id = p.assignment_id
  left join public.goals g on g.id = a.goal_id
  where p.child_id = p_child and p.reported_for_date = p_day
    and coalesce(a.skill_id, g.skill_id) is not null
  group by p.center_id, p.child_id, coalesce(a.skill_id, g.skill_id);
end $$;

create function private.result_events_summaries() returns trigger
language plpgsql security definer set search_path = '' as $$
declare r record;
begin
  for r in select distinct n.child_id, private.local_day(n.device_time, n.device_tz_offset_min) as d
           from new_rows n where n.event_type in ('trial_result', 'activity_ended') loop
    perform private.refresh_skill_summaries(r.child_id, r.d);
  end loop;
  return null;
end $$;
-- After trial_facts (row trigger) so the typed copy exists.
create trigger result_events_summaries after insert on public.result_events
  referencing new table as new_rows
  for each statement execute function private.result_events_summaries();

create function private.parent_reports_summaries() returns trigger
language plpgsql security definer set search_path = '' as $$
declare r record;
begin
  for r in select distinct n.child_id, n.reported_for_date as d from new_rows n loop
    perform private.refresh_skill_summaries(r.child_id, r.d);
  end loop;
  return null;
end $$;
create trigger parent_reports_summaries after insert on public.parent_reports
  referencing new table as new_rows
  for each statement execute function private.parent_reports_summaries();

-- Results already stored before this migration.
do $$
declare r record;
begin
  for r in select distinct child_id, private.local_day(device_time, device_tz_offset_min) as d
           from public.result_events
           union
           select distinct child_id, reported_for_date from public.parent_reports loop
    perform private.refresh_skill_summaries(r.child_id, r.d);
  end loop;
end $$;

------------------------------------------------------------------------------
-- 2. Evidence view (docs/11 §7): RLS of the underlying tables applies.
------------------------------------------------------------------------------
create view public.v_child_evidence with (security_invoker = true) as
  select t.center_id, t.child_id, t.primary_skill_id as skill_id, 'game'::public.result_source as source,
         t.context::text as context, t.is_free_practice, t.device_time as occurred_at, t.event_id as ref_id
  from public.trial_facts t
  union all
  select o.center_id, o.child_id, o.skill_id, o.source, o.context, false,
         o.observed_on::timestamptz, o.id
  from public.observations o where o.removed_at is null
  union all
  select p.center_id, p.child_id, coalesce(a.skill_id, g.skill_id), p.source, p.context::text, false,
         p.device_time, p.id
  from public.parent_reports p
  join public.assignments a on a.id = p.assignment_id
  left join public.goals g on g.id = a.goal_id;

revoke all on public.v_child_evidence from public, anon, authenticated;
grant select on public.v_child_evidence to authenticated, service_role;

------------------------------------------------------------------------------
-- 3. Per-skill results for the assigned specialist (W07, FR-MON-02)
------------------------------------------------------------------------------
create function public.child_skill_results(p_child uuid, p_from date, p_to date, p_context text default null)
returns table (skill_id text, skill_role text, context public.play_context, source public.result_source,
               is_free_practice boolean, days_practised integer, trials integer,
               correct_independent integer, correct_assisted integer, incorrect integer,
               timed_out integer, modelled integer, hints integer,
               independent_pct integer, assisted_pct integer, typical_response_ms integer,
               activities_completed integer, activities_stopped_early integer)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not private.is_assigned_specialist(p_child) then
    raise exception 'not allowed' using errcode = '42501';     -- FR-RA-11: guardians and admins refused
  end if;
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 366 then
    raise exception 'invalid date range' using errcode = '22023';
  end if;
  if p_context is not null and p_context not in ('home', 'center_session') then
    raise exception 'invalid context' using errcode = '22023';
  end if;
  return query
    select s.skill_id, s.skill_role, s.context, s.source, s.is_free_practice,
           count(distinct s.day)::int,
           sum(s.trials)::int, sum(s.correct_independent)::int, sum(s.correct_assisted)::int,
           sum(s.incorrect)::int, sum(s.timed_out)::int, sum(s.modelled)::int, sum(s.hints)::int,
           case when sum(s.trials) > 0 then round(100.0 * sum(s.correct_independent) / sum(s.trials))::int end,
           case when sum(s.trials) > 0 then round(100.0 * sum(s.correct_assisted) / sum(s.trials))::int end,
           (percentile_cont(0.5) within group (order by s.median_response_ms))::int,
           sum(s.activities_completed)::int, sum(s.activities_stopped_early)::int
    from public.skill_summaries s
    where s.child_id = p_child and s.day between p_from and p_to
      and (p_context is null or s.context::text = p_context)
    group by s.skill_id, s.skill_role, s.context, s.source, s.is_free_practice
    order by s.skill_id, s.skill_role, s.context, s.source, s.is_free_practice;
end $$;

------------------------------------------------------------------------------
-- 4. Criteria met -> ready for review (FR-PL-05, FR-RA-08)
-- mastery_criteria [Assumption – pending D6, docs/11 Q8]:
-- Window: the periodDays days up to p_as_of (default today).
--   {"minTrials": int >= 1, "minIndependentPct": 0..100, "periodDays": int 1..366 (default 14),
--    "context": "home" | "center_session" | "any" (default any), "includeFreePractice": bool (default false)}
-- Only game data of the goal's skill as primary skill counts. Missing or invalid -> not set.
------------------------------------------------------------------------------
create function private.goal_criteria_eval(p_goal uuid, p_as_of date)
returns table (criteria_state text, met boolean, trials integer, independent_pct integer)
language plpgsql stable security definer set search_path = '' as $$
declare
  g        public.goals%rowtype;
  c        jsonb;
  v_min    integer;
  v_pct    integer;
  v_days   integer;
  v_ctx    text;
  v_fp     boolean;
  v_trials integer;
  v_ind    integer;
begin
  select * into g from public.goals where id = p_goal;
  c := g.mastery_criteria;
  if g.id is null or c is null or jsonb_typeof(c) <> 'object'
     or jsonb_typeof(c->'minTrials') <> 'number' or jsonb_typeof(c->'minIndependentPct') <> 'number' then
    return query select 'not_set'::text, null::boolean, null::integer, null::integer;
    return;
  end if;
  v_min  := (c->>'minTrials')::numeric::int;
  v_pct  := (c->>'minIndependentPct')::numeric::int;
  v_days := coalesce((c->>'periodDays')::numeric::int, 14);
  v_ctx  := coalesce(c->>'context', 'any');
  v_fp   := coalesce((c->>'includeFreePractice')::boolean, false);
  if v_min < 1 or v_pct not between 0 and 100 or v_days not between 1 and 366
     or v_ctx not in ('any', 'home', 'center_session') then
    return query select 'not_set'::text, null::boolean, null::integer, null::integer;
    return;
  end if;
  select coalesce(sum(s.trials), 0), coalesce(sum(s.correct_independent), 0) into v_trials, v_ind
  from public.skill_summaries s
  where s.child_id = g.child_id and s.skill_id = g.skill_id and s.skill_role = 'primary'
    and s.source = 'game' and s.day > p_as_of - v_days and s.day <= p_as_of
    and (v_ctx = 'any' or s.context::text = v_ctx)
    and (v_fp or not s.is_free_practice);
  return query select 'set'::text,
                      v_trials >= v_min and v_trials > 0 and 100 * v_ind >= v_pct * v_trials,
                      v_trials,
                      case when v_trials > 0 then round(100.0 * v_ind / v_trials)::int end;
end $$;

create function public.goal_criteria_status(p_child uuid, p_as_of date default current_date)
returns table (goal_id uuid, skill_id text, goal_status text, criteria_state text, met boolean,
               trials integer, independent_pct integer)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not private.is_assigned_specialist(p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return query
    select g.id, g.skill_id, g.status, e.criteria_state, e.met, e.trials, e.independent_pct
    from public.goals g
    join public.plans p on p.id = g.plan_id and p.status = 'active'
    cross join lateral private.goal_criteria_eval(g.id, coalesce(p_as_of, current_date)) e
    where g.child_id = p_child and g.status <> 'closed'
    order by g.created_at, g.id;
end $$;

-- Flags goals whose criteria are met as "criteria met – ready for review" and adds a staff-only
-- suggestion (D19). Returns how many goals were flagged now. The specialist confirms (FR-PL-05).
create function public.refresh_goal_criteria(p_child uuid, p_as_of date default current_date) returns integer
language plpgsql volatile security definer set search_path = '' as $$
declare r record; n integer := 0;
begin
  if not private.is_assigned_specialist(p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  for r in select g.id, g.center_id, g.skill_id
           from public.goals g
           join public.plans p on p.id = g.plan_id and p.status = 'active'
           cross join lateral private.goal_criteria_eval(g.id, coalesce(p_as_of, current_date)) e
           where g.child_id = p_child and g.status = 'active' and e.met loop
    update public.goals set status = 'criteria_met_pending_review' where id = r.id;
    if not exists (select 1 from public.staff_suggestions s
                   where s.goal_id = r.id and s.kind = 'criteria_met' and s.dismissed_at is null) then
      insert into public.staff_suggestions (center_id, child_id, kind, skill_id, goal_id)
      values (r.center_id, p_child, 'criteria_met', r.skill_id, r.id);
    end if;
    n := n + 1;
  end loop;
  return n;
end $$;

------------------------------------------------------------------------------
-- 5. Parent area read (P01 – P04, D26 option C)
------------------------------------------------------------------------------
create function public.guardian_overview(p_child uuid, p_from date, p_to date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not private.is_linked_guardian(p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 92 then
    raise exception 'invalid date range' using errcode = '22023';
  end if;
  return jsonb_build_object(
    'childRef', p_child,
    'from', p_from,
    'to', p_to,
    -- Active home assignments: what, how often, guidance. No difficulty or overrides (FR-PA-09).
    'assignments', (
      select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
               'id', a.id, 'kind', a.kind, 'activityId', a.activity_id, 'skillId', coalesce(a.skill_id, g.skill_id),
               'domain', split_part(coalesce(a.skill_id, g.skill_id), '.', 1),
               'taskText', a.task_text, 'frequencyPerWeek', a.frequency_per_week, 'days', to_jsonb(a.days),
               'guidance', a.parent_guidance, 'order', a.order_index))
             order by a.order_index, a.created_at), '[]'::jsonb)
      from public.assignments a
      left join public.goals g on g.id = a.goal_id
      where a.child_id = p_child and a.place in ('home', 'both') and a.status = 'active'),
    -- Done per assignment and day; game and parent report kept apart (FR-RA-06). No free practice.
    'completion', (
      select coalesce(jsonb_agg(jsonb_build_object('assignmentId', x.assignment_id, 'day', x.day,
                                                   'source', x.source, 'done', x.done)
                                order by x.day, x.assignment_id, x.source), '[]'::jsonb)
      from (
        select s.assignment_id, private.local_day(coalesce(s.started_device_at, s.ended_device_at, s.server_received_at),
                                                 s.device_tz_offset_min) as day,
               'game'::text as source, bool_or(coalesce(s.completed, false)) as done
        from public.play_sessions s
        where s.child_id = p_child and s.context = 'home' and not s.is_free_practice
          and s.assignment_id is not null
        group by 1, 2
        union all
        select r.assignment_id, r.reported_for_date, 'parent_report', bool_or(r.outcome = 'done')
        from public.parent_reports r
        where r.child_id = p_child
        group by 1, 2
      ) x
      where x.day between p_from and p_to),
    -- Released, not revoked (D26). Frozen parent-facing content only.
    'releases', (
      select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
               'id', r.id, 'kind', r.kind, 'skillId', r.skill_id, 'goalId', r.goal_id,
               'periodFrom', r.period_from, 'periodTo', r.period_to, 'content', r.content,
               'releasedAt', r.released_at))
             order by r.released_at desc), '[]'::jsonb)
      from public.releases r
      where r.child_id = p_child and r.revoked_at is null)
  );
end $$;

-- Off-screen task feedback from P02 (FR-PA-07, FR-AS-09): one call the app can retry. Security
-- invoker: the insert policy guardian_inserts_parent_reports decides (linked, consent, home task).
create function public.guardian_report_task(p_id uuid, p_child uuid, p_assignment uuid, p_outcome text,
                                            p_day date, p_device_time timestamptz default now())
returns text
language plpgsql volatile security invoker set search_path = '' as $$
declare v_center uuid; v_rows integer;
begin
  if (select auth.uid()) is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;
  if p_id is null or p_day is null or p_outcome not in ('done', 'not_done') then
    raise exception 'invalid report' using errcode = '22023';
  end if;
  select c.center_id into v_center from public.children c where c.id = p_child;
  if v_center is null then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  insert into public.parent_reports (id, center_id, child_id, assignment_id, outcome, reported_for_date,
                                     reported_by, device_time)
  values (p_id, v_center, p_child, p_assignment, p_outcome, p_day, (select auth.uid()),
          coalesce(p_device_time, now()))
  on conflict (id) do nothing;
  get diagnostics v_rows = row_count;
  return case when v_rows = 0 then 'duplicate' else 'accepted' end;
end $$;

------------------------------------------------------------------------------
-- Grants: nothing for anon; RPCs for authenticated; helpers stay internal.
------------------------------------------------------------------------------
revoke all on function private.local_day(timestamptz, smallint) from public, anon;
revoke all on function private.trial_is_independent(boolean, boolean, boolean, smallint) from public, anon;
revoke all on function private.refresh_skill_summaries(uuid, date) from public, anon, authenticated;
revoke all on function private.result_events_summaries() from public, anon, authenticated;
revoke all on function private.parent_reports_summaries() from public, anon, authenticated;
revoke all on function private.goal_criteria_eval(uuid, date) from public, anon, authenticated;
revoke all on function public.child_skill_results(uuid, date, date, text) from public, anon;
revoke all on function public.goal_criteria_status(uuid, date) from public, anon;
revoke all on function public.refresh_goal_criteria(uuid, date) from public, anon;
revoke all on function public.guardian_overview(uuid, date, date) from public, anon;
revoke all on function public.guardian_report_task(uuid, uuid, uuid, text, date, timestamptz) from public, anon;
grant execute on function private.local_day(timestamptz, smallint) to authenticated;
grant execute on function private.trial_is_independent(boolean, boolean, boolean, smallint) to authenticated;
grant execute on function
  public.child_skill_results(uuid, date, date, text),
  public.goal_criteria_status(uuid, date),
  public.refresh_goal_criteria(uuid, date),
  public.guardian_overview(uuid, date, date),
  public.guardian_report_task(uuid, uuid, uuid, text, date, timestamptz)
  to authenticated;
grant execute on all functions in schema public to service_role;

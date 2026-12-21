-- BK-118 · "New home results" window configurable per center (D78, option C).
-- BK-072 · W07 needs goal criteria written by W04 to be evaluated.
--
-- 1. center_settings.new_results_window: 'since_last_review' (default, D78 option A) or
--    'last_7_days'. Changes are audited by center_settings_audit (field names only).
-- 2. specialist_home reads the setting for the "new home results" item.
-- 3. private.goal_criteria_eval also understands the criteria shape that W04 saves
--    ({metric, threshold, sessions, contexts}); before this migration those goals were
--    always "not set" for the evaluation. Values stay drafts [Assumption – pending D6].

------------------------------------------------------------------------------
-- 1. Setting
------------------------------------------------------------------------------
alter table public.center_settings
  add column new_results_window text not null default 'since_last_review'
  check (new_results_window in ('since_last_review', 'last_7_days'));

comment on column public.center_settings.new_results_window is
  'W01 "new home results": since the last review mark or the last 7 days (D78, BK-118).';

------------------------------------------------------------------------------
-- 2. specialist_home (same output as 20261219400001_specialist_work.sql)
------------------------------------------------------------------------------
create or replace function public.specialist_home()
returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_uid  uuid := (select auth.uid());
  v_week timestamptz := date_trunc('week', now());
begin
  if v_uid is null or not private.has_role_anywhere('specialist') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return (
    with kids as (
      select c.id, c.center_id, c.display_name
      from public.children c
      where c.status = 'active' and private.is_assigned_specialist(c.id)
    ), figures as (
      select k.*,
        (select max(coalesce(s.ended_device_at, s.started_device_at, s.server_received_at))
           from public.play_sessions s where s.child_id = k.id and s.context = 'home') as last_home,
        greatest(
          (select max(s.server_received_at) from public.play_sessions s where s.child_id = k.id),
          (select max(d.last_sync_at) from public.devices d
             join public.guardian_links gl on gl.guardian_user_id = d.registered_by
            where gl.child_id = k.id and gl.unlinked_at is null and d.kind = 'home'
              and d.revoked_at is null)) as last_sync,
        (select count(*) from public.play_sessions s
          where s.child_id = k.id and s.context = 'home' and not s.is_free_practice
            and coalesce(s.started_device_at, s.server_received_at) >= v_week) as home_done,
        (select coalesce(sum(coalesce(a.frequency_per_week, 0)), 0) from public.assignments a
          where a.child_id = k.id and a.status = 'active' and a.place in ('home', 'both')) as home_planned,
        (select max(r.reviewed_up_to) from public.review_marks r where r.child_id = k.id) as last_review,
        (select cs.unsynced_threshold_hours from public.center_settings cs where cs.center_id = k.center_id)
          as threshold,
        coalesce((select cs.new_results_window from public.center_settings cs where cs.center_id = k.center_id),
                 'since_last_review') as results_window
      from kids k
    ), windows as (
      select f.*,
        case when f.results_window = 'last_7_days' then now() - interval '7 days'
             else coalesce(f.last_review, '-infinity'::timestamptz) end as new_since
      from figures f
    ), items as (
      select f.id as child_id, jsonb_build_object('kind', 'criteria_met', 'goalId', g.id, 'skillId', g.skill_id) as item
        from windows f
        join public.goals g on g.child_id = f.id and g.status = 'criteria_met_pending_review'
        join public.plans pl on pl.id = g.plan_id and pl.status in ('draft', 'active')
      union all
      select f.id, jsonb_build_object('kind', 'new_home_results', 'count', count(s.id),
                                      'since', min(s.server_received_at), 'window', f.results_window)
        from windows f
        join public.play_sessions s on s.child_id = f.id and s.context = 'home'
             and s.server_received_at > f.new_since
       group by f.id, f.results_window
      union all
      select f.id, jsonb_build_object('kind', 'unsynced', 'since', f.last_sync)
        from windows f
       where f.last_sync is not null and f.last_sync < now() - make_interval(hours => coalesce(f.threshold, 72))
    )
    select jsonb_build_object(
      'children', coalesce((select jsonb_agg(jsonb_build_object(
          'childId', f.id, 'displayName', f.display_name,
          'lastHomeActivityAt', f.last_home, 'lastSyncAt', f.last_sync,
          'homeDoneThisWeek', f.home_done, 'homePlannedThisWeek', f.home_planned,
          'readyItems', (select count(*) from items i where i.child_id = f.id))
          order by f.display_name) from windows f), '[]'::jsonb),
      'items', coalesce((select jsonb_agg(i.item || jsonb_build_object('childId', i.child_id,
                                                                       'displayName', f.display_name)
                                          order by f.display_name)
                           from items i join windows f on f.id = i.child_id), '[]'::jsonb))
  );
end $$;

------------------------------------------------------------------------------
-- 3. Criteria evaluation: W04 shape (FR-PL-03, FR-PL-05) [Assumption – pending D6]
--   {"metric": "independent_accuracy" | "accuracy_with_hints" | "completed_sessions",
--    "threshold": int, "sessions": int, "contexts": ["home", "center_session"]}
--   accuracy metrics: each of the last `sessions` game sessions of the goal's skill (primary
--   skill, no free practice, chosen contexts) reaches `threshold` percent; independent
--   accuracy counts only independent correct trials, accuracy with hints counts every
--   correct trial. completed_sessions: at least `threshold` completed sessions among them.
--   The older shape {minTrials, minIndependentPct, ...} of 20261219500001 is kept as is.
------------------------------------------------------------------------------
create or replace function private.goal_criteria_eval(p_goal uuid, p_as_of date)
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
  v_metric text;
  v_thr    integer;
  v_n      integer;
  v_ctxs   text[];
  v_count  integer;
  v_ok     integer;
begin
  select * into g from public.goals where id = p_goal;
  c := g.mastery_criteria;
  if g.id is null or c is null or jsonb_typeof(c) <> 'object' then
    return query select 'not_set'::text, null::boolean, null::integer, null::integer;
    return;
  end if;

  -- W04 shape
  if jsonb_typeof(c->'metric') = 'string' then
    v_metric := c->>'metric';
    v_thr := case when jsonb_typeof(c->'threshold') = 'number' then (c->>'threshold')::numeric::int end;
    v_n   := case when jsonb_typeof(c->'sessions') = 'number' then (c->>'sessions')::numeric::int end;
    v_ctxs := case when jsonb_typeof(c->'contexts') = 'array'
                   then array(select jsonb_array_elements_text(c->'contexts')) end;
    if v_metric not in ('independent_accuracy', 'accuracy_with_hints', 'completed_sessions')
       or v_thr is null or v_thr < 1 or (v_metric <> 'completed_sessions' and v_thr > 100)
       or v_n is null or v_n not between 1 and 50
       or v_ctxs is null or cardinality(v_ctxs) = 0
       or not (v_ctxs <@ array['home', 'center_session']) then
      return query select 'not_set'::text, null::boolean, null::integer, null::integer;
      return;
    end if;
    with per_session as (
      select t.session_id,
             max(t.device_time) as last_at,
             count(*)::int as n,
             count(*) filter (where t.outcome = 'correct'
                                and private.trial_is_independent(t.independent, t.assisted,
                                                                 t.adult_assisted, t.hints_used))::int as ind,
             count(*) filter (where t.outcome = 'correct')::int as correct
      from public.trial_facts t
      where t.child_id = g.child_id and t.primary_skill_id = g.skill_id and not t.is_free_practice
        and t.context::text = any (v_ctxs)
        and (t.device_time at time zone 'UTC')::date <= p_as_of
      group by t.session_id
    ), recent as (
      select r.*, coalesce(s.completed, false) as completed
      from per_session r
      left join public.play_sessions s on s.id = r.session_id
      order by r.last_at desc
      limit v_n
    )
    select count(*)::int,
           coalesce(sum(r.n), 0)::int,
           coalesce(sum(r.ind), 0)::int,
           (case v_metric
              when 'independent_accuracy' then count(*) filter (where r.n > 0 and 100 * r.ind >= v_thr * r.n)
              when 'accuracy_with_hints'  then count(*) filter (where r.n > 0 and 100 * r.correct >= v_thr * r.n)
              else count(*) filter (where r.completed) end)::int
      into v_count, v_trials, v_ind, v_ok
    from recent r;
    return query select 'set'::text,
                        case when v_metric = 'completed_sessions' then v_ok >= v_thr
                             else v_count = v_n and v_ok = v_n end,
                        v_trials,
                        case when v_trials > 0 then round(100.0 * v_ind / v_trials)::int end;
    return;
  end if;

  -- Shape of 20261219500001 (unchanged)
  if jsonb_typeof(c->'minTrials') <> 'number' or jsonb_typeof(c->'minIndependentPct') <> 'number' then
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

revoke all on function private.goal_criteria_eval(uuid, date) from public, anon, authenticated;
revoke all on function public.specialist_home() from public, anon;
grant execute on function public.specialist_home() to authenticated;
grant execute on function public.specialist_home() to service_role;

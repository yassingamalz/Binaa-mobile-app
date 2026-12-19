-- BK-049 / BK-068 / BK-070 / BK-073 / BK-074 · Specialist work in the dashboard.
-- Source: docs/08 FR-PL-01..08, FR-AS-07, FR-MON-01, FR-MON-10..12, FR-CP-05, FR-CP-07,
-- FR-CP-08, FR-PA-05; docs/11 §6.4, §6.6, §9.1, §18; D19, D26, D32.
--
-- 1. Audit rows for clinical records, plans, goals, suggestions and review marks
--    (FR-MON-12, NFR-SEC-09): IDs and changed field names only, never clinical text.
-- 2. goals.target_level_label: free label of the target level until the level list is
--    approved by the clinical owner [Assumption – pending D6].
-- 3. save_plan_with_goals: goals and the new plan version in one transaction with the
--    optimistic lock (FR-PL-04, FR-PL-07): a stale save writes nothing.
-- 4. specialist_home: W01 / W02 figures and the ready-for-review list (FR-MON-01, FR-MON-10).
-- 5. mark_child_reviewed: "mark reviewed" with an optional note (FR-MON-11).

------------------------------------------------------------------------------
-- 1. Audit triggers (reuse private.audit_change of 20261206090700_triggers.sql)
------------------------------------------------------------------------------
create trigger assessment_records_audit after insert or update on public.assessment_records
  for each row execute function private.audit_change('assessment.created', 'assessment.changed');
create trigger observations_audit after insert or update on public.observations
  for each row execute function private.audit_change('observation.created', 'observation.changed',
                                                     'removed_at', 'observation.removed');
create trigger staff_suggestions_audit after update on public.staff_suggestions
  for each row execute function private.audit_change('suggestion.changed', 'suggestion.changed',
                                                     'dismissed_at', 'suggestion.dismissed');
create trigger plans_audit after insert or update on public.plans
  for each row execute function private.audit_change('plan.created', 'plan.changed');
create trigger goals_audit after insert or update on public.goals
  for each row execute function private.audit_change('goal.created', 'goal.changed');
create trigger review_marks_audit after insert on public.review_marks
  for each row execute function private.audit_change('review.marked');

------------------------------------------------------------------------------
-- 2. Target level label [Assumption – pending D6]
------------------------------------------------------------------------------
alter table public.goals add column target_level_label text
  check (target_level_label is null or length(target_level_label) between 1 and 40);

------------------------------------------------------------------------------
-- 3. save_plan_with_goals (FR-PL-02..04, FR-PL-07)
-- p_goals: [{ id?, skillId, targetLevel?, clinicalText?, parentText {ar,en}?,
--             criteria {metric, threshold, sessions, contexts[]} | null, status }]
-- A goal of the plan that is not in p_goals is closed, never deleted. Criteria stay
-- empty unless the specialist sends them (NFR-CONT-06). Returns the new version number.
------------------------------------------------------------------------------
create function public.save_plan_with_goals(p_plan uuid, p_expected_row_version integer, p_reason text,
                                            p_goals jsonb, p_status text default null,
                                            p_review_date date default null)
returns integer
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid    uuid := (select auth.uid());
  p        public.plans%rowtype;
  g        jsonb;
  v_id     uuid;
  v_keep   uuid[] := '{}';
  v_skill  text;
  v_crit   jsonb;
  v_status text;
  v_reason text := nullif(trim(coalesce(p_reason, '')), '');
begin
  select * into p from public.plans pl where pl.id = p_plan for update;
  if p.id is null or not private.is_assigned_specialist(p.child_id) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p.status = 'closed' then
    raise exception 'a closed plan cannot change' using errcode = '22023';
  end if;
  if p.row_version <> p_expected_row_version then
    raise exception 'plan changed by someone else (row_version % <> %)', p.row_version, p_expected_row_version
      using errcode = '40001';
  end if;
  if v_reason is null or length(v_reason) > 500 then
    raise exception 'a reason (1-500 characters) is required' using errcode = '22023';
  end if;
  if jsonb_typeof(p_goals) is distinct from 'array' or jsonb_array_length(p_goals) > 50 then
    raise exception 'goals must be an array of at most 50' using errcode = '22023';
  end if;
  if p_status is not null and p_status not in ('draft', 'active', 'closed') then
    raise exception 'invalid plan status' using errcode = '22023';
  end if;

  for g in select e from jsonb_array_elements(p_goals) e loop
    v_skill := g->>'skillId';
    if not exists (select 1 from public.skills s where s.id = v_skill and s.status = 'active') then
      raise exception 'a goal needs a valid, active skill ID (FR-PL-02)' using errcode = '22023';
    end if;
    v_crit := case when jsonb_typeof(g->'criteria') = 'object' then g->'criteria' end;
    if v_crit is not null and (
         coalesce(v_crit->>'metric', '') not in ('independent_accuracy', 'accuracy_with_hints', 'completed_sessions')
         or coalesce((v_crit->>'threshold')::int, 0) <= 0
         or coalesce((v_crit->>'sessions')::int, 0) <= 0
         or jsonb_typeof(v_crit->'contexts') is distinct from 'array'
         or jsonb_array_length(v_crit->'contexts') = 0) then
      raise exception 'criteria incomplete; fill them or mark them not set (FR-PL-03)' using errcode = '22023';
    end if;
    v_status := coalesce(g->>'status', 'active');
    if v_status not in ('active', 'criteria_met_pending_review', 'closed') then
      raise exception 'invalid goal status' using errcode = '22023';
    end if;

    v_id := nullif(g->>'id', '')::uuid;
    if v_id is not null then
      update public.goals
         set skill_id = v_skill,
             target_level_label = nullif(trim(coalesce(g->>'targetLevel', '')), ''),
             clinical_text = nullif(trim(coalesce(g->>'clinicalText', '')), ''),
             parent_text = case when jsonb_typeof(g->'parentText') = 'object' then g->'parentText' end,
             mastery_criteria = v_crit,
             criteria_state = case when v_crit is null then 'not_set' else 'set' end,
             status = v_status
       where id = v_id and plan_id = p.id;
      if not found then
        raise exception 'goal not in this plan' using errcode = '22023';
      end if;
    else
      insert into public.goals (center_id, plan_id, child_id, skill_id, target_level_label, clinical_text,
                                parent_text, mastery_criteria, criteria_state, status, created_by)
      values (p.center_id, p.id, p.child_id, v_skill, nullif(trim(coalesce(g->>'targetLevel', '')), ''),
              nullif(trim(coalesce(g->>'clinicalText', '')), ''),
              case when jsonb_typeof(g->'parentText') = 'object' then g->'parentText' end,
              v_crit, case when v_crit is null then 'not_set' else 'set' end, v_status, v_uid)
      returning id into v_id;
    end if;
    v_keep := v_keep || v_id;
  end loop;

  update public.goals set status = 'closed'
   where plan_id = p.id and status <> 'closed' and not (id = any (v_keep));

  update public.plans
     set status = coalesce(p_status, status),
         review_date = coalesce(p_review_date, review_date)
   where id = p.id;

  -- The update above moved row_version on by one (touch_row); freeze the version.
  return public.save_plan_change(p.id, p.row_version + 1, v_reason);
end $$;

------------------------------------------------------------------------------
-- 4. specialist_home (FR-MON-01, FR-MON-10, FR-PL-05, FR-NT-01)
-- Per assigned, active child: last home activity, last sync, home sessions done vs planned
-- this ISO week (UTC), and the ready-for-review items: goals with criteria met, new home
-- results since the last review mark, devices not synced for longer than the center's
-- threshold. No raw trial data, no scores.
------------------------------------------------------------------------------
create function public.specialist_home()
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
          as threshold
      from kids k
    ), items as (
      select f.id as child_id, jsonb_build_object('kind', 'criteria_met', 'goalId', g.id, 'skillId', g.skill_id) as item
        from figures f
        join public.goals g on g.child_id = f.id and g.status = 'criteria_met_pending_review'
        join public.plans pl on pl.id = g.plan_id and pl.status in ('draft', 'active')
      union all
      select f.id, jsonb_build_object('kind', 'new_home_results', 'count', count(s.id),
                                      'since', min(s.server_received_at))
        from figures f
        join public.play_sessions s on s.child_id = f.id and s.context = 'home'
             and s.server_received_at > coalesce(f.last_review, '-infinity'::timestamptz)
       group by f.id
      union all
      select f.id, jsonb_build_object('kind', 'unsynced', 'since', f.last_sync)
        from figures f
       where f.last_sync is not null and f.last_sync < now() - make_interval(hours => coalesce(f.threshold, 72))
    )
    select jsonb_build_object(
      'children', coalesce((select jsonb_agg(jsonb_build_object(
          'childId', f.id, 'displayName', f.display_name,
          'lastHomeActivityAt', f.last_home, 'lastSyncAt', f.last_sync,
          'homeDoneThisWeek', f.home_done, 'homePlannedThisWeek', f.home_planned,
          'readyItems', (select count(*) from items i where i.child_id = f.id))
          order by f.display_name) from figures f), '[]'::jsonb),
      'items', coalesce((select jsonb_agg(i.item || jsonb_build_object('childId', i.child_id,
                                                                       'displayName', f.display_name)
                                          order by f.display_name)
                           from items i join figures f on f.id = i.child_id), '[]'::jsonb))
  );
end $$;

------------------------------------------------------------------------------
-- 5. mark_child_reviewed (FR-MON-11): the audit row comes from review_marks_audit.
------------------------------------------------------------------------------
create function public.mark_child_reviewed(p_child uuid, p_note text default null)
returns void
language plpgsql volatile security definer set search_path = '' as $$
declare v_note text := nullif(trim(coalesce(p_note, '')), '');
begin
  if not private.is_assigned_specialist(p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if length(v_note) > 1000 then
    raise exception 'note too long (max 1000)' using errcode = '22023';
  end if;
  insert into public.review_marks (center_id, child_id, reviewed_up_to, note, reviewer_id)
  values (private.child_center(p_child), p_child, now(), v_note, (select auth.uid()));
end $$;

revoke all on function
  public.save_plan_with_goals(uuid, integer, text, jsonb, text, date),
  public.specialist_home(),
  public.mark_child_reviewed(uuid, text)
  from public, anon;
grant execute on function
  public.save_plan_with_goals(uuid, integer, text, jsonb, text, date),
  public.specialist_home(),
  public.mark_child_reviewed(uuid, text)
  to authenticated;
grant execute on all functions in schema public to service_role;

-- BK-094 · Motor-access accommodations (NFR-A11Y-10, NFR-A11Y-14): whole-hand taps, the
-- ignore-repeat interval (column ignore_repeat_ms already exists, docs/11 11.2) and switch
-- access, set by the assigned specialist (D33: guardians read only; the existing RLS policies
-- of child_accommodations apply to the new columns) and pulled by the child app in
-- child_device_plan.accommodations.
--
-- All off by default: no clinical default is built in [Assumption - pending D6]. The value
-- ranges only keep the app usable (a highlight faster than 0.75 s or slower than 10 s, or an
-- ignore interval above 5 s, is refused); the specialists choose the values.
--
-- child_device_plan keeps its previous shape: the motor keys are added only when one of them
-- is on, so older app versions and the BK-050 tests see the same JSON as before.

alter table public.child_accommodations
  add column whole_hand_taps  boolean not null default false,
  add column switch_scan      text not null default 'off'
    check (switch_scan in ('off','auto','step')),
  add column scan_interval_ms integer
    check (scan_interval_ms is null or scan_interval_ms between 750 and 10000),
  add constraint child_accommodations_ignore_repeat_ms_max
    check (ignore_repeat_ms is null or ignore_repeat_ms <= 5000);

comment on column public.child_accommodations.whole_hand_taps is
  'BK-094 / NFR-A11Y-10: only the first finger of a whole-hand touch counts.';
comment on column public.child_accommodations.switch_scan is
  'BK-094 / NFR-A11Y-14: switch access - off, auto (one switch, moving highlight), step (two switches).';
comment on column public.child_accommodations.scan_interval_ms is
  'BK-094: pace of the moving highlight in auto mode; null = app default [Assumption - pending D6].';

-- The accommodations of one child as the app reads them (PlanAccommodations, packages/data).
create function private.accommodations_json(p_child uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(
    (select jsonb_build_object('tapToPlace', ac.tap_to_place, 'numeralStyle', ac.numeral_style)
            || case
                 when coalesce(ac.ignore_repeat_ms, 0) > 0 or ac.whole_hand_taps
                      or ac.switch_scan <> 'off'
                 then jsonb_build_object('ignoreRepeatMs', coalesce(ac.ignore_repeat_ms, 0),
                                         'wholeHandTaps', ac.whole_hand_taps,
                                         'switchScan', ac.switch_scan,
                                         'scanIntervalMs', ac.scan_interval_ms)
                 else '{}'::jsonb
               end
       from public.child_accommodations ac where ac.child_id = p_child),
    jsonb_build_object('tapToPlace', false, 'numeralStyle', 'western'));
$$;

revoke all on function private.accommodations_json(uuid) from public, anon;
grant execute on function private.accommodations_json(uuid) to authenticated, service_role;

-- Same function as 20261219600001_child_device_plan.sql; only the accommodations part changes.
create or replace function public.child_device_plan(p_child uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_role        text := private.device_plan_access(p_child);
  v_plan        jsonb;
  v_assignments jsonb;
  v_activities  jsonb;
begin
  select jsonb_build_object('id', p.id, 'versionNo', p.current_version_no) into v_plan
    from public.plans p
   where p.child_id = p_child and p.status = 'active';

  select coalesce(jsonb_agg(jsonb_build_object(
           'assignmentId', x.assignment_id, 'activityId', x.activity_id,
           'activityVersion', x.activity_version, 'place', x.place,
           'days', case when x.days is null then null else to_jsonb(x.days) end,
           'frequencyPerWeek', x.frequency_per_week, 'orderIndex', x.order_index,
           'status', x.status)
         order by x.order_index, x.created_at, x.assignment_id), '[]'::jsonb)
    into v_assignments
    from private.device_plan_assignments(p_child, v_role) x;

  select coalesce(jsonb_agg(jsonb_build_object(
           'activityId', v.activity_id, 'version', v.version, 'engineId', v.engine_id,
           'domainCode', v.domain_code, 'locales', to_jsonb(v.locales), 'config', v.config,
           'contentSetId', v.content_set_id, 'contentSetVersion', v.content_set_version,
           'reviewStatus', v.review_status::text)
         order by v.activity_id, v.version), '[]'::jsonb)
    into v_activities
    from public.activity_versions v
   where (v.activity_id, v.version) in
         (select x.activity_id, x.activity_version from private.device_plan_assignments(p_child, v_role) x);

  return jsonb_build_object(
    'childId', p_child,
    'serverTime', now(),
    'plan', v_plan,
    'assignments', v_assignments,
    'activities', v_activities,
    'comfort', private.comfort_json(p_child),
    'accommodations', private.accommodations_json(p_child),
    'freePractice', coalesce(
       (select jsonb_build_object('enabled', f.enabled, 'allowedDomains', to_jsonb(f.allowed_domains))
          from public.free_practice_settings f where f.child_id = p_child),
       jsonb_build_object('enabled', false, 'allowedDomains', '[]'::jsonb)),
    'avatar', coalesce((select av.avatar_config from public.child_avatars av where av.child_id = p_child),
                       '{}'::jsonb),
    'progress', coalesce(
       (select jsonb_build_object('starsTotal', cp.stars_total, 'journeyStage', cp.journey_stage)
          from public.child_progress cp where cp.child_id = p_child),
       jsonb_build_object('starsTotal', 0, 'journeyStage', 0)),
    'unlockedRewards', coalesce(
       (select jsonb_agg(u.reward_id order by u.reward_id)
          from public.child_reward_unlocks u where u.child_id = p_child),
       '[]'::jsonb));
end $$;

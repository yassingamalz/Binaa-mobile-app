-- BK-050 · Server pull (FR-SY-01, FR-SY-05): the child app downloads what it needs to play
-- offline – the active plan's activity assignments, the activity versions they point to,
-- comfort settings, accommodations, free practice, avatar, journey progress and unlocked
-- rewards – in one call, and saves the comfort settings (D33) and the avatar.
-- Source: docs/11 §6.6, §8.2, §12.3, docs/12 §9, D27, D33, D16, D23, D24, NFR-OFF-06.
--
-- Access (all three functions): an assigned specialist of the child, or a linked guardian
-- whose child has active consent [Assumption – pending D7: "at least one linked guardian
-- consented", the same rule as private.has_active_consent]. The child must be active.
-- Errors: 42501 not signed in / not allowed / no consent / child not active (an inactive
-- child is reported as 42501 so the reply does not reveal whether the child exists);
-- 22023 bad input; 40001 stale row version (optimistic concurrency, NFR-OFF-06: the app
-- drops its pending edit and takes the server value).
--
-- No clinical text, no display name, no other child's data. A guardian receives only
-- assignments played at home (place home|both); a specialist receives every place.

create function private.device_plan_access(p_child uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
begin
  if (select auth.uid()) is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;
  if p_child is null or not private.child_active(p_child) then
    raise exception 'child not available' using errcode = '42501';
  end if;
  if private.is_assigned_specialist(p_child) then
    return 'specialist';
  end if;
  if private.is_linked_guardian(p_child) then
    if not private.has_active_consent(p_child) then
      raise exception 'consent required' using errcode = '42501';
    end if;
    return 'guardian';
  end if;
  raise exception 'not allowed for this child' using errcode = '42501';
end $$;

create function private.comfort_json(p_child uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(
    (select jsonb_build_object('soundOn', c.sound_on, 'soundVolume', c.sound_volume,
                               'animationOn', c.animation_on, 'lowStimulation', c.low_stimulation,
                               'highContrast', c.high_contrast, 'rowVersion', c.row_version)
       from public.child_comfort_settings c where c.child_id = p_child),
    jsonb_build_object('soundOn', true, 'soundVolume', 70, 'animationOn', true,
                       'lowStimulation', false, 'highContrast', false, 'rowVersion', 0));
$$;

-- Active activity assignments of the child's active plan that point at a published (or
-- retired) version; guardians only see the places played at home.
create function private.device_plan_assignments(p_child uuid, p_role text)
returns table (assignment_id uuid, activity_id text, activity_version integer, place text,
               days smallint[], frequency_per_week smallint, order_index smallint, status text,
               created_at timestamptz)
language sql stable security definer set search_path = '' as $$
  select a.id, a.activity_id, a.activity_version, a.place::text, a.days, a.frequency_per_week,
         a.order_index, a.status::text, a.created_at
    from public.assignments a
    join public.plans p on p.id = a.plan_id and p.status = 'active'
    join public.activity_versions v on v.activity_id = a.activity_id and v.version = a.activity_version
                                   and v.review_status in ('published','retired')
   where a.child_id = p_child and a.status = 'active' and a.kind = 'activity'
     and (p_role = 'specialist' or a.place in ('home','both'));
$$;

create function public.child_device_plan(p_child uuid) returns jsonb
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
    'accommodations', coalesce(
       (select jsonb_build_object('tapToPlace', ac.tap_to_place, 'numeralStyle', ac.numeral_style)
          from public.child_accommodations ac where ac.child_id = p_child),
       jsonb_build_object('tapToPlace', false, 'numeralStyle', 'western')),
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

-- D33: guardians (with consent) and assigned specialists edit comfort settings. Accommodations
-- are not editable here. Row version and updated_by/updated_at on update come from the
-- touch_row trigger; the comfort_audit trigger writes the audit row on update.
create function public.set_child_comfort_settings(p_child uuid, p_expected_row_version integer,
                                                  p_settings jsonb)
returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_role    text := private.device_plan_access(p_child);
  v_center  uuid;
  v_current integer;
  v_key     text;
  v_val     jsonb;
begin
  if p_settings is null or jsonb_typeof(p_settings) <> 'object' or p_expected_row_version is null
     or p_expected_row_version < 0 then
    raise exception 'invalid settings' using errcode = '22023';
  end if;
  for v_key, v_val in select k, v from jsonb_each(p_settings) as e(k, v) loop
    if v_key in ('soundOn','animationOn','lowStimulation','highContrast') then
      if jsonb_typeof(v_val) <> 'boolean' then
        raise exception 'invalid settings' using errcode = '22023';
      end if;
    elsif v_key = 'soundVolume' then
      -- plpgsql ends an IF condition at the first THEN: no CASE in here.
      if jsonb_typeof(v_val) <> 'number' then
        raise exception 'invalid settings' using errcode = '22023';
      end if;
      if (v_val #>> '{}')::numeric <> trunc((v_val #>> '{}')::numeric)
         or (v_val #>> '{}')::numeric not between 0 and 100 then
        raise exception 'invalid settings' using errcode = '22023';
      end if;
    else
      raise exception 'invalid settings' using errcode = '22023';
    end if;
  end loop;

  select c.center_id into v_center from public.children c where c.id = p_child;
  select cs.row_version into v_current
    from public.child_comfort_settings cs where cs.child_id = p_child for update;

  if coalesce(v_current, 0) <> p_expected_row_version then
    raise exception 'comfort settings changed on the server' using errcode = '40001';
  end if;

  if v_current is null then
    insert into public.child_comfort_settings
      (child_id, center_id, sound_on, sound_volume, animation_on, low_stimulation, high_contrast,
       row_version, updated_by, updated_at)
    values (p_child, v_center,
            coalesce((p_settings->>'soundOn')::boolean, true),
            coalesce((p_settings->>'soundVolume')::numeric::smallint, 70),
            coalesce((p_settings->>'animationOn')::boolean, true),
            coalesce((p_settings->>'lowStimulation')::boolean, false),
            coalesce((p_settings->>'highContrast')::boolean, false),
            1, (select auth.uid()), now());
    -- The audit trigger covers updates only; the rare insert (no default row) is audited here.
    perform private.write_audit(v_center, 'settings.comfort_changed', 'child_comfort_settings',
                                p_child::text, p_child,
                                jsonb_build_object('fields', to_jsonb(array(select jsonb_object_keys(p_settings)
                                                                             order by 1))));
  else
    update public.child_comfort_settings cs
       set sound_on        = coalesce((p_settings->>'soundOn')::boolean, cs.sound_on),
           sound_volume    = coalesce((p_settings->>'soundVolume')::numeric::smallint, cs.sound_volume),
           animation_on    = coalesce((p_settings->>'animationOn')::boolean, cs.animation_on),
           low_stimulation = coalesce((p_settings->>'lowStimulation')::boolean, cs.low_stimulation),
           high_contrast   = coalesce((p_settings->>'highContrast')::boolean, cs.high_contrast),
           updated_by      = (select auth.uid())
     where cs.child_id = p_child;
  end if;

  return private.comfort_json(p_child);
end $$;

-- Avatar: preset IDs only, never a photo (docs/11 §6.3). At most 8 keys, short string values.
create function public.set_child_avatar(p_child uuid, p_avatar jsonb) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_role   text := private.device_plan_access(p_child);
  v_center uuid;
  v_key    text;
  v_val    jsonb;
  v_n      integer := 0;
begin
  if p_avatar is null or jsonb_typeof(p_avatar) <> 'object' then
    raise exception 'invalid avatar' using errcode = '22023';
  end if;
  for v_key, v_val in select k, v from jsonb_each(p_avatar) as e(k, v) loop
    v_n := v_n + 1;
    if v_n > 8 or length(v_key) = 0 or length(v_key) > 64 or jsonb_typeof(v_val) <> 'string'
       or length(v_val #>> '{}') = 0 or length(v_val #>> '{}') > 64 then
      raise exception 'invalid avatar' using errcode = '22023';
    end if;
  end loop;

  select c.center_id into v_center from public.children c where c.id = p_child;
  insert into public.child_avatars (child_id, center_id, avatar_config, row_version, updated_by, updated_at)
  values (p_child, v_center, p_avatar, 1, (select auth.uid()), now())
  on conflict (child_id) do update
     set avatar_config = excluded.avatar_config, updated_by = excluded.updated_by;
  -- row_version + 1 and updated_at on the update path come from the touch_row trigger.

  return jsonb_build_object('avatar',
    (select av.avatar_config from public.child_avatars av where av.child_id = p_child));
end $$;

revoke all on function private.device_plan_access(uuid) from public, anon;
revoke all on function private.comfort_json(uuid) from public, anon;
revoke all on function private.device_plan_assignments(uuid, text) from public, anon;
grant execute on function private.device_plan_assignments(uuid, text) to authenticated, service_role;
grant execute on function private.device_plan_access(uuid) to authenticated, service_role;
grant execute on function private.comfort_json(uuid) to authenticated, service_role;

revoke all on function public.child_device_plan(uuid) from public, anon;
grant execute on function public.child_device_plan(uuid) to authenticated;
grant execute on function public.child_device_plan(uuid) to service_role;
revoke all on function public.set_child_comfort_settings(uuid, integer, jsonb) from public, anon;
grant execute on function public.set_child_comfort_settings(uuid, integer, jsonb) to authenticated;
grant execute on function public.set_child_comfort_settings(uuid, integer, jsonb) to service_role;
revoke all on function public.set_child_avatar(uuid, jsonb) from public, anon;
grant execute on function public.set_child_avatar(uuid, jsonb) to authenticated;
grant execute on function public.set_child_avatar(uuid, jsonb) to service_role;

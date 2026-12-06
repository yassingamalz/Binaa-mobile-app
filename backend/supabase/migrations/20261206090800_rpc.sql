-- BK-036 · Client-facing RPCs (security definer in public on purpose; each checks the caller
-- and sets search_path = ''). Source: docs/11 §9.1, §10.5, §12.4, §18; docs/12 §9.2;
-- docs/18 §2–3; D26, D27, D32, D40, D41, D42, D48.

------------------------------------------------------------------------------
-- ingest_events (docs/11 §10.5, docs/12 §9.2, D40)
-- Per event: accepted | duplicate | rejected (reason). Idempotent on eventId.
-- Event keys = core_models ResultEvent.toJson() (camelCase, docs/04 §2.5): eventId,
-- eventType, childRef (= children.id), sessionId, assignmentId, planVersionId, activityId,
-- activityVersion (int), engineId, skillIds {primary, secondary}, source ('game'), context,
-- isFreePractice, deviceTimestamp, deviceTzOffsetMin, queuedOffline, appVersion,
-- recordedByUserId (D40, optional; defaults to the uploader), payload.
-- engineId and skillIds are accepted but NOT trusted: the server takes them from the
-- activity version (published or retired) so a device cannot relabel results.
------------------------------------------------------------------------------
create function public.ingest_events(p_device_id uuid, p_events jsonb, p_pending_after integer default null)
returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid       uuid := (select auth.uid());
  v_device    public.devices%rowtype;
  v_ev        jsonb;
  v_results   jsonb := '[]'::jsonb;
  v_status    text;
  v_reason    text;
  v_id        uuid;
  v_child     public.children%rowtype;
  v_is_spec   boolean;
  v_is_guard  boolean;
  v_context   public.play_context;
  v_recorder  uuid;
  v_type      text;
  v_payload   jsonb;
  v_fp        boolean;
  v_late      boolean;
  v_assign    uuid;
  v_activity  text;
  v_version   integer;
  v_engine    text;
  v_domain    text;
  v_primary   text;
  v_secondary text[];
  v_session   uuid;
  v_dev_time  timestamptz;
  v_tz        smallint;
  v_rows      integer;
  v_sess      public.play_sessions%rowtype;
  v_counts    jsonb := '{}'::jsonb;
  n_acc int := 0; n_dup int := 0; n_rej int := 0;
begin
  if v_uid is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;
  if jsonb_typeof(p_events) is distinct from 'array' then
    raise exception 'events must be a JSON array' using errcode = '22023';
  end if;
  if jsonb_array_length(p_events) > 500 then
    raise exception 'batch too large (max 500 events)' using errcode = '22023';
  end if;

  select * into v_device from public.devices d where d.id = p_device_id;

  for v_ev in select e from jsonb_array_elements(p_events) e loop
    v_status := 'rejected'; v_reason := null; v_id := null;
    begin
      v_id := (v_ev->>'eventId')::uuid;
      if v_id is null then
        v_reason := 'invalid_payload';
      elsif exists (select 1 from public.result_events r where r.event_id = v_id) then
        v_status := 'duplicate';
      elsif v_device.id is null or v_device.revoked_at is not null
            or not private.is_member(v_device.center_id) then
        v_reason := 'unknown_device';
      else
        select * into v_child from public.children c where c.id = (v_ev->>'childRef')::uuid;
        v_is_spec  := v_child.id is not null and private.is_assigned_specialist(v_child.id);
        v_is_guard := v_child.id is not null and private.is_linked_guardian(v_child.id);
        v_context  := (v_ev->>'context')::public.play_context;
        v_type     := v_ev->>'eventType';
        v_payload  := coalesce(v_ev->'payload', '{}'::jsonb);
        v_fp       := coalesce((v_ev->>'isFreePractice')::boolean, false);
        v_assign   := (v_ev->>'assignmentId')::uuid;
        v_activity := v_ev->>'activityId';
        v_version  := (v_ev->>'activityVersion')::integer;
        v_session  := (v_ev->>'sessionId')::uuid;
        v_dev_time := (v_ev->>'deviceTimestamp')::timestamptz;
        v_tz       := coalesce((v_ev->>'deviceTzOffsetMin')::smallint, 0);
        v_recorder := coalesce((v_ev->>'recordedByUserId')::uuid, v_uid);

        if v_child.id is null or v_child.center_id <> v_device.center_id or not (v_is_spec or v_is_guard) then
          v_reason := 'not_linked';
        elsif v_child.status <> 'active' then
          v_reason := 'child_inactive';
        elsif v_context is null
              or (v_context = 'center_session' and not v_is_spec)
              or (v_context = 'home' and not v_is_guard) then
          v_reason := 'context_mismatch';          -- guardian -> home, specialist -> center_session
        elsif not private.has_active_consent(v_child.id) then
          v_reason := 'no_consent';
        elsif v_recorder <> v_uid and not (
                (v_context = 'center_session' and exists (
                   select 1 from public.case_assignments ca
                   where ca.child_id = v_child.id and ca.specialist_user_id = v_recorder))
             or (v_context = 'home' and exists (
                   select 1 from public.guardian_links gl
                   where gl.child_id = v_child.id and gl.guardian_user_id = v_recorder))) then
          v_reason := 'invalid_recorder';          -- D40: recorder must be (or have been) on the case
        elsif v_session is null or v_dev_time is null or v_type is null
              or coalesce(v_ev->>'source', 'game') <> 'game'
              or v_ev->>'appVersion' is null or jsonb_typeof(v_payload) <> 'object'
              or v_type not in ('activity_started','trial_result','hint_shown','adult_assist',
                                'difficulty_recommendation','activity_ended')
              or (v_type = 'trial_result' and coalesce(v_payload->>'outcome', '') not in
                    ('correct','incorrect','timed_out','modelled'))
              or (v_type = 'activity_ended' and jsonb_typeof(v_payload->'completed') is distinct from 'boolean') then
          v_reason := 'invalid_payload';
        else
          select v.engine_id, v.domain_code into v_engine, v_domain
          from public.activity_versions v
          where v.activity_id = v_activity and v.version = v_version
            and v.review_status in ('published','retired');
          select max(s.skill_id) filter (where s.role = 'primary'),
                 coalesce(array_agg(s.skill_id order by s.skill_id) filter (where s.role = 'secondary'), '{}')
            into v_primary, v_secondary
          from public.activity_version_skills s
          where s.activity_id = v_activity and s.version = v_version;

          if v_engine is null or v_primary is null then
            v_reason := 'unknown_activity';
          elsif (v_assign is null and not v_fp)
                or (v_assign is not null and not exists (
                      select 1 from public.assignments a where a.id = v_assign and a.child_id = v_child.id)) then
            v_reason := 'unknown_assignment';
          else
            -- D27: free practice accepted; flagged when it was switched off meanwhile.
            v_late := v_fp and not exists (
                        select 1 from public.free_practice_settings f
                        where f.child_id = v_child.id and f.enabled and v_domain = any (f.allowed_domains));

            select * into v_sess from public.play_sessions ps where ps.id = v_session;
            if v_sess.id is null then
              insert into public.play_sessions (id, center_id, child_id, device_id, assignment_id,
                  plan_version_id, activity_id, activity_version, context, is_free_practice,
                  device_tz_offset_min, started_by, submitted_by)
              values (v_session, v_child.center_id, v_child.id, v_device.id, v_assign,
                  (v_ev->>'planVersionId')::uuid, v_activity, v_version, v_context, v_fp,
                  v_tz, v_recorder, v_uid)
              on conflict (id) do nothing;
              select * into v_sess from public.play_sessions ps where ps.id = v_session;
            end if;

            if v_sess.child_id <> v_child.id or v_sess.activity_id <> v_activity
               or v_sess.activity_version <> v_version or v_sess.context <> v_context then
              v_reason := 'session_mismatch';
            else
              insert into public.result_events (event_id, center_id, child_id, session_id, device_id,
                  event_type, context, is_free_practice, assignment_id, plan_version_id,
                  activity_id, activity_version, engine_id, primary_skill_id, secondary_skill_ids,
                  payload, device_time, device_tz_offset_min, queued_offline, clock_suspect,
                  policy_late, app_version, recorded_by, submitted_by)
              values (v_id, v_child.center_id, v_child.id, v_session, v_device.id,
                  v_type, v_context, v_fp, v_assign, (v_ev->>'planVersionId')::uuid,
                  v_activity, v_version, v_engine, v_primary, v_secondary,
                  v_payload, v_dev_time, v_tz, coalesce((v_ev->>'queuedOffline')::boolean, false),
                  v_dev_time > now() + interval '10 minutes', v_late,
                  v_ev->>'appVersion', v_recorder, v_uid)
              on conflict (event_id) do nothing;
              get diagnostics v_rows = row_count;

              if v_rows = 0 then
                v_status := 'duplicate';
              else
                v_status := 'accepted';
                if v_type = 'activity_started' then
                  update public.play_sessions set started_device_at = least(coalesce(started_device_at, v_dev_time), v_dev_time)
                   where id = v_session;
                elsif v_type = 'activity_ended' then
                  update public.play_sessions
                     set ended_device_at = v_dev_time, completed = (v_payload->>'completed')::boolean
                   where id = v_session;
                end if;
              end if;
            end if;
          end if;
        end if;
      end if;
    exception
      when data_exception or integrity_constraint_violation then
        v_status := 'rejected'; v_reason := 'invalid_payload';
    end;

    if v_status = 'accepted' then n_acc := n_acc + 1;
    elsif v_status = 'duplicate' then n_dup := n_dup + 1;
    else
      n_rej := n_rej + 1;
      v_counts := jsonb_set(v_counts, array[v_reason], to_jsonb(coalesce((v_counts->>v_reason)::int, 0) + 1));
    end if;
    v_results := v_results || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                   'eventId', coalesce(v_id::text, v_ev->>'eventId'), 'status', v_status, 'reason', v_reason)));
  end loop;

  if v_device.id is not null and v_device.revoked_at is null and private.is_member(v_device.center_id) then
    update public.devices
       set last_sync_at = now(), last_seen_at = now(),
           pending_events_reported = coalesce(p_pending_after, pending_events_reported)
     where id = v_device.id;
  end if;

  if n_rej > 0 then   -- counts per reason only, never the payload (docs/11 §18)
    perform private.write_audit(v_device.center_id, 'ingest.rejected', 'result_events', null, null,
                                jsonb_build_object('rejected', n_rej, 'reasons', v_counts,
                                                   'deviceId', p_device_id), null, 'app');
  end if;

  return jsonb_build_object('accepted', n_acc, 'duplicate', n_dup, 'rejected', n_rej, 'results', v_results);
end $$;

------------------------------------------------------------------------------
-- guardian_completion (D26): done / not done per assignment and local day,
-- home context, no free practice. No accuracy, hints, times or skill figures.
------------------------------------------------------------------------------
create function public.guardian_completion(p_child uuid, p_from date, p_to date)
returns table (assignment_id uuid, local_day date, completed boolean)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not (private.is_linked_guardian(p_child) or private.is_assigned_specialist(p_child)) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 366 then
    raise exception 'invalid date range' using errcode = '22023';
  end if;
  return query
    select s.assignment_id, d.local_day, bool_or(coalesce(s.completed, false))
    from public.play_sessions s
    cross join lateral (select ((coalesce(s.started_device_at, s.ended_device_at, s.server_received_at)
                                 at time zone 'UTC') + make_interval(mins => s.device_tz_offset_min))::date
                               as local_day) d
    where s.child_id = p_child and s.context = 'home' and not s.is_free_practice
      and s.assignment_id is not null and d.local_day between p_from and p_to
    group by s.assignment_id, d.local_day
    order by d.local_day, s.assignment_id;
end $$;

------------------------------------------------------------------------------
-- admin_read_child_clinical (D32, D41): the only admin path to clinical data.
-- Purpose from public.clinical_read_purposes; 'other' requires a note.
-- The audit row and the read happen in one transaction.
------------------------------------------------------------------------------
create function public.admin_read_child_clinical(p_child uuid, p_purpose text, p_purpose_note text default null)
returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_center uuid;
  v_requires_note boolean;
  v_note text := nullif(trim(coalesce(p_purpose_note, '')), '');
begin
  v_center := private.child_center(p_child);
  if v_center is null or not private.has_role(v_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  select p.requires_note into v_requires_note
  from public.clinical_read_purposes p where p.code = p_purpose and p.status = 'active';
  if v_requires_note is null then
    raise exception 'purpose must be chosen from the list' using errcode = '22023';
  end if;
  if v_requires_note and v_note is null then
    raise exception 'purpose "other" needs a note' using errcode = '22023';
  end if;
  if length(v_note) > 500 then
    raise exception 'purpose note too long (max 500)' using errcode = '22023';
  end if;

  perform private.write_audit(v_center, 'clinical.read', 'children', p_child::text, p_child,
                              jsonb_strip_nulls(jsonb_build_object('purposeNote', v_note)),
                              p_purpose, 'dashboard');

  return jsonb_build_object(
    'profile',           (select coalesce(jsonb_agg(to_jsonb(e) order by e.created_at), '[]') from public.developmental_profile_entries e where e.child_id = p_child),
    'assessments',       (select coalesce(jsonb_agg(to_jsonb(a) order by a.assessed_on), '[]') from public.assessment_records a where a.child_id = p_child),
    'observations',      (select coalesce(jsonb_agg(to_jsonb(o) order by o.observed_on), '[]') from public.observations o where o.child_id = p_child),
    'staffSuggestions',  (select coalesce(jsonb_agg(to_jsonb(s) order by s.computed_at), '[]') from public.staff_suggestions s where s.child_id = p_child),
    'reviewMarks',       (select coalesce(jsonb_agg(to_jsonb(r) order by r.created_at), '[]') from public.review_marks r where r.child_id = p_child),
    'plans',             (select coalesce(jsonb_agg(to_jsonb(p) order by p.created_at), '[]') from public.plans p where p.child_id = p_child),
    'planVersions',      (select coalesce(jsonb_agg(to_jsonb(v) order by v.created_at), '[]') from public.plan_versions v where v.child_id = p_child),
    'goals',             (select coalesce(jsonb_agg(to_jsonb(g) order by g.created_at), '[]') from public.goals g where g.child_id = p_child),
    'assignments',       (select coalesce(jsonb_agg(to_jsonb(a) order by a.created_at), '[]') from public.assignments a where a.child_id = p_child),
    'assignmentHistory', (select coalesce(jsonb_agg(to_jsonb(h) order by h.changed_at), '[]') from public.assignment_history h where h.child_id = p_child),
    'releases',          (select coalesce(jsonb_agg(to_jsonb(r) order by r.released_at), '[]') from public.releases r where r.child_id = p_child),
    'parentReports',     (select coalesce(jsonb_agg(to_jsonb(r) order by r.reported_for_date), '[]') from public.parent_reports r where r.child_id = p_child),
    'playSessions',      (select coalesce(jsonb_agg(to_jsonb(s) order by s.started_device_at), '[]') from public.play_sessions s where s.child_id = p_child),
    'skillSummaries',    (select coalesce(jsonb_agg(to_jsonb(s) order by s.day), '[]') from public.skill_summaries s where s.child_id = p_child)
  );
end $$;

------------------------------------------------------------------------------
-- Specialist PIN (D42): bcrypt hash on the server, never plaintext, never readable.
-- [Assumption] 4–8 digits; 5 wrong tries lock the PIN until a new one is set
-- from a fully signed-in session.
------------------------------------------------------------------------------
create function private.pin_center(p_center uuid) returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare v_center uuid; v_count int;
begin
  if p_center is not null then
    if not private.has_role(p_center, 'specialist') then
      raise exception 'not allowed' using errcode = '42501';
    end if;
    return p_center;
  end if;
  select min(m.center_id::text)::uuid, count(*) into v_center, v_count
  from public.memberships m
  where m.user_id = (select auth.uid()) and m.role = 'specialist' and m.revoked_at is null;
  if v_count = 0 then raise exception 'not allowed' using errcode = '42501'; end if;
  if v_count > 1 then raise exception 'center required' using errcode = '22023'; end if;
  return v_center;
end $$;

create function public.set_staff_pin(p_pin text, p_center uuid default null)
returns void
language plpgsql volatile security definer set search_path = '' as $$
declare v_center uuid := private.pin_center(p_center);
begin
  if p_pin is null or p_pin !~ '^[0-9]{4,8}$' then
    raise exception 'PIN must be 4 to 8 digits' using errcode = '22023';
  end if;
  if p_pin ~ '^(.)\1+$' then
    raise exception 'PIN too simple' using errcode = '22023';
  end if;
  insert into private.staff_pins (user_id, center_id, pin_hash, failed_attempts, locked_at, updated_at)
  values ((select auth.uid()), v_center, extensions.crypt(p_pin, extensions.gen_salt('bf', 10)), 0, null, now())
  on conflict (user_id, center_id) do update
    set pin_hash = excluded.pin_hash, failed_attempts = 0, locked_at = null, updated_at = now();
  perform private.write_audit(v_center, 'pin.set', 'staff_pins', (select auth.uid())::text, null);
end $$;

create function public.verify_staff_pin(p_pin text, p_center uuid default null)
returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_center uuid := private.pin_center(p_center);
  v_row private.staff_pins%rowtype;
  c_max constant int := 5;
begin
  select * into v_row from private.staff_pins sp
  where sp.user_id = (select auth.uid()) and sp.center_id = v_center
  for update;
  if v_row.user_id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_set');
  end if;
  if v_row.locked_at is not null then
    return jsonb_build_object('ok', false, 'reason', 'locked', 'attemptsLeft', 0);
  end if;
  if p_pin is not null and v_row.pin_hash = extensions.crypt(p_pin, v_row.pin_hash) then
    update private.staff_pins set failed_attempts = 0
     where user_id = v_row.user_id and center_id = v_center;
    return jsonb_build_object('ok', true);
  end if;
  update private.staff_pins
     set failed_attempts = failed_attempts + 1,
         locked_at = case when failed_attempts + 1 >= c_max then now() end
   where user_id = v_row.user_id and center_id = v_center;
  if v_row.failed_attempts + 1 >= c_max then
    perform private.write_audit(v_center, 'pin.locked', 'staff_pins', v_row.user_id::text, null);
    return jsonb_build_object('ok', false, 'reason', 'locked', 'attemptsLeft', 0);
  end if;
  return jsonb_build_object('ok', false, 'reason', 'wrong_pin', 'attemptsLeft', c_max - v_row.failed_attempts - 1);
end $$;

------------------------------------------------------------------------------
-- review_activity (docs/18 §2–3): reviewer (specialist) approves or requests changes;
-- publisher (admin) publishes and retires. draft/in_review moves belong to the import.
------------------------------------------------------------------------------
create function public.review_activity(p_activity text, p_version integer, p_to public.review_status,
                                       p_comment text default null, p_checklist jsonb default '{}'::jsonb,
                                       p_reviewer_role text default null)
returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  v public.activity_versions%rowtype;
  v_need public.app_role;
begin
  select * into v from public.activity_versions av
  where av.activity_id = p_activity and av.version = p_version for update;
  if v.activity_id is null then
    raise exception 'unknown activity version' using errcode = '22023';
  end if;

  if (v.review_status, p_to) in (('in_review','approved'), ('in_review','changes_requested'),
                                 ('approved','changes_requested')) then
    v_need := 'specialist';     -- clinical approval is never an admin act alone (docs/18 §3)
  elsif (v.review_status, p_to) in (('approved','published'), ('published','retired')) then
    v_need := 'admin';
  else
    raise exception 'review status cannot move from % to % here', v.review_status, p_to using errcode = '23514';
  end if;

  if not (case when v.center_id is null then private.has_role_anywhere(v_need)
               else private.has_role(v.center_id, v_need) end) then
    raise exception 'not allowed' using errcode = '42501';
  end if;

  update public.activity_versions
     set review_status = p_to,
         approved_by  = case when p_to = 'approved'  then (select auth.uid()) else approved_by end,
         approved_at  = case when p_to = 'approved'  then now() else approved_at end,
         published_by = case when p_to = 'published' then (select auth.uid()) else published_by end,
         published_at = case when p_to = 'published' then now() else published_at end
   where activity_id = p_activity and version = p_version;

  insert into public.content_reviews (activity_id, version, from_status, to_status, reviewer_role,
                                      checklist, actor_id, comment)
  values (p_activity, p_version, v.review_status, p_to,
          coalesce(p_reviewer_role, case when v_need = 'admin' then 'publisher' else 'clinical' end),
          coalesce(p_checklist, '{}'::jsonb), (select auth.uid()), p_comment);

  perform private.write_audit(v.center_id,
            case when p_to = 'published' then 'content.published' else 'content.status_changed' end,
            'activity_versions', p_activity || '/' || p_version, null,
            jsonb_build_object('from', v.review_status, 'to', p_to), null, 'dashboard');
end $$;

------------------------------------------------------------------------------
-- save_plan_change (docs/11 §9.1, FR-PL-04/07): optimistic lock + immutable snapshot.
-- [Assumption] Goal/assignment rows are written directly by the assigned specialist
-- first; this call freezes the result as a new plan version.
------------------------------------------------------------------------------
create function public.save_plan_change(p_plan uuid, p_expected_row_version integer, p_reason text)
returns integer
language plpgsql volatile security definer set search_path = '' as $$
declare
  p public.plans%rowtype;
  v_no integer;
begin
  select * into p from public.plans pl where pl.id = p_plan for update;
  if p.id is null or not private.is_assigned_specialist(p.child_id) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p.row_version <> p_expected_row_version then
    raise exception 'plan changed by someone else (row_version % <> %)', p.row_version, p_expected_row_version
      using errcode = '40001';
  end if;
  v_no := p.current_version_no + 1;
  insert into public.plan_versions (center_id, plan_id, child_id, version_no, reason, snapshot, author_id)
  values (p.center_id, p.id, p.child_id, v_no, p_reason,
          jsonb_build_object(
            'plan', to_jsonb(p),
            'goals', (select coalesce(jsonb_agg(to_jsonb(g) order by g.created_at), '[]') from public.goals g where g.plan_id = p.id),
            'assignments', (select coalesce(jsonb_agg(to_jsonb(a) order by a.order_index, a.created_at), '[]')
                            from public.assignments a where a.plan_id = p.id)),
          (select auth.uid()));
  update public.plans set current_version_no = v_no where id = p.id;
  perform private.write_audit(p.center_id, 'plan.version_created', 'plans', p.id::text, p.child_id,
                              jsonb_build_object('versionNo', v_no), null, 'dashboard');
  return v_no;
end $$;

------------------------------------------------------------------------------
-- log_profile_access (docs/11 §18): cooperative 'profile.opened' row for staff.
------------------------------------------------------------------------------
create function public.log_profile_access(p_child uuid)
returns void
language plpgsql volatile security definer set search_path = '' as $$
begin
  if not (private.is_assigned_specialist(p_child) or private.is_child_admin(p_child)) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  perform private.write_audit(private.child_center(p_child), 'profile.opened', 'children',
                              p_child::text, p_child, '{}'::jsonb, null, 'dashboard');
end $$;

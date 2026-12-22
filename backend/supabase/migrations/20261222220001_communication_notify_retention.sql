-- BK-030 · Communication: notifications (A08), retention, export and grants.
--
-- 1. New notification kinds announcement, message, appointment, document (a form counts as a
--    document) through the BK-087 mechanism: kind and IDs only, never a text or a name.
--    One preference for all four: guardian_notification_prefs.center_contact.
-- 2. Retention: one period `communicationDays` for messages, appointments, announcements,
--    documents and forms [Assumption – pending D7]; still a dry run (BK-091).
-- 3. The export on request (BK-091) also holds the child's messages, appointments, documents
--    and form answers.
-- 4. Grants of 20261222220000_communication.sql.
-- The functions of BK-087 and BK-091 are repeated here with only these additions.

------------------------------------------------------------------------------
-- 1. Notifications
------------------------------------------------------------------------------
alter table public.guardian_notifications drop constraint guardian_notifications_kind_check;
alter table public.guardian_notifications add constraint guardian_notifications_kind_check
  check (kind in ('home_activity', 'plan_changed', 'note_shared', 'progress_shared',
                  'announcement', 'message', 'appointment', 'document'));
alter table public.guardian_notifications drop constraint guardian_notifications_target_table_check;
alter table public.guardian_notifications add constraint guardian_notifications_target_table_check
  check (target_table in ('assignments', 'plan_versions', 'releases', 'comm_announcements', 'comm_messages',
                          'comm_appointments', 'comm_documents', 'comm_forms'));
alter table public.guardian_notification_prefs add column center_contact boolean not null default true;

create or replace function private.notify_guardians(p_child uuid, p_kind text, p_target_table text, p_target uuid)
returns integer
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_rows integer;
begin
  insert into public.guardian_notifications (center_id, child_id, guardian_user_id, kind, target_table, target_id)
  select c.center_id, c.id, gl.guardian_user_id, p_kind, p_target_table, p_target
  from public.children c
  join public.guardian_links gl on gl.child_id = c.id and gl.unlinked_at is null
  join public.memberships m on m.user_id = gl.guardian_user_id and m.center_id = c.center_id
                           and m.role = 'guardian' and m.revoked_at is null
  left join public.guardian_notification_prefs np on np.guardian_user_id = gl.guardian_user_id
  where c.id = p_child and c.status = 'active'
    and case p_kind
          when 'home_activity'   then coalesce(np.home_activities, true)
          when 'plan_changed'    then coalesce(np.plan_changes, true)
          when 'note_shared'     then coalesce(np.notes_shared, true)
          when 'progress_shared' then coalesce(np.progress_shared, true)
          when 'message'         then coalesce(np.center_contact, true)
          when 'appointment'     then coalesce(np.center_contact, true)
          else false
        end
    -- One unread "new message" per child is enough: no pile of notifications.
    and not (p_kind = 'message' and exists (
          select 1 from public.guardian_notifications n
          where n.guardian_user_id = gl.guardian_user_id and n.child_id = c.id
            and n.kind = 'message' and n.read_at is null));
  get diagnostics v_rows = row_count;
  return v_rows;
end $$;

-- One row per guardian of the center ([p_children] null) or of the chosen children, also when
-- several of their children are meant.
create function private.comm_notify_audience(p_center uuid, p_children uuid[], p_kind text, p_target_table text, p_target uuid)
returns void
language sql volatile security definer set search_path = '' as $$
  insert into public.guardian_notifications (center_id, child_id, guardian_user_id, kind, target_table, target_id)
  select distinct on (gl.guardian_user_id) c.center_id, c.id, gl.guardian_user_id, p_kind, p_target_table, p_target
  from public.children c
  join public.guardian_links gl on gl.child_id = c.id and gl.unlinked_at is null
  join public.memberships m on m.user_id = gl.guardian_user_id and m.center_id = c.center_id
                           and m.role = 'guardian' and m.revoked_at is null
  left join public.guardian_notification_prefs np on np.guardian_user_id = gl.guardian_user_id
  where c.center_id = p_center and c.status = 'active' and (p_children is null or c.id = any (p_children))
    and coalesce(np.center_contact, true)
  order by gl.guardian_user_id, gl.linked_at, c.id;
$$;

create or replace function public.guardian_notifications(p_limit integer default 50)
returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null or not private.has_role_anywhere('guardian') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_limit is null or p_limit < 1 or p_limit > 200 then
    raise exception 'invalid limit' using errcode = '22023';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id', r.id, 'childRef', r.child_id, 'kind', r.kind, 'targetId', r.target_id,
             'createdAt', r.created_at, 'read', r.read_at is not null) order by r.created_at desc, r.id)
    from (
      select n.* from public.guardian_notifications n
      where n.guardian_user_id = v_uid
        and exists (select 1 from public.guardian_links gl
                    where gl.child_id = n.child_id and gl.guardian_user_id = v_uid and gl.unlinked_at is null)
        and not exists (select 1 from public.releases rl
                        where n.target_table = 'releases' and rl.id = n.target_id and rl.revoked_at is not null)
        and not exists (select 1 from public.assignments a
                        where n.target_table = 'assignments' and a.id = n.target_id
                          and a.status in ('ended', 'replaced'))
        and not exists (select 1 from public.comm_announcements ca
                        where n.target_table = 'comm_announcements' and ca.id = n.target_id and ca.status <> 'published')
        and not exists (select 1 from public.comm_documents cd
                        where n.target_table = 'comm_documents' and cd.id = n.target_id and cd.status <> 'shared')
        and not exists (select 1 from public.comm_forms cf
                        where n.target_table = 'comm_forms' and cf.id = n.target_id and cf.status <> 'published')
      order by n.created_at desc, n.id
      limit p_limit) r), '[]'::jsonb);
end $$;

create or replace function private.notification_prefs_json(p public.guardian_notification_prefs)
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'homeActivities', p.home_activities, 'planChanges', p.plan_changes,
    'notesShared', p.notes_shared, 'progressShared', p.progress_shared, 'centerContact', p.center_contact,
    'pushEnabled', p.push_enabled, 'quietEnabled', p.quiet_enabled,
    'quietStart', to_char(p.quiet_start, 'HH24:MI'), 'quietEnd', to_char(p.quiet_end, 'HH24:MI'));
$$;

create or replace function public.guardian_notification_prefs()
returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_uid  uuid := (select auth.uid());
  v_pref public.guardian_notification_prefs;
begin
  if v_uid is null or not private.has_role_anywhere('guardian') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  select * into v_pref from public.guardian_notification_prefs where guardian_user_id = v_uid;
  if not found then
    v_pref := row(v_uid, true, true, true, true, false, true, '20:00'::time, '08:00'::time, now(), true);
  end if;
  return private.notification_prefs_json(v_pref);
end $$;

create or replace function public.guardian_set_notification_prefs(p_prefs jsonb)
returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid   uuid := (select auth.uid());
  v_pref  public.guardian_notification_prefs;
  v_key   text;
begin
  if v_uid is null or not private.has_role_anywhere('guardian') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_prefs is null or jsonb_typeof(p_prefs) <> 'object' then
    raise exception 'preferences must be an object' using errcode = '22023';
  end if;
  for v_key in select jsonb_object_keys(p_prefs) loop
    if v_key not in ('homeActivities', 'planChanges', 'notesShared', 'progressShared', 'centerContact',
                     'pushEnabled', 'quietEnabled', 'quietStart', 'quietEnd') then
      raise exception 'unknown preference %', v_key using errcode = '22023';
    end if;
    if v_key in ('quietStart', 'quietEnd') then
      if jsonb_typeof(p_prefs->v_key) <> 'string' or (p_prefs->>v_key) !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' then
        raise exception 'time must be HH:MM' using errcode = '22023';
      end if;
    elsif jsonb_typeof(p_prefs->v_key) <> 'boolean' then
      raise exception 'preference % must be true or false', v_key using errcode = '22023';
    end if;
  end loop;

  insert into public.guardian_notification_prefs (guardian_user_id) values (v_uid)
  on conflict (guardian_user_id) do nothing;
  update public.guardian_notification_prefs np set
    home_activities = coalesce((p_prefs->>'homeActivities')::boolean, np.home_activities),
    plan_changes    = coalesce((p_prefs->>'planChanges')::boolean, np.plan_changes),
    notes_shared    = coalesce((p_prefs->>'notesShared')::boolean, np.notes_shared),
    progress_shared = coalesce((p_prefs->>'progressShared')::boolean, np.progress_shared),
    center_contact  = coalesce((p_prefs->>'centerContact')::boolean, np.center_contact),
    push_enabled    = coalesce((p_prefs->>'pushEnabled')::boolean, np.push_enabled),
    quiet_enabled   = coalesce((p_prefs->>'quietEnabled')::boolean, np.quiet_enabled),
    quiet_start     = coalesce((p_prefs->>'quietStart')::time, np.quiet_start),
    quiet_end       = coalesce((p_prefs->>'quietEnd')::time, np.quiet_end),
    updated_at      = now()
   where np.guardian_user_id = v_uid
  returning * into v_pref;
  return private.notification_prefs_json(v_pref);
exception
  when check_violation then
    raise exception 'quiet hours must not start and end at the same time' using errcode = '22023';
end $$;

------------------------------------------------------------------------------
-- 2. Retention
------------------------------------------------------------------------------
create or replace function private.retention_defaults() returns jsonb
language sql immutable set search_path = '' as $$
  select jsonb_build_object(
    'resultsDaysAfterDeactivation', 730,
    'clinicalDaysAfterDeactivation', 1825,
    'auditLogDays', 1095,
    'exportFilesDays', 7,
    'invitationsDays', 30,
    'notificationsDays', 180,
    'communicationDays', 730);       -- [Assumption – pending D7]
$$;

create or replace function public.run_retention(p_center uuid, p_dry_run boolean default true) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid       uuid := (select auth.uid());
  v_policy    jsonb;
  v_now       timestamptz := now();
  v_results   interval;
  v_clinical  interval;
  v_audit     interval;
  v_exports   interval;
  v_invites   interval;
  v_notes     interval;
  v_comm      interval;
  v_items     jsonb;
  v_counts    jsonb;
  v_dry       boolean := coalesce(p_dry_run, true);
begin
  if p_center is null or (v_uid is not null and not private.has_role(p_center, 'admin')) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if not v_dry and not private.retention_deletion_enabled() then
    raise exception 'retention deletion is disabled until D7 is decided' using errcode = '55000';
  end if;
  if not v_dry and v_uid is null then
    -- Deletion requests need a requesting person; the server job only reports.
    raise exception 'a real run needs an admin' using errcode = '42501';
  end if;

  v_policy   := private.retention_policy(p_center);
  v_results  := make_interval(days => (v_policy->>'resultsDaysAfterDeactivation')::int);
  v_clinical := make_interval(days => (v_policy->>'clinicalDaysAfterDeactivation')::int);
  v_audit    := make_interval(days => (v_policy->>'auditLogDays')::int);
  v_exports  := make_interval(days => (v_policy->>'exportFilesDays')::int);
  v_invites  := make_interval(days => (v_policy->>'invitationsDays')::int);
  v_notes    := make_interval(days => (v_policy->>'notificationsDays')::int);
  v_comm     := make_interval(days => (v_policy->>'communicationDays')::int);

  v_counts := jsonb_build_object(
    'results', (select count(*) from public.children c
                where c.center_id = p_center and c.status = 'deactivated'
                  and c.deactivated_at < v_now - v_results
                  and exists (select 1 from public.play_sessions s where s.child_id = c.id)),
    'clinical', (select count(*) from public.children c
                 where c.center_id = p_center and c.status = 'deactivated'
                   and c.deactivated_at < v_now - v_clinical),
    'auditLog', (select count(*) from public.audit_log l
                 where l.center_id = p_center and l.occurred_at < v_now - v_audit),
    'exportFiles', (select count(*) from public.export_requests x
                    where x.center_id = p_center and x.status = 'ready'
                      and coalesce(x.expires_at, x.requested_at + v_exports) < v_now),
    'invitations', (select count(*) from public.invitations i
                    where i.center_id = p_center and i.email is not null
                      and ((i.used_at is not null and i.used_at < v_now - v_invites)
                           or (i.used_at is null and i.expires_at < v_now - v_invites))),
    'notifications', (select count(*) from public.guardian_notifications n
                      where n.center_id = p_center and n.created_at < v_now - v_notes),
    'communication', (
        (select count(*) from public.comm_messages m where m.center_id = p_center and m.created_at < v_now - v_comm)
      + (select count(*) from public.comm_appointments t where t.center_id = p_center and t.starts_at < v_now - v_comm)
      + (select count(*) from public.comm_announcements a where a.center_id = p_center and a.updated_at < v_now - v_comm)
      + (select count(*) from public.comm_documents d where d.center_id = p_center
           and (d.created_at < v_now - v_comm or (d.status = 'uploading' and d.created_at < v_now - interval '1 day')))
      + (select count(*) from public.comm_forms f where f.center_id = p_center and f.updated_at < v_now - v_comm)));

  if not v_dry then
    insert into public.deletion_requests (center_id, child_id, requested_by, scope, reason_code)
    select c.center_id, c.id, v_uid,
           case when c.deactivated_at < v_now - v_clinical then 'all_child_data' else 'results_only' end,
           'retention_period'
    from public.children c
    where c.center_id = p_center and c.status = 'deactivated'
      and (c.deactivated_at < v_now - v_clinical
           or (c.deactivated_at < v_now - v_results
               and exists (select 1 from public.play_sessions s where s.child_id = c.id)))
      and not exists (select 1 from public.deletion_requests d
                      where d.child_id = c.id and d.status in ('requested', 'approved'));
    update public.export_requests x set status = 'expired'
     where x.center_id = p_center and x.status = 'ready'
       and coalesce(x.expires_at, x.requested_at + v_exports) < v_now;
    update public.invitations i set email = null
     where i.center_id = p_center and i.email is not null
       and ((i.used_at is not null and i.used_at < v_now - v_invites)
            or (i.used_at is null and i.expires_at < v_now - v_invites));
    delete from public.guardian_notifications n
     where n.center_id = p_center and n.created_at < v_now - v_notes;
    -- The storage cleanup of the server removes the files whose document row is gone.
    delete from public.comm_messages m where m.center_id = p_center and m.created_at < v_now - v_comm;
    delete from public.comm_appointments t where t.center_id = p_center and t.starts_at < v_now - v_comm;
    delete from public.comm_announcements a where a.center_id = p_center and a.updated_at < v_now - v_comm;
    delete from public.comm_documents d where d.center_id = p_center
       and (d.created_at < v_now - v_comm or (d.status = 'uploading' and d.created_at < v_now - interval '1 day'));
    delete from public.comm_form_answers fa using public.comm_forms f
     where fa.form_id = f.id and f.center_id = p_center and f.updated_at < v_now - v_comm;
    delete from public.comm_forms f where f.center_id = p_center and f.updated_at < v_now - v_comm;
    perform set_config('binaa.maintenance', 'on', true);
    delete from public.audit_log l where l.center_id = p_center and l.occurred_at < v_now - v_audit;
    perform set_config('binaa.maintenance', '', true);
  end if;

  select jsonb_agg(jsonb_build_object(
           'dataType', k.key,
           'days', (v_policy->>(case k.key
                      when 'results' then 'resultsDaysAfterDeactivation'
                      when 'clinical' then 'clinicalDaysAfterDeactivation'
                      else k.key || 'Days' end))::int,
           'candidates', (k.value)::bigint) order by k.ord)
    into v_items
  from jsonb_each(v_counts) with ordinality as k(key, value, ord);

  perform private.write_audit(p_center, case when v_dry then 'retention.dry_run' else 'retention.executed' end,
                              'center_settings', p_center::text, null,
                              jsonb_build_object('counts', v_counts), null,
                              case when v_uid is null then 'edge_function' else 'dashboard' end);

  return jsonb_build_object(
    'dryRun', v_dry,
    'deletionEnabled', private.retention_deletion_enabled(),
    'ranAt', v_now,
    'policy', v_policy,
    'items', coalesce(v_items, '[]'::jsonb));
end $$;

------------------------------------------------------------------------------
-- 3. Export on request
------------------------------------------------------------------------------
create or replace function public.admin_export_child_data(p_child uuid) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_center uuid := private.child_center(p_child);
  v_days   integer;
  v_id     uuid;
  v_data   jsonb;
begin
  if v_center is null or not private.has_role(v_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  v_days := (private.retention_policy(v_center)->>'exportFilesDays')::int;

  v_data := jsonb_build_object(
    'child', (select to_jsonb(c) - 'center_id' from public.children c where c.id = p_child),
    'guardianLinks', (select coalesce(jsonb_agg(jsonb_build_object(
                        'guardianUserId', gl.guardian_user_id, 'linkedAt', gl.linked_at,
                        'unlinkedAt', gl.unlinked_at)), '[]'::jsonb)
                      from public.guardian_links gl where gl.child_id = p_child),
    'consentRecords', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                       from public.consent_records x where x.child_id = p_child),
    'comfortSettings', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                        from public.child_comfort_settings x where x.child_id = p_child),
    'accommodations', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                       from public.child_accommodations x where x.child_id = p_child),
    'plans', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
              from public.plans x where x.child_id = p_child),
    'planVersions', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                     from public.plan_versions x where x.child_id = p_child),
    'goals', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
              from public.goals x where x.child_id = p_child),
    'assignments', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                    from public.assignments x where x.child_id = p_child),
    'assessments', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                    from public.assessment_records x where x.child_id = p_child),
    'observations', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                     from public.observations x where x.child_id = p_child),
    'profileEntries', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                       from public.developmental_profile_entries x where x.child_id = p_child),
    'releases', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                 from public.releases x where x.child_id = p_child),
    'playSessions', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                     from public.play_sessions x where x.child_id = p_child),
    'resultEvents', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                     from public.result_events x where x.child_id = p_child),
    'trialFacts', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                   from public.trial_facts x where x.child_id = p_child),
    'parentReports', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                      from public.parent_reports x where x.child_id = p_child),
    'messages', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                      from public.comm_messages x where x.child_id = p_child),
    'appointments', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                      from public.comm_appointments x where x.child_id = p_child),
    'documents', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                      from public.comm_documents x where x.child_id = p_child),
    'formAnswers', (select coalesce(jsonb_agg(to_jsonb(x) - 'center_id'), '[]'::jsonb)
                      from public.comm_form_answers x where x.child_id = p_child));

  insert into public.export_requests (center_id, child_id, requested_by, status, expires_at)
  values (v_center, p_child, (select auth.uid()), 'ready', now() + make_interval(days => v_days))
  returning id into v_id;
  perform private.write_audit(v_center, 'data.exported', 'export_requests', v_id::text, p_child,
                              '{}'::jsonb, 'data_rights_request', 'dashboard');

  return jsonb_build_object(
    'exportId', v_id,
    'format', 'binaa-child-export-1',
    'exportedAt', now(),
    'expiresAt', now() + make_interval(days => v_days),
    'notice', 'practice data, not a diagnosis',
    'data', v_data);
end $$;

------------------------------------------------------------------------------
-- 4. Grants: nothing for anon; policies and RPCs for authenticated; internal helpers for nobody
------------------------------------------------------------------------------
do $$
declare
  f record;
begin
  for f in select p.oid::regprocedure as sig, n.nspname, p.proname
           from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where (n.nspname = 'private' and p.proname like 'comm\_%')
              or (n.nspname = 'public' and (p.proname like 'guardian\_comm\_%' or p.proname like 'staff\_comm\_%')) loop
    execute format('revoke all on function %s from public, anon, authenticated', f.sig);
    if f.nspname = 'public'
       or f.proname in ('comm_text_ok', 'comm_questions_ok', 'comm_is_center_guardian', 'comm_can_read_announcement',
                        'comm_can_read_shared', 'comm_can_read_file', 'comm_can_upload_file') then
      execute format('grant execute on function %s to authenticated', f.sig);
    end if;
  end loop;
end $$;
grant execute on all functions in schema public to service_role;

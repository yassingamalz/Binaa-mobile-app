-- BK-091 · Automated retention and data export (docs/09 NFR-PRIV-07 "Later" part;
-- docs/11 §17). D7 (hosting and data protection, legal check) is OPEN, so:
--
--   * every period below is [Assumption – pending D7]; each center can change them
--     (center_settings.retention, admin only, audited as center.settings_changed);
--   * the job runs as a DRY RUN by default: it counts what it would remove and writes an
--     audit row, nothing else;
--   * a real run is refused while private.retention_deletion_enabled() is false. It is
--     false until D7 is decided; turning it on is a new migration after the legal check.
--
-- 1. Policy: private.retention_defaults(), private.retention_policy(center),
--    public.admin_retention_policy(center), public.admin_set_retention_policy(center, json).
-- 2. Job: public.run_retention(center, dry_run default true). Admins call it from the
--    dashboard (dry run); a scheduled job (pg_cron / Edge Function with the service role,
--    [Unverified] until D7 picks the hosting) calls the same function.
-- 3. Export on request: public.admin_export_child_data(child): JSON of everything stored
--    about one child, an export_requests row (status ready, expiry from the policy) and
--    the audit row data.exported. The ZIP in bucket `exports` (docs/11 §17) is the Edge
--    Function's job [pending D7].

------------------------------------------------------------------------------
-- 1. Policy
------------------------------------------------------------------------------
-- Days per data type. ALL VALUES [Assumption – pending D7]; proposals only.
--   resultsDaysAfterDeactivation   play sessions, result events, trial facts, summaries of a
--                                  deactivated child -> deletion request (results only)
--   clinicalDaysAfterDeactivation  plans, observations, assessments, profile entries of a
--                                  deactivated child -> deletion request (all child data)
--   auditLogDays                   audit rows of the center
--   exportFilesDays                ready exports expire (docs/11 §17 suggests 7 days)
--   invitationsDays                e-mail of a used or expired invitation is cleared
--   notificationsDays              guardian notifications (BK-087)
create function private.retention_defaults() returns jsonb
language sql immutable set search_path = '' as $$
  select jsonb_build_object(
    'resultsDaysAfterDeactivation', 730,
    'clinicalDaysAfterDeactivation', 1825,
    'auditLogDays', 1095,
    'exportFilesDays', 7,
    'invitationsDays', 30,
    'notificationsDays', 180);
$$;

-- Hard switch: no retention run may remove anything until D7 is decided.
-- [Assumption – pending D7] Change only with a new migration after the legal check.
create function private.retention_deletion_enabled() returns boolean
language sql immutable set search_path = '' as $$
  select false;
$$;

-- Effective policy of a center: defaults, overridden by valid values of
-- center_settings.retention (positive whole days up to 10 years).
create function private.retention_policy(p_center uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select private.retention_defaults() || coalesce((
    select jsonb_object_agg(e.key, e.value)
    from public.center_settings cs, jsonb_each(cs.retention) e
    where cs.center_id = p_center
      and e.key in (select jsonb_object_keys(private.retention_defaults()))
      and jsonb_typeof(e.value) = 'number'
      and (e.value)::numeric between 1 and 3650
      and (e.value)::numeric = floor((e.value)::numeric)), '{}'::jsonb);
$$;

create function public.admin_retention_policy(p_center uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if p_center is null or not private.has_role(p_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return jsonb_build_object(
    'policy', private.retention_policy(p_center),
    'defaults', private.retention_defaults(),
    'overrides', coalesce((select cs.retention from public.center_settings cs where cs.center_id = p_center), '{}'::jsonb),
    'deletionEnabled', private.retention_deletion_enabled());
end $$;

-- Saves the center's periods. [p_policy] maps known keys to whole days (1 – 3650) or
-- null (back to the default). Unknown keys and other values are refused.
create function public.admin_set_retention_policy(p_center uuid, p_policy jsonb) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_key   text;
  v_value jsonb;
  v_new   jsonb := '{}'::jsonb;
begin
  if p_center is null or not private.has_role(p_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_policy is null or jsonb_typeof(p_policy) <> 'object' then
    raise exception 'policy must be an object' using errcode = '22023';
  end if;
  for v_key, v_value in select e.key, e.value from jsonb_each(p_policy) e loop
    if not private.retention_defaults() ? v_key then
      raise exception 'unknown retention key %', v_key using errcode = '22023';
    end if;
    if jsonb_typeof(v_value) = 'null' then
      continue;
    end if;
    if jsonb_typeof(v_value) <> 'number' or (v_value)::numeric < 1 or (v_value)::numeric > 3650
       or (v_value)::numeric <> floor((v_value)::numeric) then
      raise exception 'retention days must be a whole number from 1 to 3650' using errcode = '22023';
    end if;
    v_new := v_new || jsonb_build_object(v_key, v_value);
  end loop;
  update public.center_settings set retention = v_new where center_id = p_center;
  return public.admin_retention_policy(p_center);
end $$;

------------------------------------------------------------------------------
-- 2. Job
------------------------------------------------------------------------------
-- Counts the candidates of every data type; with p_dry_run = false (only when deletion is
-- enabled after D7) it also acts:
--   results / clinical  -> a deletion request (reason retention_period) per child, which
--                          then follows the deletion workflow of docs/11 §17 (admin approval)
--   exportFiles         -> status expired (the storage cleanup removes the file)
--   invitations         -> e-mail cleared
--   notifications       -> rows removed
--   auditLog            -> rows removed (maintenance mode, docs/11 §17)
-- Callers: an admin of the center, or a server job without a user (service role).
create function public.run_retention(p_center uuid, p_dry_run boolean default true) returns jsonb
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
                      where n.center_id = p_center and n.created_at < v_now - v_notes));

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
-- Everything stored about one child, for a family's request (NFR-PRIV-07). Admin only.
-- Scope [Assumption – pending D7]: the child record, guardian links, consent records,
-- settings, plans with versions, goals, assignments, clinical records the center keeps
-- (assessments, observations, profile entries), releases, play sessions, result events,
-- trial facts and parent reports. Staff-only suggestions and the audit log are left out.
create function public.admin_export_child_data(p_child uuid) returns jsonb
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
                      from public.parent_reports x where x.child_id = p_child));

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
-- Grants
------------------------------------------------------------------------------
revoke all on function private.retention_defaults() from public, anon;
revoke all on function private.retention_deletion_enabled() from public, anon;
revoke all on function private.retention_policy(uuid) from public, anon, authenticated;
revoke all on function public.admin_retention_policy(uuid) from public, anon;
revoke all on function public.admin_set_retention_policy(uuid, jsonb) from public, anon;
revoke all on function public.run_retention(uuid, boolean) from public, anon;
revoke all on function public.admin_export_child_data(uuid) from public, anon;
grant execute on function private.retention_defaults(), private.retention_deletion_enabled() to authenticated;
grant execute on function
  public.admin_retention_policy(uuid),
  public.admin_set_retention_policy(uuid, jsonb),
  public.run_retention(uuid, boolean),
  public.admin_export_child_data(uuid)
  to authenticated;
grant execute on all functions in schema public to service_role;

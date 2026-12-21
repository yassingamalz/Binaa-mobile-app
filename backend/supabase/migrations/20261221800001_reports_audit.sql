-- BK-088 · Reports (docs/08 FR-RP-04, FR-AD-06, FR-RP-05).
--
-- 1. public.admin_usage_report: the admin usage report of one center (W08 area): active
--    children, assignments, play sessions per place, devices and sync health, staff
--    accounts. Counts only: no per-skill result, accuracy, observation or other clinical
--    data (FR-RP-04 acceptance: "report contains no per-skill result").
-- 2. public.admin_audit_log: the audit log viewer (FR-AD-06; the log itself is NFR-SEC-09).
--    Newest first, paged by id, filtered by period, action prefix and child. Rows carry
--    IDs, field names and codes only (docs/11 §18, NFR-PRIV-04); the viewer adds the
--    display names an admin already sees elsewhere (staff, children of the center).
--
-- The printable child report (FR-RP-02) and the parent export (FR-RP-03) read existing
-- RPCs and tables (child_skill_results, goal_criteria_status, releases, guardian_overview):
-- no SQL of their own.

------------------------------------------------------------------------------
-- 1. Usage report
------------------------------------------------------------------------------
create function public.admin_usage_report(p_center uuid, p_from date, p_to date)
returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_from      timestamptz;
  v_to        timestamptz;
  v_threshold integer;
begin
  if p_center is null or not private.has_role(p_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 366 then
    raise exception 'invalid date range' using errcode = '22023';
  end if;
  v_from := p_from::timestamp at time zone 'UTC';
  v_to   := (p_to + 1)::timestamp at time zone 'UTC';
  v_threshold := coalesce((select cs.unsynced_threshold_hours from public.center_settings cs
                           where cs.center_id = p_center), 72);
  return jsonb_build_object(
    'from', p_from,
    'to', p_to,
    'children', (
      select jsonb_build_object(
        'active',          count(*) filter (where c.status = 'active'),
        'deactivated',     count(*) filter (where c.status = 'deactivated'),
        'deletionPending', count(*) filter (where c.status = 'deletion_pending'),
        'withActivePlan',  count(*) filter (where c.status = 'active' and exists (
                             select 1 from public.plans p where p.child_id = c.id and p.status = 'active')),
        'playedInPeriod',  count(*) filter (where exists (
                             select 1 from public.play_sessions s where s.child_id = c.id
                              and s.server_received_at >= v_from and s.server_received_at < v_to)))
      from public.children c where c.center_id = p_center),
    'assignments', (
      select jsonb_build_object(
        'active',          count(*) filter (where a.status = 'active'),
        'activeHome',      count(*) filter (where a.status = 'active' and a.place in ('home', 'both')),
        'activeCenter',    count(*) filter (where a.status = 'active' and a.place in ('center', 'both')),
        'paused',          count(*) filter (where a.status = 'paused'),
        'createdInPeriod', count(*) filter (where a.created_at >= v_from and a.created_at < v_to))
      from public.assignments a where a.center_id = p_center),
    'sessions', (
      select jsonb_build_object(
        'home',   count(*) filter (where s.context = 'home'),
        'center', count(*) filter (where s.context = 'center_session'))
      from public.play_sessions s
      where s.center_id = p_center and s.server_received_at >= v_from and s.server_received_at < v_to),
    'devices', (
      select jsonb_build_object(
        'active',            count(*),
        'home',              count(*) filter (where d.kind = 'home'),
        'centerTablets',     count(*) filter (where d.kind = 'center_tablet'),
        'notSynced',         count(*) filter (where d.last_sync_at is null
                                                 or d.last_sync_at < now() - make_interval(hours => v_threshold)),
        'withPendingEvents', count(*) filter (where coalesce(d.pending_events_reported, 0) > 0))
      from public.devices d where d.center_id = p_center and d.revoked_at is null),
    'sync', jsonb_build_object(
      'rejectedBatches', (select count(*) from public.audit_log l
                          where l.center_id = p_center and l.action = 'ingest.rejected'
                            and l.occurred_at >= v_from and l.occurred_at < v_to),
      'unsyncedThresholdHours', v_threshold),
    'staff', (
      select jsonb_build_object(
        'admins',      count(distinct m.user_id) filter (where m.role = 'admin'),
        'specialists', count(distinct m.user_id) filter (where m.role = 'specialist'),
        'guardians',   count(distinct m.user_id) filter (where m.role = 'guardian'))
      from public.memberships m join public.profiles p on p.id = m.user_id
      where m.center_id = p_center and m.revoked_at is null and p.status = 'active'));
end $$;

comment on function public.admin_usage_report(uuid, date, date) is
  'BK-088 FR-RP-04: admin usage report (counts only, no clinical data).';

------------------------------------------------------------------------------
-- 2. Audit log viewer
------------------------------------------------------------------------------
create function public.admin_audit_log(p_center uuid,
                                       p_from timestamptz default null,
                                       p_to timestamptz default null,
                                       p_action text default null,
                                       p_child uuid default null,
                                       p_before bigint default null,
                                       p_limit integer default 50)
returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if p_center is null or not private.has_role(p_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_limit is null or p_limit < 1 or p_limit > 200 then
    raise exception 'invalid limit' using errcode = '22023';
  end if;
  -- An action prefix such as 'auth.' or 'clinical.read': letters, dots, underscores only,
  -- so it can never act as a LIKE pattern.
  if p_action is not null and p_action !~ '^[a-z_.]{1,60}$' then
    raise exception 'invalid action filter' using errcode = '22023';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id',          r.id,
             'occurredAt',  r.occurred_at,
             'actorKind',   r.actor_kind,
             'actorName',   r.actor_name,
             'actorRoles',  to_jsonb(r.actor_roles),
             'action',      r.action,
             'targetTable', r.target_table,
             'targetId',    r.target_id,
             'childId',     r.child_id,
             'childName',   r.child_name,
             'purpose',     r.purpose,
             'client',      r.client,
             'details',     r.details) order by r.id desc)
    from (
      select l.id, l.occurred_at, l.actor_kind, l.actor_roles, l.action, l.target_table,
             l.target_id, l.child_id, l.purpose, l.client, l.details,
             p.display_name as actor_name,
             c.display_name as child_name
      from public.audit_log l
      left join public.profiles p on p.id = l.actor_id
      left join public.children c on c.id = l.child_id and c.center_id = l.center_id
      where l.center_id = p_center
        and (p_from is null or l.occurred_at >= p_from)
        and (p_to is null or l.occurred_at < p_to)
        and (p_action is null or left(l.action, length(p_action)) = p_action)
        and (p_child is null or l.child_id = p_child)
        and (p_before is null or l.id < p_before)
      order by l.id desc
      limit p_limit) r), '[]'::jsonb);
end $$;

comment on function public.admin_audit_log(uuid, timestamptz, timestamptz, text, uuid, bigint, integer) is
  'BK-088 FR-AD-06: audit log viewer for the admins of a center, newest first.';

------------------------------------------------------------------------------
-- Grants: admins call through authenticated; nothing for anon.
------------------------------------------------------------------------------
revoke all on function public.admin_usage_report(uuid, date, date) from public, anon;
revoke all on function public.admin_audit_log(uuid, timestamptz, timestamptz, text, uuid, bigint, integer)
  from public, anon;
grant execute on function
  public.admin_usage_report(uuid, date, date),
  public.admin_audit_log(uuid, timestamptz, timestamptz, text, uuid, bigint, integer)
  to authenticated;
grant execute on all functions in schema public to service_role;

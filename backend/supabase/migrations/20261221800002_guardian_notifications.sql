-- BK-087 · Guardian notifications, A08 (docs/08 FR-NT-02, FR-NT-03, FR-NT-04; D26).
--
-- 1. public.guardian_notifications: the in-app list of a guardian. One row per linked
--    guardian when a home activity is assigned, the active plan gets a new version, or the
--    specialist releases something (D26). A row holds codes and IDs only: kind, child id,
--    target id. No child name, no result, no free text: the app builds the words from ARB
--    keys, and a push preview (FR-NT-03) can never carry personal data.
-- 2. public.guardian_notification_prefs: what a guardian wants to hear about, whether push
--    is wanted, and quiet hours. Defaults [Assumption – pending D30/D7].
-- 3. Triggers on assignments, plan_versions and releases write the rows. Recipients are
--    guardians only (memberships role guardian, active link): never the child, never an
--    engagement nudge (FR-NT-04).
-- 4. RPCs for the app: list, mark read, read and save preferences.
--
-- Push delivery is NOT built here: it waits for D30 (store category) and D7 (hosting and
-- data protection). A future sender reads unread rows and the preferences (push wanted,
-- quiet hours) and sends a generic preview. [pending D30/D7]

------------------------------------------------------------------------------
-- 1. Tables
------------------------------------------------------------------------------
create table public.guardian_notifications (
  id                uuid primary key default gen_random_uuid(),
  center_id         uuid not null,
  child_id          uuid not null,
  guardian_user_id  uuid not null references public.profiles (id),
  kind              text not null check (kind in
                      ('home_activity', 'plan_changed', 'note_shared', 'progress_shared')),
  target_table      text not null check (target_table in ('assignments', 'plan_versions', 'releases')),
  target_id         uuid not null,
  created_at        timestamptz not null default now(),
  read_at           timestamptz,
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index guardian_notifications_inbox
  on public.guardian_notifications (guardian_user_id, created_at desc);
create index guardian_notifications_center
  on public.guardian_notifications (center_id, created_at);

comment on table public.guardian_notifications is
  'BK-087 A08: in-app notifications of guardians (codes and IDs only, no personal data in text).';

create table public.guardian_notification_prefs (
  guardian_user_id  uuid primary key references public.profiles (id) on delete cascade,
  home_activities   boolean not null default true,
  plan_changes      boolean not null default true,
  notes_shared      boolean not null default true,
  progress_shared   boolean not null default true,
  -- Push is off until the guardian turns it on and a sender exists [pending D30/D7].
  push_enabled      boolean not null default false,
  quiet_enabled     boolean not null default true,
  -- Local time of the guardian's phone [Assumption – pending D30/D7]: 20:00 – 08:00.
  quiet_start       time not null default '20:00',
  quiet_end         time not null default '08:00',
  updated_at        timestamptz not null default now(),
  check (quiet_start <> quiet_end)
);

comment on table public.guardian_notification_prefs is
  'BK-087 A08: notification preferences and quiet hours per guardian [Assumption – pending D30/D7].';

alter table public.guardian_notifications enable row level security;
alter table public.guardian_notification_prefs enable row level security;

-- A guardian reads only their own rows. Writes go through the functions below.
create policy guardian_reads_own_notifications on public.guardian_notifications
  for select to authenticated using (guardian_user_id = (select auth.uid()));
create policy guardian_reads_own_notification_prefs on public.guardian_notification_prefs
  for select to authenticated using (guardian_user_id = (select auth.uid()));

revoke all on public.guardian_notifications, public.guardian_notification_prefs from anon, authenticated;
grant select on public.guardian_notifications, public.guardian_notification_prefs to authenticated;
grant all on public.guardian_notifications, public.guardian_notification_prefs to service_role;

------------------------------------------------------------------------------
-- 2. Writing notifications
------------------------------------------------------------------------------
-- One row per guardian of [p_child] who holds the guardian role in the child's center and
-- has not turned the kind off. Returns the number of rows written.
create function private.notify_guardians(p_child uuid, p_kind text, p_target_table text, p_target uuid)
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
          else false
        end;
  get diagnostics v_rows = row_count;
  return v_rows;
end $$;

-- A new active home assignment (FR-NT-02 "new home activities assigned").
create function private.notify_assignment() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.status = 'active' and new.place in ('home', 'both') then
    perform private.notify_guardians(new.child_id, 'home_activity', 'assignments', new.id);
  end if;
  return null;
end $$;
create trigger assignments_notify after insert on public.assignments
  for each row execute function private.notify_assignment();

-- A new version of the active plan (FR-NT-02 "plan changed"). Drafts are not shown to
-- guardians, so their versions notify nobody.
create function private.notify_plan_version() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from public.plans p where p.id = new.plan_id and p.status = 'active') then
    perform private.notify_guardians(new.child_id, 'plan_changed', 'plan_versions', new.id);
  end if;
  return null;
end $$;
create trigger plan_versions_notify after insert on public.plan_versions
  for each row execute function private.notify_plan_version();

-- A release (D26): recommendations and notes open P04, summaries and goal progress P03.
create function private.notify_release() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.revoked_at is null then
    perform private.notify_guardians(
      new.child_id,
      case when new.kind in ('recommendation', 'observation') then 'note_shared' else 'progress_shared' end,
      'releases', new.id);
  end if;
  return null;
end $$;
create trigger releases_notify after insert on public.releases
  for each row execute function private.notify_release();

------------------------------------------------------------------------------
-- 3. RPCs of the app (A08)
------------------------------------------------------------------------------
-- The newest notifications of the signed-in guardian. A revoked release, an ended
-- assignment or an unlinked child no longer shows.
create function public.guardian_notifications(p_limit integer default 50)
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
      order by n.created_at desc, n.id
      limit p_limit) r), '[]'::jsonb);
end $$;

-- Marks [p_ids] (or every notification when null) of the signed-in guardian as read.
create function public.guardian_mark_notifications_read(p_ids uuid[] default null)
returns integer
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid  uuid := (select auth.uid());
  v_rows integer;
begin
  if v_uid is null or not private.has_role_anywhere('guardian') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  update public.guardian_notifications n set read_at = now()
   where n.guardian_user_id = v_uid and n.read_at is null
     and (p_ids is null or n.id = any (p_ids));
  get diagnostics v_rows = row_count;
  return v_rows;
end $$;

create function private.notification_prefs_json(p public.guardian_notification_prefs)
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'homeActivities', p.home_activities, 'planChanges', p.plan_changes,
    'notesShared', p.notes_shared, 'progressShared', p.progress_shared,
    'pushEnabled', p.push_enabled, 'quietEnabled', p.quiet_enabled,
    'quietStart', to_char(p.quiet_start, 'HH24:MI'), 'quietEnd', to_char(p.quiet_end, 'HH24:MI'));
$$;

-- The preferences of the signed-in guardian (defaults when never saved).
create function public.guardian_notification_prefs()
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
    v_pref := row(v_uid, true, true, true, true, false, true, '20:00'::time, '08:00'::time, now());
  end if;
  return private.notification_prefs_json(v_pref);
end $$;

-- Saves the preferences of the signed-in guardian. Keys of [p_prefs] are those of
-- guardian_notification_prefs(); a missing key keeps its value. Times as HH:MM.
create function public.guardian_set_notification_prefs(p_prefs jsonb)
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
    if v_key not in ('homeActivities', 'planChanges', 'notesShared', 'progressShared',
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
-- Grants
------------------------------------------------------------------------------
revoke all on function private.notify_guardians(uuid, text, text, uuid) from public, anon, authenticated;
revoke all on function private.notify_assignment() from public, anon, authenticated;
revoke all on function private.notify_plan_version() from public, anon, authenticated;
revoke all on function private.notify_release() from public, anon, authenticated;
revoke all on function private.notification_prefs_json(public.guardian_notification_prefs) from public, anon;
revoke all on function public.guardian_notifications(integer) from public, anon;
revoke all on function public.guardian_mark_notifications_read(uuid[]) from public, anon;
revoke all on function public.guardian_notification_prefs() from public, anon;
revoke all on function public.guardian_set_notification_prefs(jsonb) from public, anon;
grant execute on function private.notification_prefs_json(public.guardian_notification_prefs) to authenticated;
grant execute on function
  public.guardian_notifications(integer),
  public.guardian_mark_notifications_read(uuid[]),
  public.guardian_notification_prefs(),
  public.guardian_set_notification_prefs(jsonb)
  to authenticated;
grant execute on all functions in schema public to service_role;

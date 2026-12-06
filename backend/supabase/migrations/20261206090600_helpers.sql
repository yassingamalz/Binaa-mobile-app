-- BK-036 · Helper functions for RLS policies, triggers and RPCs.
-- Source: docs/11 §12.1. All: schema private, security definer, set search_path = ''.
-- Roles are read from tables, not from JWT claims, so a revoked membership loses access at once.

create function private.has_role(p_center uuid, p_role public.app_role) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.memberships m
                 where m.user_id = (select auth.uid()) and m.center_id = p_center
                   and m.role = p_role and m.revoked_at is null);
$$;

-- Any active role in the given center.
create function private.is_member(p_center uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.memberships m
                 where m.user_id = (select auth.uid()) and m.center_id = p_center
                   and m.revoked_at is null);
$$;

-- Holds the role in at least one center (global content, reviewers).
create function private.has_role_anywhere(p_role public.app_role) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.memberships m
                 where m.user_id = (select auth.uid()) and m.role = p_role and m.revoked_at is null);
$$;

create function private.is_assigned_specialist(p_child uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.case_assignments ca
                 join public.memberships m on m.user_id = ca.specialist_user_id
                  and m.center_id = ca.center_id and m.role = 'specialist' and m.revoked_at is null
                 where ca.child_id = p_child and ca.ended_at is null
                   and ca.specialist_user_id = (select auth.uid()));
$$;

create function private.is_linked_guardian(p_child uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.guardian_links gl
                 join public.memberships m on m.user_id = gl.guardian_user_id
                  and m.center_id = gl.center_id and m.role = 'guardian' and m.revoked_at is null
                 where gl.child_id = p_child and gl.unlinked_at is null
                   and gl.guardian_user_id = (select auth.uid()));
$$;

create function private.child_center(p_child uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select c.center_id from public.children c where c.id = p_child;
$$;

create function private.is_child_admin(p_child uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select private.has_role(private.child_center(p_child), 'admin');
$$;

create function private.child_active(p_child uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.children c where c.id = p_child and c.status = 'active');
$$;

-- At least one currently linked guardian whose latest record for the required purpose
-- is 'given'. Required purposes and "one or all guardians": [Assumption – pending D7] (docs/11 Q4).
create function private.has_active_consent(p_child uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from (
      select distinct on (cr.guardian_user_id, ct.purpose) cr.action, cr.guardian_user_id
      from public.consent_records cr
      join public.consent_texts ct on ct.id = cr.consent_text_id
      where cr.child_id = p_child and ct.purpose = 'processing_play_data'
      order by cr.guardian_user_id, ct.purpose, cr.recorded_at desc, cr.id desc) latest
    join public.guardian_links gl on gl.child_id = p_child
         and gl.guardian_user_id = latest.guardian_user_id and gl.unlinked_at is null
    where latest.action = 'given');
$$;

-- Profiles the caller may read besides their own (docs/11 §12.3):
--  admin: members of their centers; specialist: colleagues in their centers and
--  guardians of their assigned children; guardian: specialists assigned to their
--  linked children (name only) [Suggestion – fills the guardian gap of §12.3].
create function private.can_read_profile(p_profile uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_profile = (select auth.uid())
  or exists (select 1 from public.memberships me
             join public.memberships them on them.center_id = me.center_id and them.revoked_at is null
             where me.user_id = (select auth.uid()) and me.revoked_at is null
               and them.user_id = p_profile
               and (me.role = 'admin'
                    or (me.role = 'specialist' and them.role in ('admin','specialist'))))
  or exists (select 1 from public.case_assignments ca
             join public.guardian_links gl on gl.child_id = ca.child_id and gl.unlinked_at is null
             where ca.specialist_user_id = (select auth.uid()) and ca.ended_at is null
               and gl.guardian_user_id = p_profile)
  or exists (select 1 from public.guardian_links gl
             join public.case_assignments ca on ca.child_id = gl.child_id and ca.ended_at is null
             where gl.guardian_user_id = (select auth.uid()) and gl.unlinked_at is null
               and ca.specialist_user_id = p_profile);
$$;

-- Roles the caller holds in a center, for audit rows.
create function private.current_roles(p_center uuid) returns public.app_role[]
language sql stable security definer set search_path = '' as $$
  select coalesce(array_agg(distinct m.role order by m.role), '{}')
  from public.memberships m
  where m.user_id = (select auth.uid()) and m.revoked_at is null
    and (p_center is null or m.center_id = p_center);
$$;

-- D27 + D48: a guardian may read a version that is assigned to a linked child
-- (published, or retired but still assigned, FR-LIB-11) or allowed by free practice
-- (published only, domain allowed, suitable for home).
create function private.guardian_may_play(p_activity text, p_version integer, p_domain text,
                                          p_home boolean, p_status public.review_status) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.guardian_links gl
    join public.memberships m on m.user_id = gl.guardian_user_id and m.center_id = gl.center_id
         and m.role = 'guardian' and m.revoked_at is null
    where gl.guardian_user_id = (select auth.uid()) and gl.unlinked_at is null
      and (
        (p_status in ('published','retired') and exists (
           select 1 from public.assignments a
           where a.child_id = gl.child_id and a.status = 'active'
             and a.place in ('home','both')
             and a.activity_id = p_activity and a.activity_version = p_version))
        or (p_status = 'published' and p_home and exists (
           select 1 from public.free_practice_settings f
           where f.child_id = gl.child_id and f.enabled
             and p_domain = any (f.allowed_domains)))));
$$;

-- Single writer for audit rows from triggers and functions.
create function private.write_audit(p_center uuid, p_action text, p_target_table text, p_target_id text,
                                    p_child uuid, p_details jsonb default '{}'::jsonb,
                                    p_purpose text default null, p_client text default null)
returns void language sql volatile security definer set search_path = '' as $$
  insert into public.audit_log (center_id, actor_id, actor_roles, actor_kind, action,
                                target_table, target_id, child_id, purpose, client, details)
  values (p_center, (select auth.uid()), private.current_roles(p_center),
          case when (select auth.uid()) is null then 'system' else 'user' end,
          p_action, p_target_table, p_target_id, p_child, p_purpose, p_client,
          coalesce(p_details, '{}'::jsonb));
$$;

revoke all on all functions in schema private from public;
grant execute on all functions in schema private to authenticated;

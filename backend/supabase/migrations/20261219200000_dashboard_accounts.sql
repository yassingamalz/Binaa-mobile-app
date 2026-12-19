-- BK-045 – BK-048 · Dashboard RPCs: invitations (single-use, expiring), accounts and
-- fixed roles, center settings, child deletion request (MVP part), consent overview.
-- Source: docs/08 FR-ID-01, FR-AD-01 – FR-AD-05, FR-CP-11; docs/09 NFR-SEC-09,
-- NFR-PRIV-07; docs/11 §6.1, §11.1, §18; D7 (open), D16, D22, D32.
--
-- Every account or role change writes an audit row (NFR-SEC-09): membership rows through
-- the existing audit trigger (membership.granted / membership.revoked), plus one summary
-- row per RPC (account.deactivated, account.roles_changed, invitation.resent, ...).
--
-- Error codes the dashboard maps to messages (custom SQLSTATEs, class "BN"):
--   BNI01 invitation not found, BNI02 already used, BNI03 expired or cancelled,
--   BNI04 signed-in e-mail differs from the invited e-mail,
--   BNA01 an admin cannot deactivate themself or drop their own admin role,
--   BNA02 the account is not a member of this center.
-- [Assumption – pending D7] The e-mail with the invitation link is sent by an Edge
-- Function (or the admin copies the link); the token is returned once, only its SHA-256
-- hash is stored.

------------------------------------------------------------------------------
-- 1. Invitations (FR-ID-01, FR-AD-01)
------------------------------------------------------------------------------
create function private.invitation_token_hash(p_token text) returns text
language sql immutable set search_path = '' as $$
  select encode(pg_catalog.sha256(pg_catalog.convert_to(coalesce(p_token, ''), 'UTF8')), 'hex');
$$;

create function private.new_invitation(p_center uuid, p_email text, p_role public.app_role,
                                       p_valid_hours integer)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  v_email text := nullif(lower(trim(coalesce(p_email, ''))), '');
  v_token text;
  v_id    uuid;
  v_exp   timestamptz;
begin
  if v_email is null or v_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' or length(v_email) > 254 then
    raise exception 'a valid e-mail address is required' using errcode = '22023';
  end if;
  if p_valid_hours is null or p_valid_hours < 1 or p_valid_hours > 336 then
    raise exception 'validity must be 1 to 336 hours' using errcode = '22023';
  end if;
  v_token := encode(extensions.gen_random_bytes(32), 'hex');
  v_exp := now() + make_interval(hours => p_valid_hours);
  insert into public.invitations (center_id, email, role, token_hash, expires_at, invited_by)
  values (p_center, v_email, p_role, private.invitation_token_hash(v_token), v_exp, (select auth.uid()))
  returning id into v_id;
  return jsonb_build_object('id', v_id, 'token', v_token, 'expiresAt', v_exp,
                            'role', p_role, 'email', v_email);
end $$;

-- Admin invites one person to one fixed role. Returns the token once.
create function public.create_invitation(p_center uuid, p_email text, p_role public.app_role,
                                         p_valid_hours integer default 72)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
begin
  if not private.has_role(p_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return private.new_invitation(p_center, p_email, p_role, p_valid_hours);
end $$;

-- Admin resends an unused invitation: the old link stops working at once, a new one is made.
create function public.resend_invitation(p_invitation uuid, p_valid_hours integer default 72)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  v_inv public.invitations%rowtype;
  v_new jsonb;
begin
  select * into v_inv from public.invitations where id = p_invitation for update;
  if not found or not private.has_role(v_inv.center_id, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if v_inv.used_at is not null then
    raise exception 'invitation already used' using errcode = 'BNI02';
  end if;
  if v_inv.email is null then
    raise exception 'invitation has no e-mail any more' using errcode = '22023';
  end if;
  update public.invitations set expires_at = least(expires_at, now()) where id = v_inv.id;
  v_new := private.new_invitation(v_inv.center_id, v_inv.email::text, v_inv.role, p_valid_hours);
  perform private.write_audit(v_inv.center_id, 'invitation.resent', 'invitations', v_new->>'id', null,
                              jsonb_build_object('replaces', v_inv.id), null, 'dashboard');
  return v_new;
end $$;

-- Admin cancels an unused invitation (the link expires now).
create function public.cancel_invitation(p_invitation uuid)
returns void language plpgsql volatile security definer set search_path = '' as $$
declare v_inv public.invitations%rowtype;
begin
  select * into v_inv from public.invitations where id = p_invitation for update;
  if not found or not private.has_role(v_inv.center_id, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if v_inv.used_at is not null then
    raise exception 'invitation already used' using errcode = 'BNI02';
  end if;
  update public.invitations set expires_at = least(expires_at, now()) where id = v_inv.id;
  perform private.write_audit(v_inv.center_id, 'invitation.cancelled', 'invitations', v_inv.id::text, null,
                              '{}'::jsonb, null, 'dashboard');
end $$;

-- The invited person, signed in with the invited e-mail, redeems the token once.
-- Creates the profile when missing (a deactivated profile becomes active again) and
-- the membership; marks the invitation used and clears its e-mail.
create function public.accept_invitation(p_token text, p_display_name text default null)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid   uuid := (select auth.uid());
  v_inv   public.invitations%rowtype;
  v_email text;
  v_name  text := nullif(trim(coalesce(p_display_name, '')), '');
begin
  if v_uid is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  select * into v_inv from public.invitations
   where token_hash = private.invitation_token_hash(p_token) for update;
  if not found then
    raise exception 'invitation not found' using errcode = 'BNI01';
  end if;
  if v_inv.used_at is not null then
    raise exception 'invitation already used' using errcode = 'BNI02';
  end if;
  if v_inv.expires_at <= now() then
    raise exception 'invitation expired' using errcode = 'BNI03';
  end if;
  select lower(u.email) into v_email from auth.users u where u.id = v_uid;
  if v_inv.email is not null and v_email is distinct from lower(v_inv.email::text) then
    raise exception 'signed-in e-mail differs from the invitation' using errcode = 'BNI04';
  end if;
  if v_name is not null and length(v_name) > 80 then
    raise exception 'display name too long (max 80)' using errcode = '22023';
  end if;

  insert into public.profiles as p (id, display_name)
  values (v_uid, coalesce(v_name, split_part(coalesce(v_email, 'staff'), '@', 1)))
  on conflict (id) do update
    set status = 'active',
        display_name = coalesce(v_name, p.display_name);

  if not exists (select 1 from public.memberships m
                 where m.center_id = v_inv.center_id and m.user_id = v_uid
                   and m.role = v_inv.role and m.revoked_at is null) then
    insert into public.memberships (center_id, user_id, role, granted_by)
    values (v_inv.center_id, v_uid, v_inv.role, v_inv.invited_by);
  end if;

  update public.invitations set used_at = now(), used_by = v_uid, email = null
   where id = v_inv.id;
  return jsonb_build_object('centerId', v_inv.center_id, 'role', v_inv.role);
end $$;

------------------------------------------------------------------------------
-- 2. Accounts and fixed roles (FR-AD-01, FR-ID-03, FR-ID-04, D22). No role editor:
--    roles are the values of public.app_role only.
------------------------------------------------------------------------------
-- Members of a center (active and deactivated) with e-mail and active roles. Admin only.
create function public.admin_list_accounts(p_center uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if not private.has_role(p_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return (
    select coalesce(jsonb_agg(a order by a->>'displayName', a->>'userId'), '[]'::jsonb)
    from (
      select jsonb_build_object(
               'userId', p.id,
               'displayName', p.display_name,
               'email', u.email,
               'status', case when bool_or(m.revoked_at is null) and p.status = 'active'
                              then 'active' else 'deactivated' end,
               'roles', coalesce(jsonb_agg(distinct m.role) filter (where m.revoked_at is null), '[]'::jsonb),
               'since', min(m.granted_at)) as a
      from public.memberships m
      join public.profiles p on p.id = m.user_id
      left join auth.users u on u.id = p.id
      where m.center_id = p_center
      group by p.id, p.display_name, p.status, u.email
    ) s
  );
end $$;

-- Sets the fixed roles an account holds in a center (grants the missing ones, revokes
-- the others). A deactivated account becomes active again when it gets a role.
create function public.set_account_roles(p_center uuid, p_user uuid, p_roles public.app_role[])
returns void language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid  uuid := (select auth.uid());
  v_role public.app_role;
begin
  if not private.has_role(p_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_roles is null or cardinality(p_roles) = 0 then
    raise exception 'at least one role; use deactivate_account to remove all' using errcode = '22023';
  end if;
  if not exists (select 1 from public.memberships m where m.center_id = p_center and m.user_id = p_user) then
    raise exception 'not a member of this center' using errcode = 'BNA02';
  end if;
  if p_user = v_uid and not ('admin' = any (p_roles)) then
    raise exception 'an admin cannot drop their own admin role' using errcode = 'BNA01';
  end if;

  update public.memberships set revoked_at = now(), revoked_by = v_uid
   where center_id = p_center and user_id = p_user and revoked_at is null
     and not (role = any (p_roles));
  foreach v_role in array p_roles loop
    if not exists (select 1 from public.memberships m
                   where m.center_id = p_center and m.user_id = p_user
                     and m.role = v_role and m.revoked_at is null) then
      insert into public.memberships (center_id, user_id, role, granted_by)
      values (p_center, p_user, v_role, v_uid);
    end if;
  end loop;
  update public.profiles set status = 'active' where id = p_user and status <> 'active';
  perform private.write_audit(p_center, 'account.roles_changed', 'profiles', p_user::text, null,
                              jsonb_build_object('roles', to_jsonb(p_roles)), null, 'dashboard');
end $$;

-- Deactivates an account in a center: revokes every active role there; the profile is
-- marked deactivated when no active role is left in any center. History is kept.
-- [Assumption – pending D7] Blocking the Auth user itself (ban) needs the service role
-- (Edge Function); without a role the account reaches no data (RLS reads memberships).
create function public.deactivate_account(p_center uuid, p_user uuid)
returns void language plpgsql volatile security definer set search_path = '' as $$
declare v_uid uuid := (select auth.uid());
begin
  if not private.has_role(p_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_user = v_uid then
    raise exception 'an admin cannot deactivate themself' using errcode = 'BNA01';
  end if;
  if not exists (select 1 from public.memberships m where m.center_id = p_center and m.user_id = p_user) then
    raise exception 'not a member of this center' using errcode = 'BNA02';
  end if;
  update public.memberships set revoked_at = now(), revoked_by = v_uid
   where center_id = p_center and user_id = p_user and revoked_at is null;
  if not exists (select 1 from public.memberships m where m.user_id = p_user and m.revoked_at is null) then
    update public.profiles set status = 'deactivated' where id = p_user;
  end if;
  perform private.write_audit(p_center, 'account.deactivated', 'profiles', p_user::text, null,
                              '{}'::jsonb, null, 'dashboard');
end $$;

------------------------------------------------------------------------------
-- 3. Center settings (FR-AD-05, D16): audited like every other admin change.
------------------------------------------------------------------------------
create trigger center_settings_audit after update on public.center_settings
  for each row execute function private.audit_change('center.settings_changed', 'center.settings_changed');

create function private.audit_center_change() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.name is distinct from old.name or new.status is distinct from old.status then
    perform private.write_audit(new.id, 'center.changed', 'centers', new.id::text, null,
      jsonb_build_object('fields', to_jsonb(array_remove(array[
        case when new.name is distinct from old.name then 'name' end,
        case when new.status is distinct from old.status then 'status' end], null))));
  end if;
  return null;
end $$;
create trigger centers_audit after update on public.centers
  for each row execute function private.audit_center_change();

------------------------------------------------------------------------------
-- 4. Deletion on request, MVP part (FR-CP-11, NFR-PRIV-07) [Assumption – pending D7]:
--    the admin records the request; the child is taken off every device at once
--    (status deletion_pending). Executing it (anonymise / delete, storage, backups)
--    is the server-side workflow of docs/11 §17, not an API call.
------------------------------------------------------------------------------
create function public.request_child_deletion(p_child uuid, p_scope text default 'all_child_data',
                                              p_reason_code text default null)
returns uuid language plpgsql volatile security definer set search_path = '' as $$
declare
  v_center uuid := private.child_center(p_child);
  v_id     uuid;
begin
  if v_center is null or not private.has_role(v_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_scope not in ('all_child_data', 'results_only') then
    raise exception 'unknown scope' using errcode = '22023';
  end if;
  if p_reason_code is not null and p_reason_code !~ '^[a-z_]{1,40}$' then
    raise exception 'reason must be a code' using errcode = '22023';
  end if;
  insert into public.deletion_requests (center_id, child_id, requested_by, scope, reason_code)
  values (v_center, p_child, (select auth.uid()), p_scope, p_reason_code)
  returning id into v_id;
  if p_scope = 'all_child_data' then
    update public.children
       set status = 'deletion_pending', deactivated_at = coalesce(deactivated_at, now())
     where id = p_child and status in ('active', 'deactivated');
  end if;
  return v_id;
end $$;

------------------------------------------------------------------------------
-- 5. Consent overview (FR-AD-03, FR-ID-09): latest action per child, linked guardian
--    and purpose, with text version and date. Admin only. Children without any 'given'
--    record of a linked guardian are flagged by the dashboard.
------------------------------------------------------------------------------
create function public.admin_consent_overview(p_center uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if not private.has_role(p_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return (
    select coalesce(jsonb_agg(jsonb_build_object(
             'childId', gl.child_id,
             'guardianUserId', gl.guardian_user_id,
             'action', latest.action,
             'purpose', latest.purpose,
             'version', latest.version,
             'method', latest.method,
             'recordedAt', latest.recorded_at) order by gl.child_id, gl.guardian_user_id), '[]'::jsonb)
    from public.guardian_links gl
    join public.children c on c.id = gl.child_id and c.center_id = p_center
    left join lateral (
      select cr.action, ct.purpose, ct.version, cr.method, cr.recorded_at
      from public.consent_records cr
      join public.consent_texts ct on ct.id = cr.consent_text_id
      where cr.child_id = gl.child_id and cr.guardian_user_id = gl.guardian_user_id
      order by cr.recorded_at desc, cr.id desc
      limit 1) latest on true
    where gl.center_id = p_center and gl.unlinked_at is null
  );
end $$;

------------------------------------------------------------------------------
-- 5b. Child record with its numeral style (FR-CP-01, D16): the admin may set a numeral
--     style other than the center default at creation. child_accommodations is otherwise
--     written by the assigned specialist only (D33).
------------------------------------------------------------------------------
create function public.admin_create_child(p_center uuid, p_display_name text, p_birth_year integer default null,
                                          p_birth_month integer default null, p_content_locale text default null,
                                          p_numeral_style text default null)
returns uuid language plpgsql volatile security definer set search_path = '' as $$
declare
  v_id   uuid;
  v_name text := nullif(trim(coalesce(p_display_name, '')), '');
begin
  if not private.has_role(p_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if v_name is null or length(v_name) > 60 then
    raise exception 'display name required (max 60)' using errcode = '22023';
  end if;
  if p_numeral_style is not null and p_numeral_style not in ('western', 'eastern_arabic') then
    raise exception 'unknown numeral style' using errcode = '22023';
  end if;
  insert into public.children (center_id, display_name, birth_year, birth_month, content_locale, created_by)
  values (p_center, v_name, p_birth_year, p_birth_month,
          coalesce(p_content_locale, (select cs.default_ui_locale from public.center_settings cs
                                      where cs.center_id = p_center), 'ar'),
          (select auth.uid()))
  returning id into v_id;
  if p_numeral_style is not null then
    update public.child_accommodations set numeral_style = p_numeral_style where child_id = v_id;
  end if;
  return v_id;
end $$;

------------------------------------------------------------------------------
-- 5c. Staff sign-in is audited (NFR-SEC-09 "login of staff"). The dashboard calls it
--     right after a successful sign-in; it writes nothing for a non-staff caller.
------------------------------------------------------------------------------
create function public.log_staff_sign_in(p_center uuid)
returns boolean language plpgsql volatile security definer set search_path = '' as $$
begin
  if not (private.has_role(p_center, 'admin') or private.has_role(p_center, 'specialist')) then
    return false;
  end if;
  perform private.write_audit(p_center, 'auth.staff_signed_in', 'profiles', (select auth.uid())::text,
                              null, '{}'::jsonb, null, 'dashboard');
  return true;
end $$;

------------------------------------------------------------------------------
-- 6. Grants: nothing for anon; RPCs for authenticated; helpers stay internal.
------------------------------------------------------------------------------
revoke all on function private.invitation_token_hash(text) from public, anon;
revoke all on function private.new_invitation(uuid, text, public.app_role, integer) from public, anon, authenticated;
revoke all on function private.audit_center_change() from public, anon, authenticated;
revoke all on function
  public.create_invitation(uuid, text, public.app_role, integer),
  public.resend_invitation(uuid, integer),
  public.cancel_invitation(uuid),
  public.accept_invitation(text, text),
  public.admin_list_accounts(uuid),
  public.set_account_roles(uuid, uuid, public.app_role[]),
  public.deactivate_account(uuid, uuid),
  public.request_child_deletion(uuid, text, text),
  public.admin_consent_overview(uuid),
  public.admin_create_child(uuid, text, integer, integer, text, text),
  public.log_staff_sign_in(uuid)
  from public, anon;
grant execute on function
  public.create_invitation(uuid, text, public.app_role, integer),
  public.resend_invitation(uuid, integer),
  public.cancel_invitation(uuid),
  public.accept_invitation(text, text),
  public.admin_list_accounts(uuid),
  public.set_account_roles(uuid, uuid, public.app_role[]),
  public.deactivate_account(uuid, uuid),
  public.request_child_deletion(uuid, text, text),
  public.admin_consent_overview(uuid),
  public.admin_create_child(uuid, text, integer, integer, text, text),
  public.log_staff_sign_in(uuid)
  to authenticated;
grant execute on all functions in schema public to service_role;

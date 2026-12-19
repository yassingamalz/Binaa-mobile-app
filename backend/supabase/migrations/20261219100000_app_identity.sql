-- BK-040 / BK-041 · App identity: invitation acceptance and the account context of the app.
-- Source: docs/08 FR-ID-01 – FR-ID-05, FR-ID-09; docs/07 A03, A04, A05; D22.
--
-- Account creation (FR-ID-01): open sign-up is off (config.toml `enable_signup = false`).
-- The admin creates the invitation row (token stored as SHA-256 hash only) and Supabase Auth
-- sends the invite e-mail (Auth admin API, BK-046). The invitee follows the link, the app
-- signs in with the link, sets the password, then calls accept_invitation(token) once.
-- [Assumption – pending BK-046] link format and the Edge Function that sends it.

------------------------------------------------------------------------------
-- accept_invitation: single-use, expiring (FR-ID-01). Authenticated only (no anon RPCs).
-- Errors (SQLSTATE, so the app can show a calm, specific message):
--   BNI01 unknown token · BNI02 already used · BNI03 expired · BNI04 e-mail does not match
------------------------------------------------------------------------------
create function public.accept_invitation(p_token text)
returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid   uuid := (select auth.uid());
  v_inv   public.invitations%rowtype;
  v_email text;
  v_meta  jsonb;
begin
  if v_uid is null then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_token is null or length(p_token) < 16 then
    raise exception 'invitation_invalid' using errcode = 'BNI01';
  end if;

  select * into v_inv from public.invitations i
  where i.token_hash = encode(extensions.digest(p_token, 'sha256'), 'hex')
  for update;
  if v_inv.id is null then
    raise exception 'invitation_invalid' using errcode = 'BNI01';
  end if;
  if v_inv.used_at is not null then
    raise exception 'invitation_used' using errcode = 'BNI02';
  end if;
  if v_inv.expires_at <= now() then
    raise exception 'invitation_expired' using errcode = 'BNI03';
  end if;

  select u.email, u.raw_user_meta_data into v_email, v_meta from auth.users u where u.id = v_uid;
  if v_inv.email is not null and (v_email is null or lower(v_email) <> lower(v_inv.email::text)) then
    raise exception 'invitation_email_mismatch' using errcode = 'BNI04';
  end if;

  -- Profile: kept if the account already exists (a second role for the same person, FR-ID-04).
  insert into public.profiles (id, display_name)
  values (v_uid, coalesce(nullif(v_meta ->> 'display_name', ''), split_part(coalesce(v_email, 'user'), '@', 1)))
  on conflict (id) do nothing;

  if not exists (select 1 from public.memberships m
                 where m.center_id = v_inv.center_id and m.user_id = v_uid
                   and m.role = v_inv.role and m.revoked_at is null) then
    insert into public.memberships (center_id, user_id, role, granted_by)
    values (v_inv.center_id, v_uid, v_inv.role, v_inv.invited_by);
  end if;

  -- Single use; the e-mail is cleared once used (docs/11 data minimisation).
  update public.invitations
     set used_at = now(), used_by = v_uid, email = null
   where id = v_inv.id;

  perform private.write_audit(v_inv.center_id, 'invitation.accepted', 'invitations', v_inv.id::text, null,
                              jsonb_build_object('role', v_inv.role), null, 'app');
  return jsonb_build_object('centerId', v_inv.center_id, 'role', v_inv.role);
end $$;

------------------------------------------------------------------------------
-- my_app_context: what the app needs after sign-in (A04, D22) in one call. Security invoker:
-- RLS decides what is returned, so it never shows more than the tables already allow.
--   roles               held, not revoked (FR-ID-03, FR-ID-04)
--   guardianChildren    linked children, with the caller's own latest consent (FR-ID-09)
--   specialistChildren  assigned children (FR-CS-01)
-- Child entries carry the pseudonymous id and the nickname only (no birth data).
------------------------------------------------------------------------------
create function public.my_app_context()
returns jsonb
language plpgsql stable security invoker set search_path = '' as $$
declare v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return jsonb_build_object(
    'userId', v_uid,
    'displayName', (select p.display_name from public.profiles p where p.id = v_uid),
    'uiLocale', (select p.ui_locale from public.profiles p where p.id = v_uid),
    'roles', (select coalesce(jsonb_agg(distinct m.role::text), '[]'::jsonb)
              from public.memberships m
              where m.user_id = v_uid and m.revoked_at is null),
    'guardianChildren', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'childRef', c.id, 'displayName', c.display_name, 'centerId', c.center_id,
               'consent', coalesce((
                 select cr.action = 'given'
                 from public.consent_records cr
                 join public.consent_texts ct on ct.id = cr.consent_text_id
                 where cr.child_id = c.id and cr.guardian_user_id = v_uid
                   and ct.purpose = 'processing_play_data'
                 order by cr.recorded_at desc, cr.id desc
                 limit 1), false))
             order by c.display_name), '[]'::jsonb)
      from public.guardian_links gl
      join public.children c on c.id = gl.child_id
      where gl.guardian_user_id = v_uid and gl.unlinked_at is null and c.status = 'active'),
    'specialistChildren', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'childRef', c.id, 'displayName', c.display_name, 'centerId', c.center_id)
             order by c.display_name), '[]'::jsonb)
      from public.case_assignments ca
      join public.children c on c.id = ca.child_id
      where ca.specialist_user_id = v_uid and ca.ended_at is null and c.status = 'active')
  );
end $$;

revoke all on function public.accept_invitation(text), public.my_app_context() from public, anon;
grant execute on function public.accept_invitation(text), public.my_app_context() to authenticated;
grant execute on function public.accept_invitation(text), public.my_app_context() to service_role;

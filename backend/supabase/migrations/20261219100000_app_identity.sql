-- BK-040 / BK-041 · App identity: the account context of the app.
-- Source: docs/08 FR-ID-01 – FR-ID-05, FR-ID-09; docs/07 A03, A04, A05; D22.
--
-- Account creation (FR-ID-01): open sign-up is off (config.toml `enable_signup = false`).
-- The admin creates the invitation row (token stored as SHA-256 hash only) and Supabase Auth
-- sends the invite e-mail (Auth admin API, BK-046). The invitee follows the link, the app
-- signs in with the link, sets the password, then calls accept_invitation(token) once.
-- accept_invitation is the dashboard's RPC (20261219200000_dashboard_accounts.sql, BK-046):
-- the app reuses it (errors BNI01 unknown, BNI02 used, BNI03 expired, BNI04 other e-mail).
-- [Assumption – pending BK-046] link format and the Edge Function that sends it.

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

revoke all on function public.my_app_context() from public, anon;
grant execute on function public.my_app_context() to authenticated;
grant execute on function public.my_app_context() to service_role;

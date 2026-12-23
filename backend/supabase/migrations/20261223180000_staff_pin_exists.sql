-- BK-150 · First sign-in of a specialist on a center tablet: the app has to know whether a PIN
-- was already chosen, so it can say «choose your PIN» instead of asking for one that does not
-- exist. Answers only yes or no, for the caller's own PIN; the hash stays unreadable (D42) and
-- asking is not a try (the wrong-PIN counter does not move).
create function public.has_staff_pin(p_center uuid default null) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare v_center uuid := private.pin_center(p_center);
begin
  return exists (select 1 from private.staff_pins sp
                 where sp.user_id = (select auth.uid()) and sp.center_id = v_center);
end $$;

revoke all on function public.has_staff_pin(uuid) from public, anon, authenticated;
grant execute on function public.has_staff_pin(uuid) to authenticated, service_role;

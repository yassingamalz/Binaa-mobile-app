-- BK-050 · register_device: the app registers (or refreshes) its device row before the first
-- ingest_events call. Source: docs/11 §6.7, docs/12 §9.2 – 9.3, D40, D11.
-- The device ID is a random UUID made on the device; the center comes from the caller's
-- memberships, so the app never needs to know center IDs.
-- [Assumption – pending BK-040] the center is the caller's only center; a caller with roles in
-- more than one center passes p_center. kind defaults to 'center_tablet' for staff, 'home'
-- for guardians (the same rule as the register_own_device policy).
-- Outcome (jsonb): {deviceId, centerId, kind, status} with status
--   registered – new row; updated – own row, app version refreshed;
--   shared – a colleague's device of the same center (D40 shared tablet, row unchanged);
--   revoked – the device was revoked: the app must not upload with it.
-- Errors: 42501 not signed in / not a member / device of another center; 22023 bad input
-- or center ambiguous.

create function public.register_device(p_device_id uuid, p_platform text, p_app_version text,
                                       p_kind text default null, p_center uuid default null)
returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid     uuid := (select auth.uid());
  v_device  public.devices%rowtype;
  v_center  uuid;
  v_kind    text;
  v_n       integer;
  v_version text := nullif(trim(coalesce(p_app_version, '')), '');
begin
  if v_uid is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;
  if p_device_id is null
     or p_platform is null or p_platform not in ('android','ios','ipados','web')
     or v_version is null or length(v_version) > 40
     or (p_kind is not null and p_kind not in ('home','center_tablet')) then
    raise exception 'invalid device data' using errcode = '22023';
  end if;

  select * into v_device from public.devices d where d.id = p_device_id;
  if v_device.id is not null then
    if v_device.revoked_at is not null then
      return jsonb_build_object('deviceId', v_device.id, 'centerId', v_device.center_id,
                                'kind', v_device.kind, 'status', 'revoked');
    end if;
    if not private.is_member(v_device.center_id) then
      raise exception 'device belongs to another center' using errcode = '42501';
    end if;
    if v_device.registered_by = v_uid then
      update public.devices set app_version = v_version, platform = p_platform, last_seen_at = now()
       where id = v_device.id;
      return jsonb_build_object('deviceId', v_device.id, 'centerId', v_device.center_id,
                                'kind', v_device.kind, 'status', 'updated');
    end if;
    update public.devices set last_seen_at = now() where id = v_device.id;
    return jsonb_build_object('deviceId', v_device.id, 'centerId', v_device.center_id,
                              'kind', v_device.kind, 'status', 'shared');
  end if;

  if p_center is not null then
    if not private.is_member(p_center) then
      raise exception 'not a member of this center' using errcode = '42501';
    end if;
    v_center := p_center;
  else
    select count(distinct m.center_id), min(m.center_id::text)::uuid into v_n, v_center
      from public.memberships m
     where m.user_id = v_uid and m.revoked_at is null;
    if v_n = 0 then
      raise exception 'not a member of any center' using errcode = '42501';
    elsif v_n > 1 then
      raise exception 'center required' using errcode = '22023';
    end if;
  end if;

  v_kind := coalesce(p_kind,
                     case when private.has_role(v_center, 'specialist') or private.has_role(v_center, 'admin')
                          then 'center_tablet' else 'home' end);
  if v_kind = 'center_tablet'
     and not (private.has_role(v_center, 'specialist') or private.has_role(v_center, 'admin')) then
    raise exception 'only staff register center tablets' using errcode = '42501';
  end if;

  insert into public.devices (id, center_id, registered_by, kind, platform, app_version, last_seen_at)
  values (p_device_id, v_center, v_uid, v_kind, p_platform, v_version, now());
  return jsonb_build_object('deviceId', p_device_id, 'centerId', v_center, 'kind', v_kind,
                            'status', 'registered');
end $$;

revoke all on function public.register_device(uuid, text, text, text, uuid) from public, anon;
grant execute on function public.register_device(uuid, text, text, text, uuid) to authenticated;
grant execute on function public.register_device(uuid, text, text, text, uuid) to service_role;

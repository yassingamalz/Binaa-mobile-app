-- BK-144 · Administrators answer families (D83: "الإدارة ترد بنفسها").
--
-- Changes the messages of 20261222220000_communication.sql:
--   * an admin of the child's center writes in the conversation. The message is marked as from
--     the administration when it is sent, so the mark stays when roles change later;
--   * reading a conversation as an admin still needs a purpose and is audited (D32, D41);
--     sending is audited without the text, as for everybody;
--   * a family can write when at least one person can answer: an assigned specialist or an
--     admin of the center. BNM02 now means that there is neither;
--   * admins get a number of conversations that wait for an answer, never a text.
-- Unchanged: consent and active child, other centers, unassigned specialists, anonymous.
-- The replaced functions are repeated here with only these changes.

alter table public.comm_messages
  add column from_administration boolean not null default false,
  add constraint comm_messages_administration_check check (from_staff or not from_administration);
comment on column public.comm_messages.from_administration is
  'BK-144: written by an admin who was not assigned to the child (D83). Set by the server when the message is sent.';
comment on table public.comm_messages is
  'BK-030, BK-144: one conversation per child between its guardians, its assigned specialists and the administration of the center. Text only.';

------------------------------------------------------------------------------
-- 1. Who can answer
------------------------------------------------------------------------------
create function private.comm_has_admin(p_center uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.memberships m
                 where m.center_id = p_center and m.role = 'admin' and m.revoked_at is null);
$$;

create function private.comm_can_be_answered(p_child uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select private.comm_has_specialist(p_child) or private.comm_has_admin(private.child_center(p_child));
$$;

------------------------------------------------------------------------------
-- 2. Sending
------------------------------------------------------------------------------
create or replace function private.comm_add_message(p_id uuid, p_child uuid, p_body text, p_staff boolean) returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid    uuid := (select auth.uid());
  v_center uuid := private.child_center(p_child);
  v_body   text := trim(coalesce(p_body, ''));
  -- An admin who is also assigned to the child writes as its specialist.
  v_admin  boolean := p_staff and not private.is_assigned_specialist(p_child);
begin
  if p_id is null or length(v_body) = 0 or length(v_body) > 2000 then
    raise exception 'a message has 1 to 2000 characters' using errcode = '22023';
  end if;
  perform private.comm_require_open_child(p_child);
  -- Sent again after a lost answer: the same message of the same sender is accepted once.
  if exists (select 1 from public.comm_messages m where m.id = p_id) then
    if exists (select 1 from public.comm_messages m where m.id = p_id and m.child_id = p_child
                 and m.sender_user_id = v_uid and m.body = v_body) then
      return;
    end if;
    raise exception 'message id already used' using errcode = '22023';
  end if;
  insert into public.comm_messages (id, center_id, child_id, sender_user_id, from_staff, from_administration, body)
  values (p_id, v_center, p_child, v_uid, p_staff, v_admin, v_body);
  perform private.write_audit(v_center, 'comm.message_sent', 'comm_messages', p_id::text, p_child,
                              jsonb_build_object('fromStaff', p_staff, 'fromAdministration', v_admin), null,
                              case when p_staff then 'dashboard' else 'app' end);
end $$;

create or replace function public.guardian_comm_send_message(p_id uuid, p_child uuid, p_body text) returns void
language plpgsql volatile security definer set search_path = '' as $$
begin
  if not private.is_linked_guardian(p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if not private.comm_can_be_answered(p_child) then
    raise exception 'nobody of the center can answer for this child' using errcode = 'BNM02';
  end if;
  perform private.comm_add_message(p_id, p_child, p_body, false);
end $$;

-- An assigned specialist, or an admin of the center (D83).
create or replace function public.staff_comm_send_message(p_id uuid, p_child uuid, p_body text) returns void
language plpgsql volatile security definer set search_path = '' as $$
begin
  if not private.comm_is_child_staff(p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  perform private.comm_add_message(p_id, p_child, p_body, true);
  perform private.notify_guardians(p_child, 'message', 'comm_messages', p_id);
end $$;

------------------------------------------------------------------------------
-- 3. Reading
------------------------------------------------------------------------------
-- Everything P06 shows for one linked child, in one answer (the app keeps the last one).
create or replace function public.guardian_comm_overview(p_child uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_uid     uuid := (select auth.uid());
  v_center  uuid := private.child_center(p_child);
  v_read_at timestamptz;
begin
  if v_center is null or not private.is_linked_guardian(p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  select r.last_read_at into v_read_at from public.comm_message_reads r where r.child_id = p_child and r.user_id = v_uid;
  return jsonb_build_object(
    'childRef', p_child,
    'blocked', case when not private.child_active(p_child) then 'inactive'
                    when not private.has_active_consent(p_child) then 'consent' end,
    'readers', (select coalesce(jsonb_agg(x.display_name order by x.assigned_at, x.display_name), '[]'::jsonb) from (
        select p.display_name, min(ca.assigned_at) as assigned_at
        from public.case_assignments ca
        join public.memberships m on m.user_id = ca.specialist_user_id and m.center_id = ca.center_id
                                 and m.role = 'specialist' and m.revoked_at is null
        join public.profiles p on p.id = ca.specialist_user_id
        where ca.child_id = p_child and ca.ended_at is null
        group by p.id, p.display_name) x),
    -- An admin of the center can answer (D83).
    'administration', private.comm_has_admin(v_center),
    'otherGuardians', exists (select 1 from public.guardian_links gl
        join public.memberships m on m.user_id = gl.guardian_user_id and m.center_id = gl.center_id
                                 and m.role = 'guardian' and m.revoked_at is null
        where gl.child_id = p_child and gl.unlinked_at is null and gl.guardian_user_id <> v_uid),
    'messages', (select coalesce(jsonb_agg(jsonb_build_object(
          'id', m.id, 'mine', m.sender_user_id = v_uid, 'fromStaff', m.from_staff,
          'fromAdministration', m.from_administration,
          -- Another guardian is not named: guardians do not read each other's profile. An answer
          -- of an admin comes from the administration of the center, not from a person.
          'sender', case when m.from_staff and not m.from_administration then p.display_name end,
          'body', m.body, 'createdAt', m.created_at,
          'read', m.sender_user_id = v_uid or coalesce(m.created_at <= v_read_at, false))
          order by m.created_at desc, m.id), '[]'::jsonb)
        from (select * from public.comm_messages mm where mm.child_id = p_child
              order by mm.created_at desc, mm.id limit 200) m
        join public.profiles p on p.id = m.sender_user_id),
    'announcements', (select coalesce(jsonb_agg(jsonb_build_object(
          'id', a.id, 'title', a.title, 'body', a.body, 'publishedAt', a.published_at,
          'read', exists (select 1 from public.comm_announcement_reads r
                          where r.announcement_id = a.id and r.guardian_user_id = v_uid))
          order by a.published_at desc, a.id), '[]'::jsonb)
        from (select * from public.comm_announcements aa
              where aa.center_id = v_center and aa.status = 'published'
                and (aa.audience = 'all' or exists (select 1 from public.comm_announcement_children ac
                                                    where ac.announcement_id = aa.id and ac.child_id = p_child))
              order by aa.published_at desc, aa.id limit 100) a),
    'appointments', (select coalesce(jsonb_agg(private.comm_appointment_json(t) order by t.starts_at, t.id), '[]'::jsonb)
        from (select * from public.comm_appointments tt where tt.child_id = p_child
              order by tt.starts_at desc limit 100) t),
    'documents', (select coalesce(jsonb_agg(jsonb_build_object(
          'id', d.id, 'title', d.title, 'mimeType', d.mime_type, 'sizeBytes', d.size_bytes,
          'filePath', d.file_path, 'sharedAt', d.shared_at,
          'read', exists (select 1 from public.comm_document_reads r
                          where r.document_id = d.id and r.guardian_user_id = v_uid))
          order by d.shared_at desc, d.id), '[]'::jsonb)
        from public.comm_documents d
        where d.center_id = v_center and d.status = 'shared' and (d.child_id is null or d.child_id = p_child)),
    -- A withdrawn form stays visible to a family that filled it in.
    'forms', (select coalesce(jsonb_agg(jsonb_build_object(
          'id', f.id, 'title', f.title, 'intro', f.intro, 'questions', f.questions, 'publishedAt', f.published_at,
          'answers', fa.answers, 'submittedAt', fa.submitted_at)
          order by f.published_at desc, f.id), '[]'::jsonb)
        from public.comm_forms f
        left join public.comm_form_answers fa on fa.form_id = f.id and fa.child_id = p_child
        where f.center_id = v_center and (f.child_id is null or f.child_id = p_child)
          and (f.status = 'published' or (f.status = 'withdrawn' and fa.id is not null))));
end $$;

-- The conversation of one child, newest first. An assigned specialist reads it directly and it
-- is marked as read; an admin must give a purpose (D32, D41). Who can read it can also answer.
create or replace function public.staff_comm_thread(p_child uuid, p_purpose text default null, p_purpose_note text default null)
returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid      uuid := (select auth.uid());
  v_center   uuid := private.child_center(p_child);
  v_assigned boolean := private.is_assigned_specialist(p_child);
  v_result   jsonb;
begin
  if v_center is null or not private.comm_is_child_staff(p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if not v_assigned then
    perform private.comm_admin_read(v_center, p_child, 'comm_messages', p_child, p_purpose, p_purpose_note);
  end if;
  v_result := jsonb_build_object(
    'blocked', case when not private.child_active(p_child) then 'inactive'
                    when not private.has_active_consent(p_child) then 'consent' end,
    'messages', (select coalesce(jsonb_agg(jsonb_build_object(
          'id', m.id, 'mine', m.sender_user_id = v_uid, 'fromStaff', m.from_staff,
          'fromAdministration', m.from_administration, 'sender', p.display_name,
          'body', m.body, 'createdAt', m.created_at) order by m.created_at desc, m.id), '[]'::jsonb)
        from (select * from public.comm_messages mm where mm.child_id = p_child
              order by mm.created_at desc, mm.id limit 500) m
        join public.profiles p on p.id = m.sender_user_id));
  if v_assigned then
    insert into public.comm_message_reads as r (child_id, center_id, user_id, last_read_at)
    -- Up to the newest message of this very answer, not one that arrived meanwhile.
    select p_child, v_center, v_uid, (v_result #>> '{messages,0,createdAt}')::timestamptz
    where v_result #>> '{messages,0,createdAt}' is not null
    on conflict (child_id, user_id) do update set last_read_at = greatest(r.last_read_at, excluded.last_read_at);
  end if;
  return v_result;
end $$;

-- Conversations of the center whose newest message is from the family and that can still be
-- answered (badge of the menu for admins): a number only, so no purpose is needed.
create function public.staff_comm_waiting(p_center uuid) returns integer
language plpgsql stable security definer set search_path = '' as $$
begin
  if p_center is null or not private.has_role(p_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return (select count(*)::integer
          from (select distinct on (m.child_id) m.child_id, m.from_staff
                from public.comm_messages m where m.center_id = p_center
                order by m.child_id, m.created_at desc) x
          where not x.from_staff and private.child_active(x.child_id) and private.has_active_consent(x.child_id));
end $$;

------------------------------------------------------------------------------
-- 4. Grants (replaced functions keep theirs)
------------------------------------------------------------------------------
revoke all on function private.comm_has_admin(uuid), private.comm_can_be_answered(uuid),
  public.staff_comm_waiting(uuid) from public, anon, authenticated;
grant execute on function public.staff_comm_waiting(uuid) to authenticated, service_role;

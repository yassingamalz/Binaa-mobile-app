-- BK-030 · Communication between the center and families, P06 and W12 (D81: whole module).
--
-- 1. Announcements: a title and a text in Arabic and/or English, for all families (admin
--    only) or for the families of chosen children (admin, or the assigned specialist).
--    Draft -> published -> withdrawn. Read marks per guardian.
-- 2. Messages: one conversation per child, text only. Readers: the child's linked guardians
--    and its assigned specialists. An admin reads a conversation only with a purpose
--    (D32, D41), audited, and never writes in it.
-- 3. Appointments: proposed by staff; the guardian confirms or asks for another time (fixed
--    reasons, optional short note); staff may propose again or cancel.
-- 4. Documents (PDF or picture in the private bucket `family-documents`) and simple forms
--    with fixed question kinds, for one child or for all families. A form is answered once
--    per child. Answers follow the rule of the messages: assigned specialists, or an admin
--    with a purpose.
--
-- Rules shared by all parts:
--   * reads through RLS or the RPCs below; writes only through the RPCs (no insert, update or
--     delete grant for API roles);
--   * whatever belongs to one child (messages, appointments, documents of the child, form
--     answers) needs an active child with consent [Assumption – pending D7]: after consent is
--     withdrawn nothing new is collected or sent; what exists stays readable for the family
--     (right of access) and an appointment can still be cancelled;
--   * audit rows hold IDs and codes only, never a text;
--   * nothing here is part of the child area.
--
-- SQLSTATE of this module: BNM01 = no active consent for the child, BNM02 = the child has no
-- assigned specialist, BNM03 = the file has not been uploaded.

------------------------------------------------------------------------------
-- 1. Validation helpers
------------------------------------------------------------------------------
-- {"ar": "...", "en": "..."}: at least one language, no other key, at most p_max characters.
create function private.comm_text_ok(p_text jsonb, p_max integer) returns boolean
language sql immutable set search_path = '' as $$
  select case when p_text is null or jsonb_typeof(p_text) <> 'object' then false
    else exists (select 1 from jsonb_each(p_text))
     and not exists (select 1 from jsonb_each(p_text) e
                     where e.key not in ('ar', 'en') or jsonb_typeof(e.value) <> 'string'
                        or length(trim(e.value #>> '{}')) = 0 or length(e.value #>> '{}') > p_max) end;
$$;

-- 1 – 20 questions {"id","kind","text","required","options"}; kinds yes_no, one_choice
-- (2 – 8 options {"id","text"}) and short_text.
create function private.comm_questions_ok(p_questions jsonb) returns boolean
language plpgsql immutable set search_path = '' as $$
declare
  q     jsonb;
  o     jsonb;
  v_ids text[] := '{}';
  v_opt text[];
begin
  if p_questions is null or jsonb_typeof(p_questions) <> 'array'
     or jsonb_array_length(p_questions) not between 1 and 20 then
    return false;
  end if;
  for q in select * from jsonb_array_elements(p_questions) loop
    if jsonb_typeof(q) <> 'object'
       or exists (select 1 from jsonb_object_keys(q) k where k not in ('id', 'kind', 'text', 'required', 'options'))
       or coalesce(q->>'id', '') !~ '^[a-z0-9]{1,16}$' or q->>'id' = any (v_ids)
       or coalesce(q->>'kind', '') not in ('yes_no', 'one_choice', 'short_text')
       or not private.comm_text_ok(q->'text', 300)
       or coalesce(jsonb_typeof(q->'required'), '') <> 'boolean' then
      return false;
    end if;
    v_ids := v_ids || (q->>'id');
    if q->>'kind' = 'one_choice' then
      if coalesce(jsonb_typeof(q->'options'), '') <> 'array'
         or jsonb_array_length(q->'options') not between 2 and 8 then
        return false;
      end if;
      v_opt := '{}';
      for o in select * from jsonb_array_elements(q->'options') loop
        if jsonb_typeof(o) <> 'object'
           or exists (select 1 from jsonb_object_keys(o) k where k not in ('id', 'text'))
           or coalesce(o->>'id', '') !~ '^[a-z0-9]{1,16}$' or o->>'id' = any (v_opt)
           or not private.comm_text_ok(o->'text', 120) then
          return false;
        end if;
        v_opt := v_opt || (o->>'id');
      end loop;
    elsif q ? 'options' then
      return false;
    end if;
  end loop;
  return true;
end $$;

-- Answers {"<question id>": true | "<option id>" | "<text>"}: only known questions, the right
-- kind of value, every required question answered.
create function private.comm_answers_ok(p_questions jsonb, p_answers jsonb) returns boolean
language plpgsql immutable set search_path = '' as $$
declare
  q jsonb;
  a jsonb;
begin
  if p_answers is null or jsonb_typeof(p_answers) <> 'object'
     or exists (select 1 from jsonb_object_keys(p_answers) k
                where not exists (select 1 from jsonb_array_elements(p_questions) x where x->>'id' = k)) then
    return false;
  end if;
  for q in select * from jsonb_array_elements(p_questions) loop
    a := p_answers->(q->>'id');
    if a is null then
      if (q->>'required')::boolean then return false; end if;
      continue;
    end if;
    if (q->>'kind' = 'yes_no' and jsonb_typeof(a) <> 'boolean')
       or (q->>'kind' = 'one_choice'
           and (jsonb_typeof(a) <> 'string'
                or not exists (select 1 from jsonb_array_elements(q->'options') o where o->>'id' = a #>> '{}')))
       or (q->>'kind' = 'short_text'
           and (jsonb_typeof(a) <> 'string' or length(trim(a #>> '{}')) = 0 or length(a #>> '{}') > 500)) then
      return false;
    end if;
  end loop;
  return true;
end $$;

------------------------------------------------------------------------------
-- 2. Tables
------------------------------------------------------------------------------
create table public.comm_announcements (
  id            uuid primary key default gen_random_uuid(),
  center_id     uuid not null references public.centers (id),
  title         jsonb not null check (private.comm_text_ok(title, 120)),
  body          jsonb not null check (private.comm_text_ok(body, 4000)),
  audience      text not null check (audience in ('all', 'children')),
  status        text not null default 'draft' check (status in ('draft', 'published', 'withdrawn')),
  created_by    uuid not null references public.profiles (id),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  published_at  timestamptz,
  withdrawn_at  timestamptz,
  unique (center_id, id),
  check (status <> 'published' or published_at is not null)
);
create index comm_announcements_center on public.comm_announcements (center_id, published_at desc);

create table public.comm_announcement_children (
  announcement_id  uuid not null,
  center_id        uuid not null,
  child_id         uuid not null,
  primary key (announcement_id, child_id),
  foreign key (center_id, announcement_id) references public.comm_announcements (center_id, id) on delete cascade,
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index comm_announcement_children_child on public.comm_announcement_children (child_id);

create table public.comm_announcement_reads (
  announcement_id   uuid not null references public.comm_announcements (id) on delete cascade,
  guardian_user_id  uuid not null references public.profiles (id) on delete cascade,
  read_at           timestamptz not null default now(),
  primary key (announcement_id, guardian_user_id)
);

-- Append-only: a sent message cannot be changed. The id comes from the sender, so a message
-- sent again after a lost answer is not stored twice.
create table public.comm_messages (
  id              uuid primary key,
  center_id       uuid not null,
  child_id        uuid not null,
  sender_user_id  uuid not null references public.profiles (id),
  from_staff      boolean not null,
  body            text not null check (length(trim(body)) > 0 and length(body) <= 2000),
  created_at      timestamptz not null default clock_timestamp(),
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index comm_messages_thread on public.comm_messages (child_id, created_at desc);

create table public.comm_message_reads (
  child_id      uuid not null,
  center_id     uuid not null,
  user_id       uuid not null references public.profiles (id) on delete cascade,
  last_read_at  timestamptz not null,
  primary key (child_id, user_id),
  foreign key (center_id, child_id) references public.children (center_id, id)
);

create table public.comm_appointments (
  id             uuid primary key default gen_random_uuid(),
  center_id      uuid not null,
  child_id       uuid not null,
  starts_at      timestamptz not null,
  duration_min   integer not null check (duration_min between 10 and 240),
  place          text not null check (place in ('center', 'phone', 'video')),
  purpose        text not null check (purpose in ('session', 'follow_up', 'assessment', 'parent_meeting', 'other')),
  note           text check (length(note) between 1 and 300),
  status         text not null default 'proposed'
                 check (status in ('proposed', 'confirmed', 'change_requested', 'cancelled')),
  change_reason  text check (change_reason in ('other_day', 'other_time', 'other_place', 'not_needed')),
  change_note    text check (length(change_note) between 1 and 300),
  row_version    integer not null default 1,
  created_by     uuid not null references public.profiles (id),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  answered_by    uuid references public.profiles (id),
  answered_at    timestamptz,
  foreign key (center_id, child_id) references public.children (center_id, id),
  check (status <> 'change_requested' or change_reason is not null)
);
create index comm_appointments_child on public.comm_appointments (child_id, starts_at desc);
create index comm_appointments_center on public.comm_appointments (center_id, starts_at desc);

-- child_id null = for all families of the center. The row is written before the upload
-- ('uploading'); the storage policy below accepts only the file announced here.
create table public.comm_documents (
  id            uuid primary key default gen_random_uuid(),
  center_id     uuid not null references public.centers (id),
  child_id      uuid,
  title         jsonb not null check (private.comm_text_ok(title, 120)),
  file_path     text not null unique,
  mime_type     text not null check (mime_type in ('application/pdf', 'image/jpeg', 'image/png')),
  size_bytes    integer not null check (size_bytes between 1 and 10485760),      -- 10 MB [Suggestion]
  status        text not null default 'uploading' check (status in ('uploading', 'shared', 'withdrawn')),
  created_by    uuid not null references public.profiles (id),
  created_at    timestamptz not null default now(),
  shared_at     timestamptz,
  withdrawn_at  timestamptz,
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index comm_documents_center on public.comm_documents (center_id, shared_at desc);

create table public.comm_document_reads (
  document_id       uuid not null references public.comm_documents (id) on delete cascade,
  guardian_user_id  uuid not null references public.profiles (id) on delete cascade,
  read_at           timestamptz not null default now(),
  primary key (document_id, guardian_user_id)
);

create table public.comm_forms (
  id            uuid primary key default gen_random_uuid(),
  center_id     uuid not null references public.centers (id),
  child_id      uuid,
  title         jsonb not null check (private.comm_text_ok(title, 120)),
  intro         jsonb check (intro is null or private.comm_text_ok(intro, 1000)),
  questions     jsonb not null check (private.comm_questions_ok(questions)),
  status        text not null default 'draft' check (status in ('draft', 'published', 'withdrawn')),
  created_by    uuid not null references public.profiles (id),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  published_at  timestamptz,
  withdrawn_at  timestamptz,
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index comm_forms_center on public.comm_forms (center_id, published_at desc);

create table public.comm_form_answers (
  id                uuid primary key,
  form_id           uuid not null references public.comm_forms (id),
  center_id         uuid not null,
  child_id          uuid not null,
  guardian_user_id  uuid not null references public.profiles (id),
  answers           jsonb not null,
  submitted_at      timestamptz not null default now(),
  unique (form_id, child_id),                                    -- filled in once per child
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index comm_form_answers_child on public.comm_form_answers (child_id);

comment on table public.comm_messages is 'BK-030: one conversation per child between its guardians and assigned specialists. Text only.';
comment on table public.comm_form_answers is 'BK-030: answers of a family, once per form and child. Not a clinical assessment.';

------------------------------------------------------------------------------
-- 3. Who may read what
------------------------------------------------------------------------------
-- Has the caller an active guardian link (and role) in the center?
create function private.comm_is_center_guardian(p_center uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.guardian_links gl
                 join public.memberships m on m.user_id = gl.guardian_user_id and m.center_id = gl.center_id
                                          and m.role = 'guardian' and m.revoked_at is null
                 where gl.guardian_user_id = (select auth.uid()) and gl.center_id = p_center
                   and gl.unlinked_at is null);
$$;

create function private.comm_can_read_announcement(p_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.comm_announcements a
    where a.id = p_id and (
      private.has_role(a.center_id, 'admin')
      or (private.has_role(a.center_id, 'specialist')
          and (a.created_by = (select auth.uid()) or (a.audience = 'all' and a.status <> 'draft')))
      or (a.status = 'published' and (
            (a.audience = 'all' and private.comm_is_center_guardian(a.center_id))
            or exists (select 1 from public.comm_announcement_children ac
                       where ac.announcement_id = a.id and private.is_linked_guardian(ac.child_id))))));
$$;

-- Documents and forms: staff of the center for "all families", the assigned specialist or an
-- admin for one child; guardians only what is shared with them.
create function private.comm_can_read_shared(p_center uuid, p_child uuid, p_author uuid, p_live boolean, p_draft boolean)
returns boolean
language sql stable security definer set search_path = '' as $$
  select private.has_role(p_center, 'admin')
      or (private.has_role(p_center, 'specialist')
          and (not p_draft or p_author = (select auth.uid()))
          and (p_child is null or private.is_assigned_specialist(p_child)))
      or (p_live and case when p_child is null then private.comm_is_center_guardian(p_center)
                          else private.is_linked_guardian(p_child) end);
$$;

-- For the storage policies: may the caller read / upload the object of this path?
create function private.comm_can_read_file(p_path text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.comm_documents d
                 where d.file_path = p_path and d.status = 'shared'
                   and private.comm_can_read_shared(d.center_id, d.child_id, d.created_by, true, false));
$$;

create function private.comm_can_upload_file(p_path text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.comm_documents d
                 where d.file_path = p_path and d.status = 'uploading' and d.created_by = (select auth.uid())
                   and (private.has_role(d.center_id, 'admin') or private.has_role(d.center_id, 'specialist')));
$$;

alter table public.comm_announcements         enable row level security;
alter table public.comm_announcement_children enable row level security;
alter table public.comm_announcement_reads    enable row level security;
alter table public.comm_messages              enable row level security;
alter table public.comm_message_reads         enable row level security;
alter table public.comm_appointments          enable row level security;
alter table public.comm_documents             enable row level security;
alter table public.comm_document_reads        enable row level security;
alter table public.comm_forms                 enable row level security;
alter table public.comm_form_answers          enable row level security;

create policy read_announcements on public.comm_announcements
  for select to authenticated using (private.comm_can_read_announcement(id));
-- Which children an announcement is for is shown to staff, and to a guardian only for their own.
create policy read_announcement_children on public.comm_announcement_children
  for select to authenticated using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id)
                                     or private.has_role(center_id, 'admin'));
create policy read_own_announcement_reads on public.comm_announcement_reads
  for select to authenticated using (guardian_user_id = (select auth.uid()));
-- No admin policy: an admin reads a conversation only through staff_comm_thread (purpose, audit).
create policy read_messages on public.comm_messages
  for select to authenticated using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id));
create policy read_own_message_reads on public.comm_message_reads
  for select to authenticated using (user_id = (select auth.uid()));
create policy read_appointments on public.comm_appointments
  for select to authenticated using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id)
                                     or private.has_role(center_id, 'admin'));
create policy read_documents on public.comm_documents
  for select to authenticated
  using (private.comm_can_read_shared(center_id, child_id, created_by, status = 'shared', status = 'uploading'));
create policy read_own_document_reads on public.comm_document_reads
  for select to authenticated using (guardian_user_id = (select auth.uid()));
create policy read_forms on public.comm_forms
  for select to authenticated
  using (private.comm_can_read_shared(center_id, child_id, created_by, status = 'published', status = 'draft'));
-- No admin policy: answers through staff_comm_form_answers (purpose, audit).
create policy read_form_answers on public.comm_form_answers
  for select to authenticated using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id));

revoke all on public.comm_announcements, public.comm_announcement_children, public.comm_announcement_reads,
  public.comm_messages, public.comm_message_reads, public.comm_appointments, public.comm_documents,
  public.comm_document_reads, public.comm_forms, public.comm_form_answers from anon, authenticated;
grant select on public.comm_announcements, public.comm_announcement_children, public.comm_announcement_reads,
  public.comm_messages, public.comm_message_reads, public.comm_appointments, public.comm_documents,
  public.comm_document_reads, public.comm_forms, public.comm_form_answers to authenticated;
grant all on public.comm_announcements, public.comm_announcement_children, public.comm_announcement_reads,
  public.comm_messages, public.comm_message_reads, public.comm_appointments, public.comm_documents,
  public.comm_document_reads, public.comm_forms, public.comm_form_answers to service_role;

------------------------------------------------------------------------------
-- 4. Storage: private bucket, path <center>/<document>/file.<ext>
------------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('family-documents', 'family-documents', false, 10485760, array['application/pdf', 'image/jpeg', 'image/png'])
on conflict (id) do nothing;

create policy families_read_shared_documents on storage.objects
  for select to authenticated
  using (bucket_id = 'family-documents' and (private.comm_can_read_file(name) or private.comm_can_upload_file(name)));
-- Only the file a member of staff has just announced; no update and no delete policy, so a
-- shared file cannot be exchanged. Withdrawn files are removed by the server's storage
-- cleanup [Unverified until D7 picks the hosting]; until then nobody can read them.
create policy staff_upload_family_documents on storage.objects
  for insert to authenticated
  with check (bucket_id = 'family-documents' and private.comm_can_upload_file(name));

------------------------------------------------------------------------------
-- 5. Common checks of the RPCs
------------------------------------------------------------------------------
-- Raises unless new data may be written for this child.
create function private.comm_require_open_child(p_child uuid) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if not private.child_active(p_child) then
    raise exception 'child is not active' using errcode = '55000';
  end if;
  if not private.has_active_consent(p_child) then
    raise exception 'no active consent for this child' using errcode = 'BNM01';
  end if;
end $$;

create function private.comm_has_specialist(p_child uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.case_assignments ca
                 join public.memberships m on m.user_id = ca.specialist_user_id and m.center_id = ca.center_id
                                          and m.role = 'specialist' and m.revoked_at is null
                 where ca.child_id = p_child and ca.ended_at is null);
$$;

-- Staff who may act for one child: its assigned specialists and the center's admins.
create function private.comm_is_child_staff(p_child uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select private.is_assigned_specialist(p_child) or private.is_child_admin(p_child);
$$;

-- May the caller change something [p_author] made for [p_child] (null = all families)?
create function private.comm_may_manage(p_center uuid, p_child uuid, p_author uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select private.has_role(p_center, 'admin')
      or (p_child is not null and p_author = (select auth.uid()) and private.is_assigned_specialist(p_child));
$$;

-- An admin names a purpose before reading family texts (D41); writes the audit row.
create function private.comm_admin_read(p_center uuid, p_child uuid, p_table text, p_target uuid,
                                        p_purpose text, p_note text) returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_requires_note boolean;
  v_note text := nullif(trim(coalesce(p_note, '')), '');
begin
  select p.requires_note into v_requires_note
  from public.clinical_read_purposes p where p.code = p_purpose and p.status = 'active';
  if v_requires_note is null or (v_requires_note and v_note is null) or length(v_note) > 500 then
    raise exception 'purpose must be chosen from the list' using errcode = '22023';
  end if;
  perform private.write_audit(p_center, 'clinical.read', p_table, p_target::text, p_child,
                              jsonb_strip_nulls(jsonb_build_object('purposeNote', v_note)), p_purpose, 'dashboard');
end $$;

------------------------------------------------------------------------------
-- 6. Guardian RPCs
------------------------------------------------------------------------------
-- Everything P06 shows for one linked child, in one answer (the app keeps the last one).
create function public.guardian_comm_overview(p_child uuid) returns jsonb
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
    'otherGuardians', exists (select 1 from public.guardian_links gl
        join public.memberships m on m.user_id = gl.guardian_user_id and m.center_id = gl.center_id
                                 and m.role = 'guardian' and m.revoked_at is null
        where gl.child_id = p_child and gl.unlinked_at is null and gl.guardian_user_id <> v_uid),
    'messages', (select coalesce(jsonb_agg(jsonb_build_object(
          'id', m.id, 'mine', m.sender_user_id = v_uid, 'fromStaff', m.from_staff,
          -- Another guardian is not named: guardians do not read each other's profile.
          'sender', case when m.from_staff then p.display_name end,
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

create function private.comm_appointment_json(t public.comm_appointments) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'id', t.id, 'version', t.row_version, 'startsAt', t.starts_at, 'durationMin', t.duration_min,
    'place', t.place, 'purpose', t.purpose, 'note', t.note, 'status', t.status,
    'changeReason', t.change_reason, 'changeNote', t.change_note);
$$;

-- Marks announcements or documents ([p_kind]) as read, or the conversation up to the newest of
-- the given messages. The notifications (A08) about them are read too.
create function public.guardian_comm_mark_read(p_child uuid, p_kind text, p_ids uuid[]) returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid    uuid := (select auth.uid());
  v_center uuid := private.child_center(p_child);
  v_until  timestamptz;
begin
  if v_center is null or not private.is_linked_guardian(p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_ids is null or cardinality(p_ids) > 200 then
    raise exception 'invalid ids' using errcode = '22023';
  end if;
  if p_kind = 'announcement' then
    insert into public.comm_announcement_reads (announcement_id, guardian_user_id)
    select a.id, v_uid from public.comm_announcements a
    where a.id = any (p_ids) and a.status = 'published' and private.comm_can_read_announcement(a.id)
    on conflict do nothing;
  elsif p_kind = 'document' then
    insert into public.comm_document_reads (document_id, guardian_user_id)
    select d.id, v_uid from public.comm_documents d
    where d.id = any (p_ids) and d.status = 'shared' and d.center_id = v_center
      and (d.child_id is null or d.child_id = p_child)
    on conflict do nothing;
  elsif p_kind = 'message' then
    select max(m.created_at) into v_until from public.comm_messages m where m.child_id = p_child and m.id = any (p_ids);
    if v_until is not null then
      insert into public.comm_message_reads as r (child_id, center_id, user_id, last_read_at)
      values (p_child, v_center, v_uid, v_until)
      on conflict (child_id, user_id) do update set last_read_at = greatest(r.last_read_at, excluded.last_read_at);
    end if;
  elsif p_kind <> 'appointment' or p_kind is null then
    raise exception 'unknown kind' using errcode = '22023';
  end if;
  update public.guardian_notifications n set read_at = now()
   where n.guardian_user_id = v_uid and n.read_at is null and n.kind = p_kind and n.target_id = any (p_ids);
end $$;

create function private.comm_add_message(p_id uuid, p_child uuid, p_body text, p_staff boolean) returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_uid    uuid := (select auth.uid());
  v_center uuid := private.child_center(p_child);
  v_body   text := trim(coalesce(p_body, ''));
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
  insert into public.comm_messages (id, center_id, child_id, sender_user_id, from_staff, body)
  values (p_id, v_center, p_child, v_uid, p_staff, v_body);
  perform private.write_audit(v_center, 'comm.message_sent', 'comm_messages', p_id::text, p_child,
                              jsonb_build_object('fromStaff', p_staff), null,
                              case when p_staff then 'dashboard' else 'app' end);
end $$;

create function public.guardian_comm_send_message(p_id uuid, p_child uuid, p_body text) returns void
language plpgsql volatile security definer set search_path = '' as $$
begin
  if not private.is_linked_guardian(p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if not private.comm_has_specialist(p_child) then
    raise exception 'no specialist is assigned to this child' using errcode = 'BNM02';
  end if;
  perform private.comm_add_message(p_id, p_child, p_body, false);
end $$;

-- Confirms the proposed time, or asks for another one. [p_version] is the version the parent
-- saw: an answer to an older proposal is refused (40001) and nothing changes.
create function public.guardian_comm_answer_appointment(p_id uuid, p_version integer, p_confirm boolean,
                                                        p_reason text default null, p_note text default null)
returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  t      public.comm_appointments;
  v_note text := nullif(trim(coalesce(p_note, '')), '');
begin
  select * into t from public.comm_appointments a where a.id = p_id for update;
  if not found or not private.is_linked_guardian(t.child_id) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_confirm is null or length(v_note) > 300
     or (not p_confirm and (p_reason is null or p_reason not in ('other_day', 'other_time', 'other_place', 'not_needed')))
     or (p_confirm and (p_reason is not null or v_note is not null)) then
    raise exception 'invalid answer' using errcode = '22023';
  end if;
  perform private.comm_require_open_child(t.child_id);
  if t.row_version <> coalesce(p_version, -1) or t.status = 'cancelled' then
    raise exception 'the appointment has changed' using errcode = '40001';
  end if;
  if t.starts_at <= now() then
    raise exception 'the appointment is in the past' using errcode = '55000';
  end if;
  update public.comm_appointments a set
    status = case when p_confirm then 'confirmed' else 'change_requested' end,
    change_reason = p_reason, change_note = v_note, row_version = a.row_version + 1,
    answered_by = (select auth.uid()), answered_at = now(), updated_at = now()
   where a.id = p_id;
  perform private.write_audit(t.center_id, case when p_confirm then 'comm.appointment_confirmed'
                                                else 'comm.appointment_change_requested' end,
                              'comm_appointments', p_id::text, t.child_id, '{}'::jsonb, null, 'app');
end $$;

create function public.guardian_comm_submit_form(p_id uuid, p_form uuid, p_child uuid, p_answers jsonb) returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  f public.comm_forms;
begin
  select * into f from public.comm_forms x where x.id = p_form;
  if not found or not private.is_linked_guardian(p_child) or f.center_id <> private.child_center(p_child)
     or (f.child_id is not null and f.child_id <> p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_id is not null and exists (select 1 from public.comm_form_answers a where a.id = p_id and a.form_id = p_form
               and a.child_id = p_child and a.guardian_user_id = (select auth.uid())) then
    return;      -- sent again after a lost answer
  end if;
  if f.status <> 'published' then
    raise exception 'the form is not open' using errcode = '55000';
  end if;
  perform private.comm_require_open_child(p_child);
  if p_id is null or not private.comm_answers_ok(f.questions, p_answers) then
    raise exception 'invalid answers' using errcode = '22023';
  end if;
  begin
    insert into public.comm_form_answers (id, form_id, center_id, child_id, guardian_user_id, answers)
    values (p_id, p_form, f.center_id, p_child, (select auth.uid()), p_answers);
  exception when unique_violation then
    raise exception 'the form is already filled in' using errcode = '40001';
  end;
  perform private.write_audit(f.center_id, 'comm.form_answered', 'comm_forms', p_form::text, p_child, '{}'::jsonb, null, 'app');
end $$;

------------------------------------------------------------------------------
-- 7. Staff RPCs
------------------------------------------------------------------------------
-- Everything W12 lists. A specialist gets their assigned children; an admin all children of
-- the center (threads only as date and count of a child they are assigned to, never a text).
create function public.staff_comm_overview(p_center uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_uid   uuid := (select auth.uid());
  v_admin boolean := private.has_role(p_center, 'admin');
begin
  if p_center is null or not (v_admin or private.has_role(p_center, 'specialist')) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return jsonb_build_object(
    'children', (select coalesce(jsonb_agg(jsonb_build_object(
          'id', c.id, 'name', c.display_name, 'assigned', private.is_assigned_specialist(c.id),
          'open', private.has_active_consent(c.id)) order by c.display_name, c.id), '[]'::jsonb)
        from public.children c where c.center_id = p_center and c.status = 'active'
          and (v_admin or private.is_assigned_specialist(c.id))),
    'threads', (select coalesce(jsonb_agg(jsonb_build_object(
          'childId', x.child_id, 'lastAt', x.last_at, 'lastFromStaff', x.last_from_staff, 'unread', x.unread)
          order by x.last_at desc), '[]'::jsonb)
        from (select m.child_id, max(m.created_at) as last_at,
                     (array_agg(m.from_staff order by m.created_at desc))[1] as last_from_staff,
                     count(*) filter (where not m.from_staff and private.is_assigned_specialist(m.child_id)
                                        and m.created_at > coalesce(r.last_read_at, '-infinity')) as unread
              from public.comm_messages m
              left join public.comm_message_reads r on r.child_id = m.child_id and r.user_id = v_uid
              where m.center_id = p_center and (v_admin or private.is_assigned_specialist(m.child_id))
              group by m.child_id) x),
    'announcements', (select coalesce(jsonb_agg(jsonb_build_object(
          'id', a.id, 'title', a.title, 'body', a.body, 'status', a.status, 'audience', a.audience,
          'childIds', (select coalesce(jsonb_agg(ac.child_id), '[]'::jsonb) from public.comm_announcement_children ac
                       where ac.announcement_id = a.id),
          'at', coalesce(a.withdrawn_at, a.published_at, a.updated_at),
          'readCount', (select count(*) from public.comm_announcement_reads r where r.announcement_id = a.id),
          'mayManage', v_admin or private.comm_may_manage_announcement(a.id))
          order by coalesce(a.published_at, a.updated_at) desc, a.id), '[]'::jsonb)
        from public.comm_announcements a where a.center_id = p_center and private.comm_can_read_announcement(a.id)),
    'appointments', (select coalesce(jsonb_agg(private.comm_appointment_json(t)
          || jsonb_build_object('childId', t.child_id) order by t.starts_at, t.id), '[]'::jsonb)
        from public.comm_appointments t where t.center_id = p_center and private.comm_is_child_staff(t.child_id)
          and t.starts_at > now() - interval '180 days'),
    'documents', (select coalesce(jsonb_agg(jsonb_build_object(
          'id', d.id, 'childId', d.child_id, 'title', d.title, 'mimeType', d.mime_type, 'sizeBytes', d.size_bytes,
          'filePath', d.file_path, 'status', d.status, 'at', coalesce(d.withdrawn_at, d.shared_at),
          'readCount', (select count(*) from public.comm_document_reads r where r.document_id = d.id),
          'mayManage', private.comm_may_manage(d.center_id, d.child_id, d.created_by))
          order by d.shared_at desc, d.id), '[]'::jsonb)
        from public.comm_documents d where d.center_id = p_center and d.status <> 'uploading'
          and private.comm_can_read_shared(d.center_id, d.child_id, d.created_by, false, false)),
    'forms', (select coalesce(jsonb_agg(jsonb_build_object(
          'id', f.id, 'childId', f.child_id, 'title', f.title, 'intro', f.intro, 'questions', f.questions,
          'status', f.status, 'at', coalesce(f.withdrawn_at, f.published_at, f.updated_at),
          'answerCount', (select count(*) from public.comm_form_answers fa where fa.form_id = f.id
                            and private.comm_is_child_staff(fa.child_id)),
          'mayManage', private.comm_may_manage(f.center_id, f.child_id, f.created_by))
          order by coalesce(f.published_at, f.updated_at) desc, f.id), '[]'::jsonb)
        from public.comm_forms f where f.center_id = p_center
          and private.comm_can_read_shared(f.center_id, f.child_id, f.created_by, false, f.status = 'draft')));
end $$;

-- Unread messages of the caller's assigned children (badge of the menu).
create function public.staff_comm_unread() returns integer
language sql stable security definer set search_path = '' as $$
  select count(*)::integer from public.comm_messages m
  left join public.comm_message_reads r on r.child_id = m.child_id and r.user_id = (select auth.uid())
  where not m.from_staff and private.is_assigned_specialist(m.child_id)
    and m.created_at > coalesce(r.last_read_at, '-infinity');
$$;

-- The conversation of one child, newest first. An assigned specialist reads it directly and it
-- is marked as read; an admin must give a purpose (D32, D41).
create function public.staff_comm_thread(p_child uuid, p_purpose text default null, p_purpose_note text default null)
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
    'mayWrite', v_assigned,
    'messages', (select coalesce(jsonb_agg(jsonb_build_object(
          'id', m.id, 'mine', m.sender_user_id = v_uid, 'fromStaff', m.from_staff, 'sender', p.display_name,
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

create function public.staff_comm_send_message(p_id uuid, p_child uuid, p_body text) returns void
language plpgsql volatile security definer set search_path = '' as $$
begin
  if not private.is_assigned_specialist(p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  perform private.comm_add_message(p_id, p_child, p_body, true);
  perform private.notify_guardians(p_child, 'message', 'comm_messages', p_id);
end $$;

-- An admin, or the author while every chosen child is still assigned to them.
create function private.comm_may_manage_announcement(p_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.comm_announcements a where a.id = p_id
    and (private.has_role(a.center_id, 'admin')
         or (private.has_role(a.center_id, 'specialist') and a.created_by = (select auth.uid()) and a.audience = 'children'
             and not exists (select 1 from public.comm_announcement_children ac
                             where ac.announcement_id = a.id and not private.is_assigned_specialist(ac.child_id)))));
$$;

-- Creates ([p_id] null) or changes an announcement that is not published. A withdrawn one
-- becomes a draft again. [p_children] null or empty = all families (admin only).
create function public.staff_comm_save_announcement(p_center uuid, p_id uuid, p_title jsonb, p_body jsonb, p_children uuid[])
returns uuid
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_id       uuid := p_id;
  v_children uuid[] := (select coalesce(array_agg(distinct c), '{}') from unnest(coalesce(p_children, '{}')) c);
  v_admin    boolean := private.has_role(p_center, 'admin');
begin
  if p_center is null or not (v_admin or private.has_role(p_center, 'specialist'))
     or (cardinality(v_children) = 0 and not v_admin)
     or exists (select 1 from unnest(v_children) c
                where not (private.is_assigned_specialist(c) or (v_admin and private.child_center(c) = p_center))
                   or private.child_center(c) is distinct from p_center) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if not private.comm_text_ok(p_title, 120) or not private.comm_text_ok(p_body, 4000) then
    raise exception 'title and text need at least one language' using errcode = '22023';
  end if;
  if v_id is null then
    insert into public.comm_announcements (center_id, title, body, audience, created_by)
    values (p_center, p_title, p_body, case when cardinality(v_children) = 0 then 'all' else 'children' end, (select auth.uid()))
    returning id into v_id;
  else
    if not private.comm_may_manage_announcement(v_id)
       or not exists (select 1 from public.comm_announcements a where a.id = v_id and a.center_id = p_center) then
      raise exception 'not allowed' using errcode = '42501';
    end if;
    update public.comm_announcements a set title = p_title, body = p_body, status = 'draft', updated_at = now(),
           published_at = null, withdrawn_at = null,
           audience = case when cardinality(v_children) = 0 then 'all' else 'children' end
     where a.id = v_id and a.status <> 'published';
    if not found then
      raise exception 'a published announcement cannot be changed' using errcode = '55000';
    end if;
    delete from public.comm_announcement_children ac where ac.announcement_id = v_id;
    delete from public.comm_announcement_reads r where r.announcement_id = v_id;
  end if;
  insert into public.comm_announcement_children (announcement_id, center_id, child_id)
  select v_id, p_center, c from unnest(v_children) c;
  perform private.write_audit(p_center, 'comm.announcement_saved', 'comm_announcements', v_id::text, null, '{}'::jsonb, null, 'dashboard');
  return v_id;
end $$;

create function public.staff_comm_publish_announcement(p_id uuid) returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  a public.comm_announcements;
begin
  select * into a from public.comm_announcements x where x.id = p_id for update;
  if not found or not private.comm_may_manage_announcement(p_id) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if a.status <> 'draft' then
    raise exception 'only a draft can be published' using errcode = '55000';
  end if;
  update public.comm_announcements x set status = 'published', published_at = now(), updated_at = now() where x.id = p_id;
  perform private.comm_notify_audience(a.center_id,
    case when a.audience = 'children'
         then (select array_agg(ac.child_id) from public.comm_announcement_children ac where ac.announcement_id = p_id) end,
    'announcement', 'comm_announcements', p_id);
  perform private.write_audit(a.center_id, 'comm.announcement_published', 'comm_announcements', p_id::text, null,
                              jsonb_build_object('audience', a.audience), null, 'dashboard');
end $$;

create function public.staff_comm_withdraw_announcement(p_id uuid) returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_center uuid;
begin
  if not private.comm_may_manage_announcement(p_id) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  update public.comm_announcements x set status = 'withdrawn', withdrawn_at = now(), updated_at = now()
   where x.id = p_id and x.status = 'published' returning x.center_id into v_center;
  if not found then
    raise exception 'only a published announcement can be withdrawn' using errcode = '55000';
  end if;
  perform private.write_audit(v_center, 'comm.announcement_withdrawn', 'comm_announcements', p_id::text, null, '{}'::jsonb, null, 'dashboard');
end $$;

-- Proposes an appointment ([p_id] null) or a new time for an existing one. The family is asked
-- (again); a cancelled one is not reused.
create function public.staff_comm_propose_appointment(p_id uuid, p_version integer, p_child uuid, p_starts_at timestamptz,
                                                      p_duration integer, p_place text, p_purpose text, p_note text)
returns uuid
language plpgsql volatile security definer set search_path = '' as $$
declare
  t      public.comm_appointments;
  v_id   uuid := p_id;
  v_note text := nullif(trim(coalesce(p_note, '')), '');
begin
  if not private.comm_is_child_staff(p_child) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  perform private.comm_require_open_child(p_child);
  if p_starts_at is null or p_starts_at <= now() or p_starts_at > now() + interval '1 year' then
    raise exception 'the time must be in the coming year' using errcode = '22023';
  end if;
  if v_id is null then
    insert into public.comm_appointments (center_id, child_id, starts_at, duration_min, place, purpose, note, created_by)
    values (private.child_center(p_child), p_child, p_starts_at, p_duration, p_place, p_purpose, v_note, (select auth.uid()))
    returning id into v_id;
  else
    select * into t from public.comm_appointments x where x.id = v_id and x.child_id = p_child for update;
    if not found then
      raise exception 'not allowed' using errcode = '42501';
    end if;
    if t.row_version <> coalesce(p_version, -1) then
      raise exception 'the appointment has changed' using errcode = '40001';
    end if;
    if t.status = 'cancelled' then
      raise exception 'the appointment is cancelled' using errcode = '55000';
    end if;
    update public.comm_appointments x set
      starts_at = p_starts_at, duration_min = p_duration, place = p_place, purpose = p_purpose, note = v_note,
      status = 'proposed', change_reason = null, change_note = null, answered_by = null, answered_at = null,
      row_version = x.row_version + 1, updated_at = now()
     where x.id = v_id;
  end if;
  perform private.notify_guardians(p_child, 'appointment', 'comm_appointments', v_id);
  perform private.write_audit(private.child_center(p_child), 'comm.appointment_proposed', 'comm_appointments', v_id::text,
                              p_child, '{}'::jsonb, null, 'dashboard');
  return v_id;
end $$;

create function public.staff_comm_cancel_appointment(p_id uuid) returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  t public.comm_appointments;
begin
  select * into t from public.comm_appointments x where x.id = p_id for update;
  if not found or not private.comm_is_child_staff(t.child_id) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if t.status = 'cancelled' then
    return;
  end if;
  if t.starts_at <= now() then
    raise exception 'the appointment is in the past' using errcode = '55000';
  end if;
  update public.comm_appointments x set status = 'cancelled', row_version = x.row_version + 1, updated_at = now() where x.id = p_id;
  perform private.notify_guardians(t.child_id, 'appointment', 'comm_appointments', p_id);
  perform private.write_audit(t.center_id, 'comm.appointment_cancelled', 'comm_appointments', p_id::text, t.child_id, '{}'::jsonb, null, 'dashboard');
end $$;

-- Raises unless the caller may share something new with [p_child] (null = all families).
create function private.comm_require_sharer(p_center uuid, p_child uuid) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if p_center is null
     or (p_child is null and not private.has_role(p_center, 'admin'))
     or (p_child is not null and (private.child_center(p_child) is distinct from p_center
                                  or not private.comm_is_child_staff(p_child))) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_child is not null then
    perform private.comm_require_open_child(p_child);
  end if;
end $$;

-- Step 1 of sharing a file: announces it and answers {id, path}. Step 2: the browser uploads to
-- that path. Step 3: staff_comm_confirm_document shares it.
create function public.staff_comm_new_document(p_center uuid, p_child uuid, p_title jsonb, p_mime_type text, p_size integer)
returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_id   uuid := gen_random_uuid();
  v_path text;
begin
  perform private.comm_require_sharer(p_center, p_child);
  if p_mime_type is null or p_mime_type not in ('application/pdf', 'image/jpeg', 'image/png')
     or p_size is null or p_size not between 1 and 10485760 then
    raise exception 'only PDF, JPEG or PNG up to 10 MB' using errcode = '22023';
  end if;
  -- No original file name: it may hold a person's name.
  v_path := p_center || '/' || v_id || '/file.'
         || case p_mime_type when 'application/pdf' then 'pdf' when 'image/jpeg' then 'jpg' else 'png' end;
  insert into public.comm_documents (id, center_id, child_id, title, file_path, mime_type, size_bytes, created_by)
  values (v_id, p_center, p_child, p_title, v_path, p_mime_type, p_size, (select auth.uid()));
  return jsonb_build_object('id', v_id, 'path', v_path);
end $$;

create function public.staff_comm_confirm_document(p_id uuid) returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  d public.comm_documents;
begin
  select * into d from public.comm_documents x where x.id = p_id for update;
  if not found or d.created_by <> (select auth.uid()) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  perform private.comm_require_sharer(d.center_id, d.child_id);
  if d.status <> 'uploading' then
    raise exception 'already shared' using errcode = '55000';
  end if;
  if not exists (select 1 from storage.objects o where o.bucket_id = 'family-documents' and o.name = d.file_path) then
    raise exception 'the file has not been uploaded' using errcode = 'BNM03';
  end if;
  update public.comm_documents x set status = 'shared', shared_at = now() where x.id = p_id;
  perform private.comm_notify_audience(d.center_id, case when d.child_id is null then null else array[d.child_id] end,
                                       'document', 'comm_documents', p_id);
  perform private.write_audit(d.center_id, 'comm.document_shared', 'comm_documents', p_id::text, d.child_id, '{}'::jsonb, null, 'dashboard');
end $$;

create function public.staff_comm_withdraw_document(p_id uuid) returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  d public.comm_documents;
begin
  select * into d from public.comm_documents x where x.id = p_id for update;
  if not found or not private.comm_may_manage(d.center_id, d.child_id, d.created_by) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  update public.comm_documents x set status = 'withdrawn', withdrawn_at = now() where x.id = p_id and x.status <> 'withdrawn';
  perform private.write_audit(d.center_id, 'comm.document_withdrawn', 'comm_documents', p_id::text, d.child_id, '{}'::jsonb, null, 'dashboard');
end $$;

-- Creates or changes a draft form. A published form is never changed: its answers would lose
-- their meaning.
create function public.staff_comm_save_form(p_center uuid, p_id uuid, p_child uuid, p_title jsonb, p_intro jsonb, p_questions jsonb)
returns uuid
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_id uuid := p_id;
begin
  perform private.comm_require_sharer(p_center, p_child);
  if not private.comm_text_ok(p_title, 120) or not private.comm_questions_ok(p_questions)
     or (p_intro is not null and not private.comm_text_ok(p_intro, 1000)) then
    raise exception 'invalid form' using errcode = '22023';
  end if;
  if v_id is null then
    insert into public.comm_forms (center_id, child_id, title, intro, questions, created_by)
    values (p_center, p_child, p_title, p_intro, p_questions, (select auth.uid())) returning id into v_id;
  else
    if not exists (select 1 from public.comm_forms f where f.id = v_id and f.center_id = p_center
                     and private.comm_may_manage(f.center_id, f.child_id, f.created_by)) then
      raise exception 'not allowed' using errcode = '42501';
    end if;
    update public.comm_forms f set child_id = p_child, title = p_title, intro = p_intro, questions = p_questions, updated_at = now()
     where f.id = v_id and f.status = 'draft';
    if not found then
      raise exception 'only a draft can be changed' using errcode = '55000';
    end if;
  end if;
  perform private.write_audit(p_center, 'comm.form_saved', 'comm_forms', v_id::text, p_child, '{}'::jsonb, null, 'dashboard');
  return v_id;
end $$;

create function public.staff_comm_publish_form(p_id uuid) returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  f public.comm_forms;
begin
  select * into f from public.comm_forms x where x.id = p_id for update;
  if not found or not private.comm_may_manage(f.center_id, f.child_id, f.created_by) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if f.child_id is not null then
    perform private.comm_require_open_child(f.child_id);
  end if;
  if f.status <> 'draft' then
    raise exception 'only a draft can be published' using errcode = '55000';
  end if;
  update public.comm_forms x set status = 'published', published_at = now(), updated_at = now() where x.id = p_id;
  perform private.comm_notify_audience(f.center_id, case when f.child_id is null then null else array[f.child_id] end,
                                       'document', 'comm_forms', p_id);
  perform private.write_audit(f.center_id, 'comm.form_published', 'comm_forms', p_id::text, f.child_id, '{}'::jsonb, null, 'dashboard');
end $$;

create function public.staff_comm_withdraw_form(p_id uuid) returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  f public.comm_forms;
begin
  select * into f from public.comm_forms x where x.id = p_id for update;
  if not found or not private.comm_may_manage(f.center_id, f.child_id, f.created_by) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if f.status <> 'published' then
    raise exception 'only a published form can be withdrawn' using errcode = '55000';
  end if;
  update public.comm_forms x set status = 'withdrawn', withdrawn_at = now(), updated_at = now() where x.id = p_id;
  perform private.write_audit(f.center_id, 'comm.form_withdrawn', 'comm_forms', p_id::text, f.child_id, '{}'::jsonb, null, 'dashboard');
end $$;

-- Answers of the caller's assigned children; an admin who gives a purpose reads all of them.
create function public.staff_comm_form_answers(p_form uuid, p_purpose text default null, p_purpose_note text default null)
returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  f     public.comm_forms;
  v_all boolean := false;
begin
  select * into f from public.comm_forms x where x.id = p_form;
  if not found or not private.comm_can_read_shared(f.center_id, f.child_id, f.created_by, false, f.status = 'draft') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if private.has_role(f.center_id, 'admin') and (p_purpose is not null or not private.has_role(f.center_id, 'specialist')) then
    perform private.comm_admin_read(f.center_id, f.child_id, 'comm_forms', p_form, p_purpose, p_purpose_note);
    v_all := true;
  end if;
  return (select coalesce(jsonb_agg(jsonb_build_object(
            'childId', a.child_id, 'childName', c.display_name, 'answers', a.answers, 'submittedAt', a.submitted_at)
            order by a.submitted_at desc), '[]'::jsonb)
          from public.comm_form_answers a join public.children c on c.id = a.child_id
          where a.form_id = p_form and (v_all or private.is_assigned_specialist(a.child_id)));
end $$;

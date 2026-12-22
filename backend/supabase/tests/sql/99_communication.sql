-- BK-030 · Communication (P06, W12): announcements, messages, appointments, documents and
-- forms, with the negative access tests: another family, an unassigned specialist, another
-- center, consent withdrawn, anonymous. Seed: Nour (consent; Guardian One; Specialists One and
-- Three), Salma (no consent; Guardian Two; Specialist One), Omar (center B).
begin;

create function tests.m(n int) returns uuid language sql immutable as $$
  select ('00000000-0000-4000-a100-' || lpad(n::text, 12, '0'))::uuid; $$;
create function tests.consent(p_child uuid, p_guardian uuid, p_action text) returns void
language sql as $$
  insert into public.consent_records (center_id, child_id, guardian_user_id, consent_text_id, action, recorded_by, recorded_at)
  values (tests.u('center_a'), p_child, p_guardian, tests.u('consent_ar'), p_action, p_guardian, clock_timestamp()); $$;
create temp table ids (k text primary key, id uuid);
grant all on ids to authenticated;
create function tests.id(p text) returns uuid language sql stable as $$ select id from ids where k = p $$;

------------------------------------------------------------------ messages
select tests.login(tests.u('guardian_one'));
select tests.lives($$select public.guardian_comm_send_message(tests.m(1), tests.u('nour'), '  A fictional question ')$$,
  'a guardian writes to the specialists of the linked child');
select tests.lives($$select public.guardian_comm_send_message(tests.m(1), tests.u('nour'), 'A fictional question')$$,
  'the same message sent again after a lost answer is accepted');
select tests.is((select count(*) from public.comm_messages), 1::bigint, '... and stored once');
select tests.throws($$select public.guardian_comm_send_message(tests.m(1), tests.u('nour'), 'Other text')$$, '22023',
  'a sent message cannot be replaced');
select tests.throws($$select public.guardian_comm_send_message(tests.m(2), tests.u('nour'), '   ')$$, '22023', 'an empty message is refused');
select tests.throws($$select public.guardian_comm_send_message(tests.m(2), tests.u('nour'), repeat('x', 2001))$$, '22023', 'a too long message is refused');
select tests.throws($$select public.guardian_comm_send_message(tests.m(2), tests.u('salma'), 'x')$$, '42501',
  'another family: no message about a child that is not linked');
select tests.throws($$insert into public.comm_messages (id, center_id, child_id, sender_user_id, from_staff, body)
  values (tests.m(3), tests.u('center_a'), tests.u('nour'), tests.u('guardian_one'), true, 'forged')$$, '42501', 'no direct insert');
select tests.throws($$update public.comm_messages set body = 'changed'$$, '42501', 'a sent message cannot be edited');
select tests.is(public.guardian_comm_overview(tests.u('nour'))->>'blocked', null, 'writing is open with consent');
select tests.is(jsonb_array_length(public.guardian_comm_overview(tests.u('nour'))->'readers'), 2, 'the parent sees which specialists read');
select tests.is(public.guardian_comm_overview(tests.u('nour'))->>'otherGuardians', 'false', 'and whether another guardian reads');
select tests.throws($$select public.staff_comm_thread(tests.u('nour'))$$, '42501', 'a guardian cannot use the staff read');

select tests.login(tests.u('guardian_two'));
select tests.is(tests.rows('select * from public.comm_messages'), 0::bigint, 'another family reads no message (RLS)');
select tests.throws($$select public.guardian_comm_overview(tests.u('nour'))$$, '42501', 'another family cannot open the overview');
select tests.throws($$select public.guardian_comm_mark_read(tests.u('nour'), 'message', array[tests.m(1)])$$, '42501', '... or mark it read');
select tests.throws($$select public.guardian_comm_send_message(tests.m(4), tests.u('salma'), 'x')$$, 'BNM01',
  'without consent no message is stored');

select tests.login(tests.u('spec_two'));
select tests.is(tests.rows('select * from public.comm_messages'), 0::bigint, 'an unassigned specialist reads no message (RLS)');
select tests.throws($$select public.staff_comm_thread(tests.u('nour'))$$, '42501', 'an unassigned specialist cannot open the conversation');
select tests.throws($$select public.staff_comm_thread(tests.u('nour'), 'case_review')$$, '42501', '... not even with a purpose');
select tests.throws($$select public.staff_comm_send_message(tests.m(5), tests.u('nour'), 'x')$$, '42501', '... or write');
select tests.is(public.staff_comm_unread(), 0, '... and has no badge');

select tests.login(tests.u('spec_one'));
select tests.is(public.staff_comm_unread(), 1, 'the assigned specialist has one unread message');
select tests.is(public.staff_comm_overview(tests.u('center_a')) #>> '{threads,0,unread}', '1', '... also in the list');
select tests.is(public.staff_comm_thread(tests.u('nour')) #>> '{messages,0,body}', 'A fictional question', 'the assigned specialist reads it');
select tests.is(public.staff_comm_unread(), 0, 'opening the conversation marks it as read');
select tests.lives($$select public.staff_comm_send_message(tests.m(6), tests.u('nour'), 'A fictional answer')$$, 'the specialist answers');
select tests.lives($$select public.staff_comm_send_message(tests.m(7), tests.u('nour'), 'And one more')$$, 'and writes once more');
select tests.throws($$select public.staff_comm_send_message(tests.m(8), tests.u('salma'), 'x')$$, 'BNM01', 'staff cannot write without consent');
select tests.login(tests.u('spec_three'));
select tests.is(public.staff_comm_unread(), 1, 'read marks are per person');

select tests.login(tests.u('admin_a'));
select tests.is(tests.rows('select * from public.comm_messages'), 0::bigint, 'an admin reads no message directly');
select tests.throws($$select public.staff_comm_thread(tests.u('nour'))$$, '22023', 'an admin must give a purpose (D41)');
select tests.is(public.staff_comm_thread(tests.u('nour'), 'guardian_request')->>'mayWrite', 'false', 'an admin with a purpose reads, and does not write');
select tests.throws($$select public.staff_comm_send_message(tests.m(9), tests.u('nour'), 'x')$$, '42501', 'an admin cannot write in a conversation');
select tests.login(tests.u('admin_b'));
select tests.throws($$select public.staff_comm_thread(tests.u('nour'), 'case_review')$$, '42501', 'the admin of another center cannot read');
select tests.throws($$select public.staff_comm_overview(tests.u('center_a'))$$, '42501', '... or list anything');
select tests.logout();
select tests.ok(exists (select 1 from public.audit_log where action = 'clinical.read' and target_table = 'comm_messages'
                        and purpose = 'guardian_request' and actor_id = tests.u('admin_a')), 'the admin read is audited with its purpose');

select tests.login(tests.u('guardian_one'));
select tests.is((select count(*) from jsonb_array_elements(public.guardian_comm_overview(tests.u('nour'))->'messages') e
                 where not (e->>'read')::boolean), 2::bigint, 'two unread answers for the guardian');
select tests.is((select count(*) from jsonb_array_elements(public.guardian_notifications()) e where e->>'kind' = 'message'), 1::bigint,
  'one notification for several unread messages');
select tests.ok(public.guardian_notifications()::text !~ 'fictional answer|one more', 'a notification holds no message text (FR-NT-03)');
select tests.lives($$select public.guardian_comm_mark_read(tests.u('nour'), 'message', array[tests.m(6), tests.m(7)])$$, 'the guardian reads');
select tests.ok((select bool_and((e->>'read')::boolean) from jsonb_array_elements(public.guardian_comm_overview(tests.u('nour'))->'messages') e), 'all read');
select tests.ok((select bool_and((e->>'read')::boolean) from jsonb_array_elements(public.guardian_notifications()) e where e->>'kind' = 'message'),
  'the notification is read too');

------------------------------------------------------------------ announcements
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.staff_comm_save_announcement(tests.u('center_a'), null, '{"en":"T"}', '{"en":"B"}', null)$$, '42501',
  'only an admin writes to all families');
select tests.throws($$select public.staff_comm_save_announcement(tests.u('center_a'), null, '{"en":"T"}', '{"en":"B"}', array[tests.u('omar')])$$, '42501',
  'no announcement for a child of another center');
insert into ids select 'ann_nour', public.staff_comm_save_announcement(tests.u('center_a'), null, '{"ar":"عنوان"}', '{"ar":"نص تجريبي"}', array[tests.u('nour')]);
select tests.login(tests.u('spec_two'));
select tests.throws($$select public.staff_comm_save_announcement(tests.u('center_a'), null, '{"en":"T"}', '{"en":"B"}', array[tests.u('nour')])$$, '42501',
  'an unassigned specialist cannot write to a family');
select tests.throws($$select public.staff_comm_publish_announcement(tests.id('ann_nour'))$$, '42501', '... or publish the draft of a colleague');
select tests.login(tests.u('admin_a'));
select tests.throws($$select public.staff_comm_save_announcement(tests.u('center_a'), null, '{}', '{"en":"B"}', null)$$, '22023', 'a title needs one language');
select tests.throws($$select public.staff_comm_save_announcement(tests.u('center_a'), null, '{"en":"T","it":"T"}', '{"en":"B"}', null)$$, '22023', 'only ar and en');
insert into ids select 'ann_all', public.staff_comm_save_announcement(tests.u('center_a'), null, '{"ar":"عطلة","en":"Holiday"}', '{"en":"Closed"}', null);
select tests.login(tests.u('guardian_one'));
select tests.is(tests.rows('select * from public.comm_announcements'), 0::bigint, 'drafts are not visible to families');
select tests.throws($$select public.staff_comm_publish_announcement(tests.id('ann_all'))$$, '42501', 'a guardian cannot publish');
select tests.login(tests.u('spec_one'));
select public.staff_comm_publish_announcement(tests.id('ann_nour'));
select tests.throws($$select public.staff_comm_save_announcement(tests.u('center_a'), tests.id('ann_nour'), '{"en":"T"}', '{"en":"B"}', array[tests.u('nour')])$$,
  '55000', 'a published announcement cannot be changed');
select tests.login(tests.u('admin_a'));
select public.staff_comm_publish_announcement(tests.id('ann_all'));
select tests.login(tests.u('guardian_one'));
select tests.is(jsonb_array_length(public.guardian_comm_overview(tests.u('nour'))->'announcements'), 2, 'the family reads both');
select public.guardian_comm_mark_read(tests.u('nour'), 'announcement', array[tests.id('ann_all')]);
select tests.is((select count(*) from jsonb_array_elements(public.guardian_comm_overview(tests.u('nour'))->'announcements') e
                 where (e->>'read')::boolean), 1::bigint, 'read mark per announcement');
select tests.login(tests.u('guardian_two'));
select tests.is(tests.rows('select * from public.comm_announcements'), 1::bigint, 'another family reads only the one for all families');
select tests.is(tests.rows('select * from public.comm_announcement_children'), 0::bigint, '... and not who else was chosen');
select tests.is(jsonb_array_length(public.guardian_comm_overview(tests.u('salma'))->'announcements'), 1, '... also without consent');
select public.guardian_comm_mark_read(tests.u('salma'), 'announcement', array[tests.id('ann_nour')]);
select tests.is(tests.rows('select * from public.comm_announcement_reads'), 0::bigint, 'no read mark on an announcement for others');
select tests.login(tests.u('admin_a'));
select tests.lives($$select public.staff_comm_withdraw_announcement(tests.id('ann_all'))$$, 'an admin withdraws');
select tests.login(tests.u('guardian_two'));
select tests.is(tests.rows('select * from public.comm_announcements'), 0::bigint, 'a withdrawn announcement disappears');
select tests.ok(not exists (select 1 from jsonb_array_elements(public.guardian_notifications()) e where e->>'kind' = 'announcement'),
  '... and so does its notification');

------------------------------------------------------------------ appointments
select tests.login(tests.u('spec_two'));
select tests.throws($$select public.staff_comm_propose_appointment(null, null, tests.u('nour'), now() + interval '2 days', 45, 'center', 'session', null)$$,
  '42501', 'an unassigned specialist cannot propose');
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.staff_comm_propose_appointment(null, null, tests.u('salma'), now() + interval '2 days', 45, 'center', 'session', null)$$,
  'BNM01', 'no appointment without consent');
select tests.throws($$select public.staff_comm_propose_appointment(null, null, tests.u('nour'), now() - interval '1 day', 45, 'center', 'session', null)$$,
  '22023', 'not in the past');
select tests.throws($$select public.staff_comm_propose_appointment(null, null, tests.u('nour'), now() + interval '2 days', 45, 'moon', 'session', null)$$,
  '23514', 'the place is one of the list');
insert into ids select 'appt', public.staff_comm_propose_appointment(null, null, tests.u('nour'), now() + interval '2 days', 45, 'center', 'follow_up', 'Fictional note');
select tests.login(tests.u('guardian_two'));
select tests.is(tests.rows('select * from public.comm_appointments'), 0::bigint, 'another family sees no appointment');
select tests.throws($$select public.guardian_comm_answer_appointment(tests.id('appt'), 1, true)$$, '42501', '... and cannot answer');
select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.guardian_comm_answer_appointment(tests.id('appt'), 1, false)$$, '22023', 'another time needs a reason');
select tests.lives($$select public.guardian_comm_answer_appointment(tests.id('appt'), 1, false, 'other_day', 'Sunday please')$$, 'the family asks for another time');
select tests.throws($$select public.guardian_comm_answer_appointment(tests.id('appt'), 1, true)$$, '40001', 'an answer to an old version is refused');
select tests.throws($$update public.comm_appointments set status = 'confirmed'$$, '42501', 'no direct update');
select tests.login(tests.u('admin_a'));
select tests.lives($$select public.staff_comm_propose_appointment(tests.id('appt'), 2, tests.u('nour'), now() + interval '3 days', 45, 'center', 'follow_up', null)$$,
  'an admin proposes a new time');
select tests.login(tests.u('guardian_one'));
select tests.lives($$select public.guardian_comm_answer_appointment(tests.id('appt'), 3, true)$$, 'the family confirms');
select tests.is(public.guardian_comm_overview(tests.u('nour')) #>> '{appointments,0,status}', 'confirmed', 'confirmed');
select tests.is((select count(*) from jsonb_array_elements(public.guardian_notifications()) e where e->>'kind' = 'appointment'), 2::bigint,
  'the family is told about each proposal');
select tests.throws($$select public.staff_comm_cancel_appointment(tests.id('appt'))$$, '42501', 'a guardian cannot cancel for the center');

------------------------------------------------------------------ documents
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.staff_comm_new_document(tests.u('center_a'), null, '{"en":"D"}', 'application/pdf', 1000)$$, '42501', 'only an admin shares with all families');
select tests.throws($$select public.staff_comm_new_document(tests.u('center_a'), tests.u('nour'), '{"en":"D"}', 'text/html', 1000)$$, '22023', 'only PDF, JPEG, PNG');
select tests.throws($$select public.staff_comm_new_document(tests.u('center_a'), tests.u('nour'), '{"en":"D"}', 'application/pdf', 10485761)$$, '22023', 'at most 10 MB');
insert into ids select 'doc', (public.staff_comm_new_document(tests.u('center_a'), tests.u('nour'), '{"en":"Doc"}', 'application/pdf', 1000)->>'id')::uuid;
select tests.throws($$select public.staff_comm_confirm_document(tests.id('doc'))$$, 'BNM03', 'a document without its file is not shared');
select tests.throws($$insert into storage.objects (bucket_id, name) values ('family-documents', 'free/path.pdf')$$, '42501', 'no upload to a free path');
select tests.login(tests.u('spec_three'));
select tests.throws($$insert into storage.objects (bucket_id, name) select 'family-documents', tests.u('center_a') || '/' || tests.id('doc') || '/file.pdf'$$,
  '42501', 'only the announcing person uploads');
select tests.login(tests.u('spec_one'));
select tests.lives($$insert into storage.objects (bucket_id, name) select 'family-documents', file_path from public.comm_documents$$, 'the announced file is uploaded');
select tests.login(tests.u('guardian_one'));
select tests.is(tests.rows($$select * from storage.objects where bucket_id = 'family-documents'$$), 0::bigint, 'not readable before it is shared');
select tests.login(tests.u('spec_one'));
select tests.lives($$select public.staff_comm_confirm_document(tests.id('doc'))$$, 'shared');
select tests.throws($$insert into storage.objects (bucket_id, name) select 'family-documents', file_path || 'x' from public.comm_documents$$, '42501', 'no second upload');
select tests.is(tests.affected($$update storage.objects set name = 'x' where bucket_id = 'family-documents'$$), 0::bigint, 'a shared file cannot be exchanged');
select tests.login(tests.u('guardian_one'));
select tests.is(tests.rows($$select * from storage.objects where bucket_id = 'family-documents'$$), 1::bigint, 'the family opens the file');
select tests.is(jsonb_array_length(public.guardian_comm_overview(tests.u('nour'))->'documents'), 1, '... and sees it in the list');
select tests.login(tests.u('guardian_two'));
select tests.is(tests.rows($$select * from storage.objects where bucket_id = 'family-documents'$$), 0::bigint, 'another family cannot open the file');
select tests.is(tests.rows('select * from public.comm_documents'), 0::bigint, '... or see it');
select tests.login(tests.u('spec_two'));
select tests.is(tests.rows($$select * from storage.objects where bucket_id = 'family-documents'$$), 0::bigint, 'an unassigned specialist cannot open the file');
select tests.login(tests.u('spec_one'));
select tests.lives($$select public.staff_comm_withdraw_document(tests.id('doc'))$$, 'withdrawn');
select tests.login(tests.u('guardian_one'));
select tests.is(tests.rows($$select * from storage.objects where bucket_id = 'family-documents'$$), 0::bigint, 'a withdrawn file cannot be opened');

------------------------------------------------------------------ forms
select tests.login(tests.u('admin_a'));
select tests.throws($$select public.staff_comm_save_form(tests.u('center_a'), null, null, '{"en":"F"}', null, '[{"id":"q1","kind":"photo","text":{"en":"?"},"required":true}]')$$,
  '22023', 'only the fixed question kinds');
select tests.throws($$select public.staff_comm_save_form(tests.u('center_a'), null, null, '{"en":"F"}', null, '[{"id":"q1","kind":"one_choice","text":{"en":"?"},"required":true,"options":[{"id":"a","text":{"en":"A"}}]}]')$$,
  '22023', 'a choice needs two options');
insert into ids select 'form', public.staff_comm_save_form(tests.u('center_a'), null, null, '{"en":"Trip"}', '{"en":"Fictional"}',
  '[{"id":"q1","kind":"yes_no","text":{"en":"Coming?"},"required":true},
    {"id":"q2","kind":"one_choice","text":{"en":"When?"},"required":false,"options":[{"id":"a","text":{"en":"A"}},{"id":"b","text":{"en":"B"}}]},
    {"id":"q3","kind":"short_text","text":{"en":"Note"},"required":false}]');
select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.guardian_comm_submit_form(tests.m(20), tests.id('form'), tests.u('nour'), '{"q1":true}')$$, '55000', 'a draft cannot be filled in');
select tests.login(tests.u('admin_a'));
select public.staff_comm_publish_form(tests.id('form'));
select tests.throws($$select public.staff_comm_save_form(tests.u('center_a'), tests.id('form'), null, '{"en":"X"}', null, '[{"id":"q1","kind":"yes_no","text":{"en":"?"},"required":true}]')$$,
  '55000', 'a published form cannot be changed');
select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.guardian_comm_submit_form(tests.m(20), tests.id('form'), tests.u('nour'), '{"q2":"a"}')$$, '22023', 'a required question is missing');
select tests.throws($$select public.guardian_comm_submit_form(tests.m(20), tests.id('form'), tests.u('nour'), '{"q1":true,"q2":"z"}')$$, '22023', 'an unknown option');
select tests.throws($$select public.guardian_comm_submit_form(tests.m(20), tests.id('form'), tests.u('nour'), '{"q1":true,"q9":"z"}')$$, '22023', 'an unknown question');
select tests.throws($$select public.guardian_comm_submit_form(tests.m(20), tests.id('form'), tests.u('salma'), '{"q1":true}')$$, '42501', 'not for a child of another family');
select tests.lives($$select public.guardian_comm_submit_form(tests.m(20), tests.id('form'), tests.u('nour'), '{"q1":true,"q2":"b","q3":"Fictional"}')$$, 'filled in');
select tests.lives($$select public.guardian_comm_submit_form(tests.m(20), tests.id('form'), tests.u('nour'), '{"q1":true,"q2":"b","q3":"Fictional"}')$$, 'sent again after a lost answer');
select tests.throws($$select public.guardian_comm_submit_form(tests.m(21), tests.id('form'), tests.u('nour'), '{"q1":false}')$$, '40001', 'only once per child');
select tests.login(tests.u('guardian_two'));
select tests.is(tests.rows('select * from public.comm_form_answers'), 0::bigint, 'another family reads no answers');
select tests.throws($$select public.guardian_comm_submit_form(tests.m(22), tests.id('form'), tests.u('salma'), '{"q1":true}')$$, 'BNM01', 'no answers without consent');
select tests.login(tests.u('spec_one'));
select tests.is(jsonb_array_length(public.staff_comm_form_answers(tests.id('form'))), 1, 'the assigned specialist reads the answers');
select tests.login(tests.u('spec_two'));
select tests.is(jsonb_array_length(public.staff_comm_form_answers(tests.id('form'))), 0, 'an unassigned specialist gets none');
select tests.is(tests.rows('select * from public.comm_form_answers'), 0::bigint, '... (RLS)');
select tests.login(tests.u('admin_a'));
select tests.throws($$select public.staff_comm_form_answers(tests.id('form'))$$, '22023', 'an admin must give a purpose');
select tests.is(jsonb_array_length(public.staff_comm_form_answers(tests.id('form'), 'case_review')), 1, '... and then reads them');

------------------------------------------------------------------ consent withdrawn
select tests.logout();
select tests.consent(tests.u('nour'), tests.u('guardian_one'), 'withdrawn');
select tests.login(tests.u('guardian_one'));
select tests.is(public.guardian_comm_overview(tests.u('nour'))->>'blocked', 'consent', 'consent withdrawn: writing is closed');
select tests.is(jsonb_array_length(public.guardian_comm_overview(tests.u('nour'))->'messages'), 3, '... the family still reads what exists');
select tests.throws($$select public.guardian_comm_send_message(tests.m(30), tests.u('nour'), 'x')$$, 'BNM01', '... no new message');
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.staff_comm_send_message(tests.m(31), tests.u('nour'), 'x')$$, 'BNM01', '... not from staff either');
select tests.throws($$select public.staff_comm_new_document(tests.u('center_a'), tests.u('nour'), '{"en":"D"}', 'application/pdf', 10)$$, 'BNM01', '... no new document');
select tests.lives($$select public.staff_comm_cancel_appointment(tests.id('appt'))$$, '... an appointment can still be cancelled');

------------------------------------------------------------------ preferences, retention, export
select tests.login(tests.u('guardian_one'));
select tests.is(public.guardian_set_notification_prefs('{"centerContact":false}')->>'centerContact', 'false', 'one switch for the news of the center');
select tests.logout();
select tests.consent(tests.u('nour'), tests.u('guardian_one'), 'given');
select tests.is(private.notify_guardians(tests.u('nour'), 'appointment', 'comm_appointments', tests.id('appt')), 0, 'turned off: no notification');
select tests.ok(not exists (select 1 from public.guardian_notifications n left join public.memberships m on m.user_id = n.guardian_user_id and m.role = 'guardian'
                            where n.target_table like 'comm%' and m.id is null), 'only guardians are told');
select tests.ok(not exists (select 1 from public.audit_log where action like 'comm.%' and details::text ~ 'ictional|عطلة|Sunday'), 'audit rows hold no text');
select tests.is((select count(distinct action) from public.audit_log where action like 'comm.%'), 13::bigint, 'every change is audited');
update public.comm_messages set created_at = now() - interval '731 days' where id = tests.m(1);
select tests.login(tests.u('admin_a'));
select tests.ok(exists (select 1 from jsonb_array_elements(public.run_retention(tests.u('center_a'))->'items') i
                        where i->>'dataType' = 'communication' and (i->>'candidates')::int = 1 and (i->>'days')::int = 730),
  'retention counts old communication (dry run) [Assumption – pending D7]');
select tests.is(jsonb_array_length(public.admin_export_child_data(tests.u('nour')) #> '{data,messages}'), 3, 'the export holds the conversation');

------------------------------------------------------------------ ended assignment, unlinked guardian, anonymous
select tests.logout();
update public.case_assignments set ended_at = now(), ended_by = tests.u('admin_a') where child_id = tests.u('nour');
select tests.login(tests.u('spec_one'));
select tests.is(tests.rows('select * from public.comm_messages'), 0::bigint, 'an ended assignment closes the conversation at once');
select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.guardian_comm_send_message(tests.m(40), tests.u('nour'), 'x')$$, 'BNM02', 'no specialist: nobody would read it');
select tests.logout();
update public.guardian_links set unlinked_at = now(), unlinked_by = tests.u('admin_a') where child_id = tests.u('nour');
select tests.login(tests.u('guardian_one'));
select tests.is(tests.rows('select * from public.comm_messages'), 0::bigint, 'an unlinked guardian reads nothing');
select tests.login_anon();
select tests.throws($$select * from public.comm_messages$$, '42501', 'anon reads no message');
select tests.throws($$select * from public.comm_announcements$$, '42501', 'anon reads no announcement');
select tests.throws($$select public.guardian_comm_overview(tests.u('nour'))$$, '42501', 'anon calls no RPC');
select tests.throws($$select public.staff_comm_overview(tests.u('center_a'))$$, '42501', 'anon calls no staff RPC');
select tests.is(tests.rows($$select * from storage.objects where bucket_id = 'family-documents'$$), 0::bigint, 'anon opens no file');

rollback;

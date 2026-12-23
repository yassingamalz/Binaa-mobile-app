-- BK-144 · Administrators answer families (D83), with the negative access tests: another
-- center, an unassigned specialist, a guardian, a revoked admin, no consent, anonymous.
-- Seed as in 99_communication.sql.
begin;

create function tests.m(n int) returns uuid language sql immutable as $$
  select ('00000000-0000-4000-a144-' || lpad(n::text, 12, '0'))::uuid; $$;

------------------------------------------------------------------ an admin answers
select tests.login(tests.u('guardian_one'));
select public.guardian_comm_send_message(tests.m(1), tests.u('nour'), 'A fictional question');
select tests.is(public.guardian_comm_overview(tests.u('nour'))->>'administration', 'true', 'the family is told that the administration can answer');

select tests.login(tests.u('admin_a'));
select tests.is(public.staff_comm_waiting(tests.u('center_a')), 1, 'one conversation waits for an answer');
select tests.is(public.staff_comm_overview(tests.u('center_a')) #>> '{threads,0,lastFromStaff}', 'false', '... the list says which');
select tests.ok(public.staff_comm_overview(tests.u('center_a'))::text !~ 'fictional question', '... without a text');
select tests.is(public.staff_comm_unread(), 0, 'an admin has no unread messages of their own');
select tests.throws($$select public.staff_comm_thread(tests.u('nour'))$$, '22023', 'reading still needs a purpose (D41)');
select tests.is(tests.rows('select * from public.comm_messages'), 0::bigint, 'no direct read (RLS)');
select tests.throws($$insert into public.comm_messages (id, center_id, child_id, sender_user_id, from_staff, from_administration, body)
  values (tests.m(9), tests.u('center_a'), tests.u('nour'), tests.u('admin_a'), true, true, 'x')$$, '42501', 'no direct insert');
select tests.is(public.staff_comm_thread(tests.u('nour'), 'specialist_absence') #>> '{messages,0,body}', 'A fictional question', 'an admin with a purpose reads');
select tests.lives($$select public.staff_comm_send_message(tests.m(2), tests.u('nour'), 'A fictional answer')$$, '... and answers');
select tests.lives($$select public.staff_comm_send_message(tests.m(2), tests.u('nour'), 'A fictional answer')$$, 'sent again after a lost answer');
select tests.is(jsonb_array_length(public.staff_comm_thread(tests.u('nour'), 'specialist_absence')->'messages'), 2, '... and stored once');
select tests.is(public.staff_comm_waiting(tests.u('center_a')), 0, 'nobody waits any more');
select tests.throws($$select public.staff_comm_send_message(tests.m(3), tests.u('nour'), '  ')$$, '22023', 'an empty answer is refused');
select tests.throws($$select public.staff_comm_send_message(tests.m(3), tests.u('salma'), 'x')$$, 'BNM01', 'without consent an admin cannot write either');

select tests.logout();
select tests.ok(exists (select 1 from public.audit_log where action = 'clinical.read' and target_table = 'comm_messages'
                        and purpose = 'specialist_absence' and actor_id = tests.u('admin_a')), 'the read is audited with its purpose');
select tests.is((select count(*) from public.audit_log where action = 'comm.message_sent' and target_id = tests.m(2)::text
                   and actor_id = tests.u('admin_a') and details = '{"fromStaff": true, "fromAdministration": true}'), 1::bigint,
  'the answer is audited once, without its text');
select tests.throws($$update public.comm_messages set from_staff = false where id = tests.m(2)$$, '23514', 'a family message never counts as from the administration');

------------------------------------------------------------------ what the others see
select tests.login(tests.u('guardian_one'));
select tests.is(public.guardian_comm_overview(tests.u('nour')) #>> '{messages,0,fromAdministration}', 'true', 'the family sees that the administration answered');
select tests.is(public.guardian_comm_overview(tests.u('nour')) #>> '{messages,0,sender}', null, '... not which person');
select tests.is(public.guardian_comm_overview(tests.u('nour')) #>> '{messages,1,fromAdministration}', 'false', 'their own message is not marked');
select tests.is((select count(*) from jsonb_array_elements(public.guardian_notifications()) e
                 where e->>'kind' = 'message' and e->>'targetId' = tests.m(2)::text), 1::bigint, 'the family is notified as for a specialist');
select tests.ok(public.guardian_notifications()::text !~ 'fictional answer', '... without the text (FR-NT-03)');
select tests.throws($$select public.staff_comm_send_message(tests.m(4), tests.u('nour'), 'x')$$, '42501', 'a guardian cannot write as the center');
select tests.throws($$select public.staff_comm_waiting(tests.u('center_a'))$$, '42501', '... or count conversations');

select tests.login(tests.u('spec_one'));
select tests.is(public.staff_comm_thread(tests.u('nour')) #>> '{messages,0,fromAdministration}', 'true', 'the assigned specialist sees the answer and its mark');
select tests.is(public.staff_comm_thread(tests.u('nour')) #>> '{messages,0,sender}',
  (select p.display_name from public.profiles p where p.id = tests.u('admin_a')), '... with the name');
select tests.throws($$select public.staff_comm_waiting(tests.u('center_a'))$$, '42501', 'the number of the center is for admins');
select public.staff_comm_send_message(tests.m(5), tests.u('nour'), 'From the specialist');
select tests.is(public.staff_comm_thread(tests.u('nour')) #>> '{messages,0,fromAdministration}', 'false', 'a specialist does not write as the administration');

------------------------------------------------------------------ closed to
select tests.login(tests.u('spec_two'));
select tests.throws($$select public.staff_comm_send_message(tests.m(6), tests.u('nour'), 'x')$$, '42501', 'an unassigned specialist cannot write');
select tests.throws($$select public.staff_comm_thread(tests.u('nour'), 'specialist_absence')$$, '42501', '... or read, also with a purpose');
select tests.login(tests.u('admin_b'));
select tests.throws($$select public.staff_comm_send_message(tests.m(6), tests.u('nour'), 'x')$$, '42501', 'the admin of another center cannot write');
select tests.throws($$select public.staff_comm_waiting(tests.u('center_a'))$$, '42501', '... or count');
select tests.login_anon();
select tests.throws($$select public.staff_comm_send_message(tests.m(6), tests.u('nour'), 'x')$$, '42501', 'anon cannot write');
select tests.throws($$select public.staff_comm_waiting(tests.u('center_a'))$$, '42501', '... or count');
select tests.throws($$select private.comm_has_admin(tests.u('center_a'))$$, '42501', 'helpers are internal');

------------------------------------------------------------------ an admin who is also the assigned specialist
select tests.logout();
insert into public.memberships (center_id, user_id, role) values (tests.u('center_a'), tests.u('spec_three'), 'admin');
select tests.login(tests.u('spec_three'));
select public.staff_comm_send_message(tests.m(7), tests.u('nour'), 'From the other specialist');
select tests.is(public.staff_comm_thread(tests.u('nour')) #>> '{messages,0,fromAdministration}', 'false', 'who is assigned writes as the specialist, and reads without a purpose');

------------------------------------------------------------------ no specialist: the administration answers
select tests.logout();
update public.case_assignments set ended_at = now(), ended_by = tests.u('admin_a') where child_id = tests.u('nour');
select tests.login(tests.u('guardian_one'));
select tests.lives($$select public.guardian_comm_send_message(tests.m(10), tests.u('nour'), 'Is somebody there?')$$, 'a family without a specialist can still write');
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.staff_comm_send_message(tests.m(11), tests.u('nour'), 'x')$$, '42501', 'a specialist whose assignment ended cannot write');
select tests.login(tests.u('admin_a'));
select tests.is(public.staff_comm_waiting(tests.u('center_a')), 1, 'the conversation waits for the administration');

------------------------------------------------------------------ consent withdrawn, revoked admin, nobody left
select tests.logout();
insert into public.consent_records (center_id, child_id, guardian_user_id, consent_text_id, action, recorded_by, recorded_at)
values (tests.u('center_a'), tests.u('nour'), tests.u('guardian_one'), tests.u('consent_ar'), 'withdrawn', tests.u('guardian_one'), clock_timestamp());
select tests.login(tests.u('admin_a'));
select tests.is(public.staff_comm_waiting(tests.u('center_a')), 0, 'consent withdrawn: not counted, it cannot be answered');
select tests.throws($$select public.staff_comm_send_message(tests.m(12), tests.u('nour'), 'x')$$, 'BNM01', '... an admin cannot write');
select tests.is(public.staff_comm_thread(tests.u('nour'), 'case_review')->>'blocked', 'consent', '... and the page says why');
select tests.logout();
insert into public.consent_records (center_id, child_id, guardian_user_id, consent_text_id, action, recorded_by, recorded_at)
values (tests.u('center_a'), tests.u('nour'), tests.u('guardian_one'), tests.u('consent_ar'), 'given', tests.u('guardian_one'), clock_timestamp());

update public.memberships set revoked_at = now() where user_id = tests.u('admin_a') and role = 'admin';
select tests.login(tests.u('admin_a'));
select tests.throws($$select public.staff_comm_send_message(tests.m(13), tests.u('nour'), 'x')$$, '42501', 'a revoked admin cannot write');
select tests.throws($$select public.staff_comm_thread(tests.u('nour'), 'case_review')$$, '42501', '... or read');
select tests.throws($$select public.staff_comm_waiting(tests.u('center_a'))$$, '42501', '... or count');
select tests.login(tests.u('guardian_one'));
select tests.lives($$select public.guardian_comm_send_message(tests.m(14), tests.u('nour'), 'x')$$, 'another admin is still there');
select tests.is((select e->>'fromAdministration' from jsonb_array_elements(public.guardian_comm_overview(tests.u('nour'))->'messages') e
                 where e->>'id' = tests.m(2)::text), 'true', 'the mark of an old answer stays');
select tests.logout();
update public.memberships set revoked_at = now() where center_id = tests.u('center_a') and role = 'admin' and revoked_at is null;
select tests.login(tests.u('guardian_one'));
select tests.is(public.guardian_comm_overview(tests.u('nour'))->>'administration', 'false', 'no specialist and no admin');
select tests.throws($$select public.guardian_comm_send_message(tests.m(15), tests.u('nour'), 'x')$$, 'BNM02', '... nobody could answer: said, not stored');

rollback;

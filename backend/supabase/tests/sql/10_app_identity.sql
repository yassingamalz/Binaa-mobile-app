-- BK-040 / BK-041 (FR-ID-01, FR-ID-03 – FR-ID-05, FR-ID-09): invitation acceptance is single-use
-- and expiring; the app context returns only the caller's roles and linked/assigned children.
begin;

-- Fictional invitations of Center A (tokens are test values; only their SHA-256 hash is stored).
insert into auth.users (id, email) values
  ('00000000-0000-4000-a000-0000000000a1', 'new.guardian@example.test'),
  ('00000000-0000-4000-a000-0000000000a2', 'late.guardian@example.test');
insert into public.invitations (center_id, email, role, token_hash, expires_at, invited_by, used_at) values
  (tests.u('center_a'), 'new.guardian@example.test', 'guardian',
   encode(extensions.digest('test-invite-valid-0001', 'sha256'), 'hex'), now() + interval '7 days', tests.u('admin_a'), null),
  (tests.u('center_a'), 'late.guardian@example.test', 'guardian',
   encode(extensions.digest('test-invite-expired-0002', 'sha256'), 'hex'), now() - interval '1 day', tests.u('admin_a'), null),
  (tests.u('center_a'), null, 'specialist',
   encode(extensions.digest('test-invite-used-0003', 'sha256'), 'hex'), now() + interval '7 days', tests.u('admin_a'), now()),
  (tests.u('center_a'), 'someone.else@example.test', 'guardian',
   encode(extensions.digest('test-invite-other-0004', 'sha256'), 'hex'), now() + interval '7 days', tests.u('admin_a'), null);

-- anon cannot accept anything (no anon RPCs).
select tests.login_anon();
select tests.throws($$select public.accept_invitation('test-invite-valid-0001')$$, '42501', 'anon cannot accept an invitation');
select tests.throws($$select public.my_app_context()$$, '42501', 'anon cannot read an app context');
select tests.logout();

-- The invitee accepts once.
select tests.login('00000000-0000-4000-a000-0000000000a1');
select tests.is(public.accept_invitation('test-invite-valid-0001')->>'role', 'guardian', 'valid invitation is accepted');
select tests.is(tests.rows($$select * from public.memberships where user_id = '00000000-0000-4000-a000-0000000000a1'
                             and role = 'guardian' and revoked_at is null$$), 1::bigint, 'acceptance grants exactly the invited role');
select tests.ok((select (public.my_app_context()->'roles') = '["guardian"]'::jsonb), 'new account sees only its own role');
select tests.is(jsonb_array_length(public.my_app_context()->'guardianChildren'), 0, 'new guardian has no linked child yet');
select tests.throws($$select public.accept_invitation('test-invite-valid-0001')$$, 'BNI02', 'a used invitation is rejected');
select tests.throws($$select public.accept_invitation('test-invite-unknown-9999')$$, 'BNI01', 'an unknown token is rejected');
select tests.throws($$select public.accept_invitation('short')$$, 'BNI01', 'a malformed token is rejected');
select tests.throws($$select public.accept_invitation('test-invite-used-0003')$$, 'BNI02', 'an invitation used by someone else is rejected');
select tests.throws($$select public.accept_invitation('test-invite-other-0004')$$, 'BNI04', 'an invitation for another e-mail is rejected');
select tests.is(tests.rows('select * from public.invitations'), 0::bigint, 'the invitee cannot read invitations');
select tests.logout();

select tests.login('00000000-0000-4000-a000-0000000000a2');
select tests.throws($$select public.accept_invitation('test-invite-expired-0002')$$, 'BNI03', 'an expired invitation is rejected');
select tests.is(tests.rows($$select * from public.memberships where user_id = '00000000-0000-4000-a000-0000000000a2'$$), 0::bigint,
  'a rejected invitation grants nothing');
select tests.logout();

select tests.ok((select used_at is not null and used_by = '00000000-0000-4000-a000-0000000000a1' and email is null
                 from public.invitations
                 where token_hash = encode(extensions.digest('test-invite-valid-0001', 'sha256'), 'hex')),
  'used invitation is marked used and its e-mail cleared');
select tests.ok((select used_at is null from public.invitations
                 where token_hash = encode(extensions.digest('test-invite-expired-0002', 'sha256'), 'hex')),
  'expired invitation stays unused');
select tests.ok(exists (select 1 from public.audit_log where action = 'invitation.accepted'), 'acceptance is audited');
select tests.ok(not exists (select 1 from public.audit_log where details::text like '%test-invite%'), 'no token in the audit log');

-- App context per role (D22): only own roles and own children.
select tests.login(tests.u('guardian_one'));
select tests.ok((select (public.my_app_context()->'roles') = '["guardian"]'::jsonb), 'guardian: guardian role only');
select tests.is(jsonb_array_length(public.my_app_context()->'guardianChildren'), 1, 'guardian: one linked child');
select tests.is((public.my_app_context()->'guardianChildren'->0->>'childRef')::uuid, tests.u('nour'), 'guardian: the linked child');
select tests.is(public.my_app_context()->'guardianChildren'->0->>'consent', 'true', 'guardian: consent given is reported');
select tests.is(jsonb_array_length(public.my_app_context()->'specialistChildren'), 0, 'guardian: no assigned children');
select tests.logout();

select tests.login(tests.u('guardian_two'));
select tests.is(public.my_app_context()->'guardianChildren'->0->>'consent', 'false', 'guardian without consent: consent false (A05)');
-- First guardian sign-in records consent in the app (A05), then withdraws it in A06.
select tests.lives($$insert into public.consent_records (center_id, child_id, guardian_user_id, consent_text_id, action, recorded_by)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000002',
                             '00000000-0000-4000-a000-000000000005', '00000000-0000-4000-d000-000000000002', 'given',
                             '00000000-0000-4000-a000-000000000005')$$, 'guardian records consent in the app');
select tests.is(public.my_app_context()->'guardianChildren'->0->>'consent', 'true', 'consent is then reported as given');
select tests.lives($$insert into public.consent_records (center_id, child_id, guardian_user_id, consent_text_id, action, recorded_by,
                                                         recorded_at)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000002',
                             '00000000-0000-4000-a000-000000000005', '00000000-0000-4000-d000-000000000002', 'withdrawn',
                             '00000000-0000-4000-a000-000000000005', now() + interval '1 second')$$, 'guardian withdraws consent');
select tests.is(public.my_app_context()->'guardianChildren'->0->>'consent', 'false', 'withdrawn consent is reported (A06)');
select tests.throws($$insert into public.consent_records (center_id, child_id, guardian_user_id, consent_text_id, action, recorded_by)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001',
                             '00000000-0000-4000-a000-000000000005', '00000000-0000-4000-d000-000000000002', 'given',
                             '00000000-0000-4000-a000-000000000005')$$, '42501', 'guardian cannot consent for a child not linked');
select tests.logout();

select tests.login(tests.u('spec_one'));
select tests.ok((select (public.my_app_context()->'roles') = '["specialist"]'::jsonb), 'specialist: specialist role only');
select tests.is(jsonb_array_length(public.my_app_context()->'specialistChildren'), 2, 'specialist: the two assigned children');
select tests.is(jsonb_array_length(public.my_app_context()->'guardianChildren'), 0, 'specialist: no linked children');
select tests.logout();

select tests.login(tests.u('spec_two'));
select tests.is(jsonb_array_length(public.my_app_context()->'specialistChildren'), 0, 'specialist without assignment lists nobody');
select tests.logout();

select tests.login(tests.u('admin_a'));
select tests.ok((select (public.my_app_context()->'roles') = '["admin"]'::jsonb), 'admin-only account: admin role only (FR-ID-05)');
select tests.is(jsonb_array_length(public.my_app_context()->'specialistChildren')
                + jsonb_array_length(public.my_app_context()->'guardianChildren'), 0, 'admin-only account: no children in the app');
select tests.logout();

select tests.login(tests.u('no_role'));
select tests.is(public.my_app_context()->'roles', '[]'::jsonb, 'account without role: no roles');
select tests.logout();
rollback;

-- BK-046 · Invitations (FR-ID-01, FR-AD-01): admin only, token returned once and stored
-- as a hash, single-use, expiring, resend replaces the old link, cancel, e-mail must match,
-- every step audited (NFR-SEC-09).
begin;
create temporary table inv (k text primary key, v jsonb);
grant all on inv to public;

select tests.login(tests.u('admin_a'));
select tests.lives($$insert into inv values ('a', public.create_invitation(
  '00000000-0000-4000-c000-00000000000a', 'No.Role@Example.test', 'specialist'))$$,
  'admin creates an invitation');
select tests.is(length((select v->>'token' from inv where k = 'a')), 64, 'the token (64 hex chars) is returned once');
select tests.is((select v->>'email' from inv where k = 'a'), 'no.role@example.test', 'e-mail is stored lower-case');
select tests.is(tests.rows($$select * from public.invitations i join inv on inv.k = 'a'
                             where i.id = (inv.v->>'id')::uuid and i.token_hash <> inv.v->>'token'
                               and i.token_hash = encode(sha256(convert_to(inv.v->>'token', 'UTF8')), 'hex')$$), 1::bigint,
  'only the SHA-256 hash of the token is stored');
select tests.ok((select (v->>'expiresAt')::timestamptz > now() + interval '71 hours' from inv where k = 'a'),
  'default validity is 72 hours');
select tests.ok(exists (select 1 from public.audit_log where action = 'invitation.created'
                        and target_id = (select v->>'id' from inv where k = 'a')
                        and actor_id = tests.u('admin_a')), 'invitation.created audited with the admin as actor');
select tests.throws($$select public.create_invitation('00000000-0000-4000-c000-00000000000a', 'not-an-email', 'guardian')$$,
  '22023', 'invalid e-mail refused');
select tests.throws($$select public.create_invitation('00000000-0000-4000-c000-00000000000a', 'x@example.test', 'guardian', 0)$$,
  '22023', 'validity out of range refused');
select tests.throws($$select public.create_invitation('00000000-0000-4000-c000-00000000000a', 'x@example.test', 'reception')$$,
  '22P02', 'only the fixed roles exist (no role editor, D22)');
select tests.throws($$select public.create_invitation('00000000-0000-4000-c000-00000000000b', 'x@example.test', 'guardian')$$,
  '42501', 'admin A cannot invite into center B');
select tests.logout();

-- Not admin: refused.
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.create_invitation('00000000-0000-4000-c000-00000000000a', 'x@example.test', 'guardian')$$,
  '42501', 'a specialist cannot invite');
select tests.is(tests.rows('select * from public.invitations'), 0::bigint, 'a specialist reads no invitations');
select tests.logout();
select tests.login_anon();
select tests.throws($$select public.accept_invitation('abc')$$, '42501', 'anon cannot call accept_invitation');
select tests.logout();

-- Wrong e-mail, unknown token.
select tests.login(tests.u('guardian_two'));
select tests.throws(format('select public.accept_invitation(%L)', (select v->>'token' from inv where k = 'a')),
  'BNI04', 'a different signed-in e-mail cannot redeem the invitation');
select tests.throws($$select public.accept_invitation('0000')$$, 'BNI01', 'unknown token refused');
select tests.logout();

-- The invited person redeems it once.
select tests.login(tests.u('no_role'));
select tests.is((select public.accept_invitation((select v->>'token' from inv where k = 'a'), 'Fictional New Specialist')->>'role'),
  'specialist', 'the invited person redeems the token');
select tests.ok(private.has_role(tests.u('center_a'), 'specialist'), 'the membership exists after redeeming');
select tests.throws(format('select public.accept_invitation(%L)', (select v->>'token' from inv where k = 'a')),
  'BNI02', 'a used invitation cannot be redeemed again (single use)');
select tests.logout();
select tests.is((select display_name from public.profiles where id = tests.u('no_role')), 'Fictional New Specialist',
  'display name from the acceptance');
select tests.ok((select used_at is not null and used_by = tests.u('no_role') and email is null
                 from public.invitations where id = (select (v->>'id')::uuid from inv where k = 'a')),
  'invitation marked used, e-mail cleared');
select tests.ok(exists (select 1 from public.audit_log where action = 'invitation.used'
                        and target_id = (select v->>'id' from inv where k = 'a')), 'invitation.used audited');
select tests.ok(exists (select 1 from public.audit_log where action = 'membership.granted'
                        and actor_id = tests.u('no_role') and target_table = 'memberships'), 'membership.granted audited');

-- Expired.
select tests.login(tests.u('admin_a'));
insert into inv values ('b', public.create_invitation(tests.u('center_a'), 'no.role@example.test', 'guardian', 1));
select tests.logout();
update public.invitations set expires_at = now() - interval '1 minute'
 where id = (select (v->>'id')::uuid from inv where k = 'b');
select tests.login(tests.u('no_role'));
select tests.throws(format('select public.accept_invitation(%L)', (select v->>'token' from inv where k = 'b')),
  'BNI03', 'an expired invitation is refused');
select tests.logout();

-- Resend: the old link stops working, the new one works; audited.
select tests.login(tests.u('admin_a'));
insert into inv values ('c', public.create_invitation(tests.u('center_a'), 'no.role@example.test', 'guardian'));
insert into inv values ('c2', public.resend_invitation((select (v->>'id')::uuid from inv where k = 'c')));
select tests.ok((select v->>'token' from inv where k = 'c2') <> (select v->>'token' from inv where k = 'c'),
  'resend makes a new token');
select tests.ok(exists (select 1 from public.audit_log where action = 'invitation.resent'
                        and details->>'replaces' = (select v->>'id' from inv where k = 'c')),
  'invitation.resent audited with the replaced invitation');
select tests.throws(format('select public.resend_invitation(%L)', (select v->>'id' from inv where k = 'a')),
  'BNI02', 'a used invitation cannot be resent');
select tests.logout();
select tests.login(tests.u('admin_b'));
select tests.throws(format('select public.resend_invitation(%L)', (select v->>'id' from inv where k = 'c2')),
  '42501', 'admin B cannot resend a center A invitation');
select tests.throws(format('select public.cancel_invitation(%L)', (select v->>'id' from inv where k = 'c2')),
  '42501', 'admin B cannot cancel a center A invitation');
select tests.logout();
select tests.login(tests.u('no_role'));
select tests.throws(format('select public.accept_invitation(%L)', (select v->>'token' from inv where k = 'c')),
  'BNI03', 'the replaced link no longer works');
select tests.lives(format('select public.accept_invitation(%L)', (select v->>'token' from inv where k = 'c2')),
  'the new link works');
select tests.ok(private.has_role(tests.u('center_a'), 'guardian') and private.has_role(tests.u('center_a'), 'specialist'),
  'one account holds two roles (FR-ID-04)');
select tests.logout();

-- Cancel.
select tests.login(tests.u('admin_a'));
insert into inv values ('d', public.create_invitation(tests.u('center_a'), 'no.role@example.test', 'admin'));
select tests.lives(format('select public.cancel_invitation(%L)', (select v->>'id' from inv where k = 'd')),
  'admin cancels an invitation');
select tests.ok(exists (select 1 from public.audit_log where action = 'invitation.cancelled'), 'invitation.cancelled audited');
select tests.logout();
select tests.login(tests.u('no_role'));
select tests.throws(format('select public.accept_invitation(%L)', (select v->>'token' from inv where k = 'd')),
  'BNI03', 'a cancelled invitation is refused');
select tests.ok(not private.has_role(tests.u('center_a'), 'admin'), 'no admin role from a cancelled invitation');
select tests.logout();
rollback;

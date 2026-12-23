-- Specialist PIN (D42): server-side bcrypt hash, never plaintext, never readable; lockout.
begin;
select tests.login(tests.u('spec_one'));
select tests.is(public.has_staff_pin()::text, 'false', 'no PIN chosen yet (BK-150)');
select tests.lives($$select public.set_staff_pin('4826')$$, 'specialist sets a PIN');
select tests.is(public.has_staff_pin()::text, 'true', 'the PIN exists after it was set (BK-150)');
select tests.throws($$select public.set_staff_pin('12')$$, '22023', 'too short PIN refused');
select tests.throws($$select public.set_staff_pin('12ab')$$, '22023', 'non-digit PIN refused');
select tests.throws($$select public.set_staff_pin('1111')$$, '22023', 'repeated-digit PIN refused');
select tests.throws('select * from private.staff_pins', '42501', 'the specialist cannot read the hash table either');
select tests.is(public.verify_staff_pin('4826')->>'ok', 'true', 'correct PIN verifies');
select tests.is(public.verify_staff_pin('0000')->>'reason', 'wrong_pin', 'wrong PIN refused');
select tests.is((public.verify_staff_pin('0001')->>'attemptsLeft')::int, 3, 'attempts count down');
select public.verify_staff_pin('0002'); select public.verify_staff_pin('0003');
select tests.is(public.verify_staff_pin('0004')->>'reason', 'locked', 'fifth wrong PIN locks');
select tests.is(public.verify_staff_pin('4826')->>'reason', 'locked', 'even the correct PIN is refused while locked');
select tests.lives($$select public.set_staff_pin('5937')$$, 'a fresh PIN from the signed-in session unlocks');
select tests.is(public.verify_staff_pin('5937')->>'ok', 'true', 'new PIN verifies');

select tests.logout();
select tests.ok((select pin_hash like '$2a$10$%' from private.staff_pins where user_id = tests.u('spec_one')), 'stored as bcrypt (cost 10)');
select tests.ok((select position('5937' in pin_hash) = 0 and position('4826' in pin_hash) = 0
                 from private.staff_pins where user_id = tests.u('spec_one')), 'hash does not contain the PIN');
select tests.throws($$insert into private.staff_pins (user_id, center_id, pin_hash)
                     values ('00000000-0000-4000-a000-000000000003', '00000000-0000-4000-c000-00000000000a', '1234')$$,
  '23514', 'a plaintext PIN cannot be stored even by the owner');
select tests.ok(exists (select 1 from public.audit_log where action = 'pin.locked'), 'lockout is audited');
select tests.ok(not exists (select 1 from public.audit_log where details::text like '%4826%' or details::text like '%5937%'),
  'no PIN in the audit log');

-- Other specialist has no PIN yet; a guardian cannot verify.
select tests.login(tests.u('spec_two'));
select tests.is(public.has_staff_pin()::text, 'false', 'another specialist''s PIN does not count (BK-150)');
select tests.is(public.verify_staff_pin('4826')->>'reason', 'not_set', 'specialist without PIN gets not_set');
select tests.logout();
select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.verify_staff_pin('4826')$$, '42501', 'guardian cannot verify a specialist PIN');
select tests.throws('select public.has_staff_pin()', '42501', 'guardian cannot ask about a specialist PIN (BK-150)');
rollback;

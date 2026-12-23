-- anon: no access at all (docs/11 §12.3 notes, section 20).
begin;
select tests.login_anon();

select tests.throws('select * from public.children',          '42501', 'anon cannot read children');
select tests.throws('select * from public.profiles',          '42501', 'anon cannot read profiles');
select tests.throws('select * from public.activity_versions', '42501', 'anon cannot read content');
select tests.throws('select * from public.audit_log',         '42501', 'anon cannot read audit_log');
select tests.throws($$insert into public.children (center_id, display_name) values ('00000000-0000-4000-c000-00000000000a', 'X')$$,
                    '42501', 'anon cannot insert children');
select tests.throws($$select public.ingest_events('00000000-0000-4000-9000-000000000001', '[]')$$,
                    '42501', 'anon cannot call ingest_events');
select tests.throws($$select public.admin_read_child_clinical('00000000-0000-4000-b000-000000000001', 'case_review')$$,
                    '42501', 'anon cannot call admin_read_child_clinical');
select tests.throws($$select public.verify_staff_pin('4826')$$, '42501', 'anon cannot call verify_staff_pin');
select tests.throws('select public.has_staff_pin()', '42501', 'anon cannot call has_staff_pin (BK-150)');
select tests.throws('select * from private.staff_pins', '42501', 'anon cannot read staff_pins');
select tests.is(tests.rows('select * from storage.objects'), 0::bigint, 'anon sees no storage objects');

-- Signed-in user without any membership sees nothing either.
select tests.logout();
select tests.login(tests.u('no_role'));
select tests.is(tests.rows('select * from public.children'), 0::bigint, 'user without role sees no children');
select tests.is(tests.rows('select * from public.centers'), 0::bigint, 'user without role sees no centers');
select tests.is(tests.rows('select * from public.activity_versions'), 0::bigint, 'user without role sees no activity versions');
select tests.is(tests.rows('select * from public.profiles'), 1::bigint, 'user without role sees only own profile');
select tests.is(public.ingest_events(tests.u('dev_home'),
                  jsonb_build_array(tests.ev('trial_result', tests.u('nour'), gen_random_uuid(), tests.u('asg_home'), 'home', '{"outcome":"correct"}')))
                  ->'results'->0->>'reason', 'unknown_device', 'user without role cannot ingest (device of a center they are not in)');
rollback;

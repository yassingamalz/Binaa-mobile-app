-- register_device (BK-050, docs/12 §9.2 – 9.3, D40): the app registers its random device UUID,
-- then ingest_events accepts its events.
begin;

-- Anonymous callers are refused.
select tests.login_anon();
select tests.throws($$select public.register_device('00000000-0000-4000-9000-0000000000a1', 'android', '0.1.0')$$,
                    '42501', 'anon cannot call register_device');
select tests.logout();

-- Guardian One registers a new phone: center from the membership, kind home.
select tests.login(tests.u('guardian_one'));
create temp table g1 as
  select public.register_device('00000000-0000-4000-9000-0000000000a1', 'android', '0.2.0') as r;
grant select on g1 to authenticated;
select tests.is((select r->>'status' from g1), 'registered', 'guardian: new device registered');
select tests.is((select r->>'kind' from g1), 'home', 'guardian: kind defaults to home');
select tests.is((select (r->>'centerId')::uuid from g1), tests.u('center_a'), 'guardian: center from membership');
select tests.is((select registered_by from public.devices where id = '00000000-0000-4000-9000-0000000000a1'),
                tests.u('guardian_one'), 'guardian reads the own device row');

-- Same call again: idempotent, app version refreshed.
select tests.is(public.register_device('00000000-0000-4000-9000-0000000000a1', 'android', '0.3.0')->>'status',
                'updated', 'second call updates the own device');
select tests.is((select app_version from public.devices where id = '00000000-0000-4000-9000-0000000000a1'),
                '0.3.0', 'app version refreshed');

-- A guardian cannot register a center tablet.
select tests.throws($$select public.register_device('00000000-0000-4000-9000-0000000000a2', 'android', '0.1.0', 'center_tablet')$$,
                    '42501', 'guardian cannot register a center tablet');
-- Bad input.
select tests.throws($$select public.register_device('00000000-0000-4000-9000-0000000000a3', 'windows', '0.1.0')$$,
                    '22023', 'unknown platform refused');
select tests.throws($$select public.register_device('00000000-0000-4000-9000-0000000000a3', 'android', '  ')$$,
                    '22023', 'empty app version refused');

-- The new device can upload (ingest_events knows it).
select tests.is(public.ingest_events('00000000-0000-4000-9000-0000000000a1', jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), gen_random_uuid(), tests.u('asg_home'), 'home', '{"outcome":"correct"}')))
  ->>'accepted', '1', 'events from the newly registered device are accepted');

-- An unregistered device ID is still refused by ingest_events.
select tests.is(public.ingest_events('00000000-0000-4000-9000-0000000000ff', jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), gen_random_uuid(), tests.u('asg_home'), 'home', '{"outcome":"correct"}')))
  ->'results'->0->>'reason', 'unknown_device', 'unregistered device is unknown_device');

-- D40: Specialist Two on the tablet Specialist One registered: shared, row unchanged.
select tests.login(tests.u('spec_two'));
select tests.is(public.register_device(tests.u('dev_tablet'), 'ipados', '9.9.9')->>'status', 'shared',
                'colleague on a shared tablet: status shared');
select tests.is((select app_version from public.devices where id = tests.u('dev_tablet')), '0.1.0',
                'shared tablet row keeps the registrant''s data');

-- Staff default to center_tablet.
select tests.is(public.register_device('00000000-0000-4000-9000-0000000000a4', 'android', '0.1.0')->>'kind',
                'center_tablet', 'specialist: kind defaults to center_tablet');

-- A device of another center is refused.
select tests.login(tests.u('spec_b'));
select tests.throws($$select public.register_device('00000000-0000-4000-9000-000000000001', 'android', '0.1.0')$$,
                    '42501', 'device of another center is refused');

-- A user with roles in two centers must name the center.
select tests.logout();
insert into public.memberships (center_id, user_id, role) values (tests.u('center_b'), tests.u('spec_two'), 'specialist');
select tests.login(tests.u('spec_two'));
select tests.throws($$select public.register_device('00000000-0000-4000-9000-0000000000a5', 'android', '0.1.0')$$,
                    '22023', 'two centers: center required');
select tests.is(public.register_device('00000000-0000-4000-9000-0000000000a5', 'android', '0.1.0', null,
                                       tests.u('center_b'))->>'centerId',
                tests.u('center_b')::text, 'two centers: named center used');
select tests.throws($$select public.register_device('00000000-0000-4000-9000-0000000000a6', 'android', '0.1.0', null,
                                                      '00000000-0000-4000-c000-0000000000ff')$$,
                    '42501', 'center the caller is not a member of is refused');

-- A revoked device reports revoked (the app stops uploading with it).
select tests.logout();
update public.devices set revoked_at = now() where id = tests.u('dev_home');
select tests.login(tests.u('guardian_one'));
select tests.is(public.register_device(tests.u('dev_home'), 'android', '0.1.0')->>'status', 'revoked',
                'revoked device reports revoked');

rollback;

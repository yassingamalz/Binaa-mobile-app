-- BK-094 · motor-access accommodations (NFR-A11Y-10, NFR-A11Y-14) in child_device_plan:
-- set by the assigned specialist, read by the guardian, off by default.
begin;

-- Off: the accommodations keep the BK-050 shape.
select tests.login(tests.u('guardian_one'));
select tests.is((public.child_device_plan(tests.u('nour'))->'accommodations') ? 'switchScan', false,
                'motor keys absent while everything is off');
select tests.logout();

-- The assigned specialist switches whole-hand taps and switch scanning on.
select tests.login(tests.u('spec_one'));
update public.child_accommodations
   set whole_hand_taps = true, ignore_repeat_ms = 800, switch_scan = 'auto', scan_interval_ms = 2500
 where child_id = tests.u('nour');
select tests.logout();
select tests.is((select whole_hand_taps from public.child_accommodations where child_id = tests.u('nour')),
                true, 'specialist sets whole-hand taps');
select tests.throws($$update public.child_accommodations set switch_scan = 'joystick'
                      where child_id = tests.u('nour')$$, '23514', 'unknown scan mode refused');
select tests.throws($$update public.child_accommodations set scan_interval_ms = 100
                      where child_id = tests.u('nour')$$, '23514', 'too fast a highlight refused');
select tests.throws($$update public.child_accommodations set ignore_repeat_ms = 60000
                      where child_id = tests.u('nour')$$, '23514', 'too long an ignore interval refused');

-- The guardian's device pulls them.
select tests.login(tests.u('guardian_one'));
create temp table m1 as select public.child_device_plan(tests.u('nour'))->'accommodations' as a;
grant select on m1 to authenticated;
select tests.is((select (a->>'ignoreRepeatMs')::int from m1), 800, 'device gets ignoreRepeatMs');
select tests.is((select (a->>'wholeHandTaps')::boolean from m1), true, 'device gets wholeHandTaps');
select tests.is((select a->>'switchScan' from m1), 'auto', 'device gets switchScan');
select tests.is((select (a->>'scanIntervalMs')::int from m1), 2500, 'device gets scanIntervalMs');
select tests.is((select a->>'numeralStyle' from m1), 'western', 'numeral style still there');

-- D33: the guardian reads the accommodations but cannot change them (RLS: no row matches).
update public.child_accommodations set switch_scan = 'off' where child_id = tests.u('nour');
select tests.logout();
select tests.is((select switch_scan from public.child_accommodations where child_id = tests.u('nour')),
                'auto', 'guardian update changes nothing (D33)');

rollback;

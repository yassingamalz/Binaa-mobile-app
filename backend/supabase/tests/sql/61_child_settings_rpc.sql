-- set_child_comfort_settings / set_child_avatar (BK-050, FR-SY-05, D33, NFR-OFF-06):
-- guardians (with consent) and assigned specialists edit comfort and avatar; optimistic
-- concurrency on the comfort row version; accommodations are not editable here.
begin;

-- Anonymous callers are refused.
select tests.login_anon();
select tests.throws($$select public.set_child_comfort_settings('00000000-0000-4000-b000-000000000001', 0, '{"soundOn":false}')$$,
                    '42501', 'anon cannot save comfort');
select tests.throws($$select public.set_child_avatar('00000000-0000-4000-b000-000000000001', '{"hair":"AV-HAIR-01"}')$$,
                    '42501', 'anon cannot save the avatar');
select tests.logout();

-- Start without a comfort row (row version 0) and remember the accommodations.
delete from public.child_comfort_settings where child_id = tests.u('nour');
create temp table acc_before as
  select to_jsonb(a) - 'updated_at' as a from public.child_accommodations a where a.child_id = tests.u('nour');
grant select on acc_before to authenticated;

-- Guardian One saves with expected 0 -> row version 1.
select tests.login(tests.u('guardian_one'));
create temp table c1 as
  select public.set_child_comfort_settings(tests.u('nour'), 0, '{"soundOn":false,"soundVolume":40}') as r;
grant select on c1 to authenticated;
select tests.is((select (r->>'rowVersion')::int from c1), 1, 'first save: row version 1');
select tests.is((select (r->>'soundOn')::boolean from c1), false, 'first save: soundOn stored');
select tests.is((select (r->>'soundVolume')::int from c1), 40, 'first save: soundVolume stored');
select tests.is((select (r->>'animationOn')::boolean from c1), true, 'first save: missing keys keep defaults');
select tests.is((select updated_by from public.child_comfort_settings where child_id = tests.u('nour')),
                tests.u('guardian_one'), 'updated_by is the caller');

-- Second save with expected 1 -> row version 2 (bumped once).
select tests.is(public.set_child_comfort_settings(tests.u('nour'), 1, '{"lowStimulation":true}')->>'rowVersion',
                '2', 'second save: row version 2');
select tests.is((select sound_volume from public.child_comfort_settings where child_id = tests.u('nour')),
                40::smallint, 'second save keeps the other values');

-- Stale expected row version -> 40001 (the app drops its edit, the server wins).
select tests.throws($$select public.set_child_comfort_settings('00000000-0000-4000-b000-000000000001', 1, '{"soundOn":true}')$$,
                    '40001', 'stale row version refused');
-- Bad input -> 22023.
select tests.throws($$select public.set_child_comfort_settings('00000000-0000-4000-b000-000000000001', 2, '{"tapToPlace":true}')$$,
                    '22023', 'accommodation key refused');
select tests.throws($$select public.set_child_comfort_settings('00000000-0000-4000-b000-000000000001', 2, '{"colour":"red"}')$$,
                    '22023', 'unknown key refused');
select tests.throws($$select public.set_child_comfort_settings('00000000-0000-4000-b000-000000000001', 2, '{"soundOn":"yes"}')$$,
                    '22023', 'wrong type refused');
select tests.throws($$select public.set_child_comfort_settings('00000000-0000-4000-b000-000000000001', 2, '{"soundVolume":101}')$$,
                    '22023', 'volume above 100 refused');
select tests.throws($$select public.set_child_comfort_settings('00000000-0000-4000-b000-000000000001', 2, '{"soundVolume":"50"}')$$,
                    '22023', 'volume as text refused');
select tests.throws($$select public.set_child_comfort_settings('00000000-0000-4000-b000-000000000001', 2, '[1]')$$,
                    '22023', 'settings must be an object');
select tests.is((select to_jsonb(a) - 'updated_at' from public.child_accommodations a where a.child_id = tests.u('nour')),
                (select a from acc_before), 'accommodations untouched');

-- The update is audited (comfort_audit trigger).
select tests.logout();
select tests.ok(exists (select 1 from public.audit_log where action = 'settings.comfort_changed'
                         and child_id = tests.u('nour')), 'comfort change audited');

-- Specialist One (assigned) can save comfort too (D33).
select tests.login(tests.u('spec_one'));
select tests.is(public.set_child_comfort_settings(tests.u('nour'), 2, '{"highContrast":true}')->>'rowVersion',
                '3', 'specialist saves comfort');

-- Guardian One cannot edit another child; Guardian Two has no consent; other center refused.
select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.set_child_comfort_settings('00000000-0000-4000-b000-000000000002', 1, '{"soundOn":false}')$$,
                    '42501', 'guardian cannot edit another child');
select tests.login(tests.u('guardian_two'));
select tests.throws($$select public.set_child_comfort_settings('00000000-0000-4000-b000-000000000002', 1, '{"soundOn":false}')$$,
                    '42501', 'guardian without consent cannot edit');
select tests.login(tests.u('spec_b'));
select tests.throws($$select public.set_child_comfort_settings('00000000-0000-4000-b000-000000000001', 3, '{"soundOn":false}')$$,
                    '42501', 'specialist of another center cannot edit');
select tests.throws($$select public.set_child_avatar('00000000-0000-4000-b000-000000000001', '{"hair":"AV-HAIR-01"}')$$,
                    '42501', 'specialist of another center cannot set the avatar');

-- Avatar: preset IDs only.
select tests.login(tests.u('guardian_one'));
select tests.is(public.set_child_avatar(tests.u('nour'), '{"hair":"AV-HAIR-01","shirt":"AV-SHIRT-03"}'),
                '{"avatar":{"hair":"AV-HAIR-01","shirt":"AV-SHIRT-03"}}'::jsonb, 'avatar saved');
select tests.is((select row_version from public.child_avatars where child_id = tests.u('nour')), 2,
                'avatar row version bumped once');
select tests.throws($$select public.set_child_avatar('00000000-0000-4000-b000-000000000001', '{"photo":"data:image/png;base64,AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"}')$$,
                    '22023', 'long value (photo) refused');
select tests.throws($$select public.set_child_avatar('00000000-0000-4000-b000-000000000001', '{"hair":1}')$$,
                    '22023', 'non-string value refused');
select tests.throws($$select public.set_child_avatar('00000000-0000-4000-b000-000000000001', '{"hair":{"id":"x"}}')$$,
                    '22023', 'nested value refused');
select tests.throws($$select public.set_child_avatar('00000000-0000-4000-b000-000000000001', '["AV-HAIR-01"]')$$,
                    '22023', 'avatar must be an object');
select tests.throws($$select public.set_child_avatar('00000000-0000-4000-b000-000000000001',
                      '{"a":"1","b":"2","c":"3","d":"4","e":"5","f":"6","g":"7","h":"8","i":"9"}')$$,
                    '22023', 'more than 8 keys refused');

-- child_device_plan returns the saved comfort and avatar.
create temp table p1 as select public.child_device_plan(tests.u('nour')) as r;
grant select on p1 to authenticated;
select tests.is((select r->'comfort' from p1),
                '{"soundOn":false,"soundVolume":40,"animationOn":true,"lowStimulation":true,"highContrast":true,"rowVersion":3}'::jsonb,
                'plan returns the saved comfort');
select tests.is((select r->'avatar' from p1), '{"hair":"AV-HAIR-01","shirt":"AV-SHIRT-03"}'::jsonb,
                'plan returns the saved avatar');

rollback;

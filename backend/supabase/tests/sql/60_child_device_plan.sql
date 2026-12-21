-- child_device_plan (BK-050, FR-SY-01, FR-SY-05): the child app pulls the plan, activity
-- versions, comfort, accommodations, free practice, avatar and progress in one call.
begin;

-- Anonymous callers are refused.
select tests.login_anon();
select tests.throws($$select public.child_device_plan('00000000-0000-4000-b000-000000000001')$$,
                    '42501', 'anon cannot call child_device_plan');
select tests.logout();

-- No comfort row yet (deleted as the server) -> defaults with rowVersion 0.
delete from public.child_comfort_settings where child_id = tests.u('nour');

-- Guardian One (linked, consented): Nour's active plan, home assignments only.
select tests.login(tests.u('guardian_one'));
create temp table g1 as select public.child_device_plan(tests.u('nour')) as r;
grant select on g1 to authenticated;
select tests.is((select (r->>'childId')::uuid from g1), tests.u('nour'), 'guardian: childId');
select tests.ok((select r ? 'serverTime' from g1), 'guardian: serverTime present');
select tests.is((select (r->'plan'->>'id')::uuid from g1), tests.u('plan_nour'), 'guardian: active plan id');
select tests.is((select (r->'plan'->>'versionNo')::int from g1), 0, 'guardian: plan versionNo');
select tests.is((select jsonb_array_length(r->'assignments') from g1), 1, 'guardian: one assignment');
select tests.is((select (r->'assignments'->0->>'assignmentId')::uuid from g1), tests.u('asg_home'),
                'guardian: only the home assignment');
select tests.is((select r->'assignments'->0->>'place' from g1), 'home', 'guardian: place home');
select tests.is((select r->'assignments'->0->>'status' from g1), 'active', 'guardian: status active');
select tests.ok((select r->'assignments'->0->'days' = 'null'::jsonb from g1), 'guardian: days null = every day');
select tests.is((select jsonb_array_length(r->'activities') from g1), 1, 'guardian: one activity version');
select tests.is((select r->'activities'->0->>'activityId' from g1), 'ACT-MEM-0001', 'activity ACT-MEM-0001');
select tests.is((select (r->'activities'->0->>'version')::int from g1), 1, 'activity version 1');
select tests.is((select r->'activities'->0->>'engineId' from g1), 'ENG.MEMORY_CARDS', 'activity engineId');
select tests.is((select r->'activities'->0->>'domainCode' from g1), 'COG', 'activity domainCode');
select tests.is((select r->'activities'->0->>'reviewStatus' from g1), 'published', 'activity reviewStatus');
select tests.is((select r->'activities'->0->'config'->'engineParams'->>'pairs' from g1), '3', 'activity config');
select tests.is((select r->'activities'->0->'locales' from g1), '["ar","en"]'::jsonb, 'activity locales');
select tests.is((select r->'comfort' from g1),
                '{"soundOn":true,"soundVolume":70,"animationOn":true,"lowStimulation":false,"highContrast":false,"rowVersion":0}'::jsonb,
                'defaults when no comfort row');
select tests.is((select r->'accommodations' from g1), '{"tapToPlace":false,"numeralStyle":"western"}'::jsonb,
                'accommodations from the default row');
select tests.is((select r->'freePractice' from g1), '{"enabled":false,"allowedDomains":[]}'::jsonb,
                'free practice off by default (D27)');
select tests.is((select r->'avatar' from g1), '{}'::jsonb, 'empty avatar');
select tests.is((select r->'progress' from g1), '{"starsTotal":0,"journeyStage":0}'::jsonb, 'progress zeros');
select tests.is((select r->'unlockedRewards' from g1), '[]'::jsonb, 'no rewards yet');
select tests.ok((select not (r::text ilike '%Fictional%') from g1), 'no display name, clinical or note text');

-- Specialist One (assigned): both places.
select tests.login(tests.u('spec_one'));
create temp table s1 as select public.child_device_plan(tests.u('nour')) as r;
grant select on s1 to authenticated;
select tests.is((select jsonb_array_length(r->'assignments') from s1), 2, 'specialist: home and center assignments');
select tests.is((select jsonb_array_length(r->'activities') from s1), 1, 'specialist: activity listed once');

-- Guardian Two: Salma has no consent -> refused; Nour is not linked -> refused.
select tests.login(tests.u('guardian_two'));
select tests.throws($$select public.child_device_plan('00000000-0000-4000-b000-000000000002')$$,
                    '42501', 'guardian without consent refused');
select tests.throws($$select public.child_device_plan('00000000-0000-4000-b000-000000000001')$$,
                    '42501', 'guardian of another child refused');

-- Specialist of another center, and an unassigned colleague, are refused.
select tests.login(tests.u('spec_b'));
select tests.throws($$select public.child_device_plan('00000000-0000-4000-b000-000000000001')$$,
                    '42501', 'specialist of another center refused');
select tests.login(tests.u('spec_two'));
select tests.throws($$select public.child_device_plan('00000000-0000-4000-b000-000000000001')$$,
                    '42501', 'unassigned specialist refused');

-- Paused assignment disappears; rewards and progress appear.
select tests.logout();
update public.assignments set status = 'paused' where id = tests.u('asg_home');
insert into public.child_reward_unlocks (child_id, reward_id, center_id)
  values (tests.u('nour'), 'RWD-STAR-FIRST', tests.u('center_a'));
update public.child_progress set stars_total = 5, journey_stage = 1 where child_id = tests.u('nour');
select tests.login(tests.u('guardian_one'));
select tests.is(jsonb_array_length(public.child_device_plan(tests.u('nour'))->'assignments'), 0,
                'paused assignment disappears');
select tests.is(jsonb_array_length(public.child_device_plan(tests.u('nour'))->'activities'), 0,
                'no activity without an assignment');
select tests.is(public.child_device_plan(tests.u('nour'))->'unlockedRewards', '["RWD-STAR-FIRST"]'::jsonb,
                'unlocked rewards listed');
select tests.is(public.child_device_plan(tests.u('nour'))->'progress', '{"starsTotal":5,"journeyStage":1}'::jsonb,
                'progress listed');

-- An inactive child is refused.
select tests.logout();
update public.children set status = 'deactivated', deactivated_at = now() where id = tests.u('nour');
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.child_device_plan('00000000-0000-4000-b000-000000000001')$$,
                    '42501', 'inactive child refused');

rollback;

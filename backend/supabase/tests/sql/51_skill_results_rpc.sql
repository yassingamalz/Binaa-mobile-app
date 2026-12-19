-- BK-071 · child_skill_results (assigned specialists only, FR-RA-11), criteria met -> ready for
-- review (FR-PL-05) with the specialist's criteria only, and the parent read guardian_overview
-- (D26 option C; FR-PA-01 – FR-PA-04, FR-PA-08, FR-PA-09).
begin;

-- Data: 3 home trials (1 independent, 1 assisted, 1 incorrect) completed; 1 center trial.
select tests.login(tests.u('guardian_one'));
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000061', tests.u('asg_home'), 'home',
             '{"outcome":"correct","independent":true}'),
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000061', tests.u('asg_home'), 'home',
             '{"outcome":"correct","hintsUsed":1,"assisted":true,"independent":false}'),
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000061', tests.u('asg_home'), 'home',
             '{"outcome":"incorrect"}'),
    tests.ev('activity_ended', tests.u('nour'), '00000000-0000-4000-7000-000000000061', tests.u('asg_home'), 'home',
             '{"completed":true}'),
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000062', null, 'home',
             '{"outcome":"correct","independent":true}', gen_random_uuid(), 'ACT-MEM-0001', 1, true)), 0)->>'accepted',
  '5', 'home events accepted');
select tests.login(tests.u('spec_one'));
select tests.is(public.ingest_events(tests.u('dev_tablet'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000063', tests.u('asg_center'), 'center_session',
             '{"outcome":"correct","independent":true}')), 0)->>'accepted', '1', 'center event accepted');

------------------------------------------------------------------------------
-- child_skill_results
------------------------------------------------------------------------------
create temp table res as
  select * from public.child_skill_results(tests.u('nour'), '2027-02-01', '2027-02-07');
grant select on res to authenticated;
select tests.ok((select bool_and(skill_id is not null) from res), 'every row belongs to one skill (FR-RA-04)');
select tests.is((select independent_pct from res where skill_id = 'COG.MEM' and skill_role = 'primary'
                   and context = 'home' and source = 'game' and not is_free_practice), 33,
  'home: independent 33 %');
select tests.is((select assisted_pct from res where skill_id = 'COG.MEM' and skill_role = 'primary'
                   and context = 'home' and source = 'game' and not is_free_practice), 33,
  'home: assisted 33 %, shown apart (FR-RA-05)');
select tests.is((select days_practised from res where skill_id = 'COG.MEM' and skill_role = 'primary'
                   and context = 'home' and source = 'game' and not is_free_practice), 1, 'one day practised');
select tests.is((select trials from res where skill_id = 'COG.MEM' and skill_role = 'primary'
                   and context = 'center_session'), 1, 'center session kept apart (FR-MON-02)');
select tests.is((select count(*) from res where is_free_practice), 2::bigint,
  'free practice rows tagged (primary + secondary, D27)');
select tests.is(tests.rows($$select * from public.child_skill_results('00000000-0000-4000-b000-000000000001',
                                '2027-02-01', '2027-02-07', 'home') where context <> 'home'$$), 0::bigint,
  'home filter shows only home rows');
select tests.is(tests.rows($$select * from public.child_skill_results('00000000-0000-4000-b000-000000000001',
                                '2027-03-01', '2027-03-07')$$), 0::bigint, 'period outside the data: nothing');
select tests.throws($$select * from public.child_skill_results('00000000-0000-4000-b000-000000000001', '2027-02-07', '2027-02-01')$$,
  '22023', 'reversed period refused');
select tests.throws($$select * from public.child_skill_results('00000000-0000-4000-b000-000000000001', '2027-02-01', '2027-02-07', 'school')$$,
  '22023', 'unknown context refused');

-- FR-RA-11 negative tests.
select tests.login(tests.u('guardian_one'));
select tests.throws($$select * from public.child_skill_results('00000000-0000-4000-b000-000000000001', '2027-02-01', '2027-02-07')$$,
  '42501', 'guardian cannot read per-skill results (D26)');
select tests.login(tests.u('spec_two'));
select tests.throws($$select * from public.child_skill_results('00000000-0000-4000-b000-000000000001', '2027-02-01', '2027-02-07')$$,
  '42501', 'unassigned specialist refused');
select tests.login(tests.u('admin_a'));
select tests.throws($$select * from public.child_skill_results('00000000-0000-4000-b000-000000000001', '2027-02-01', '2027-02-07')$$,
  '42501', 'admin refused (uses admin_read_child_clinical with a purpose)');
select tests.login(tests.u('spec_b'));
select tests.throws($$select * from public.child_skill_results('00000000-0000-4000-b000-000000000001', '2027-02-01', '2027-02-07')$$,
  '42501', 'other center refused');
select tests.login_anon();
select tests.throws($$select * from public.child_skill_results('00000000-0000-4000-b000-000000000001', '2027-02-01', '2027-02-07')$$,
  '42501', 'anon refused');
select tests.logout();

------------------------------------------------------------------------------
-- Criteria met -> ready for review (FR-PL-05)
------------------------------------------------------------------------------
select tests.login(tests.u('spec_one'));
select tests.is((select criteria_state from public.goal_criteria_status(tests.u('nour'), '2027-02-07') where goal_id = tests.u('goal_nour')),
  'not_set', 'no criteria: "not set", no value (FR-RA-08)');
select tests.is((select met from public.goal_criteria_status(tests.u('nour'), '2027-02-07') where goal_id = tests.u('goal_nour')),
  null::boolean, 'no criteria: met is null');
select tests.is(public.refresh_goal_criteria(tests.u('nour'), '2027-02-07'), 0, 'nothing flagged without criteria');

-- Home only, 3 trials, 50 % independent: 1 of 3 -> not met.
select tests.logout();
update public.goals set mastery_criteria = '{"minTrials":3,"minIndependentPct":50,"context":"home","periodDays":14}',
                        criteria_state = 'set'
 where id = tests.u('goal_nour');
select tests.login(tests.u('spec_one'));
select tests.is((select met from public.goal_criteria_status(tests.u('nour'), '2027-02-07') where goal_id = tests.u('goal_nour')),
  false, '1 of 3 independent at home: not met');
select tests.is(public.refresh_goal_criteria(tests.u('nour'), '2027-02-07'), 0, 'nothing flagged when not met');

-- Free practice does not count unless the specialist says so: 4 trials needed, only 3 assigned.
select tests.logout();
update public.goals set mastery_criteria = '{"minTrials":4,"minIndependentPct":30,"context":"home","periodDays":14}'
 where id = tests.u('goal_nour');
select tests.login(tests.u('spec_one'));
select tests.is((select met from public.goal_criteria_status(tests.u('nour'), '2027-02-07') where goal_id = tests.u('goal_nour')),
  false, 'free practice excluded by default');
select tests.logout();
update public.goals set mastery_criteria = '{"minTrials":4,"minIndependentPct":30,"context":"home","periodDays":14,"includeFreePractice":true}'
 where id = tests.u('goal_nour');
select tests.login(tests.u('spec_one'));
select tests.is((select met from public.goal_criteria_status(tests.u('nour'), '2027-02-07') where goal_id = tests.u('goal_nour')),
  true, 'free practice counted when the criteria include it');

select tests.is(public.refresh_goal_criteria(tests.u('nour'), '2027-02-07'), 1, 'one goal flagged');
select tests.is((select status from public.goals where id = tests.u('goal_nour')), 'criteria_met_pending_review',
  'goal is "criteria met – ready for review"');
select tests.is((select count(*) from public.staff_suggestions where goal_id = tests.u('goal_nour') and kind = 'criteria_met'),
  1::bigint, 'staff-only suggestion added (D19)');
select tests.is(public.refresh_goal_criteria(tests.u('nour'), '2027-02-07'), 0, 'second run: nothing new (goal already flagged)');
select tests.is((select count(*) from public.staff_suggestions where goal_id = tests.u('goal_nour') and kind = 'criteria_met'),
  1::bigint, 'no duplicate suggestion');
select tests.is((select target_level_id from public.goals where id = tests.u('goal_nour')), null::text,
  'the level is never changed by the system');

select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.refresh_goal_criteria('00000000-0000-4000-b000-000000000001')$$, '42501',
  'guardian cannot run the criteria check');
select tests.throws($$select * from public.goal_criteria_status('00000000-0000-4000-b000-000000000001')$$, '42501',
  'guardian cannot read the criteria status');
select tests.is(tests.rows('select * from public.staff_suggestions'), 0::bigint, 'guardian never sees staff suggestions');

------------------------------------------------------------------------------
-- guardian_overview (P01 – P04)
------------------------------------------------------------------------------
insert into public.parent_reports (id, center_id, child_id, assignment_id, outcome, reported_for_date, reported_by, device_time)
values ('00000000-0000-4000-8000-000000000061', tests.u('center_a'), tests.u('nour'), tests.u('asg_home'),
        'not_done', '2027-02-02', tests.u('guardian_one'), now());
create temp table ov as select public.guardian_overview(tests.u('nour'), '2027-01-30', '2027-02-05') as o;
grant select on ov to authenticated;
select tests.is(jsonb_array_length((select o from ov)->'assignments'), 1, 'one home assignment (center-only hidden)');
select tests.is((select o from ov)->'assignments'->0->>'id', tests.u('asg_home')::text, 'it is the home assignment');
select tests.ok(not ((select o from ov)->'assignments'->0 ? 'difficultyMode'), 'no difficulty data (FR-PA-09)');
select tests.is((select count(*) from jsonb_array_elements((select o from ov)->'completion') c
                 where c->>'source' = 'game' and c->>'day' = '2027-02-01' and (c->>'done')::boolean), 1::bigint,
  'done on 2027-02-01 from the game (automatic after sync, D26)');
select tests.is((select count(*) from jsonb_array_elements((select o from ov)->'completion') c
                 where c->>'source' = 'parent_report' and c->>'day' = '2027-02-02' and not (c->>'done')::boolean), 1::bigint,
  'parent report kept as its own source');
select tests.is((select count(*) from jsonb_array_elements((select o from ov)->'completion') c
                 where c->>'assignmentId' is null), 0::bigint, 'no free-practice entries (FR-PA-08)');
select tests.is(jsonb_array_length((select o from ov)->'releases'), 1, 'only the released, not revoked item');
select tests.is((select o from ov)->'releases'->0->>'id', tests.u('rel_visible')::text, 'and it is the visible release');
select tests.ok((select o::text from ov) !~* '(trial|hint|correct|response|accuracy|percent|independent|assisted|observation_id|body)"',
  'no trial data, accuracy or private text in the parent read (NFR-PRIV-13)');
select tests.throws($$select public.guardian_overview('00000000-0000-4000-b000-000000000001', '2027-01-01', '2027-06-01')$$,
  '22023', 'period longer than 92 days refused');

select tests.login(tests.u('guardian_two'));
select tests.throws($$select public.guardian_overview('00000000-0000-4000-b000-000000000001', '2027-01-30', '2027-02-05')$$,
  '42501', 'another family''s guardian refused');
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.guardian_overview('00000000-0000-4000-b000-000000000001', '2027-01-30', '2027-02-05')$$,
  '42501', 'the parent read is for linked guardians only');
select tests.logout();

-- Off-screen task feedback (FR-PA-07): through the insert policy; idempotent on the client UUID.
select tests.login(tests.u('guardian_one'));
select tests.is(public.guardian_report_task('00000000-0000-4000-8000-000000000062', tests.u('nour'), tests.u('asg_home'),
                                            'done', '2027-02-03'), 'accepted', 'guardian reports a home task');
select tests.is(public.guardian_report_task('00000000-0000-4000-8000-000000000062', tests.u('nour'), tests.u('asg_home'),
                                            'done', '2027-02-03'), 'duplicate', 'resend is a duplicate');
select tests.throws($$select public.guardian_report_task('00000000-0000-4000-8000-000000000063',
                       '00000000-0000-4000-b000-000000000001', '00000000-0000-4000-f000-000000000022', 'done', '2027-02-03')$$,
  '42501', 'a center-only assignment cannot be reported');
select tests.throws($$select public.guardian_report_task('00000000-0000-4000-8000-000000000064',
                       '00000000-0000-4000-b000-000000000001', '00000000-0000-4000-f000-000000000021', 'maybe', '2027-02-03')$$,
  '22023', 'unknown outcome refused');
select tests.login(tests.u('guardian_two'));
select tests.throws($$select public.guardian_report_task('00000000-0000-4000-8000-000000000065',
                       '00000000-0000-4000-b000-000000000001', '00000000-0000-4000-f000-000000000021', 'done', '2027-02-03')$$,
  '42501', 'another family cannot report for the child');
select tests.logout();

-- Guardians still cannot write plans, goals, assignments or difficulty (FR-PA-09).
select tests.login(tests.u('guardian_one'));
select tests.is(tests.affected($$update public.assignments set frequency_per_week = 7
                                where id = '00000000-0000-4000-f000-000000000021'$$), 0::bigint,
  'guardian cannot change an assignment');
select tests.is(tests.affected($$update public.goals set status = 'closed'
                                where id = '00000000-0000-4000-f000-000000000011'$$), 0::bigint,
  'guardian cannot change a goal');
select tests.logout();
rollback;

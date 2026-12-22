-- BK-049 / BK-068 / BK-070 / BK-073 / BK-074 · Specialist work (20261219400001_specialist_work.sql):
-- plan save with goals and versions (FR-PL-02..04, FR-PL-07), W01 figures and ready-for-review
-- list (FR-MON-01, FR-MON-10), mark reviewed (FR-MON-11), audit rows for clinical records and
-- control actions (FR-MON-12, NFR-SEC-09), staff-only records never readable by guardians (D19).
begin;

-- As the owner: one home session of Nour this week, one goal with criteria met.
insert into public.play_sessions (id, center_id, child_id, device_id, assignment_id, activity_id, activity_version,
                                  context, started_device_at, completed, started_by, submitted_by)
values ('00000000-0000-4000-9100-000000000001', '00000000-0000-4000-c000-00000000000a',
        '00000000-0000-4000-b000-000000000001', '00000000-0000-4000-9000-000000000001',
        '00000000-0000-4000-f000-000000000021', 'ACT-MEM-0001', 1, 'home', now() - interval '1 minute', true,
        '00000000-0000-4000-a000-000000000004', '00000000-0000-4000-a000-000000000004');
update public.goals set status = 'criteria_met_pending_review' where id = '00000000-0000-4000-f000-000000000011';
update public.assignments set frequency_per_week = 3 where id = '00000000-0000-4000-f000-000000000021';

-- W01 for Specialist One -----------------------------------------------------
select tests.login(tests.u('spec_one'));
select set_config('tests.home', public.specialist_home()::text, true);
select tests.is((select (c->>'homeDoneThisWeek')::int from jsonb_array_elements(current_setting('tests.home')::jsonb->'children') c
                 where c->>'childId' = tests.u('nour')::text), 1, 'W01: one home session done this week (FR-MON-01)');
select tests.is((select (c->>'homePlannedThisWeek')::int from jsonb_array_elements(current_setting('tests.home')::jsonb->'children') c
                 where c->>'childId' = tests.u('nour')::text), 3, 'W01: three home sessions planned (FR-MON-05)');
select tests.ok((select c->>'lastHomeActivityAt' is not null from jsonb_array_elements(current_setting('tests.home')::jsonb->'children') c
                 where c->>'childId' = tests.u('nour')::text), 'W01: last home activity shown');
select tests.ok(exists (select 1 from jsonb_array_elements(current_setting('tests.home')::jsonb->'items') i
                        where i->>'kind' = 'criteria_met' and i->>'goalId' = tests.u('goal_nour')::text),
  'W01: goal with criteria met is ready for review (FR-PL-05)');
select tests.ok(exists (select 1 from jsonb_array_elements(current_setting('tests.home')::jsonb->'items') i
                        where i->>'kind' = 'new_home_results' and i->>'childId' = tests.u('nour')::text
                          and (i->>'count')::int = 1), 'W01: new home results listed (FR-NT-01)');
select tests.is(jsonb_array_length(current_setting('tests.home')::jsonb->'children'), 2,
  'W01: only the two assigned children (FR-CP-03)');

-- Mark reviewed (FR-MON-11): the item leaves the list and the review is audited.
select public.mark_child_reviewed(tests.u('nour'), 'Fictional review note');
select tests.ok(not exists (select 1 from jsonb_array_elements(public.specialist_home()->'items') i
                            where i->>'kind' = 'new_home_results' and i->>'childId' = tests.u('nour')::text),
  'after mark reviewed the new results leave W01');
select tests.ok(exists (select 1 from public.review_marks where child_id = tests.u('nour')
                        and reviewer_id = tests.u('spec_one') and note = 'Fictional review note'), 'review mark stored with the note');
select tests.logout();  -- audit_log is read by the owner, not by staff
select tests.ok(exists (select 1 from public.audit_log where action = 'review.marked' and child_id = tests.u('nour')
                        and actor_id = tests.u('spec_one')), 'review.marked audited');
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.mark_child_reviewed('00000000-0000-4000-b000-000000000001', repeat('x', 1001))$$,
  '22023', 'review note longer than 1000 characters refused');

-- Plan save with goals and a new version (FR-PL-02..04).
select set_config('tests.rv', (select row_version::text from public.plans where id = tests.u('plan_nour')), true);
select tests.is(public.save_plan_with_goals(tests.u('plan_nour'), current_setting('tests.rv')::int, 'Fictional reason',
  jsonb_build_array(
    jsonb_build_object('id', tests.u('goal_nour'), 'skillId', 'COG.MEM', 'criteria', null, 'status', 'active'),
    jsonb_build_object('skillId', 'LNG.VOC', 'targetLevel', 'D2', 'clinicalText', 'Fictional goal two',
                       'parentText', jsonb_build_object('ar', 'نص تجريبي', 'en', 'Fictional parent text'),
                       'criteria', jsonb_build_object('metric', 'independent_accuracy', 'threshold', 80,
                                                      'sessions', 3, 'contexts', jsonb_build_array('home')),
                       'status', 'active'))), 1, 'first save creates plan version 1');
select tests.is((select count(*) from public.goals where plan_id = tests.u('plan_nour')), 2::bigint, 'the new goal is stored');
select tests.is((select criteria_state from public.goals where plan_id = tests.u('plan_nour') and skill_id = 'LNG.VOC'), 'set',
  'criteria filled by the specialist are marked set');
select tests.is((select criteria_state from public.goals where id = tests.u('goal_nour')), 'not_set',
  'criteria left empty stay not_set (NFR-CONT-06)');
select tests.is((select status from public.goals where id = tests.u('goal_nour')), 'active',
  'the specialist confirmed the goal after review (FR-PL-05)');
select tests.is((select target_level_label from public.goals where skill_id = 'LNG.VOC' and plan_id = tests.u('plan_nour')), 'D2',
  'target level label stored [Assumption – pending D6]');
select tests.ok(exists (select 1 from public.plan_versions where plan_id = tests.u('plan_nour') and version_no = 1
                        and reason = 'Fictional reason' and author_id = tests.u('spec_one')
                        and jsonb_array_length(snapshot->'goals') = 2), 'version 1 keeps author, reason and the goals');
select tests.logout();  -- audit_log is read by the owner, not by staff
select tests.ok(exists (select 1 from public.audit_log where action = 'plan.version_created' and child_id = tests.u('nour')),
  'plan.version_created audited');
select tests.login(tests.u('spec_one'));
select tests.logout();  -- audit_log is read by the owner, not by staff
select tests.ok(exists (select 1 from public.audit_log where action = 'goal.created' and child_id = tests.u('nour')),
  'goal.created audited');
select tests.login(tests.u('spec_one'));

-- Concurrent edit (FR-PL-07): the stale row version writes nothing.
select tests.throws(format($$select public.save_plan_with_goals(%L, %s, 'Stale', '[{"skillId":"ATT.VIS","criteria":null}]')$$,
                           tests.u('plan_nour'), current_setting('tests.rv')), '40001', 'stale save is refused');
select tests.is((select count(*) from public.goals where plan_id = tests.u('plan_nour') and skill_id = 'ATT.VIS'), 0::bigint,
  'the stale save added no goal');
select set_config('tests.rv', (select row_version::text from public.plans where id = tests.u('plan_nour')), true);
select tests.throws(format($$select public.save_plan_with_goals(%L, %s, 'x',
                           '[{"skillId":"COG.MEM","criteria":{"metric":"independent_accuracy","threshold":80}}]')$$,
                           tests.u('plan_nour'), current_setting('tests.rv')), '22023', 'incomplete criteria refused (FR-PL-03)');
select tests.throws(format($$select public.save_plan_with_goals(%L, %s, 'x', '[{"skillId":"XXX.YYY"}]')$$,
                           tests.u('plan_nour'), current_setting('tests.rv')), '22023', 'unknown skill refused (FR-PL-02)');
select tests.throws(format($$select public.save_plan_with_goals(%L, %s, '   ', '[]')$$,
                           tests.u('plan_nour'), current_setting('tests.rv')), '22023', 'a reason is required (FR-PL-04)');
-- Leaving a goal out closes it, it is never deleted.
select tests.is(public.save_plan_with_goals(tests.u('plan_nour'), current_setting('tests.rv')::int, 'Close goal two',
  jsonb_build_array(jsonb_build_object('id', tests.u('goal_nour'), 'skillId', 'COG.MEM', 'status', 'active'))), 2,
  'second save creates version 2');
select tests.is((select status from public.goals where plan_id = tests.u('plan_nour') and skill_id = 'LNG.VOC'), 'closed',
  'a goal left out is closed, history kept');
select tests.is((select jsonb_array_length(snapshot->'goals') from public.plan_versions
                 where plan_id = tests.u('plan_nour') and version_no = 1), 2, 'version 1 is unchanged (read-only)');

-- Clinical records are audited (FR-MON-12) without their text.
insert into public.assessment_records (center_id, child_id, assessed_on, assessment_type, summary, author_id)
values (tests.u('center_a'), tests.u('nour'), current_date, 'fictional_review', 'Fictional summary two', tests.u('spec_one'));
select tests.logout();  -- audit_log is read by the owner, not by staff
select tests.ok(exists (select 1 from public.audit_log where action = 'assessment.created' and child_id = tests.u('nour')
                        and not details::text like '%Fictional summary two%'), 'assessment.created audited without the text');
select tests.login(tests.u('spec_one'));
insert into public.observations (center_id, child_id, context, visibility, observed_on, body, author_id)
values (tests.u('center_a'), tests.u('nour'), 'home', 'private', current_date, 'Fictional observation three', tests.u('spec_one'));
select tests.logout();  -- audit_log is read by the owner, not by staff
select tests.ok(exists (select 1 from public.audit_log where action = 'observation.created' and child_id = tests.u('nour')),
  'observation.created audited');
select tests.login(tests.u('spec_one'));
select tests.is(tests.affected($$update public.staff_suggestions set dismissed_at = now(),
                                 dismissed_by = '00000000-0000-4000-a000-000000000002'
                                 where child_id = '00000000-0000-4000-b000-000000000001'$$), 1::bigint,
  'assigned specialist dismisses a suggestion');
select tests.logout();  -- audit_log is read by the owner, not by staff
select tests.ok(exists (select 1 from public.audit_log where action = 'suggestion.dismissed' and child_id = tests.u('nour')),
  'suggestion.dismissed audited');
select tests.login(tests.u('spec_one'));

-- Specialist Two (not assigned) ------------------------------------------------
select tests.login(tests.u('spec_two'));
select tests.is(jsonb_array_length(public.specialist_home()->'children'), 0, 'W01 of an unassigned specialist is empty');
select tests.throws($$select public.mark_child_reviewed('00000000-0000-4000-b000-000000000001')$$, '42501',
  'unassigned specialist cannot mark reviewed');
select tests.throws(format($$select public.save_plan_with_goals(%L, 1, 'x', '[]')$$, tests.u('plan_nour')), '42501',
  'unassigned specialist cannot save the plan');

-- Guardian: no staff-only data, no W01 (negative authorization, FR-CP-07) ----
select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.specialist_home()$$, '42501', 'guardian cannot open W01');
select tests.throws($$select public.mark_child_reviewed('00000000-0000-4000-b000-000000000001')$$, '42501',
  'guardian cannot mark reviewed');
select tests.is(tests.rows('select * from public.staff_suggestions'), 0::bigint, 'guardian reads no staff suggestion (D19)');
select tests.is(tests.rows('select * from public.assessment_records'), 0::bigint, 'guardian reads no assessment record');
select tests.is(tests.rows('select * from public.review_marks'), 0::bigint, 'guardian reads no review mark');
select tests.is(tests.rows($$select * from public.observations where visibility = 'private'$$), 0::bigint,
  'guardian reads no private observation (FR-CP-08)');
select tests.throws(format($$select public.save_plan_with_goals(%L, 1, 'x', '[]')$$, tests.u('plan_nour')), '42501',
  'guardian cannot save a plan');

-- Admin: no W01 (not a specialist); clinical reads only through the audited RPC (D32).
select tests.login(tests.u('admin_a'));
select tests.throws($$select public.specialist_home()$$, '42501', 'admin-only account has no W01');
select tests.is(tests.rows('select * from public.staff_suggestions'), 0::bigint,
  'admin reads no suggestion directly (only through admin_read_child_clinical, D32)');

rollback;

-- BK-118 · "New home results" window per center (D78): since the last review mark (default)
-- or the last 7 days; admin-only change, audited. BK-072 · goal criteria saved by W04
-- ({metric, threshold, sessions, contexts}) are evaluated (FR-PL-03, FR-PL-05).
begin;

------------------------------------------------------------------------------
-- BK-118
------------------------------------------------------------------------------
select tests.is((select new_results_window from public.center_settings where center_id = tests.u('center_a')),
  'since_last_review', 'default window: since the last review mark (D78)');

-- As the owner: one home session 10 days ago, one yesterday; a review mark after both.
insert into public.play_sessions (id, center_id, child_id, device_id, assignment_id, activity_id, activity_version,
                                  context, started_device_at, completed, started_by, submitted_by, server_received_at)
values ('00000000-0000-4000-9170-000000000001', tests.u('center_a'), tests.u('nour'), tests.u('dev_home'),
        tests.u('asg_home'), 'ACT-MEM-0001', 1, 'home', now() - interval '10 days', true,
        tests.u('guardian_one'), tests.u('guardian_one'), now() - interval '10 days'),
       ('00000000-0000-4000-9170-000000000002', tests.u('center_a'), tests.u('nour'), tests.u('dev_home'),
        tests.u('asg_home'), 'ACT-MEM-0001', 1, 'home', now() - interval '1 day', true,
        tests.u('guardian_one'), tests.u('guardian_one'), now() - interval '1 day');

select tests.login(tests.u('spec_one'));
select tests.is((select (i->>'count')::int from jsonb_array_elements(public.specialist_home()->'items') i
                 where i->>'kind' = 'new_home_results' and i->>'childId' = tests.u('nour')::text), 2,
  'since last review, no mark yet: both sessions are new');
select tests.is((select i->>'window' from jsonb_array_elements(public.specialist_home()->'items') i
                 where i->>'kind' = 'new_home_results' and i->>'childId' = tests.u('nour')::text), 'since_last_review',
  'the item says which window counted it');
select public.mark_child_reviewed(tests.u('nour'));
select tests.ok(not exists (select 1 from jsonb_array_elements(public.specialist_home()->'items') i
                            where i->>'kind' = 'new_home_results' and i->>'childId' = tests.u('nour')::text),
  'since last review: after the mark nothing is new');

-- A specialist cannot change the setting (RLS: admin only).
select tests.is(tests.affected($$update public.center_settings set new_results_window = 'last_7_days'$$), 0::bigint,
  'specialist cannot change the window');

-- The admin switches to the last 7 days.
select tests.login(tests.u('admin_a'));
select tests.is(tests.affected($$update public.center_settings set new_results_window = 'last_7_days'
                                 where center_id = '00000000-0000-4000-c000-00000000000a'$$), 1::bigint,
  'admin changes the window to the last 7 days');
select tests.throws($$update public.center_settings set new_results_window = 'last_month'
                      where center_id = '00000000-0000-4000-c000-00000000000a'$$, '23514', 'unknown window refused');

select tests.login(tests.u('spec_one'));
select tests.is((select (i->>'count')::int from jsonb_array_elements(public.specialist_home()->'items') i
                 where i->>'kind' = 'new_home_results' and i->>'childId' = tests.u('nour')::text), 1,
  'last 7 days: the session of yesterday counts even after the review mark, the old one does not');
select tests.is((select i->>'window' from jsonb_array_elements(public.specialist_home()->'items') i
                 where i->>'kind' = 'new_home_results' and i->>'childId' = tests.u('nour')::text), 'last_7_days',
  'the item says last_7_days');

-- Center B keeps its own setting.
select tests.logout();
select tests.is((select new_results_window from public.center_settings where center_id = tests.u('center_b')),
  'since_last_review', 'the setting is per center');
select tests.ok(exists (select 1 from public.audit_log
                        where action = 'center.settings_changed' and center_id = tests.u('center_a')
                          and details->'fields' ? 'new_results_window'),
  'the change is audited with the field name (BK-118)');

------------------------------------------------------------------------------
-- BK-072 · W04 criteria shape
------------------------------------------------------------------------------
-- Session A: 2 independent correct, completed. Session B: 1 independent correct, 1 correct with a hint.
select tests.login(tests.u('guardian_one'));
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000701', tests.u('asg_home'), 'home',
             '{"outcome":"correct","independent":true}'),
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000701', tests.u('asg_home'), 'home',
             '{"outcome":"correct","independent":true}'),
    tests.ev('activity_ended', tests.u('nour'), '00000000-0000-4000-7000-000000000701', tests.u('asg_home'), 'home',
             '{"completed":true}'),
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000702', tests.u('asg_home'), 'home',
             '{"outcome":"correct","independent":true}'),
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000702', tests.u('asg_home'), 'home',
             '{"outcome":"correct","hintsUsed":1,"assisted":true,"independent":false}')), 0)->>'accepted',
  '5', 'two home sessions accepted');

select tests.logout();
update public.goals set mastery_criteria = '{"metric":"independent_accuracy","threshold":50,"sessions":2,"contexts":["home"]}'
 where id = tests.u('goal_nour');
select tests.login(tests.u('spec_one'));
select tests.is((select criteria_state from public.goal_criteria_status(tests.u('nour'), '2027-02-07')
                 where goal_id = tests.u('goal_nour')), 'set', 'W04 criteria are evaluated (state set)');
select tests.is((select met from public.goal_criteria_status(tests.u('nour'), '2027-02-07')
                 where goal_id = tests.u('goal_nour')), true, 'independent 100 % and 50 % in the last 2 sessions: met at 50 %');
select tests.is((select trials from public.goal_criteria_status(tests.u('nour'), '2027-02-07')
                 where goal_id = tests.u('goal_nour')), 4, 'trials of the last 2 sessions');
select tests.is((select independent_pct from public.goal_criteria_status(tests.u('nour'), '2027-02-07')
                 where goal_id = tests.u('goal_nour')), 75, 'independent share over those sessions');

select tests.logout();
update public.goals set mastery_criteria = '{"metric":"independent_accuracy","threshold":80,"sessions":2,"contexts":["home"]}'
 where id = tests.u('goal_nour');
select tests.login(tests.u('spec_one'));
select tests.is((select met from public.goal_criteria_status(tests.u('nour'), '2027-02-07')
                 where goal_id = tests.u('goal_nour')), false, 'one session below 80 %: not met');

select tests.logout();
update public.goals set mastery_criteria = '{"metric":"accuracy_with_hints","threshold":80,"sessions":2,"contexts":["home"]}'
 where id = tests.u('goal_nour');
select tests.login(tests.u('spec_one'));
select tests.is((select met from public.goal_criteria_status(tests.u('nour'), '2027-02-07')
                 where goal_id = tests.u('goal_nour')), true, 'accuracy with hints counts the assisted correct trial');

select tests.logout();
update public.goals set mastery_criteria = '{"metric":"independent_accuracy","threshold":50,"sessions":3,"contexts":["home"]}'
 where id = tests.u('goal_nour');
select tests.login(tests.u('spec_one'));
select tests.is((select met from public.goal_criteria_status(tests.u('nour'), '2027-02-07')
                 where goal_id = tests.u('goal_nour')), false, 'fewer sessions than required: not met');

select tests.logout();
update public.goals set mastery_criteria = '{"metric":"independent_accuracy","threshold":50,"sessions":2,"contexts":["center_session"]}'
 where id = tests.u('goal_nour');
select tests.login(tests.u('spec_one'));
select tests.is((select met from public.goal_criteria_status(tests.u('nour'), '2027-02-07')
                 where goal_id = tests.u('goal_nour')), false, 'context filter: home sessions do not count for center');

select tests.logout();
update public.goals set mastery_criteria = '{"metric":"completed_sessions","threshold":1,"sessions":2,"contexts":["home"]}'
 where id = tests.u('goal_nour');
select tests.login(tests.u('spec_one'));
select tests.is((select met from public.goal_criteria_status(tests.u('nour'), '2027-02-07')
                 where goal_id = tests.u('goal_nour')), true, 'completed sessions: one completed session meets 1');

select tests.logout();
update public.goals set mastery_criteria = '{"metric":"independent_accuracy","threshold":0,"sessions":2,"contexts":["home"]}'
 where id = tests.u('goal_nour');
select tests.login(tests.u('spec_one'));
select tests.is((select criteria_state from public.goal_criteria_status(tests.u('nour'), '2027-02-07')
                 where goal_id = tests.u('goal_nour')), 'not_set', 'invalid W04 criteria count as not set');

-- refresh_goal_criteria flags the goal with valid, met criteria.
select tests.logout();
update public.goals set mastery_criteria = '{"metric":"independent_accuracy","threshold":50,"sessions":2,"contexts":["home"]}'
 where id = tests.u('goal_nour');
select tests.login(tests.u('spec_one'));
select tests.is(public.refresh_goal_criteria(tests.u('nour'), '2027-02-07'), 1, 'goal flagged ready for review (FR-PL-05)');

rollback;

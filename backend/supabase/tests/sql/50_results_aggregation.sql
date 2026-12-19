-- BK-071 · Results aggregation per skill: skill_summaries filled from ingested events and parent
-- reports; independent vs assisted apart; source and context kept; free practice flagged; no
-- cross-skill total; per-skill results only for assigned specialists (FR-RA-03 – FR-RA-06,
-- FR-RA-10, FR-RA-11).
begin;

-- Guardian One at home: 3 trials (independent correct, correct with a hint, incorrect), then
-- the activity is completed. Primary COG.MEM, secondary COG.ATT (seed).
select tests.login(tests.u('guardian_one'));
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    tests.ev('activity_started', tests.u('nour'), '00000000-0000-4000-7000-000000000051', tests.u('asg_home'), 'home'),
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000051', tests.u('asg_home'), 'home',
             '{"outcome":"correct","attempts":1,"responseTimeMs":{"first":800,"final":800},"hintsUsed":0,"assisted":false,"independent":true}'),
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000051', tests.u('asg_home'), 'home',
             '{"outcome":"correct","attempts":2,"responseTimeMs":{"first":1200,"final":1600},"hintsUsed":1,"assisted":true,"independent":false}'),
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000051', tests.u('asg_home'), 'home',
             '{"outcome":"incorrect","attempts":1,"responseTimeMs":{"first":2000,"final":2000},"hintsUsed":0}'),
    tests.ev('activity_ended', tests.u('nour'), '00000000-0000-4000-7000-000000000051', tests.u('asg_home'), 'home',
             '{"completed":true}')), 0)->>'accepted', '5', 'home batch accepted');

-- A free-practice activity stopped early (D27, FR-RA-10).
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000052', null, 'home',
             '{"outcome":"correct","independent":true}', gen_random_uuid(), 'ACT-MEM-0001', 1, true),
    tests.ev('activity_ended', tests.u('nour'), '00000000-0000-4000-7000-000000000052', null, 'home',
             '{"completed":false}', gen_random_uuid(), 'ACT-MEM-0001', 1, true)), 0)->>'accepted', '2',
  'free-practice batch accepted');

-- Specialist One in a center session: one adult-assisted correct trial.
select tests.login(tests.u('spec_one'));
select tests.is(public.ingest_events(tests.u('dev_tablet'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000053', tests.u('asg_center'), 'center_session',
             '{"outcome":"correct","adultAssisted":true}')), 0)->>'accepted', '1', 'center batch accepted');

-- What the triggers stored (read as the server).
select tests.logout();
create temp table home_primary as
  select * from public.skill_summaries
  where child_id = tests.u('nour') and skill_id = 'COG.MEM' and skill_role = 'primary'
    and context = 'home' and source = 'game' and not is_free_practice;
select tests.is((select count(*) from home_primary), 1::bigint, 'one home row for the primary skill');
select tests.is((select day from home_primary), '2027-02-01'::date, 'day is the device-local date');
select tests.is((select trials from home_primary), 3, 'three trials');
select tests.is((select correct_independent from home_primary), 1, 'one independent correct');
select tests.is((select correct_assisted from home_primary), 1, 'one assisted correct, kept apart (FR-RA-05)');
select tests.is((select incorrect from home_primary), 1, 'one incorrect');
select tests.is((select hints from home_primary), 1, 'one hint');
select tests.is((select median_response_ms from home_primary), 1600, 'median of the final response times');
select tests.is((select activities_completed from home_primary), 1, 'one completed activity');
select tests.is((select activities_stopped_early from home_primary), 0, 'none stopped early');

select tests.is((select trials from public.skill_summaries
                 where child_id = tests.u('nour') and skill_id = 'COG.ATT' and skill_role = 'secondary'
                   and context = 'home' and not is_free_practice), 3, 'secondary skill labelled separately (FR-RA-03)');
select tests.is((select activities_stopped_early from public.skill_summaries
                 where child_id = tests.u('nour') and skill_id = 'COG.MEM' and skill_role = 'primary'
                   and is_free_practice), 1, 'free practice is its own row; stopped early is not a failure (FR-RA-10)');
select tests.is((select correct_assisted from public.skill_summaries
                 where child_id = tests.u('nour') and skill_id = 'COG.MEM' and skill_role = 'primary'
                   and context = 'center_session'), 1, 'center session: adult-assisted counted as assisted');
select tests.is((select correct_independent from public.skill_summaries
                 where child_id = tests.u('nour') and skill_id = 'COG.MEM' and skill_role = 'primary'
                   and context = 'center_session'), 0, 'center session: no independent correct');

-- Rows: home primary + secondary, free practice primary + secondary, center primary + secondary.
select tests.is((select count(*) from public.skill_summaries where child_id = tests.u('nour')), 6::bigint,
  'six summary rows; no cross-skill total row exists (FR-RA-04)');

-- Resending the same events changes nothing (idempotent, NFR-OFF-04).
select tests.login(tests.u('spec_one'));
select tests.is(public.ingest_events(tests.u('dev_tablet'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000054', tests.u('asg_center'), 'center_session',
             '{"outcome":"incorrect"}', '00000000-0000-4000-6000-000000000054')), 0)->>'accepted', '1', 'one more center trial');
select tests.is(public.ingest_events(tests.u('dev_tablet'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000054', tests.u('asg_center'), 'center_session',
             '{"outcome":"incorrect"}', '00000000-0000-4000-6000-000000000054')), 0)->>'duplicate', '1', 'resent: duplicate');
select tests.logout();
select tests.is((select trials from public.skill_summaries
                 where child_id = tests.u('nour') and skill_id = 'COG.MEM' and skill_role = 'primary'
                   and context = 'center_session'), 2, 'the duplicate is not counted twice');

-- Parent report (FR-AS-09): its own source, game figures unchanged (FR-RA-06).
select tests.login(tests.u('guardian_one'));
insert into public.parent_reports (id, center_id, child_id, assignment_id, outcome, reported_for_date, reported_by, device_time)
values ('00000000-0000-4000-8000-000000000051', tests.u('center_a'), tests.u('nour'), tests.u('asg_home'),
        'done', '2027-02-01', tests.u('guardian_one'), now());
select tests.logout();
select tests.is((select activities_completed from public.skill_summaries
                 where child_id = tests.u('nour') and skill_id = 'COG.MEM' and source = 'parent_report'), 1,
  'parent report stored as source parent_report');
select tests.is((select trials from public.skill_summaries
                 where child_id = tests.u('nour') and skill_id = 'COG.MEM' and skill_role = 'primary'
                   and context = 'home' and source = 'game' and not is_free_practice), 3,
  'game trials unchanged by the parent report');
select tests.is((select activities_completed from public.skill_summaries
                 where child_id = tests.u('nour') and skill_id = 'COG.MEM' and skill_role = 'primary'
                   and context = 'home' and source = 'game' and not is_free_practice), 1,
  'game completions unchanged by the parent report');

-- Evidence view: security invoker, RLS of the sources applies.
select tests.login(tests.u('spec_one'));
select tests.ok((select count(*) from public.v_child_evidence where source = 'game') >= 6,
  'specialist reads game evidence in v_child_evidence');
select tests.ok((select count(*) from public.v_child_evidence where source = 'specialist_observation') >= 1,
  'specialist reads the observations');
select tests.login(tests.u('guardian_one'));
select tests.is((select count(*) from public.v_child_evidence where source <> 'parent_report'), 0::bigint,
  'guardian: no game data or observations through the view (D26, NFR-PRIV-13)');
select tests.ok(not has_table_privilege('anon', 'public.v_child_evidence', 'select'), 'anon cannot read the view');
select tests.ok(not has_table_privilege('authenticated', 'public.v_child_evidence', 'insert'), 'nobody writes the view');
select tests.ok(not has_function_privilege('authenticated', 'private.refresh_skill_summaries(uuid,date)', 'execute'),
  'authenticated cannot call the refresh directly');
select tests.logout();
rollback;

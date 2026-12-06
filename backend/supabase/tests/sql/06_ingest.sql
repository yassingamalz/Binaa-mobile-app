-- ingest_events (docs/11 §10.5, docs/12 §9.2): idempotent on eventId (NFR-OFF-04), checks per
-- event, D26 completion, D27 free practice, D40 shared tablet, consent gate.
begin;

-- Guardian One at home: one activity of 3 events.
select tests.login(tests.u('guardian_one'));
create temp table batch1 as
select jsonb_build_array(
  tests.ev('activity_started', tests.u('nour'), '00000000-0000-4000-7000-000000000001', tests.u('asg_home'), 'home',
           '{}', '00000000-0000-4000-6000-000000000001'),
  tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000001', tests.u('asg_home'), 'home',
           '{"trialIndex":1,"outcome":"correct","attempts":1,"responseTimeMs":{"first":900,"final":900},"hintsUsed":0,"assisted":false,"independent":true}',
           '00000000-0000-4000-6000-000000000002'),
  tests.ev('activity_ended', tests.u('nour'), '00000000-0000-4000-7000-000000000001', tests.u('asg_home'), 'home',
           '{"completed":true}', '00000000-0000-4000-6000-000000000003')) as b;
grant select on batch1 to authenticated;

create temp table r1 as select public.ingest_events(tests.u('dev_home'), (select b from batch1), 0) as r;
grant select on r1 to authenticated;
select tests.is(((select r from r1)->>'accepted')::int, 3, 'first upload: 3 accepted');
create temp table r2 as select public.ingest_events(tests.u('dev_home'), (select b from batch1), 0) as r;
grant select on r2 to authenticated;
select tests.is(((select r from r2)->>'duplicate')::int, 3, 'resend: 3 duplicate (idempotent, NFR-OFF-04)');
select tests.is(((select r from r2)->>'accepted')::int, 0, 'resend: 0 accepted');
select tests.is((select r from r2)->'results'->0->>'status', 'duplicate', 'per-event status "duplicate"');
select tests.is(public.ingest_events(tests.u('dev_home'),
                  jsonb_build_array(tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000001',
                    tests.u('asg_home'), 'home', '{"outcome":"correct"}', '00000000-0000-4000-6000-000000000002'),
                                    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000001',
                    tests.u('asg_home'), 'home', '{"outcome":"incorrect"}', '00000000-0000-4000-6000-000000000004')))->>'accepted',
  '1', 'mixed batch: known id duplicate, new id accepted');

-- D26: completion visible to the guardian at once; raw results still hidden.
select tests.is((select completed from public.guardian_completion(tests.u('nour'), '2027-02-01', '2027-02-01')
                 where assignment_id = tests.u('asg_home')), true, 'guardian_completion shows done for the day (D26)');
select tests.is(tests.rows($$select * from public.guardian_completion('00000000-0000-4000-b000-000000000001', '2027-02-02', '2027-02-28')$$),
  0::bigint, 'no completion on other days (local day from device offset)');
select tests.is(tests.rows('select * from public.result_events'), 0::bigint, 'guardian still cannot read result events');

-- Rejections
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), gen_random_uuid(), tests.u('asg_home'), 'center_session', '{"outcome":"correct"}')))
  ->'results'->0->>'reason', 'context_mismatch', 'guardian cannot send center_session events');
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    tests.ev('trial_result', tests.u('salma'), gen_random_uuid(), tests.u('asg_salma'), 'home', '{"outcome":"correct"}')))
  ->'results'->0->>'reason', 'not_linked', 'guardian cannot send events for an unlinked child');
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), gen_random_uuid(), tests.u('asg_home'), 'home', '{"outcome":"great"}')))
  ->'results'->0->>'reason', 'invalid_payload', 'unknown trial outcome is invalid_payload');
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    jsonb_set(tests.ev('trial_result', tests.u('nour'), gen_random_uuid(), tests.u('asg_home'), 'home', '{"outcome":"correct"}'),
              '{childRef}', '"not-a-uuid"')))
  ->'results'->0->>'reason', 'invalid_payload', 'malformed UUID is invalid_payload, batch continues');
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    jsonb_set(tests.ev('trial_result', tests.u('nour'), gen_random_uuid(), tests.u('asg_home'), 'home', '{"outcome":"correct"}'),
              '{source}', '"parent_report"')))
  ->'results'->0->>'reason', 'invalid_payload', 'source other than game is refused');
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), gen_random_uuid(), gen_random_uuid(), 'home', '{"outcome":"correct"}')))
  ->'results'->0->>'reason', 'unknown_assignment', 'assignment of no child is unknown_assignment');
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), gen_random_uuid(), tests.u('asg_home'), 'home', '{"outcome":"correct"}',
             gen_random_uuid(), 'ACT-MEM-0001', 2)))
  ->'results'->0->>'reason', 'unknown_activity', 'unpublished activity version is unknown_activity (D48)');
select tests.is(public.ingest_events(gen_random_uuid(), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), gen_random_uuid(), tests.u('asg_home'), 'home', '{"outcome":"correct"}')))
  ->'results'->0->>'reason', 'unknown_device', 'unregistered device is refused');
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000001', tests.u('asg_home'), 'home',
             '{"outcome":"correct"}', gen_random_uuid(), 'ACT-LAN-0001', 1)))
  ->'results'->0->>'reason', 'session_mismatch', 'event cannot join a session of another activity');

-- D27: free practice while switched off is kept and flagged policy_late.
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000002', null, 'home', '{"outcome":"correct"}',
             '00000000-0000-4000-6000-000000000010', 'ACT-LAN-0001', 1, true)))
  ->'results'->0->>'status', 'accepted', 'free practice event accepted (no data loss)');

select tests.throws($$select public.ingest_events('00000000-0000-4000-9000-000000000001', '{}')$$, '22023', 'events must be an array');

-- Guardian Two: linked to Salma, no consent -> no_consent.
select tests.logout();
select tests.login(tests.u('guardian_two'));
select tests.is(public.ingest_events(tests.u('dev_home_two'), jsonb_build_array(
    tests.ev('trial_result', tests.u('salma'), gen_random_uuid(), tests.u('asg_salma'), 'home', '{"outcome":"correct"}')))
  ->'results'->0->>'reason', 'no_consent', 'child without consent: no_consent (FR-ID-09)');

-- D40 shared tablet: Specialist Three uploads what Specialist One recorded offline.
select tests.logout();
select tests.login(tests.u('spec_three'));
select tests.is(public.ingest_events(tests.u('dev_tablet'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000003', tests.u('asg_center'), 'center_session',
             '{"outcome":"correct","adultAssisted":true}', '00000000-0000-4000-6000-000000000020', 'ACT-MEM-0001', 1, false,
             tests.u('spec_one'))))
  ->'results'->0->>'status', 'accepted', 'another assigned specialist may upload (D40)');
select tests.is(public.ingest_events(tests.u('dev_tablet'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), '00000000-0000-4000-7000-000000000003', tests.u('asg_center'), 'center_session',
             '{"outcome":"correct"}', gen_random_uuid(), 'ACT-MEM-0001', 1, false, tests.u('guardian_one'))))
  ->'results'->0->>'reason', 'invalid_recorder', 'recorder must be a specialist on the case for center events');
select tests.is(public.ingest_events(tests.u('dev_tablet'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), gen_random_uuid(), tests.u('asg_center'), 'home', '{"outcome":"correct"}')))
  ->'results'->0->>'reason', 'context_mismatch', 'specialist cannot send home events');
select tests.is(tests.rows($$select * from public.result_events where child_id = '00000000-0000-4000-b000-000000000001'$$), 6::bigint,
  'assigned specialist reads all results of the child, home included');

-- Unassigned specialist cannot upload for the child, even with a valid recorder.
select tests.logout();
select tests.login(tests.u('spec_two'));
select tests.is(public.ingest_events(tests.u('dev_tablet'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), gen_random_uuid(), tests.u('asg_center'), 'center_session', '{"outcome":"correct"}',
             gen_random_uuid(), 'ACT-MEM-0001', 1, false, tests.u('spec_one'))))
  ->'results'->0->>'reason', 'not_linked', 'unassigned specialist cannot upload (D40 limits to the child''s specialists)');

-- Checks as the owner
select tests.logout();
select tests.is((select count(*) from public.result_events), 6::bigint, 'exactly 6 events stored despite resends');
select tests.is((select (recorded_by, submitted_by)::text from public.result_events where event_id = '00000000-0000-4000-6000-000000000020'),
  (tests.u('spec_one'), tests.u('spec_three'))::text, 'recorder and uploader both kept on the event (D40)');
select tests.is((select recorded_by from public.result_events where event_id = '00000000-0000-4000-6000-000000000001'),
  tests.u('guardian_one'), 'recorder defaults to the uploader');
select tests.is((select policy_late from public.result_events where event_id = '00000000-0000-4000-6000-000000000010'), true,
  'free practice while off is flagged policy_late (D27)');
select tests.is((select (engine_id, primary_skill_id, secondary_skill_ids)::text from public.result_events
                 where event_id = '00000000-0000-4000-6000-000000000002'),
  ('ENG.MEMORY_CARDS', 'COG.MEM', array['COG.ATT'])::text, 'engine and skills come from the activity version, not the device');
select tests.is((select count(*) from public.trial_facts), 4::bigint, 'trial_facts filled for every trial_result');
select tests.is((select (outcome, response_ms_first, independent)::text from public.trial_facts
                 where event_id = '00000000-0000-4000-6000-000000000002'), ('correct', 900, true)::text, 'trial facts typed from payload');
select tests.is((select completed from public.play_sessions where id = '00000000-0000-4000-7000-000000000001'), true,
  'session completed from activity_ended');
select tests.is((select device_tz_offset_min from public.result_events where event_id = '00000000-0000-4000-6000-000000000001'),
  120::smallint, 'device time zone offset stored (deviceTzOffsetMin)');
select tests.ok((select last_sync_at is not null and pending_events_reported = 0 from public.devices where id = tests.u('dev_home')),
  'device last_sync_at and pending count updated');
select tests.ok(exists (select 1 from public.audit_log where action = 'ingest.rejected' and details ? 'reasons'
                        and not details ? 'payload'), 'rejections audited as counts, without payload');
select tests.throws($$update public.result_events set payload = '{}'$$, '42501', 'result events are append-only');
select tests.throws($$delete from public.result_events$$, '42501', 'result events cannot be deleted outside the deletion workflow');
select tests.lives($$set local benaa.maintenance = 'on'; delete from public.result_events where event_id = '00000000-0000-4000-6000-000000000004'$$,
  'deletion workflow (service side) can remove events');
reset benaa.maintenance;

-- Consent withdrawn -> new events rejected.
insert into public.consent_records (center_id, child_id, guardian_user_id, consent_text_id, action, recorded_by)
values (tests.u('center_a'), tests.u('nour'), tests.u('guardian_one'), tests.u('consent_ar'), 'withdrawn', tests.u('guardian_one'));
select tests.login(tests.u('guardian_one'));
select tests.is(public.ingest_events(tests.u('dev_home'), jsonb_build_array(
    tests.ev('trial_result', tests.u('nour'), gen_random_uuid(), tests.u('asg_home'), 'home', '{"outcome":"correct"}')))
  ->'results'->0->>'reason', 'no_consent', 'after withdrawal new events are rejected');
rollback;

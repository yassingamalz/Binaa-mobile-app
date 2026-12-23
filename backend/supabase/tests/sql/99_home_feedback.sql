-- BK-136 · "How it went" (D82): ready answers of the parent, who may write and read them,
-- same-day change, and the export. FICTIONAL data of the seed.
begin;

create temp table days as select (now() at time zone 'UTC')::date as today;
grant select on days to authenticated, anon;

-- Guardian of the child: save, change, read.
select tests.login(tests.u('guardian_one'));
select tests.is(public.guardian_home_feedback(tests.u('nour'), tests.u('asg_home'), '{needed_help,liked,liked}', (select today from days)),
  'saved', 'guardian answers after a home activity');
select tests.is((select answers from public.home_feedback), '{liked,needed_help}'::text[], 'answers kept once each');
select tests.is(public.guardian_home_feedback(tests.u('nour'), tests.u('asg_home'), '{tired}', (select today from days)),
  'saved', 'changed on the same day');
select tests.is((select count(*) from public.home_feedback), 1::bigint, 'one row per activity and day');
select tests.is((select answers from public.home_feedback), '{tired}'::text[], 'with the new answer');
select tests.is(public.guardian_overview(tests.u('nour'), (select today from days), (select today from days))->'feedback'->0->'answers',
  '["tired"]'::jsonb, 'the parent area shows the own answers');
select tests.is(jsonb_array_length(public.guardian_overview(tests.u('nour'), (select today - 9 from days), (select today - 3 from days))->'feedback'),
  0, 'only of the period asked for');
select tests.ok(public.guardian_overview(tests.u('nour'), (select today from days), (select today from days)) ? 'releases',
  'the rest of the parent read is still there');

-- Refused values.
select tests.throws($$select public.guardian_home_feedback(tests.u('nour'), tests.u('asg_home'), '{free text}', (select today from days))$$,
  '23514', 'only the fixed answers');
select tests.throws($$select public.guardian_home_feedback(tests.u('nour'), tests.u('asg_home'), '{too_easy,too_difficult}', (select today from days))$$,
  '23514', 'too easy and too difficult exclude each other');
select tests.throws($$select public.guardian_home_feedback(tests.u('nour'), tests.u('asg_home'), '{liked}', (select today - 2 from days))$$,
  '22023', 'an older day cannot be changed');
select tests.throws($$select public.guardian_home_feedback(tests.u('nour'), tests.u('asg_home'), '{liked}', (select today + 2 from days))$$,
  '22023', 'nor a later one');
select tests.throws($$select public.guardian_home_feedback(tests.u('nour'), tests.u('asg_home'), '{liked}', null)$$, '22023', 'a day is needed');
select tests.throws($$select public.guardian_home_feedback(tests.u('nour'), tests.u('asg_center'), '{liked}', (select today from days))$$,
  '42501', 'not for a center-only assignment');
select tests.throws($$select public.guardian_home_feedback(tests.u('nour'), tests.u('asg_salma'), '{liked}', (select today from days))$$,
  '42501', 'not for an assignment of another child');
select tests.throws($$select public.guardian_home_feedback(tests.u('salma'), tests.u('asg_salma'), '{liked}', (select today from days))$$,
  '42501', 'not for an unlinked child');

-- No direct write.
select tests.throws($$insert into public.home_feedback (center_id, child_id, assignment_id, answers, for_date, reported_by, device_time)
  values (tests.u('center_a'), tests.u('nour'), tests.u('asg_home'), '{liked}', '2027-02-01', tests.u('guardian_one'), now())$$,
  '42501', 'no direct insert');
select tests.throws($$update public.home_feedback set answers = '{liked}'$$, '42501', 'no direct update');
select tests.throws($$delete from public.home_feedback$$, '42501', 'no direct delete');

-- Another family, other staff, anonymous.
select tests.login(tests.u('guardian_two'));
select tests.is(tests.rows('select * from public.home_feedback'), 0::bigint, 'another family reads nothing');
select tests.throws($$select public.guardian_home_feedback(tests.u('nour'), tests.u('asg_home'), '{liked}', (select today from days))$$,
  '42501', 'another family cannot answer');
select tests.login(tests.u('spec_one'));
select tests.is(tests.rows('select * from public.home_feedback'), 1::bigint, 'the assigned specialist reads the answers');
select tests.throws($$select public.guardian_home_feedback(tests.u('nour'), tests.u('asg_home'), '{liked}', (select today from days))$$,
  '42501', 'a specialist cannot answer for the parent');
select tests.throws($$update public.home_feedback set answers = '{liked}'$$, '42501', 'nor change the answers');
select tests.login(tests.u('spec_two'));
select tests.is(tests.rows('select * from public.home_feedback'), 0::bigint, 'a specialist without the case reads nothing');
select tests.login(tests.u('spec_b'));
select tests.is(tests.rows('select * from public.home_feedback'), 0::bigint, 'nor a specialist of another center');
select tests.login(tests.u('no_role'));
select tests.is(tests.rows('select * from public.home_feedback'), 0::bigint, 'nor an account without a role');
select tests.login_anon();
select tests.throws($$select * from public.home_feedback$$, '42501', 'anonymous reads nothing');
select tests.throws($$select public.guardian_home_feedback('00000000-0000-4000-b000-000000000001', '00000000-0000-4000-f000-000000000021', '{liked}', current_date)$$,
  '42501', 'anonymous cannot answer');

-- Admin: not directly (D32), but in the audited read and in the export.
select tests.logout();
select tests.login(tests.u('admin_a'));
select tests.is(tests.rows('select * from public.home_feedback'), 0::bigint, 'an admin has no direct read');
select tests.is(jsonb_array_length(public.admin_read_child_clinical(tests.u('nour'), 'case_review')->'homeFeedback'), 1,
  'in the audited clinical read');
select tests.is(jsonb_array_length(public.admin_export_child_data(tests.u('nour'))->'data'->'homeFeedback'), 1,
  'in the export of the child''s data');
select tests.ok(public.admin_export_child_data(tests.u('nour'))->'data' ? 'parentReports', 'the export keeps its other parts');
select tests.logout();

-- Never a measurement: the results do not change.
select tests.is((select count(*) from public.skill_summaries s where s.source = 'parent_report' and s.day = (select today from days)),
  0::bigint, 'the answers do not reach the skill summaries');

-- Taken back on the same day.
select tests.login(tests.u('guardian_one'));
select tests.is(public.guardian_home_feedback(tests.u('nour'), tests.u('asg_home'), '{}', (select today from days)), 'cleared',
  'all answers taken back');
select tests.is(tests.rows('select * from public.home_feedback'), 0::bigint, 'nothing is kept');

-- Without consent.
select tests.lives($$insert into public.consent_records (center_id, child_id, guardian_user_id, consent_text_id, action, recorded_by)
                     values (tests.u('center_a'), tests.u('nour'), tests.u('guardian_one'), tests.u('consent_ar'), 'withdrawn', tests.u('guardian_one'))$$,
  'consent withdrawn');
select tests.throws($$select public.guardian_home_feedback(tests.u('nour'), tests.u('asg_home'), '{liked}', (select today from days))$$,
  '42501', 'no answers without consent');
select tests.logout();
rollback;

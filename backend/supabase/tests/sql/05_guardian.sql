-- Guardian (docs/11 §12.3, §12.4): linked child only; D26 (no raw results, released items only),
-- D27 (playable versions), D33 (comfort settings only), consent, parent reports.
begin;
select tests.login(tests.u('guardian_one'));

select tests.is(tests.rows('select * from public.children'), 1::bigint, 'linked guardian sees only the linked child');
select tests.is((select id from public.children), tests.u('nour'), 'and it is the linked child');
select tests.is(tests.rows('select * from public.child_admin_notes'), 0::bigint, 'guardian cannot read admin notes');
select tests.is(tests.rows('select * from public.centers'), 1::bigint, 'guardian reads own center');
select tests.is(tests.rows('select * from public.center_settings'), 0::bigint, 'guardian cannot read center settings');

-- Gaps closed: profiles, memberships, links, consent records
select tests.is(tests.rows('select * from public.profiles order by id'), 3::bigint,
  'guardian reads own profile + the 2 specialists assigned to the child');
select tests.is(tests.rows($$select * from public.profiles where id = '00000000-0000-4000-a000-000000000003'$$), 0::bigint,
  'guardian cannot read an unassigned specialist');
select tests.is(tests.rows($$select * from public.profiles where id = '00000000-0000-4000-a000-000000000005'$$), 0::bigint,
  'guardian cannot read another family''s guardian');
select tests.is(tests.rows('select * from public.memberships'), 1::bigint, 'guardian reads own membership only');
select tests.is(tests.rows('select * from public.guardian_links'), 1::bigint, 'guardian reads own link only');
select tests.is(tests.rows('select * from public.case_assignments'), 2::bigint, 'guardian sees who is assigned to the child');
select tests.is(tests.rows('select * from public.consent_records'), 1::bigint, 'guardian reads own consent records');
select tests.is(tests.rows('select * from public.invitations'), 0::bigint, 'guardian cannot read invitations');

-- D26: no raw results, no clinical, no plans; releases only when not revoked.
select tests.is(tests.rows('select * from public.observations'), 0::bigint, 'guardian: no observations (D26)');
select tests.is(tests.rows('select * from public.result_events'), 0::bigint, 'guardian: no result events (D26)');
select tests.is(tests.rows('select * from public.trial_facts'), 0::bigint, 'guardian: no trial facts (D26)');
select tests.is(tests.rows('select * from public.play_sessions'), 0::bigint, 'guardian: no play sessions (D26)');
select tests.is(tests.rows('select * from public.skill_summaries'), 0::bigint, 'guardian: no skill summaries (D26)');
select tests.is(tests.rows('select * from public.plans'), 0::bigint, 'guardian: no plans');
select tests.is(tests.rows('select * from public.goals'), 0::bigint, 'guardian: no goals');
select tests.is(tests.rows('select * from public.staff_suggestions'), 0::bigint, 'guardian: no staff suggestions (D19)');
select tests.is(tests.rows('select * from public.assessment_records'), 0::bigint, 'guardian: no assessments');
select tests.is(tests.rows('select * from public.releases'), 1::bigint, 'guardian sees only the released, not revoked item (D26)');
select tests.is((select id from public.releases), tests.u('rel_visible'), 'and it is the visible release');
select tests.is(tests.rows('select * from public.assignments'), 1::bigint, 'guardian sees home/both assignments only');
select tests.is((select id from public.assignments), tests.u('asg_home'), 'center-only assignment is hidden');

-- D33
select tests.is(tests.affected($$update public.child_comfort_settings set low_stimulation = true
                                where child_id = '00000000-0000-4000-b000-000000000001'$$), 1::bigint,
  'guardian changes comfort settings (D33)');
select tests.is(tests.affected($$update public.child_accommodations set tap_to_place = true
                                where child_id = '00000000-0000-4000-b000-000000000001'$$), 0::bigint,
  'guardian cannot change accommodations (D33)');
select tests.is(tests.rows('select * from public.child_accommodations'), 1::bigint, 'guardian reads accommodations (read-only)');
select tests.is(tests.rows('select * from public.free_practice_settings'), 0::bigint, 'guardian cannot read free practice settings');
select tests.is(tests.affected($$update public.free_practice_settings set enabled = true$$), 0::bigint,
  'guardian cannot switch free practice on (D27)');
select tests.is(tests.affected($$update public.child_comfort_settings set sound_on = false
                                where child_id = '00000000-0000-4000-b000-000000000002'$$), 0::bigint,
  'guardian cannot change another child''s comfort settings');
select tests.throws($$update public.child_comfort_settings set child_id = '00000000-0000-4000-b000-000000000002'
                     where child_id = '00000000-0000-4000-b000-000000000001'$$, '42501', 'child_id of settings cannot change');

-- D27 / D48: activity versions
select tests.is(tests.rows('select * from public.activity_versions'), 1::bigint, 'guardian sees only the assigned published version');
select tests.is(tests.rows('select * from public.activity_version_locales'), 2::bigint, 'locale rows follow version visibility');
select tests.logout();
update public.free_practice_settings set enabled = true, allowed_domains = '{LAN}' where child_id = tests.u('nour');
select tests.login(tests.u('guardian_one'));
select tests.is(tests.rows($$select * from public.activity_versions where activity_id = 'ACT-LAN-0001'$$), 1::bigint,
  'free practice on for LAN: the published LAN activity becomes visible (D27)');
select tests.is(tests.rows($$select * from public.activity_versions where activity_id = 'ACT-MEM-0001' and version = 2$$), 0::bigint,
  'unpublished version stays hidden (D48)');

-- Parent reports (FR-AS-09)
select tests.lives($$insert into public.parent_reports (id, center_id, child_id, assignment_id, outcome, reported_for_date, reported_by, device_time)
                     values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-c000-00000000000a',
                             '00000000-0000-4000-b000-000000000001', '00000000-0000-4000-f000-000000000021',
                             'done', '2027-02-01', '00000000-0000-4000-a000-000000000004', now())$$,
  'guardian reports a home assignment as done');
select tests.lives($$insert into public.parent_reports (id, center_id, child_id, assignment_id, outcome, reported_for_date, reported_by, device_time)
                     values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-c000-00000000000a',
                             '00000000-0000-4000-b000-000000000001', '00000000-0000-4000-f000-000000000021',
                             'done', '2027-02-01', '00000000-0000-4000-a000-000000000004', now())
                     on conflict (id) do nothing$$,
  'resending the same report is idempotent (client UUID)');
select tests.throws($$insert into public.parent_reports (id, center_id, child_id, assignment_id, outcome, reported_for_date, reported_by, device_time)
                     values (gen_random_uuid(), '00000000-0000-4000-c000-00000000000a',
                             '00000000-0000-4000-b000-000000000001', '00000000-0000-4000-f000-000000000022',
                             'done', '2027-02-01', '00000000-0000-4000-a000-000000000004', now())$$,
  '42501', 'guardian cannot report on a center-only assignment');
select tests.throws($$insert into public.parent_reports (id, center_id, child_id, assignment_id, outcome, reported_for_date, reported_by, device_time)
                     values (gen_random_uuid(), '00000000-0000-4000-c000-00000000000a',
                             '00000000-0000-4000-b000-000000000002', '00000000-0000-4000-f000-000000000023',
                             'done', '2027-02-01', '00000000-0000-4000-a000-000000000004', now())$$,
  '42501', 'guardian cannot report for an unlinked child');
select tests.is(tests.rows('select * from public.parent_reports'), 1::bigint, 'guardian reads own reports');

-- Not allowed
select tests.throws($$select public.admin_read_child_clinical('00000000-0000-4000-b000-000000000001', 'case_review')$$,
  '42501', 'guardian cannot call admin_read_child_clinical');
select tests.throws($$select public.set_staff_pin('4826')$$, '42501', 'guardian cannot set a specialist PIN');
select tests.throws($$select public.guardian_completion('00000000-0000-4000-b000-000000000002', '2027-01-01', '2027-12-31')$$,
  '42501', 'guardian_completion refuses an unlinked child');
select tests.is(tests.rows($$select * from public.guardian_completion('00000000-0000-4000-b000-000000000001', '2027-01-01', '2027-12-31')$$),
  0::bigint, 'guardian_completion works for the linked child (no sessions yet)');
select tests.throws($$insert into public.observations (center_id, child_id, context, observed_on, body, author_id)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', 'home',
                             '2027-02-01', 'Fictional', '00000000-0000-4000-a000-000000000004')$$,
  '42501', 'guardian cannot write observations');
select tests.throws($$insert into public.audit_log (actor_kind, action) values ('user','fake')$$, '42501', 'guardian cannot write audit rows');

-- Consent: give and withdraw (append-only)
select tests.lives($$insert into public.consent_records (center_id, child_id, guardian_user_id, consent_text_id, action, recorded_by)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001',
                             '00000000-0000-4000-a000-000000000004', '00000000-0000-4000-d000-000000000001',
                             'withdrawn', '00000000-0000-4000-a000-000000000004')$$, 'guardian withdraws consent');
select tests.throws($$insert into public.consent_records (center_id, child_id, guardian_user_id, consent_text_id, action, recorded_by)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000002',
                             '00000000-0000-4000-a000-000000000004', '00000000-0000-4000-d000-000000000001',
                             'given', '00000000-0000-4000-a000-000000000004')$$, '42501', 'guardian cannot consent for an unlinked child');
select tests.throws($$update public.consent_records set action = 'given'$$, '42501', 'consent records cannot be updated');

-- Unlinked guardian (Guardian Two) sees nothing of Nour
select tests.logout();
select tests.login(tests.u('guardian_two'));
select tests.is(tests.rows($$select * from public.children where id = '00000000-0000-4000-b000-000000000001'$$), 0::bigint,
  'unlinked guardian cannot see the child');
select tests.is(tests.rows($$select * from public.releases$$), 0::bigint, 'unlinked guardian sees no releases');
select tests.is(tests.rows($$select * from public.child_comfort_settings where child_id = '00000000-0000-4000-b000-000000000001'$$), 0::bigint,
  'unlinked guardian sees no comfort settings of the child');
select tests.throws($$select public.guardian_completion('00000000-0000-4000-b000-000000000001', '2027-01-01', '2027-12-31')$$,
  '42501', 'unlinked guardian cannot read completion');
rollback;

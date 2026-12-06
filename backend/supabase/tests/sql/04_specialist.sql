-- Specialist (docs/11 §12.3): only assigned children (FR-CP-03); D33 settings, D27 switch,
-- D48 published-only assignment, assignment history, releases (D26), plan versions.
begin;

-- Not assigned: Specialist Two sees nothing.
select tests.login(tests.u('spec_two'));
select tests.is(tests.rows('select * from public.children'), 0::bigint, 'unassigned specialist sees no children');
select tests.is(tests.rows('select * from public.observations'), 0::bigint, 'unassigned specialist sees no observations');
select tests.is(tests.rows('select * from public.result_events'), 0::bigint, 'unassigned specialist sees no results');
select tests.is(tests.rows('select * from public.assignments'), 0::bigint, 'unassigned specialist sees no assignments');
select tests.throws($$insert into public.observations (center_id, child_id, context, observed_on, body, author_id)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', 'center_session',
                             '2027-02-01', 'Fictional', '00000000-0000-4000-a000-000000000003')$$,
  '42501', 'unassigned specialist cannot add an observation');
select tests.is(tests.affected($$update public.child_comfort_settings set sound_on = false
                                where child_id = '00000000-0000-4000-b000-000000000001'$$), 0::bigint,
  'unassigned specialist cannot change comfort settings');
select tests.throws($$select public.save_plan_change('00000000-0000-4000-f000-000000000001', 1, 'x')$$, '42501',
  'unassigned specialist cannot version the plan');
select tests.is(tests.rows($$select * from public.profiles where id = '00000000-0000-4000-a000-000000000004'$$), 0::bigint,
  'unassigned specialist cannot read guardian profiles');

-- Assigned: Specialist One (Nour, Salma).
select tests.logout();
select tests.login(tests.u('spec_one'));
select tests.is(tests.rows('select * from public.children'), 2::bigint, 'assigned specialist sees own 2 children');
select tests.is(tests.rows($$select * from public.children where center_id = '00000000-0000-4000-c000-00000000000b'$$), 0::bigint,
  'specialist sees no child of another center');
select tests.is(tests.rows('select * from public.observations'), 2::bigint, 'specialist reads observations of own child');
select tests.is(tests.rows('select * from public.staff_suggestions'), 1::bigint, 'specialist reads staff suggestions');
select tests.is(tests.rows('select * from public.child_admin_notes'), 0::bigint, 'specialist cannot read admin notes');
select tests.is(tests.rows('select * from public.audit_log'), 0::bigint, 'specialist cannot read audit_log');
select tests.is(tests.rows($$select * from public.profiles where id = '00000000-0000-4000-a000-000000000004'$$), 1::bigint,
  'specialist reads the guardian of an assigned child (name only)');
select tests.lives($$insert into public.observations (center_id, child_id, context, observed_on, body, author_id)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', 'center_session',
                             '2027-02-01', 'Fictional new observation', '00000000-0000-4000-a000-000000000002')$$,
  'specialist adds an observation for own child');
select tests.throws($$insert into public.observations (center_id, child_id, context, observed_on, body, author_id)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', 'center_session',
                             '2027-02-01', 'Fictional', '00000000-0000-4000-a000-000000000009')$$,
  '42501', 'specialist cannot write an observation in another author''s name');
select tests.throws($$insert into public.observations (center_id, child_id, context, observed_on, body, author_id)
                     values ('00000000-0000-4000-c000-00000000000b', '00000000-0000-4000-b000-000000000003', 'center_session',
                             '2027-02-01', 'Fictional', '00000000-0000-4000-a000-000000000002')$$,
  '42501', 'specialist cannot write for a center B child');
select tests.throws($$delete from public.observations$$, '42501', 'specialist cannot delete observations');
select tests.throws($$insert into public.result_events (event_id) values (gen_random_uuid())$$, '42501',
  'specialist cannot insert result events directly (ingest only)');

-- D33 / D27
select tests.is(tests.affected($$update public.child_accommodations set tap_to_place = true
                                where child_id = '00000000-0000-4000-b000-000000000001'$$), 1::bigint,
  'specialist updates accommodations (D33)');
select tests.is((select row_version from public.child_accommodations where child_id = tests.u('nour')), 2,
  'row_version increments on update');
select tests.is((select updated_by from public.child_accommodations where child_id = tests.u('nour')), tests.u('spec_one'),
  'updated_by is set from the session');
select tests.is(tests.affected($$update public.free_practice_settings set enabled = true, allowed_domains = '{LAN}'
                                where child_id = '00000000-0000-4000-b000-000000000001'$$), 1::bigint,
  'specialist switches free practice on (D27)');

-- D48: only published versions are assignable.
select tests.lives($$insert into public.assignments (id, center_id, child_id, plan_id, goal_id, activity_id, activity_version, place, created_by)
                     values ('00000000-0000-4000-f000-0000000000a1', '00000000-0000-4000-c000-00000000000a',
                             '00000000-0000-4000-b000-000000000001', '00000000-0000-4000-f000-000000000001',
                             '00000000-0000-4000-f000-000000000011', 'ACT-MEM-0001', 1, 'both',
                             '00000000-0000-4000-a000-000000000002')$$, 'published version can be assigned (D48)');
select tests.throws($$insert into public.assignments (center_id, child_id, plan_id, goal_id, activity_id, activity_version, place, created_by)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001',
                             '00000000-0000-4000-f000-000000000001', '00000000-0000-4000-f000-000000000011',
                             'ACT-MEM-0001', 2, 'both', '00000000-0000-4000-a000-000000000002')$$,
  '23514', 'approved but unpublished version cannot be assigned (D48)');
select tests.throws($$insert into public.assignments (center_id, child_id, plan_id, goal_id, activity_id, activity_version, place, created_by)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001',
                             '00000000-0000-4000-f000-000000000001', '00000000-0000-4000-f000-000000000011',
                             'ACT-MEM-0002', 1, 'both', '00000000-0000-4000-a000-000000000002')$$,
  '23514', 'in-review version cannot be assigned (D48)');
select tests.throws($$update public.assignments set activity_version = 2 where id = '00000000-0000-4000-f000-0000000000a1'$$,
  '23514', 'an assignment cannot be moved to an unpublished version (D48)');
select tests.throws($$insert into public.assignments (center_id, child_id, plan_id, skill_id, activity_id, activity_version, place, created_by)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001',
                             '00000000-0000-4000-f000-000000000002', 'COG.MEM', 'ACT-MEM-0001', 1, 'both',
                             '00000000-0000-4000-a000-000000000002')$$,
  '23514', 'assignment cannot use the plan of another child');

-- Assignment history (docs/11 §9.3, FR-AS-07)
select tests.is(tests.rows($$select * from public.assignment_history where assignment_id = '00000000-0000-4000-f000-0000000000a1'
                            and change = 'created' and changed_by = '00000000-0000-4000-a000-000000000002'$$), 1::bigint,
  'history row "created" with the specialist as actor');
select tests.lives($$update public.assignments set status = 'paused' where id = '00000000-0000-4000-f000-0000000000a1'$$, 'pause assignment');
select tests.lives($$update public.assignments set difficulty_locked = true where id = '00000000-0000-4000-f000-0000000000a1'$$, 'lock difficulty');
select tests.is((select array_agg(change order by id) from public.assignment_history
                 where assignment_id = '00000000-0000-4000-f000-0000000000a1'),
  array['created','paused','difficulty_locked'], 'history records created, paused, difficulty_locked');
select tests.is((select locked_by from public.assignments where id = '00000000-0000-4000-f000-0000000000a1'), tests.u('spec_one'),
  'locked_by set from the session');
select tests.throws('update public.assignment_history set change = change', '42501', 'assignment history is append-only');
select tests.logout();
select tests.is(tests.rows($$select * from public.audit_log where action = 'assignment.paused'
                            and target_id = '00000000-0000-4000-f000-0000000000a1'$$), 1::bigint, 'assignment change is audited');
select tests.login(tests.u('spec_one'));

-- Releases (D26)
select tests.lives($$insert into public.releases (center_id, child_id, kind, observation_id, content, released_by)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', 'observation',
                             '00000000-0000-4000-f000-000000000032', '{"en":"Fictional"}', '00000000-0000-4000-a000-000000000002')$$,
  'specialist releases a releasable observation');
select tests.throws($$insert into public.releases (center_id, child_id, kind, observation_id, content, released_by)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', 'observation',
                             '00000000-0000-4000-f000-000000000031', '{"en":"Fictional"}', '00000000-0000-4000-a000-000000000002')$$,
  '23514', 'a private observation cannot be released (FR-CP-08)');
select tests.throws($$update public.releases set content = '{"en":"changed"}' where id = '00000000-0000-4000-f000-000000000041'$$,
  '42501', 'a release snapshot is frozen');
select tests.is(tests.affected($$update public.releases set revoked_at = now() where id = '00000000-0000-4000-f000-000000000041'$$), 1::bigint,
  'specialist revokes a release');

-- Plan versions (FR-PL-04, FR-PL-07)
select tests.is(public.save_plan_change(tests.u('plan_nour'), 1, 'Fictional first version'), 1, 'save_plan_change creates version 1');
select tests.is(tests.rows($$select * from public.plan_versions where plan_id = '00000000-0000-4000-f000-000000000001'
                            and jsonb_array_length(snapshot->'assignments') = 3$$), 1::bigint, 'snapshot holds the assignments');
select tests.throws($$select public.save_plan_change('00000000-0000-4000-f000-000000000001', 1, 'stale')$$, '40001',
  'stale row_version is a conflict');
select tests.throws($$insert into public.plan_versions (center_id, plan_id, child_id, version_no, snapshot, author_id)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-f000-000000000001',
                             '00000000-0000-4000-b000-000000000001', 9, '{}', '00000000-0000-4000-a000-000000000002')$$,
  '42501', 'plan versions are written only by save_plan_change');

-- Devices: center tablet visible to center specialists
select tests.is(tests.rows($$select * from public.devices where kind = 'center_tablet'$$), 1::bigint, 'specialist sees center tablets');
rollback;

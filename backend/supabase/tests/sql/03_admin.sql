-- Admin (docs/11 §12.3): center-scoped management; clinical data only through the
-- audited function (D32) with a purpose from the list (D41); tenant isolation (NFR-SEC-03/04).
begin;
select tests.login(tests.u('admin_a'));

select tests.is(tests.rows('select * from public.children'), 2::bigint, 'admin A sees the 2 children of center A');
select tests.is(tests.rows($$select * from public.children where id = '00000000-0000-4000-b000-000000000003'$$), 0::bigint,
  'admin A does not see the child of center B');
select tests.is(tests.rows('select * from public.child_admin_notes'), 1::bigint, 'admin reads admin notes');
select tests.is(tests.rows('select * from public.guardian_links'), 2::bigint, 'admin reads guardian links of center A');
select tests.is(tests.rows('select * from public.child_comfort_settings'), 2::bigint, 'admin reads comfort settings');
select tests.is(tests.rows('select * from public.child_accommodations'), 2::bigint, 'admin reads accommodations (docs/11 Q6)');
select tests.is(tests.rows('select * from public.profiles'), 6::bigint, 'admin reads profiles of the 6 center A members only');

-- D32: no direct read of clinical, plan or result tables.
select tests.is(tests.rows('select * from public.observations'), 0::bigint, 'admin: no direct observations (D32)');
select tests.is(tests.rows('select * from public.assessment_records'), 0::bigint, 'admin: no direct assessments (D32)');
select tests.is(tests.rows('select * from public.developmental_profile_entries'), 0::bigint, 'admin: no direct profile entries (D32)');
select tests.is(tests.rows('select * from public.staff_suggestions'), 0::bigint, 'admin: no direct staff suggestions (D32)');
select tests.is(tests.rows('select * from public.plans'), 0::bigint, 'admin: no direct plans (D32)');
select tests.is(tests.rows('select * from public.assignments'), 0::bigint, 'admin: no direct assignments (D32)');
select tests.is(tests.rows('select * from public.result_events'), 0::bigint, 'admin: no direct result events (D32)');

-- D32 + D41: audited function with purpose from the list.
select tests.is(jsonb_array_length(public.admin_read_child_clinical(tests.u('nour'), 'case_review')->'observations'), 2,
  'admin_read_child_clinical returns the observations');
select tests.is(jsonb_array_length(public.admin_read_child_clinical(tests.u('nour'), 'case_review')->'assignments'), 2,
  'admin_read_child_clinical returns the assignments');
select tests.is(tests.rows($$select * from public.audit_log where action = 'clinical.read'
                            and child_id = '00000000-0000-4000-b000-000000000001' and purpose = 'case_review'
                            and actor_id = '00000000-0000-4000-a000-000000000001'$$), 2::bigint,
  'each clinical read writes one clinical.read audit row with actor and purpose');
select tests.throws($$select public.admin_read_child_clinical('00000000-0000-4000-b000-000000000001', 'curiosity')$$,
  '22023', 'purpose outside the list is refused (D41)');
select tests.throws($$select public.admin_read_child_clinical('00000000-0000-4000-b000-000000000001', '')$$,
  '22023', 'empty purpose is refused');
select tests.throws($$select public.admin_read_child_clinical('00000000-0000-4000-b000-000000000001', 'other')$$,
  '22023', '"other" without a note is refused (D41)');
select tests.throws($$select public.admin_read_child_clinical('00000000-0000-4000-b000-000000000001', 'other', '   ')$$,
  '22023', '"other" with a blank note is refused');
select tests.lives($$select public.admin_read_child_clinical('00000000-0000-4000-b000-000000000001', 'other', 'Fictional audit sample')$$,
  '"other" with a note is accepted');
select tests.is((select details->>'purposeNote' from public.audit_log where purpose = 'other' order by id desc limit 1),
  'Fictional audit sample', 'the "other" note is saved in the audit log (D41)');
select tests.throws($$select public.admin_read_child_clinical('00000000-0000-4000-b000-000000000003', 'case_review')$$,
  '42501', 'admin A cannot read clinical data of a center B child');

-- Audit log: own center only, append-only.
select tests.is(tests.rows($$select * from public.audit_log where center_id <> '00000000-0000-4000-c000-00000000000a'$$), 0::bigint,
  'admin reads audit rows of own center only');
select tests.throws('update public.audit_log set action = action', '42501', 'admin cannot update audit_log');
select tests.throws('delete from public.audit_log', '42501', 'admin cannot delete audit_log');
select tests.throws($$insert into public.audit_log (actor_kind, action) values ('user','fake')$$, '42501', 'admin cannot forge audit rows');

-- Management of center A
select tests.lives($$insert into public.children (id, center_id, display_name, created_by)
                     values ('00000000-0000-4000-b000-0000000000aa', '00000000-0000-4000-c000-00000000000a',
                             'Fictional Child New', '00000000-0000-4000-a000-000000000001')$$, 'admin creates a child in own center');
select tests.is(tests.rows($$select * from public.free_practice_settings
                            where child_id = '00000000-0000-4000-b000-0000000000aa' and not enabled$$), 1::bigint,
  'new child gets free practice settings, off by default (D27)');
select tests.is(tests.rows($$select * from public.child_comfort_settings where child_id = '00000000-0000-4000-b000-0000000000aa'$$), 1::bigint,
  'new child gets comfort settings');
select tests.throws($$insert into public.children (center_id, display_name, created_by)
                     values ('00000000-0000-4000-c000-00000000000b', 'Fictional X', '00000000-0000-4000-a000-000000000001')$$,
  '42501', 'admin A cannot create a child in center B');
select tests.lives($$insert into public.case_assignments (center_id, child_id, specialist_user_id, assigned_by)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-0000000000aa',
                             '00000000-0000-4000-a000-000000000003', '00000000-0000-4000-a000-000000000001')$$,
  'admin assigns a specialist');
select tests.throws($$insert into public.guardian_links (center_id, child_id, guardian_user_id, linked_by)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000003',
                             '00000000-0000-4000-a000-000000000004', '00000000-0000-4000-a000-000000000001')$$,
  '23503', 'composite FK blocks linking a center B child under center A');
select tests.is(tests.affected($$update public.children set content_locale = 'en'
                                where id = '00000000-0000-4000-b000-000000000003'$$), 0::bigint,
  'admin A cannot update a center B child');
select tests.throws($$update public.children set center_id = '00000000-0000-4000-c000-00000000000b'
                     where id = '00000000-0000-4000-b000-000000000001'$$, '42501', 'a child cannot move to another center');
select tests.throws('select * from private.staff_pins', '42501', 'admin cannot read PIN hashes (D42)');
select tests.throws($$select public.review_activity('ACT-MEM-0002', 1, 'approved')$$, '42501',
  'admin alone cannot approve clinical content (docs/18 §3)');
select tests.throws($$select public.guardian_completion('00000000-0000-4000-b000-000000000001', '2027-01-01', '2027-12-31')$$,
  '42501', 'admin does not use guardian_completion');
select tests.lives($$select public.log_profile_access('00000000-0000-4000-b000-000000000001')$$, 'admin logs profile access');

-- Admin of center B sees nothing of center A.
select tests.logout();
select tests.login(tests.u('admin_b'));
select tests.is(tests.rows('select * from public.children'), 1::bigint, 'admin B sees only the center B child');
select tests.is(tests.rows($$select * from public.audit_log where center_id = '00000000-0000-4000-c000-00000000000a'$$), 0::bigint,
  'admin B sees no center A audit rows');
select tests.is(tests.rows($$select * from public.memberships where center_id = '00000000-0000-4000-c000-00000000000a'$$), 0::bigint,
  'admin B sees no center A memberships');
rollback;

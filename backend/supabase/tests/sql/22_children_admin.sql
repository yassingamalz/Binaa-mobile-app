-- BK-047 / BK-048 · Center settings (FR-AD-05, D16), child deactivation and deletion
-- request (FR-CP-11, NFR-PRIV-07 MVP part, [Assumption – pending D7]), consent overview
-- (FR-AD-03), profile access logging (D32, docs/11 §18). Everything audited (NFR-SEC-09).
begin;
select tests.login(tests.u('admin_a'));

-- Center settings: admin changes defaults, the change is audited, new children inherit them.
select tests.is(tests.affected($$update public.center_settings set default_numeral_style = 'eastern_arabic',
                                 default_ui_locale = 'en' where center_id = '00000000-0000-4000-c000-00000000000a'$$),
  1::bigint, 'admin updates the center defaults');
select tests.ok(exists (select 1 from public.audit_log where action = 'center.settings_changed'
                        and center_id = tests.u('center_a') and actor_id = tests.u('admin_a')
                        and details->'fields' ? 'default_numeral_style'), 'center settings change audited with field names');
select tests.is(tests.affected($$update public.centers set name = 'Fictional Center A (renamed)'
                                 where id = '00000000-0000-4000-c000-00000000000a'$$), 1::bigint, 'admin renames the center');
select tests.ok(exists (select 1 from public.audit_log where action = 'center.changed'
                        and center_id = tests.u('center_a') and details->'fields' ? 'name'), 'center rename audited');
select tests.lives($$insert into public.children (id, center_id, display_name, created_by)
                     values ('00000000-0000-4000-b000-0000000000bb', '00000000-0000-4000-c000-00000000000a',
                             'Fictional Child Dashboard', '00000000-0000-4000-a000-000000000001')$$,
  'admin creates a child with the minimal fields only (FR-CP-01)');
select tests.is((select numeral_style from public.child_accommodations
                 where child_id = '00000000-0000-4000-b000-0000000000bb'), 'eastern_arabic',
  'the new child inherits the default numeral style (FR-AD-05, D16)');

-- admin_create_child: a numeral style other than the default, set by the admin (FR-CP-01).
select set_config('tests.new_child', public.admin_create_child(tests.u('center_a'), 'Fictional Child Western',
                                                                2021, 5, 'ar', 'western')::text, true);
select tests.is((select a.numeral_style from public.child_accommodations a
                 where a.child_id = current_setting('tests.new_child')::uuid), 'western',
  'admin_create_child sets the chosen numeral style');
select tests.throws($$select public.admin_create_child('00000000-0000-4000-c000-00000000000a', '   ')$$, '22023',
  'a child needs a display name');
select tests.throws($$select public.admin_create_child('00000000-0000-4000-c000-00000000000b', 'Fictional X')$$, '42501',
  'admin A cannot create a child in center B through the RPC');
select tests.ok(public.log_staff_sign_in(tests.u('center_a')), 'staff sign-in logged for the admin');
select tests.ok(exists (select 1 from public.audit_log where action = 'auth.staff_signed_in'
                        and actor_id = tests.u('admin_a')), 'auth.staff_signed_in audited (NFR-SEC-09)');

-- Consent overview: Nour has consent from Guardian One, Salma has none.
select tests.is((select o->>'action' from jsonb_array_elements(public.admin_consent_overview(tests.u('center_a'))) o
                 where o->>'childId' = tests.u('nour')::text), 'given', 'consent given for Nour');
select tests.is((select o->>'version' from jsonb_array_elements(public.admin_consent_overview(tests.u('center_a'))) o
                 where o->>'childId' = tests.u('nour')::text), '2027-01-placeholder', 'consent row carries the text version');
select tests.ok((select o->'action' = 'null'::jsonb from jsonb_array_elements(public.admin_consent_overview(tests.u('center_a'))) o
                 where o->>'childId' = tests.u('salma')::text), 'Salma has no consent record (flagged in W09)');
select tests.throws($$select public.admin_consent_overview('00000000-0000-4000-c000-00000000000b')$$, '42501',
  'admin A cannot read the consent overview of center B');

-- Deactivation and reactivation (FR-CP-11).
select tests.is(tests.affected($$update public.children set status = 'deactivated', deactivated_at = now()
                                 where id = '00000000-0000-4000-b000-000000000002'$$), 1::bigint, 'admin deactivates Salma');
select tests.ok(exists (select 1 from public.audit_log where action = 'child.deactivated' and child_id = tests.u('salma')),
  'child.deactivated audited');
select tests.logout();
select tests.login(tests.u('spec_one'));
select tests.ok(not private.child_active(tests.u('salma')), 'a deactivated child is not active for devices');
select tests.logout();
select tests.login(tests.u('admin_a'));
select tests.is(tests.affected($$update public.children set status = 'active', deactivated_at = null
                                 where id = '00000000-0000-4000-b000-000000000002'$$), 1::bigint, 'admin reactivates Salma');

-- Deletion on request, MVP part [Assumption – pending D7].
select tests.ok(public.request_child_deletion(tests.u('salma'), 'all_child_data', 'guardian_request') is not null,
  'admin records a deletion request');
select tests.is((select status from public.children where id = tests.u('salma')), 'deletion_pending',
  'the child is taken off devices at once (deletion_pending)');
select tests.ok(exists (select 1 from public.audit_log where action = 'deletion.requested' and child_id = tests.u('salma')),
  'deletion.requested audited');
select tests.throws($$select public.request_child_deletion('00000000-0000-4000-b000-000000000001', 'everything')$$,
  '22023', 'unknown scope refused');
select tests.throws($$select public.request_child_deletion('00000000-0000-4000-b000-000000000001', 'all_child_data', 'Free text reason')$$,
  '22023', 'the reason is a code, never free text');
select tests.throws($$select public.request_child_deletion('00000000-0000-4000-b000-000000000003')$$,
  '42501', 'admin A cannot request deletion of a center B child');
select tests.logout();

-- Specialists: no center settings, no deletion, profile access only for assigned children.
select tests.login(tests.u('spec_one'));
select tests.is(tests.affected($$update public.center_settings set default_ui_locale = 'ar'$$), 0::bigint,
  'a specialist cannot change center settings');
select tests.throws($$select public.request_child_deletion('00000000-0000-4000-b000-000000000001')$$, '42501',
  'a specialist cannot request deletion');
select tests.throws($$select public.admin_consent_overview('00000000-0000-4000-c000-00000000000a')$$, '42501',
  'a specialist cannot read the consent overview');
select tests.throws($$select public.admin_create_child('00000000-0000-4000-c000-00000000000a', 'Fictional Y')$$, '42501',
  'a specialist cannot create a child');
select tests.logout();
select tests.login(tests.u('guardian_one'));
select tests.ok(not public.log_staff_sign_in(tests.u('center_a')), 'a guardian sign-in is not a staff sign-in');
select tests.logout();
select tests.login(tests.u('spec_one'));
select tests.lives($$select public.log_profile_access('00000000-0000-4000-b000-000000000001')$$,
  'assigned specialist logs opening W03');
select tests.logout();
select tests.ok(exists (select 1 from public.audit_log where action = 'profile.opened' and child_id = tests.u('nour')
                        and actor_id = tests.u('spec_one') and client = 'dashboard'), 'profile.opened audited');
select tests.login(tests.u('spec_two'));
select tests.throws($$select public.log_profile_access('00000000-0000-4000-b000-000000000001')$$, '42501',
  'an unassigned specialist cannot open the profile (FR-CP-03)');
select tests.is(tests.rows('select * from public.children'), 0::bigint, 'an unassigned specialist lists no children (W02)');
select tests.logout();

-- D19: a child with an empty profile and no assessment opens, and can be assigned later.
select tests.login(tests.u('admin_a'));
select tests.lives($$insert into public.case_assignments (center_id, child_id, specialist_user_id, assigned_by)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-0000000000bb',
                             '00000000-0000-4000-a000-000000000003', '00000000-0000-4000-a000-000000000001')$$,
  'a child with an empty profile can be assigned (D19)');
select tests.is(jsonb_array_length(public.admin_read_child_clinical('00000000-0000-4000-b000-0000000000bb', 'case_review')->'profile'),
  0, 'admin opens the empty profile through the audited path (D32, D41)');
select tests.logout();
select tests.login(tests.u('spec_two'));
select tests.lives($$select public.log_profile_access('00000000-0000-4000-b000-0000000000bb')$$,
  'the newly assigned specialist opens the empty profile');
select tests.is(tests.rows($$select * from public.developmental_profile_entries
                             where child_id = '00000000-0000-4000-b000-0000000000bb'$$), 0::bigint, 'the profile is empty');
select tests.logout();
rollback;

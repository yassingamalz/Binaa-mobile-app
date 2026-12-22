-- BK-088 · Admin usage report (FR-RP-04) and audit log viewer (FR-AD-06).
begin;

------------------------------------------------------------------------------
-- Usage report
------------------------------------------------------------------------------
select tests.login(tests.u('admin_a'));
select tests.is((public.admin_usage_report(tests.u('center_a'), current_date - 30, current_date)
                 ->'children'->>'active')::int, 2, 'center A has two active children (Nour, Salma)');
select tests.is((public.admin_usage_report(tests.u('center_a'), current_date - 30, current_date)
                 ->'children'->>'withActivePlan')::int, 2, 'both have an active plan');
select tests.is((public.admin_usage_report(tests.u('center_a'), current_date - 30, current_date)
                 ->'assignments'->>'activeHome')::int, 2, 'home or both: Nour home + Salma both');
select tests.is((public.admin_usage_report(tests.u('center_a'), current_date - 30, current_date)
                 ->'devices'->>'active')::int, 3, 'three devices registered, none revoked');
select tests.is((public.admin_usage_report(tests.u('center_a'), current_date - 30, current_date)
                 ->'devices'->>'notSynced')::int, 3, 'devices that never synced count as not synced');
select tests.is((public.admin_usage_report(tests.u('center_a'), current_date - 30, current_date)
                 ->'staff'->>'specialists')::int, 3, 'three active specialists in center A');
select tests.ok(public.admin_usage_report(tests.u('center_a'), current_date - 30, current_date)::text
                  !~ '(COG|ATT|LNG)\.|accuracy|independent|observation',
  'the usage report holds no per-skill result or clinical data (FR-RP-04)');
select tests.throws($$select public.admin_usage_report('00000000-0000-4000-c000-00000000000a', current_date, current_date - 1)$$,
  '22023', 'a period that ends before it starts is refused');
select tests.throws($$select public.admin_usage_report('00000000-0000-4000-c000-00000000000b', current_date - 7, current_date)$$,
  '42501', 'admin A cannot read the report of center B');

select tests.login(tests.u('spec_one'));
select tests.throws($$select public.admin_usage_report('00000000-0000-4000-c000-00000000000a', current_date - 7, current_date)$$,
  '42501', 'a specialist cannot read the usage report');
select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.admin_usage_report('00000000-0000-4000-c000-00000000000a', current_date - 7, current_date)$$,
  '42501', 'a guardian cannot read the usage report');

------------------------------------------------------------------------------
-- Audit log viewer
------------------------------------------------------------------------------
-- Rows written as the owner, so the test does not depend on earlier triggers.
select tests.logout();
insert into public.audit_log (center_id, actor_id, actor_roles, actor_kind, action, target_table, target_id, child_id, client)
values (tests.u('center_a'), tests.u('spec_one'), '{specialist}', 'user', 'profile.opened', 'children',
        tests.u('nour')::text, tests.u('nour'), 'dashboard'),
       (tests.u('center_b'), tests.u('admin_b'), '{admin}', 'user', 'profile.opened', 'children',
        tests.u('omar')::text, tests.u('omar'), 'dashboard');
insert into public.audit_log (center_id, actor_id, actor_roles, actor_kind, action, target_table, target_id, child_id,
                              purpose, client)
values (tests.u('center_a'), tests.u('admin_a'), '{admin}', 'user', 'clinical.read', 'children',
        tests.u('nour')::text, tests.u('nour'), 'case_review', 'dashboard');

select tests.login(tests.u('admin_a'));
select tests.ok(jsonb_array_length(public.admin_audit_log(tests.u('center_a'))) >= 2,
  'admin A reads the audit log of center A');
select tests.ok(not exists (select 1 from jsonb_array_elements(public.admin_audit_log(tests.u('center_a'), p_limit => 200)) e
                            where e->>'childId' = tests.u('omar')::text),
  'rows of center B never show in center A');
select tests.is((select e->>'action' from jsonb_array_elements(public.admin_audit_log(tests.u('center_a'))) e limit 1),
  'clinical.read', 'newest first');
select tests.is((select e->>'purpose' from jsonb_array_elements(
                   public.admin_audit_log(tests.u('center_a'), p_action => 'clinical.')) e limit 1),
  'case_review', 'action prefix filter; the purpose of an admin clinical read is shown (D41)');
select tests.ok((select bool_and(e->>'action' like 'clinical.%') from jsonb_array_elements(
                   public.admin_audit_log(tests.u('center_a'), p_action => 'clinical.')) e),
  'the prefix filter returns only matching actions');
select tests.is((select e->>'actorName' from jsonb_array_elements(
                   public.admin_audit_log(tests.u('center_a'), p_action => 'profile.opened')) e limit 1),
  'Fictional Specialist One', 'the actor name is shown');
select tests.is((select e->>'childName' from jsonb_array_elements(
                   public.admin_audit_log(tests.u('center_a'), p_action => 'profile.opened')) e limit 1),
  'Fictional Child Nour', 'the child name of the center is shown');
select tests.is(jsonb_array_length(public.admin_audit_log(tests.u('center_a'), p_limit => 1)), 1, 'limit');
select tests.ok(
  (select (e->>'id')::bigint from jsonb_array_elements(public.admin_audit_log(tests.u('center_a'),
     p_before => (select (e2->>'id')::bigint from jsonb_array_elements(public.admin_audit_log(tests.u('center_a'), p_limit => 1)) e2),
     p_limit => 1)) e)
  < (select (e2->>'id')::bigint from jsonb_array_elements(public.admin_audit_log(tests.u('center_a'), p_limit => 1)) e2),
  'paging with p_before returns older rows');
select tests.is(jsonb_array_length(public.admin_audit_log(tests.u('center_a'), p_from => now() + interval '1 day')), 0,
  'period filter');
select tests.throws($$select public.admin_audit_log('00000000-0000-4000-c000-00000000000a', p_action => 'auth%')$$,
  '22023', 'a LIKE pattern is not accepted as action filter');
select tests.throws($$select public.admin_audit_log('00000000-0000-4000-c000-00000000000a', p_limit => 500)$$,
  '22023', 'limit above 200 refused');
select tests.throws($$select public.admin_audit_log('00000000-0000-4000-c000-00000000000b')$$,
  '42501', 'admin A cannot read the log of center B');

select tests.login(tests.u('spec_one'));
select tests.throws($$select public.admin_audit_log('00000000-0000-4000-c000-00000000000a')$$,
  '42501', 'a specialist cannot open the audit log viewer');
select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.admin_audit_log('00000000-0000-4000-c000-00000000000a')$$,
  '42501', 'a guardian cannot open the audit log viewer');
select tests.login_anon();
select tests.throws($$select public.admin_audit_log('00000000-0000-4000-c000-00000000000a')$$,
  '42501', 'anon cannot call the viewer');

rollback;

-- BK-046 · Accounts and fixed roles (FR-AD-01, FR-ID-03, FR-ID-04, D22): list, set roles,
-- deactivate; admin only, center-scoped, every change audited (NFR-SEC-09).
begin;
select tests.login(tests.u('admin_a'));
select tests.is(jsonb_array_length(public.admin_list_accounts(tests.u('center_a'))), 6,
  'admin lists the 6 accounts of center A');
select tests.is((select a->>'email' from jsonb_array_elements(public.admin_list_accounts(tests.u('center_a'))) a
                 where a->>'userId' = tests.u('spec_one')::text), 'specialist.one@example.test',
  'the list carries the e-mail');
select tests.is((select a->'roles' from jsonb_array_elements(public.admin_list_accounts(tests.u('center_a'))) a
                 where a->>'userId' = tests.u('spec_one')::text), '["specialist"]'::jsonb,
  'the list carries the active roles');
select tests.throws($$select public.admin_list_accounts('00000000-0000-4000-c000-00000000000b')$$, '42501',
  'admin A cannot list center B accounts');

-- Fixed roles: grant and revoke.
select tests.lives($$select public.set_account_roles('00000000-0000-4000-c000-00000000000a',
  '00000000-0000-4000-a000-000000000002', array['specialist','admin']::public.app_role[])$$,
  'admin gives a specialist the admin role too');
select tests.is((select a->'roles' from jsonb_array_elements(public.admin_list_accounts(tests.u('center_a'))) a
                 where a->>'userId' = tests.u('spec_one')::text), '["admin", "specialist"]'::jsonb,
  'the account holds both roles (FR-ID-04)');
select tests.lives($$select public.set_account_roles('00000000-0000-4000-c000-00000000000a',
  '00000000-0000-4000-a000-000000000002', array['specialist']::public.app_role[])$$,
  'admin removes the admin role again');
select tests.ok(exists (select 1 from public.audit_log where action = 'membership.granted'
                        and actor_id = tests.u('admin_a') and occurred_at = now()), 'role grant audited');
select tests.ok(exists (select 1 from public.audit_log where action = 'membership.revoked'
                        and actor_id = tests.u('admin_a')), 'role revoke audited');
select tests.is((select count(*) from public.audit_log where action = 'account.roles_changed'
                 and target_id = tests.u('spec_one')::text), 2::bigint, 'each role change writes account.roles_changed');
select tests.throws($$select public.set_account_roles('00000000-0000-4000-c000-00000000000a',
  '00000000-0000-4000-a000-000000000001', array['specialist']::public.app_role[])$$,
  'BNA01', 'an admin cannot drop their own admin role');
select tests.throws($$select public.set_account_roles('00000000-0000-4000-c000-00000000000a',
  '00000000-0000-4000-a000-000000000002', array[]::public.app_role[])$$,
  '22023', 'an empty role list is refused');
select tests.throws($$select public.set_account_roles('00000000-0000-4000-c000-00000000000a',
  '00000000-0000-4000-a000-000000000007', array['specialist']::public.app_role[])$$,
  'BNA02', 'a person of another center cannot get a role here');

-- Deactivate.
select tests.throws($$select public.deactivate_account('00000000-0000-4000-c000-00000000000a',
  '00000000-0000-4000-a000-000000000001')$$, 'BNA01', 'an admin cannot deactivate themself');
select tests.lives($$select public.deactivate_account('00000000-0000-4000-c000-00000000000a',
  '00000000-0000-4000-a000-000000000002')$$, 'admin deactivates Specialist One');
select tests.is((select a->>'status' from jsonb_array_elements(public.admin_list_accounts(tests.u('center_a'))) a
                 where a->>'userId' = tests.u('spec_one')::text), 'deactivated', 'the list shows the account as deactivated');
select tests.ok(exists (select 1 from public.audit_log where action = 'account.deactivated'
                        and target_id = tests.u('spec_one')::text and actor_id = tests.u('admin_a')),
  'account.deactivated audited');
select tests.logout();
select tests.is((select status from public.profiles where id = tests.u('spec_one')), 'deactivated',
  'profile deactivated when no role is left');
select tests.login(tests.u('spec_one'));
select tests.is(tests.rows('select * from public.children'), 0::bigint, 'a deactivated account reaches no child');
select tests.throws($$select public.log_profile_access('00000000-0000-4000-b000-000000000001')$$, '42501',
  'a deactivated specialist cannot open a profile');
select tests.logout();

-- A role given again reactivates the account.
select tests.login(tests.u('admin_a'));
select tests.lives($$select public.set_account_roles('00000000-0000-4000-c000-00000000000a',
  '00000000-0000-4000-a000-000000000002', array['specialist']::public.app_role[])$$, 'admin gives the role back');
select tests.logout();
select tests.is((select status from public.profiles where id = tests.u('spec_one')), 'active', 'profile active again');

-- Not admin, other center.
select tests.login(tests.u('spec_two'));
select tests.throws($$select public.admin_list_accounts('00000000-0000-4000-c000-00000000000a')$$, '42501',
  'a specialist cannot list accounts');
select tests.throws($$select public.deactivate_account('00000000-0000-4000-c000-00000000000a',
  '00000000-0000-4000-a000-000000000003')$$, '42501', 'a specialist cannot deactivate anyone');
select tests.throws($$select public.set_account_roles('00000000-0000-4000-c000-00000000000a',
  '00000000-0000-4000-a000-000000000003', array['admin']::public.app_role[])$$, '42501',
  'a specialist cannot give themself the admin role');
select tests.logout();
select tests.login(tests.u('admin_b'));
select tests.throws($$select public.deactivate_account('00000000-0000-4000-c000-00000000000a',
  '00000000-0000-4000-a000-000000000003')$$, '42501', 'admin B cannot deactivate a center A account');
select tests.logout();
rollback;

-- BK-091 · Automated retention and data export (NFR-PRIV-07 Later part). D7 is open: the
-- periods are [Assumption – pending D7], the job is a dry run by default and a real run is
-- refused while private.retention_deletion_enabled() is false.

------------------------------------------------------------------------------
-- Part 1: the mechanism of a real run, with the switch turned on INSIDE this transaction
-- only (rolled back). In the product the switch stays off until D7.
------------------------------------------------------------------------------
begin;
create or replace function private.retention_deletion_enabled() returns boolean
language sql immutable set search_path = '' as $$ select true; $$;

-- Salma deactivated long ago; an old invitation; an old audit row; an old notification.
update public.children set status = 'deactivated', deactivated_at = now() - interval '2000 days'
 where id = tests.u('salma');
insert into public.invitations (center_id, email, role, token_hash, expires_at, invited_by, created_at)
values (tests.u('center_a'), 'old.invite@example.test', 'guardian', 'retention-test-hash',
        now() - interval '100 days', tests.u('admin_a'), now() - interval '103 days');
insert into public.audit_log (center_id, occurred_at, actor_kind, action, client)
values (tests.u('center_a'), now() - interval '4000 days', 'system', 'test.old_row', 'sql');
update public.guardian_notifications set created_at = now() - interval '400 days'
 where guardian_user_id = tests.u('guardian_one');

select tests.login(tests.u('admin_a'));
select tests.is((public.run_retention(tests.u('center_a'), false)->>'dryRun'), 'false', 'a real run (switch on in this test)');
select tests.logout();
select tests.is((select scope from public.deletion_requests
                 where child_id = tests.u('salma') and reason_code = 'retention_period'), 'all_child_data',
  'a child past the clinical period gets a deletion request, which then needs admin approval (docs/11 §17)');
select tests.is((select status from public.children where id = tests.u('salma')), 'deactivated',
  'the run itself deletes no child data');
select tests.ok(exists (select 1 from public.invitations where token_hash = 'retention-test-hash' and email is null),
  'the e-mail of an old invitation is cleared');
select tests.ok(not exists (select 1 from public.audit_log where action = 'test.old_row'),
  'audit rows past the period are removed (maintenance mode)');
select tests.ok(not exists (select 1 from public.guardian_notifications where guardian_user_id = tests.u('guardian_one')),
  'old notifications are removed');
select tests.ok(exists (select 1 from public.audit_log where action = 'retention.executed'
                          and center_id = tests.u('center_a') and details ? 'counts'),
  'the real run is audited with counts only');
select tests.is(coalesce(current_setting('benaa.maintenance', true), ''), '', 'maintenance mode is off again');
rollback;

------------------------------------------------------------------------------
-- Part 2: policy, dry run, switch off, export.
------------------------------------------------------------------------------
begin;

select tests.ok(not private.retention_deletion_enabled(), 'deletion is disabled until D7 [Assumption – pending D7]');

select tests.login(tests.u('admin_a'));
select tests.is((public.admin_retention_policy(tests.u('center_a'))->'policy'->>'exportFilesDays')::int, 7,
  'default export expiry (docs/11 §17 suggestion)');
select tests.is((public.admin_retention_policy(tests.u('center_a'))->>'deletionEnabled'), 'false',
  'the policy says deletion is disabled');
select tests.is((public.admin_set_retention_policy(tests.u('center_a'),
                   '{"auditLogDays": 400, "exportFilesDays": null}')->'policy'->>'auditLogDays')::int, 400,
  'the center sets its own period');
select tests.is((public.admin_retention_policy(tests.u('center_a'))->'policy'->>'exportFilesDays')::int, 7,
  'null keeps the default');
select tests.ok(exists (select 1 from public.audit_log where action = 'center.settings_changed'
                          and center_id = tests.u('center_a') and details->'fields' ? 'retention'),
  'the change is audited with the field name');
select tests.throws($$select public.admin_set_retention_policy('00000000-0000-4000-c000-00000000000a', '{"forever": 1}')$$,
  '22023', 'unknown key refused');
select tests.throws($$select public.admin_set_retention_policy('00000000-0000-4000-c000-00000000000a', '{"auditLogDays": 0}')$$,
  '22023', 'zero days refused');
select tests.throws($$select public.admin_set_retention_policy('00000000-0000-4000-c000-00000000000a', '{"auditLogDays": 1.5}')$$,
  '22023', 'whole days only');
select tests.throws($$select public.admin_retention_policy('00000000-0000-4000-c000-00000000000b')$$,
  '42501', 'admin A cannot read the policy of center B');

-- Dry run: counts only, nothing changes.
select tests.logout();
update public.children set status = 'deactivated', deactivated_at = now() - interval '2000 days'
 where id = tests.u('salma');
select tests.login(tests.u('admin_a'));
select tests.is((public.run_retention(tests.u('center_a'))->>'dryRun'), 'true', 'dry run by default');
select tests.is((select (e->>'candidates')::int from jsonb_array_elements(public.run_retention(tests.u('center_a'))->'items') e
                 where e->>'dataType' = 'clinical'), 1, 'the dry run counts Salma as a clinical candidate');
select tests.ok(not exists (select 1 from public.deletion_requests where reason_code = 'retention_period'),
  'the dry run files no deletion request');
select tests.ok(exists (select 1 from public.audit_log where action = 'retention.dry_run' and center_id = tests.u('center_a')),
  'the dry run is audited');
select tests.throws($$select public.run_retention('00000000-0000-4000-c000-00000000000a', false)$$,
  '55000', 'a real run is refused while deletion is disabled (pending D7)');
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.run_retention('00000000-0000-4000-c000-00000000000a')$$,
  '42501', 'a specialist cannot run retention');
select tests.throws($$select public.admin_retention_policy('00000000-0000-4000-c000-00000000000a')$$,
  '42501', 'a specialist cannot read the policy');
-- A server job without a user may run the dry run.
select tests.logout();
select tests.is((public.run_retention(tests.u('center_a'))->>'dryRun'), 'true', 'the scheduled job runs dry');
select tests.throws($$select public.run_retention('00000000-0000-4000-c000-00000000000a', false)$$,
  '55000', 'the scheduled job cannot delete either');

-- Export on request.
select tests.logout();
update public.children set status = 'active', deactivated_at = null where id = tests.u('salma');
select tests.login(tests.u('admin_a'));
select tests.is((public.admin_export_child_data(tests.u('nour'))->'data'->'child'->>'id'), tests.u('nour')::text,
  'export holds the child record');
select tests.ok(jsonb_array_length(public.admin_export_child_data(tests.u('nour'))->'data'->'observations') = 2,
  'export holds the observations of the child');
select tests.ok(not (public.admin_export_child_data(tests.u('nour'))->'data' ? 'staffSuggestions'),
  'staff-only suggestions are not exported [Assumption – pending D7]');
select tests.ok(public.admin_export_child_data(tests.u('nour'))::text !~ 'Fictional Child Salma',
  'no data of another child');
select tests.ok(exists (select 1 from public.export_requests where child_id = tests.u('nour') and status = 'ready'
                          and expires_at > now() + interval '6 days'),
  'an export request is recorded with its expiry');
select tests.ok(exists (select 1 from public.audit_log where action = 'data.exported' and child_id = tests.u('nour')
                          and purpose = 'data_rights_request'),
  'the export is audited (docs/11 §18)');
select tests.throws($$select public.admin_export_child_data('00000000-0000-4000-b000-000000000003')$$,
  '42501', 'admin A cannot export a child of center B');
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.admin_export_child_data('00000000-0000-4000-b000-000000000001')$$,
  '42501', 'a specialist cannot export');
select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.admin_export_child_data('00000000-0000-4000-b000-000000000001')$$,
  '42501', 'a guardian cannot export through this function');

rollback;

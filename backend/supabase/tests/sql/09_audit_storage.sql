-- Audit coverage (docs/11 §18) and storage policies (docs/11 §13, local stub only).
begin;
select tests.login(tests.u('guardian_one'));
update public.child_comfort_settings set high_contrast = true where child_id = tests.u('nour');
select tests.logout();
select tests.ok(exists (select 1 from public.audit_log where action = 'settings.comfort_changed'
                        and actor_id = tests.u('guardian_one') and details->'fields' ? 'high_contrast'),
  'comfort change audited with actor and field name only');
select tests.ok(exists (select 1 from public.audit_log where action = 'consent.given' and child_id = tests.u('nour')), 'consent audited');
select tests.ok(exists (select 1 from public.audit_log where action = 'guardian.linked'), 'guardian link audited');
select tests.ok(exists (select 1 from public.audit_log where action = 'case.assigned'), 'case assignment audited');
select tests.ok(exists (select 1 from public.audit_log where action = 'release.revoked'), 'release revoke audited');
select tests.ok(not exists (select 1 from public.audit_log where details::text like '%Fictional%'),
  'audit details carry no free text or names');
update public.case_assignments set ended_at = now(), ended_by = tests.u('admin_a')
 where child_id = tests.u('nour') and specialist_user_id = tests.u('spec_three');
select tests.ok(exists (select 1 from public.audit_log where action = 'case.ended'), 'ending a case is audited');
select tests.login(tests.u('spec_three'));
select tests.is(tests.rows('select * from public.children'), 0::bigint, 'ended case removes access at once');
select tests.logout();
update public.memberships set revoked_at = now() where user_id = tests.u('spec_one');
select tests.login(tests.u('spec_one'));
select tests.is(tests.rows('select * from public.children'), 0::bigint, 'revoked membership removes access at once');
select tests.logout();
rollback;

begin;
insert into storage.objects (bucket_id, name) values
  ('content-media', 'global/fictional-card.png'),
  ('content-media', '00000000-0000-4000-c000-00000000000b/center-b-card.png'),
  ('content-drafts', 'global/draft.png'),
  ('exports', '00000000-0000-4000-c000-00000000000a/00000000-0000-4000-b000-000000000001/fictional.zip');
select tests.login(tests.u('guardian_one'));
select tests.is(tests.rows($$select * from storage.objects where bucket_id = 'content-media'$$), 1::bigint,
  'guardian reads global media, not another center''s');
select tests.is(tests.rows($$select * from storage.objects where bucket_id = 'content-drafts'$$), 0::bigint, 'guardian cannot read drafts');
select tests.is(tests.rows($$select * from storage.objects where bucket_id = 'exports'$$), 0::bigint, 'exports only via signed URL');
select tests.logout();
select tests.login(tests.u('spec_one'));
select tests.is(tests.rows($$select * from storage.objects where bucket_id = 'content-drafts'$$), 1::bigint, 'specialist reads drafts');
rollback;

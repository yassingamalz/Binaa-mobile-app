-- Content lifecycle (docs/18 §2), immutability (docs/11 §8.2), TTS gate (D18), review roles.
begin;

-- Import rules (run as owner = service role in production)
select tests.throws($$insert into public.activity_versions (activity_id, version, schema_version, engine_id, domain_code, locales, config, config_sha256, review_status)
                     values ('ACT-MEM-0002', 2, 1, 'ENG.MEMORY_CARDS', 'COG', '{ar}', '{}', 'x', 'approved')$$,
  '23514', 'the import cannot insert an approved version (docs/18 §2.3)');
select tests.throws($$update public.activity_versions set config = '{"engineParams":{"pairs":9}}'
                     where activity_id = 'ACT-MEM-0001' and version = 1$$, '42501', 'published config is immutable');
select tests.throws($$update public.activity_versions set locales = '{ar}' where activity_id = 'ACT-MEM-0001' and version = 2$$,
  '42501', 'approved version is immutable');
select tests.throws($$update public.activity_version_locales set texts = '{}' where activity_id = 'ACT-MEM-0001' and version = 1$$,
  '42501', 'locale rows of a published version are immutable');
select tests.throws($$insert into public.activity_version_skills values ('ACT-MEM-0001', 1, 'LAN.VOC', 'secondary')$$,
  '42501', 'skills of a published version are immutable');
select tests.throws($$delete from public.activity_versions where activity_id = 'ACT-MEM-0001' and version = 1$$,
  '42501', 'published version cannot be deleted');
select tests.throws($$update public.activity_versions set review_status = 'published', published_by = '00000000-0000-4000-a000-000000000001',
                     published_at = now() where activity_id = 'ACT-MEM-0002' and version = 1$$,
  '23514', 'in_review cannot jump to published');
select tests.lives($$update public.activity_versions set config = '{"engineParams":{"pairs":2,"note":"fixed"}}'
                     where activity_id = 'ACT-MEM-0002' and version = 1$$, 'in_review version is still editable');

-- TTS blocks approval (D18, FR-LIB-10)
insert into public.activity_versions (activity_id, version, schema_version, engine_id, domain_code, locales, config, config_sha256, review_status)
values ('ACT-MEM-0002', 2, 1, 'ENG.MEMORY_CARDS', 'COG', '{ar}', '{}', 'x', 'in_review');
insert into public.activity_version_skills values ('ACT-MEM-0002', 2, 'COG.MEM', 'primary');
insert into public.activity_version_locales (activity_id, version, locale, texts, instruction_audio_id)
values ('ACT-MEM-0002', 2, 'ar', '{}', '00000000-0000-4000-e000-000000000002');

-- Review roles through review_activity
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.review_activity('ACT-MEM-0002', 2, 'approved')$$, '23514', 'TTS audio blocks approval');
select tests.lives($$select public.review_activity('ACT-MEM-0002', 1, 'approved', 'Fictional review comment', '{"clinical":"pass"}')$$,
  'specialist (clinical reviewer) approves');
select tests.throws($$select public.review_activity('ACT-MEM-0002', 1, 'published')$$, '42501', 'specialist cannot publish');
select tests.is(tests.rows($$select * from public.activity_versions where review_status = 'draft'$$), 0::bigint,
  'specialist sees no drafts');
select tests.logout();
select tests.login(tests.u('admin_a'));
select tests.lives($$select public.review_activity('ACT-MEM-0002', 1, 'published')$$, 'admin (publisher) publishes');
select tests.throws($$select public.review_activity('ACT-MEM-0002', 1, 'approved')$$, '23514', 'published cannot go back to approved');
select tests.logout();
select tests.is((select (review_status, approved_by, published_by is not null, published_at is not null)::text
                 from public.activity_versions where activity_id = 'ACT-MEM-0002' and version = 1),
  ('published'::public.review_status, tests.u('spec_one'), true, true)::text, 'approver and publisher recorded; published_at set');
select tests.is((select latest_published_version from public.activities where id = 'ACT-MEM-0002'), 1, 'activity points to latest published version');
select tests.is((select array_agg(to_status::text order by created_at) from public.content_reviews where activity_id = 'ACT-MEM-0002'),
  array['approved','published'], 'content_reviews history written');
select tests.throws($$update public.content_reviews set comment = 'x'$$, '42501', 'content review history is append-only');
select tests.ok(exists (select 1 from public.audit_log where action = 'content.published' and target_id = 'ACT-MEM-0002/1'),
  'publishing is audited');
select tests.lives($$update public.activity_versions set review_status = 'retired' where activity_id = 'ACT-MEM-0002' and version = 1$$,
  'published can be retired');

-- Retired: existing assignments keep working, new ones refused (FR-LIB-11, D48)
update public.activity_versions set review_status = 'retired' where activity_id = 'ACT-MEM-0001' and version = 1;
select tests.lives($$update public.assignments set order_index = 5 where id = '00000000-0000-4000-f000-000000000021'$$,
  'assignment on a retired version keeps working');
select tests.throws($$insert into public.assignments (center_id, child_id, plan_id, goal_id, activity_id, activity_version, place, created_by)
                     values ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001',
                             '00000000-0000-4000-f000-000000000001', '00000000-0000-4000-f000-000000000011',
                             'ACT-MEM-0001', 1, 'home', '00000000-0000-4000-a000-000000000002')$$,
  '23514', 'retired version cannot be newly assigned');
select tests.login(tests.u('guardian_one'));
select tests.is(tests.rows($$select * from public.activity_versions where activity_id = 'ACT-MEM-0001' and version = 1$$), 1::bigint,
  'guardian still reads a retired version that is assigned');
rollback;

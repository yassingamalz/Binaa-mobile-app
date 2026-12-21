-- BK-060 · Publish pipeline: import of a repository content bundle (tool/content/BUNDLE_FORMAT.md),
-- then the W10 review on it (docs/12 §8.5 Gate G3, docs/18 §2, D48, FR-LIB-06, FR-LIB-10,
-- NFR-CONT-01, NFR-CONT-04). Fictional data only.
-- The bundle is the G3 fixture written by the G3 test of tool/content: the file sets the psql
-- variable g3_bundle to the bundle JSON (`\set g3_bundle '<json on one line>'`).
begin;

-- The fixture holds raw UTF-8 (Arabic texts); do not depend on the runner's locale.
\encoding UTF8
\ir ../fixtures/g3_bundle.sql
create temp table g3 as select :'g3_bundle'::jsonb as b;
grant select on g3 to anon, authenticated, service_role;

-- The G3 activity uses an existing preset, but the backend taxonomy only has the seed rows so
-- far. Add the domain, skills and engine of the bundle here (as the database owner) so the import
-- can find them; the import itself never creates taxonomy.
create temp table g3_skills as
  select b -> 'activity' -> 'targetSkills' ->> 'primary' as id from g3
  union
  select s from g3, jsonb_array_elements_text(
    case when jsonb_typeof(b -> 'activity' -> 'targetSkills' -> 'secondary') = 'array'
         then b -> 'activity' -> 'targetSkills' -> 'secondary' else '[]'::jsonb end) s;
insert into public.domains (code, display_order)
select d, (90 + row_number() over (order by d))::smallint
from (select b -> 'activity' ->> 'domain' as d from g3
      union select split_part(id, '.', 1) from g3_skills) q
on conflict (code) do nothing;
insert into public.skills (id, domain_code, display_order)
select id, split_part(id, '.', 1), 90 from g3_skills
on conflict (id) do nothing;
insert into public.engines (id, family, config_schema_version, status)
select b -> 'activity' ->> 'engineId', 'F1', 1, 'available' from g3
on conflict (id) do nothing;
insert into public.engine_skills (engine_id, skill_id)
select b -> 'activity' ->> 'engineId', b -> 'activity' -> 'targetSkills' ->> 'primary' from g3
on conflict do nothing;

create temp table g3_ids as select b ->> 'activityId' as act, (b ->> 'version')::integer as ver,
  b -> 'contentSet' ->> 'contentSetId' as cs, (b -> 'contentSet' ->> 'version')::integer as cs_ver from g3;
grant select on g3_ids to anon, authenticated, service_role;

select tests.ok((select b -> 'activity' -> 'review' ->> 'status' = 'approved' and b ->> 'activityId' ~ '^ACT-[A-Z0-9_]+-[0-9]{4}$'
                        and b -> 'contentSet' ->> 'contentSetId' is not null from g3),
  'the G3 bundle is approved in the repository, has a repository-style ID and a content set');
select tests.lives($$insert into public.activities (id) values ('ACT-AUDIO_INSTRUCTIONS-9999')$$,
  'repository activity IDs with letters, digits and _ are accepted');
select tests.throws($$insert into public.activities (id) values ('ACT-cog-0001')$$, '23514',
  'malformed activity IDs are still refused');

-- Who may import
select tests.login_anon();
select tests.throws($$select public.import_content_bundle((select b from g3))$$, '42501', 'anon cannot import');
select tests.logout();
select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.import_content_bundle((select b from g3))$$, '42501', 'a parent cannot import');
select tests.logout();
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.import_content_bundle((select b from g3))$$, '42501', 'a specialist cannot import');
select tests.logout();

-- Refusals (nothing is written)
select tests.login(tests.u('admin_a'));
select tests.throws($$select public.import_content_bundle((select jsonb_set(b, '{bundleFormat}', '2') from g3))$$,
  '22023', 'an unknown bundle format is refused');
select tests.throws($$select public.import_content_bundle((select jsonb_set(b, '{activity,review,status}', '"draft"') from g3))$$,
  '23514', 'a bundle whose review.status is not approved is refused (FR-LIB-10, NFR-CONT-01)');
select tests.throws($$select public.import_content_bundle((select jsonb_set(b, '{assets}', (b -> 'assets') || jsonb_build_array(
                       jsonb_build_object('file', 'ar/audio/instr/fictional_tts.mp3',
                         'storagePath', 'global/' || repeat('e', 64) || '.mp3', 'kind', 'audio', 'locale', 'ar',
                         'bytes', 1, 'sha256', repeat('e', 64), 'widthPx', null, 'heightPx', null,
                         'audioOrigin', 'tts', 'origin', 'Fictional TTS draft', 'licence', 'fictional',
                         'aiGenerated', true))) from g3))$$,
  '23514', 'a bundle with a TTS asset is refused (NFR-CONT-04, D18)');
select tests.throws($$select public.import_content_bundle((select jsonb_set(b, '{activity,engineId}', '"ENG.NOT_THERE"') from g3))$$,
  '22023', 'an engine the backend does not know is refused');
select tests.logout();
select tests.is(tests.rows($$select * from public.activity_versions where activity_id = (select act from g3_ids)$$), 0::bigint,
  'refused imports write no activity version');

-- Admin imports: version in review, with skills, locales, assets, content set, history and audit
select tests.login(tests.u('admin_a'));
select tests.is((select public.import_content_bundle((select b from g3))),
  (select jsonb_build_object('status', 'imported', 'activityId', act, 'version', ver) from g3_ids),
  'an admin imports the bundle');
select tests.logout();
select tests.is((select (av.review_status, av.config = g3.b -> 'activity', av.config_sha256 = g3.b ->> 'configSha256',
                         av.engine_id = g3.b -> 'activity' ->> 'engineId', av.authored_by_ref = 'repo:' || (g3.b ->> 'activityId'),
                         av.content_set_id = g3.b -> 'contentSet' ->> 'contentSetId', av.center_id is null)::text
                 from public.activity_versions av, g3, g3_ids i
                 where av.activity_id = i.act and av.version = i.ver),
  ('in_review'::public.review_status, true, true, true, true, true, true)::text,
  'the version is in review with the repository config, hash, engine, author ref and content set');
select tests.is((select ai_generated from public.activity_versions av, g3_ids i where av.activity_id = i.act and av.version = i.ver),
  (select coalesce(bool_or((x ->> 'aiGenerated')::boolean), false) from g3, jsonb_array_elements(b -> 'assets') x),
  'ai_generated follows the assets (NFR-SAFE-08)');
select tests.is(tests.rows($$select * from public.activity_version_skills s, g3_ids i
                              where s.activity_id = i.act and s.version = i.ver and s.role = 'primary'$$), 1::bigint,
  'one primary skill');
select tests.is((select count(*) from public.activity_version_locales l, g3_ids i where l.activity_id = i.act and l.version = i.ver),
  (select jsonb_array_length(b -> 'activity' -> 'locales')::bigint from g3),
  'texts for every declared locale (D17)');
select tests.is((select count(*) from public.media_assets m
                 where m.bucket = 'content-media'
                   and m.path in (select x ->> 'storagePath' from g3, jsonb_array_elements(b -> 'assets') x)
                   and m.origin_note is not null and m.licence_note is not null),
  (select count(distinct x ->> 'storagePath') from g3, jsonb_array_elements(b -> 'assets') x),
  'every asset is a media_assets row with origin and licence notes');
select tests.is((select cv.review_status from public.content_set_versions cv, g3_ids i
                 where cv.content_set_id = i.cs and cv.version = i.cs_ver),
  'in_review'::public.review_status, 'the content set version is in review');
select tests.is((select (from_status, to_status, comment)::text from public.content_reviews r, g3_ids i
                 where r.activity_id = i.act and r.version = i.ver),
  ('draft'::public.review_status, 'in_review'::public.review_status, 'imported from repository bundle')::text,
  'one review history row for the import');
select tests.ok(exists (select 1 from public.audit_log a, g3_ids i
                        where a.action = 'content.imported' and a.target_id = i.act || '/' || i.ver
                          and a.actor_id = tests.u('admin_a')),
  'the import is audited');

-- Idempotent; versions are immutable
select tests.login(tests.u('admin_a'));
select tests.is((select public.import_content_bundle((select b from g3)) ->> 'status'), 'unchanged',
  'the same bundle again changes nothing');
select tests.throws($$select public.import_content_bundle((select jsonb_set(jsonb_set(b, '{activity,questionCount}', '49'),
                                                           '{configSha256}', to_jsonb(repeat('0', 64))) from g3))$$,
  '42501', 'another config for the same activityId and version is refused (FR-LIB-06)');
select tests.throws($$select public.import_content_bundle((select jsonb_set(b, '{activity,questionCount}', '49') from g3))$$,
  '42501', 'another config with the old hash is refused too');
select tests.logout();
select set_config('request.jwt.claim.sub', '', true), set_config('request.jwt.claims', '{"role":"service_role"}', true),
       set_config('role', 'service_role', true);
select tests.is((select public.import_content_bundle((select b from g3)) ->> 'status'), 'unchanged',
  'the service role may import (CI job / Edge Function)');
select tests.logout();
select tests.is(tests.rows($$select * from public.content_reviews r, g3_ids i where r.activity_id = i.act and r.version = i.ver$$),
  1::bigint, 'repeated imports add no history rows');

-- W10 on the imported version: specialists review, an admin publishes (docs/18 §2, D48)
select tests.login(tests.u('spec_one'));
select tests.is(tests.rows($$select * from public.activity_versions v, g3_ids i where v.activity_id = i.act and v.version = i.ver$$),
  1::bigint, 'the imported version is in the specialists'' review queue');
select tests.throws($$select public.review_activity((select act from g3_ids), (select ver from g3_ids), 'approved', null, '{"clinical":"pass"}')$$,
  '23514', 'the activity cannot be approved before its content set version (docs/18 §2.2)');
select tests.throws($$select public.review_content_set((select cs from g3_ids), (select cs_ver from g3_ids), 'published')$$,
  '23514', 'a content set in review cannot jump to published');
select tests.lives($$select public.review_content_set((select cs from g3_ids), (select cs_ver from g3_ids), 'approved', 'Fictional review')$$,
  'a specialist approves the content set version');
select tests.lives($$select public.review_activity((select act from g3_ids), (select ver from g3_ids), 'approved', 'Fictional review', '{"clinical":"pass"}')$$,
  'a specialist approves the imported activity version');
select tests.throws($$select public.review_activity((select act from g3_ids), (select ver from g3_ids), 'published')$$,
  '42501', 'a specialist cannot publish');
select tests.throws($$select public.review_content_set((select cs from g3_ids), (select cs_ver from g3_ids), 'published')$$,
  '42501', 'a specialist cannot publish a content set');
select tests.logout();
select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.review_content_set((select cs from g3_ids), (select cs_ver from g3_ids), 'changes_requested')$$,
  '42501', 'a parent cannot review a content set');
select tests.logout();
select tests.login(tests.u('admin_a'));
select tests.lives($$select public.review_content_set((select cs from g3_ids), (select cs_ver from g3_ids), 'published')$$,
  'an admin publishes the content set version');
select tests.lives($$select public.review_activity((select act from g3_ids), (select ver from g3_ids), 'published')$$,
  'an admin publishes the activity version');
select tests.is((select public.import_content_bundle((select b from g3)) ->> 'status'), 'unchanged',
  'importing a published version again changes nothing');
select tests.logout();
select tests.is((select a.latest_published_version from public.activities a, g3_ids i where a.id = i.act),
  (select ver from g3_ids), 'activities.latest_published_version follows the publication (D48)');
select tests.is((select av.review_status from public.activity_versions av, g3_ids i where av.activity_id = i.act and av.version = i.ver),
  'published'::public.review_status, 'the imported version is published and assignable');
select tests.throws($$update public.content_set_versions set items = '[]'::jsonb
                      where (content_set_id, version) = (select cs, cs_ver from g3_ids)$$,
  '42501', 'an approved content set version is immutable');
select tests.is((select array_agg(to_status::text order by to_status::text) from public.content_reviews r, g3_ids i
                 where r.activity_id = i.act and r.version = i.ver),
  array['approved','in_review','published'], 'review history: import, approval, publication');
rollback;

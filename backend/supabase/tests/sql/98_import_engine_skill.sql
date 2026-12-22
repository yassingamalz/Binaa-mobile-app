-- BK-120 · import_content_bundle: the engine must accept the primary skill (engine_skills,
-- FR-LIB-03). Variants of the G3 bundle (ENG.ODD_ONE_OUT accepts COG.CLS, COG.LOG, VIS.DSC).
-- Fictional data only.
begin;

\encoding UTF8
\ir ../fixtures/g3_bundle.sql
create temp table variants as
select v.name,
       jsonb_set(jsonb_set(jsonb_set(jsonb_set(jsonb_set(:'g3_bundle'::jsonb,
         '{activityId}', to_jsonb(v.id)),
         '{activity,activityId}', to_jsonb(v.id)),
         '{activity,engineId}', to_jsonb(v.engine)),
         '{activity,domain}', to_jsonb(split_part(v.prim, '.', 1))),
         '{activity,targetSkills}', jsonb_build_object('primary', v.prim, 'secondary', v.secondary)) as b
from (values
  ('eligible',             'ACT-ODD_OBJECT-0911', 'ENG.ODD_ONE_OUT', 'COG.LOG', '[]'::jsonb),
  ('eligible_domain',      'ACT-ODD_OBJECT-0912', 'ENG.ODD_ONE_OUT', 'VIS.DSC', '[]'::jsonb),
  ('secondary_other',      'ACT-ODD_OBJECT-0913', 'ENG.ODD_ONE_OUT', 'COG.CLS', '["LNG.VOC"]'::jsonb),
  ('not_eligible',         'ACT-ODD_OBJECT-0914', 'ENG.ODD_ONE_OUT', 'LNG.VOC', '[]'::jsonb),
  ('only_as_secondary',    'ACT-ODD_OBJECT-0915', 'ENG.ODD_ONE_OUT', 'LNG.VOC', '["COG.CLS"]'::jsonb),
  ('unknown_skill',        'ACT-ODD_OBJECT-0916', 'ENG.ODD_ONE_OUT', 'COG.ZZZ', '[]'::jsonb),
  ('draft_only_engine',    'ACT-ODD_OBJECT-0917', 'ENG.TAP_ONLY',    'ATT.INH', '[]'::jsonb)
) as v (name, id, engine, prim, secondary);
grant select on variants to authenticated, service_role;

select tests.login(tests.u('admin_a'));
-- Accepted
select tests.is((select public.import_content_bundle(b) ->> 'status' from variants where name = 'eligible'), 'imported',
  'a primary skill the engine accepts is imported');
select tests.is((select public.import_content_bundle(b) ->> 'status' from variants where name = 'eligible_domain'), 'imported',
  'an eligible primary skill of another domain is imported');
select tests.is((select public.import_content_bundle(b) ->> 'status' from variants where name = 'secondary_other'), 'imported',
  'a secondary skill does not have to be eligible for the engine');
select tests.is((select public.import_content_bundle(b) ->> 'status' from variants where name = 'eligible'), 'unchanged',
  'the same bundle again changes nothing');
-- Refused
select tests.throws($$select public.import_content_bundle(b) from variants where name = 'not_eligible'$$,
  '23514', 'a known skill the engine does not accept is refused as primary');
select tests.throws($$select public.import_content_bundle(b) from variants where name = 'only_as_secondary'$$,
  '23514', 'an eligible secondary skill does not make up for the primary');
select tests.throws($$select public.import_content_bundle(b) from variants where name = 'unknown_skill'$$,
  '22023', 'a skill outside the taxonomy is refused');
select tests.throws($$select public.import_content_bundle(b) from variants where name = 'draft_only_engine'$$,
  '22023', 'an engine that only accepts drafts is not available (D29)');
select tests.logout();

select tests.is((select array_agg(a.id order by a.id) from public.activities a
                 where a.id in (select b ->> 'activityId' from variants)),
  array['ACT-ODD_OBJECT-0911', 'ACT-ODD_OBJECT-0912', 'ACT-ODD_OBJECT-0913'],
  'refused bundles write no activity');

-- Same rule for the service role (upload step, tool/content/upload.py)
select set_config('request.jwt.claim.sub', '', true), set_config('request.jwt.claims', '{"role":"service_role"}', true),
       set_config('role', 'service_role', true);
select tests.throws($$select public.import_content_bundle(b) from variants where name = 'not_eligible'$$,
  '23514', 'the service role is refused too');
select tests.logout();

-- create or replace kept the grants
select tests.login_anon();
select tests.throws($$select public.import_content_bundle('{}'::jsonb)$$, '42501', 'anon still cannot import');
select tests.logout();
rollback;

-- BK-120 · The database holds exactly the domains and skills of docs/03-skill-taxonomy.md and the
-- engines and eligible skills of ENGINES in tool/content/validate.py (FR-LIB-03).
-- The fixture is written by tool/content/taxonomy_sync.py from those two sources; the Python test
-- test_taxonomy_sync.py fails when it is behind them. It sets the psql variables taxonomy (JSON)
-- and taxonomy_migration (path of the newest snapshot, relative to this file).
begin;

\ir ../fixtures/taxonomy.sql
create temp table src as select :'taxonomy'::jsonb as b;

create temp view want as
  select format('domain %s order %s active', d ->> 'code', d ->> 'order') as x
  from src, jsonb_array_elements(b -> 'domains') d
  union all
  select format('skill %s in %s parent %s order %s active', s ->> 'id', s ->> 'domain', coalesce(s ->> 'parent', '-'), s ->> 'order')
  from src, jsonb_array_elements(b -> 'skills') s
  union all
  select format('engine %s family %s schema %s %s', e ->> 'id', e ->> 'family', e ->> 'schema', e ->> 'status')
  from src, jsonb_array_elements(b -> 'engines') e
  union all
  select format('%s accepts %s', e ->> 'id', k)
  from src, jsonb_array_elements(b -> 'engines') e, jsonb_array_elements_text(e -> 'skills') k;

create temp view got as
  select format('domain %s order %s %s', code, display_order, status) as x from public.domains
  union all
  select format('skill %s in %s parent %s order %s %s', id, domain_code, coalesce(parent_skill_id, '-'), display_order, status)
  from public.skills
  union all
  select format('engine %s family %s schema %s %s', id, family, config_schema_version, status) from public.engines
  union all
  select format('%s accepts %s', engine_id, skill_id) from public.engine_skills;

create temp view differences as
  select 'missing: ' || x as d from (select x from want except select x from got) m
  union all
  select 'not in the sources: ' || x from (select x from got except select x from want) e;

select tests.ok((select count(*) > 0 from want), 'the taxonomy fixture is not empty');
select tests.is((select string_agg(d, '; ' order by d) from differences), null::text,
  'domains, skills, engines and engine_skills are the ones of docs/03 and validate.py');
select tests.is(tests.rows('select 1 from public.skills where approved_by_ref is not null'), 0::bigint,
  'no skill is marked as clinically approved (D6)');
select tests.ok(not exists (select 1 from public.engines e
                            where not exists (select 1 from public.engine_skills es where es.engine_id = e.id)),
  'every engine accepts at least one skill');

-- The snapshot is idempotent and repairs an older state.
update public.domains set display_order = 99 where code = 'COG';
update public.skills set display_order = 99 where id = 'COG.MEM';
update public.engines set family = 'F7', status = 'retired' where id = 'ENG.MEMORY_CARDS';
delete from public.engine_skills where engine_id = 'ENG.MEMORY_CARDS' and skill_id = 'COG.MEM';
insert into public.engine_skills (engine_id, skill_id) values ('ENG.MEMORY_CARDS', 'SOC.EMR');
select tests.is(tests.rows('select * from differences'), 8::bigint, 'the comparison sees every change (test of the test)');
\ir :taxonomy_migration
select tests.is((select string_agg(d, '; ' order by d) from differences), null::text,
  'running the snapshot again restores the exact taxonomy');
\ir :taxonomy_migration
select tests.is(tests.rows('select * from differences'), 0::bigint, 'and running it once more changes nothing');

-- Read-only for API users (written by migrations only).
select tests.login(tests.u('admin_a'));
select tests.ok((select count(*) > 0 from public.engine_skills), 'signed-in users read the eligible skills');
select tests.throws($$insert into public.engine_skills (engine_id, skill_id) values ('ENG.MEMORY_CARDS', 'SOC.EMR')$$,
  '42501', 'an admin cannot change the eligible skills');
select tests.throws($$update public.skills set display_order = 1$$, '42501', 'an admin cannot change skills');
select tests.logout();
select tests.login_anon();
select tests.throws($$select * from public.skills$$, '42501', 'anon cannot read the taxonomy');
select tests.logout();
rollback;

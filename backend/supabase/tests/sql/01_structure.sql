-- Structural checks (NFR-SEC-02, docs/11 §12.3 notes, §14, docs/18 §2.2).
begin;

select tests.is((select count(*) from pg_tables where schemaname = 'public' and not rowsecurity), 0::bigint,
  'RLS enabled on every table in public (NFR-SEC-02)');
select tests.ok((select bool_and(c.relrowsecurity) from pg_class c join pg_namespace n on n.oid = c.relnamespace
                 where n.nspname = 'private' and c.relkind = 'r'), 'RLS enabled on private tables too');

select tests.is((select count(*) from information_schema.columns c
                 where c.table_schema = 'public' and c.column_name = 'child_id'
                   and c.table_name <> 'audit_log'   -- audit rows survive child deletion; center_id null only for global content
                   and c.table_name in (select tablename from pg_tables where schemaname = 'public')  -- views (v_child_evidence, BK-071) report every column as nullable
                   and not exists (select 1 from information_schema.columns cc
                                   where cc.table_schema = 'public' and cc.table_name = c.table_name
                                     and cc.column_name = 'center_id' and cc.is_nullable = 'NO')), 0::bigint,
  'every public table with child_id (except audit_log) has center_id not null (docs/11 §14)');

select tests.is((select count(*) from pg_policies where schemaname in ('public','storage')
                 and roles <> '{authenticated}'), 0::bigint,
  'every policy is "to authenticated"; none for anon or public');

select tests.is((select count(*) from pg_policies where schemaname = 'public' and cmd = 'DELETE'), 0::bigint,
  'no delete policy for any API role');

select tests.is((select count(*) from information_schema.role_table_grants
                 where table_schema = 'public' and grantee = 'anon'), 0::bigint,
  'anon has no table privileges in public');

select tests.is((select count(*) from information_schema.role_table_grants
                 where table_schema = 'public' and grantee = 'authenticated' and privilege_type in ('DELETE','TRUNCATE')), 0::bigint,
  'authenticated has no delete or truncate grant');

select tests.is((select count(*) from information_schema.role_table_grants
                 where table_schema = 'public' and grantee = 'authenticated' and privilege_type in ('INSERT','UPDATE')
                   and table_name in ('result_events','play_sessions','trial_facts','audit_log','assignment_history',
                                      'plan_versions','skill_summaries','activity_versions','content_reviews')), 0::bigint,
  'no direct insert/update grant on results, audit, history or content tables');

select tests.is((select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                 where n.nspname in ('public','private') and has_function_privilege('anon', p.oid, 'execute')), 0::bigint,
  'anon cannot execute any function in public or private');

select tests.is((select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                 where n.nspname in ('public','private') and p.prosecdef
                   and not coalesce(p.proconfig @> array['search_path=""'], false)), 0::bigint,
  'every security definer function sets search_path = ''''');

select tests.ok(not has_table_privilege('authenticated', 'private.staff_pins', 'select'),
  'authenticated cannot select private.staff_pins (D42)');
select tests.ok(not has_function_privilege('authenticated', 'private.write_audit(uuid,text,text,text,uuid,jsonb,text,text)', 'execute'),
  'authenticated cannot write audit rows directly');

select tests.is((select array_agg(e.enumlabel::text order by e.enumsortorder) from pg_enum e
                 join pg_type t on t.oid = e.enumtypid where t.typname = 'review_status'),
  array['draft','in_review','changes_requested','approved','published','retired'],
  'review_status enum per docs/18 §2.2 option A');

select tests.is((select count(*) from public.clinical_read_purposes where code = 'other' and requires_note), 1::bigint,
  'purpose list has "other" that requires a note (D41)');

rollback;

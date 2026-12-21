-- BK-080 · RLS coverage check for the pilot security review (NFR-SEC-02, NFR-SEC-14,
-- docs/security/security-review.md). Complements 01_structure.sql: every public table has RLS
-- AND at least one policy; every table authenticated may write has a matching policy; views
-- run with the caller's rights; no bucket is public; anon has no privilege anywhere in public.
-- A new table without policies fails here unless it is added to the allow-list with a reason.
begin;

-- Tables that intentionally have RLS but no policy (unreadable through the API). None today.
create temp table rls_allow_no_policy (tablename text primary key, reason text not null);

select tests.is((select string_agg(t.tablename, ', ' order by t.tablename) from pg_tables t
                 where t.schemaname = 'public'
                   and not exists (select 1 from pg_policies p where p.schemaname = 'public' and p.tablename = t.tablename)
                   and t.tablename not in (select tablename from rls_allow_no_policy)), null,
  'every public table has at least one RLS policy (or is allow-listed with a reason)');

-- Every insert/update grant to authenticated is matched by a policy for that command.
select tests.is((select string_agg(distinct g.table_name || ':' || g.privilege_type, ', ') from information_schema.role_table_grants g
                 where g.table_schema = 'public' and g.grantee = 'authenticated' and g.privilege_type in ('INSERT', 'UPDATE')
                   and not exists (select 1 from pg_policies p where p.schemaname = 'public' and p.tablename = g.table_name
                                     and p.cmd in (g.privilege_type, 'ALL'))), null,
  'every insert/update grant to authenticated has a matching policy');

-- Views: security_invoker, so the RLS of the base tables applies to the caller.
select tests.is((select string_agg(c.relname, ', ') from pg_class c join pg_namespace n on n.oid = c.relnamespace
                 where n.nspname = 'public' and c.relkind = 'v'
                   and has_table_privilege('authenticated', c.oid, 'select')
                   and not coalesce(c.reloptions @> array['security_invoker=true'], false)), null,
  'every view readable by authenticated is security_invoker');

-- anon: nothing on tables, columns, sequences or functions of public.
select tests.is((select count(*) from information_schema.column_privileges
                 where table_schema = 'public' and grantee in ('anon', 'PUBLIC')), 0::bigint,
  'anon and PUBLIC have no column privileges in public');
select tests.is((select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
                 where n.nspname = 'public' and c.relkind in ('r', 'v', 'm', 'p')
                   and (has_table_privilege('anon', c.oid, 'insert') or has_table_privilege('anon', c.oid, 'update')
                        or has_table_privilege('anon', c.oid, 'delete') or has_table_privilege('anon', c.oid, 'truncate'))),
  0::bigint, 'anon cannot insert, update, delete or truncate any public relation');
select tests.is((select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
                 where n.nspname = 'public' and c.relkind = 'S'
                   and case when c.relkind = 'S' then has_sequence_privilege('anon', c.oid, 'usage') else false end),
  0::bigint, 'anon cannot use any public sequence');
select tests.is((select string_agg(p.proname, ', ') from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                 where n.nspname = 'public' and has_function_privilege('anon', p.oid, 'execute')), null,
  'anon executes no function in public (allow-list: none)');

-- Storage: no public bucket (children data, consent texts, exports).
select tests.is((select count(*) from storage.buckets where public), 0::bigint, 'no storage bucket is public');

-- The audit log cannot be changed by API users.
select tests.ok(not has_table_privilege('authenticated', 'public.audit_log', 'update')
                and not has_table_privilege('authenticated', 'public.audit_log', 'insert'),
  'authenticated cannot write the audit log directly');

rollback;

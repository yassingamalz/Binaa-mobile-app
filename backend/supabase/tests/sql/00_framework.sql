-- Tiny TAP-like assertion helpers for plain-SQL tests (pgTAP is not required).
-- Loaded once into the throw-away test database by run_local.sh; never part of a migration.
-- Each assertion prints "ok - <name>" (NOTICE) or "not ok - <name>" (WARNING);
-- run_local.sh counts them and fails on any "not ok" or SQL error.

create schema if not exists tests;
grant usage on schema tests to public;

create or replace function tests.ok(p_pass boolean, p_name text) returns void
language plpgsql as $$
begin
  if coalesce(p_pass, false) then
    raise notice 'ok - %', p_name;
  else
    raise warning 'not ok - %', p_name;
  end if;
end $$;

create or replace function tests.is(p_got anyelement, p_want anyelement, p_name text) returns void
language plpgsql as $$
begin
  perform tests.ok(p_got is not distinct from p_want,
                   case when p_got is not distinct from p_want then p_name
                        else format('%s (got %s, want %s)', p_name, coalesce(p_got::text, 'NULL'), coalesce(p_want::text, 'NULL')) end);
end $$;

-- Runs p_sql; passes if it raises p_errcode (any error if null).
create or replace function tests.throws(p_sql text, p_errcode text, p_name text) returns void
language plpgsql as $$
begin
  execute p_sql;
  perform tests.ok(false, p_name || ' (no error raised)');
exception when others then
  if p_errcode is null or sqlstate = p_errcode then
    perform tests.ok(true, p_name);
  else
    perform tests.ok(false, format('%s (got %s: %s, want %s)', p_name, sqlstate, sqlerrm, p_errcode));
  end if;
end $$;

-- Runs p_sql; passes if it raises nothing.
create or replace function tests.lives(p_sql text, p_name text) returns void
language plpgsql as $$
begin
  execute p_sql;
  perform tests.ok(true, p_name);
exception when others then
  perform tests.ok(false, format('%s (%s: %s)', p_name, sqlstate, sqlerrm));
end $$;

-- Row count of a query.
create or replace function tests.rows(p_sql text) returns bigint
language plpgsql as $$
declare n bigint;
begin
  execute format('select count(*) from (%s) q', p_sql) into n;
  return n;
end $$;

-- Rows affected by a DML statement (RLS filters silently on update/delete).
create or replace function tests.affected(p_sql text) returns bigint
language plpgsql as $$
declare n bigint;
begin
  execute p_sql;
  get diagnostics n = row_count;
  return n;
end $$;

-- Fixed fictional IDs from seed.sql.
create or replace function tests.u(p_name text) returns uuid
language sql immutable as $$
  select case p_name
    when 'admin_a'      then '00000000-0000-4000-a000-000000000001'
    when 'spec_one'     then '00000000-0000-4000-a000-000000000002'
    when 'spec_two'     then '00000000-0000-4000-a000-000000000003'
    when 'guardian_one' then '00000000-0000-4000-a000-000000000004'
    when 'guardian_two' then '00000000-0000-4000-a000-000000000005'
    when 'admin_b'      then '00000000-0000-4000-a000-000000000006'
    when 'spec_b'       then '00000000-0000-4000-a000-000000000007'
    when 'no_role'      then '00000000-0000-4000-a000-000000000008'
    when 'spec_three'   then '00000000-0000-4000-a000-000000000009'
    when 'center_a'     then '00000000-0000-4000-c000-00000000000a'
    when 'center_b'     then '00000000-0000-4000-c000-00000000000b'
    when 'nour'         then '00000000-0000-4000-b000-000000000001'
    when 'salma'        then '00000000-0000-4000-b000-000000000002'
    when 'omar'         then '00000000-0000-4000-b000-000000000003'
    when 'plan_nour'    then '00000000-0000-4000-f000-000000000001'
    when 'plan_salma'   then '00000000-0000-4000-f000-000000000002'
    when 'goal_nour'    then '00000000-0000-4000-f000-000000000011'
    when 'asg_home'     then '00000000-0000-4000-f000-000000000021'
    when 'asg_center'   then '00000000-0000-4000-f000-000000000022'
    when 'asg_salma'    then '00000000-0000-4000-f000-000000000023'
    when 'obs_private'  then '00000000-0000-4000-f000-000000000031'
    when 'obs_release'  then '00000000-0000-4000-f000-000000000032'
    when 'rel_visible'  then '00000000-0000-4000-f000-000000000041'
    when 'rel_revoked'  then '00000000-0000-4000-f000-000000000042'
    when 'dev_home'     then '00000000-0000-4000-9000-000000000001'
    when 'dev_tablet'   then '00000000-0000-4000-9000-000000000002'
    when 'dev_home_two' then '00000000-0000-4000-9000-000000000003'
    when 'consent_ar'   then '00000000-0000-4000-d000-000000000001'
  end::uuid;
$$;

-- Act as a signed-in user (Supabase sets the same GUC and role per request).
-- Local to the current transaction: every test file runs inside begin … rollback.
create or replace function tests.login(p_user uuid) returns void
language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', p_user::text, true);
  perform set_config('request.jwt.claims', json_build_object('sub', p_user, 'role', 'authenticated')::text, true);
  perform set_config('role', 'authenticated', true);
end $$;

create or replace function tests.login_anon() returns void
language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  perform set_config('role', 'anon', true);
end $$;

create or replace function tests.logout() returns void
language plpgsql as $$
begin
  perform set_config('role', 'none', true);
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claims', '', true);
end $$;

grant execute on all functions in schema tests to public;

-- One event in the ingest JSON shape (CAT §2.5). Fixed device time for stable local days.
create or replace function tests.ev(p_type text, p_child uuid, p_session uuid, p_assignment uuid,
                                    p_context text, p_payload jsonb default '{}'::jsonb,
                                    p_event uuid default gen_random_uuid(),
                                    p_activity text default 'ACT-MEM-0001', p_version int default 1,
                                    p_fp boolean default false, p_recorded_by uuid default null)
returns jsonb language sql volatile as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'eventId', p_event, 'eventType', p_type, 'childRef', p_child, 'sessionId', p_session,
    'assignmentId', p_assignment, 'activityId', p_activity, 'activityVersion', p_version,
    'context', p_context, 'isFreePractice', p_fp, 'deviceTimestamp', '2027-02-01T09:30:00+02:00',
    'deviceTzOffsetMin', 120, 'queuedOffline', true, 'appVersion', '0.1.0', 'source', 'game',
    'engineId', 'ENG.MEMORY_CARDS', 'skillIds', jsonb_build_object('primary', 'COG.MEM', 'secondary', '[]'::jsonb),
    'recordedByUserId', p_recorded_by, 'payload', p_payload));
$$;
grant execute on function tests.ev to public;

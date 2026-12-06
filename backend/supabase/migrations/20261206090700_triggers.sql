-- BK-036 · Triggers: row versions, child defaults, child consistency, audit,
-- append-only tables, content lifecycle and immutability, published-only
-- assignment (D48), assignment history, releases (D26), trial facts.
-- Source: docs/11 §8.2, §9.3, §10.2, §11, §12.4, §18; docs/18 §2.

-- Escape hatch for the server-side deletion/retention workflow only (service role,
-- docs/11 §17): `set local benaa.maintenance = 'on'`. API roles have no update/delete
-- grants on these tables anyway; the triggers are defence in depth.
create function private.maintenance_on() returns boolean
language sql stable set search_path = '' as $$
  select coalesce(current_setting('benaa.maintenance', true), '') = 'on';
$$;

------------------------------------------------------------------------------
-- 1. updated_at / updated_by / row_version, and fixed child + center keys
------------------------------------------------------------------------------
create function private.touch_row() returns trigger
language plpgsql set search_path = '' as $$
declare
  o jsonb := to_jsonb(old);
  n jsonb := to_jsonb(new);
  patch jsonb := '{}'::jsonb;
begin
  if (o ? 'child_id' and o->'child_id' is distinct from n->'child_id')
     or (o ? 'center_id' and o->'center_id' is distinct from n->'center_id') then
    raise exception 'child_id and center_id cannot change' using errcode = '42501';
  end if;
  if n ? 'updated_at'  then patch := patch || jsonb_build_object('updated_at', now()); end if;
  if n ? 'updated_by' and (select auth.uid()) is not null then
    patch := patch || jsonb_build_object('updated_by', (select auth.uid()));
  end if;
  if n ? 'row_version' then
    patch := patch || jsonb_build_object('row_version', (o->>'row_version')::int + 1);
  end if;
  new := jsonb_populate_record(new, patch);
  return new;
end $$;

do $$
declare t text;
begin
  foreach t in array array['center_settings','children','child_admin_notes','child_comfort_settings',
    'child_accommodations','free_practice_settings','child_avatars','developmental_profile_entries',
    'assessment_records','observations','plans','goals','assignments'] loop
    execute format('create trigger %I before update on public.%I
                    for each row execute function private.touch_row()', t || '_touch', t);
  end loop;
end $$;

------------------------------------------------------------------------------
-- 2. Rows created with every child (settings off by default, D27)
------------------------------------------------------------------------------
create function private.child_defaults() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_numerals text;
begin
  select cs.default_numeral_style into v_numerals
  from public.center_settings cs where cs.center_id = new.center_id;
  insert into public.child_comfort_settings (child_id, center_id) values (new.id, new.center_id);
  insert into public.child_accommodations (child_id, center_id, numeral_style)
    values (new.id, new.center_id, coalesce(v_numerals, 'western'));
  insert into public.free_practice_settings (child_id, center_id) values (new.id, new.center_id);
  insert into public.child_avatars (child_id, center_id) values (new.id, new.center_id);
  insert into public.child_progress (child_id, center_id) values (new.id, new.center_id);
  return null;
end $$;
create trigger children_defaults after insert on public.children
  for each row execute function private.child_defaults();

------------------------------------------------------------------------------
-- 3. Child consistency: referenced plan / goal / assignment / observation must
--    belong to the same child (composite FKs only guarantee the same center).
------------------------------------------------------------------------------
create function private.check_child_consistency() returns trigger
language plpgsql security definer set search_path = '' as $$
declare n jsonb := to_jsonb(new);
begin
  if n ? 'plan_id' and n->>'plan_id' is not null and not exists
     (select 1 from public.plans p where p.id = (n->>'plan_id')::uuid and p.child_id = new.child_id) then
    raise exception 'plan belongs to another child' using errcode = '23514';
  end if;
  if n ? 'goal_id' and n->>'goal_id' is not null and not exists
     (select 1 from public.goals g where g.id = (n->>'goal_id')::uuid and g.child_id = new.child_id) then
    raise exception 'goal belongs to another child' using errcode = '23514';
  end if;
  if n ? 'assignment_id' and n->>'assignment_id' is not null and not exists
     (select 1 from public.assignments a where a.id = (n->>'assignment_id')::uuid and a.child_id = new.child_id) then
    raise exception 'assignment belongs to another child' using errcode = '23514';
  end if;
  if n ? 'observation_id' and n->>'observation_id' is not null and not exists
     (select 1 from public.observations o where o.id = (n->>'observation_id')::uuid and o.child_id = new.child_id) then
    raise exception 'observation belongs to another child' using errcode = '23514';
  end if;
  return new;
end $$;

do $$
declare t text;
begin
  foreach t in array array['plan_versions','goals','assignments','releases','parent_reports',
                           'play_sessions','staff_suggestions'] loop
    execute format('create trigger %I before insert or update on public.%I
                    for each row execute function private.check_child_consistency()', t || '_child_check', t);
  end loop;
end $$;

------------------------------------------------------------------------------
-- 4. Audit rows (docs/11 §18). Details: IDs and changed field names only.
--    args: insert action, update action, [end column, end action]
------------------------------------------------------------------------------
create function private.audit_change() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  n jsonb := to_jsonb(new);
  o jsonb := case when tg_op = 'UPDATE' then to_jsonb(old) else null end;
  v_action text;
  v_changed text[];
begin
  if tg_op = 'INSERT' then
    v_action := tg_argv[0];
    if tg_table_name = 'consent_records' then v_action := 'consent.' || (n->>'action'); end if;
  else
    select coalesce(array_agg(k order by k), '{}') into v_changed
    from jsonb_object_keys(n) k
    where k not in ('updated_at','updated_by','row_version') and n->k is distinct from o->k;
    if cardinality(v_changed) = 0 then return null; end if;
    v_action := tg_argv[1];
    if tg_nargs > 3 and o->>tg_argv[2] is null and n->>tg_argv[2] is not null then
      v_action := tg_argv[3];
    end if;
  end if;
  perform private.write_audit(
    (n->>'center_id')::uuid, v_action, tg_table_name,
    coalesce(n->>'id', n->>'child_id'),
    case when tg_table_name = 'children' then (n->>'id')::uuid else (n->>'child_id')::uuid end,
    case when tg_op = 'INSERT' then '{}'::jsonb else jsonb_build_object('fields', to_jsonb(v_changed)) end);
  return null;
end $$;

create trigger memberships_audit after insert or update on public.memberships
  for each row execute function private.audit_change('membership.granted','membership.changed','revoked_at','membership.revoked');
create trigger invitations_audit after insert or update on public.invitations
  for each row execute function private.audit_change('invitation.created','invitation.changed','used_at','invitation.used');
create trigger children_audit after insert or update on public.children
  for each row execute function private.audit_change('child.created','child.updated','deactivated_at','child.deactivated');
create trigger child_admin_notes_audit after insert or update on public.child_admin_notes
  for each row execute function private.audit_change('child.admin_note_changed','child.admin_note_changed');
create trigger guardian_links_audit after insert or update on public.guardian_links
  for each row execute function private.audit_change('guardian.linked','guardian.link_changed','unlinked_at','guardian.unlinked');
create trigger case_assignments_audit after insert or update on public.case_assignments
  for each row execute function private.audit_change('case.assigned','case.changed','ended_at','case.ended');
create trigger consent_records_audit after insert on public.consent_records
  for each row execute function private.audit_change('consent.');
create trigger comfort_audit after update on public.child_comfort_settings
  for each row execute function private.audit_change('settings.comfort_changed','settings.comfort_changed');
create trigger accommodations_audit after update on public.child_accommodations
  for each row execute function private.audit_change('settings.accommodation_changed','settings.accommodation_changed');
create trigger free_practice_audit after update on public.free_practice_settings
  for each row execute function private.audit_change('free_practice.changed','free_practice.changed');
create trigger releases_audit after insert or update on public.releases
  for each row execute function private.audit_change('release.created','release.changed','revoked_at','release.revoked');
create trigger deletion_requests_audit after insert or update on public.deletion_requests
  for each row execute function private.audit_change('deletion.requested','deletion.status_changed');
create trigger export_requests_audit after insert or update on public.export_requests
  for each row execute function private.audit_change('data.export_requested','data.export_status_changed');

------------------------------------------------------------------------------
-- 5. Append-only tables (NFR-OFF-05, NFR-SEC-09)
------------------------------------------------------------------------------
create function private.reject_change() returns trigger
language plpgsql set search_path = '' as $$
begin
  if private.maintenance_on() then
    return case when tg_op = 'DELETE' then old else new end;
  end if;
  raise exception '% is append-only', tg_table_name using errcode = '42501';
end $$;

do $$
declare t text;
begin
  foreach t in array array['audit_log','result_events','trial_facts','consent_records',
                           'assignment_history','plan_versions','content_reviews'] loop
    execute format('create trigger %I before update or delete on public.%I
                    for each row execute function private.reject_change()', t || '_append_only', t);
  end loop;
end $$;

-- Consent texts are immutable once published; only retired_at may be set.
create function private.consent_text_immutable() returns trigger
language plpgsql set search_path = '' as $$
begin
  if old.published_at is not null and not private.maintenance_on()
     and (to_jsonb(new) - 'retired_at') is distinct from (to_jsonb(old) - 'retired_at') then
    raise exception 'published consent text is immutable' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger consent_texts_immutable before update on public.consent_texts
  for each row execute function private.consent_text_immutable();

------------------------------------------------------------------------------
-- 6. Content lifecycle (docs/18 §2.1) and immutability (docs/11 §8.2, FR-LIB-06)
------------------------------------------------------------------------------
create function private.activity_version_lifecycle() returns trigger
language plpgsql set search_path = '' as $$
declare
  v_frozen constant public.review_status[] := array['approved','published','retired']::public.review_status[];
  v_lifecycle constant text[] := array['review_status','approved_by','approved_at','published_by','published_at'];
  v_missing int;
begin
  if tg_op = 'DELETE' then
    if old.review_status = any (v_frozen) and not private.maintenance_on() then
      raise exception 'approved activity versions cannot be deleted' using errcode = '42501';
    end if;
    return old;
  end if;

  if tg_op = 'INSERT' then
    -- The import never trusts a repository claim of 'approved' or later (docs/18 §2.3).
    if new.review_status not in ('draft','in_review') then
      raise exception 'new versions start as draft or in_review' using errcode = '23514';
    end if;
    return new;
  end if;

  -- UPDATE: approved/published/retired versions are immutable apart from the lifecycle columns.
  if old.review_status = any (v_frozen)
     and (to_jsonb(new) - v_lifecycle) is distinct from (to_jsonb(old) - v_lifecycle) then
    raise exception 'activity version %/% is immutable once approved; create a new version',
      old.activity_id, old.version using errcode = '42501';
  end if;
  if old.review_status in ('published','retired')
     and (new.approved_by, new.approved_at) is distinct from (old.approved_by, old.approved_at) then
    raise exception 'approval of a published version cannot change' using errcode = '42501';
  end if;

  if new.review_status is distinct from old.review_status then
    if not ((old.review_status, new.review_status) in (
          ('draft','in_review'), ('in_review','changes_requested'), ('in_review','approved'),
          ('changes_requested','draft'), ('changes_requested','in_review'),
          ('approved','published'), ('approved','changes_requested'), ('published','retired'))) then
      raise exception 'review status cannot move from % to %', old.review_status, new.review_status
        using errcode = '23514';
    end if;

    if new.review_status = 'approved' then
      -- No TTS audio and complete licence/origin notes (D18, FR-LIB-10, NFR-CONT-04/05).
      if exists (select 1 from public.activity_version_locales l
                 left join public.media_assets ma on ma.id = l.instruction_audio_id
                 where l.activity_id = new.activity_id and l.version = new.version
                   and (l.has_tts or ma.audio_origin = 'tts'
                        or (ma.id is not null and (ma.licence_note is null or ma.origin_note is null)))) then
        raise exception 'version has TTS audio or assets without origin/licence notes' using errcode = '23514';
      end if;
      select count(*) into v_missing from unnest(new.locales) loc
      where not exists (select 1 from public.activity_version_locales l
                        where l.activity_id = new.activity_id and l.version = new.version and l.locale = loc);
      if v_missing > 0 then
        raise exception 'every declared locale needs its texts before approval' using errcode = '23514';
      end if;
      if not exists (select 1 from public.activity_version_skills s
                     where s.activity_id = new.activity_id and s.version = new.version and s.role = 'primary') then
        raise exception 'a primary skill is required before approval' using errcode = '23514';
      end if;
      if new.content_set_id is not null and not exists (
           select 1 from public.content_set_versions cs
           where cs.content_set_id = new.content_set_id and cs.version = new.content_set_version
             and cs.review_status in ('approved','published')) then
        raise exception 'content set version must be approved first (docs/18 §2.2)' using errcode = '23514';
      end if;
    end if;
  end if;
  return new;
end $$;
create trigger activity_versions_lifecycle before insert or update or delete on public.activity_versions
  for each row execute function private.activity_version_lifecycle();

create function private.activity_version_published() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.review_status = 'published' and old.review_status is distinct from 'published' then
    update public.activities a
       set latest_published_version = greatest(coalesce(a.latest_published_version, 0), new.version)
     where a.id = new.activity_id;
  end if;
  return null;
end $$;
create trigger activity_versions_published after update on public.activity_versions
  for each row execute function private.activity_version_published();

-- Skills and locale rows of an approved version are frozen too.
create function private.activity_version_children_frozen() returns trigger
language plpgsql set search_path = '' as $$
declare
  v_activity text;
  v_version  integer;
begin
  if tg_op = 'DELETE' then v_activity := old.activity_id; v_version := old.version;
  else v_activity := new.activity_id; v_version := new.version; end if;
  if not private.maintenance_on() and (
       exists (select 1 from public.activity_versions v
               where v.activity_id = v_activity and v.version = v_version
                 and v.review_status in ('approved','published','retired'))
       or (tg_op = 'UPDATE' and exists (
               select 1 from public.activity_versions v
               where v.activity_id = old.activity_id and v.version = old.version
                 and v.review_status in ('approved','published','retired')))) then
    raise exception 'activity version %/% is immutable once approved', v_activity, v_version
      using errcode = '42501';
  end if;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end $$;
create trigger activity_version_skills_frozen before insert or update or delete on public.activity_version_skills
  for each row execute function private.activity_version_children_frozen();
create trigger activity_version_locales_frozen before insert or update or delete on public.activity_version_locales
  for each row execute function private.activity_version_children_frozen();

------------------------------------------------------------------------------
-- 7. Assignments: published-only (D48), history and audit (docs/11 §9.3)
------------------------------------------------------------------------------
create function private.assignment_assignable() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_status public.review_status; v_home boolean;
begin
  if new.kind = 'activity' and (tg_op = 'INSERT'
       or (new.activity_id, new.activity_version) is distinct from (old.activity_id, old.activity_version)) then
    select v.review_status, v.suitable_for_home into v_status, v_home
    from public.activity_versions v
    where v.activity_id = new.activity_id and v.version = new.activity_version;
    if v_status is distinct from 'published' then
      raise exception 'activity version %/% is not published and cannot be assigned (D48)',
        new.activity_id, new.activity_version using errcode = '23514';
    end if;
    if new.place in ('home','both') and not v_home then
      raise exception 'activity version is not suitable for home' using errcode = '23514';
    end if;
  end if;
  if new.difficulty_locked and (tg_op = 'INSERT' or not old.difficulty_locked) then
    new.locked_by := coalesce((select auth.uid()), new.locked_by);
  end if;
  return new;
end $$;
create trigger assignments_assignable before insert or update on public.assignments
  for each row execute function private.assignment_assignable();

create function private.assignment_history() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_change text;
begin
  if tg_op = 'INSERT' then
    v_change := 'created';
  elsif new.status is distinct from old.status then
    v_change := case new.status
                  when 'paused'   then 'paused'
                  when 'ended'    then 'ended'
                  when 'replaced' then 'replaced'
                  when 'active'   then 'resumed' end;
  elsif new.difficulty_locked and not old.difficulty_locked then
    v_change := 'difficulty_locked';
  elsif old.difficulty_locked and not new.difficulty_locked then
    v_change := 'difficulty_unlocked';
  elsif (to_jsonb(new) - array['updated_at','updated_by','row_version'])
        is not distinct from (to_jsonb(old) - array['updated_at','updated_by','row_version']) then
    return null;
  else
    v_change := 'edited';
  end if;
  insert into public.assignment_history (center_id, assignment_id, child_id, change, changed_by, before, after)
  values (new.center_id, new.id, new.child_id, v_change, (select auth.uid()),
          case when tg_op = 'UPDATE' then to_jsonb(old) end, to_jsonb(new));
  perform private.write_audit(new.center_id, 'assignment.' || v_change, 'assignments', new.id::text,
                              new.child_id, '{}'::jsonb);
  return null;
end $$;
create trigger assignments_history after insert or update on public.assignments
  for each row execute function private.assignment_history();

------------------------------------------------------------------------------
-- 8. Releases (D26): observation must be releasable; snapshot frozen, only revoke.
------------------------------------------------------------------------------
create function private.release_rules() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    if new.kind = 'observation' and not exists (
         select 1 from public.observations o
         where o.id = new.observation_id and o.visibility = 'releasable' and o.removed_at is null) then
      raise exception 'only releasable observations can be released (FR-CP-08)' using errcode = '23514';
    end if;
    new.revoked_at := null; new.revoked_by := null;
    return new;
  end if;
  if (to_jsonb(new) - array['revoked_at','revoked_by']) is distinct from (to_jsonb(old) - array['revoked_at','revoked_by'])
     or old.revoked_at is not null then
    raise exception 'a release is frozen; release again instead' using errcode = '42501';
  end if;
  if new.revoked_at is not null then
    new.revoked_by := coalesce((select auth.uid()), new.revoked_by);
  end if;
  return new;
end $$;
create trigger releases_rules before insert or update on public.releases
  for each row execute function private.release_rules();

------------------------------------------------------------------------------
-- 9. Trial facts: typed copy of trial_result payloads (docs/11 §6.7)
------------------------------------------------------------------------------
create function private.result_event_trial_facts() returns trigger
language plpgsql security definer set search_path = '' as $$
declare p jsonb := new.payload; rt jsonb := new.payload->'responseTimeMs';
begin
  insert into public.trial_facts (event_id, center_id, child_id, session_id, primary_skill_id, context,
    is_free_practice, outcome, attempts, response_ms_first, response_ms_final, hints_used,
    highest_hint_level, assisted, independent, adult_assisted, error_type, device_time)
  values (new.event_id, new.center_id, new.child_id, new.session_id, new.primary_skill_id, new.context,
    new.is_free_practice, p->>'outcome', (p->>'attempts')::smallint,
    case jsonb_typeof(rt) when 'object' then (rt->>'first')::int when 'number' then (rt#>>'{}')::int end,
    case jsonb_typeof(rt) when 'object' then (rt->>'final')::int when 'number' then (rt#>>'{}')::int end,
    (p->>'hintsUsed')::smallint, (p->>'highestHintLevel')::smallint,
    (p->>'assisted')::boolean, (p->>'independent')::boolean, (p->>'adultAssisted')::boolean,
    p->>'errorType', new.device_time);
  return null;
end $$;
create trigger result_events_trial_facts after insert on public.result_events
  for each row when (new.event_type = 'trial_result')
  execute function private.result_event_trial_facts();

-- BK-060 · Publish pipeline: import of a repository content bundle (tool/content/BUNDLE_FORMAT.md)
-- into immutable activity versions (docs/12 §8.4 "Publish", §8.5 Gate G3; docs/11 §8.2; D28, D48).
--
-- 1. Activity IDs: the repository uses ACT-<NAME>-<nnnn> with letters, digits and '_' in the name
--    (ACT-ODD_OBJECT-0002, ACT-AUDIO_INSTRUCTIONS-0001); the first schema only took three letters.
--    Same pattern as tool/content/schemas/activity.v1.schema.json; builder IDs ACT-COG-5001 still fit.
-- 2. public.import_content_bundle(bundle): service role or an admin. Refuses a non-approved
--    review.status (FR-LIB-10, NFR-CONT-01) and TTS audio (NFR-CONT-04, D18) again (defence in
--    depth after tool/content/publish.py), assets without origin or licence (NFR-CONT-05) and a
--    different config for an existing activityId + version (FR-LIB-06). Writes media_assets,
--    content set (version), activity, activity_version in 'in_review' with skills and locales, one
--    content_reviews row and an audit row. The repository claim 'approved' is never trusted
--    (docs/18 §2.3): clinical approval and publication stay the W10 steps (review_activity).
--    Taxonomy (domains, skills, engines) is NOT created here: it must already exist.
--    The files themselves are uploaded to Storage by the caller (CI job / Edge Function,
--    bucket content-media, path = storagePath) [Unverified until that caller exists].
-- 3. public.review_content_set(...): the W10 review of a content set version (docs/18 §2.2:
--    "content sets are reviewed the same way"); an activity version cannot be approved before
--    its content set version (trigger in 20261206090700_triggers.sql), and until now no function
--    could approve a content set version. Content set versions are frozen once approved.

------------------------------------------------------------------------------
-- 1. Activity ID format
------------------------------------------------------------------------------
alter table public.activities drop constraint activities_id_check;
alter table public.activities add constraint activities_id_format
  check (id ~ '^ACT-[A-Z0-9_]+-[0-9]{4}$');

------------------------------------------------------------------------------
-- 2. Content set versions are immutable once approved (docs/11 §8.2, FR-LIB-06)
------------------------------------------------------------------------------
create function private.content_set_version_frozen() returns trigger
language plpgsql set search_path = '' as $$
begin
  if old.review_status in ('approved','published','retired') and not private.maintenance_on()
     and (new.content_set_id, new.version, new.items, new.scenes, new.paths)
         is distinct from (old.content_set_id, old.version, old.items, old.scenes, old.paths) then
    raise exception 'content set version %/% is immutable once approved; create a new version',
      old.content_set_id, old.version using errcode = '42501';
  end if;
  return new;
end $$;
create trigger content_set_versions_frozen before update on public.content_set_versions
  for each row execute function private.content_set_version_frozen();

------------------------------------------------------------------------------
-- 3. import_content_bundle
------------------------------------------------------------------------------
create function public.import_content_bundle(p_bundle jsonb)
returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_service    boolean := coalesce((select auth.jwt()) ->> 'role', '') = 'service_role';
  v_act        jsonb;
  v_cs         jsonb;
  v_assets     jsonb;
  v_id         text;
  v_ver        integer;
  v_sha        text;
  v_engine     text;
  v_domain     text;
  v_primary    text;
  v_secondary  jsonb;
  v_skill      text;
  v_level      text;
  v_locales    text[];
  v_loc        text;
  v_cs_id      text;
  v_cs_ver     integer;
  v_cs_old     public.content_set_versions%rowtype;
  v_existing   public.activity_versions%rowtype;
  v_ai         boolean;
  v_audio      text;
  v_instr      uuid;
  a            jsonb;
begin
  if not (v_service or private.has_role_anywhere('admin')) then
    raise exception 'not allowed' using errcode = '42501';
  end if;

  -- Shape (BUNDLE_FORMAT.md)
  if p_bundle is null or jsonb_typeof(p_bundle) <> 'object'
     or (p_bundle -> 'bundleFormat') is distinct from '1'::jsonb then
    raise exception 'unsupported bundle format (bundleFormat 1 expected)' using errcode = '22023';
  end if;
  v_act    := p_bundle -> 'activity';
  v_cs     := p_bundle -> 'contentSet';
  v_assets := p_bundle -> 'assets';
  v_id     := p_bundle ->> 'activityId';
  v_sha    := p_bundle ->> 'configSha256';
  if jsonb_typeof(v_act) is distinct from 'object'
     or v_id is null or v_id !~ '^ACT-[A-Z0-9_]+-[0-9]{4}$'
     or jsonb_typeof(p_bundle -> 'version') is distinct from 'number'
     or (v_act ->> 'activityId') is distinct from v_id
     or (v_act -> 'version') is distinct from (p_bundle -> 'version')
     or coalesce(v_sha, '') !~ '^[0-9a-f]{64}$'
     or jsonb_typeof(v_assets) is distinct from 'array'
     or jsonb_typeof(p_bundle -> 'texts') is distinct from 'object' then
    raise exception 'invalid bundle: activityId, version, configSha256, texts or assets' using errcode = '22023';
  end if;
  v_ver := (p_bundle ->> 'version')::integer;

  -- Publishing rules again on the server (FR-LIB-10, NFR-CONT-01, NFR-CONT-04, NFR-CONT-05)
  if (v_act -> 'review' ->> 'status') is distinct from 'approved' then
    raise exception 'activity %/% is not approved in the repository; only approved activities are published',
      v_id, v_ver using errcode = '23514';
  end if;
  if exists (select 1 from jsonb_array_elements(v_assets) x where x ->> 'audioOrigin' = 'tts') then
    raise exception 'activity %/% uses TTS audio; TTS is never published (D18, NFR-CONT-04)',
      v_id, v_ver using errcode = '23514';
  end if;
  if exists (select 1 from jsonb_array_elements(v_assets) x
             where coalesce(btrim(x ->> 'origin'), '') = '' or coalesce(btrim(x ->> 'licence'), '') = '') then
    raise exception 'every asset needs an origin and a licence note (NFR-CONT-05)' using errcode = '23514';
  end if;
  if exists (select 1 from jsonb_array_elements(v_assets) x
             where coalesce(x ->> 'storagePath', '') = '' or coalesce(x ->> 'file', '') = ''
                or coalesce(x ->> 'sha256', '') !~ '^[0-9a-f]{64}$') then
    raise exception 'every asset needs file, storagePath and sha256' using errcode = '22023';
  end if;

  -- One import of an activity at a time; versions are immutable (FR-LIB-06).
  perform pg_advisory_xact_lock(hashtext('import_content_bundle:' || v_id));
  select * into v_existing from public.activity_versions av
  where av.activity_id = v_id and av.version = v_ver;
  if v_existing.activity_id is not null then
    if v_existing.config_sha256 = v_sha and v_existing.config = v_act then
      return jsonb_build_object('status', 'unchanged', 'activityId', v_id, 'version', v_ver);
    end if;
    raise exception 'activity version %/% already exists with another config; versions are immutable, raise the version',
      v_id, v_ver using errcode = '42501';
  end if;
  if exists (select 1 from public.activities ac where ac.id = v_id and ac.center_id is not null) then
    raise exception 'activity % belongs to a center; the repository only publishes to the global library', v_id
      using errcode = '22023';
  end if;

  -- Locales and their texts (D17)
  select array_agg(x order by x) into v_locales from jsonb_array_elements_text(v_act -> 'locales') x;
  if v_locales is null or not (v_locales <@ array['ar','en']) then
    raise exception 'invalid locales' using errcode = '22023';
  end if;
  foreach v_loc in array v_locales loop
    if jsonb_typeof(p_bundle -> 'texts' -> v_loc) is distinct from 'object' then
      raise exception 'texts missing for locale %', v_loc using errcode = '22023';
    end if;
  end loop;

  -- Taxonomy must exist in the backend (docs/03, engines registry)
  v_engine  := v_act ->> 'engineId';
  v_domain  := v_act ->> 'domain';
  v_primary := v_act -> 'targetSkills' ->> 'primary';
  v_secondary := case when jsonb_typeof(v_act -> 'targetSkills' -> 'secondary') = 'array'
                      then v_act -> 'targetSkills' -> 'secondary' else '[]'::jsonb end;
  v_level   := v_act ->> 'developmentalLevel';
  if not exists (select 1 from public.engines e where e.id = v_engine and e.status = 'available') then
    raise exception 'engine % is not available in the backend', v_engine using errcode = '22023';
  end if;
  if not exists (select 1 from public.domains d where d.code = v_domain) then
    raise exception 'unknown domain %', v_domain using errcode = '22023';
  end if;
  if v_primary is null then
    raise exception 'a primary skill is required' using errcode = '22023';
  end if;
  for v_skill in select v_primary union all select jsonb_array_elements_text(v_secondary) loop
    if not exists (select 1 from public.skills s where s.id = v_skill) then
      raise exception 'unknown skill %', v_skill using errcode = '22023';
    end if;
  end loop;
  if v_level is not null and not exists (select 1 from public.developmental_levels l where l.id = v_level) then
    raise exception 'unknown developmental level %', v_level using errcode = '22023';
  end if;

  -- Content set version: inserted once, never changed (FR-LIB-06)
  v_cs_id := v_act -> 'contentRef' ->> 'contentSetId';
  if v_cs_id is not null then
    if jsonb_typeof(v_cs) is distinct from 'object' or (v_cs ->> 'contentSetId') is distinct from v_cs_id
       or jsonb_typeof(v_cs -> 'version') is distinct from 'number'
       or jsonb_typeof(v_cs -> 'items') is distinct from 'array' then
      raise exception 'the bundle content set does not match activity.contentRef' using errcode = '22023';
    end if;
    v_cs_ver := (v_cs ->> 'version')::integer;
    if exists (select 1 from public.content_sets cs where cs.id = v_cs_id and cs.center_id is not null) then
      raise exception 'content set % belongs to a center', v_cs_id using errcode = '22023';
    end if;
    insert into public.content_sets (id) values (v_cs_id) on conflict (id) do nothing;
    select * into v_cs_old from public.content_set_versions cv
    where cv.content_set_id = v_cs_id and cv.version = v_cs_ver;
    if v_cs_old.content_set_id is null then
      insert into public.content_set_versions (content_set_id, version, items, scenes, paths, review_status)
      values (v_cs_id, v_cs_ver, v_cs -> 'items', nullif(v_cs -> 'scenes', 'null'::jsonb),
              nullif(v_cs -> 'paths', 'null'::jsonb), 'in_review');
    elsif (v_cs_old.items, v_cs_old.scenes, v_cs_old.paths)
          is distinct from (v_cs -> 'items', nullif(v_cs -> 'scenes', 'null'::jsonb), nullif(v_cs -> 'paths', 'null'::jsonb)) then
      raise exception 'content set version %/% already exists with other items; raise its version', v_cs_id, v_cs_ver
        using errcode = '42501';
    end if;
  elsif v_cs is not null and v_cs <> 'null'::jsonb then
    raise exception 'the bundle has a content set but the activity has no contentRef.contentSetId' using errcode = '22023';
  end if;

  -- Media assets: content-addressed (storagePath = global/<sha256>.<ext>, DB §13), one row per file
  for a in select x from jsonb_array_elements(v_assets) x loop
    insert into public.media_assets (bucket, path, kind, locale, audio_origin, origin_note, licence_note, bytes, sha256)
    values ('content-media', a ->> 'storagePath', a ->> 'kind', a ->> 'locale', a ->> 'audioOrigin',
            a ->> 'origin', a ->> 'licence', (a ->> 'bytes')::integer, a ->> 'sha256')
    on conflict (bucket, path) do nothing;
    if not exists (select 1 from public.media_assets m
                   where m.bucket = 'content-media' and m.path = a ->> 'storagePath'
                     and m.sha256 = a ->> 'sha256' and m.center_id is null) then
      raise exception 'asset % is already stored with another hash', a ->> 'storagePath' using errcode = '42501';
    end if;
  end loop;
  select coalesce(bool_or((x ->> 'aiGenerated')::boolean), false) into v_ai from jsonb_array_elements(v_assets) x;

  -- Activity and its immutable version, in review (never trusted as approved, docs/18 §2.3)
  insert into public.activities (id) values (v_id) on conflict (id) do nothing;
  insert into public.activity_versions (activity_id, version, center_id, schema_version, engine_id, domain_code,
                                        developmental_level_id, difficulty_label, locales, content_set_id,
                                        content_set_version, config, config_sha256, review_status,
                                        ai_generated, authored_by_ref)
  values (v_id, v_ver, null, coalesce((v_act ->> 'schemaVersion')::integer, 1), v_engine, v_domain,
          v_level, v_act ->> 'difficulty', v_locales, v_cs_id, v_cs_ver,
          v_act, v_sha, 'in_review', v_ai, 'repo:' || v_id);
  insert into public.activity_version_skills (activity_id, version, skill_id, role)
  values (v_id, v_ver, v_primary, 'primary');
  for v_skill in select jsonb_array_elements_text(v_secondary) loop
    if v_skill <> v_primary then
      insert into public.activity_version_skills (activity_id, version, skill_id, role)
      values (v_id, v_ver, v_skill, 'secondary') on conflict do nothing;
    end if;
  end loop;
  foreach v_loc in array v_locales loop
    v_audio := v_act -> 'instructions' -> v_loc ->> 'audio';
    v_instr := null;
    if v_audio is not null then
      select m.id into v_instr
      from jsonb_array_elements(v_assets) x
      join public.media_assets m on m.bucket = 'content-media' and m.path = x ->> 'storagePath'
      where x ->> 'file' = v_audio
      limit 1;
      if v_instr is null then
        raise exception 'instruction audio % is not among the bundle assets', v_audio using errcode = '22023';
      end if;
    end if;
    insert into public.activity_version_locales (activity_id, version, locale, texts, instruction_audio_id, has_tts)
    values (v_id, v_ver, v_loc, p_bundle -> 'texts' -> v_loc, v_instr, false);
  end loop;

  insert into public.content_reviews (activity_id, version, from_status, to_status, reviewer_role,
                                      checklist, actor_id, comment)
  values (v_id, v_ver, 'draft', 'in_review', null, '{}'::jsonb, (select auth.uid()),
          'imported from repository bundle');
  perform private.write_audit(null, 'content.imported', 'activity_versions', v_id || '/' || v_ver, null,
            jsonb_build_object('engine', v_engine, 'configSha256', v_sha, 'contentSet', v_cs_id,
                               'contentSetVersion', v_cs_ver, 'assets', jsonb_array_length(v_assets),
                               'aiGenerated', v_ai),
            null, case when v_service then 'edge_function' else 'dashboard' end);
  return jsonb_build_object('status', 'imported', 'activityId', v_id, 'version', v_ver);
end $$;

------------------------------------------------------------------------------
-- 4. review_content_set: W10 review of a content set version (docs/18 §2.2, same roles as
--    review_activity: a specialist approves, an admin publishes).
------------------------------------------------------------------------------
create function public.review_content_set(p_set text, p_version integer, p_to public.review_status,
                                          p_comment text default null)
returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  v        public.content_set_versions%rowtype;
  v_center uuid;
  v_need   public.app_role;
begin
  select * into v from public.content_set_versions cv
  where cv.content_set_id = p_set and cv.version = p_version for update;
  if v.content_set_id is null then
    raise exception 'unknown content set version' using errcode = '22023';
  end if;

  if (v.review_status, p_to) in (('in_review','approved'), ('in_review','changes_requested'),
                                 ('approved','changes_requested'), ('changes_requested','in_review')) then
    v_need := 'specialist';
  elsif (v.review_status, p_to) in (('approved','published'), ('published','retired')) then
    v_need := 'admin';
  else
    raise exception 'review status cannot move from % to % here', v.review_status, p_to using errcode = '23514';
  end if;

  select cs.center_id into v_center from public.content_sets cs where cs.id = p_set;
  if not (case when v_center is null then private.has_role_anywhere(v_need)
               else private.has_role(v_center, v_need) end) then
    raise exception 'not allowed' using errcode = '42501';
  end if;

  update public.content_set_versions
     set review_status = p_to,
         published_at  = case when p_to = 'published' then now() else published_at end
   where content_set_id = p_set and version = p_version;

  perform private.write_audit(v_center,
            case when p_to = 'published' then 'content.published' else 'content.status_changed' end,
            'content_set_versions', p_set || '/' || p_version, null,
            jsonb_build_object('from', v.review_status, 'to', p_to, 'comment', p_comment), null, 'dashboard');
end $$;

revoke all on function private.content_set_version_frozen() from public, anon, authenticated;
revoke all on function
  public.import_content_bundle(jsonb),
  public.review_content_set(text, integer, public.review_status, text)
  from public, anon;
grant execute on function
  public.import_content_bundle(jsonb),
  public.review_content_set(text, integer, public.review_status, text)
  to authenticated, service_role;

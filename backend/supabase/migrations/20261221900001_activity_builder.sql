-- BK-092 · Activity builder in the dashboard (D28 later option; docs/18 §2, D48, NFR-SAFE-08).
-- The builder writes the same schema as content/ (BK-053) into activity_versions as a
-- 'draft' with authored_by_ref = 'builder:<uid>'. From there the W10 review applies:
-- draft -> in_review (author or admin) -> approved by a specialist who is NOT the author
-- (docs/18 §2, NFR-CONT-01) -> published by an admin. Only published versions are assignable.
-- Builder activity IDs: ACT-<domain>-<nnnn> from 5001 [Assumption]: the repository files
-- use other names and ranges.

-- Authors see their own drafts (specialists otherwise see no drafts, rls_policies).
create policy builder_author_reads_own_drafts on public.activity_versions
  for select to authenticated
  using (review_status = 'draft' and authored_by_ref = 'builder:' || (select auth.uid())::text);

------------------------------------------------------------------------------
-- builder_save_draft: one new activity, version 1, in draft.
------------------------------------------------------------------------------
create function public.builder_save_draft(p_center uuid, p_engine text, p_domain text, p_primary text,
                                          p_secondary text[], p_config jsonb, p_texts jsonb,
                                          p_content_set text, p_difficulty text default null,
                                          p_home boolean default true, p_ai boolean default false)
returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_n        integer := 5001;
  v_id       text;
  v_locales  text[];
  v_config   jsonb;
  v_loc      text;
  v_skill    text;
  v_cs_ver   integer;
begin
  if not (private.has_role(p_center, 'specialist') or private.has_role(p_center, 'admin')) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_domain !~ '^[A-Z]{3}$' or split_part(p_primary, '.', 1) <> p_domain
     or p_config ->> 'engineId' is distinct from p_engine
     or not exists (select 1 from public.engines e where e.id = p_engine and e.status = 'available')
     or (p_engine, p_primary) not in (select es.engine_id, es.skill_id from public.engine_skills es) then
    raise exception 'invalid builder activity' using errcode = '22023';
  end if;
  select array_agg(x order by x) into v_locales from jsonb_array_elements_text(p_config -> 'locales') x;
  if v_locales is null or not (v_locales <@ array['ar','en']) then
    raise exception 'invalid locales' using errcode = '22023';
  end if;
  foreach v_loc in array v_locales loop
    if coalesce(btrim(p_texts -> v_loc ->> 'title'), '') = '' then
      raise exception 'every declared locale needs a title' using errcode = '22023';
    end if;
  end loop;

  -- Serialise ID allocation per domain within the transaction.
  perform pg_advisory_xact_lock(hashtext('builder_activity_id:' || p_domain));
  while exists (select 1 from public.activities a where a.id = format('ACT-%s-%s', p_domain, lpad(v_n::text, 4, '0'))) loop
    v_n := v_n + 1;
  end loop;
  if v_n > 9999 then
    raise exception 'no builder activity ID left for %', p_domain using errcode = '22023';
  end if;
  v_id := format('ACT-%s-%s', p_domain, lpad(v_n::text, 4, '0'));

  v_config := p_config || jsonb_build_object(
    'activityId', v_id, 'version', 1,
    'review', jsonb_build_object('status', 'draft', 'approvedBy', null, 'date', null,
                                 'note', 'Made with the dashboard activity builder (BK-092).'));
  select max(cs.version) into v_cs_ver from public.content_set_versions cs where cs.content_set_id = p_content_set;

  insert into public.activities (id, center_id) values (v_id, p_center);
  insert into public.activity_versions (activity_id, version, center_id, schema_version, engine_id, domain_code,
                                        difficulty_label, locales, suitable_for_home, content_set_id,
                                        content_set_version, config, config_sha256, review_status,
                                        ai_generated, authored_by_ref)
  values (v_id, 1, p_center, coalesce((p_config ->> 'schemaVersion')::integer, 1), p_engine, p_domain,
          p_difficulty, v_locales, coalesce(p_home, true),
          case when v_cs_ver is null then null else p_content_set end, v_cs_ver,
          v_config, encode(sha256(convert_to(v_config::text, 'UTF8')), 'hex'), 'draft',
          coalesce(p_ai, false), 'builder:' || (select auth.uid())::text);
  insert into public.activity_version_skills (activity_id, version, skill_id, role)
  values (v_id, 1, p_primary, 'primary');
  foreach v_skill in array coalesce(p_secondary, array[]::text[]) loop
    if v_skill <> p_primary and exists (select 1 from public.skills s where s.id = v_skill) then
      insert into public.activity_version_skills (activity_id, version, skill_id, role)
      values (v_id, 1, v_skill, 'secondary') on conflict do nothing;
    end if;
  end loop;
  foreach v_loc in array v_locales loop
    insert into public.activity_version_locales (activity_id, version, locale, texts)
    values (v_id, 1, v_loc, p_texts -> v_loc);
  end loop;

  perform private.write_audit(p_center, 'content.builder_draft_saved', 'activity_versions', v_id || '/1', null,
            jsonb_build_object('engine', p_engine, 'aiGenerated', coalesce(p_ai, false)), null, 'dashboard');
  return jsonb_build_object('activityId', v_id, 'version', 1);
end $$;

------------------------------------------------------------------------------
-- builder_submit_for_review: draft -> in_review by the author (or an admin of the center).
------------------------------------------------------------------------------
create function public.builder_submit_for_review(p_activity text, p_version integer)
returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  v public.activity_versions%rowtype;
begin
  select * into v from public.activity_versions av
  where av.activity_id = p_activity and av.version = p_version for update;
  if v.activity_id is null or v.authored_by_ref is null or v.authored_by_ref not like 'builder:%' then
    raise exception 'unknown builder version' using errcode = '22023';
  end if;
  if not (v.authored_by_ref = 'builder:' || (select auth.uid())::text
          or (v.center_id is not null and private.has_role(v.center_id, 'admin'))) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if v.review_status <> 'draft' then
    raise exception 'review status cannot move from % to in_review here', v.review_status using errcode = '23514';
  end if;
  update public.activity_versions set review_status = 'in_review'
   where activity_id = p_activity and version = p_version;
  insert into public.content_reviews (activity_id, version, from_status, to_status, checklist, actor_id)
  values (p_activity, p_version, 'draft', 'in_review', '{}'::jsonb, (select auth.uid()));
  perform private.write_audit(v.center_id, 'content.status_changed', 'activity_versions',
            p_activity || '/' || p_version, null,
            jsonb_build_object('from', 'draft', 'to', 'in_review'), null, 'dashboard');
end $$;

------------------------------------------------------------------------------
-- review_activity (20261206090800_rpc.sql) with one more rule: the author of a builder
-- version never approves it (docs/18 §2 "Author ≠ clinical approver", NFR-CONT-01).
------------------------------------------------------------------------------
create or replace function public.review_activity(p_activity text, p_version integer, p_to public.review_status,
                                       p_comment text default null, p_checklist jsonb default '{}'::jsonb,
                                       p_reviewer_role text default null)
returns void
language plpgsql volatile security definer set search_path = '' as $$
declare
  v public.activity_versions%rowtype;
  v_need public.app_role;
begin
  select * into v from public.activity_versions av
  where av.activity_id = p_activity and av.version = p_version for update;
  if v.activity_id is null then
    raise exception 'unknown activity version' using errcode = '22023';
  end if;

  if (v.review_status, p_to) in (('in_review','approved'), ('in_review','changes_requested'),
                                 ('approved','changes_requested')) then
    v_need := 'specialist';     -- clinical approval is never an admin act alone (docs/18 §3)
  elsif (v.review_status, p_to) in (('approved','published'), ('published','retired')) then
    v_need := 'admin';
  else
    raise exception 'review status cannot move from % to % here', v.review_status, p_to using errcode = '23514';
  end if;

  if not (case when v.center_id is null then private.has_role_anywhere(v_need)
               else private.has_role(v.center_id, v_need) end) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_to = 'approved' and v.authored_by_ref = 'builder:' || (select auth.uid())::text then
    raise exception 'the author cannot approve own content' using errcode = '42501';
  end if;

  update public.activity_versions
     set review_status = p_to,
         approved_by  = case when p_to = 'approved'  then (select auth.uid()) else approved_by end,
         approved_at  = case when p_to = 'approved'  then now() else approved_at end,
         published_by = case when p_to = 'published' then (select auth.uid()) else published_by end,
         published_at = case when p_to = 'published' then now() else published_at end
   where activity_id = p_activity and version = p_version;

  insert into public.content_reviews (activity_id, version, from_status, to_status, reviewer_role,
                                      checklist, actor_id, comment)
  values (p_activity, p_version, v.review_status, p_to,
          coalesce(p_reviewer_role, case when v_need = 'admin' then 'publisher' else 'clinical' end),
          coalesce(p_checklist, '{}'::jsonb), (select auth.uid()), p_comment);

  perform private.write_audit(v.center_id,
            case when p_to = 'published' then 'content.published' else 'content.status_changed' end,
            'activity_versions', p_activity || '/' || p_version, null,
            jsonb_build_object('from', v.review_status, 'to', p_to), null, 'dashboard');
end $$;

revoke all on function
  public.builder_save_draft(uuid, text, text, text, text[], jsonb, jsonb, text, text, boolean, boolean),
  public.builder_submit_for_review(text, integer)
  from public, anon;
grant execute on function
  public.builder_save_draft(uuid, text, text, text, text[], jsonb, jsonb, text, text, boolean, boolean),
  public.builder_submit_for_review(text, integer)
  to authenticated, service_role;

-- BK-036 · Storage buckets and policies (docs/11 §13). Uses the real Supabase `storage`
-- schema; local runs use tests/stubs/supabase_stubs.sql. [Unverified on real Supabase]
-- Writes go through the service role only (publish import, export job), so there are
-- no insert/update policies for API users. No bucket for child photos, voice or video.

insert into storage.buckets (id, name, public) values
  ('content-media',   'content-media',   false),
  ('content-drafts',  'content-drafts',  false),
  ('consent-texts',   'consent-texts',   false),
  ('exports',         'exports',         false)
on conflict (id) do nothing;

-- Published media: first folder is 'global' or a center the caller belongs to.
create policy members_read_content_media on storage.objects
  for select to authenticated
  using (bucket_id = 'content-media' and (
           (storage.foldername(name))[1] = 'global'
        or exists (select 1 from public.memberships m
                   where m.user_id = (select auth.uid()) and m.revoked_at is null
                     and m.center_id::text = (storage.foldername(name))[1])));

-- Drafts under review: staff (specialists, admins) of that center or any staff for 'global'.
create policy staff_read_content_drafts on storage.objects
  for select to authenticated
  using (bucket_id = 'content-drafts' and (
           ((storage.foldername(name))[1] = 'global'
             and (private.has_role_anywhere('specialist') or private.has_role_anywhere('admin')))
        or exists (select 1 from public.memberships m
                   where m.user_id = (select auth.uid()) and m.revoked_at is null
                     and m.role in ('specialist','admin')
                     and m.center_id::text = (storage.foldername(name))[1])));

create policy members_read_consent_texts on storage.objects
  for select to authenticated
  using (bucket_id = 'consent-texts' and (
           (storage.foldername(name))[1] = 'global'
        or exists (select 1 from public.memberships m
                   where m.user_id = (select auth.uid()) and m.revoked_at is null
                     and m.center_id::text = (storage.foldername(name))[1])));

-- Exports: no select policy; files are handed out as short-lived signed URLs created by a
-- server function that checks access and writes audit (docs/11 §13, NFR-SEC-12).

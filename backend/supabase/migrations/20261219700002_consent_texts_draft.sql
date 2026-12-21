-- BK-079 · Privacy policy and consent texts, version 2027-01-draft-1 (ar, en).
-- Source files: docs/legal/<purpose>/2027-01-draft-1/<locale>.md; body_sha256 is the SHA-256 of
-- the file bytes as committed (LF), checked by .github/workflows/security.yml. The files are
-- uploaded to the private bucket 'consent-texts' at body_path.
-- DRAFT – needs legal review [Assumption – pending D7]: the rows stay unpublished
-- (published_at null), so no guardian can consent to them yet. After written legal sign-off the
-- service role publishes the signed-off version (published texts are immutable).
insert into public.consent_texts (center_id, purpose, version, locale, body_path, body_sha256, published_at) values
  (null, 'privacy_policy', '2027-01-draft-1', 'ar', 'global/privacy_policy/2027-01-draft-1/ar.md',
   'd64577c9668fd0a01d76af3b51454d6b899a750ffed8e9c121105b5fa8f6f516', null),
  (null, 'privacy_policy', '2027-01-draft-1', 'en', 'global/privacy_policy/2027-01-draft-1/en.md',
   '1f395b2b3dec922bffdc5893fb345b4665e58074b655c0c6fc92448b79dab81b', null),
  (null, 'processing_play_data', '2027-01-draft-1', 'ar', 'global/processing_play_data/2027-01-draft-1/ar.md',
   '6d30d12b371b128abebf4f64ffcb124784d51322284dd0662a96a6abfd48057b', null),
  (null, 'processing_play_data', '2027-01-draft-1', 'en', 'global/processing_play_data/2027-01-draft-1/en.md',
   'f36cf2a0b86a0a1d099e61b3061c249ec0ecf5fb36b45955fdf19c6d928ea282', null)
on conflict do nothing;

-- BK-036 · Seed data. FICTIONAL ONLY (NFR-PRIV-11, CLAUDE.md §2): every person, child,
-- center and e-mail address below is invented. E-mail domain: example.test (reserved).
-- Fixed UUIDs so tests can refer to them (tests/sql/00_framework.sql, tests.u()).
-- Runs as the database owner (supabase db reset / tests/run_local.sh).
-- [Unverified] Inserting into auth.users with only id + email works on the local stub;
-- on a real local Supabase stack, create users through the Auth admin API instead if it fails.

-- People -------------------------------------------------------------------
insert into auth.users (id, email) values
  ('00000000-0000-4000-a000-000000000001', 'admin.a@example.test'),
  ('00000000-0000-4000-a000-000000000002', 'specialist.one@example.test'),
  ('00000000-0000-4000-a000-000000000003', 'specialist.two@example.test'),
  ('00000000-0000-4000-a000-000000000004', 'guardian.one@example.test'),
  ('00000000-0000-4000-a000-000000000005', 'guardian.two@example.test'),
  ('00000000-0000-4000-a000-000000000006', 'admin.b@example.test'),
  ('00000000-0000-4000-a000-000000000007', 'specialist.b@example.test'),
  ('00000000-0000-4000-a000-000000000008', 'no.role@example.test'),
  ('00000000-0000-4000-a000-000000000009', 'specialist.three@example.test');

insert into public.profiles (id, display_name, ui_locale) values
  ('00000000-0000-4000-a000-000000000001', 'Fictional Admin A',        'en'),
  ('00000000-0000-4000-a000-000000000002', 'Fictional Specialist One', 'ar'),
  ('00000000-0000-4000-a000-000000000003', 'Fictional Specialist Two', 'ar'),
  ('00000000-0000-4000-a000-000000000004', 'Fictional Guardian One',   'ar'),
  ('00000000-0000-4000-a000-000000000005', 'Fictional Guardian Two',   'en'),
  ('00000000-0000-4000-a000-000000000006', 'Fictional Admin B',        'en'),
  ('00000000-0000-4000-a000-000000000007', 'Fictional Specialist B',   'ar'),
  ('00000000-0000-4000-a000-000000000008', 'Fictional No Role',        'ar'),
  ('00000000-0000-4000-a000-000000000009', 'Fictional Specialist Three','ar');

-- Centers ------------------------------------------------------------------
insert into public.centers (id, name) values
  ('00000000-0000-4000-c000-00000000000a', 'Fictional Center A'),
  ('00000000-0000-4000-c000-00000000000b', 'Fictional Center B');
insert into public.center_settings (center_id) values
  ('00000000-0000-4000-c000-00000000000a'), ('00000000-0000-4000-c000-00000000000b');

insert into public.memberships (center_id, user_id, role) values
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-a000-000000000001', 'admin'),
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-a000-000000000002', 'specialist'),
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-a000-000000000003', 'specialist'),
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-a000-000000000009', 'specialist'),
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-a000-000000000004', 'guardian'),
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-a000-000000000005', 'guardian'),
  ('00000000-0000-4000-c000-00000000000b', '00000000-0000-4000-a000-000000000006', 'admin'),
  ('00000000-0000-4000-c000-00000000000b', '00000000-0000-4000-a000-000000000007', 'specialist');

-- Children (fictional nicknames) ------------------------------------------
insert into public.children (id, center_id, display_name, birth_year, birth_month, content_locale, created_by) values
  ('00000000-0000-4000-b000-000000000001', '00000000-0000-4000-c000-00000000000a', 'Fictional Child Nour',  2019, 3, 'ar', '00000000-0000-4000-a000-000000000001'),
  ('00000000-0000-4000-b000-000000000002', '00000000-0000-4000-c000-00000000000a', 'Fictional Child Salma', 2020, 7, 'ar', '00000000-0000-4000-a000-000000000001'),
  ('00000000-0000-4000-b000-000000000003', '00000000-0000-4000-c000-00000000000b', 'Fictional Child Omar',  2018, 11, 'en', '00000000-0000-4000-a000-000000000006');

insert into public.child_admin_notes (child_id, center_id, note) values
  ('00000000-0000-4000-b000-000000000001', '00000000-0000-4000-c000-00000000000a', 'Fictional note: paper consent kept in file A-1.');

insert into public.guardian_links (center_id, child_id, guardian_user_id, linked_by) values
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', '00000000-0000-4000-a000-000000000004', '00000000-0000-4000-a000-000000000001'),
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000002', '00000000-0000-4000-a000-000000000005', '00000000-0000-4000-a000-000000000001');

-- Specialist One: Nour + Salma; Specialist Three: Nour (D40 shared tablet); Specialist Two: none.
insert into public.case_assignments (center_id, child_id, specialist_user_id, assigned_by) values
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', '00000000-0000-4000-a000-000000000002', '00000000-0000-4000-a000-000000000001'),
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000002', '00000000-0000-4000-a000-000000000002', '00000000-0000-4000-a000-000000000001'),
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', '00000000-0000-4000-a000-000000000009', '00000000-0000-4000-a000-000000000001'),
  ('00000000-0000-4000-c000-00000000000b', '00000000-0000-4000-b000-000000000003', '00000000-0000-4000-a000-000000000007', '00000000-0000-4000-a000-000000000006');

-- Consent: Guardian One consents for Nour; Salma has no consent yet. Text is a placeholder [Assumption – pending D7].
insert into public.consent_texts (id, center_id, purpose, version, locale, body_path, body_sha256, published_at) values
  ('00000000-0000-4000-d000-000000000001', null, 'processing_play_data', '2027-01-placeholder', 'ar',
   'global/processing_play_data/2027-01-placeholder/ar.md', repeat('a', 64), now()),
  ('00000000-0000-4000-d000-000000000002', null, 'processing_play_data', '2027-01-placeholder', 'en',
   'global/processing_play_data/2027-01-placeholder/en.md', repeat('b', 64), now());
insert into public.consent_records (center_id, child_id, guardian_user_id, consent_text_id, action, recorded_by) values
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', '00000000-0000-4000-a000-000000000004',
   '00000000-0000-4000-d000-000000000001', 'given', '00000000-0000-4000-a000-000000000004');

-- Content (global library) --------------------------------------------------
insert into public.domains (code, display_order) values ('COG', 1), ('LAN', 2);
insert into public.skills (id, domain_code, display_order) values ('COG.MEM', 'COG', 1), ('COG.ATT', 'COG', 2), ('LAN.VOC', 'LAN', 1);
insert into public.engines (id, family, config_schema_version, status) values
  ('ENG.MEMORY_CARDS', 'F2', 1, 'available'), ('ENG.PICTURE_CHOICE', 'F1', 1, 'available');
insert into public.engine_skills values ('ENG.MEMORY_CARDS', 'COG.MEM'), ('ENG.PICTURE_CHOICE', 'LAN.VOC');
insert into public.media_assets (id, bucket, path, kind, locale, audio_origin, origin_note, licence_note, sha256) values
  ('00000000-0000-4000-e000-000000000001', 'content-media', 'global/instr-mem-ar.m4a', 'audio', 'ar', 'recorded',
   'Fictional recording session', 'Owned by the center (fictional)', repeat('c', 64)),
  ('00000000-0000-4000-e000-000000000002', 'content-drafts', 'global/instr-tts-ar.m4a', 'audio', 'ar', 'tts',
   'TTS draft', null, repeat('d', 64));

insert into public.activities (id) values ('ACT-MEM-0001'), ('ACT-MEM-0002'), ('ACT-LAN-0001');

-- Versions start in_review (the import never inserts approved rows), then move through the lifecycle.
insert into public.activity_versions (activity_id, version, schema_version, engine_id, domain_code, locales,
                                      suitable_for_home, config, config_sha256, review_status) values
  ('ACT-MEM-0001', 1, 1, 'ENG.MEMORY_CARDS',   'COG', array['ar','en'], true, '{"engineParams":{"pairs":3}}', repeat('1', 64), 'in_review'),
  ('ACT-MEM-0001', 2, 1, 'ENG.MEMORY_CARDS',   'COG', array['ar','en'], true, '{"engineParams":{"pairs":4}}', repeat('2', 64), 'in_review'),
  ('ACT-MEM-0002', 1, 1, 'ENG.MEMORY_CARDS',   'COG', array['ar'],      true, '{"engineParams":{"pairs":2}}', repeat('3', 64), 'in_review'),
  ('ACT-LAN-0001', 1, 1, 'ENG.PICTURE_CHOICE', 'LAN', array['ar','en'], true, '{"engineParams":{"options":3}}', repeat('4', 64), 'in_review');
insert into public.activity_version_skills values
  ('ACT-MEM-0001', 1, 'COG.MEM', 'primary'), ('ACT-MEM-0001', 1, 'COG.ATT', 'secondary'),
  ('ACT-MEM-0001', 2, 'COG.MEM', 'primary'),
  ('ACT-MEM-0002', 1, 'COG.MEM', 'primary'),
  ('ACT-LAN-0001', 1, 'LAN.VOC', 'primary');
insert into public.activity_version_locales (activity_id, version, locale, texts, instruction_audio_id) values
  ('ACT-MEM-0001', 1, 'ar', '{"objective":"key.mem.objective"}', '00000000-0000-4000-e000-000000000001'),
  ('ACT-MEM-0001', 1, 'en', '{"objective":"key.mem.objective"}', null),
  ('ACT-MEM-0001', 2, 'ar', '{"objective":"key.mem.objective"}', null),
  ('ACT-MEM-0001', 2, 'en', '{"objective":"key.mem.objective"}', null),
  ('ACT-MEM-0002', 1, 'ar', '{"objective":"key.mem2.objective"}', null),
  ('ACT-LAN-0001', 1, 'ar', '{"objective":"key.lan.objective"}', null),
  ('ACT-LAN-0001', 1, 'en', '{"objective":"key.lan.objective"}', null);

-- ACT-MEM-0001 v1 and ACT-LAN-0001 v1: published. ACT-MEM-0001 v2: approved, not published (D48).
-- ACT-MEM-0002 v1: stays in_review.
update public.activity_versions
   set review_status = 'approved', approved_by = '00000000-0000-4000-a000-000000000002', approved_at = now()
 where (activity_id, version) in (('ACT-MEM-0001', 1), ('ACT-MEM-0001', 2), ('ACT-LAN-0001', 1));
update public.activity_versions
   set review_status = 'published', published_by = '00000000-0000-4000-a000-000000000001', published_at = now()
 where (activity_id, version) in (('ACT-MEM-0001', 1), ('ACT-LAN-0001', 1));

insert into public.reward_definitions (id, kind, milestone_rule) values
  ('RWD-STAR-FIRST', 'badge', '{"activitiesCompleted":1}');

-- Plan, goal, assignments for Nour (written by Specialist One) ---------------
insert into public.plans (id, center_id, child_id, status, created_by) values
  ('00000000-0000-4000-f000-000000000001', '00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', 'active', '00000000-0000-4000-a000-000000000002');
insert into public.goals (id, center_id, plan_id, child_id, skill_id, clinical_text, created_by) values
  ('00000000-0000-4000-f000-000000000011', '00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-f000-000000000001',
   '00000000-0000-4000-b000-000000000001', 'COG.MEM', 'Fictional goal text', '00000000-0000-4000-a000-000000000002');
insert into public.assignments (id, center_id, child_id, plan_id, goal_id, kind, activity_id, activity_version, place, created_by) values
  ('00000000-0000-4000-f000-000000000021', '00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001',
   '00000000-0000-4000-f000-000000000001', '00000000-0000-4000-f000-000000000011', 'activity', 'ACT-MEM-0001', 1, 'home',
   '00000000-0000-4000-a000-000000000002'),
  ('00000000-0000-4000-f000-000000000022', '00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001',
   '00000000-0000-4000-f000-000000000001', '00000000-0000-4000-f000-000000000011', 'activity', 'ACT-MEM-0001', 1, 'center',
   '00000000-0000-4000-a000-000000000002');

-- Plan for Salma (no consent) so ingest tests can show the consent gate.
insert into public.plans (id, center_id, child_id, status, created_by) values
  ('00000000-0000-4000-f000-000000000002', '00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000002', 'active', '00000000-0000-4000-a000-000000000002');
insert into public.assignments (id, center_id, child_id, plan_id, skill_id, kind, activity_id, activity_version, place, created_by) values
  ('00000000-0000-4000-f000-000000000023', '00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000002',
   '00000000-0000-4000-f000-000000000002', 'COG.MEM', 'activity', 'ACT-MEM-0001', 1, 'both', '00000000-0000-4000-a000-000000000002');

-- Clinical records for Nour
insert into public.observations (id, center_id, child_id, skill_id, context, visibility, observed_on, body, author_id) values
  ('00000000-0000-4000-f000-000000000031', '00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001',
   'COG.MEM', 'center_session', 'private', '2027-01-10', 'Fictional private observation', '00000000-0000-4000-a000-000000000002'),
  ('00000000-0000-4000-f000-000000000032', '00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001',
   'COG.MEM', 'center_session', 'releasable', '2027-01-11', 'Fictional releasable observation', '00000000-0000-4000-a000-000000000002');
insert into public.developmental_profile_entries (center_id, child_id, skill_id, kind, note, author_id) values
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', 'COG.MEM', 'strength', 'Fictional note', '00000000-0000-4000-a000-000000000002');
insert into public.assessment_records (center_id, child_id, assessed_on, assessment_type, summary, author_id) values
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', '2027-01-05', 'fictional_intake', 'Fictional summary', '00000000-0000-4000-a000-000000000002');
insert into public.staff_suggestions (center_id, child_id, kind, skill_id) values
  ('00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001', 'no_home_activity', 'COG.MEM');

-- Releases (D26): one visible, one revoked.
insert into public.releases (id, center_id, child_id, kind, skill_id, observation_id, content, released_by) values
  ('00000000-0000-4000-f000-000000000041', '00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001',
   'observation', 'COG.MEM', '00000000-0000-4000-f000-000000000032', '{"ar":"نص تجريبي","en":"Fictional text"}', '00000000-0000-4000-a000-000000000002'),
  ('00000000-0000-4000-f000-000000000042', '00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-b000-000000000001',
   'recommendation', null, null, '{"ar":"نص تجريبي","en":"Fictional revoked text"}', '00000000-0000-4000-a000-000000000002');
update public.releases set revoked_at = now(), revoked_by = '00000000-0000-4000-a000-000000000002'
 where id = '00000000-0000-4000-f000-000000000042';

-- Devices: Guardian One's home phone, a center tablet registered by Specialist One.
insert into public.devices (id, center_id, registered_by, kind, platform, app_version) values
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-a000-000000000004', 'home', 'android', '0.1.0'),
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-a000-000000000002', 'center_tablet', 'ipados', '0.1.0'),
  ('00000000-0000-4000-9000-000000000003', '00000000-0000-4000-c000-00000000000a', '00000000-0000-4000-a000-000000000005', 'home', 'ios', '0.1.0');

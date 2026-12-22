-- BK-092 · Activity builder: drafts only, author sees own drafts, author never approves,
-- W10 lifecycle afterwards (docs/18 §2, D48, NFR-SAFE-08). Fictional data only.
begin;

create temp table builder_args as select
  '{"schemaVersion":1,"activityId":"ACT-COG-0000","version":1,"engineId":"ENG.MEMORY_CARDS",
    "locales":["ar","en"],"domain":"COG","engineParams":{"pairCount":3}}'::jsonb as config,
  '{"ar":{"title":"عنوان تجريبي","instruction":{"boy":"ابحث","girl":"ابحثي"}},
    "en":{"title":"Fictional title","instruction":{"boy":"Find","girl":"Find"}}}'::jsonb as texts;
grant select on builder_args to authenticated;

-- Roles
select tests.login(tests.u('guardian_one'));
select tests.throws($$select public.builder_save_draft(tests.u('center_a'), 'ENG.MEMORY_CARDS', 'COG', 'COG.MEM',
                     array['ATT.VIS'], (select config from builder_args), (select texts from builder_args), 'CS-X-01')$$,
  '42501', 'a guardian cannot use the builder');
select tests.logout();
select tests.login(tests.u('spec_b'));
select tests.throws($$select public.builder_save_draft(tests.u('center_a'), 'ENG.MEMORY_CARDS', 'COG', 'COG.MEM',
                     array[]::text[], (select config from builder_args), (select texts from builder_args), 'CS-X-01')$$,
  '42501', 'a specialist of another center cannot save into this center');
select tests.logout();

-- Checks of the input
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.builder_save_draft(tests.u('center_a'), 'ENG.MEMORY_CARDS', 'LNG', 'LNG.VOC',
                     array[]::text[], (select config from builder_args), (select texts from builder_args), 'CS-X-01')$$,
  '22023', 'the primary skill must be eligible for the engine');
select tests.throws($$select public.builder_save_draft(tests.u('center_a'), 'ENG.MEMORY_CARDS', 'COG', 'COG.MEM',
                     array[]::text[], (select config from builder_args),
                     (select jsonb_set(texts, '{en,title}', '" "') from builder_args), 'CS-X-01')$$,
  '22023', 'every declared locale needs a title');

-- Save: version 1 in draft, builder ID range, marked as AI-generated when asked
select tests.is((select public.builder_save_draft(tests.u('center_a'), 'ENG.MEMORY_CARDS', 'COG', 'COG.MEM',
                   array['ATT.VIS', 'COG.MEM'], (select config from builder_args), (select texts from builder_args),
                   'CS-X-01', 'D1', true, true)),
  '{"activityId":"ACT-COG-5001","version":1}'::jsonb, 'the builder gives the next free builder ID');
select tests.is((select (review_status, ai_generated, config ->> 'activityId', config -> 'review' ->> 'status',
                         authored_by_ref = 'builder:' || tests.u('spec_one')::text)::text
                 from public.activity_versions where activity_id = 'ACT-COG-5001'),
  ('draft'::public.review_status, true, 'ACT-COG-5001', 'draft', true)::text,
  'saved as draft with the real ID, AI flag and author');
select tests.is(tests.rows($$select * from public.activity_version_skills where activity_id = 'ACT-COG-5001'$$), 2::bigint,
  'primary plus secondary skill; the primary is not repeated as secondary');
select tests.is(tests.rows($$select * from public.activity_version_locales where activity_id = 'ACT-COG-5001'$$), 2::bigint,
  'texts for both locales');
select tests.logout();
select tests.ok(exists (select 1 from public.audit_log where action = 'content.builder_draft_saved'
                        and target_id = 'ACT-COG-5001/1'), 'saving a builder draft is audited');

-- Drafts stay with their author
select tests.login(tests.u('spec_two'));
select tests.is(tests.rows($$select * from public.activity_versions where activity_id = 'ACT-COG-5001'$$), 0::bigint,
  'another specialist does not see the draft');
select tests.throws($$select public.builder_submit_for_review('ACT-COG-5001', 1)$$, '42501',
  'another specialist cannot send the draft to review');
select tests.logout();
select tests.login(tests.u('spec_one'));
select tests.is(tests.rows($$select * from public.activity_versions where activity_id = 'ACT-COG-5001'$$), 1::bigint,
  'the author sees the own draft');
select tests.lives($$select public.builder_submit_for_review('ACT-COG-5001', 1)$$, 'the author sends it to review');
select tests.throws($$select public.builder_submit_for_review('ACT-COG-5001', 1)$$, '23514', 'only a draft can be sent');
select tests.throws($$select public.review_activity('ACT-COG-5001', 1, 'approved', null, '{"clinical":"pass"}')$$,
  '42501', 'the author never approves the own activity (docs/18 §2)');
select tests.logout();

-- W10 lifecycle: another specialist approves, an admin publishes
select tests.login(tests.u('spec_two'));
select tests.lives($$select public.review_activity('ACT-COG-5001', 1, 'approved', 'Fictional review', '{"clinical":"pass"}')$$,
  'a reviewer who is not the author approves');
select tests.logout();
select tests.login(tests.u('admin_a'));
select tests.lives($$select public.review_activity('ACT-COG-5001', 1, 'published')$$, 'an admin publishes');
select tests.logout();
select tests.is((select array_agg(to_status::text order by to_status::text) from public.content_reviews
                 where activity_id = 'ACT-COG-5001'),
  array['approved','in_review','published'], 'review history of the builder version');

-- Next ID
select tests.login(tests.u('spec_one'));
select tests.is((select public.builder_save_draft(tests.u('center_a'), 'ENG.MEMORY_CARDS', 'COG', 'COG.MEM',
                   array[]::text[], (select config from builder_args), (select texts from builder_args), 'CS-X-01')
                 ->> 'activityId'), 'ACT-COG-5002', 'IDs are not reused');
select tests.logout();
rollback;

-- BK-079 · Versioned privacy policy and consent texts 2027-01-draft-1 (NFR-PRIV-10). Drafts need
-- legal review [Assumption – pending D7]: unpublished, so nobody can consent to them yet.
begin;

select tests.is((select count(*) from public.consent_texts where version = '2027-01-draft-1' and center_id is null),
  4::bigint, 'privacy policy and consent text in ar and en');
select tests.is((select count(*) from public.consent_texts where version = '2027-01-draft-1' and published_at is null),
  4::bigint, 'the drafts are not published before legal sign-off');
select tests.ok((select bool_and(body_path = 'global/' || purpose || '/' || version || '/' || locale || '.md')
                 from public.consent_texts where version = '2027-01-draft-1'), 'body paths follow docs/legal');

select set_config('tests.draft', (select id::text from public.consent_texts where version = '2027-01-draft-1'
                                  and purpose = 'processing_play_data' and locale = 'ar'), true);
select tests.login(tests.u('guardian_one'));
select tests.is(tests.rows($$select * from public.consent_texts where version = '2027-01-draft-1'$$), 0::bigint,
  'a guardian cannot read an unpublished draft');
select tests.throws(format($$insert into public.consent_records (center_id, child_id, guardian_user_id, consent_text_id, action, recorded_by)
                             values (%L, %L, %L, %L, 'given', %L)$$,
                           tests.u('center_a'), tests.u('nour'), tests.u('guardian_one'),
                           current_setting('tests.draft'), tests.u('guardian_one')),
  '42501', 'no consent can be recorded against an unpublished draft');

-- Publishing (service role, after sign-off) makes the text immutable except retired_at.
select tests.logout();
update public.consent_texts set published_at = now() where version = '2027-01-draft-1' and locale = 'en'
  and purpose = 'processing_play_data';
select tests.throws($$update public.consent_texts set body_sha256 = repeat('c', 64)
                      where version = '2027-01-draft-1' and locale = 'en' and purpose = 'processing_play_data'$$,
  '42501', 'a published text cannot change');
select tests.login(tests.u('guardian_one'));
select tests.is(tests.rows($$select * from public.consent_texts where version = '2027-01-draft-1'
                             and purpose = 'processing_play_data' and locale = 'en'$$), 1::bigint,
  'once published the guardian reads the current version');

rollback;

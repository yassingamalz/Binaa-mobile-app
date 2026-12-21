-- BK-087 · Guardian notifications A08 (FR-NT-02, FR-NT-03, FR-NT-04), preferences and quiet
-- hours. The seed already wrote: Nour's home assignment and released observation (Guardian
-- One), Salma's "both" assignment (Guardian Two); the revoked release is hidden.
begin;

select tests.ok(exists (select 1 from public.guardian_notifications
                        where guardian_user_id = tests.u('guardian_one') and kind = 'home_activity'
                          and target_id = tests.u('asg_home')),
  'a new home assignment notifies the linked guardian (FR-NT-02)');
select tests.ok(not exists (select 1 from public.guardian_notifications where target_id = tests.u('asg_center')),
  'a center-only assignment notifies nobody');
select tests.ok(not exists (select 1 from public.guardian_notifications n
                            where not exists (select 1 from public.memberships m
                                              where m.user_id = n.guardian_user_id and m.role = 'guardian'
                                                and m.revoked_at is null)),
  'every recipient is a guardian: never a child or staff account (FR-NT-04)');
select tests.is((select count(*) from information_schema.columns
                 where table_schema = 'public' and table_name = 'guardian_notifications'
                   and column_name in ('title', 'body', 'text', 'display_name', 'child_name')), 0::bigint,
  'notification rows hold no text and no names (FR-NT-03: nothing personal can reach a preview)');

-- The guardian's list.
select tests.login(tests.u('guardian_one'));
select tests.ok(exists (select 1 from jsonb_array_elements(public.guardian_notifications()) e
                        where e->>'kind' = 'note_shared' and e->>'targetId' = tests.u('rel_visible')::text),
  'the released note is listed');
select tests.ok(not exists (select 1 from jsonb_array_elements(public.guardian_notifications()) e
                            where e->>'targetId' = tests.u('rel_revoked')::text),
  'a revoked release is not listed (D26)');
select tests.ok(not exists (select 1 from jsonb_array_elements(public.guardian_notifications()) e
                            where e->>'childRef' = tests.u('salma')::text),
  'Guardian One never sees notifications of a child linked to someone else');
select tests.ok((select bool_and(not (e->>'read')::boolean) from jsonb_array_elements(public.guardian_notifications()) e),
  'new notifications are unread');
select tests.ok(public.guardian_notifications()::text !~ 'Fictional Child',
  'the list carries no child name');
select tests.is(tests.affected($$update public.guardian_notifications set read_at = now()$$), 0::bigint,
  'no direct update: only the RPC marks read');
select tests.ok(public.guardian_mark_notifications_read(null) >= 2, 'mark all as read');
select tests.ok((select bool_and((e->>'read')::boolean) from jsonb_array_elements(public.guardian_notifications()) e),
  'all read');

-- Preferences: defaults, save, validation.
select tests.is(public.guardian_notification_prefs()->>'pushEnabled', 'false', 'push is off by default [pending D30/D7]');
select tests.is(public.guardian_notification_prefs()->>'quietStart', '20:00', 'default quiet hours start');
select tests.is(public.guardian_set_notification_prefs('{"planChanges":false,"quietStart":"21:30"}')->>'quietStart',
  '21:30', 'quiet hours saved');
select tests.is(public.guardian_notification_prefs()->>'planChanges', 'false', 'kind turned off');
select tests.is(public.guardian_notification_prefs()->>'homeActivities', 'true', 'other kinds keep their value');
select tests.throws($$select public.guardian_set_notification_prefs('{"childName":"x"}')$$, '22023', 'unknown key refused');
select tests.throws($$select public.guardian_set_notification_prefs('{"quietEnd":"25:00"}')$$, '22023', 'bad time refused');
select tests.throws($$select public.guardian_set_notification_prefs('{"quietStart":"07:00","quietEnd":"07:00"}')$$,
  '22023', 'quiet hours must not start and end at the same time');
select tests.throws($$select public.guardian_set_notification_prefs('{"pushEnabled":"yes"}')$$, '22023',
  'a preference is true or false');

-- A turned-off kind is not written; the others still are.
select tests.logout();
insert into public.plan_versions (center_id, plan_id, child_id, version_no, reason, snapshot, author_id)
values (tests.u('center_a'), tests.u('plan_nour'), tests.u('nour'), 99, 'test', '{}'::jsonb, tests.u('spec_one'));
select tests.ok(not exists (select 1 from public.guardian_notifications
                            where guardian_user_id = tests.u('guardian_one') and kind = 'plan_changed'),
  'plan changes turned off: no row for Guardian One');
insert into public.releases (center_id, child_id, kind, skill_id, content, released_by)
values (tests.u('center_a'), tests.u('nour'), 'skill_summary', 'COG.MEM', '{"ar":"نص تجريبي","en":"Fictional"}',
        tests.u('spec_one'));
select tests.ok(exists (select 1 from public.guardian_notifications
                        where guardian_user_id = tests.u('guardian_one') and kind = 'progress_shared'),
  'a released skill summary notifies (P03)');

-- Plan change of an active plan notifies a guardian who kept the default.
insert into public.plan_versions (center_id, plan_id, child_id, version_no, reason, snapshot, author_id)
values (tests.u('center_a'), tests.u('plan_salma'), tests.u('salma'), 99, 'test', '{}'::jsonb, tests.u('spec_one'));
select tests.ok(exists (select 1 from public.guardian_notifications
                        where guardian_user_id = tests.u('guardian_two') and kind = 'plan_changed'),
  'a new version of an active plan notifies (FR-NT-02)');

-- Ended assignments drop out of the list.
update public.assignments set status = 'ended' where id = tests.u('asg_home');
select tests.login(tests.u('guardian_one'));
select tests.ok(not exists (select 1 from jsonb_array_elements(public.guardian_notifications()) e
                            where e->>'targetId' = tests.u('asg_home')::text),
  'an ended assignment is no longer listed');

-- Staff cannot use the guardian RPCs.
select tests.login(tests.u('spec_one'));
select tests.throws($$select public.guardian_notifications()$$, '42501', 'a specialist has no notification list');
select tests.is((select count(*) from public.guardian_notifications), 0::bigint, 'RLS: staff read no guardian rows');
select tests.login_anon();
select tests.throws($$select public.guardian_notifications()$$, '42501', 'anon cannot call the list');

rollback;

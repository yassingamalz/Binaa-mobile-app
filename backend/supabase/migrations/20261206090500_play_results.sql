-- BK-036 · Devices, play sessions, result events, parent reports, summaries, rewards.
-- Source: docs/11 §6.7, §6.8, §10, §11.6, D24, D26, D27, D40.
-- D40: on a shared tablet any specialist assigned to the child may upload; the
-- recorder stays on each event (recorded_by) next to the uploader (submitted_by).

create table public.devices (
  id                       uuid primary key,          -- random UUID generated on the device
  center_id                uuid not null references public.centers (id),
  registered_by            uuid not null references public.profiles (id),
  kind                     text not null check (kind in ('home','center_tablet')),
  platform                 text not null check (platform in ('android','ios','ipados','web')),
  app_version              text not null,
  last_seen_at             timestamptz,
  last_sync_at             timestamptz,
  pending_events_reported  integer check (pending_events_reported >= 0),
  revoked_at               timestamptz,
  created_at               timestamptz not null default now()
);
create index devices_center on public.devices (center_id);

create table public.play_sessions (
  id                    uuid primary key,             -- generated on the device
  center_id             uuid not null,
  child_id              uuid not null,
  device_id             uuid not null references public.devices (id),
  assignment_id         uuid,
  plan_version_id       uuid references public.plan_versions (id),
  activity_id           text not null,
  activity_version      integer not null,
  context               public.play_context not null,
  is_free_practice      boolean not null default false,
  started_device_at     timestamptz,
  ended_device_at       timestamptz,
  device_tz_offset_min  smallint not null default 0 check (device_tz_offset_min between -840 and 840),
  completed             boolean,
  started_by            uuid not null references public.profiles (id),  -- recorder of the first event (D40)
  submitted_by          uuid not null references public.profiles (id),  -- uploader of the first event
  server_received_at    timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id),
  foreign key (center_id, assignment_id) references public.assignments (center_id, id),
  foreign key (activity_id, activity_version) references public.activity_versions (activity_id, version),
  check (assignment_id is not null or is_free_practice)
);
create index play_sessions_child on public.play_sessions (child_id, started_device_at desc);

create table public.result_events (                      -- append-only
  event_id             uuid primary key,                  -- client-generated idempotency key (NFR-OFF-04)
  center_id            uuid not null,
  child_id             uuid not null,
  session_id           uuid not null references public.play_sessions (id),
  device_id            uuid not null references public.devices (id),
  event_type           text not null check (event_type in
                        ('activity_started','trial_result','hint_shown','adult_assist',
                         'difficulty_recommendation','activity_ended')),
  source               public.result_source not null default 'game' check (source = 'game'),
  context              public.play_context not null,
  is_free_practice     boolean not null default false,
  assignment_id        uuid,
  plan_version_id      uuid,
  activity_id          text not null,
  activity_version     integer not null,
  engine_id            text not null references public.engines (id),
  primary_skill_id     text not null references public.skills (id),
  secondary_skill_ids  text[] not null default '{}',
  payload              jsonb not null check (jsonb_typeof(payload) = 'object'),
  device_time          timestamptz not null,
  device_tz_offset_min smallint not null check (device_tz_offset_min between -840 and 840),
  server_received_at   timestamptz not null default now(),
  queued_offline       boolean not null default false,
  clock_suspect        boolean not null default false,
  policy_late          boolean not null default false,
  app_version          text not null,
  recorded_by          uuid not null references public.profiles (id),   -- D40: adult who recorded
  submitted_by         uuid not null references public.profiles (id),   -- auth.uid() of the uploader
  foreign key (center_id, child_id) references public.children (center_id, id),
  foreign key (activity_id, activity_version) references public.activity_versions (activity_id, version)
);
create index result_events_child_device_time on public.result_events (child_id, device_time desc);
create index result_events_child_received   on public.result_events (child_id, server_received_at desc);
create index result_events_session          on public.result_events (session_id);

create table public.trial_facts (                        -- typed copy of trial_result payloads (trigger)
  event_id            uuid primary key references public.result_events (event_id) on delete cascade,
  center_id           uuid not null,
  child_id            uuid not null,
  session_id          uuid not null,
  primary_skill_id    text not null,
  context             public.play_context not null,
  is_free_practice    boolean not null,
  outcome             text not null check (outcome in ('correct','incorrect','timed_out','modelled')),
  attempts            smallint,
  response_ms_first   integer,
  response_ms_final   integer,
  hints_used          smallint,
  highest_hint_level  smallint,
  assisted            boolean,
  independent         boolean,
  adult_assisted      boolean,
  error_type          text,
  device_time         timestamptz not null,
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index trial_facts_child on public.trial_facts (child_id, device_time desc);

create table public.parent_reports (
  id                  uuid primary key,                -- client-generated, idempotent
  center_id           uuid not null,
  child_id            uuid not null,
  assignment_id       uuid not null,
  source              public.result_source not null default 'parent_report' check (source = 'parent_report'),
  context             public.play_context not null default 'home' check (context = 'home'),
  outcome             text not null check (outcome in ('done','not_done')),
  reported_for_date   date not null,
  reported_by         uuid not null references public.profiles (id),
  device_time         timestamptz not null,
  server_received_at  timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id),
  foreign key (center_id, assignment_id) references public.assignments (center_id, id)
);
create index parent_reports_child on public.parent_reports (child_id, reported_for_date desc);

create table public.skill_summaries (                    -- derived; no cross-skill total (FR-RA-04)
  center_id                 uuid not null,
  child_id                  uuid not null,
  skill_id                  text not null references public.skills (id),
  skill_role                text not null check (skill_role in ('primary','secondary')),
  day                       date not null,
  context                   public.play_context not null,
  source                    public.result_source not null,
  is_free_practice          boolean not null,
  trials                    integer not null default 0,
  correct_independent       integer not null default 0,
  correct_assisted          integer not null default 0,
  incorrect                 integer not null default 0,
  timed_out                 integer not null default 0,
  modelled                  integer not null default 0,
  hints                     integer not null default 0,
  median_response_ms        integer,
  activities_completed      integer not null default 0,
  activities_stopped_early  integer not null default 0,
  refreshed_at              timestamptz not null default now(),
  primary key (child_id, skill_id, skill_role, day, context, source, is_free_practice),
  foreign key (center_id, child_id) references public.children (center_id, id)
);

create table public.reward_definitions (                 -- D24: no price, no balance
  id              text primary key,
  kind            text not null check (kind in ('badge','avatar_item','sticker','character')),
  milestone_rule  jsonb not null,
  asset_id        uuid references public.media_assets (id),
  status          text not null default 'active' check (status in ('active','retired'))
);

create table public.child_reward_unlocks (
  child_id              uuid not null,
  reward_id             text not null references public.reward_definitions (id),
  center_id             uuid not null,
  unlocked_device_time  timestamptz,
  server_received_at    timestamptz not null default now(),
  primary key (child_id, reward_id),
  foreign key (center_id, child_id) references public.children (center_id, id)
);

create table public.child_progress (                     -- journey stage, never a developmental level (D23)
  child_id       uuid primary key,
  center_id      uuid not null,
  stars_total    integer not null default 0 check (stars_total >= 0),
  journey_stage  smallint not null default 0 check (journey_stage >= 0),
  refreshed_at   timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id) on delete cascade
);

create table public.deletion_requests (
  id            uuid primary key default gen_random_uuid(),
  center_id     uuid not null,
  child_id      uuid not null,
  requested_by  uuid not null references public.profiles (id),
  requested_at  timestamptz not null default now(),
  scope         text not null check (scope in ('all_child_data','results_only')),
  status        text not null default 'requested' check (status in ('requested','approved','executed','rejected')),
  decided_by    uuid references public.profiles (id),
  decided_at    timestamptz,
  executed_at   timestamptz,
  reason_code   text,
  foreign key (center_id, child_id) references public.children (center_id, id)
);

create table public.export_requests (
  id            uuid primary key default gen_random_uuid(),
  center_id     uuid not null,
  child_id      uuid not null,
  requested_by  uuid not null references public.profiles (id),
  requested_at  timestamptz not null default now(),
  status        text not null default 'requested' check (status in ('requested','ready','expired','rejected')),
  file_path     text,
  expires_at    timestamptz,
  foreign key (center_id, child_id) references public.children (center_id, id)
);

-- BK-036 · Clinical (staff-only) records, plans, goals, assignments, releases.
-- Source: docs/11 §6.4, §6.6, §9, §11.5–11.7, D19, D26.

create table public.developmental_profile_entries (
  id          uuid primary key default gen_random_uuid(),
  center_id   uuid not null,
  child_id    uuid not null,
  skill_id    text not null references public.skills (id),
  kind        text not null check (kind in ('strength','difficulty')),
  note        text,
  author_id   uuid not null references public.profiles (id),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  removed_at  timestamptz,
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index dpe_child on public.developmental_profile_entries (child_id);

create table public.assessment_records (                 -- staff entry only (D19)
  id               uuid primary key default gen_random_uuid(),
  center_id        uuid not null,
  child_id         uuid not null,
  assessed_on      date not null,
  assessment_type  text not null,
  summary          text,
  author_id        uuid not null references public.profiles (id),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index assessment_records_child on public.assessment_records (child_id);

create table public.observations (
  id           uuid primary key default gen_random_uuid(),
  center_id    uuid not null,
  child_id     uuid not null,
  skill_id     text references public.skills (id),
  source       public.result_source not null default 'specialist_observation'
               check (source = 'specialist_observation'),
  context      text not null check (context in ('center_session','home','other')),
  visibility   text not null default 'private' check (visibility in ('private','releasable')),
  observed_on  date not null,
  rating       text,                                   -- [Assumption – pending D6]
  body         text not null,
  author_id    uuid not null references public.profiles (id),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  removed_at   timestamptz,                            -- soft delete (docs/11 §12.3 notes)
  unique (center_id, id),
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index observations_child on public.observations (child_id);

create table public.staff_suggestions (                  -- system-derived, staff only (D19)
  id            uuid primary key default gen_random_uuid(),
  center_id     uuid not null,
  child_id      uuid not null,
  kind          text not null check (kind ~ '^[a-z_]+$'),
  skill_id      text references public.skills (id),
  goal_id       uuid,
  computed_at   timestamptz not null default now(),
  dismissed_by  uuid references public.profiles (id),
  dismissed_at  timestamptz,
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index staff_suggestions_child on public.staff_suggestions (child_id);

create table public.review_marks (
  id              uuid primary key default gen_random_uuid(),
  center_id       uuid not null,
  child_id        uuid not null,
  reviewed_up_to  timestamptz not null default now(),
  note            text,
  reviewer_id     uuid not null references public.profiles (id),
  created_at      timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index review_marks_child on public.review_marks (child_id, created_at desc);

create table public.plans (
  id                  uuid primary key default gen_random_uuid(),
  center_id           uuid not null,
  child_id            uuid not null,
  status              text not null default 'draft' check (status in ('draft','active','closed')),
  review_date         date,
  current_version_no  integer not null default 0,
  row_version         integer not null default 1,
  created_by          uuid not null references public.profiles (id),
  created_at          timestamptz not null default now(),
  updated_by          uuid references public.profiles (id),
  updated_at          timestamptz not null default now(),
  unique (center_id, id),
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create unique index one_active_plan_per_child on public.plans (child_id) where status = 'active';

create table public.plan_versions (                      -- immutable snapshots (FR-PL-04)
  id          uuid primary key default gen_random_uuid(),
  center_id   uuid not null,
  plan_id     uuid not null,
  child_id    uuid not null,
  version_no  integer not null,
  reason      text,
  snapshot    jsonb not null,
  author_id   uuid not null references public.profiles (id),
  created_at  timestamptz not null default now(),
  unique (plan_id, version_no),
  foreign key (center_id, plan_id) references public.plans (center_id, id),
  foreign key (center_id, child_id) references public.children (center_id, id)
);

create table public.goals (
  id                uuid primary key default gen_random_uuid(),
  center_id         uuid not null,
  plan_id           uuid not null,
  child_id          uuid not null,
  skill_id          text not null references public.skills (id),
  target_level_id   text references public.developmental_levels (id),
  clinical_text     text,
  parent_text       jsonb,
  mastery_criteria  jsonb,                       -- no default (FR-PL-03) [Assumption – pending D6]
  criteria_state    text not null default 'not_set' check (criteria_state in ('not_set','set')),
  status            text not null default 'active'
                    check (status in ('active','criteria_met_pending_review','closed')),
  row_version       integer not null default 1,
  created_by        uuid not null references public.profiles (id),
  created_at        timestamptz not null default now(),
  updated_by        uuid references public.profiles (id),
  updated_at        timestamptz not null default now(),
  unique (center_id, id),
  foreign key (center_id, plan_id)  references public.plans (center_id, id),
  foreign key (center_id, child_id) references public.children (center_id, id)
);

create table public.assignments (
  id                  uuid primary key default gen_random_uuid(),
  center_id           uuid not null,
  child_id            uuid not null,
  plan_id             uuid not null,
  goal_id             uuid,
  skill_id            text references public.skills (id),
  kind                text not null default 'activity' check (kind in ('activity','offscreen_task')),
  activity_id         text,
  activity_version    integer,
  task_text           jsonb,
  place               public.assignment_place not null,
  frequency_per_week  smallint check (frequency_per_week between 1 and 14),
  days                smallint[] check (days <@ array[1,2,3,4,5,6,7]::smallint[]),
  order_index         smallint not null default 0,
  overrides           jsonb not null default '{}'::jsonb,
  difficulty_mode     text not null default 'fixed' check (difficulty_mode in ('fixed','recommend','auto_within_bounds')),
  difficulty_bounds   jsonb,
  difficulty_locked   boolean not null default false,
  locked_by           uuid references public.profiles (id),
  parent_guidance     jsonb,
  status              public.assignment_status not null default 'active',
  replaced_by         uuid references public.assignments (id),
  row_version         integer not null default 1,
  created_by          uuid not null references public.profiles (id),
  created_at          timestamptz not null default now(),
  updated_by          uuid references public.profiles (id),
  updated_at          timestamptz not null default now(),
  unique (center_id, id),
  foreign key (center_id, child_id) references public.children (center_id, id),
  foreign key (center_id, plan_id)  references public.plans (center_id, id),
  foreign key (center_id, goal_id)  references public.goals (center_id, id),
  foreign key (activity_id, activity_version) references public.activity_versions (activity_id, version),
  check (goal_id is not null or skill_id is not null),
  check ((kind = 'activity' and activity_id is not null and activity_version is not null)
      or (kind = 'offscreen_task' and task_text is not null))
);
create index assignments_child_status on public.assignments (child_id, status);

create table public.assignment_history (                 -- written by trigger; append-only
  id             bigint generated always as identity primary key,
  center_id      uuid not null,
  assignment_id  uuid not null references public.assignments (id),
  child_id       uuid not null,
  change         text not null check (change in
                   ('created','edited','paused','resumed','replaced','ended','difficulty_locked','difficulty_unlocked')),
  changed_by     uuid,
  changed_at     timestamptz not null default now(),
  before         jsonb,
  after          jsonb not null,
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index assignment_history_assignment on public.assignment_history (assignment_id, changed_at);

-- D26: frozen parent-facing snapshots.
create table public.releases (
  id              uuid primary key default gen_random_uuid(),
  center_id       uuid not null,
  child_id        uuid not null,
  kind            text not null check (kind in ('skill_summary','observation','goal_progress','recommendation')),
  skill_id        text references public.skills (id),
  goal_id         uuid,
  observation_id  uuid,
  period_from     date,
  period_to       date,
  content         jsonb not null,     -- per locale; no raw trial data
  released_by     uuid not null references public.profiles (id),
  released_at     timestamptz not null default now(),
  revoked_by      uuid references public.profiles (id),
  revoked_at      timestamptz,
  foreign key (center_id, child_id) references public.children (center_id, id),
  foreign key (center_id, goal_id) references public.goals (center_id, id),
  foreign key (center_id, observation_id) references public.observations (center_id, id),
  check (kind <> 'observation' or observation_id is not null)
);
create index releases_child on public.releases (child_id, released_at desc);

-- BK-036 · Child record, links, child settings, consent.
-- Source: docs/11 §6.2, §6.3, §11.2, §11.3, D27, D33.

create table public.children (
  id              uuid primary key default gen_random_uuid(),   -- also the pseudonymous childRef
  center_id       uuid not null references public.centers (id),
  display_name    text,                                         -- nickname, not legal name; null once anonymised [Assumption – pending D7]
  birth_year      smallint check (birth_year between 2000 and 2100),
  birth_month     smallint check (birth_month between 1 and 12),
  content_locale  text not null default 'ar' check (content_locale in ('ar','en')),
  status          text not null default 'active'
                  check (status in ('active','deactivated','deletion_pending','anonymised')),
  created_by      uuid references public.profiles (id),
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  deactivated_at  timestamptz,
  unique (center_id, id),                                       -- target for composite tenant FKs
  check (status = 'anonymised' or display_name is not null)
);

-- docs/11 §6.2 puts admin_note on children. RLS is per row and guardians may read
-- their child's row, so the custody/consent note moves to an admin-only table.
create table public.child_admin_notes (
  child_id    uuid primary key,
  center_id   uuid not null,
  note        text not null,
  updated_by  uuid references public.profiles (id),
  updated_at  timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id) on delete cascade
);

create table public.guardian_links (
  id                uuid primary key default gen_random_uuid(),
  center_id         uuid not null,
  child_id          uuid not null,
  guardian_user_id  uuid not null references public.profiles (id),
  linked_by         uuid not null references public.profiles (id),
  linked_at         timestamptz not null default now(),
  unlinked_by       uuid references public.profiles (id),
  unlinked_at       timestamptz,
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create unique index guardian_links_active
  on public.guardian_links (child_id, guardian_user_id) where unlinked_at is null;
create index guardian_links_guardian on public.guardian_links (guardian_user_id) where unlinked_at is null;

create table public.case_assignments (
  id                  uuid primary key default gen_random_uuid(),
  center_id           uuid not null,
  child_id            uuid not null,
  specialist_user_id  uuid not null references public.profiles (id),
  assigned_by         uuid not null references public.profiles (id),
  assigned_at         timestamptz not null default now(),
  ended_by            uuid references public.profiles (id),
  ended_at            timestamptz,
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create unique index case_assignments_active
  on public.case_assignments (child_id, specialist_user_id) where ended_at is null;
create index case_assignments_specialist on public.case_assignments (specialist_user_id) where ended_at is null;

-- D33: comfort (guardian + specialist) and clinical accommodations (specialist) are separate tables.
create table public.child_comfort_settings (
  child_id         uuid primary key,
  center_id        uuid not null,
  sound_on         boolean  not null default true,
  sound_volume     smallint not null default 70 check (sound_volume between 0 and 100),
  animation_on     boolean  not null default true,
  low_stimulation  boolean  not null default false,
  high_contrast    boolean  not null default false,
  row_version      integer  not null default 1,
  updated_by       uuid references public.profiles (id),
  updated_at       timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id) on delete cascade
);

create table public.child_accommodations (
  child_id               uuid primary key,
  center_id              uuid not null,
  tap_to_place           boolean not null default false,
  numeral_style          text not null check (numeral_style in ('western','eastern_arabic')),  -- D16
  reinforcement_density  text,                     -- values from the clinical owner [Assumption – pending D6]
  hint_defaults          jsonb not null default '{}'::jsonb,
  ignore_repeat_ms       integer check (ignore_repeat_ms >= 0),
  row_version            integer not null default 1,
  updated_by             uuid references public.profiles (id),
  updated_at             timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id) on delete cascade
);

create table public.free_practice_settings (            -- D27, off by default
  child_id         uuid primary key,
  center_id        uuid not null,
  enabled          boolean not null default false,
  allowed_domains  text[]  not null default '{}',
  row_version      integer not null default 1,
  updated_by       uuid references public.profiles (id),
  updated_at       timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id) on delete cascade
);

create table public.child_avatars (
  child_id       uuid primary key,
  center_id      uuid not null,
  avatar_config  jsonb not null default '{}'::jsonb,     -- preset IDs only, never a photo
  row_version    integer not null default 1,
  updated_by     uuid references public.profiles (id),
  updated_at     timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id) on delete cascade
);

create table public.consent_texts (
  id            uuid primary key default gen_random_uuid(),
  center_id     uuid references public.centers (id),    -- null = global text
  purpose       text not null,                          -- e.g. 'processing_play_data' [Assumption – pending D7]
  version       text not null,
  locale        text not null check (locale in ('ar','en')),
  body_path     text not null,                          -- object in bucket 'consent-texts'
  body_sha256   text not null check (body_sha256 ~ '^[0-9a-f]{64}$'),
  published_at  timestamptz,
  retired_at    timestamptz,
  unique nulls not distinct (center_id, purpose, version, locale)
);

create table public.consent_records (                    -- append-only
  id                uuid primary key default gen_random_uuid(),
  center_id         uuid not null,
  child_id          uuid not null,
  guardian_user_id  uuid not null references public.profiles (id),
  consent_text_id   uuid not null references public.consent_texts (id),
  action            text not null check (action in ('given','withdrawn')),
  method            text not null default 'in_app' check (method in ('in_app','paper_recorded_by_admin')),
  recorded_by       uuid not null references public.profiles (id),
  recorded_at       timestamptz not null default now(),
  note              text,
  foreign key (center_id, child_id) references public.children (center_id, id),
  check (method = 'in_app' or note is not null)
);
create index consent_records_child on public.consent_records (child_id, recorded_at desc);

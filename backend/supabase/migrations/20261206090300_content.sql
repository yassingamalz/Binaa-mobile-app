-- BK-036 · Authored content (D28): taxonomy, engines, media, content sets, activities.
-- Source: docs/11 §6.5, §8, §11.4; docs/18 §2 (review enum option A, D48).

create table public.domains (
  code           text primary key check (code ~ '^[A-Z]{3}$'),
  display_order  smallint not null,
  status         text not null default 'active' check (status in ('active','deprecated'))
);

create table public.skills (
  id               text primary key check (id ~ '^[A-Z]{3}\.[A-Z]{3}(\.[0-9]{2})?$'),
  domain_code      text not null references public.domains (code),
  parent_skill_id  text references public.skills (id),
  status           text not null default 'active' check (status in ('active','deprecated')),
  replaced_by      text references public.skills (id),
  display_order    smallint not null,
  approved_by_ref  text
);

create table public.developmental_levels (               -- [Assumption – pending D6]
  id        text primary key,
  skill_id  text not null references public.skills (id),
  code      text not null,
  ordinal   smallint not null,
  status    text not null default 'active' check (status in ('active','deprecated')),
  unique (skill_id, code)
);

create table public.engines (
  id                     text primary key check (id ~ '^ENG\.[A-Z_]+$'),
  family                 text not null check (family in ('F1','F2','F3','F4','F5','F6','F7')),
  config_schema_version  integer not null,
  difficulty_dimensions  jsonb not null default '[]'::jsonb,
  min_app_version        text,
  status                 text not null default 'planned' check (status in ('planned','available','retired'))
);

create table public.engine_skills (
  engine_id  text not null references public.engines (id),
  skill_id   text not null references public.skills (id),
  primary key (engine_id, skill_id)
);

create table public.media_assets (
  id             uuid primary key default gen_random_uuid(),
  center_id      uuid references public.centers (id),
  bucket         text not null,
  path           text not null,
  kind           text not null check (kind in ('image','audio','animation')),
  locale         text check (locale in ('ar','en')),
  variant_of     uuid references public.media_assets (id),
  variant        text not null default 'base' check (variant in ('base','low_stimulation','high_contrast')),
  mirror_in_rtl  boolean not null default false,
  audio_origin   text check (audio_origin in ('recorded','tts')),
  origin_note    text,
  licence_note   text,
  bytes          integer,
  sha256         text not null,
  unique (bucket, path),
  check (kind <> 'audio' or audio_origin is not null)
);

create table public.content_sets (
  id          text primary key,
  center_id   uuid references public.centers (id),
  created_at  timestamptz not null default now()
);

create table public.content_set_versions (
  content_set_id  text not null references public.content_sets (id),
  version         integer not null check (version > 0),
  items           jsonb not null,
  scenes          jsonb,
  paths           jsonb,
  review_status   public.review_status not null default 'draft',
  published_at    timestamptz,
  primary key (content_set_id, version)
);

create table public.activities (
  id                        text primary key check (id ~ '^ACT-[A-Z]{3}-[0-9]{4}$'),
  center_id                 uuid references public.centers (id),   -- null = global library
  latest_published_version  integer,                                -- D48: 'published' is the live state
  created_at                timestamptz not null default now()
);

create table public.activity_versions (
  activity_id             text not null references public.activities (id),
  version                 integer not null check (version > 0),
  center_id               uuid references public.centers (id),
  schema_version          integer not null,
  engine_id               text not null references public.engines (id),
  domain_code             text not null references public.domains (code),
  developmental_level_id  text references public.developmental_levels (id),
  difficulty_label        text,
  locales                 text[] not null check (locales <@ array['ar','en'] and cardinality(locales) > 0),
  suitable_for_home       boolean not null default true,
  content_set_id          text,
  content_set_version     integer,
  config                  jsonb not null,
  config_sha256           text not null,
  review_status           public.review_status not null default 'draft',
  ai_generated            boolean not null default false,
  authored_by_ref         text,
  approved_by             uuid references public.profiles (id),
  approved_at             timestamptz,
  published_by            uuid references public.profiles (id),
  published_at            timestamptz,
  created_at              timestamptz not null default now(),
  primary key (activity_id, version),
  foreign key (content_set_id, content_set_version)
    references public.content_set_versions (content_set_id, version),
  check (review_status not in ('approved','published','retired')
         or (approved_by is not null and approved_at is not null)),
  check (review_status not in ('published','retired')
         or (published_by is not null and published_at is not null))
);
create index activity_versions_status on public.activity_versions (review_status);

create table public.activity_version_skills (
  activity_id  text not null,
  version      integer not null,
  skill_id     text not null references public.skills (id),
  role         text not null check (role in ('primary','secondary')),
  primary key (activity_id, version, skill_id),
  foreign key (activity_id, version) references public.activity_versions (activity_id, version)
);
create unique index one_primary_skill
  on public.activity_version_skills (activity_id, version) where role = 'primary';

create table public.activity_version_locales (            -- D17
  activity_id           text not null,
  version               integer not null,
  locale                text not null check (locale in ('ar','en')),
  texts                 jsonb not null,
  instruction_audio_id  uuid references public.media_assets (id),
  has_tts               boolean not null default false,   -- blocks approval (D18, FR-LIB-10)
  primary key (activity_id, version, locale),
  foreign key (activity_id, version) references public.activity_versions (activity_id, version)
);

-- docs/18 §2.2: review history with checklist and reviewer role.
create table public.content_reviews (
  id             uuid primary key default gen_random_uuid(),
  activity_id    text not null,
  version        integer not null,
  from_status    public.review_status not null,
  to_status      public.review_status not null,
  reviewer_role  text check (reviewer_role in ('clinical','language','cultural','accessibility','publisher')),
  locale         text check (locale in ('ar','en')),
  checklist      jsonb not null default '{}'::jsonb,
  actor_id       uuid references public.profiles (id),
  comment        text,
  created_at     timestamptz not null default now(),
  foreign key (activity_id, version) references public.activity_versions (activity_id, version)
);
create index content_reviews_version on public.content_reviews (activity_id, version, created_at);

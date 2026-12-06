-- BK-036 · Tenancy, identity, audit log, specialist PIN storage.
-- Source: docs/11 §6.1, §11.1, §11.8, D41, D42.

create table public.centers (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  status      text not null default 'active' check (status in ('active','suspended')),
  created_at  timestamptz not null default now()
);

create table public.center_settings (
  center_id                 uuid primary key references public.centers (id) on delete cascade,
  default_ui_locale         text not null default 'ar' check (default_ui_locale in ('ar','en')),
  default_numeral_style     text not null default 'western' check (default_numeral_style in ('western','eastern_arabic')),
  unsynced_threshold_hours  integer not null default 72 check (unsynced_threshold_hours > 0),
  retention                 jsonb not null default '{}'::jsonb,   -- [Assumption – pending D7]
  updated_by                uuid,
  updated_at                timestamptz not null default now()
);

create table public.profiles (
  id            uuid primary key references auth.users (id) on delete cascade,
  display_name  text not null,
  ui_locale     text not null default 'ar' check (ui_locale in ('ar','en')),
  status        text not null default 'active' check (status in ('active','deactivated')),
  created_at    timestamptz not null default now()
);

alter table public.center_settings
  add foreign key (updated_by) references public.profiles (id);

create table public.memberships (
  id          uuid primary key default gen_random_uuid(),
  center_id   uuid not null references public.centers (id),
  user_id     uuid not null references public.profiles (id),
  role        public.app_role not null,
  granted_by  uuid references public.profiles (id),
  granted_at  timestamptz not null default now(),
  revoked_by  uuid references public.profiles (id),
  revoked_at  timestamptz
);
create unique index memberships_one_active
  on public.memberships (center_id, user_id, role) where revoked_at is null;
create index memberships_user_active on public.memberships (user_id) where revoked_at is null;

create table public.invitations (
  id          uuid primary key default gen_random_uuid(),
  center_id   uuid not null references public.centers (id),
  email       extensions.citext,                 -- cleared after use or expiry [Suggestion]
  role        public.app_role not null,
  token_hash  text not null,                     -- hash only, never the token
  expires_at  timestamptz not null,
  used_at     timestamptz,
  used_by     uuid references public.profiles (id),
  invited_by  uuid not null references public.profiles (id),
  created_at  timestamptz not null default now(),
  unique (token_hash)
);
create index invitations_center on public.invitations (center_id, created_at desc);

-- D42: specialist PIN stored on the server as a non-reversible slow hash
-- (bcrypt via pgcrypto crypt()). Lives in `private`: no API role can read it;
-- set_staff_pin()/verify_staff_pin() are the only paths.
create table private.staff_pins (
  user_id          uuid not null references public.profiles (id) on delete cascade,
  center_id        uuid not null references public.centers (id),
  pin_hash         text not null check (pin_hash like '$2a$%'),   -- bcrypt; never plaintext
  failed_attempts  smallint not null default 0,
  locked_at        timestamptz,
  updated_at       timestamptz not null default now(),
  primary key (user_id, center_id)
);
revoke all on private.staff_pins from public;

-- D41: admin clinical reads name a purpose from a list, "other" needs a text.
-- Labels come from ARB (key = 'clinicalReadPurpose_' || code). List [Suggestion].
create table public.clinical_read_purposes (
  code           text primary key check (code ~ '^[a-z_]+$'),
  requires_note  boolean not null default false,
  display_order  smallint not null,
  status         text not null default 'active' check (status in ('active','retired'))
);
insert into public.clinical_read_purposes (code, requires_note, display_order) values
  ('case_review',          false, 1),
  ('specialist_absence',   false, 2),
  ('guardian_request',     false, 3),
  ('quality_review',       false, 4),
  ('safeguarding',         false, 5),
  ('data_rights_request',  false, 6),
  ('other',                true,  99);

-- docs/11 §11.8 – append-only audit log. Details hold IDs and field names only.
create table public.audit_log (
  id            bigint generated always as identity primary key,
  center_id     uuid,                                  -- null only for global content events
  occurred_at   timestamptz not null default now(),
  actor_id      uuid,                                  -- auth.uid(); null for system jobs
  actor_roles   public.app_role[] not null default '{}',
  actor_kind    text not null check (actor_kind in ('user','system')),
  action        text not null,
  target_table  text,
  target_id     text,
  child_id      uuid,                                  -- no FK: survives child deletion (pseudonymised)
  purpose       text,                                  -- D32/D41: code from clinical_read_purposes
  client        text check (client in ('app','dashboard','edge_function','ci','sql')),
  details       jsonb not null default '{}'::jsonb,
  check (action <> 'clinical.read' or purpose is not null)
);
create index audit_log_center_time on public.audit_log (center_id, occurred_at desc);
create index audit_log_child_time  on public.audit_log (child_id, occurred_at desc);

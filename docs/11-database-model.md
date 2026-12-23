# 11 – Database model

> **Update 2026-12-06 (BK-036, Batch 07):** the runnable schema is in `backend/supabase/migrations/` and wins where it differs from this document: review states `draft, in_review, changes_requested, approved, published, retired` (assignable only when `published`, D48); `result_events.recorded_by` (D40, not null, falls back to the uploader); `admin_note` moved to the admin-only table `child_admin_notes`; `latest_approved_version` renamed `latest_published_version`; staff PIN hashes in `private.staff_pins` (D42); admin clinical reads with a purpose list (D41).

- Backlog: BK-020 · Phase 1 · Batch 04 · Visual: no
- Product: **Binaa – بناء** (D9). One modular Flutter app (D10) plus a Flutter Web dashboard (D2). Backend is Supabase (D1, D14).
- Sources: `docs/project/DECISIONS.md` (D1, D4, D7, D11, D14, D16–D19, D22, D24, D26–D28, D32, D33), `docs/project/USER_INPUT.md` (the center sees and controls home-play statistics and plans), `docs/03-skill-taxonomy.md` (TAX), `docs/04-game-engine-catalog.md` (CAT, engine contract §2, result events §2.5, home monitoring §3), `docs/08-functional-requirements.md` (FR), `docs/09-non-functional-requirements.md` (NFR).
- Related: `docs/12-architecture.md` (BK-021) covers the sync client, Edge Functions and deployment. This document covers data, access rules and storage.

---

## 1. How to read this document

**Markers (CLAUDE.md section 10)**

- The whole model is a **[Suggestion]** of Claude until the user approves it. The marker is repeated only where a choice between alternatives is made.
- **[Unverified]** marks Supabase behaviour that was not checked against the Supabase documentation for this document. Section 20 lists what was checked and when.
- **[Assumption – pending D7]** marks anything that depends on the open legal check: consent text and effect of withdrawal, child record fields, retention periods, hosting region, deletion workflow.
- **[Assumption – pending D6]** marks clinical values (levels, criteria, hint meaning). The model stores them. It never pre-fills them (NFR-CONT-06).

**Conventions [Suggestion]**

| Item | Rule |
| --- | --- |
| Table names | `snake_case`, plural (`children`, `result_events`) |
| Primary keys | `uuid` for runtime records (generated with `gen_random_uuid()` on the server, or by the client where it must be idempotent: sessions, events, parent reports, devices). Stable text IDs for authored content: skills `COG.MEM`, engines `ENG.MEMORY_CARDS`, activities `ACT-MEM-0001` (TAX§2, CAT§2.2) |
| Time | `timestamptz` for every point in time, stored in UTC. Device time keeps its offset in a separate column (NFR-OFF-07) |
| Tenant column | `center_id uuid not null` on every tenant table (section 14) |
| Who and when | Mutable tables carry `created_by`, `created_at`, `updated_by`, `updated_at`. Append-only tables carry `created_by`, `created_at` only |
| Soft vs hard delete | Clinical and plan records are not edited in place for history. They are versioned or closed (`ended_at`, `status`). Hard delete only happens in the deletion workflow (section 17) |
| Free text | Text written by staff only. The child never types free text (NFR-PRIV-02) |
| Language | Staff free text is stored as written (FR-LC-04). Parent-facing text can be stored in both languages as `jsonb` `{ "ar": "...", "en": "..." }` |
| Examples | All names and IDs in examples are fictional (CLAUDE.md section 2) |

**Source values.** The FR document (FR Q1) asked which value to use for game data: `app` (TAX§4.3, old) or `game` (CAT§2.5). This model uses **`game`**, as TAX§4.3 was aligned to CAT§2.5 on 2026-12-06. The three sources are `game`, `specialist_observation`, `parent_report`.

---

## 2. Design principles

1. **Practice data, never diagnosis** (B§9, D19). No table holds a diagnosis that the app derives. No column stores an overall score across skills (FR-RA-04). Derived indicators are staff-only.
2. **Every result carries its source** (`game`, `specialist_observation`, `parent_report`) and context (`home`, `center_session`). Figures from different sources are never summed (FR-RA-06, NFR-SAFE-06). See section 7.
3. **Exercise = engine + configuration + content** (CAT§1.2). The database stores authored content as published, versioned JSON (D28). New exercises are rows, not code.
4. **Server-side authorization.** Row Level Security (RLS) is on for every table in the exposed schema (NFR-SEC-01 – 03). The UI hides things, but the database enforces them.
5. **The child is not a database user** (D22). Child mode runs inside an adult session (guardian or specialist). Section 12.2 explains what the database can and cannot enforce for child mode.
6. **Offline first for play, server authoritative for everything else** (D4, NFR-OFF-06). Results are append-only events with a client-generated UUID. Plans, assignments, settings and permissions are decided on the server.
7. **Pseudonymous results.** Result rows hold `child_id` (a random UUID with no meaning) and no name, birth date or other identifier (NFR-PRIV-03). Identity lives only in `children`, under RLS.
8. **Minimal data** (B§13, NFR-PRIV-02). Section 15 lists what is deliberately not stored.
9. **Tenant boundary now, multi-center UI later** (NFR-SEC-04, FR-AD-07).
10. **Everything that changes a child's plan, access or data visibility is audited** (NFR-SEC-09, FR-MON-12). Admin reads of clinical data are audited too (D32).

---

## 3. Roles and principals

| Principal | How it exists in Supabase | Notes |
| --- | --- | --- |
| **Admin** | Supabase Auth user + row in `memberships` with `role = 'admin'` for a center | Invitations, accounts, children, links, consent overview, content publishing. **Sees clinical data (D32)**, but only through audited functions (section 12.5) |
| **Specialist** | Auth user + `memberships.role = 'specialist'` | Sees and edits only children in `case_assignments` (FR-CP-03) |
| **Guardian / parent** | Auth user + `memberships.role = 'guardian'` | Sees only children in `guardian_links`. Visibility follows D26. Writes only comfort settings (D33), parent reports and consent |
| **Child on device** | **Not a principal.** No credentials (D22, FR-ID-06). Child mode runs with the session of the adult who started it | Protected on the device by the parental gate and specialist PIN (D11). The database limits what that adult session can do (section 12.2) |
| **System** | `service_role` key, used only in Edge Functions, CI and migrations. Never shipped in an app (NFR-SEC-10) | Content publishing import, derived summaries, deletion workflow |

One account can hold more than one role (FR-ID-04): one row per role in `memberships`. Reception and center manager are not roles in the MVP (D20).

---

## 4. Entity overview

Scope: **T** = tenant table (has `center_id`), **G** = global table (shared by all centers), **T/G** = global rows with `center_id is null`, center-specific rows later.

| Group | Entity (table) | Scope | Written by | Purpose |
| --- | --- | --- | --- | --- |
| Tenancy and identity | `centers` | – (tenant root) | System, Admin | The tenant |
| | `profiles` | G (one per auth user) | the user | Display name, UI locale. Email stays in `auth.users` |
| | `memberships` | T | Admin | Role per user per center |
| | `invitations` | T | Admin | Single-use, expiring invites (FR-ID-01) |
| | `staff_pins` | T | Specialist | Hash of the specialist PIN for center tablets (D11) – see Q3 |
| Child | `children` | T | Admin | Minimal child record (FR-CP-01) |
| | `guardian_links` | T | Admin | Guardian ↔ child (FR-CP-02) |
| | `case_assignments` | T | Admin | Specialist ↔ child (FR-CP-03) |
| | `child_comfort_settings` | T | Guardian, Specialist | Sound, animation, low-stimulation, high contrast (D33) |
| | `child_accommodations` | T | Specialist | Clinical settings: tap-to-place, reinforcement density, hint defaults, numeral style (D16) |
| | `free_practice_settings` | T | Specialist | D27 switch per child, off by default |
| | `child_avatars` | T | Guardian, Specialist (from child mode) | Avatar choice (FR-CM-15) |
| Consent | `consent_texts` | T/G | Admin / System | Versioned consent texts per locale |
| | `consent_records` | T | Guardian (give, withdraw), Admin (exception note) | Append-only consent events |
| Clinical (staff-only) | `developmental_profile_entries` | T | Specialist | Strengths and difficulties per skill (FR-CP-04) |
| | `assessment_records` | T | Specialist | Assessments entered by staff only (FR-CP-05, D19) |
| | `observations` | T | Specialist | `source = specialist_observation`, private or releasable (FR-CP-08) |
| | `staff_suggestions` | T | System | Derived hints for staff only (FR-CP-07, D19) |
| | `review_marks` | T | Specialist | "Mark reviewed" (FR-MON-11) |
| Content (authored, D28) | `domains` | G | System | 9 domains (TAX§2) |
| | `skills` | G | System | Skill and sub-skill IDs (TAX§2, §5) |
| | `developmental_levels` | G | System | Levels per skill, defined by the clinical owner [Assumption – pending D6] |
| | `engines` | G | System | 25 engines, family F1–F7 (CAT§4, §5, D15), and the 3 gap engines (D29) as `planned` |
| | `engine_skills` | G | System | Eligible skills per engine (FR-LIB-03) |
| | `content_sets`, `content_set_versions` | T/G | System | Item lists and asset references (CAT§2.3) |
| | `media_assets` | T/G | System | Image, audio, animation files in Storage, with origin and licence (NFR-CONT-05) |
| | `activities`, `activity_versions` | T/G | System (import), Admin/Specialist (review) | Exercise identity and immutable published versions with JSON config |
| | `activity_version_skills` | T/G | System | Primary and secondary skills per version |
| | `activity_version_locales` | T/G | System | Per-locale text and audio (D17) |
| | `content_reviews` | T/G | Admin, Specialist | Review lifecycle history (FR-LIB-07) |
| Plan and assignment | `plans` | T | Specialist | One active plan per child (FR-PL-01) |
| | `plan_versions` | T | Specialist (via function) | Immutable snapshots (FR-PL-04) |
| | `goals` | T | Specialist | One skill per goal, criteria set by specialist (FR-PL-02, -03) |
| | `assignments` | T | Specialist | Activity or off-screen task given to a child (FR-AS) |
| | `assignment_history` | T | System (trigger) | Who assigned, who changed what, when |
| Play and results | `devices` | T | Adult on the device | Device registration, last sync (FR-SY-03) |
| | `play_sessions` | T | System (ingest) | One played activity instance |
| | `result_events` | T | System (ingest), append-only | Game events, `source = game` (CAT§2.5) |
| | `trial_facts` | T | System (trigger) | Typed copy of `trial_result` fields for queries |
| | `parent_reports` | T | Guardian | `source = parent_report` (FR-AS-09) |
| | `home_feedback` | T | Guardian | Ready answers after a home activity (D82, FR-PA-17); not a measurement |
| | `skill_summaries` | T | System | Per child, skill, day, context, source (FR-RA-03) |
| Parent visibility | `releases` | T | Specialist | Frozen parent-facing snapshots (D26, FR-PA-05) |
| Rewards | `reward_definitions` | G | System | Milestone rewards, auto-unlock, no prices (D24) |
| | `child_reward_unlocks` | T | System (ingest), device | Unlocked rewards |
| | `child_progress` | T | System | Stars and journey stage (D23) |
| Audit and privacy operations | `audit_log` | T | System only | Append-only audit (NFR-SEC-09, D32) |
| | `deletion_requests` | T | Guardian (request), Admin (approve) | Deletion workflow (NFR-PRIV-07) |
| | `export_requests` | T | Guardian, Admin | Data export (NFR-PRIV-07) |
| | `center_settings` | T | Admin | Defaults (FR-AD-05) and retention parameters |

---

## 5. Relations (Mermaid ER diagrams)

Split into three diagrams so each stays readable. Cardinality notation: `||` exactly one, `o|` zero or one, `|{` one or more, `o{` zero or more.

### 5.1 Tenancy, people, child, consent, clinical

```mermaid
erDiagram
    CENTERS ||--o{ MEMBERSHIPS : has
    PROFILES ||--o{ MEMBERSHIPS : holds
    CENTERS ||--o{ INVITATIONS : issues
    CENTERS ||--o{ CHILDREN : enrols
    CHILDREN ||--o{ GUARDIAN_LINKS : "linked to"
    PROFILES ||--o{ GUARDIAN_LINKS : "is guardian in"
    CHILDREN ||--o{ CASE_ASSIGNMENTS : "assigned to"
    PROFILES ||--o{ CASE_ASSIGNMENTS : "is specialist in"
    CHILDREN ||--|| CHILD_COMFORT_SETTINGS : has
    CHILDREN ||--|| CHILD_ACCOMMODATIONS : has
    CHILDREN ||--|| FREE_PRACTICE_SETTINGS : has
    CHILDREN ||--o| CHILD_AVATARS : has
    CONSENT_TEXTS ||--o{ CONSENT_RECORDS : "version agreed"
    CHILDREN ||--o{ CONSENT_RECORDS : "consent for"
    PROFILES ||--o{ CONSENT_RECORDS : "given by"
    CHILDREN ||--o{ DEVELOPMENTAL_PROFILE_ENTRIES : has
    CHILDREN ||--o{ ASSESSMENT_RECORDS : has
    CHILDREN ||--o{ OBSERVATIONS : has
    CHILDREN ||--o{ STAFF_SUGGESTIONS : has
    SKILLS ||--o{ DEVELOPMENTAL_PROFILE_ENTRIES : about
    SKILLS o|--o{ OBSERVATIONS : about
    CHILDREN ||--o{ RELEASES : "released for"
    OBSERVATIONS o|--o{ RELEASES : "released as"
    CENTERS ||--o{ AUDIT_LOG : records
    CHILDREN ||--o{ DELETION_REQUESTS : "subject of"

    CHILDREN {
        uuid id PK
        uuid center_id FK
        text display_name
        smallint birth_year
        smallint birth_month
        text content_locale
        text status
    }
    CONSENT_RECORDS {
        uuid id PK
        uuid child_id FK
        uuid guardian_user_id FK
        uuid consent_text_id FK
        text action
        timestamptz recorded_at
    }
```

### 5.2 Content model

```mermaid
erDiagram
    DOMAINS ||--o{ SKILLS : groups
    SKILLS o|--o{ SKILLS : "parent of (sub-skill)"
    SKILLS ||--o{ DEVELOPMENTAL_LEVELS : "has levels"
    ENGINES ||--o{ ENGINE_SKILLS : "eligible for"
    SKILLS ||--o{ ENGINE_SKILLS : "trained by"
    ACTIVITIES ||--|{ ACTIVITY_VERSIONS : "versioned as"
    ENGINES ||--o{ ACTIVITY_VERSIONS : "runs"
    ACTIVITY_VERSIONS ||--|{ ACTIVITY_VERSION_SKILLS : targets
    SKILLS ||--o{ ACTIVITY_VERSION_SKILLS : "targeted by"
    ACTIVITY_VERSIONS ||--|{ ACTIVITY_VERSION_LOCALES : "localised as"
    DEVELOPMENTAL_LEVELS o|--o{ ACTIVITY_VERSIONS : "at level"
    CONTENT_SETS ||--|{ CONTENT_SET_VERSIONS : "versioned as"
    CONTENT_SET_VERSIONS ||--o{ ACTIVITY_VERSIONS : "used by"
    MEDIA_ASSETS }o--o{ CONTENT_SET_VERSIONS : "referenced in items"
    MEDIA_ASSETS o|--o{ ACTIVITY_VERSION_LOCALES : "instruction audio"
    ACTIVITY_VERSIONS ||--o{ CONTENT_REVIEWS : "reviewed in"

    ACTIVITY_VERSIONS {
        text activity_id PK
        int version PK
        text engine_id FK
        text review_status
        jsonb config
        text_array locales
    }
```

### 5.3 Plans, assignments, play, results, visibility

```mermaid
erDiagram
    CHILDREN ||--o{ PLANS : has
    PLANS ||--|{ PLAN_VERSIONS : "versioned as"
    PLANS ||--o{ GOALS : contains
    SKILLS ||--o{ GOALS : targets
    CHILDREN ||--o{ ASSIGNMENTS : receives
    PLANS ||--o{ ASSIGNMENTS : contains
    GOALS o|--o{ ASSIGNMENTS : "fed by"
    ACTIVITY_VERSIONS o|--o{ ASSIGNMENTS : "assigned version"
    ASSIGNMENTS ||--o{ ASSIGNMENT_HISTORY : "change log"
    CHILDREN ||--o{ PLAY_SESSIONS : plays
    DEVICES ||--o{ PLAY_SESSIONS : "played on"
    ASSIGNMENTS o|--o{ PLAY_SESSIONS : "instance of"
    PLAN_VERSIONS o|--o{ PLAY_SESSIONS : "under version"
    PLAY_SESSIONS ||--|{ RESULT_EVENTS : emits
    RESULT_EVENTS ||--o| TRIAL_FACTS : "typed copy"
    ASSIGNMENTS ||--o{ PARENT_REPORTS : "reported on"
    CHILDREN ||--o{ SKILL_SUMMARIES : "aggregated in"
    SKILLS ||--o{ SKILL_SUMMARIES : per
    CHILDREN ||--o{ RELEASES : "released for"
    CHILDREN ||--o{ CHILD_REWARD_UNLOCKS : earns
    REWARD_DEFINITIONS ||--o{ CHILD_REWARD_UNLOCKS : "unlocked as"
    CHILDREN ||--|| CHILD_PROGRESS : has

    RESULT_EVENTS {
        uuid event_id PK
        uuid session_id FK
        uuid child_id FK
        text event_type
        text source
        text context
        timestamptz device_time
        smallint device_tz_offset_min
        timestamptz server_received_at
    }
```

---

## 6. Entity dictionary

Core tables have full DDL in section 11. This section lists the fields of every entity, including those without DDL. Types are Postgres types. `→` marks a foreign key.

### 6.1 Tenancy and identity

| Entity | Fields (name: type) | Notes |
| --- | --- | --- |
| `centers` | `id: uuid` · `name: text` · `status: text` (`active`, `suspended`) · `created_at` | Tenant root. One row in the MVP (Binaa Center) |
| `center_settings` | `center_id → centers` (PK) · `default_ui_locale: text` (`ar`) · `default_numeral_style: text` (`western`, `eastern_arabic`, D16) · `unsynced_threshold_hours: int` (FR-SY-07) · `retention: jsonb` (periods per data type, section 17 [Assumption – pending D7]) · `updated_by`, `updated_at` | FR-AD-05 |
| `profiles` | `id: uuid` (= `auth.users.id`) · `display_name: text` · `ui_locale: text` · `status: text` (`active`, `deactivated`) · `created_at` | Email and password stay in Supabase Auth only. No phone number, address or national ID |
| `memberships` | `id: uuid` · `center_id` · `user_id → profiles` · `role: app_role` (`admin`, `specialist`, `guardian`) · `granted_by`, `granted_at` · `revoked_by`, `revoked_at` | Unique active (`center_id`, `user_id`, `role`). Revoking keeps the row |
| `invitations` | `id: uuid` · `center_id` · `email: citext` · `role: app_role` · `token_hash: text` · `expires_at` · `used_at` · `used_by` · `invited_by`, `created_at` | Token stored as hash only. [Suggestion] `email` is cleared after use or expiry |
| `staff_pins` | `user_id` (PK) · `center_id` · `pin_hash: text` (slow hash) · `updated_at` · `failed_attempts: smallint` | Readable by nobody through the API. Checked by a function; `has_staff_pin` answers only whether the caller chose one (BK-150). Open: Q3 (device-only PIN instead) |

### 6.2 Child

| Entity | Fields | Notes |
| --- | --- | --- |
| `children` | `id: uuid` (also the pseudonymous `childRef` in events, see 10.3) · `center_id` · `display_name: text` (nickname, not legal name) · `birth_year: smallint` · `birth_month: smallint` · `content_locale: text` (`ar`, `en`) · `status: text` (`active`, `deactivated`, `deletion_pending`, `anonymised`) · `admin_note: text` (custody or consent exceptions, FR-CP-02) · `created_by`, `created_at`, `deactivated_at` | Field list [Assumption – pending D7] (FR Q10). No diagnosis field (FR-CP-01) |
| `guardian_links` | `id` · `center_id` · `child_id` · `guardian_user_id` · `linked_by`, `linked_at` · `unlinked_by`, `unlinked_at` | No relationship type stored (not needed for the plan) [Suggestion] |
| `case_assignments` | `id` · `center_id` · `child_id` · `specialist_user_id` · `assigned_by`, `assigned_at` · `ended_by`, `ended_at` | Only active rows grant access |
| `child_comfort_settings` | `child_id` (PK) · `center_id` · `sound_on: bool` · `sound_volume: smallint` (0–100) · `animation_on: bool` · `low_stimulation: bool` · `high_contrast: bool` · `row_version: int` · `updated_by`, `updated_at` | Guardians and specialists write (D33) |
| `child_accommodations` | `child_id` (PK) · `center_id` · `tap_to_place: bool` · `numeral_style: text` (D16) · `reinforcement_density: text` · `hint_defaults: jsonb` · `ignore_repeat_ms: int` (NFR-A11Y-10, Later) · `row_version` · `updated_by`, `updated_at` | Specialists write. Guardians read only (P05 shows them read-only) |
| `free_practice_settings` | `child_id` (PK) · `center_id` · `enabled: bool default false` · `allowed_domains: text[]` · `updated_by`, `updated_at` | D27 |
| `child_avatars` | `child_id` (PK) · `center_id` · `avatar_config: jsonb` (preset IDs only) · `updated_at` | No photo of the child. Avatar is chosen from presets |

### 6.3 Consent – see section 16

| Entity | Fields | Notes |
| --- | --- | --- |
| `consent_texts` | `id` · `center_id` (null = global) · `purpose: text` (e.g. `processing_play_data`) · `version: text` (e.g. `2027-01-v1`) · `locale: text` · `body_path: text` (Storage) · `body_sha256: text` · `published_at` · `retired_at` | Immutable once published |
| `consent_records` | `id` · `center_id` · `child_id` · `guardian_user_id` · `consent_text_id` · `action: text` (`given`, `withdrawn`) · `recorded_at` · `method: text` (`in_app`, `paper_recorded_by_admin`) · `recorded_by` · `note: text` | Append-only. Current state = latest row per (child, guardian, purpose) |

### 6.4 Clinical (staff-only)

| Entity | Fields | Notes |
| --- | --- | --- |
| `developmental_profile_entries` | `id` · `center_id` · `child_id` · `skill_id → skills` · `kind: text` (`strength`, `difficulty`) · `note: text` · `author_id`, `created_at`, `updated_at`, `removed_at` | FR-CP-04 |
| `assessment_records` | `id` · `center_id` · `child_id` · `assessed_on: date` · `assessment_type: text` · `summary: text` · `author_id`, `created_at` | Staff entry only. No app route writes here (D19, FR-CP-05). Attachments Later (bucket `clinical-documents`) |
| `observations` | `id` · `center_id` · `child_id` · `skill_id` (nullable) · `source: text` = `specialist_observation` (check) · `context: text` (`center_session`, `home`, `other`) · `visibility: text` (`private`, `releasable`) · `observed_on: date` · `rating: text` (nullable, scale set by D6) · `body: text` · `author_id`, `created_at` | FR-CP-08, TAX§4.3 (skills the app measures poorly) |
| `staff_suggestions` | `id` · `center_id` · `child_id` · `kind: text` (`criteria_met`, `many_assisted`, `no_home_activity`, …) · `skill_id`, `goal_id` (nullable) · `computed_at` · `dismissed_by`, `dismissed_at` | System-derived, non-diagnostic codes; text comes from ARB. Never readable by guardians (D19) |
| `review_marks` | `id` · `center_id` · `child_id` · `reviewed_up_to: timestamptz` (server time) · `note: text` · `reviewer_id`, `created_at` | FR-MON-11 |

### 6.5 Content – see section 8

| Entity | Fields | Notes |
| --- | --- | --- |
| `domains` | `code: text` PK (`COG` … `DLS`) · `display_order: smallint` · `status` | Names from ARB (TAX§1) |
| `skills` | `id: text` PK (`COG.MEM`, `COG.MEM.01`) · `domain_code` · `parent_skill_id` (sub-skill) · `status` (`active`, `deprecated`) · `replaced_by` · `display_order` · `approved_by_ref: text` | IDs never reused (TAX§2) |
| `developmental_levels` | `id: text` PK (`COG.MEM:L1`) · `skill_id` · `code: text` (`L1`) · `ordinal: smallint` · `status` | Content defined by the clinical owner [Assumption – pending D6] |
| `engines` | `id: text` PK (`ENG.MEMORY_CARDS`) · `family: text` (`F1`–`F7`, D15) · `config_schema_version: int` · `difficulty_dimensions: jsonb` · `min_app_version: text` · `status` (`planned`, `available`, `retired`) | CAT§4 |
| `engine_skills` | `engine_id`, `skill_id` (PK pair) | FR-LIB-03 eligibility |
| `content_sets` | `id: text` PK (`CS-ANIMALS-01`) · `center_id` (null = global) · `created_at` | |
| `content_set_versions` | `content_set_id`, `version: int` (PK) · `items: jsonb` (`itemId`, asset IDs, label keys per locale, tags) · `scenes: jsonb` · `paths: jsonb` · `review_status` · `published_at` | CAT§2.3 |
| `media_assets` | `id: uuid` · `center_id` (null = global) · `bucket: text` · `path: text` · `kind: text` (`image`, `audio`, `animation`) · `locale: text` (null = locale-neutral) · `variant_of: uuid` · `variant: text` (`base`, `low_stimulation`, `high_contrast`) · `mirror_in_rtl: bool default false` · `audio_origin: text` (`recorded`, `tts`, D18) · `origin_note: text` · `licence_note: text` · `bytes: int` · `sha256: text` | NFR-CONT-04, -05, -07 |
| `activities` | `id: text` PK (`ACT-MEM-0001`) · `center_id` (null = global) · `latest_approved_version: int` · `created_at` | Identity only |
| `activity_versions` | see DDL 11.4 | Immutable after `approved` |
| `activity_version_skills` | `activity_id`, `version`, `skill_id`, `role: text` (`primary`, `secondary`) | Exactly one primary (constraint) |
| `activity_version_locales` | `activity_id`, `version`, `locale` (PK) · `texts: jsonb` (objective, instructions, specialist notes, parent guidance keys or text) · `instruction_audio_id → media_assets` · `has_tts: bool` | D17: one config, texts and audio per locale |
| `content_reviews` | `id` · `activity_id`, `version` · `from_status`, `to_status` · `actor_id` · `comment: text` · `created_at` | FR-LIB-07 history |

### 6.6 Plans and assignments – see section 9

| Entity | Fields | Notes |
| --- | --- | --- |
| `plans` | see DDL 11.5 | Partial unique index: one `active` per child |
| `plan_versions` | `id` · `plan_id` · `center_id` · `child_id` · `version_no: int` · `reason: text` · `snapshot: jsonb` (goals and assignments as they were) · `author_id`, `created_at` | Immutable (FR-PL-04) |
| `goals` | see DDL 11.5 | |
| `assignments` | see DDL 11.5 | |
| `assignment_history` | `id: bigint` · `center_id` · `assignment_id` · `child_id` · `change: text` (`created`, `edited`, `paused`, `resumed`, `replaced`, `ended`, `difficulty_locked`, …) · `changed_by`, `changed_at` · `before: jsonb` · `after: jsonb` | Written by trigger; append-only |

### 6.7 Play and results – see section 10

| Entity | Fields | Notes |
| --- | --- | --- |
| `devices` | `id: uuid` (generated on first launch, stored on the device) · `center_id` · `registered_by` · `kind: text` (`home`, `center_tablet`) · `platform: text` · `app_version: text` · `last_seen_at`, `last_sync_at` · `pending_events_reported: int` · `revoked_at` | No hardware ID, no advertising ID (NFR-PRIV-05) |
| `play_sessions` | see DDL 11.6 | |
| `result_events` | see DDL 11.6 | |
| `trial_facts` | `event_id` (PK, → result_events) · `center_id` · `child_id` · `session_id` · `primary_skill_id` · `context` · `is_free_practice` · `outcome` · `attempts` · `response_ms_first`, `response_ms_final` · `hints_used` · `highest_hint_level` · `assisted`, `independent` · `adult_assisted` · `error_type` · `device_time` | Filled by trigger from `trial_result` payload; same RLS as `result_events` |
| `parent_reports` | see DDL 11.6 | |
| `home_feedback` | see DDL 11.6 | One row per assignment, day and guardian; same day only; no free text (D82) |
| `skill_summaries` | `center_id` · `child_id` · `skill_id` · `skill_role` (`primary`, `secondary`) · `day: date` (device local date) · `context` · `source` · `is_free_practice` · `trials`, `correct_independent`, `correct_assisted`, `incorrect`, `timed_out`, `modelled`, `hints`, `median_response_ms` · `activities_completed`, `activities_stopped_early` · `refreshed_at` | Derived; no cross-skill total column exists (FR-RA-04) |

### 6.8 Visibility, rewards, privacy operations

| Entity | Fields | Notes |
| --- | --- | --- |
| `releases` | see DDL 11.7 | D26 |
| `reward_definitions` | `id: text` PK · `kind: text` (`badge`, `avatar_item`, `sticker`, `character`) · `milestone_rule: jsonb` (e.g. activities completed in a world) · `asset_id` · `status` | D24: no price, no balance column. Rules may not use consecutive days (D23, FR-CM-14) |
| `child_reward_unlocks` | `child_id`, `reward_id` (PK) · `center_id` · `unlocked_device_time` · `server_received_at` | Idempotent on the pair |
| `child_progress` | `child_id` (PK) · `center_id` · `stars_total: int` · `journey_stage: smallint` · `refreshed_at` | Journey stage, never a developmental level (D23) |
| `audit_log` | see DDL 11.8 | |
| `deletion_requests` | `id` · `center_id` · `child_id` · `requested_by` · `requested_at` · `scope: text` (`all_child_data`, `results_only`) · `status: text` (`requested`, `approved`, `executed`, `rejected`) · `decided_by`, `decided_at` · `executed_at` · `reason_code` | Section 17 |
| `export_requests` | `id` · `center_id` · `child_id` · `requested_by` · `status` · `file_path` (bucket `exports`) · `expires_at` | Section 17 |

---

## 7. Source of every result and observation

The brief and TAX§4.3 require that screen data is never mixed with observed real-world performance. BK-020 adds: every result records its source.

| Source value | Table | Who creates it | Context values | Example (fictional) |
| --- | --- | --- | --- | --- |
| `game` | `result_events` (and derived `trial_facts`, `play_sessions`, `skill_summaries`) | The engine, through the ingest function | `home`, `center_session` | Child "Nour" (fictional) plays `ACT-MEM-0001` at home; 12 events arrive after sync |
| `specialist_observation` | `observations` | Specialist in W03 | `center_session`, `home` (reported by the family to the specialist), `other` | Specialist records "took turns with an adult in 3 of 4 rounds" for `SOC.TRN` |
| `parent_report` | `parent_reports` | Guardian in P02 | `home` | Guardian marks the off-screen task "put on shoes with help" as done |

Rules [Suggestion]:

- Each table has a `source` column with a `check` constraint that allows only its own value. This makes the source explicit in every row and in every export, even when tables are combined.
- Tag `free_practice` (D27) is a boolean `is_free_practice` on `play_sessions`, `result_events`, `trial_facts` and `skill_summaries`. It is not a fourth source: the data is still game data.
- `adult_assist` events stay `source = game` (the engine records the trial) with `payload.assistedByRole` (`specialist`, `guardian`). The assist makes the trial assisted (FR-CS-03).
- A security-invoker view `v_child_evidence` unions the three tables with common columns (`child_id`, `skill_id`, `source`, `context`, `occurred_at`, `ref_id`). Dashboards filter by source; aggregations group by source and never add across sources (FR-RA-06). Because the view is `security_invoker`, the RLS of the underlying tables applies (section 20).
- Raw game data is never shown to guardians. Guardians see completion (derived) and released snapshots only (section 12.3).

---

## 8. Content model

### 8.1 Layers

```
domain (COG)                              domains
└── skill (COG.MEM)                        skills
    └── sub-skill (COG.MEM.01) [later]     skills.parent_skill_id
        └── developmental level (L1)       developmental_levels            [Assumption – pending D6]
            └── activity version           activity_versions (engine + config JSON + content set version)
                ├── per-locale texts/audio activity_version_locales → media_assets
                └── difficulty label + engine values in config.engineParams
engine (ENG.MEMORY_CARDS, family F2)       engines, engine_skills (eligible skills)
```

### 8.2 Activity versions and JSON (D28)

- Authoring happens in the repository (`content/`, D17 layout: shared config + per-locale parts), validated in CI against `schemaVersion` (NFR-MAINT-04).
- **Publishing** (W10, FR-LIB-09) runs a server-side import (Edge Function or CI job with the service role) that writes one immutable `activity_versions` row, its `activity_version_skills`, `activity_version_locales`, and any new `media_assets` and `content_set_versions`. [Suggestion]
- `activity_versions.config` stores the locale-neutral JSON config of CAT§2.2 as published (`jsonb`). Columns that RLS, filtering or validation need are **extracted** from the JSON into real columns: `engine_id`, `domain_code`, `developmental_level_id`, `difficulty_label`, `locales`, `suitable_for_home`, `review_status`, `ai_generated`. A check at import makes sure the columns match the JSON.
- Domains, skills, engines and `engine_skills` are written only by generated migrations `*_taxonomy_sync.sql` (`tool/content/taxonomy_sync.py`, BK-120), from `docs/03-skill-taxonomy.md` and `ENGINES` in `tool/content/validate.py`; tests compare the three. Engines that only accept drafts (D29) are `planned`.
- The import (`import_content_bundle`) refuses an unknown domain, skill or engine, and a primary skill that is not in `engine_skills` for the engine (FR-LIB-03, BK-120). `tool/content/upload.py` stores the files in `content-media` first, then calls it.
- Review lifecycle: `draft → in_review → approved → retired` (FR-LIB-07). Only `approved` versions can be referenced by an active assignment (enforced by a trigger on `assignments`). A version with `audio_origin = 'tts'` assets or missing licence notes cannot move to `approved` (FR-LIB-10, NFR-CONT-04/05; trigger).
- `ai_generated = true` versions follow the same approval (NFR-SAFE-08).
- Immutable: once `approved`, a trigger blocks updates to `config`, skills and locales. A change is a new `version` (FR-LIB-06).
- Preview (FR-LIB-05) reads activity versions but writes nothing: there is no child in the call, and the ingest function requires one.

### 8.3 Locale handling

- An activity is offered only in the locales in `activity_versions.locales` (FR-LIB-08, NFR-L10N-10). The assignment trigger warns (dashboard) and the sync pull filters by `children.content_locale`.
- Numerals (D16) are not stored in content. The engine formats numbers from `child_accommodations.numeral_style`.

---

## 9. Plans, goals, assignments

### 9.1 Plans and versions

- `plans`: at most one `active` plan per child (partial unique index; FR-PL-01).
- Every save of a plan, goal or assignment that changes the plan goes through a function `save_plan_change(plan_id, expected_row_version, reason, changes jsonb)` that:
  1. checks `plans.row_version = expected_row_version`, else returns a conflict (FR-PL-07);
  2. applies the change to `goals` / `assignments`;
  3. writes a new `plan_versions` row with a `snapshot` of goals and assignments and increments `plans.current_version_no`;
  4. writes `audit_log` (FR-MON-12).
- Results link to the plan version active when they happened: `play_sessions.plan_version_id` comes from the device (the version cached with the assignment) and is kept as sent (FR-SY-06).

### 9.2 Goals

- One `skill_id` per goal (FR-PL-02), with `target_level_id`, `clinical_text`, `parent_text jsonb` (FR-PL-08), `mastery_criteria jsonb` with no default (FR-PL-03), `criteria_state` (`not_set`, `set`), `status` (`active`, `criteria_met_pending_review`, `closed`).
- The system can set `criteria_met_pending_review`; only a specialist action sets `closed` or changes the level (FR-PL-05).

### 9.3 Assignments – who assigned and when changed

- `assignments` carries `created_by/created_at` (who assigned, when) and `updated_by/updated_at` (last change).
- Every insert and update fires a trigger that writes `assignment_history` with the change type, actor (`auth.uid()`), server time and before/after JSON. History is append-only (FR-AS-07: "history shows who paused it and when").
- `kind`: `activity` (requires `activity_id` + `activity_version`) or `offscreen_task` (requires `task_text jsonb`; FR-AS-09).
- `goal_id` is nullable: for a child without goals (D19) `skill_id` is required instead (check: `goal_id is not null or skill_id is not null`). Whether this is allowed clinically is open (FR Q2).
- `place` (`center`, `home`, `both`), `frequency_per_week`, `days smallint[]` (ISO weekday), `order_index` (FR-AS-02, -03, FR-CM-02).
- `overrides jsonb` within the activity's bounds (FR-AS-04); `difficulty_mode` (`fixed`, `recommend`, `auto_within_bounds`), `difficulty_bounds jsonb`, `difficulty_locked bool`, `locked_by` (FR-AS-05).
- `parent_guidance jsonb` per locale (FR-AS-06).
- `status` (`active`, `paused`, `ended`, `replaced`) and `replaced_by` (FR-AS-07). Retired activity versions keep working (FR-LIB-11).

---

## 10. Sessions, result events and sync

### 10.1 Play sessions

A `play_sessions` row is one run of one activity. Its `id` is generated on the device (UUID) so events can reference it offline. The ingest function creates it from the first event it sees (`activity_started`, or any event if that one was lost) and completes it from `activity_ended`.

### 10.2 Result events

- `event_id uuid primary key`, generated on the device (UUID v4) when the event is created, before it is queued (NFR-OFF-04). The ingest function inserts with `on conflict (event_id) do nothing`. A resend returns `duplicate`, not an error.
- Append-only (NFR-OFF-05): no `update` or `delete` policy for any API role; a trigger rejects updates. Only the deletion workflow (service role) removes rows.
- `event_type`: `activity_started`, `trial_result`, `hint_shown`, `adult_assist`, `difficulty_recommendation`, `activity_ended` (CAT§2.5). New types need a migration (check constraint) so the schema stays explicit.
- Common fields as columns (`child_id`, `session_id`, `assignment_id`, `plan_version_id`, `activity_id`, `activity_version`, `engine_id`, `primary_skill_id`, `secondary_skill_ids`, `source`, `context`, `is_free_practice`, `device_id`, `app_version`, `queued_offline`); type-specific fields in `payload jsonb`, validated per type in the ingest function.
- `submitted_by` = `auth.uid()` of the adult session that sent the event. The device does not choose it.

### 10.3 Child reference

CAT§2.5 calls the field `childRef`. [Suggestion] `childRef` is `children.id`: a random UUID that means nothing on its own. A separate pseudonym column adds a mapping to maintain without adding protection, because the server holds both anyway. Name and birth data live only in `children` (NFR-PRIV-03). Logs carry this UUID only (NFR-PRIV-04).

### 10.4 Device time and server time

| Column | Set by | Used for |
| --- | --- | --- |
| `device_time timestamptz` | Device clock at the moment of the event | "When the child played": trends, local day for summaries and adherence (FR-MON-05) |
| `device_tz_offset_min smallint` | Device | Local date at home or center (summary `day`) |
| `server_received_at timestamptz default now()` | Server | "New since last review" (FR-MON-10), sync health, retention clock, audit |
| `queued_offline bool` | Device | Shows that the event waited in the queue |
| `clock_suspect bool` | Ingest function | Set when `device_time` is more than a tolerance (e.g. 10 min) after `server_received_at`, or before the device registration. Such events are kept and flagged, not rejected [Suggestion] |

Ordering inside a session uses `device_time`, then `payload.trialIndex`.

### 10.5 Sync model (D4 option C)

**Pull (server → device), server authoritative**

- RPC `sync_pull(child_id uuid, since timestamptz)` returns, for one child the caller may open in child mode: active assignments (filtered by context: `home`/`both` for a guardian session, `center`/`both` for a specialist session, FR-AS-02), the referenced activity versions with locale rows and asset paths, comfort settings, accommodations, free-practice settings and allowed activities (D27), avatar, reward definitions and unlocks, and tombstones (ended/paused assignments, unlinked child, withdrawn consent).
- Delta by `updated_at > since`. The response carries a new cursor (server time). The device keeps only what it receives (NFR-OFF-01, -10).
- Media is downloaded from Storage by path (section 13), cached, and checked by `sha256`.

**Push (device → server)**

- RPC `ingest_events(device_id uuid, events jsonb)` takes a batch. Per event it returns `accepted`, `duplicate` or `rejected` with a reason code (`no_consent`, `not_linked`, `unknown_assignment`, `invalid_payload`). Accepted and duplicate events are removed from the device queue. Rejected events are kept on the device for a limited time and reported (NFR-OFF-11) [Suggestion].
- Checks inside `ingest_events` (security definer, see 12.2): caller may open this child (guardian link or case assignment); active consent exists (FR-ID-09); `context` matches the caller's role (guardian → `home`, specialist → `center_session`); `assignment_id` belongs to the child, or `is_free_practice = true`; payload valid for the event type.
- RPC `push_parent_reports(reports jsonb)` (idempotent on client UUID) and normal `update` on `child_comfort_settings` with `row_version` for comfort settings.
- RPC `guardian_home_feedback(p_child, p_assignment, p_answers, p_day, p_device_time)` replaces the caller's ready answers of that day; an empty list removes the row (D82). It needs a connection, like the done / not-done mark (`guardian_report_task`).
- `devices.last_sync_at` and `pending_events_reported` are updated on every push (FR-SY-03, -04).

**Conflicts (NFR-OFF-06)**

| Case | Rule [Suggestion] |
| --- | --- |
| Assignment paused or replaced while the device was offline | Events from the old assignment are still accepted and keep their IDs and version. The next pull removes it from C03 |
| Activity version retired | Events with the old `activity_version` are accepted and labelled with it (FR-SY-06) |
| Free practice switched off while offline (D27) | Events are accepted (no data loss) and flagged `policy_late = true`; staff-only anyway |
| Consent withdrawn while offline | Events are rejected with `no_consent`; the device purges the child at the next pull [Assumption – pending D7] |
| Comfort settings edited on two devices | Last write by server time wins; the specialist's later change wins over an older guardian change. `row_version` detects stale writes and the device re-pulls |
| Plans, accommodations, goals | Never written from a device; no conflict possible |
| Reward unlocked on the device offline | Device unlocks locally (no waiting for the child); the server recomputes unlocks from `activity_ended` events and upserts `child_reward_unlocks` (idempotent). Rewards are never taken back [Suggestion] |

---

## 11. Postgres schema sketch (core tables)

SQL verified to run on PostgreSQL 16 with Supabase auth/storage stubs on 2026-12-06 (all ```sql blocks of this document, concatenated top to bottom, zero errors); RLS behaviour not tested beyond the smoke test in section 20.

Sketch for Supabase Postgres. Not a migration yet: names, types and constraints are reviewed in BK-021 and become versioned migrations later (NFR-REL-07). Schemas [Suggestion]:

- `public` – tables exposed through the Supabase Data API, all with RLS.
- `private` – helper functions used by policies (`security definer`) and internal tables (`staff_pins`). Not exposed, as the Supabase docs advise (section 20).
- RPCs that clients must call (`ingest_events`, `sync_pull`, `admin_read_child_clinical`, …) are `security definer` functions in `public` on purpose. Each one checks the caller itself and sets `search_path = ''`.

### 11.1 Types and tenancy

```sql
create schema if not exists private;                 -- helper functions, not exposed via the Data API
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;         -- policies run as the caller and call these helpers
create extension if not exists citext;
create extension if not exists pgcrypto;                -- gen_random_uuid() is built in on PG13+, kept for clarity

create type app_role        as enum ('admin', 'specialist', 'guardian');
create type result_source   as enum ('game', 'specialist_observation', 'parent_report');
create type play_context    as enum ('home', 'center_session');
create type review_status   as enum ('draft', 'in_review', 'approved', 'retired');
create type assignment_place  as enum ('center', 'home', 'both');
create type assignment_status as enum ('active', 'paused', 'ended', 'replaced');

create table public.centers (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  status      text not null default 'active' check (status in ('active','suspended')),
  created_at  timestamptz not null default now()
);

create table public.profiles (
  id            uuid primary key references auth.users (id) on delete cascade,
  display_name  text not null,
  ui_locale     text not null default 'ar' check (ui_locale in ('ar','en')),
  status        text not null default 'active' check (status in ('active','deactivated')),
  created_at    timestamptz not null default now()
);

create table public.memberships (
  id          uuid primary key default gen_random_uuid(),
  center_id   uuid not null references public.centers (id),
  user_id     uuid not null references public.profiles (id),
  role        app_role not null,
  granted_by  uuid references public.profiles (id),
  granted_at  timestamptz not null default now(),
  revoked_by  uuid references public.profiles (id),
  revoked_at  timestamptz
);
create unique index memberships_one_active
  on public.memberships (center_id, user_id, role) where revoked_at is null;
create index on public.memberships (user_id) where revoked_at is null;
```

### 11.2 Child, links, settings

```sql
create table public.children (
  id              uuid primary key default gen_random_uuid(),   -- also the pseudonymous childRef
  center_id       uuid not null references public.centers (id),
  display_name    text not null,                                -- nickname, not legal name [Assumption – pending D7]
  birth_year      smallint check (birth_year between 2000 and 2100),
  birth_month     smallint check (birth_month between 1 and 12),
  content_locale  text not null default 'ar' check (content_locale in ('ar','en')),
  status          text not null default 'active'
                  check (status in ('active','deactivated','deletion_pending','anonymised')),
  admin_note      text,
  created_by      uuid references public.profiles (id),
  created_at      timestamptz not null default now(),
  deactivated_at  timestamptz,
  unique (center_id, id)          -- target for composite tenant FKs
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
create index on public.guardian_links (guardian_user_id) where unlinked_at is null;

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
create index on public.case_assignments (specialist_user_id) where ended_at is null;

-- D33: comfort settings (guardian + specialist) and clinical accommodations
-- (specialist only) are separate tables, because RLS works per row, not per column.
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
  numeral_style          text not null check (numeral_style in ('western','eastern_arabic')),  -- default from center_settings (D16)
  reinforcement_density  text,          -- values set with the clinical owner [Assumption – pending D6]
  hint_defaults          jsonb not null default '{}'::jsonb,
  row_version            integer not null default 1,
  updated_by             uuid references public.profiles (id),
  updated_at             timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id) on delete cascade
);

create table public.free_practice_settings (            -- D27
  child_id         uuid primary key,
  center_id        uuid not null,
  enabled          boolean not null default false,
  allowed_domains  text[]  not null default '{}',
  updated_by       uuid references public.profiles (id),
  updated_at       timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id) on delete cascade
);
```

### 11.3 Consent

```sql
create table public.consent_texts (
  id            uuid primary key default gen_random_uuid(),
  center_id     uuid references public.centers (id),    -- null = global text
  purpose       text not null,                          -- e.g. 'processing_play_data' [Assumption – pending D7]
  version       text not null,                          -- e.g. '2027-01-v1'
  locale        text not null check (locale in ('ar','en')),
  body_path     text not null,                          -- object in bucket 'consent-texts'
  body_sha256   text not null,
  published_at  timestamptz,
  retired_at    timestamptz,
  unique (center_id, purpose, version, locale)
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
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index on public.consent_records (child_id, recorded_at desc);
```

### 11.4 Content

Tables in dependency order. `content_reviews` (6.5) is left out of the sketch.

```sql
create table public.domains (
  code           text primary key check (code ~ '^[A-Z]{3}$'),
  display_order  smallint not null,
  status         text not null default 'active' check (status in ('active','deprecated'))
);

create table public.skills (
  id               text primary key check (id ~ '^[A-Z]{3}\.[A-Z]{3}(\.[0-9]{2})?$'),   -- TAX§2
  domain_code      text not null references public.domains (code),
  parent_skill_id  text references public.skills (id),
  status           text not null default 'active' check (status in ('active','deprecated')),
  replaced_by      text references public.skills (id),
  display_order    smallint not null
);

create table public.developmental_levels (               -- content from the clinical owner [Assumption – pending D6]
  id        text primary key,                            -- e.g. 'COG.MEM:L1'
  skill_id  text not null references public.skills (id),
  code      text not null,                               -- 'L1'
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
  center_id      uuid references public.centers (id),     -- null = global
  bucket         text not null,
  path           text not null,
  kind           text not null check (kind in ('image','audio','animation')),
  locale         text check (locale in ('ar','en')),      -- null = locale-neutral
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
  id          text primary key,                           -- 'CS-ANIMALS-01'
  center_id   uuid references public.centers (id),
  created_at  timestamptz not null default now()
);

create table public.content_set_versions (
  content_set_id  text not null references public.content_sets (id),
  version         integer not null check (version > 0),
  items           jsonb not null,
  scenes          jsonb,
  paths           jsonb,
  review_status   review_status not null default 'draft',
  published_at    timestamptz,
  primary key (content_set_id, version)
);

create table public.activities (
  id                       text primary key,               -- 'ACT-MEM-0001'
  center_id                uuid references public.centers (id),   -- null = global library
  latest_approved_version  integer,
  created_at               timestamptz not null default now()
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
  config                  jsonb not null,                  -- CAT§2.2, locale-neutral, as published (D28)
  config_sha256           text not null,
  review_status           review_status not null default 'draft',
  ai_generated            boolean not null default false,
  authored_by_ref         text,                            -- author name/ref from the repo commit
  approved_by             uuid references public.profiles (id),
  approved_at             timestamptz,
  published_by            uuid references public.profiles (id),
  published_at            timestamptz,
  primary key (activity_id, version),
  foreign key (content_set_id, content_set_version)
    references public.content_set_versions (content_set_id, version),
  check (review_status <> 'approved' or (approved_by is not null and approved_at is not null))
);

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
  texts                 jsonb not null,    -- objective, instructions, specialistNotes, parentGuidance
  instruction_audio_id  uuid references public.media_assets (id),
  has_tts               boolean not null default false,   -- blocks approval (D18, FR-LIB-10)
  primary key (activity_id, version, locale),
  foreign key (activity_id, version) references public.activity_versions (activity_id, version)
);
```


### 11.5 Plans, goals, assignments

```sql
create table public.plans (
  id                  uuid primary key default gen_random_uuid(),
  center_id           uuid not null,
  child_id            uuid not null,
  status              text not null default 'draft' check (status in ('draft','active','closed')),
  review_date         date,
  current_version_no  integer not null default 0,
  row_version         integer not null default 1,           -- optimistic lock, FR-PL-07
  created_by          uuid not null references public.profiles (id),
  created_at          timestamptz not null default now(),
  updated_by          uuid references public.profiles (id),
  updated_at          timestamptz not null default now(),
  unique (center_id, id),
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create unique index one_active_plan_per_child on public.plans (child_id) where status = 'active';

create table public.plan_versions (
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
  foreign key (center_id, plan_id) references public.plans (center_id, id)
);

create table public.goals (
  id                uuid primary key default gen_random_uuid(),
  center_id         uuid not null,
  plan_id           uuid not null,
  child_id          uuid not null,
  skill_id          text not null references public.skills (id),
  target_level_id   text references public.developmental_levels (id),
  clinical_text     text,
  parent_text       jsonb,                       -- {"ar": "...", "en": "..."} (FR-PL-08)
  mastery_criteria  jsonb,                       -- no default (FR-PL-03) [Assumption – pending D6]
  criteria_state    text not null default 'not_set' check (criteria_state in ('not_set','set')),
  status            text not null default 'active'
                    check (status in ('active','criteria_met_pending_review','closed')),
  created_by        uuid not null references public.profiles (id),
  created_at        timestamptz not null default now(),
  updated_by        uuid references public.profiles (id),
  updated_at        timestamptz not null default now(),
  unique (center_id, id),
  foreign key (center_id, plan_id) references public.plans (center_id, id)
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
  place               assignment_place not null,
  frequency_per_week  smallint check (frequency_per_week between 1 and 14),
  days                smallint[],                 -- ISO weekday 1–7
  order_index         smallint not null default 0,
  overrides           jsonb not null default '{}'::jsonb,
  difficulty_mode     text not null default 'fixed' check (difficulty_mode in ('fixed','recommend','auto_within_bounds')),
  difficulty_bounds   jsonb,
  difficulty_locked   boolean not null default false,
  locked_by           uuid references public.profiles (id),
  parent_guidance     jsonb,
  status              assignment_status not null default 'active',
  replaced_by         uuid references public.assignments (id),
  row_version         integer not null default 1,
  created_by          uuid not null references public.profiles (id),   -- who assigned
  created_at          timestamptz not null default now(),             -- when assigned
  updated_by          uuid references public.profiles (id),           -- who changed last
  updated_at          timestamptz not null default now(),             -- when changed last
  unique (center_id, id),
  foreign key (center_id, child_id) references public.children (center_id, id),
  foreign key (center_id, plan_id)  references public.plans (center_id, id),
  foreign key (center_id, goal_id)  references public.goals (center_id, id),
  foreign key (activity_id, activity_version) references public.activity_versions (activity_id, version),
  check (goal_id is not null or skill_id is not null),
  check ((kind = 'activity' and activity_id is not null and activity_version is not null)
      or (kind = 'offscreen_task' and task_text is not null))
);
create index on public.assignments (child_id, status);
-- trigger assignments_history_trg: after insert or update → insert into assignment_history
-- trigger assignments_approved_only: before insert/update → activity version must be 'approved'
--   when the row is created or moved to another version (retired versions stay valid, FR-LIB-11)
```

### 11.6 Devices, sessions, events, parent reports

```sql
create table public.devices (
  id                       uuid primary key,          -- generated on the device
  center_id                uuid not null references public.centers (id),
  registered_by            uuid not null references public.profiles (id),
  kind                     text not null check (kind in ('home','center_tablet')),
  platform                 text not null check (platform in ('android','ios','ipados','web')),
  app_version              text not null,
  last_seen_at             timestamptz,
  last_sync_at             timestamptz,
  pending_events_reported  integer,
  revoked_at               timestamptz
);

create table public.play_sessions (
  id                  uuid primary key,                 -- generated on the device
  center_id           uuid not null,
  child_id            uuid not null,
  device_id           uuid not null references public.devices (id),
  assignment_id       uuid,
  plan_version_id     uuid references public.plan_versions (id),
  activity_id         text not null,
  activity_version    integer not null,
  context             play_context not null,
  is_free_practice    boolean not null default false,
  started_device_at   timestamptz,
  ended_device_at     timestamptz,
  completed           boolean,
  started_by          uuid not null references public.profiles (id),  -- adult session owner
  server_received_at  timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id),
  foreign key (center_id, assignment_id) references public.assignments (center_id, id),
  foreign key (activity_id, activity_version) references public.activity_versions (activity_id, version),
  check (assignment_id is not null or is_free_practice)
);
create index on public.play_sessions (child_id, started_device_at desc);

create table public.result_events (                      -- append-only
  event_id             uuid primary key,                  -- client-generated, idempotency key
  center_id            uuid not null,
  child_id             uuid not null,
  session_id           uuid not null references public.play_sessions (id),
  device_id            uuid not null references public.devices (id),
  event_type           text not null check (event_type in
                        ('activity_started','trial_result','hint_shown','adult_assist',
                         'difficulty_recommendation','activity_ended')),
  source               result_source not null default 'game' check (source = 'game'),
  context              play_context not null,
  is_free_practice     boolean not null default false,
  assignment_id        uuid,
  plan_version_id      uuid,
  activity_id          text not null,
  activity_version     integer not null,
  engine_id            text not null references public.engines (id),
  primary_skill_id     text not null references public.skills (id),
  secondary_skill_ids  text[] not null default '{}',
  payload              jsonb not null,                    -- type-specific fields (CAT§2.5)
  device_time          timestamptz not null,
  device_tz_offset_min smallint not null check (device_tz_offset_min between -840 and 840),
  server_received_at   timestamptz not null default now(),
  queued_offline       boolean not null default false,
  clock_suspect        boolean not null default false,
  policy_late          boolean not null default false,
  app_version          text not null,
  submitted_by         uuid not null references public.profiles (id),
  foreign key (center_id, child_id) references public.children (center_id, id)
);
create index on public.result_events (child_id, device_time desc);
create index on public.result_events (child_id, server_received_at desc);
create index on public.result_events (session_id);
-- [Suggestion] range-partition by server_received_at (monthly) once volume needs it;
-- a partitioned table needs the partition key in the primary key, so the idempotency
-- check then moves to a separate unique table event_ids(event_id) – decide in BK-021.
-- trigger result_events_no_update: before update → raise exception
-- trigger result_events_trial_facts: after insert when event_type = 'trial_result' → insert trial_facts

create table public.parent_reports (
  id                  uuid primary key,                -- client-generated, idempotent
  center_id           uuid not null,
  child_id            uuid not null,
  assignment_id       uuid not null,
  source              result_source not null default 'parent_report' check (source = 'parent_report'),
  context             play_context not null default 'home' check (context = 'home'),
  outcome             text not null check (outcome in ('done','not_done')),
  reported_for_date   date not null,
  reported_by         uuid not null references public.profiles (id),
  device_time         timestamptz not null,
  server_received_at  timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id),
  foreign key (center_id, assignment_id) references public.assignments (center_id, id)
);

create table public.home_feedback (
  id                  uuid primary key default gen_random_uuid(),
  center_id           uuid not null,
  child_id            uuid not null,
  assignment_id       uuid not null,
  answers             text[] not null
                      check (cardinality(answers) between 1 and 5
                             and answers <@ array['liked','tired','too_easy','too_difficult','needed_help']::text[]
                             and not (answers @> array['too_easy','too_difficult']::text[])),
  for_date            date not null,
  reported_by         uuid not null references public.profiles (id),
  device_time         timestamptz not null,
  server_received_at  timestamptz not null default now(),
  unique (assignment_id, for_date, reported_by),
  foreign key (center_id, child_id) references public.children (center_id, id),
  foreign key (center_id, assignment_id) references public.assignments (center_id, id)
);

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

create table public.assessment_records (                 -- staff entry only (D19)
  id               uuid primary key default gen_random_uuid(),
  center_id        uuid not null,
  child_id         uuid not null,
  assessed_on      date not null,
  assessment_type  text not null,
  summary          text,
  author_id        uuid not null references public.profiles (id),
  created_at       timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id)
);

create table public.observations (
  id           uuid primary key default gen_random_uuid(),
  center_id    uuid not null,
  child_id     uuid not null,
  skill_id     text references public.skills (id),
  source       result_source not null default 'specialist_observation'
               check (source = 'specialist_observation'),
  context      text not null check (context in ('center_session','home','other')),
  visibility   text not null default 'private' check (visibility in ('private','releasable')),
  observed_on  date not null,
  rating       text,                                   -- scale from the clinical owner [Assumption – pending D6]
  body         text not null,
  author_id    uuid not null references public.profiles (id),
  created_at   timestamptz not null default now(),
  foreign key (center_id, child_id) references public.children (center_id, id)
);
```

### 11.7 Releases (D26)

```sql
create table public.releases (
  id            uuid primary key default gen_random_uuid(),
  center_id     uuid not null,
  child_id      uuid not null,
  kind          text not null check (kind in ('skill_summary','observation','goal_progress','recommendation')),
  skill_id      text references public.skills (id),
  goal_id       uuid,
  observation_id uuid references public.observations (id),
  period_from   date,
  period_to     date,
  content       jsonb not null,     -- frozen parent-facing snapshot, per locale; no raw trial data
  released_by   uuid not null references public.profiles (id),
  released_at   timestamptz not null default now(),
  revoked_by    uuid references public.profiles (id),
  revoked_at    timestamptz,
  foreign key (center_id, child_id) references public.children (center_id, id)
);
-- trigger: kind = 'observation' requires observations.visibility = 'releasable' (FR-CP-08)
```

The snapshot is copied at release time. Later edits by the specialist do not change what the guardian already saw unless the specialist releases again. Revoking hides it at the next sync.

### 11.8 Audit log

```sql
create table public.audit_log (                          -- append-only
  id            bigint generated always as identity primary key,
  center_id     uuid,                                    -- null only for global content events
  occurred_at   timestamptz not null default now(),
  actor_id      uuid,                                    -- auth.uid(); null for system jobs
  actor_roles   app_role[] not null default '{}',        -- roles held at that moment
  actor_kind    text not null check (actor_kind in ('user','system')),
  action        text not null,                           -- see section 18
  target_table  text,
  target_id     text,
  child_id      uuid,                                    -- no FK: entries survive child deletion (pseudonymised)
  purpose       text,                                    -- required for admin clinical reads (D32)
  client        text check (client in ('app','dashboard','edge_function','ci','sql')),
  details       jsonb not null default '{}'::jsonb       -- IDs and field names only, never clinical content
);
create index on public.audit_log (center_id, occurred_at desc);
create index on public.audit_log (child_id, occurred_at desc);
revoke update, delete, truncate on public.audit_log from authenticated, anon;
```

---

### 11.9 Communication (BK-030, D81)

Migrations `20261222220000_communication.sql`, `20261222220001_communication_notify_retention.sql` and `20261223110000_admin_answers_families.sql` (BK-144); tests `backend/supabase/tests/sql/99_communication.sql` and `99_communication_admin.sql`. All tables carry `center_id`. Texts in two languages are `jsonb` `{ar?, en?}` with at least one language.

| Table | Content |
| --- | --- |
| `comm_announcements`, `comm_announcement_children`, `comm_announcement_reads` | Title, text, status (`draft`, `published`, `withdrawn`), audience (`all`, `children`); who read it |
| `comm_messages`, `comm_message_reads` | One conversation per child: sender, text (up to 2000 characters), time, `from_staff`, `from_administration` (written by an admin who is not assigned to the child, set by the server); last read time per person |
| `comm_appointments` | Time, length, place, purpose, note, status (`proposed`, `confirmed`, `change_requested`, `cancelled`), fixed reason and note of the family, `row_version` |
| `comm_documents`, `comm_document_reads` | Title, path, type and size of a shared file; `uploading`, `shared`, `withdrawn`. The original file name is not stored |
| `comm_forms`, `comm_form_answers` | Questions (`yes_no`, `one_choice`, `short_text`) and one answer per child |

Every write goes through a security-definer function (`guardian_comm_*`, `staff_comm_*`). Whatever is bound to a child needs an active child and an active consent. Admins read conversations and answers only through functions that ask for a purpose and write `clinical.read` (D32, D41). Admins answer in every conversation of their center (D83); `comm.message_sent` records it without the text, and the family gets no name, only "administration of the center". `staff_comm_waiting` gives admins the number of conversations that wait for an answer. A family's message is refused with `BNM02` only when the child has no assigned specialist and the center has no admin.

---

## 12. Row Level Security

### 12.1 Helper functions

In schema `private`, `security definer`, `stable`, `set search_path = ''` (section 20). They read the link tables, which avoids recursive policies.

```sql
create function private.has_role(p_center uuid, p_role public.app_role) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.memberships m
                 where m.user_id = (select auth.uid()) and m.center_id = p_center
                   and m.role = p_role and m.revoked_at is null);
$$;

create function private.is_assigned_specialist(p_child uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.case_assignments ca
                 join public.memberships m on m.user_id = ca.specialist_user_id
                  and m.center_id = ca.center_id and m.role = 'specialist' and m.revoked_at is null
                 where ca.child_id = p_child and ca.ended_at is null
                   and ca.specialist_user_id = (select auth.uid()));
$$;

create function private.is_linked_guardian(p_child uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.guardian_links gl
                 join public.memberships m on m.user_id = gl.guardian_user_id
                  and m.center_id = gl.center_id and m.role = 'guardian' and m.revoked_at is null
                 where gl.child_id = p_child and gl.unlinked_at is null
                   and gl.guardian_user_id = (select auth.uid()));
$$;

create function private.has_active_consent(p_child uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  -- at least one guardian whose latest record for the required purpose is 'given'
  -- (which purposes are required: [Assumption – pending D7])
  select exists (
    select 1 from (
      select distinct on (cr.guardian_user_id, ct.purpose) cr.action
      from public.consent_records cr join public.consent_texts ct on ct.id = cr.consent_text_id
      where cr.child_id = p_child and ct.purpose = 'processing_play_data'
      order by cr.guardian_user_id, ct.purpose, cr.recorded_at desc) latest
    where latest.action = 'given');
$$;

create function private.child_active(p_child uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.children c where c.id = p_child and c.status = 'active');
$$;
```

[Suggestion] Roles are read from tables, not from JWT claims. A Custom Access Token Hook could add roles to the JWT for speed, but claims stay stale until the token refreshes (section 20), and a revoked specialist must lose access at once. Revisit if policy performance needs it.

### 12.2 Child on device – what the database enforces

Child mode has no own identity (D22). It runs on the guardian's session (home) or the specialist's session (center tablet). The parental gate and PIN (D11) keep the child out of adult screens on the device; the database cannot tell whether a child or the adult is holding the device. What the database does enforce:

| Guarantee | How |
| --- | --- |
| The session can only touch children the adult may open | All child-mode reads go through `sync_pull(child_id, …)`, which checks `is_linked_guardian` or `is_assigned_specialist`, `child_active` and, for guardians, `has_active_consent` |
| Child mode receives only what it plays | `sync_pull` returns assignments, activity versions, settings, avatar and rewards; never observations, summaries, other children, or clinical notes (NFR-OFF-01) |
| Results are written only through ingest | No `insert` policy on `result_events`, `play_sessions`, `trial_facts` for `authenticated`. `ingest_events` (security definer) is the only path, with the checks in 10.5 |
| Context cannot be faked by role | `ingest_events` derives the allowed context from the caller's role for that child (guardian → `home`, specialist → `center_session`) |
| Free practice only when enabled (D27) | `sync_pull` lists free-practice activities only if `free_practice_settings.enabled`; activity-version RLS for guardians (12.4) follows the same rule |
| Results cannot be edited later | No `update`/`delete` policies; update trigger raises an error |

Accepted risk [Suggestion]: a guardian with technical skill could send made-up `game` events for their own child through the API. Such data would affect only their own child's practice data, is labelled `context = home`, and is reviewed by the specialist. Recorded for the security review (NFR-SEC-14).

### 12.3 Policy matrix

`R` select · `I` insert · `U` update · `D` delete · `–` none · `fn` only through a security-definer function (no direct table access) · `own` = linked child (guardian) or assigned child (specialist) · `center` = rows of a center where the user holds the role · `audit` = every call writes `audit_log`.

| Table | Admin | Specialist | Guardian | Child mode (adult session) |
| --- | --- | --- | --- | --- |
| `centers`, `center_settings` | R U center | R center | R center (name only, via view) | – |
| `profiles` | R center members | R self + colleagues + guardians of own children (name only) | R U self | – |
| `memberships`, `invitations` | R I U center | R self | R self | – |
| `children` | R I U center | R own | R own | fn `sync_pull` |
| `guardian_links`, `case_assignments` | R I U center | R own | R own (own links) | – |
| `child_comfort_settings` | R center | R U own | **R U own (D33)** | fn `sync_pull` |
| `child_accommodations` | R center | R U own | **R own only (D33)** | fn `sync_pull` |
| `free_practice_settings` | R center | R U own **(D27)** | – | fn `sync_pull` |
| `child_avatars` | R center | R U own | R U own | fn |
| `consent_texts` | R I center | R | R | – |
| `consent_records` | R center, I (paper exception) | R own | R I own (give, withdraw) | – |
| `developmental_profile_entries`, `assessment_records` | **fn audit (D32)** | R I U own | – | – |
| `observations` | **fn audit (D32)** | R I U own | – (only via `releases`) | – |
| `staff_suggestions` | **fn audit (D32)** | R U own (dismiss) | – (D19) | – |
| `plans`, `plan_versions`, `goals` | **fn audit (D32)** | R own; writes via fn `save_plan_change` | – (parent text via `releases`) | – |
| `assignments` | **fn audit (D32)** | R I U own | R own, `place in ('home','both')` only | fn `sync_pull` |
| `assignment_history` | **fn audit (D32)** | R own | – | – |
| `devices` | R center | R center tablets + devices of own children | R U own devices | fn `ingest_events` updates |
| `play_sessions`, `result_events`, `trial_facts`, `skill_summaries` | **fn audit (D32)** | R own | **– (D26)**; completion via fn `guardian_completion` | I via fn `ingest_events` only |
| `parent_reports` | **fn audit (D32)** | R own | R I own | – |
| `home_feedback` | **fn audit (D32)** | R own | R own; writes via fn `guardian_home_feedback` | – |
| `releases` | **fn audit (D32)** | R I U own (release, revoke) | **R own where `revoked_at is null` (D26)** | – |
| `review_marks` | **fn audit (D32)** | R I own | – | – |
| `domains`, `skills`, `developmental_levels`, `engines`, `engine_skills` | R | R | R | R (cached) |
| `activities`, `activity_versions`, locales, skills, content sets, `media_assets` | R all; U review status via fn `review_activity` | R approved + review queue; U via fn `review_activity` | R approved versions assigned to own child, or allowed by free practice (D27) | fn `sync_pull` |
| `content_reviews` | R I | R I | – | – |
| `reward_definitions` | R | R | R | R |
| `child_reward_unlocks`, `child_progress` | R center | R own | R own | fn |
| `audit_log` | R center (viewer Later, FR-AD-06) | – | – | – |
| `comm_*` (11.9) | fn; messages and form answers **fn audit (D32)** | fn, own children and own items | fn, own children; published or shared items only | – |
| `deletion_requests`, `export_requests` | R U center | R own | R I own | – |

Notes:

- Specialists and guardians never get `delete` on clinical or result tables. Removal of a mistaken observation is a soft delete (`removed_at`) with audit [Suggestion].
- Insert and update policies always use `with check` that repeats the ownership rule and forces `center_id` to match the child's center (no cross-tenant writes).
- Every policy names the role `to authenticated`; no policy is written for `anon` (section 20).

### 12.4 How the decisions are enforced

**D26 – parents see completion immediately, progress and notes only after release**

1. Guardians have **no** policy on `result_events`, `trial_facts`, `play_sessions`, `skill_summaries`, `observations`, `goals`, `plans`, `staff_suggestions`. Any direct query returns zero rows.
2. Completion ("done / not done") comes from `guardian_completion(child_id, from, to)`, a security-definer function that checks `is_linked_guardian` and returns only `(assignment_id, local_day, completed boolean)` from `play_sessions` with `is_free_practice = false` and `context = 'home'`. No accuracy, hints, response times or skill figures. It is visible as soon as the events are synced (no release needed).
3. Per-skill progress, goal progress, recommendations and releasable observations reach guardians only as rows in `releases`:

```sql
create policy guardian_reads_released on public.releases
  for select to authenticated
  using (revoked_at is null and private.is_linked_guardian(child_id));

create policy specialist_manages_releases on public.releases
  for all to authenticated
  using (private.is_assigned_specialist(child_id))
  with check (private.is_assigned_specialist(child_id) and released_by = (select auth.uid()));
```

4. Release and revoke write `audit_log` (`release.created`, `release.revoked`; FR-PA-05).

**D27 – free practice only if the specialist enables it**

- `free_practice_settings` is writable only by an assigned specialist; it defaults to `enabled = false` (row created with the child).
- Guardians can read activity versions only if assigned or allowed by free practice:

```sql
-- The check reads guardian_links and free_practice_settings, which the guardian
-- cannot select directly (12.3), so it runs in a security-definer helper.
create function private.guardian_may_play(p_activity text, p_version integer,
                                          p_domain text, p_home boolean) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.guardian_links gl
    where gl.guardian_user_id = (select auth.uid()) and gl.unlinked_at is null
      and (
        exists (select 1 from public.assignments a
                where a.child_id = gl.child_id and a.status = 'active'
                  and a.place in ('home','both')
                  and a.activity_id = p_activity and a.activity_version = p_version)
        or exists (select 1 from public.free_practice_settings f
                   where f.child_id = gl.child_id and f.enabled
                     and p_domain = any (f.allowed_domains) and p_home)));
$$;

create policy guardian_reads_playable_versions on public.activity_versions
  for select to authenticated
  using (review_status = 'approved'
         and private.guardian_may_play(activity_id, version, domain_code, suitable_for_home));
```

- `ingest_events` accepts `is_free_practice = true` events only for children with a `free_practice_settings` row (late events after switch-off are kept and flagged, 10.5). Free-practice results are excluded from `guardian_completion` and from release snapshots (FR-AS-08).

**D32 – admin sees clinical data, every access logged**

- Postgres has no `select` trigger, so a plain RLS policy cannot log reads. [Suggestion] Admins get **no direct select policy** on clinical tables. They read through functions such as:

```sql
create function public.admin_read_child_clinical(p_child uuid, p_purpose text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_center uuid; v_result jsonb;
begin
  select center_id into v_center from public.children where id = p_child;
  if v_center is null or not private.has_role(v_center, 'admin') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if coalesce(trim(p_purpose), '') = '' then
    raise exception 'purpose required' using errcode = '22023';
  end if;
  insert into public.audit_log (center_id, actor_id, actor_roles, actor_kind, action,
                                target_table, child_id, purpose, client)
  values (v_center, (select auth.uid()), array['admin']::public.app_role[], 'user',
          'clinical.read', 'children', p_child, p_purpose, 'dashboard');
  select jsonb_build_object(
           'profile',      (select jsonb_agg(e) from public.developmental_profile_entries e where e.child_id = p_child),
           'assessments',  (select jsonb_agg(a) from public.assessment_records a where a.child_id = p_child),
           'observations', (select jsonb_agg(o) from public.observations o where o.child_id = p_child)
           -- plan, assignments, summaries: same pattern
         ) into v_result;
  return v_result;
end $$;
```

- The audit row and the read happen in the same transaction, so there is no read without a log entry.
- A person who is admin **and** assigned specialist reads through the normal specialist policies for their own cases (no admin log needed for those; their staff profile access is logged as described in section 18).
- Defence in depth [Suggestion]: enable the `pgaudit` extension with object logging on the clinical tables, so the Postgres logs also record every statement that reads them (section 20). These logs do not contain `auth.uid()`, so they complement `audit_log` but do not replace it.
- Consent text must tell guardians that center administrators can see clinical data and that this is logged (D32 note) [Assumption – pending D7].

**D33 – parents may change only comfort settings**

- Comfort and clinical settings are split into two tables (11.2). RLS is row-based; Supabase API users all share the `authenticated` database role, so column privileges cannot tell a guardian from a specialist. Splitting the table makes the rule a plain policy:

```sql
create policy guardian_updates_comfort on public.child_comfort_settings
  for update to authenticated
  using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id))
  with check (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id));

create policy staff_updates_accommodations on public.child_accommodations
  for update to authenticated
  using (private.is_assigned_specialist(child_id))
  with check (private.is_assigned_specialist(child_id));

create policy family_reads_accommodations on public.child_accommodations
  for select to authenticated
  using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id)
         or private.has_role(center_id, 'admin'));
```

- Accommodations are not "clinical data" in the D32 sense [Suggestion], so admins read them directly; this is listed as Q6 for confirmation.
- A trigger `bump_row_version` increments `row_version` and sets `updated_by = auth.uid()`, `updated_at = now()`; an audit row records `settings.comfort_changed` or `settings.accommodation_changed`.

**Consent gate (FR-ID-09)**

- `ingest_events` and `push_parent_reports` reject any child without `has_active_consent`.
- `sync_pull` refuses guardian child-mode data for a child without consent (the app shows the consent screen A05 instead).

### 12.5 Example policies (specialist, guardian, tenant)

```sql
alter table public.observations enable row level security;

create policy specialist_reads_own_observations on public.observations
  for select to authenticated
  using (private.is_assigned_specialist(child_id));

create policy specialist_writes_own_observations on public.observations
  for insert to authenticated
  with check (private.is_assigned_specialist(child_id)
              and author_id = (select auth.uid())
              and center_id = (select c.center_id from public.children c where c.id = child_id));

alter table public.assignments enable row level security;

create policy guardian_reads_home_assignments on public.assignments
  for select to authenticated
  using (place in ('home','both') and private.is_linked_guardian(child_id));

create policy specialist_all_own_assignments on public.assignments
  for all to authenticated
  using (private.is_assigned_specialist(child_id))
  with check (private.is_assigned_specialist(child_id));

alter table public.children enable row level security;

create policy admin_manages_children on public.children
  for all to authenticated
  using (private.has_role(center_id, 'admin'))
  with check (private.has_role(center_id, 'admin'));

create policy family_and_staff_read_child on public.children
  for select to authenticated
  using (private.is_linked_guardian(id) or private.is_assigned_specialist(id));
```

RLS on every table and API grants. [Suggestion] Supabase grants table privileges to `anon` and `authenticated` by default in `public` [Unverified]; the sketch states the grants explicitly so the script behaves the same on plain Postgres. RLS then decides which rows each caller sees.

```sql
do $$
declare t record;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t.tablename);
  end loop;
end $$;

revoke all on all tables in schema public from anon;          -- no anonymous access at all
grant select, insert, update on all tables in schema public to authenticated;
revoke insert, update on public.result_events, public.play_sessions, public.audit_log from authenticated;  -- ingest and triggers only
revoke update, delete, truncate on public.audit_log from authenticated;

create policy family_and_staff_read_comfort on public.child_comfort_settings
  for select to authenticated
  using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id)
         or private.has_role(center_id, 'admin'));

create policy family_and_staff_read_links on public.guardian_links
  for select to authenticated
  using (guardian_user_id = (select auth.uid()) or private.is_assigned_specialist(child_id)
         or private.has_role(center_id, 'admin'));

create policy specialist_reads_own_results on public.result_events
  for select to authenticated
  using (private.is_assigned_specialist(child_id));       -- no guardian policy (D26)
```

CI rule (NFR-SEC-02): a test lists every table in `public` and fails if `relrowsecurity` is false. A policy test suite runs the negative cases of FR-PA-08, FR-RA-11, FR-CP-07 (guardian and admin cannot read raw trials or suggestions directly) and cross-center cases (NFR-SEC-03).

---

## 13. Storage buckets

Supabase Storage access is controlled by RLS policies on `storage.objects`; signed URLs skip the policy check at download because the check happens when the URL is created (section 20).

| Bucket | Public? | Content | Path convention | Read | Write |
| --- | --- | --- | --- | --- | --- |
| `content-media` | Private [Suggestion] | Published images, audio, animations (no personal data) | `global/<asset-sha256>.<ext>` or `<center_id>/<asset-sha256>.<ext>` | Any authenticated member of a center (policy: first folder is `global` or a center the user belongs to) | Service role (publish import) only |
| `content-drafts` | Private | Draft assets under review, TTS drafts (D18) | `<center_id>/<activity_id>/<version>/…` | Admin, specialists (reviewers) | Service role |
| `consent-texts` | Private | Consent and privacy texts per version and locale | `<center_id or global>/<purpose>/<version>/<locale>.md` | Authenticated | Service role / admin via function |
| `reports` (Later, FR-RP-02) | Private | Generated PDF reports | `<center_id>/<child_id>/<report_id>.pdf` | Short-lived signed URL created by a function that checks access and writes audit (NFR-SEC-12) | Service role |
| `exports` | Private | Data exports on request | `<center_id>/<child_id>/<export_id>.zip` | Signed URL for the requester; auto-delete after expiry | Service role |
| `clinical-documents` (Later) | Private | Attachments to assessment records | `<center_id>/<child_id>/<uuid>.<ext>` | Assigned specialists; admin only via audited signed-URL function (D32) | Assigned specialists |

| `family-documents` (BK-030) | Private, 10 MB, PDF / JPEG / PNG | Files shared with families | `<center_id>/<document_id>/file.<ext>` | Whoever may read the document's row; signed URL of 60 seconds | The staff member who announced the document, for that path only |

There is **no bucket for child photos, voice or video** (NFR-PRIV-02). Paths contain UUIDs and hashes, never names (NFR-SEC-12). [Suggestion] `content-media` is private instead of public so the library is not open to the internet; the app caches files after download, so the cost is small. Example storage policy:

```sql
create policy members_read_content_media on storage.objects
  for select to authenticated
  using (bucket_id = 'content-media' and (
           (storage.foldername(name))[1] = 'global'
        or exists (select 1 from public.memberships m
                   where m.user_id = (select auth.uid()) and m.revoked_at is null
                     and m.center_id::text = (storage.foldername(name))[1])));
```

---

## 14. Multi-tenant readiness

- **`center_id` on every tenant table** (all tables in section 4 marked T), `not null`.
- **Composite foreign keys** `(center_id, child_id) → children (center_id, id)` (and the same for plans, goals, assignments) make it impossible to link a row of center A to a child of center B, even for the service role.
- **Helper functions check the center through the membership** (`has_role(center_id, …)`); links (`guardian_links`, `case_assignments`) also carry `center_id`.
- **Global tables** (taxonomy, engines, reward definitions) have no `center_id`. **Content and consent texts** are `center_id is null` (global) in the MVP and can become center-specific later without schema change.
- **Indexes** start with `center_id` or `child_id` so policies stay fast (section 20: index policy columns).
- **Center settings** are per center (`center_settings`).
- **Not built in the MVP** (FR-AD-07): center switcher UI, cross-center staff, subscriptions, per-center branding. A user with memberships in two centers is already possible in the data.
- [Suggestion] Separate Supabase projects per center remain an option if D7 requires data of different centers to be held in different places.

---

## 15. Data minimisation – what is NOT stored

| Not stored | Why / instead |
| --- | --- |
| Child's legal full name | Nickname / display name only [Assumption – pending D7] |
| Exact date of birth | Birth year and month only (enough for context; activities are chosen by functional level, B§3) [Assumption – pending D7] |
| National ID, passport, address, school, phone of the child | Not needed for the plan |
| Diagnosis field | Not required (FR-CP-01, D19). Specialists may mention clinical context in staff-only free text; a required diagnosis column does not exist |
| Photos, video, voice recordings of the child | No camera or microphone capture in the MVP (NFR-PRIV-02). Future speech features (FR-AI-05) need a new decision and consent |
| Free text typed by the child | Child mode has no text entry |
| Raw touch coordinates, drawing paths, gaze, keystroke timing | Engines report outcomes (`outcome`, `attempts`, `responseTimeMs`, `errorType`), not raw input streams. Trace/maze engines report accuracy codes only [Suggestion] |
| Precise or coarse location, IP address in app tables | Not needed. Platform logs may hold IPs under the provider's retention [Unverified – D7] |
| Advertising ID, hardware IDs (IMEI, serial), contacts | No analytics or ads SDKs (NFR-PRIV-05). Devices are identified by a random UUID created by the app |
| Guardian phone number, address, ID, relationship type | Email (in Supabase Auth) and display name only |
| Staff-to-child messages | Messages are between staff and guardians only (BK-030); child mode has no communication |
| Original names of shared files | They may hold a person's name (BK-030) |
| Analytics or behaviour profiling for marketing | Not done |
| Clinical content in the audit log | Audit stores IDs, actions and field names only |
| Third-party copies | No data sent to third parties from child mode; AI services Later only with an approved process (NFR-PRIV-12) |

A **data inventory** (field, purpose, legal basis, retention) is generated from this document and the migrations before production [Suggestion] (NFR-PRIV-02).

---

## 16. Consent records

[Assumption – pending D7] for the text, the purposes, the age rules and the effect of withdrawal.

- **Versioned texts:** `consent_texts` holds every published text per purpose, version and locale (Arabic and English), stored in bucket `consent-texts` with a SHA-256 hash, so it is always provable which exact text a guardian agreed to. Texts are never edited after publication; a change is a new version.
- **Records are events:** `consent_records` is append-only (`given`, `withdrawn`). Each row stores guardian, child, the exact text version, time, method and who recorded it (FR-ID-09, NFR-PRIV-01). No row is ever updated.
- **Per child and per guardian.** [Suggestion] One guardian's consent is enough to start (`has_active_consent`); whether all linked guardians must consent is a legal question (Q4).
- **New text version:** when a required purpose gets a new version, the app asks again at the next guardian sign-in [Suggestion]; until then the earlier consent stays valid unless the legal check says otherwise [Assumption – pending D7].
- **Withdrawal** (A06): writes a `withdrawn` row; from then on `ingest_events` rejects new results, `sync_pull` stops child-mode data for that guardian's devices, and W09 shows the change (FR-ID-09, FR-AD-03). What happens to data already collected (keep for the clinical record, anonymise, or delete) is **[Assumption – pending D7]**; the deletion workflow (17) is ready for any of them.
- **Paper consent** recorded by an admin uses `method = 'paper_recorded_by_admin'` with a note; the paper original stays at the center.
- **Audit:** `consent.given`, `consent.withdrawn` in `audit_log`.
- **Content of the consent text** must cover: processing of play data, home sync, staff access, admin access to clinical data with logging (D32), hosting location (D7), retention, rights (export, deletion).

---

## 17. Retention and deletion

All periods **[Assumption – pending D7]**. The model stores periods as parameters in `center_settings.retention`, so the legal answer changes configuration, not schema.

| Data type | Proposed rule [Suggestion] | Mechanism |
| --- | --- | --- |
| Result events, trial facts, sessions | Keep while the child is active + a period after deactivation (TBD) | Scheduled Edge Function / `pg_cron` job [Unverified] deletes or anonymises after the period |
| Skill summaries, releases | Same as results | Same job |
| Observations, assessments, profile entries, plans | Clinical record: period TBD by the center and legal check | Deletion workflow or scheduled job |
| Consent records and texts | Keep as long as the data they cover + proof period | Not deleted with results; pseudonymised with the child |
| Audit log | Fixed period TBD (NFR-SEC-09) | Scheduled job; child-related rows pseudonymised on child deletion |
| Invitations | Email cleared at use or expiry [Suggestion] | Trigger / job |
| Devices | Rows of revoked devices removed after a short period [Suggestion] | Job |
| Messages, announcements, appointments, documents, forms (BK-030) | 730 days (`communicationDays`) | Same job; rows only, the files behind removed document rows need the storage cleanup job |
| Export files | Deleted after a short expiry (e.g. 7 days) [Suggestion] | Storage cleanup job |
| Backups | Rolled over by the provider's backup retention [Unverified] | Plan setting; deletion completes when the last backup holding the data expires (NFR-PRIV-07) |

**Deletion workflow (NFR-PRIV-07, FR-CP-11)**

1. A guardian or the admin creates `deletion_requests` (`requested`). The child status becomes `deletion_pending`; play stops.
2. The admin approves (identity and rights checked outside the app). Audit `deletion.approved`.
3. An Edge Function with the service role executes in one transaction: deletes result events, sessions, trial facts, summaries, parent reports, releases, observations, assessments, profile entries, plans, goals, assignments and history, settings, avatar, rewards, storage objects under `<center_id>/<child_id>/`; then sets `children.display_name = null`, birth fields null, `status = 'anonymised'` (the row remains as a tombstone so consent and audit rows keep a valid reference). [Suggestion]
4. Audit rows keep `child_id` (a meaningless UUID once the child row is anonymised) and get `details` cleared of anything except action codes.
5. Status `executed`; the guardian is informed outside the app.

**Export:** `export_requests` produces a ZIP (JSON + readable summary, ar and en) in bucket `exports`; audit `data.exported`.

---

## 18. Audit log

`audit_log` (11.8) is append-only: no update/delete for any API role; inserts only through triggers and security-definer functions. [Suggestion] A hash chain (`prev_hash`, `row_hash`) can be added if tamper evidence is required by D7.

| Action code | Written by | Covers |
| --- | --- | --- |
| `auth.staff_signed_in` | Auth hook or dashboard RPC [Unverified hook choice, BK-021] | NFR-SEC-09 staff login |
| `membership.granted`, `membership.revoked`, `invitation.created`, `invitation.used` | Triggers | Account and role changes |
| `child.created`, `child.updated`, `child.deactivated` | Trigger | Child record |
| `guardian.linked`, `guardian.unlinked`, `case.assigned`, `case.ended` | Triggers | Access changes |
| `consent.given`, `consent.withdrawn` | Trigger | Consent |
| `profile.opened` | Dashboard calls `log_profile_access(child_id)` when W03/W07 opens [Suggestion] | Staff access to a child profile (NFR-SEC-09). Cooperative for specialists (they have direct read rights anyway) |
| **`clinical.read`** | `admin_read_child_clinical` and other admin read functions | **Every admin access to clinical data, with purpose (D32)**; enforced, not cooperative |
| `plan.version_created`, `goal.closed`, `goal.level_changed` | `save_plan_change` | FR-MON-12 |
| `assignment.created`, `.paused`, `.resumed`, `.replaced`, `.ended`, `.difficulty_locked` | Trigger (same as `assignment_history`) | FR-MON-12 |
| `settings.comfort_changed`, `settings.accommodation_changed`, `free_practice.changed` | Triggers | Setting overrides; D27, D33 |
| `release.created`, `release.revoked` | Trigger | D26 |
| `content.status_changed`, `content.published` | `review_activity`, publish import | Content approval |
| `data.exported`, `deletion.requested`, `deletion.approved`, `deletion.executed` | Functions | NFR-PRIV-07 |
| `comm.announcement_saved` / `_published` / `_withdrawn`, `comm.message_sent`, `comm.appointment_proposed` / `_confirmed` / `_change_requested` / `_cancelled`, `comm.document_shared` / `_withdrawn`, `comm.form_saved` / `_published` / `_withdrawn` / `_answered` | `guardian_comm_*`, `staff_comm_*` | Contact with families (BK-030), without content |
| `ingest.rejected` (count per batch, no payload) | `ingest_events` | Sync health; NFR-REL-05 |

Admins read the log for their center (viewer Later, FR-AD-06). Details never contain clinical text, only IDs and field names (NFR-PRIV-04).

---

## 19. Traceability

| Requirement | Where in this model |
| --- | --- |
| FR-ID-01 | `invitations` (6.1) |
| FR-ID-03, FR-ID-04 | `memberships`, one row per role (3, 11.1) |
| FR-ID-06, FR-ID-07, FR-ID-08 | Child mode not a principal (12.2); `staff_pins` (6.1) |
| FR-ID-09 | `consent_texts`, `consent_records`, `has_active_consent`, ingest gate (11.3, 12.1, 16) |
| FR-ID-10 | Device purge on sign-out; `sync_pull` scope (10.5) |
| FR-CP-01, FR-CP-02, FR-CP-03 | `children`, `guardian_links`, `case_assignments` (11.2) |
| FR-CP-04, FR-CP-05, FR-CP-06 | `developmental_profile_entries`, `assessment_records`; assignments need no assessment (6.4, 9.3) |
| FR-CP-07 | `staff_suggestions`, no guardian policy (6.4, 12.3) |
| FR-CP-08 | `observations` with `visibility`, `source` (7, 11.6) |
| FR-CP-09, FR-PA-06 | `child_comfort_settings` / `child_accommodations` split (11.2, 12.4 D33) |
| FR-CP-10 | `plans`, `play_sessions`, `devices.last_sync_at`, context in sessions |
| FR-CP-11 | `children.status`, deletion workflow (17) |
| FR-PL-01 – FR-PL-08 | `plans`, `plan_versions`, `goals`, `save_plan_change`, `row_version` (9, 11.5) |
| FR-LIB-01 – FR-LIB-11 | Content model (8, 11.4), `content_reviews`, `media_assets.audio_origin` |
| FR-AS-01 – FR-AS-10 | `assignments`, `assignment_history` (9.3, 11.5) |
| FR-AS-08, FR-CM-03 | `free_practice_settings`, `is_free_practice` (12.4 D27) |
| FR-AS-09, FR-PA-07 | `parent_reports` (7, 11.6) |
| FR-PA-17 | `home_feedback` (7, 11.6) |
| FR-CM-13 – FR-CM-16 | `reward_definitions`, `child_reward_unlocks`, `child_progress`, `child_avatars` (6.8) |
| FR-CS-02, FR-CS-03 | `context` derived by role in ingest; `adult_assist` events (7, 10.5) |
| FR-RA-01 – FR-RA-11 | `result_events`, `trial_facts`, `skill_summaries`, `v_child_evidence`, no cross-skill total (6.7, 7, 10) |
| FR-SY-01 – FR-SY-07 | Sync model (10.5), `devices`, `center_settings.unsynced_threshold_hours` |
| FR-MON-01 – FR-MON-12 | Specialist read policies, `review_marks`, `assignment_history`, audit (12.3, 18) |
| FR-PA-01 – FR-PA-09 | `guardian_completion`, `releases`, guardian policies (12.4 D26) |
| FR-RP-01, FR-RP-02 | Summaries; bucket `reports` (13) |
| FR-AD-01 – FR-AD-07 | Admin policies, `center_settings`, `audit_log`, tenant boundary (12.3, 14) |
| FR-LC-01 – FR-LC-04 | `profiles.ui_locale`, `children.content_locale`, `numeral_style`, locale rows, `jsonb` per-locale texts |
| NFR-PRIV-01 | Consent (16) |
| NFR-PRIV-02 | Section 15 |
| NFR-PRIV-03, NFR-PRIV-04 | `child_id` as pseudonymous ref (10.3); audit details without content |
| NFR-PRIV-05 | Devices without hardware/ad IDs (6.7) |
| NFR-PRIV-06, NFR-PRIV-13 | RLS matrix (12.3) |
| NFR-PRIV-07 | Retention and deletion (17) |
| NFR-PRIV-08, NFR-PRIV-09 | [Assumption – pending D7]; tenant/project split option (14) |
| NFR-PRIV-11 | Fictional examples only |
| NFR-SEC-01 – NFR-SEC-04 | RLS on every table, helper functions, composite tenant FKs, CI check (12, 14) |
| NFR-SEC-06 | `staff_pins` (6.1) |
| NFR-SEC-09 | `audit_log` (11.8, 18) |
| NFR-SEC-10 | Service role only server-side (3) |
| NFR-SEC-12 | Signed URLs, no names in paths (13) |
| NFR-OFF-01 – NFR-OFF-11 | Sync model, idempotent `event_id`, append-only, device vs server time (10) |
| NFR-SAFE-05, NFR-SAFE-06, NFR-SAFE-08 | Sources and context (7); no diagnosis columns (2); AI flag requires approval (8.2) |
| NFR-CONT-01 – NFR-CONT-07 | Review status, immutable versions, locale rows, TTS flag, licence notes, variants (8, 6.5) |
| NFR-L10N-06, NFR-L10N-10 | `numeral_style`, `locales` (8.3) |
| NFR-REL-05, NFR-REL-07 | Ingest reject counts in audit; migrations (11 intro) |
| D4, D7, D11, D19, D22, D24, D26, D27, D28, D32, D33 | Sections 10, 15–17, 12.2, 6.4, 3, 6.8, 12.4, 8.2 |
| USER_INPUT 2026-12-06 (center sees and controls home stats and plans) | Home events via sync (10), specialist read on results (12.3), plan and assignment writes (9) |
| BK-012 open question 7 (source of every result) | Section 7 |

---

## 20. Verification status of Supabase features

Checked against the Supabase documentation on 2026-12-06 (pages: *Row Level Security*, *Storage access control*, *Custom Access Token Hook*, *pgaudit extension*):

| Feature used here | Status |
| --- | --- |
| `auth.uid()` returns the caller's user ID (null for `anon`); `auth.jwt()` returns the JWT; `raw_user_meta_data` must not be used for authorization | Checked |
| Roles `anon` and `authenticated`; policies should always name the role (`to authenticated`) | Checked |
| `security definer` helper functions with `search_path = ''`, not in an exposed schema | Checked (advice followed for helpers; client-facing RPCs are deliberately exposed and check the caller) |
| `(select auth.uid())` for per-statement evaluation; index policy columns | Checked |
| Views bypass RLS unless created with `security_invoker = true` (Postgres 15+) | Checked – `v_child_evidence` must use it |
| `service_role` bypasses RLS (only when no user token is attached) | Checked |
| Storage access via RLS on `storage.objects`; `storage.foldername(name)`; private vs public buckets; signed URLs skip policy check at download | Checked |
| Custom Access Token Hook can add claims; claims stale until refresh | Checked (page states hook behaviour; staleness from the RLS page) |
| `pgaudit` available; object logging records selects on a table; logs in the Postgres logs; retention not stated | Checked; log retention **[Unverified]** |
| Postgres major version of the project (needed for `security_invoker`) | **[Unverified]** – check at project creation |
| `pg_cron` / scheduled Edge Functions for retention jobs | **[Unverified]** |
| Backup frequency, retention and point-in-time recovery per plan; encryption at rest; region choice | **[Unverified]** (NFR-SEC-08, NFR-REL-02; depends on D7) |
| Auth hook suitable for logging staff sign-in | **[Unverified]** |
| Self-hosted Supabase parity for all of the above (if D7 requires hosting in Egypt) | **[Unverified]** |

**Local SQL check (2026-12-06).** All ```sql blocks of this document, run top to bottom on PostgreSQL 16 with stubs for Supabase `auth` and `storage` (not real Supabase), give zero errors. An RLS smoke test with fictional data (`set role authenticated` plus `request.jwt.claim.sub`) passed 35 of 35 checks:
- guardian sees only the linked child, home assignments only, released and not revoked snapshots only;
- guardian gets no observations, no result events, no other child; cannot insert events, observations or audit rows;
- comfort settings writable by the guardian, accommodations not (D33);
- activity versions visible only when assigned, or when free practice is on for the domain (D27); the guardian cannot switch free practice;
- an unassigned specialist sees nothing; the admin gets no direct observations, the audited function returns them and writes one `clinical.read` row, and refuses an empty purpose or a non-admin caller (D32);
- `anon` is denied; the consent helper works.

Not tested: `sync_pull`, `ingest_events`, `save_plan_change`, `guardian_completion`, triggers (history, audit, immutability, approved-only), storage policies, policies of tables not listed above, performance, and behaviour on real Supabase.

---

## 21. Open questions (candidate new decisions)

| # | Question | Options | Recommendation | Affects |
| --- | --- | --- | --- | --- |
| Q1 | **Admin clinical access path (D32):** admins read clinical data only through audited functions (no direct table select)? | A) Audited functions only  B) Direct select + pgaudit logs | A [Suggestion] – only A logs the user and purpose in the database | Dashboard admin views, BK-021 |
| Q2 | **Purpose required for admin clinical reads?** | A) Free-text purpose required  B) Pick from a list  C) No purpose | B with "other + text" [Suggestion] | D32 audit |
| Q3 | **Specialist PIN storage (D11):** server hash (works on any center tablet) or device-only? | A) Server hash in `staff_pins`  B) Device-only | A [Suggestion] – center tablets are shared and replaced | NFR-SEC-06 |
| Q4 | **Consent from one or all linked guardians?** | A) One is enough  B) All  C) Per legal check | C; A as working assumption | D7, FR-ID-09 |
| Q5 | **Effect of consent withdrawal on existing data** | A) Keep in clinical record  B) Anonymise  C) Delete | Legal check (D7) | Section 16, 17 |
| Q6 | **Are accommodations (tap-to-place, hint defaults) "clinical data" under D32 logging?** | A) No, admin reads directly  B) Yes, audited | A [Suggestion] | 12.4 |
| Q7 | **Child record fields:** nickname only and birth month/year enough? | A) As proposed  B) Add fields | A, pending D7 (FR Q10) | `children` |
| Q8 | **Do home, free-practice and center results count equally for mastery?** (FR Q3) | – | Clinical owner (D6) | `skill_summaries`, criteria evaluation |
| Q9 | **Hosting topology if D7 requires local hosting:** one Supabase project per center or one shared project? | A) Shared, `center_id` boundary  B) One project per center | A for the pilot [Suggestion] | Section 14, BK-021 |
| Q10 | **Content media bucket public or private?** | A) Private + signed/authenticated access  B) Public | A [Suggestion] | Section 13 |
| Q11 | **Accept guardian-forged game events as a residual risk?** (12.2) | A) Accept, labelled `home`  B) Add device attestation (more work) | A for the pilot [Suggestion] | NFR-SEC-14 |

---

## 22. Assumptions

- **[Assumption – pending D7]** Consent purposes and text, effect of withdrawal, child record fields (nickname, birth month and year), all retention periods, hosting region, deletion of backups, IP handling. No production child data until D7 is decided (NFR §15).
- **[Assumption – pending D6]** Developmental levels, mastery criteria, observation rating scales, reinforcement density values and hint meanings are stored as data; their values come from the clinical owner.
- Decided inputs applied as decided: D4 (cache + queued idempotent events), D11, D14 (Supabase), D16, D17, D19, D22, D24 (no store, auto-unlock), D26 (option C), D27 (option B), D28 (JSON), D32 (admin sees clinical data, every access logged), D33 (comfort only).
- Source value for game data is `game` (FR Q1 resolved in favour of CAT§2.5 and the aligned TAX§4.3).
- `childRef` in events is `children.id` (random UUID); no separate pseudonym column (10.3).
- Assignments may link to a skill without a goal for children without goals (D19); FR Q2 is still open with the clinical owner.
- The FR permission table (FR §2) predates D32; this model follows D32 (admin reads clinical data through audited functions). The FR table should be updated by the orchestrator.
- Center operations (appointments, finance, reception) are out of scope (D20); no tables are proposed for them.

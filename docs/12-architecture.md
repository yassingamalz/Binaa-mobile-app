# 12 – Technical architecture

- Backlog: BK-021 · Phase 1 · Batch 04
- Product: **Binaa – بناء** (D9). One modular Flutter app (D10) + a separate Flutter Web dashboard (D2) + Supabase backend (D1, D14).
- Status: **Draft for user review.** Nothing here is a decision unless it quotes `docs/project/DECISIONS.md`.
- Sources: `docs/brief-center.md` §14 (suggested stack) and §§7–13; `docs/brief.md` (repo structure, risks); `docs/project/DECISIONS.md` (D1–D4, D7, D8, D10, D11, D14–D17, D19, D21, D22, D26–D33); `docs/project/USER_INPUT.md` (2026-12-06 core principle); `docs/04-game-engine-catalog.md` (CAT); `docs/07-sitemap.md` (SITE); `docs/09-non-functional-requirements.md` (NFR); `docs/01-market-analysis.md` §5 (store rules); current repository (`pubspec.yaml`, `apps/binaa_app/lib`, `packages/*`, `.github/workflows/ci.yml`).

Markers (CLAUDE.md §10):

- **[Suggestion]** – Claude's own proposal. Not a decision.
- **[Assumption – pending Dx]** – used until the user decides Dx.
- **[Unverified]** – a fact not checked against a source (vendor features, package behaviour, store practice).

Package names (`riverpod`, `go_router`, `drift`, …) are proposals. Their current versions, maintenance state and licences are **[Unverified]** and are checked when each package is added (NFR-MAINT-09).

---

## 1. Summary

| Topic | Choice | Status |
| --- | --- | --- |
| Backend | Supabase: PostgreSQL + Auth + Row-Level Security + Storage + Edge Functions | Decided (D1, D14) |
| Child/parent/specialist app | One Flutter app, `apps/binaa_app`, modules by feature and role | Decided (D10) |
| Dashboard | Flutter Web, `apps/dashboard` | Decided (D2) |
| Game engines | Plain Flutter for most engines; Flame only for real-time engines (trace, maze) | Decided (D3) |
| Engine build | About 7 code families; the 25 engines are presets | Decided (D15) |
| Offline | Assigned activities and content cached; result events queued and synced later, idempotent | Decided (D4, option C) |
| Shared devices | Parental gate for parents; specialist PIN and fast child switching | Decided (D11) |
| Roles | From the account; no free role picker | Decided (D22) |
| Content authoring (MVP) | JSON files in `content/`, validated in CI, published from the dashboard | Decided (D28) |
| State management, routing, DI, local DB | Riverpod, go_router, drift (SQLite, encrypted) | [Suggestion] |
| Hosting region, legal | – | **Open (D7)** |
| Store category | – | **Open (D30)**, options in §15 |
| Crash reporting | – | **Open (D31)**, options in §14.3 |
| Bundle identifier | `com.binaacenter.mobile` | Decided (D21, 2026-12-22) |

Architectural drivers, from the NFRs:

1. **The game engine framework is the central component** (USER_INPUT 2026-12-06; NFR-MAINT-03). A new exercise is JSON + content, never code (Gate G3).
2. **Home play reaches the center** (USER_INPUT 2026-12-06): results are synced to the dashboard after the next connection (D4; NFR-OFF-01…11).
3. **Child privacy**: no child PII in logs, crash reports or third parties (NFR-PRIV-03…05); RLS on the server (NFR-SEC-01…03).
4. **One person builds it** (D5): least complexity, few dependencies, BaaS instead of a custom backend (NFR-MAINT-08).
5. **Bilingual, RTL default, phone and tablet** (NFR-L10N, NFR-DEV): every screen and engine state has goldens in ar/en × device matrix.

---

## 2. Technology stack: alternatives and reasons

The center brief §14 asks to evaluate a stack. The table gives the brief's item, the alternatives, the chosen option and why. Rows on D1–D4 restate decisions; the others are [Suggestion].

| Concern | Brief §14 suggestion | Alternatives considered | Chosen | Reason |
| --- | --- | --- | --- | --- |
| Mobile apps | Flutter for child and parent apps | Separate child and parent apps; native iOS/Android; React Native | **One Flutter app, modules per role** (D10) | One codebase for phone and tablet, iOS and Android; shared design system and l10n; separate apps would double release work for one person (D5) |
| Game engines | Flutter with Flame or another framework | Plain Flutter only; Flame only; Unity/Godot embedded | **Flutter widgets for F1–F4, F6, F7; Flame for F5 Path** (D3 option C) | Most engines are tap/drag UIs where Flutter widgets give accessibility, RTL and goldens for free; Flame adds a game loop and collision for tracing and mazes. Unity/Godot would add a second toolchain and break golden testing [Suggestion] |
| Dashboard | Web-based dashboards | React/Next.js; Flutter Web | **Flutter Web** (D2) | Shares `core_models`, `design_system`, `l10n`, `data`, and `game_engine` (activity preview) with the app |
| Backend | Java Spring Boot + REST | Spring Boot; Firebase; Supabase; custom Dart server | **Supabase** (D1, D14) | No server code to run for the MVP; PostgreSQL fits relational plans, skills and results; RLS enforces roles in the database; self-hosting is possible, which may matter for D7 [Unverified – check during D7] |
| Database | PostgreSQL | Firestore; PostgreSQL | **PostgreSQL (in Supabase)** | Same as the brief; relational queries for per-skill progress |
| Media storage | Object storage | S3; Supabase Storage; CDN | **Supabase Storage** for published content assets and private files [Suggestion] | Same auth and policies as the database; signed URLs for private files (NFR-SEC-12) |
| API | REST APIs | Hand-written REST; PostgREST (auto from schema); GraphQL; Edge Functions | **PostgREST via `supabase_flutter` for CRUD; Postgres functions (RPC) for multi-row operations such as event ingestion; Edge Functions only where privileged keys are needed** [Suggestion] | No API server to maintain; business rules live in SQL functions and RLS, which are testable |
| Auth | Role-based authentication | Custom JWT; Supabase Auth | **Supabase Auth + role table + RLS** (D22) | Roles from the account; enforcement on the server (NFR-SEC-01) |
| Architecture style | Modular architecture | Microservices; modular monolith | **Modular monolith**: Melos monorepo with feature modules and shared packages | Avoids MVP complexity (brief §14 last line; NFR-MAINT-08) |
| Offline | Offline activity support with synchronization | Full offline with two-way sync; online-first | **Cache + append-only event outbox + later sync** (D4 option C) | Results are append-only, so idempotent insert is enough; no general conflict-resolution engine is needed (§9) |
| Engines | Configurable, data-driven engines | One code module per game | **Engine contract + registry + JSON schema validation** (§8) | Core principle (USER_INPUT); Gate G3 |
| Tenancy | Multi-tenant for future expansion | Separate database per center; shared schema with `center_id` | **Shared schema with `center_id` on every tenant table, enforced by RLS**; no multi-center UI in the MVP (NFR-SEC-04) [Suggestion] | Cheapest way to keep the door open |

What Supabase does **not** give out of the box, and how it is covered [Unverified – based on Supabase's general product scope, to be checked when building]:

| Gap | Covered by |
| --- | --- |
| Offline cache and sync for Flutter | Own `data` package: drift outbox + sync worker (§9) |
| Content validation | Python validator `tool/content/validate.py` in CI (§8.4, D74) |
| Audit log | Postgres triggers writing to an append-only `audit_log` table (NFR-SEC-09) |
| Crash reporting | D31 (§14.3) |

---

## 3. System context (C4 level 1)

```mermaid
flowchart TB
    child(["Child<br/>no account, plays in child mode"])
    guardian(["Parent / guardian<br/>account, role guardian"])
    specialist(["Specialist<br/>account, role specialist"])
    admin(["Admin<br/>account, role admin"])
    author(["Content author / developer<br/>edits JSON in content/"])

    subgraph binaa["Binaa platform"]
        app["Binaa app<br/>Flutter, iOS + Android"]
        dash["Binaa dashboard<br/>Flutter Web"]
        be[("Supabase backend<br/>region pending D7")]
    end

    stores["App Store / Google Play<br/>(category pending D30)"]
    git["Local git repo -> GitHub (manual)<br/>CI: GitHub Actions"]
    crash["Crash reporting<br/>(tool pending D31)"]
    email["Email delivery for invitations<br/>and password reset (via Supabase Auth)"]

    child -->|"plays assigned activities"| app
    guardian -->|"starts child mode, sees progress (D26)"| app
    specialist -->|"PIN, child switching on center tablet (D11)"| app
    specialist -->|"plans, assignments, results"| dash
    admin -->|"users, children, content publish"| dash
    author -->|"commits JSON + assets"| git
    git -->|"validated content bundle"| be
    git -->|"signed builds"| stores
    stores --> app
    app <-->|"HTTPS, JWT"| be
    dash <-->|"HTTPS, JWT"| be
    be --> email
    app -. "no child PII" .-> crash
```

---

## 4. Containers (C4 level 2)

```mermaid
flowchart LR
    subgraph device["Phone / tablet"]
        subgraph appc["Binaa app (Flutter)"]
            ui["Feature modules<br/>auth, child mode, parent,<br/>specialist tools"]
            ge["game_engine runtime<br/>+ engines (Flutter / Flame)"]
            data["data package<br/>repositories, sync worker"]
        end
        db[("Local SQLite (drift)<br/>encrypted: cache + outbox")]
        files[("Asset cache<br/>files on disk")]
        ks[["Keychain / Keystore<br/>DB key, session tokens"]]
    end

    subgraph browser["Browser / tablet"]
        dashc["Dashboard (Flutter Web)<br/>specialist + admin"]
    end

    subgraph supa["Supabase project (region: D7)"]
        auth["Auth<br/>users, sessions, MFA*"]
        rest["PostgREST API<br/>+ RPC functions"]
        pg[("PostgreSQL<br/>tables + RLS + triggers")]
        st[("Storage<br/>content assets, private files")]
        fn["Edge Functions<br/>invitations, content publish,<br/>exports"]
    end

    ci["GitHub Actions<br/>analyze, test, goldens,<br/>content validation, builds"]

    ui --> ge
    ui --> data
    ge -->|"result events"| data
    data <--> db
    data <--> files
    data --- ks
    data <-->|"TLS"| auth
    data <-->|"TLS"| rest
    data <-->|"signed URLs"| st
    dashc <-->|"TLS"| auth
    dashc <-->|"TLS"| rest
    dashc --> fn
    rest <--> pg
    fn <--> pg
    fn <--> st
    ci -->|"publish validated content (service key in CI secret)"| fn
```

\* MFA availability on the chosen Supabase plan: **[Unverified]** (NFR-SEC-11).

| Container | Responsibility | Holds child data? |
| --- | --- | --- |
| Binaa app | All app roles (SITE §2.1–2.4); plays engines; caches assigned content; queues results | Yes, cached: only children linked to the signed-in account, only what is needed for play (NFR-OFF-01) |
| Local SQLite + asset cache | Offline cache and event outbox | Yes, encrypted (NFR-OFF-02, NFR-SEC-08) |
| Dashboard | Specialist and admin screens (SITE §2.5) | No persistent cache in the browser [Suggestion]; online-only |
| PostgreSQL | System of record for accounts, children, plans, assignments, activity versions, result_events, audit_log | Yes, RLS on every child table (NFR-SEC-02) |
| Storage | Published content assets (public-read or signed), private files (signed only) | Content assets: no. Private files: yes |
| Edge Functions | Operations needing the service key: invitations, content publish, export/deletion jobs | Processes, does not store |
| CI | Builds, tests, content validation, publishing | No (fictional fixtures only, NFR-PRIV-11) |

The data model itself is in `docs/11-database-model.md` (BK-020). Table and function names (`result_events`, `assignments`, `ingest_events`, …) follow BK-020; where this doc differs, BK-020 wins.

---

## 5. Monorepo and packages

### 5.1 Layout

Current repository: Melos 8 with pub workspaces (`pubspec.yaml`), `apps/binaa_app`, `packages/design_system` and `packages/l10n` implemented; `core_models`, `data`, `game_engine`, `engines` exist as README only. Target layout [Suggestion]:

```
binaa/
├── apps/
│   ├── binaa_app/                 # one modular app (D10)
│   │   └── lib/
│   │       ├── main_dev.dart      # flavor entry points (§11)
│   │       ├── main_staging.dart
│   │       ├── main_prod.dart
│   │       └── src/
│   │           ├── app/           # bootstrap, router, DI root, error zone
│   │           ├── features/
│   │           │   ├── auth/              # A01–A05, A07 (gate + PIN)
│   │           │   ├── settings/          # A06
│   │           │   ├── skill_building/    # child mode C01–C09 (module, D9)
│   │           │   ├── parent/            # P01–P05
│   │           │   ├── specialist_tools/  # S01–S02
│   │           │   └── communication/     # P06 contact with the center (BK-030)
│   │           └── common/        # app-only widgets
│   └── dashboard/                 # Flutter Web (D2)
│       └── lib/src/features/{specialist, admin, account}/
├── packages/
│   ├── design_system/   # tokens, theme, RTL-aware widgets (exists)
│   ├── l10n/            # ARB ar/en + generated code (exists)
│   ├── core_models/     # pure Dart: Child, Skill, Activity, Assignment, ResultEvent, Role …
│   ├── game_engine/     # contract, registry, runner, schemas, hints, scoring, emitter
│   ├── engines/
│   │   ├── choice/      # F1 Choice  – presets: 2, 6, 9, 12, 17, 19, 21, 24, 25
│   │   ├── pairing/     # F2 Pairing – 1, 4, 5
│   │   ├── slots/       # F3 Slots   – 3, 7, 10, 13, 18
│   │   ├── scene/       # F4 Scene   – 8, 14, 23
│   │   ├── path/        # F5 Path    – 11, 22 (Flame)
│   │   ├── recall/      # F6 Recall  – 15, 16
│   │   └── story/       # F7 Story   – 20
│   ├── data/            # Supabase client, repositories, drift DB, sync worker
│   └── content/         # Dart tooling for content: loader, validator CLI, bundle builder
├── content/             # authored library: shared/ + ar/ + en/ (D17)
├── backend/supabase/    # migrations, RLS policies, SQL tests, seed (fictional), functions
└── tool/                # repo scripts (secret scan, hex-colour check, ARB parity)
```

Notes:

- **One sub-package per family, not per engine** [Suggestion], following D15. `packages/engines/README.md` says "one sub-package per game engine"; with D15 a family package registers several engine IDs (presets). This keeps the 25 engine IDs visible in catalog, content and dashboard while there are 7 code units.
- `packages/content` is the Dart tooling for the `content/` folder (validator, bundle builder). The JSON itself stays in the root `content/` (D17, D28).
- Each new package is added to `workspace:` in the root `pubspec.yaml` with `resolution: workspace` (current convention).

### 5.2 Package dependency graph

```mermaid
flowchart TD
    app["apps/binaa_app"]
    dash["apps/dashboard"]
    eng["packages/engines/*<br/>(7 families)"]
    ge["packages/game_engine"]
    data["packages/data"]
    content["packages/content<br/>(tooling)"]
    models["packages/core_models<br/>(pure Dart)"]
    ds["packages/design_system"]
    l10n["packages/l10n"]
    flame["flame (only engines/path)"]
    supa["supabase_flutter, drift"]

    app --> eng
    app --> ge
    app --> data
    app --> ds
    app --> l10n
    app --> models
    dash --> ge
    dash --> eng
    dash --> data
    dash --> ds
    dash --> l10n
    dash --> models
    eng --> ge
    eng --> ds
    eng --> l10n
    eng -.-> flame
    ge --> models
    ge --> ds
    ge --> l10n
    data --> models
    data --> supa
    content --> ge
    content --> models
```

Dependency rules [Suggestion], checked in CI by a small script over the `pubspec.yaml` files:

| Rule | Why |
| --- | --- |
| `core_models` depends on nothing in the repo and has no Flutter import | Usable in the content CLI, server-side tests, and both apps |
| `game_engine` does **not** depend on `data` | Engines never talk to the network; results leave through an `ResultSink` interface that `data` implements (testable, offline by design) |
| `engines/*` depend only on `game_engine`, `design_system`, `l10n` (and Flame for `path`) | An engine cannot reach the backend, the router or another engine |
| Only `engines/path` may import Flame | D3 option C |
| `apps/*` are the only places that wire packages together (DI root) | Single composition point |
| No package depends on an app | No cycles |
| Dependency allow-list: no analytics/ads SDKs anywhere | NFR-PRIV-05 |

### 5.3 Modules inside the app

A **module** is a folder under `features/` with its own routes, providers and screens. Modules talk to each other only through routes and shared repositories in `data`, not by importing each other's widgets [Suggestion].

| Module | Roles | Orientation (D8) | Main dependencies |
| --- | --- | --- | --- |
| `auth` | all | free | `data` (auth repository) |
| `skill_building` | child (started by guardian or specialist) | landscape | `game_engine`, `engines/*`, `data` (cache, outbox) |
| `parent` | guardian | portrait on phone, both on tablet | `data` |
| `specialist_tools` | specialist | landscape | `data`, `skill_building` (via routes) |
| `settings` | guardian, specialist | free | `data` |
| `communication` | guardian (P06) | portrait on phone, both on tablet | `data` (RPC transport, `StorageLinks`), `core_models` (`communication.dart`, shared with the dashboard page W12, where specialists and the administration answer, D83), `parent` (selected child, encrypted copy) |

A module can be switched off per build with a feature flag (§11) so unfinished modules never ship [Suggestion].

---

## 6. App internals

### 6.1 Layers

Each feature uses three layers [Suggestion]:

| Layer | Contains | Depends on |
| --- | --- | --- |
| Presentation | Screens, widgets, controllers (Riverpod `Notifier`s) | Domain |
| Domain | Use cases where logic is non-trivial (e.g. "start activity for child"), entities from `core_models` | `core_models` only |
| Data | Repositories (interfaces in domain, implementations in `packages/data`) | Supabase, drift |

No layer is created "just in case": simple screens call a repository directly through a provider (D5, NFR-MAINT-08).

### 6.2 State management

| Option | Pros | Cons |
| --- | --- | --- |
| A) Riverpod [Suggestion] | State + DI in one tool; providers can be overridden in tests and goldens (fake repositories, fixed locale, fake clock); no `BuildContext` needed in logic; supports async loading states | Extra concepts to learn; code generation optional but common [Unverified] |
| B) Bloc / Cubit | Explicit events and states; widely used | More boilerplate per feature; needs a separate DI tool |
| C) Built-in `ChangeNotifier` / `InheritedWidget` (current code: `BinaaLocaleScope`) | No dependency | Wiring and test overrides become manual as the app grows |

[Suggestion] A. The engine runtime keeps its own small state machine (§8.3) inside `game_engine` and does not depend on Riverpod, so engines stay framework-neutral; the app exposes the runner through a provider.

### 6.3 Routing

[Suggestion] `go_router` with declarative routes matching the screen IDs of SITE §2 (e.g. `/child/:childRef/activity/:assignmentId/play` for C05).

| Concern | Rule |
| --- | --- |
| Role guard | A `redirect` checks the account's roles (D22) from the auth state. Navigation guards are UX only; the server enforces access with RLS (NFR-SEC-01) |
| Child mode lock | Every route leaving `skill_building` passes through the adult gate / PIN (A07, D11). Android system back in child mode is intercepted and opens the gate [Suggestion] |
| Orientation per route | A route wrapper sets the allowed orientations on enter (D8; NFR-DEV-03): landscape for child routes, portrait/both for parent routes by width class |
| Deep links | None into child mode [Suggestion]; invitation links open only A03 |
| Dashboard | Same router package; URL-based navigation; role guard per section (admin vs specialist) |

### 6.4 Dependency injection

Riverpod providers are the DI container [Suggestion]. The composition root (`app/bootstrap.dart`) creates:

- `AppConfig` from the flavor (§11);
- Supabase client, drift database (opened with the key from secure storage);
- repositories (`AuthRepository`, `ContentRepository`, `AssignmentRepository`, `EventOutbox`, `SyncService`);
- `EngineRegistry` with all family packages registered (§8.2);
- `Logger` with the redaction policy (§6.6).

Tests override any of these (fakes for Supabase, in-memory drift, fixed clock).

### 6.5 Error handling

| Kind | Example | Handling |
| --- | --- | --- |
| Expected failure | No network, 401 expired session, RLS denial, invalid content | Repositories return a typed result (`Result<T, Failure>` with a sealed `Failure` hierarchy) [Suggestion]; UI maps each to the standard states of SITE §1 (offline, permission denied, retry) |
| Offline during play | Network lost mid-activity | Not an error: events go to the outbox; nothing blocks the play loop (NFR-PERF-07) |
| Invalid activity config at runtime | Bad JSON reached the device | Engine refuses to start; child sees a calm "let's pick another game" state; a sanitized error record is queued (§14) |
| Programming error | Null, assertion, Flame exception | Caught by `FlutterError.onError` and `PlatformDispatcher.instance.onError`, logged, reported per D31; child mode shows a calm fallback and returns to C01 |

Child screens never show technical text or error codes (SITE §1).

### 6.6 Logging without child PII

| Rule | Detail |
| --- | --- |
| Allowed fields | Log level, module, event name, app version, flavor, device class (phone/tablet, OS major version), pseudonymous IDs (`childRef`, `assignmentId`, `activityId`), error type and stack trace |
| Forbidden fields | Child name, birth date, guardian name/email/phone, free-text notes, specialist notes, consent text, auth tokens, precise location, advertising ID (NFR-PRIV-02…05) |
| Mechanism | One `Logger` facade; structured key/value only (no string interpolation of model objects); `core_models` types that hold PII override `toString()` to a redacted form [Suggestion]; a redaction pass drops unknown keys in release builds |
| Release builds | Level `warning` and above only; no `print` (lint `avoid_print`) |
| Tests | A test feeds a fictional child with a marker name (e.g. `ZZ_TEST_NAME`) through key flows and asserts the marker never appears in captured logs or crash payloads (NFR-PRIV-04) |
| Server | Supabase logs contain request metadata; SQL functions raise errors with IDs, not names; retention per D7 [Unverified – log retention depends on the Supabase plan] |

---

## 7. Configuration, flavors and secrets

### 7.1 Flavors

| Flavor | Backend | Data | Who uses it |
| --- | --- | --- | --- |
| `dev` | Local Supabase (CLI + Docker) or a dev project [Suggestion] | Fictional seed only | Developer, Claude Code |
| `staging` | Separate Supabase project | Fictional seed only | User acceptance, specialist review of content |
| `prod` | Production Supabase project in the region decided under D7 | Real data, only after the legal check | Pilot |

**[Assumption – pending D7]** No `prod` project holds real child data before the legal check (NFR-PRIV-08).

Mechanism [Suggestion]: `--dart-define-from-file=config/<flavor>.json` with non-secret values only (Supabase URL, public anon key, flavor name, feature flags, minimum app version endpoint). Native flavors (Android product flavors, iOS schemes `dev` / `staging` / `prod`) give each flavor its own app ID suffix (`.dev`, `.staging`) and name so they can be installed side by side; base ID `com.binaacenter.mobile` (D21). A build whose `--flavor` and `BINAA_FLAVOR` differ stops. Plain `flutter run` is `dev`. Commands: `docs/release.md` (BK-081). The icon is the same for every flavor.

### 7.2 Secrets

| Secret | Where it lives | Never |
| --- | --- | --- |
| Supabase **anon (public) key** | Shipped in the app config; safe only because RLS protects every table (NFR-SEC-02, NFR-SEC-10) | – |
| Supabase **service-role key** | GitHub Actions secret (publish job) and Edge Function environment | In the app, in the dashboard, in the repo |
| Database password, SMTP credentials | Supabase project settings | In the repo |
| Android keystore, App Store Connect API key | GitHub Actions secrets (encrypted files), user's password manager | In the repo |
| Device DB encryption key | Generated on first run, stored in Keychain / Keystore (`flutter_secure_storage` [Suggestion]) | In shared preferences or files |

`.gitignore` already excludes secrets (CLAUDE.md §2); CI adds a secret scan (e.g. gitleaks [Suggestion]) and fails on a hit.

---

## 8. Game engine framework (central component)

This section turns CAT §2 and §5 into code structure. It is the part the user named most important (USER_INPUT 2026-12-06).

### 8.1 Concepts

**exercise = engine + configuration + content** (CAT §1.2). Code lives only in engines; activities, content sets and assignments are data.

| Concept | Code type (in `core_models` / `game_engine`) | Source |
| --- | --- | --- |
| `EngineId` | String constant, e.g. `ENG.MEMORY_CARDS` | CAT §4 |
| `EngineFamily` | Code unit implementing one mechanic (F1–F7) | CAT §5, D15 |
| `EnginePreset` | Family + default params + layout + engine-specific JSON schema | CAT §5.1 |
| `ActivityConfig` | Parsed, validated activity JSON | CAT §2.2 |
| `ContentSet` | Parsed content set + asset manifest | CAT §2.3 |
| `Assignment` | Activity + per-child overrides (difficulty, hints, accessibility, adaptation bounds) | CAT §1.2 |
| `ResolvedActivity` | Config after merging: preset defaults ← activity config ← assignment overrides ← child accessibility settings; validated again after merge | [Suggestion] |
| `ResultEvent` | Sealed class of event types | CAT §2.5 |

### 8.2 Contract and registry

Sketch in Dart (illustrative, [Suggestion]):

```dart
/// Implemented once per family; registers one or more presets.
abstract interface class EngineFamily {
  String get familyId;                       // 'F1_CHOICE'
  List<EnginePreset> get presets;            // ENG.ODD_ONE_OUT, ENG.EMOTION_FACES, ...
}

abstract interface class EnginePreset {
  EngineId get engineId;
  int get maxSchemaVersion;                  // highest activity schemaVersion supported
  JsonSchema get paramsSchema;               // engineParams schema for this preset
  Set<SkillId> get eligibleSkills;           // CAT §4, primary must be in here
  List<DifficultyDimension> get dimensions;  // CAT §2.6
  bool get usesFlame;                        // D3: true only for F5 presets

  /// Builds the play area. The engine reads the resolved config and
  /// talks to the runner only through [EngineContext].
  Widget build(EngineContext context, ResolvedActivity activity);
}

/// Given to the engine by the runner. The engine cannot reach the network,
/// storage or the router.
abstract interface class EngineContext {
  void reportTrial(TrialOutcome outcome);    // runner turns this into events
  Future<HintStep?> requestHint();           // shared hint ladder
  PromptPlayer get prompts;                  // audio/text/picture, replay
  FeedbackPlayer get feedback;               // honours low-stimulation
  ItemPicker get items;                      // random, distractors by tag
  DirectionHelper get direction;             // start/end edge, mirrorInRtl
  PlayAreaMetrics get metrics;               // min target size, grid fit
  Clock get clock;                           // fake in tests
}
```

`EngineRegistry` maps `EngineId → EnginePreset`. The apps register families at start-up:

```dart
final registry = EngineRegistry()
  ..registerFamily(ChoiceFamily())
  ..registerFamily(PairingFamily())
  ..registerFamily(SlotsFamily());   // MVP five need F1–F3 (CAT §7)
```

Rules:

- An activity whose `engineId` is not registered, or whose `schemaVersion` is above `maxSchemaVersion`, is **not offered** on that device (it stays in the cache; the app may need an update). The dashboard shows "needs app version ≥ x" [Suggestion] (NFR-REL-08).
- The dashboard registers the same families to show a **preview** of an activity (W05) with a fake `ResultSink` that records nothing (SITE W05: "preview records no child data").

### 8.3 Runtime: runner, lifecycle, scoring, hints

`ActivityRunner` (in `game_engine`) owns the lifecycle of CAT §2.4 as an explicit state machine: `loading → intro → instructions → play ⇄ hint/feedback → end_reward → summary`, plus `paused` and `exited_early`. Engines only render a trial and report outcomes.

| Shared component (CAT §5.2) | Responsibility | Notes |
| --- | --- | --- |
| Config/content loader + validator | Loads from cache, validates schema, merges overrides | Same validator as CI (§8.4) |
| Prompt player | Audio instruction autoplay and replay; text optional | `just_audio` or similar [Suggestion] [Unverified] |
| Hint ladder | Levels 0–4 (CAT §2.7) as configured; triggers: button, after N wrong, after idle; marks trial `assisted` | Values from the specialist (NFR-CONT-06) |
| Scoring | Counts per trial: outcome, attempts, response times, hints, assisted/independent | **No mastery or pass/fail in the engine** (CAT §2.1); success criteria are evaluated on the server/dashboard with specialist values |
| Feedback / reinforcement | Positive and neutral "try again"; no punishment (NFR-SAFE-02); low-stimulation variant (NFR-A11Y-06) | |
| Difficulty policy hook | `fixed` in MVP; `recommend` and `auto_within_bounds` later (CAT §2.6) | Logs `difficulty_recommendation` events |
| Result emitter | Builds `ResultEvent`s with UUID v4 `eventId`, context, versions, device timestamp + offset, and passes them to `ResultSink` | `data` implements `ResultSink` as the outbox |
| Play-area metrics | Fits items to the screen; never below minimum target size; pages items instead and logs it (NFR-A11Y-01, NFR-DEV-05) | |
| Direction helper | RTL/LTR rules of CAT §2.8 | NFR-L10N-04 |

Flame (F5 Path only, D3): the preset's `build` returns a `GameWidget` hosting a Flame game; the game receives the same `EngineContext` and reports trials through it, so events, hints and feedback stay identical to widget engines [Suggestion].

### 8.4 JSON configuration and validation

| Step | Where | What is checked |
| --- | --- | --- |
| Author | `content/shared/activities/*.json` + `content/ar|en/...` (D17) | – |
| Local check | `python tool/content/validate.py` (D74) | Same as CI |
| CI | Job `content` | (1) JSON Schema of the common activity fields (CAT §2.2) per `schemaVersion`; (2) `engineParams` against the preset's `paramsSchema` from the registry; (3) `engineId` exists; primary skill in `eligibleSkills` and in the taxonomy list; (4) every referenced item, image and audio file exists per declared locale (NFR-L10N-05, NFR-L10N-10, NFR-CONT-03); (5) asset budgets (NFR-PERF-05); (6) TTS audio only with `review.status = draft` (NFR-CONT-04); (7) no text-bearing fields outside ARB/content keys; (8) IDs unique, `version` incremented when content changed vs `main` |
| Publish | Dashboard W10 "publish" → Edge Function, or CI job on tagged commit [Suggestion] | Only `approved` activities (NFR-CONT-01); builds a versioned **content bundle** (activity JSON + manifest) and uploads assets to Storage; inserts `activity_versions` rows |
| Device | Loader before play | Schema + params re-validated (defence in depth; a stale app may meet a newer schema) |

Schemas are written once as JSON Schema files in `tool/content/schemas/` (D74), so the same files can be used by the validator and by editors (autocomplete for authors).

### 8.5 Shipping a new exercise as JSON only (Gate G3)

```mermaid
sequenceDiagram
    autonumber
    actor Au as Content author
    participant Repo as content/ (git)
    participant CI as CI content job
    participant Sp as Specialist (W10 review)
    participant Fn as Edge Function publish
    participant DB as Postgres + Storage
    participant Dash as Dashboard W05/W06
    participant App as Binaa app

    Au->>Repo: add shared config + ar/en text and audio (no Dart code)
    Repo->>CI: commit / PR
    CI->>CI: validate schema, params, skills, assets, budgets
    CI-->>Au: fail with exact field errors, or pass
    Sp->>Sp: review in staging preview, set review.status = approved
    Sp->>Fn: publish approved version
    Fn->>DB: upload assets, insert activity_version (immutable)
    Dash->>DB: specialist assigns activity to a child
    App->>DB: next sync pulls assignment + bundle
    App->>App: registry finds engineId, validates, plays
```

G3 test [Suggestion]: an integration test adds a new activity JSON for an existing preset in a temporary `content/` copy, runs the validator and the runner with a fake sink, and asserts that events are emitted — with **no change to any `.dart` file** (NFR-MAINT-03).

What still needs code: a **new mechanic** (a new family) or a new preset with a new layout. A preset that is only new default params can be data too (`presets/*.json`) [Suggestion].

### 8.6 Engine runtime sequence

```mermaid
sequenceDiagram
    autonumber
    actor Ch as Child
    participant UI as skill_building (C04/C05)
    participant Reg as EngineRegistry
    participant Run as ActivityRunner
    participant Eng as Engine preset (e.g. F2 Pairing)
    participant Hint as Hint ladder
    participant Sink as ResultSink (data: outbox)

    UI->>Reg: lookup(engineId, schemaVersion)
    Reg-->>UI: preset
    UI->>Run: start(resolvedActivity, preset, childRef, assignmentId, context)
    Run->>Run: load assets from cache, validate
    Run->>Sink: activity_started
    Run->>Eng: build(trial 1)
    Run->>Ch: audio instruction (autoplay)
    Ch->>Eng: taps / drags
    Eng->>Run: reportTrial(incorrect, attempt 1)
    Run->>Ch: neutral "try again" feedback
    Ch->>Eng: taps hint button
    Eng->>Hint: requestHint()
    Hint-->>Eng: level 1: replay audio
    Run->>Sink: hint_shown
    Ch->>Eng: correct answer
    Eng->>Run: reportTrial(correct, attempts 2, assisted)
    Run->>Sink: trial_result
    Run->>Ch: positive feedback (low-stimulation aware)
    Note over Run,Eng: ... next trials ...
    Run->>Sink: activity_ended (completed, totals, duration)
    Run->>UI: summary (stars, no score comparison)
    Note over Sink: Each event is written to the encrypted outbox<br/>before the UI continues. No network call in the play loop.
```

### 8.7 Contract tests

Every preset must pass a shared contract test suite in `game_engine/testing` [Suggestion] (NFR-MAINT-06):

- renders all lifecycle states in ar and en on the device matrix (goldens, NFR-L10N-09);
- minimum target size on `phone_small` (NFR-A11Y-01);
- tap alternative for every drag (NFR-A11Y-09);
- no punishment cues in `feedback_try_again` (NFR-SAFE-02);
- emits valid events for a scripted play-through (schema check on each event);
- honours low-stimulation and high-contrast flags (NFR-A11Y-05/06);
- `exited_early` keeps partial results.

---

## 9. Offline cache and sync (D4)

### 9.1 What is cached on the device

| Data | Direction | Stored in | Notes |
| --- | --- | --- | --- |
| Account session, roles | down | Secure storage | Supabase session refresh [Unverified – token lifetime per Supabase config] |
| Linked children (minimal profile: `childRef`, display first name or avatar, settings) | down | drift (encrypted) | Only children linked to this account (guardian) or assigned (specialist) (NFR-OFF-01) |
| Active assignments and plan items for those children | down | drift | Server authoritative |
| Activity versions referenced by assignments + content bundles + assets | down | drift + file cache | Only assigned content (NFR-PERF-06) |
| Child comfort settings (sound, animation, low-stimulation, high contrast, numerals) | both | drift | D33: guardians edit comfort settings only |
| Result events | up | drift **outbox** | Append-only (NFR-OFF-05) |
| Settings changes made offline | up | drift outbox (command records) | See conflict rules |
| Sanitized client error records | up | drift outbox | If D31 option C (§14.3) |

Clinical notes, assessments, staff-only suggestions (D19) and other children's data are **never cached on the app** [Suggestion] (NFR-PRIV-13).

### 9.2 Outbox and idempotent ingestion

- The engine emits an event → `data` writes it to the `outbox` table in one transaction with status `pending` (NFR-OFF-02). Each row stores: `eventId` (UUID v4, generated on the device), payload, `childRef`, `recordedByUserId`, `deviceId` (random install ID, not hardware ID), `createdAt` device time + offset, attempt count.
- The **sync worker** runs on: app start, app to foreground, connectivity regained, end of an activity, and a periodic timer while in foreground (NFR-OFF-03). Background execution when the app is closed is not relied on [Suggestion] (OS limits [Unverified]).
- Upload in batches (e.g. 200 events) [Suggestion] through one RPC `ingest_events(device_id uuid, events jsonb)` that does `INSERT … ON CONFLICT (event_id) DO NOTHING` and returns the list of accepted and already-known IDs. Both mean "stored": the device marks them `synced` and deletes them after a retention window [Suggestion]. A unique constraint on `event_id` is the guarantee (NFR-OFF-04).
- The RPC follows BK-020 (`docs/11-database-model.md` §12): it is `security definer` and performs the access checks itself (guardian link or case assignment, active consent, context matching the role, assignment belongs to the child), so access stays as strict as RLS (NFR-SEC-03). Rejected rows (e.g. child no longer linked) are returned with a reason code; the device keeps them as `rejected`, does not retry forever, and shows staff/guardian a "could not send" note [Suggestion] (NFR-OFF-11).
- Retry with exponential backoff and jitter on network/5xx errors; 401 triggers a session refresh first.
- The server stores `received_at` next to the device timestamp (NFR-OFF-07).

### 9.3 Sync sequence

```mermaid
sequenceDiagram
    autonumber
    participant Eng as Engine runner
    participant Ob as Outbox (drift, encrypted)
    participant Sw as Sync worker
    participant Au as Supabase Auth
    participant Rpc as RPC ingest_events
    participant Pg as Postgres (RLS)
    participant Dash as Dashboard W07

    Eng->>Ob: insert event (eventId UUID, pending)
    Note over Ob: Device offline: events accumulate,<br/>play continues (NFR-PERF-07)
    Sw->>Sw: trigger (foreground / reconnect / activity end)
    Sw->>Au: ensure valid session (refresh if needed)
    Sw->>Ob: read batch of pending, oldest first
    Sw->>Rpc: ingest_events(batch)
    Rpc->>Pg: INSERT ... ON CONFLICT (event_id) DO NOTHING<br/>RLS: caller linked/assigned to childRef?
    Pg-->>Rpc: inserted / duplicate / rejected per row
    Rpc-->>Sw: result per eventId
    Sw->>Ob: mark synced (inserted + duplicate), rejected with reason
    Note over Sw,Rpc: Network drop after insert but before reply:<br/>the batch is resent, duplicates are ignored (idempotent)
    Sw->>Pg: pull changes since last cursor<br/>(assignments, settings, activity versions)
    Pg-->>Sw: changed rows (server authoritative)
    Sw->>Ob: apply to cache, download new bundles and assets
    Dash->>Pg: specialist opens child: results incl. home play,<br/>"last synced" / "last played" (NFR-OFF-08)
```

Pull uses an `updated_at` cursor per table plus soft-delete flags (`deleted_at`) so removed assignments disappear from the device [Suggestion]. Supabase Realtime is not needed for the MVP [Suggestion].

### 9.4 Conflict rules

Extends NFR-OFF-06. Results are append-only, so most "conflicts" are about stale assignments and settings.

| Situation | Rule [Suggestion] |
| --- | --- |
| Same event sent twice | Idempotent by `eventId`; second insert ignored |
| Assignment paused/removed by the specialist while the child played offline | Events are **still accepted** and stored with the assignment status at receipt (`assignment_state_at_receipt`); the dashboard shows "played after pause". Play data is never thrown away |
| Activity edited (new version) while offline | Device played the old version; events carry `activityVersion`; old version stays readable (versions are immutable) (NFR-CONT-02) |
| Difficulty override changed while offline | New value applies from the next activity start after sync; events record the difficulty actually used |
| Child comfort setting changed offline by guardian (D33) and online by someone else | Last writer wins **per field**, ordered by server receive time; each change is an outbox command with the field name, so unrelated fields never overwrite each other. Fields locked by the specialist are rejected by the server and the device reverts |
| Clinical settings (accommodations, difficulty bounds, free-practice switch D27) | Only specialist (and admin, D32) can write, online only (dashboard); device is read-only |
| Rewards/stars computed on device offline | Device computes a provisional view from local events; the server recomputes from all events. Rewards are **only added, never taken away** (no punishment, NFR-SAFE-02): the visible set is the union of earned rewards |
| Device clock wrong | Ordering on the server uses `received_at` for sync logic; device time is kept for "when did the child play" and flagged if it is in the future or very old |
| Child removed from this account/device | Next sync purges the child's cache; pending events for that child are still sent if RLS allows; otherwise kept as `rejected` and purged after a limit (NFR-OFF-10) |
| App version too old for the server schema | RPC rejects with `app_update_required`; events stay queued until update (NFR-REL-08) |

### 9.5 Shared center tablets (D11)

The center tablet is signed in by a **specialist account** (D22). Children have no account.

| Topic | Rule [Suggestion] |
| --- | --- |
| Who is signed in | The specialist who unlocked with PIN (S01). The Supabase session belongs to that specialist; events are written with `recorded_by = specialist`, `context = center_session` (SITE S02) |
| PIN | A local PIN, set after a full online sign-in, unlocks the stored session; PIN hash (with salt, slow KDF) in secure storage; N wrong tries → full sign-in required. PIN is never sent to the server [Suggestion] |
| Several specialists on one tablet | Each specialist has their own session slot; switching specialist requires their PIN (or full sign-in the first time). Outbox rows are tagged with `recordedByUserId` and **uploaded only with that user's session** (so RLS checks the right person) |
| Child switching | Switching child (S01) ends the runner, clears in-memory state and caches of the previous child from the UI tree (NFR-SEC-06); only the specialist's assigned children are listed |
| Offline on a center tablet | Specialist can unlock with PIN and run cached activities for assigned children; events queue per specialist as above; sync when Wi-Fi returns |
| Specialist signs out with unsent events | Warn and offer "sync now". If offline, events stay encrypted in the outbox bound to that user and upload at that user's next sign-in [Suggestion]. Open question Q3: allow upload by another staff member of the same center? |
| Inactivity | Specialist mode locks after a few minutes of inactivity (value: NFR-SEC-06 suggestion); child mode never shows adult data |
| Cache scope | Union of assigned children of specialists who used the tablet, purged per specialist on sign-out and after an expiry (NFR-OFF-10) |

Home devices work the same way with the guardian account (`context = home`, `recorded_by = guardian`); the parental gate (A07) protects exits from child mode.

---

## 10. Backend (Supabase)

| Part | Use |
| --- | --- |
| Postgres schema | Model from BK-020 (`docs/11-database-model.md`). Every tenant table has `center_id` (NFR-SEC-04) |
| Migrations | `backend/supabase/migrations/*.sql` via Supabase CLI [Unverified – CLI workflow]; versioned, reviewed, applied by CI to staging then prod (NFR-REL-07) |
| RLS | Enabled on every table with child, plan, result or consent data; policies per relationship: guardian ↔ linked child, specialist ↔ assigned child, admin ↔ own center (D32: admin sees clinical data; access audit-logged). A CI query fails if any table in the `public` schema has RLS disabled (NFR-SEC-02) |
| RLS tests | SQL tests (e.g. pgTAP [Suggestion] [Unverified – availability in Supabase]) with fictional users for each role, including cross-family and cross-specialist denial cases (NFR-SEC-03) |
| Parent visibility (D26) | Views/policies expose to guardians: activity done/not done automatically; per-skill progress and notes only rows with `released_to_parent = true` |
| Derived data | Per-skill aggregates computed by SQL views or scheduled functions from events; success criteria values come from the plan (specialist), never from code defaults (NFR-CONT-06) |
| Audit | Triggers write append-only `audit_log` rows for the actions in NFR-SEC-09, including admin reads of clinical data (D32) via an RPC that logs access [Suggestion] |
| Edge Functions | Invitations (accounts created by the center, SITE A03), content publish, data export/deletion jobs (NFR-PRIV-07) |
| Backups | Plan-dependent **[Unverified]**; restore drill before pilot (NFR-REL-02). Self-hosting is an option if D7 requires hosting in Egypt **[Unverified – feasibility]** |

---

## 11. Security

| Area | Design | NFR |
| --- | --- | --- |
| Authentication | Supabase Auth, email + password for adults, accounts by invitation (no open sign-up) [Suggestion]; MFA for admin and specialist when available **[Unverified]** | SEC-11 |
| Roles | `user_roles` table (admin, specialist, guardian) per center; roles read after sign-in decide which areas the app shows (D22). Reception/manager roles later (D20) | SEC-01 |
| Authorization | RLS in Postgres is the enforcement point; RPCs are security-invoker unless a documented exception; the client is untrusted | SEC-01…03 |
| Child mode | Started from an adult account; no child credentials | D22 |
| Parental gate (D11) | Adult task that does not need reading (NFR-A11Y-15), e.g. hold-and-drag or an ordered gesture shown with pictures [Suggestion]; protects parent area, settings, links out, and exit from child mode. Not used as consent (Apple 5.1.4 makes the same distinction, see §15) | SEC-05 |
| Specialist PIN (D11) | Local unlock of an existing session (§9.5); lockout after N tries; auto-lock after inactivity | SEC-06 |
| In transit | HTTPS/TLS only; Supabase endpoints are HTTPS [Unverified – TLS version]; no plain-HTTP config allowed (Android network security config, iOS ATS defaults) | SEC-07 |
| At rest, server | Provider-level encryption at rest **[Unverified – check Supabase documentation for the chosen plan or self-host setup]** | SEC-08 |
| At rest, device | drift database encrypted with SQLCipher (`sqlcipher_flutter_libs` or similar [Unverified]); 256-bit random key in Keychain/Keystore; asset cache is not encrypted (content only, no child data) [Suggestion] | SEC-08, OFF-02 |
| Dashboard | No offline storage of child data; session in memory/secure cookie per Supabase web defaults [Unverified]; auto sign-out after inactivity [Suggestion] | SEC-11 |
| Private files | Short-lived signed URLs; no personal data in paths | SEC-12 |
| Secrets | §7.2 | SEC-10 |
| Supply chain | Dependency allow-list (no analytics/ads SDKs), vulnerability scan in CI later | PRIV-05, SEC-13 |
| Review | Threat model + RLS review before the pilot uses real data | SEC-14 |

---

## 12. CI/CD

Current: `.github/workflows/ci.yml` runs Melos bootstrap, format check, analyze, tests (incl. goldens) on a pinned Flutter version (3.50.2). Proposed additions [Suggestion]:

| Job | Trigger | Steps |
| --- | --- | --- |
| `flutter` (exists) | PR, push to main | format, analyze, unit/widget/golden tests; upload golden failures |
| `checks` | PR | ARB key parity (NFR-L10N-02), no hex colours outside `design_system` (NFR-MAINT-05), package dependency rules (§5.2), dependency allow-list (NFR-PRIV-05), secret scan (NFR-SEC-10), fictional-data scan (NFR-PRIV-11) |
| `content` | Every PR and main (`.github/workflows/content.yml`) | Content validator (§8.4) |
| `backend` | PR touching `backend/` | Start local Supabase, apply migrations, run RLS tests and the "RLS enabled on all tables" check (NFR-SEC-02, NFR-REL-07) [Unverified – Docker availability on runners is standard on Ubuntu runners, to be confirmed] |
| `build` (exists for Android and the dashboard: `.github/workflows/release-build.yml`, BK-081) | By hand (`workflow_dispatch`) | APK or App Bundle of one flavor, signed when the secrets exist; Flutter Web build of the dashboard; kept as artifacts, nothing published. iOS IPA later (needs the Apple account) |
| `deploy-staging` | Merge to main | Apply migrations to staging; publish approved content to staging; deploy dashboard web build to static hosting (host: pending D7) |
| `deploy-prod` | Manual approval | Same for prod; store upload (manual through the store consoles at first, D5) |

The user moves code to GitHub manually (CLAUDE.md §1), so CI runs on GitHub after each batch upload; locally, Claude Code runs `melos run analyze` and `melos run test` when the SDK is available.

---

## 13. Testing strategy

| Level | Scope | Tools [Suggestion] | Target |
| --- | --- | --- | --- |
| Unit | `core_models` (serialization, event schema), `game_engine` (state machine, hint ladder, scoring, item picker, direction helper), `data` (outbox, conflict rules, merge of overrides), formatters (numerals D16) | `test`, fake clock | High coverage on `game_engine` and `data` sync (NFR-MAINT-06) |
| Contract | Every engine preset (§8.7) | shared suite | All presets |
| Widget | Screens with fake repositories; adult gate; child switching clears state; tap alternatives; semantics labels | `flutter_test`, Riverpod overrides | Every screen |
| Golden | Every screen and every engine state × **ar/en** × device matrix (`phone_small`, `iphone`, `tablet_android`, `ipad11`, `ipad13`) × supported orientations; plus low-stimulation, high-contrast, text scale 1.0/1.5/2.0 for adult screens | Existing harness in `apps/binaa_app/test/helpers` (`devices.dart`, `pump_app.dart`, test fonts); file names `<BK-id>_<screen>_<ar|en>_<device>_<orientation>.png` (CLAUDE.md §6) | NFR-L10N-09, NFR-DEV-01, NFR-A11Y-03/05/06 |
| Integration | Airplane-mode play, kill-and-restart with pending queue, resend after lost reply, conflict scenarios, G3 JSON-only exercise | `integration_test` on emulator; local Supabase | NFR-OFF-*, NFR-MAINT-03 |
| Backend | Migrations, RLS per role, idempotent ingest, D26 visibility, audit triggers | SQL tests on local Supabase | NFR-SEC-02/03, NFR-OFF-04 |
| Content | Validator over the whole `content/` | Dart CLI | NFR-MAINT-04 |
| Privacy | Marker-name test over logs and crash payloads (§6.6) | widget/integration | NFR-PRIV-04 |
| Performance | Cold start, activity open, tap feedback, Flame fps on reference devices | profile builds, DevTools | NFR-PERF-01…04 |
| Manual | TalkBack/VoiceOver on adult screens, specialist review of content, rotation tests | checklist | NFR-A11Y-12 |

Goldens need the pinned Flutter version and bundled fonts (Cairo in `design_system`) to be reproducible (NFR-MAINT-02).

---

## 14. Observability

### 14.1 Client logs

§6.6. Logs stay on the device (ring buffer, a few hundred entries [Suggestion]) and are attached to an error report only as sanitized structured fields.

### 14.2 Server

Supabase logs (API, auth, Postgres) [Unverified – retention and access by plan]; an `ingest_metrics` view (events received per day, rejected counts, oldest pending per device as reported at sync) for the maintainer (NFR-REL-05/06).

### 14.3 D31 – Crash reporting tool (Open – options only)

Constraints: no child PII (NFR-PRIV-04), no third-party analytics (NFR-PRIV-05), Apple 1.3/5.1.4 if the app is in the Kids Category or "intended primarily for kids" (quoted in §15), Google Play Families SDK rules if children are in the target audience (§15), hosting region per D7.

| Option | How | Pros | Cons |
| --- | --- | --- | --- |
| **A) First-party error reporting into Supabase** | `FlutterError.onError` + `PlatformDispatcher.onError` → sanitized record (app version, flavor, OS major, device class, error type, stack trace, pseudonymous IDs only) → outbox → `client_errors` table (insert-only via RLS) | No third party: data stays in the same project and region as the rest (D7); works offline (outbox); no extra SDK; fits both store regimes | Catches Dart-level errors only; native crashes (engine/plugin crashes, out-of-memory, ANR) are not captured [Unverified – exact coverage]; no symbolication of obfuscated stack traces unless builds are not obfuscated or symbols are kept and decoded manually; dashboarding and alerting are home-made |
| **B) Sentry-compatible tool, self-hosted** (Sentry self-hosted or GlitchTip [Unverified – feature parity]) with the Sentry Flutter SDK | SDK with `sendDefaultPii = false`, `beforeSend` scrubber, no user context, breadcrumbs limited to navigation names | Native + Dart crashes, symbolication, grouping, alerts [Unverified – SDK capabilities]; self-hosting keeps data under the center's control (not a third party in the data sense, still a third-party SDK in the binary) | Another server to run and patch for one person (D5); the SDK may collect device data by default that must be switched off [Unverified]; for the Kids Category, Apple's "limited cases" condition must be met and documented; Play Families SDK eligibility [Unverified] |
| **C) Hosted crash service (Sentry SaaS, Firebase Crashlytics, or similar)** | Vendor SDK and vendor cloud | Least setup; mature dashboards [Unverified] | Child-app data flows to a third party: conflicts with NFR-PRIV-05 and is risky under Apple 1.3 / 5.1.4 and Play Families [Unverified – vendor eligibility]; data location outside Egypt may need a licence/permit (D7, MKT §5); Crashlytics pulls in Firebase/Google SDKs [Unverified – exact dependencies] |
| (Variant) **None in child mode** | Reporting only in adult areas | Simplest privacy story | Engine crashes during play — the most important area — are invisible |

**[Suggestion]** Option **A for the MVP and pilot**, with a crash-free-session check per release from the `client_errors` table and the store consoles' built-in crash reports (Play Console Android vitals and App Store Connect crash logs are provided by the stores to the developer [Unverified – what data they include and whether user opt-in is required]). Reconsider **B (self-hosted)** after the pilot if native crashes are a real problem. Avoid C while children are users. To be decided with D30 and D7.

---

## 15. D30 – Store category (Open – options only)

Policy text (quoted from the official pages, read 2026-12-06):

- **Apple 1.3 Kids Category** ([App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)): apps "must not include links out of the app, purchasing opportunities, or other distractions to kids unless reserved for a designated area behind a parental gate"; "Kids Category apps may not send personally identifiable information or device information to third parties. Apps in the Kids Category should not include third-party analytics or third-party advertising", with "limited cases" where analytics are allowed if they collect no IDFA or identifiable information. Also: "once customers expect your app to follow the Kids Category requirements, it will need to continue to meet these guidelines in subsequent updates, even if you decide to deselect the category."
- **Apple 5.1.4 Kids** (same page): "Apps intended primarily for kids should not include third-party analytics or third-party advertising"; apps that collect personal information from a minor "must include a privacy policy and must comply with all applicable children's privacy statutes"; "the parental gate requirement for the Kid's Category is generally not the same as securing parental consent"; and with Guideline 2.3.8, "Apps not in the Kids Category cannot include any terms in app name, subtitle, icon, screenshots or description that imply the main audience for the app is children."
- **Google Play Families policy** ([Families policy](https://support.google.com/googleplay/android-developer/answer/9893335)): target audience must be declared; "You should only select age groups that include both adults and children if you truly have designed your app for all ages"; for mixed audiences a neutral age screen is required (in the ads context); apps solely targeting children must not include SDKs not approved for child-directed services; no advertising ID or precise location for children (MKT §5).

| Option | What it means | Pros | Cons |
| --- | --- | --- | --- |
| **A) Kids / Families listing** (Apple Kids Category with an age band; Play target audience = children only) | The store treats Binaa as a children's app | Matches the main user (the child); the rules match what Binaa already requires (no ads, no third-party analytics, parental gate – NFR-PRIV-05, NFR-SAFE-07, NFR-SEC-05); trust signal for parents; can use "for kids" wording | Adult areas (parent area, specialist tools with PIN) must sit behind the gate; how App Review treats a kids app whose adult users sign in with center-issued accounts is **[Unverified]**; Apple says the Kids requirements continue even after deselecting; every SDK must qualify (affects D31 options B/C); Play "children only" may conflict with the adult roles in the same app [Unverified] |
| **B) General listing (e.g. Education or Medical) with a protected child mode** (Play target audience includes children and adults) | Binaa presents itself as the center's app for families and staff | Fits the account-based, invitation-only app with adult roles (D10, D22); fewer category-specific rules on Apple | Apple 2.3.8: metadata may not imply that children are the main audience, which conflicts with the honest description of the child mode [Unverified – how strictly reviewers apply it to mixed apps]; Apple 5.1.4 still applies if the app is "intended primarily for kids" or collects minors' data; on Play, choosing an audience that includes children still brings the Families policy into play; "only select ... both adults and children if you truly have designed your app for all ages" |
| **C) Private / unlisted distribution for the pilot** (Apple unlisted app distribution or Apple Business Manager custom app; Play private/closed testing track) [Unverified – current availability, eligibility and review rules of each channel] | Only invited families and staff can install | Matches the invitation-only model and the pilot scale (D20); delays the public category choice until after legal check (D7) and pilot learnings | Not a long-term answer if the center wants public discovery; each channel has its own review and eligibility rules [Unverified]; families need a link or an invitation process |

**[Suggestion]** Build the app to **Option A rules regardless of the listing** (no third-party analytics/ads SDKs, parental gate on every exit and link, privacy policy, minimal data): the architecture above already does this, so the listing decision does not change the code. For the **pilot, consider C**; for public release choose **A or B after the legal check (D7)** and after confirming with current store documentation how a single app with adult roles is reviewed in each category. Store-review behaviour beyond the quoted policy text is **[Unverified]**.

Impact on architecture: none if the "build to A" suggestion is accepted; otherwise D31 options B/C and any future SDK must be re-checked.

---

## 16. Platforms and versions (NFR-DEV-06)

| Target | Proposal [Suggestion] | Note |
| --- | --- | --- |
| Android | Minimum Android 7.0 (API 24), fixed in `android/app/build.gradle.kts` (BK-081): the default of the pinned Flutter version; raised only if a dependency requires it. Target: the default of the pinned Flutter version (API 36) | Older small phones are a persona (NFR-DEV-07) |
| iOS / iPadOS | Minimum 15.0, fixed in the Xcode project (BK-081) | iOS builds [Unverified – no Mac so far] |
| Dashboard browsers | Current and previous major of Chrome, Edge, Safari, Firefox (NFR-DEV-06) | Flutter Web renderer choice checked in a benchmark (NFR-PERF-08) |
| App on the web | `apps/binaa_app/web` exists from the template; not a target for child mode (offline/encryption on web differ) [Suggestion] | Open question Q5 |

---

## 17. Traceability (NFR → section)

| NFR | Section |
| --- | --- |
| NFR-L10N-01…10 | 5.1 (`l10n`), 8.3 (direction helper), 8.4 (locale checks), 13 (goldens) |
| NFR-A11Y-01, 05, 06, 07, 09, 11, 15 | 8.3, 8.7, 11 (gate), 13 |
| NFR-DEV-01…07 | 6.3 (orientation per route), 13, 16 |
| NFR-PERF-02, 05, 06, 07, 09 | 8.4 (budgets), 9.1, 9.2, 13 |
| NFR-OFF-01…11 | 9 (all) |
| NFR-PRIV-02, 03, 04, 05, 08, 11, 13 | 6.6, 7.1, 9.1, 12 (`checks`), 14.3, 15 |
| NFR-SEC-01…14 | 6.3, 9.5, 10, 11 |
| NFR-SAFE-02, 07 | 8.3, 8.7, 9.4 (rewards never removed), 15 |
| NFR-REL-01, 02, 04, 05, 06, 07, 08 | 8.2, 9.4, 10, 12, 14 |
| NFR-MAINT-01…09 | 2, 5, 8, 12, 13 |
| NFR-CONT-01…06 | 8.4, 10 |

---

## 18. Open questions (for the user)

| # | Question | Affects |
| --- | --- | --- |
| Q1 | D30 store category (§15) and D31 crash reporting (§14.3): choose an option, ideally after the D7 legal check. | Release, D7 |
| Q2 | Accept the proposed package choices (Riverpod, go_router, drift + SQLCipher) as an ADR, or prefer alternatives? | All code |
| Q3 | On a shared center tablet, may queued events recorded by specialist A be uploaded under specialist B's session (same center, both assigned to the child), or only under A's? (§9.5) | Sync, RLS |
| Q4 | Content publish: from the dashboard (W10 → Edge Function) only, or also automatically from CI on tagged commits? (§8.4) | CI, dashboard scope |
| Q5 | Is the Binaa app also needed as a web build (e.g. for parents on a laptop), or mobile/tablet only? (§16) | Platforms, offline design |
| Q6 | Local development backend: local Supabase in Docker, or a hosted dev project? (§7.1) | Dev setup |

## 19. Assumptions

- **[Assumption – pending D7]** No real child data in any Supabase project before the legal check; region, self-hosting and backups depend on D7.
- Bundle ID (D21, 2026-12-22) `com.binaacenter.mobile` with `.dev` / `.staging` suffixes for flavors.
- **[Assumption – pending D30]** The app follows Kids/Families rules in any case (§15).
- **[Assumption – pending D31]** First-party error reporting into Supabase is used in development builds until D31 is decided.
- Table names follow BK-020 (`docs/11-database-model.md`); where this document differs, BK-020 wins.
- Engine IDs, families and the event schema follow `docs/04-game-engine-catalog.md` (itself [Suggestion], pending specialist review D6).
- Supabase features named here (MFA, encryption at rest, backups, log retention, CLI, pgTAP) are **[Unverified]** until checked against the provider documentation for the chosen plan or self-host setup.

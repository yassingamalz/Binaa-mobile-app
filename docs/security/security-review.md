# Pilot security review (BK-080, NFR-SEC-14)

Status: **draft for user review**. Every finding below is a proposal; findings are accepted, rejected or re-scoped by the user (**Needs user decision**). Date: 2026-12-19. Reviewer: Claude (design and repository review; no penetration test, no live project exists yet).

## 1. Scope

In scope: the Flutter app (child mode, guardian area, specialist mode on shared tablets), the dashboard web app (`apps/dashboard`), the Supabase backend as defined in `backend/supabase/migrations/*.sql` (tables, RLS policies, grants, RPCs, storage buckets), CI (`.github/workflows/ci.yml`, `tool/checks/`).

Out of scope: hosting provider internals, store review, the physical security of center tablets, legal compliance (D7, separate legal check).

## 2. Assets

| Asset | Sensitivity |
| --- | --- |
| Child record (nickname, birth year/month, settings) | High – child data, sensitive under Egypt PDPL [Assumption – pending D7] |
| Play results (`result_events`, `trial_facts`, `skill_summaries`, `parent_reports`) | High |
| Clinical records (observations, assessments, profile entries, plans, goals) | High |
| Consent texts and records | High (proof of lawful processing) |
| Audit log | High (integrity) |
| Accounts, memberships, invitations, staff PIN hashes | High |
| Service-role key, DB password, signing keys | Critical |
| Content library (activities, media) | Low (no personal data) |

## 3. Actors

Guardian, specialist, center admin, unauthenticated internet user (holder of the public anon key, which ships in every app), stolen or shared device holder, maintainer (single person, D5), CI runner, hosting provider.

## 4. Trust boundaries

1. **Device → backend:** the child device keeps an encrypted offline queue (SQLCipher, key in Keychain/Keystore) and sends batches to `ingest_events` over HTTPS (Supabase REST/RPC). The client is untrusted; the server re-checks device, child, assignment and consent.
2. **Dashboard web → backend:** browser session with the anon key + user JWT; all authorization in Postgres (RLS, RPC checks).
3. **Storage:** private buckets (`content-media`, `content-drafts`, `consent-texts`, `exports`); writes only by the service role; exports only via short-lived signed URLs.
4. **CI / maintainer → backend:** service role and DB credentials, outside the repo.

## 5. Threats and mitigations (STRIDE)

| # | STRIDE | Threat | Mitigation in place |
| --- | --- | --- | --- |
| T1 | Spoofing | Anonymous caller reads or writes child data with the public anon key | `anon` has no table privileges and no execute on public functions (`20261206091000_grants.sql`, later migrations repeat the revokes); asserted by `71_rls_coverage.sql` |
| T2 | Spoofing | Another user's device sends results for a child | `ingest_events` checks device registration, guardian/specialist link, assignment and active consent per event; rejects otherwise (`06_ingest.sql`) |
| T3 | Spoofing | Shared center tablet used by the wrong specialist | Specialist PIN (hash on server, D42), lockout, auto-lock, child switch clears state (NFR-SEC-06) |
| T4 | Tampering | Client inserts or edits results, summaries or audit rows directly | No insert/update grant on `result_events`, `trial_facts`, `skill_summaries`, `audit_log`; writes only through security-definer RPCs and triggers with explicit checks and fixed `search_path` |
| T5 | Tampering | Duplicate or replayed sync batches | Idempotent ingest: client-generated `event_id`, `on conflict (event_id) do nothing` in `ingest_events` |
| T6 | Repudiation | Admin reads clinical data without trace | `admin_read_child_clinical` requires a purpose (D41) and writes `clinical.read`; audit log append-only (no update/delete for any API role) |
| T7 | Repudiation | Disputed consent | `consent_records` append-only, linked to a hashed, versioned `consent_texts` row |
| T8 | Information disclosure | Guardian sees another family's child, or unreleased results | RLS per relationship (guardian ↔ linked child, specialist ↔ assigned child, admin ↔ own center); D26 releases; cross-family tests (`05_guardian.sql`, `04_specialist.sql`) |
| T9 | Information disclosure | Results ingested after consent withdrawal | Consent gate in `ingest_events` (`no_consent`) and on parent reports |
| T10 | Information disclosure | Secrets committed to the repo | `tool/checks/secret_scan.sh` in CI; `.gitignore`; only the anon key ships in apps |
| T11 | Information disclosure | Real child data in fixtures or screenshots | `tool/checks/fictional_data_scan.sh` in CI (NFR-PRIV-11) |
| T12 | Information disclosure | Third-party SDK exfiltrates data | Dependency allow/deny list (`tool/checks/dependency_rules.sh`), no analytics/ads SDK (NFR-PRIV-05) |
| T13 | Information disclosure | Lost device exposes cached child data | Encrypted local DB; parental gate; device revocation (`devices`) |
| T14 | Denial of service | Flood of sign-in or ingest calls | Provider defaults only – see G2 |
| T15 | Elevation of privilege | Guardian or specialist grants themselves admin | Memberships and invitations changed only through RPCs that check admin role; audited (`membership.*`, `invitation.*`) |
| T16 | Elevation of privilege | New table added without RLS | `01_structure.sql` and `71_rls_coverage.sql` fail CI |

## 6. RLS coverage check

`backend/supabase/tests/sql/71_rls_coverage.sql` runs with the other SQL tests (plain Postgres job and the Supabase CLI job in CI). It asserts that:

- every table in schema `public` has row level security **enabled** and **at least one policy**, or is on an explicit allow-list in the test with a written reason;
- the role `anon` holds **no** `insert`, `update`, `delete` or `truncate` privilege on any table in `public`;
- `anon` has **no** `execute` privilege on functions in `public` (the allow-list is empty), no column privilege and no sequence usage;
- every `insert`/`update` grant to `authenticated` has a policy for the same command;
- every view readable by `authenticated` is `security_invoker`, and no storage bucket is public.

A new table, policy gap or grant regression therefore fails CI (NFR-SEC-02).

**Finding F1 (fixed in this PR):** the first run found ten write grants to `authenticated` without a matching policy (insert on `center_settings`, `centers`, `child_accommodations`, `child_avatars`, `child_comfort_settings`, `free_practice_settings`, `profiles`; update on `consent_texts`, `parent_reports`, `review_marks`). RLS already refused those writes; `20261219700003_tighten_grants.sql` revokes them so the surface matches the policies.

**Finding F2 (fixed in this PR):** goal criteria saved by W04 (`{metric, threshold, sessions, contexts}`) were never evaluated by `goal_criteria_eval` (it read only `{minTrials, minIndependentPct}`), so "criteria met" could not appear for those goals. `20261219700001_new_results_window.sql` evaluates both shapes; `tests/sql/70` covers it.

## 7. Gaps and actions

All items: **Needs user decision** (accept the action, accept the risk, or re-scope).

| # | Gap | Proposed action | Status |
| --- | --- | --- | --- |
| G1 | No MFA for admin/specialist accounts (NFR-SEC-11) | Enable Supabase MFA (TOTP) for admins first after the project exists [Unverified – plan support]; specialists after the pilot | Open – Needs user decision |
| G2 | No own rate limiting on auth and `ingest_events` (NFR-SEC-13) | Rely on Supabase auth rate limits for the pilot [Unverified – defaults per plan]; add a per-device batch limit in `ingest_events` later | Open – Needs user decision |
| G3 | No key rotation procedure (anon, service role, DB password, signing keys) | Write a rotation runbook; rotate on staff change and at least yearly [Suggestion] | Open – Needs user decision |
| G4 | Backups and restore untested – no project yet | `docs/security/backup-restore-runbook.md`; restore drill before pilot (NFR-REL-02) | Open – blocked by D7 |
| G5 | Hosting region and provider not chosen | Legal check (D7, NFR-PRIV-08); no production data before | Open – blocked by D7 |
| G6 | No crash/error reporting | `ErrorReporter` interface with no-op default; tool per D31 (`docs/security/error-reporting.md`) | Open – blocked by D31 |
| G7 | No automated dependency vulnerability scan (NFR-SEC-13) | Enable Dependabot / `dart pub outdated` review per release [Suggestion] | Open – Needs user decision |
| G8 | Dashboard hosting headers not defined | Set CSP (`default-src 'self'`, `connect-src` = Supabase URL only, `frame-ancestors 'none'`), HSTS, `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer` on the static host (host pending D7) [Unverified – Flutter web CSP needs, e.g. `wasm-unsafe-eval`] | Open – Needs user decision |
| G9 | Breach-response procedure missing (NFR-PRIV-14) | Draft with the legal adviser: who is told, by whom, within what time | Open – blocked by D7 |
| G10 | Staff session expiry / dashboard inactivity sign-out not verified (NFR-SEC-11) | Set JWT expiry and refresh-token policy in the project; test inactivity sign-out | Open – Needs user decision |
| G11 | Audit log has no tamper evidence (hash chain) | Add only if D7 requires it (docs/11 §18) | Accepted-by-user needed |
| G12 | Deletion/export execution jobs (Edge Functions) not yet built | Build before production data (NFR-PRIV-07); backups expire per provider retention | Open – Needs user decision |
| G13 | Supabase-specific behaviour verified only on stubs for storage policies | Run the full SQL suite against the real project (CI Supabase job) once it exists | Open |

No finding is marked Fixed in this review: the mitigations in section 5 were built in earlier backlog items and are covered by the SQL tests.

## 8. Sign-off

| Role | Name | Date | Decision |
| --- | --- | --- | --- |
| Product owner | [NAME] | | |
| Legal adviser (for G5, G9, G11) | [NAME] | | |

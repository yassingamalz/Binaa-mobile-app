# Error reporting design

Status: **interface only; tool choice [Assumption – pending D31]**. Covers NFR-REL-04, NFR-PRIV-04, NFR-PRIV-05. Options are described in docs/12-architecture.md §14.3.

## 1. Interface

Code lives in `apps/dashboard/lib/src/errors/`:

- `ErrorReporter` – abstract interface: report an error with its stack trace and a small set of non-personal context fields (app, version, screen/route name, error type).
- `NoopErrorReporter` – the default implementation. It reports nothing outside the process (at most a local debug log). It stays the default until D31 is decided.
- Every implementation must pass the report through the **scrubber** (section 2) before anything leaves the device or browser. The scrubber is a pure function with unit tests, independent of the chosen tool.

The same interface is intended for the mobile app (`FlutterError.onError`, `PlatformDispatcher.onError`) once D31 is decided [Suggestion].

## 2. PII scrubbing rules

Applied to the message, the stack trace text and every context value:

| Data | Rule |
| --- | --- |
| E-mail addresses | Replaced by `<email>` |
| UUIDs (child, user, device, center ids) | Replaced by `<id>`, or by a short salted hash when correlation is needed [Suggestion]; never the raw id |
| Phone numbers (any long digit sequence with optional `+`, spaces, dashes) | Replaced by `<phone>` |
| Child names, display names, guardian names | Never put into messages by our code (code review rule); the scrubber cannot detect names, so no user-entered text is ever attached |
| JWTs, API keys, bearer tokens, `apikey`/`authorization` headers | Replaced by `<secret>` (patterns as in `tool/checks/secret_patterns.tsv`) |
| URLs | Query string and fragment removed; path ids replaced by `<id>` |
| Request/response bodies, form values, clinical text, notes | Never attached |
| Breadcrumbs | Route names only (no parameters) |
| User context | None (no user id, no e-mail, no IP added by us) |
| Size | Message and stack trace truncated to a fixed maximum [Suggestion: 8 KB] |

## 3. Options (D31)

| Option | Fit |
| --- | --- |
| **A) Own `client_errors` table in Supabase** – insert-only via RLS, written through the existing queue/outbox; staff read for the maintainer only | No third party; same region as the other data (D7); Dart/web errors only, no native crashes; home-made views. **Claude recommendation [Suggestion]** for MVP and pilot |
| **B) Self-hosted GlitchTip or Sentry** with the Sentry SDK, `sendDefaultPii = false`, scrubber in `beforeSend` | Native crashes, grouping, alerts [Unverified]; one more server for one maintainer (D5); SDK defaults to be reviewed |
| **C) Hosted SaaS (Sentry SaaS, Crashlytics)** | Conflicts with NFR-PRIV-05 (no data to third parties), risky under store children's rules, possible transfer outside Egypt (D7). Not recommended while children are users |

## 4. Remaining until D31 is decided

- Decide A, B or C (and whether child mode reports at all).
- For A: migration for `client_errors` (RLS: insert own rows, read admin/maintainer only, no anon), retention per D7, rate limit per device, RLS coverage test entry.
- For B: server, SDK review against the dependency allow-list (`tool/checks/allowed_dependencies.txt`), Kids/Families store review (D30).
- Wire the chosen implementation in the dashboard and app; keep `NoopErrorReporter` for tests.
- Add the error records to the data inventory and privacy policy if they can contain pseudonymous ids.

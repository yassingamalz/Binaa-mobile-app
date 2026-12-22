# apps/dashboard – Specialist and admin dashboard

Flutter Web dashboard (D2) for specialists and center admins, usable on web and on a tablet in landscape. Arabic (RTL) is the default; English (LTR) via the language switch. All strings come from `packages/l10n` (keys `dash*`) and all colours, spacing and fonts from `packages/design_system`.

Current state (BK-045..048):

| Screen | Route | Who | Item |
| --- | --- | --- | --- |
| Sign-in, password reset, session expiry notice | `/sign-in` | everyone | BK-045 |
| Accept invitation (single use, expiring link) | `/invite/<token>` | invited person | BK-046 |
| W02 My children (assigned only) | `/children` | specialist | BK-048 |
| W03 Child profile (overview, development profile, comfort, accommodations) | `/children/<id>` | assigned specialist; admin read-only with purpose (D32, D41) | BK-048 |
| W08 Users and invitations | `/admin/users` | admin | BK-046 |
| W09 Children and guardians (links, assignments, consent, deactivation, deletion request) | `/admin/children[/<id>]` | admin | BK-047 |
| W11 Account settings (+ center settings for admins) | `/settings` | staff | BK-045 / BK-047 |

The menu follows the roles of the account (D22, FR-ID-04): an account with two roles sees both menus. A session ends after 30 minutes without input or after 12 hours (NFR-SEC-11) **[Assumption – values to confirm]**.

## Run

```
flutter run -d chrome --dart-define-from-file=config/dev.json
flutter build web --dart-define-from-file=config/prod.json
```

- `config/*.json` holds only non-secret values and stays empty in the repository. The backend URL and publishable key are given at build/run time (`BINAA_BACKEND_URL`, `BINAA_BACKEND_ANON_KEY`) **[Assumption – pending D7]**.
- Without a backend, `dev` and `staging` start in **demo mode** with fictional data (`lib/src/backend/demo_backend.dart`; accounts on `example.test`, password shown on the sign-in page). `prod` without a backend shows a "not configured" page.
- With a backend, `SupabaseDashboardBackend` uses RLS plus the RPCs of `backend/supabase/migrations/20261219200000_dashboard_accounts.sql` **[Unverified – no live project yet]**.

## Tests

```
flutter test                          # widget tests + golden tests
```

Golden files `test/goldens/dashboard_<screen>_<ar|en>_<web|tablet>.png` are generated on Linux by the "Update goldens" workflow (commit message with `[update-goldens]`); do not commit PNGs made on Windows.

# apps/benaa_app – Benaa app

The single Benaa app for phone and tablet (D10: one modular app, features by role). Platforms: Android, iOS, web.

Current state (BK-029, Gate G0 starter): one home screen with the logo, the app title, a welcome line, the تنمية المهارات / Skill Building tile (shows a "coming soon" message) and an Arabic / English switch. Arabic (RTL) is the default.

- Strings: `packages/l10n` · colours, spacing, font, theme: `packages/design_system`.
- Bundle id / application id: `com.benaacenter.benaa_app` – **[Assumption]**, to be confirmed before the first store upload (hard to change afterwards).
- Logo: `assets/brand/logo.jpg` (copy of the repository logo; raster with black background until the vector logo arrives, AR-001).

## Run and flavors (BK-037)

```
flutter run --dart-define-from-file=config/dev.json       # or staging.json / prod.json
```

- Flavors `dev` / `staging` / `prod` from `BENAA_FLAVOR` (no define = `dev`); non-secret values only in `config/*.json` (backend URL and public anon key stay empty until the Supabase projects exist).
- Application ID per flavor (`.dev`, `.staging` suffix) in `lib/src/app/config/app_config.dart` – **[Assumption – pending D21]**; native Android flavors / iOS schemes follow once D21 is decided.
- Foundations in `lib/src/app/`: go_router routes named after the sitemap IDs (A02, C01, C02), Riverpod providers (config, logger, locale, comfort settings), global error handlers, PII-free logger, crash reporter interface (no-op, **[Assumption – pending D31]**).

## Tests and screenshots

```
flutter test                    # widget tests + golden tests
flutter test --update-goldens   # regenerate test/goldens/*.png
```

Golden files: `test/goldens/BK-029_home_<ar|en>_<device>_<portrait|landscape>.png` for the device matrix of CLAUDE.md section 9, at 2x pixel ratio, with the real Cairo font and the logo.

## Planned modules

Folders are created when coding starts, after Gate G1.

| Module | Name (ar / en) | Status |
| --- | --- | --- |
| `modules/skill_building/` | تنمية المهارات / Skill Building (D9) – child activities and games | Planned (MVP) |
| `modules/parent/` | Parent area: progress, home activities, specialist notes | Planned (MVP, per brief section 7) |
| `modules/communication/` | Communication with parents | Future (D10) |

Roles inside the app: child, parent, specialist. Access between roles on a shared device: see D11 (open).
Orientation per module/role: see D8 (open); the home screen supports portrait and landscape for now.

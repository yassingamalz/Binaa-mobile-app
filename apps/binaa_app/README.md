# apps/binaa_app – Binaa app

The single Binaa app for phone and tablet (D10: one modular app, features by role). Platforms: Android, iOS, web.

Current state (BK-029, Gate G0 starter): one home screen with the logo, the app title, a welcome line, the تنمية المهارات / Skill Building tile (shows a "coming soon" message) and an Arabic / English switch. Arabic (RTL) is the default.

- Strings: `packages/l10n` · colours, spacing, font, theme: `packages/design_system`.
- Bundle id / application id: `com.binaacenter.mobile` (D21, user 2026-12-22); fixed after the first store upload.
- Logo: `assets/brand/logo.jpg` (copy of the repository logo; raster with black background until the vector logo arrives, AR-001).

## Run and flavors (BK-037)

```
flutter run                     # dev
flutter run --flavor staging --dart-define-from-file=config/staging.json   # or prod
```

- Flavors `dev` / `staging` / `prod` from `BINAA_FLAVOR` (no define = `dev`); non-secret values only in `config/*.json` (backend URL and public anon key stay empty until the Supabase projects exist).
- Application ID per flavor (`.dev`, `.staging` suffix) in `lib/src/app/config/app_config.dart`, applied by the Android product flavors (`android/app/build.gradle.kts`) and the iOS schemes (BK-081). Give `--flavor` and the config file of the same flavor: a mismatch stops the build.
- Release builds, signing and the store checklist: [`docs/release.md`](../../docs/release.md).
- Foundations in `lib/src/app/`: go_router routes named after the sitemap IDs (A02, C01, C02), Riverpod providers (config, logger, locale, comfort settings), global error handlers, PII-free logger, crash reporter interface (no-op, **[Assumption – pending D31]**).

## Tests and screenshots

```
flutter test                    # widget tests + golden tests
flutter test --update-goldens   # regenerate test/goldens/*.png
flutter test integration_test/smoke_test.dart --no-uninstall -d <device id>   # smoke test on a device or emulator (BK-081)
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

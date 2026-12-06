# packages/

Shared Dart/Flutter packages, managed with Melos (see root `pubspec.yaml`). `design_system` (benaa_design_system) and `l10n` (benaa_l10n) have a starter implementation (BK-029); the others have no code yet.

| Package | Purpose |
| --- | --- |
| `design_system/` | Theme and tokens from the logo palette, RTL-aware widgets |
| `l10n/` | ARB files, Arabic (default) and English |
| `core_models/` | Child, skill, activity, session, result |
| `game_engine/` | Engine contract, runner, scoring, hints |
| `engines/` | One sub-package per game engine |
| `data/` | API client, offline cache, sync (D1, D4) |

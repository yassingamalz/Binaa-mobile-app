# core_models (`benaa_core_models`)

Shared pure-Dart domain models for the Benaa app, the dashboard, the game
engines and the content tools (BK-035). No Flutter import, no runtime
dependency, no dependency on other repository packages
(docs/12-architecture.md 5.2).

## Contents

| Area | Types | Source |
| --- | --- | --- |
| IDs | `SkillId`, `DomainCode`, `EngineId`, `ActivityId`, `ContentSetId` | docs/03 §2, docs/11 11.4, docs/17 |
| Enums | `ResultSource`, `PlayContext`, `AppRole`, `ReviewStatus`, `AssignmentPlace`, `AssignmentStatus`, … (wire values = Postgres values) | docs/11 11.1–11.6 |
| Roles | `AppRole` (database), `ClientRole` (adds `child_on_device`, not a database principal) | docs/11 §3, D22 |
| Child | `Child`, `ChildComfortSettings` (D33), `ChildAccommodations` (D16) | docs/11 11.2 |
| People | `Membership` | docs/11 11.1 |
| Content | `Skill`, `ActivityVersion`, `ActivityVersionSkill` | docs/11 11.4 |
| Plans | `Plan`, `Goal`, `Assignment`, `LocalizedText` | docs/11 11.5 |
| Results | `ResultEvent`, `TargetSkills`, `TrialResultPayload`, `ResponseTimes` | docs/04 2.5, docs/11 10 |
| Other sources | `ParentReport`, `Observation` | docs/11 §7 |

## Conventions

- Models are immutable, validate in their constructor, and implement `==` /
  `hashCode`. JSON maps (`config`, `payload`, `overrides`) are deep
  unmodifiable copies compared by value.
- Invalid data throws `ModelValidationException` (a `FormatException`) that
  names the model and the JSON key, never the value of a free-text field.
- Table models use the snake_case column names of docs/11 as JSON keys.
  `fromJson` requires `not null` columns without a default, applies the DDL
  constant default when a column with a default is absent, and accepts
  nullable columns as absent or null.
- `ResultEvent` uses the camelCase wire format of the engine contract
  (docs/04 2.5) with type-specific fields in `payload` (docs/11 10.2).
- Timestamps are stored in UTC; calendar dates (`date` columns) are UTC
  midnight and serialized as `YYYY-MM-DD`.
- `toString()` prints IDs only, so models with child data or staff free text
  are safe in logs (docs/12 6.6).

## Checks

```sh
dart analyze --fatal-infos
dart format --output=none --set-exit-if-changed .
dart test
```

# content

Activity content, per D17 (option B): one shared JSON config per exercise, plus per-locale text and audio (`ar`, `en`) referenced from that config, so the two languages never drift apart. New exercises are added here, not in code (D28). Layout and manifests: see `docs/17-content-production.md`. Sample library: three fictional draft activities and one content set (BK-053); placeholder pictures and silent audio, never released.

## Validator

Check the library before every commit (BK-053):

```sh
dart run benaa_content:validate                  # exit 0 = valid
dart run benaa_content:validate --fill-manifests # after adding or changing an asset file
```

Files (schemas in `packages/content/schemas/v1/`):

| File | Holds |
| --- | --- |
| `shared/activities/<ACT-ID>.json` | Locale-neutral config: engine, skills, parameters, content set, review status |
| `shared/activities/<ACT-ID>.manifest.json` | Instruction audio of the activity (origin, licence, TTS flag) |
| `<locale>/activities/<ACT-ID>.json` | Objective, instruction text and audio, specialist notes, parent guidance |
| `shared/content-sets/<CS-ID>.json` and `.manifest.json` | Items, pictures, sounds, tags, bins; manifest of all their files |
| `<locale>/content-sets/<CS-ID>.json` | Item and category labels and spoken words |
| `budgets.json` | Asset budgets (NFR-PERF-05); null = not set yet |

The three sample activities (`ACT-MEM-0001`, `ACT-SRT-0001` – Arabic only –, `ACT-SND-0001`) and `CS-STARTER-01` are fictional drafts for the validator and the engines. Their pictures are grey placeholder boxes and their audio is generated silence flagged as TTS and `placeholder`, so they cannot leave `draft`. Parameter values are illustrative, not clinical settings; levels, criteria and approval come from the clinical owner (D6).

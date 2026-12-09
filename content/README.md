# content

Activity content, per D17 (option B): one shared JSON config per exercise, plus per-locale text and audio (`ar`, `en`) referenced from that config, so the two languages never drift apart. New exercises are added here, not in code (D28). Layout and manifests: see `docs/17-content-production.md`. No content yet.

## Layout (D17, docs/17-content-production.md §7.1)

```
content/
  shared/activities/<activityId>.json      locale-neutral config (catalog §2.2)
  shared/content-sets/<contentSetId>.json  items, tags, picture refs (§2.3)
  ar/activities/<activityId>.json          Arabic texts; a text that changes with the child is {"boy": …, "girl": …}
  ar/content-sets/<contentSetId>.json      Arabic item names
  ar/audio/…                               Arabic audio
  en/…                                     the same in English
```

First content (D71, 2026-12-09): `ACT-ODD_SHAPE-0001` and `ACT-ODD_COLOR-0001` (engine `ENG.ODD_ONE_OUT`) on `CS-SHAPES-01` (shapes drawn in code). Both are **demo drafts**: hint levels, attempts and trial counts are placeholders for the specialists (D6), not clinical settings.

The app plays a copy of this folder bundled in `apps/benaa_app/assets/content/` (`tool/content/bundle.py`); a test fails when the copy differs from this folder.


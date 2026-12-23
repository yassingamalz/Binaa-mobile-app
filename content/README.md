# content

Activity content, per D17 (option B): one shared JSON config per exercise, plus per-locale text and audio (`ar`, `en`) referenced from that config, so the two languages never drift apart. New exercises are added here, not in code (D28). Layout: see `docs/17-content-production.md`.

## Layout (D17, docs/17-content-production.md §7.1)

```
content/
  shared/activities/<activityId>.json      locale-neutral config (catalog §2.2)
  shared/content-sets/<contentSetId>.json  items, tags, picture refs (§2.3)
  ar/activities/<activityId>.json          Arabic texts; a text that changes with the child is {"boy": …, "girl": …}
  ar/content-sets/<contentSetId>.json      Arabic item names
  ar/audio/…                               Arabic audio
  en/…                                     the same in English
  manifest.json                            one entry per picture and audio file (BK-115)
```

`manifest.json` is written by `python3 tool/content/manifest.py`: size, `sha256` and picture size come from the file; `origin`, `licence`, `aiGenerated` and, for audio, `audioOrigin` (`recorded` or `tts`) are written by people and kept when the script runs again. Run the script after adding, changing or removing a picture or an audio file; the validator fails when the manifest and the files differ. Activities that use `tts` audio stay `draft` (D18, NFR-CONT-04). The manifest is not copied into the app.

`topic` (BK-143, optional) of an activity says what the game is about (`animals`, `birds`, `transport`…; list in `docs/04-game-engine-catalog.md` §2.2). A world with many games (today `COG` and `VIS`) shows its topics first, so a new activity of these worlds needs one.

First content (D71, 2026-12-09): `ACT-ODD_SHAPE-0001` and `ACT-ODD_COLOR-0001` (engine `ENG.ODD_ONE_OUT`) on `CS-SHAPES-01` (shapes drawn in code). Both are **demo drafts**: hint levels, attempts and trial counts are placeholders for the specialists (D6), not clinical settings.

The app plays a copy of this folder bundled in `apps/binaa_app/assets/content/` (`tool/content/bundle.py`); a test fails when the copy differs from this folder.


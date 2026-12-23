# Voices of the questions and instructions (BK-119)

Draft voices (D18: text-to-speech for drafts, a recorded voice before release). To be generated in a cloud environment that has `GEMINI_API_KEY` as an environment variable (user, 2026-12-22: "LE VOCE LI FACCIAMO DAL CLOUD ENV"). The key is never written to a file, a log or a commit.

| File | Content |
| --- | --- |
| `build_script.py` | The spoken texts. Writes `voices.json` from them and from the paths declared in `content/` |
| `voices.json` | Every missing clip: path under `content/`, language, exact text to speak |
| `voices.py` | Generates the clips and checks them by transcription |
| `report.json` | Every attempt with what was heard; `accepted` is the take in `content/`, `redo` the reason for another attempt |
| `apply.py` | Copies the accepted clips to `content/` and declares the instructions |

**Language rule (BK-125):** the screen shows Modern Standard Arabic, the voice speaks Egyptian Arabic. Do not "correct" one from the other.

## What changed while generating (2026-12-22)

- **No prefix.** The voice read "Say excitedly in Egyptian Arabic" aloud (L23) and one transcription model did not report it. Egyptian Arabic is now asked for with `languageCode: ar-EG`. The user heard 5 samples made this way and approved them.
- **Three listeners.** Two transcription models for the words, one for the phonetic endings; doubtful clips were heard by four phonetic listeners. A transcription is not a listening test: the last check is a person.
- **Two voice models.** `gemini-3.8-flash-tts` allows 100 requests a day on this key, so 63 new clips and the redone ones come from `gemini-3.8-flash-lite-tts` (same voice names; average loudness within 0.5 dB). The user asked to go on with the same or a similar model. `voice` in `report.json` names the model of each attempt.
- **Result.** All 158 clips accepted. The user heard and approved `emotion_calm_girl` and `cmd_cat_girl` ("Vanno bene"); `cmd_car_girl`, accepted on its third attempt, should be heard.
- **Spending cap.** Work stopped for a while when the Google project reached its monthly spending cap.
- To go on: `python voices.py <folder>` with `report.json` copied into the folder (clips already in it are skipped; `--redo <file>` for a new attempt), then `python apply.py <folder>` from the repository root.

## Steps

1. Run `build_script.py` again: it leaves out question words that already exist.
2. Generate each clip as in `../2026-12-21_bk056_words/generate.py`: Arabic voice Laomedeia with the Egyptian prefix, English voice Puck without a prefix (L23), silence trimmed, mp3.
3. Check each clip as in `../2026-12-21_bk056_words/check.py`: the transcription must match the text word for word, no spoken prefix, feminine endings right in the `_girl` clips. At most 3 attempts per clip; list the ones that still fail.
4. Copy the good clips to their paths in `content/`. Question words are already declared. For instructions add `audio` and `audioGirl` in `instructions` of each activity listed in `voices.json` (see `ACT-ODD_SHAPE-0001`), also for `reuse`, and raise the activity version.
5. Add `assets/content/ar/audio/words/` and `assets/content/en/audio/words/` to `apps/binaa_app/pubspec.yaml` (and the dashboard if its preview plays them), then run `tool/content/manifest.py` (mark the origin `tts`), `tool/content/bundle.py`, `tool/bundle_content.py`, `tool/content/review_list.py` and `tool/content/validate.py --base origin/main`.
6. An activity with all its words recorded in a language appears again for a child playing alone. Check that the feelings world comes back, and regenerate the reference pictures that change.

Not included: the 36 picture words of `../2026-12-21_bk056_words/`, and the pages of the story, which the engine cannot play yet.

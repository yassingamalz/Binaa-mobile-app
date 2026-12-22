# Voices of the questions and instructions (BK-119)

Draft voices (D18: text-to-speech for drafts, a recorded voice before release). To be generated in a cloud environment that has `GEMINI_API_KEY` as an environment variable (user, 2026-12-22: "LE VOCE LI FACCIAMO DAL CLOUD ENV"). The key is never written to a file, a log or a commit.

| File | Content |
| --- | --- |
| `build_script.py` | The spoken texts. Writes `voices.json` from them and from the paths declared in `content/` |
| `voices.json` | Every missing clip: path under `content/`, language, exact text to speak |

**Language rule (BK-125):** the screen shows Modern Standard Arabic, the voice speaks Egyptian Arabic. Do not "correct" one from the other.

## Steps

1. Run `build_script.py` again: it leaves out question words that already exist.
2. Generate each clip as in `../2026-12-21_bk056_words/generate.py`: Arabic voice Laomedeia with the Egyptian prefix, English voice Puck without a prefix (L23), silence trimmed, mp3.
3. Check each clip as in `../2026-12-21_bk056_words/check.py`: the transcription must match the text word for word, no spoken prefix, feminine endings right in the `_girl` clips. At most 3 attempts per clip; list the ones that still fail.
4. Copy the good clips to their paths in `content/`. Question words are already declared. For instructions add `audio` and `audioGirl` in `instructions` of each activity listed in `voices.json` (see `ACT-ODD_SHAPE-0001`), also for `reuse`, and raise the activity version.
5. Add `assets/content/ar/audio/words/` and `assets/content/en/audio/words/` to `apps/binaa_app/pubspec.yaml` (and the dashboard if its preview plays them), then run `tool/content/manifest.py` (mark the origin `tts`), `tool/content/bundle.py`, `tool/bundle_content.py`, `tool/content/review_list.py` and `tool/content/validate.py --base origin/main`.
6. An activity with all its words recorded in a language appears again for a child playing alone. Check that the feelings world comes back, and regenerate the reference pictures that change.

Not included: the 36 picture words of `../2026-12-21_bk056_words/`, and the pages of the story, which the engine cannot play yet.

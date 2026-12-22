# Picture words (BK-056, BK-119)

- `words.json`: the 36 words and the instruction (text by Codex CLI, 2026-12-21).
- `voices.json`: the 75 clips. Three attempts used vowel marks for cat, train, airplane, grapes and bicycle.
- `report.json`: every attempt, its transcriptions, the voice model and the accepted take.
- Made with `../2026-12-22_question_voices/voices.py <out> --plan voices.json` and `apply.py <out> voices.json`.

**Result (2026-12-22):** 72 of 75 accepted. Still failing after 3 attempts, Arabic only:

| Word | Heard as |
| --- | --- |
| قطة (cat) | sitta (six), qitta |
| قطر (train) | Qatar, khatar (danger) |
| طيارة (airplane) | not clear, once sayyara (car) |

A word needs both languages to be in the game, so these three are not in `CS-WORDS-01`; their English clips are in `waiting/`.
Note: `apply.py` copies every accepted clip, these three included.

Hear first: عجلة, كباية, عصفورة, عنب, جاكت, كاب. The checkers often took these short words for another language.

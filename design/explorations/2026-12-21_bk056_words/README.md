# Picture words (BK-056, BK-119)

- `words.json`: the 36 words and the instruction (text by Codex CLI, 2026-12-21).
- `voices.json`: the 75 clips. Grapes and bicycle use vowel marks.
- `report.json`: every attempt, its transcriptions, the voice model and the accepted take.
- Made with `../2026-12-22_question_voices/voices.py <out> --plan voices.json` and `apply.py <out> voices.json`.

**Result (2026-12-22):** all 75 accepted. قطة, قطر and طيارة failed 3 attempts with the lighter models; the user asked for another try, and the first take of the approved model (`gemini-3.8-flash-tts`) was good. It says قطة and قطر the Cairene way, with a glottal stop for ق.

Hear first: قطر, قطة, عجلة, كباية, عصفورة, عنب, جاكت, كاب. The checkers often took these short words for another language.

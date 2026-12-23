# Feedback voices without the spoken instruction (BK-126)

The user heard the style instruction for the voice model in "bravo" (2026-12-22). A check of every bundled clip (transcription by three models, and length against text) found it in eight Arabic clips: `praise`, `instr_odd_one_out`, `instr_match_identical` and `instr_sort_color`, each for boy and girl. They came from the time when a prefix asked for the accent (L23).

| File | Content |
| --- | --- |
| `voices.json` | The clips of this round: path, language, exact text |
| `report.json` | Every attempt with what was heard and the voice model used |

- Method as in `../2026-12-22_question_voices/`: no prefix, Egyptian Arabic through `languageCode: ar-EG`. Voices Laomedeia (Arabic) and Puck (English).
- When the daily limit of the first model was reached, the lite model of the same family was used; `voice` in the report names it.
- `instr_odd_one_out_girl` is the old clip with the spoken instruction cut off (from 2.75 s): both daily limits were reached. Generate it again (BK-134).
- Not generated for the same reason: English `praise_3`, text "Wonderful! You did it!" (BK-134). Then raise the English count in `feedbackVoiceVariants`.
- `apps/binaa_app/test/bk126_voice_clips_test.dart` fails when a clip is much longer than its text.
- Not verified: listening by a person.

# BK-110 – Arabic rotate-phone voice for a girl (2026-12-09)

Decision D70 (user, 2026-12-09, interactive answer): "Text and voice (Recommended)".

- Sentence (Egyptian Arabic, as the boy clip of BK-109, sentence 1, made feminine):
  «يلّا يا بطلة! لِفّي التليفون علشان نبدأ نلعب!»
- Voice Laomedeia, model `gemini-3.8-flash-tts`, prompt prefix "Say excitedly in Egyptian Arabic:" (same as the boy clip).
- Script: `generate_girl_clip.py` (3 takes). Checks: `../2026-12-08_rotate_phone/voice/strict.py` (word-by-word transcript) and `phonetic.py` (Latin transliteration, asks for the feminine endings).

| Take | Duration | Transcript (Arabic) | Phonetic, 3 runs |
| --- | --- | --- | --- |
| 1 | 6.1 s | يلا يا بطل! لف التليفون علشان نبدا نلعب | batal/liff, batala/liffi, batala/liffi – not stable |
| 2 | 5.7 s | يلا يا بطل! لف التليفون عشان نبدا نلعب | batala/liffi ×3 |
| 3 | 3.2 s | يلا يا بطل، لف التليفون علشان نبدا نلعب | batala/liffi ×3 – **used** |

The Arabic transcript writes «بطل / لف» for every take, also for the girl clip in the app: the transcriber normalises to the masculine. The phonetic check hears «batala … liffi» on takes 2 and 3 every time. No English words (no prefix read aloud) in any take.

In the app: `apps/benaa_app/assets/audio/ar/rotate_phone_girl.mp3` (take 3, silence trimmed, loudness −16.5 LUFS; boy clip −15.9 LUFS). English is the same words for a girl: `en/rotate_phone_girl.mp3` is a copy of `en/rotate_phone.mp3`.

Final check: the user's ear (L23).

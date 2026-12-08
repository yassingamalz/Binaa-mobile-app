# Voice samples for A-ROTATE (2026-12-08)

Asked by the user (2026-12-08): a lively voice that gives emotion to the child,
"giriamo il telefono per iniziare a giocare, campione". Generated with the
Gemini API, model `gemini-3.8-flash-tts`, prompt "Say excitedly in Egyptian
Arabic: <sentence>" / "Say excitedly: <sentence>". Script:
`../generate_voice_samples.py`. Every clip was transcribed with
`gemini-3.5-flash` to check that it says only the sentence (three clips that
also read the instruction or changed a word were generated again).

Sentences (Egyptian Arabic, as D49 asks for the audio):
1. «يلّا يا بطل! لِفّ التليفون علشان نبدأ نلعب!» – "Come on, champion! Turn your phone to start playing!"
2. «جاهز يا بطل؟ لِفّ الموبايل كده… ويلّا نلعب!» – "Ready, champ? Turn your phone sideways, and let's play!"
3. «برافو عليك! لِفّ التليفون على جنبه، ويلّا نبدأ اللعب يا بطل!» – "Great job! Now turn your phone, superstar, and let's start the game!"

Voices (Google's descriptions, not checked by ear): Puck – upbeat, Fenrir –
excitable, Laomedeia – upbeat, Leda – youthful.

Files: `<lang>_phrase<N>_<voice>.mp3` (one sentence), `listen/<lang>_<voice>_3_phrases.mp3`
(the three sentences one after the other, for listening).

Status: the user chose Laomedeia for Arabic and Puck for English (D64); sentence 1 used until the user names one. In the app: apps/benaa_app/assets/audio/<ar|en>/rotate_phone.mp3.

# Missing recordings (BK-134)

**Done on 2026-12-23.** All clips of this list are in `content/` and in the app: 110 of `voices.json` (written by `build_script.py`) and 12 of `voices_story.json`. `report.json` and `report_story.json` hold every attempt and what was heard; `accepted` is the take in use.

- First 98 clips: `gemini-3.8-flash-tts`; then its daily limit was reached and `gemini-3.8-flash-lite-tts` made the others (same voice names).
- A few clips are marked `DIFF` but accepted: the difference is only in how the listener wrote the word (colour / color, single Arabic words written in Latin letters). The phonetic listener confirmed them where it could.
- English "beak" alone was heard as "speak" or "peak" three times; the clip says "the beak".
- `instr_routine_evening_girl` says "خطواتك" (your steps) instead of "خطوات": same meaning, kept.
- The voice service slowed the requests near the monthly spending cap of the project.
- `function_sweep`: the user heard it and found "بنكنس" wrong; of three new recordings the user chose "بننضّف الأرض بإيه؟".
- **To be heard by a person first:** `function_iron_clothes`, `function_bathe`, `body_beak` and `instr_routine_evening_girl` (Arabic), `body_beak` (English).

The list below is what was missing before.

Egyptian wording [Suggestion], to be checked by a native speaker. Method: `design/explorations/2026-12-22_question_voices/`, without a style prefix, every clip checked by transcription.

## Missing recordings: 10 instructions, 30 files
Each needs `content/ar/audio/instr/<name>.mp3`, `content/ar/audio/instr/<name>_girl.mp3` and `content/en/audio/instr/<name>.mp3`. Until then the text shows and the games are playable.

New with BK-131 (screen text boy / girl | English). The Egyptian wording is my proposal [Suggestion], to be checked by a native speaker:
- instr_bubbles_this_fruit: فرقع / فرقعي الفقاعات التي فيها هذه الفاكهة | Pop the bubbles with this fruit. Egyptian: فرقع / فرقعي الفقاقيع اللي فيها الفاكهة دي
- instr_build_dress_order: البس / البسي بالترتيب: ماذا نلبس أولًا؟ | Get dressed in order. What goes on first? Egyptian: البس / البسي بالترتيب: نلبس إيه الأول؟
- instr_build_bedtime: اختر / اختاري ملابس النوم | Choose the clothes for bed. Egyptian: اختار / اختاري هدوم النوم
- instr_routine_evening: رتّب خطوات المساء، وابدأ بأول خطوة / رتّبي … وابدئي … | Put the evening steps in order, starting with the first. Egyptian: رتّب خطوات بالليل، وابدأ بأول خطوة / رتّبي … وابدئي …
- instr_routine_hands: رتّب خطوات غسل اليدين، وابدأ بأول خطوة / رتّبي … وابدئي … | Put the steps of washing hands in order, starting with the first. Egyptian: رتّب خطوات غسيل الإيدين، وابدأ بأول خطوة / رتّبي … وابدئي …

Still missing from BK-130: instr_bubbles_animals, instr_build_steps, instr_build_dress, instr_coloring_model, instr_coloring_free (also used by the new COLORING-0004).

No picture file is missing.

## Missing recordings: 22 files
Egyptian wording is my proposal [Suggestion], to be checked by a native speaker.

Instructions (`content/ar/audio/instr/<id>.mp3`, `<id>_girl.mp3`, `content/en/audio/instr/<id>.mp3`); the games play without them, the text shows:
| Id | Screen boy / girl | Egyptian boy / girl | English |
| --- | --- | --- | --- |
| instr_bubbles_birds | فرقع / فرقعي الفقاعات التي فيها طيور | فرقع الفقاقيع اللي فيها طيور / فرقعي الفقاقيع اللي فيها طيور | Pop the bubbles with birds |
| instr_build_body | اختر أجزاء الجسم وركّبها / اختاري أجزاء الجسم وركّبيها | اختار أجزاء الجسم وركّبها / اختاري أجزاء الجسم وركّبيها | Choose the parts of the body and put them on |

Words (`content/ar/audio/words/<id>.mp3`, `content/en/audio/words/<id>.mp3`), the same for boy and girl. The two hidden games appear by themselves when their words are there:
| Id | Screen | Egyptian | English |
| --- | --- | --- | --- |
| body_head | الرأس | الراس | head |
| body_ears | الأذنان | الودان | ears |
| body_legs | الأرجل | الرجلين | legs |
| body_tail | الذيل | الديل | tail |
| body_eyes | العينان | العينين | eyes |
| body_beak | المنقار | المنقار | beak |
| body_wing | الجناح | الجناح | wing |
| body_feather | الريشة | الريشة | feather |

SOUND_WORD-0101 needs head, ears, legs, tail, eyes. AUDIO_INSTRUCTIONS-0101 needs beak, wing, legs, feather.

## Missing recordings
Instruction: content/ar/audio/instr/instr_build_vehicle.mp3 and instr_build_vehicle_girl.mp3, content/en/audio/instr/instr_build_vehicle.mp3
- Screen: ركّب أجزاء المركبة مثل الصورة / ركّبي أجزاء المركبة مثل الصورة
- Egyptian proposal: ركّب أجزاء العربية أو المركب أو الطيارة زي الصورة / ركّبي أجزاء العربية أو المركب أو الطيارة زي الصورة
- English: Put the parts on, like the picture

Words: content/{ar,en}/audio/words/<id>.mp3, the same for boy and girl.

| id | Screen text | Egyptian voice (proposal) | English |
|---|---|---|---|
| function_wash_hands | بأي شيء نغسل أيدينا؟ | بنغسل إيدينا بإيه؟ | What do we wash our hands with? |
| function_dry_hands | بأي شيء نجفف أيدينا؟ | بننشّف إيدينا بإيه؟ | What do we dry our hands with? |
| function_comb_hair | بأي شيء نمشط شعرنا؟ | بنسرّح شعرنا بإيه؟ | What do we comb our hair with? |
| function_bathe | أين نستحم؟ | بنستحمّى فين؟ | Where do we have a bath? |
| function_keep_cold | أين نحفظ الطعام باردًا؟ | بنحط الأكل فين عشان يفضل ساقع؟ | Where do we keep food cold? |
| function_cook | على أي شيء نطبخ الطعام؟ | بنطبخ الأكل على إيه؟ | What do we cook food on? |
| function_wash_clothes | ما الذي يغسل الملابس؟ | إيه اللي بيغسل الهدوم؟ | What washes our clothes? |
| function_iron_clothes | بأي شيء يكوي الكبار الملابس؟ | الكبار بيكووا الهدوم بإيه؟ | What do grown-ups iron clothes with? |
| function_fan_air | ما الذي يحرّك الهواء في الحر؟ | إيه اللي بيحرّك الهوا في الحر؟ | What moves the air when it is hot? |
| function_watch | على أي شيء نشاهد الكرتون؟ | بنتفرّج على الكرتون على إيه؟ | What do we watch cartoons on? |
| function_light | ما الذي يضيء الغرفة؟ | إيه اللي بينوّر الأوضة؟ | What lights up the room? |
| function_sweep | بأي شيء نكنس الأرض؟ | بنكنس الأرض بإيه؟ | What do we sweep the floor with? |
| home_fridge | ثلاجة | تلاجة | Fridge |
| home_cooker | موقد | بوتاجاز | Cooker |
| thing_pillow | وسادة | مخدة | Pillow |
| home_wardrobe | خزانة ملابس | دولاب | Wardrobe |
| home_soap | صابون | صابون | Soap |
| home_towel | منشفة | فوطة | Towel |
| home_comb | مشط | مشط | Comb |
| thing_tv | تلفاز | تليفزيون | Television |
| home_sofa | أريكة | كنبة | Sofa |
| home_washing_machine | غسالة | غسالة | Washing machine |
| home_fan | مروحة | مروحة | Fan |
| thing_broom | مكنسة | مكنسة | Broom |
| home_key | مفتاح | مفتاح | Key |

Already recorded: function_brush_teeth and the names of spoon, bed, toothbrush, chair, lamp.

## Older
- English `praise_3`: "Wonderful! You did it!"
- Arabic `instr_odd_one_out_girl`: generate again (one clip was cut by hand)
- Pages of `ACT-STORY-0001`; the story engine must also read them aloud

"""BK-119 – writes voices.json: every recording the activities still need.

The text on screen is Modern Standard Arabic (BK-125); the voice speaks
Egyptian Arabic (D18, D49), so the spoken text is written here and not read
from content/. English is spoken as written on screen.
Usage (from the repository root): python3 design/explorations/2026-12-22_question_voices/build_script.py
"""
import glob
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))

# Question words (promptAudio): key -> spoken Egyptian text, (boy, girl) when
# the child is addressed.
WORDS = {
    "cmd_cup": ("المس الكوباية!", "المسي الكوباية!"),
    "cmd_car": ("المس العربية!", "المسي العربية!"),
    "cmd_cat": ("المس القطة!", "المسي القطة!"),
    "cause_bed": "الولد راح سريره الدافي. حاسس بإيه؟",
    "cause_strawberry": "البنت خدت فاكهتها المفضلة. حاسّة بإيه؟",
    "cause_dog": "كلب كبير بيهوهو بصوت عالي على الولد. حاسس بإيه؟",
    "cause_airplane": "طيارة طارت فجأة قريب فوق البنت. حاسّة بإيه؟",
    "colour_purple": "بنفسجي",
    "colour_orange": "برتقالي",
    "colour_green": "أخضر",
    "colour_blue": "أزرق",
    "emotion_happy": ("سعيد", "سعيدة"),
    "emotion_sad": ("حزين", "حزينة"),
    "emotion_angry": ("غاضب", "غاضبة"),
    "emotion_scared": ("خايف", "خايفة"),
    "emotion_surprised": ("متفاجئ", "متفاجئة"),
    "emotion_calm": ("هادي", "هادية"),
    "function_drink": "بنشرب من إيه؟",
    "function_eat": "بناكل بإيه؟",
    "function_sleep": "بننام على إيه؟",
    "function_sit": "بنقعد على إيه؟",
    "function_brush_teeth": "بنغسل سناننا بإيه؟",
    "social_sad_prompt": ("صاحبك زعلان. هتعمل إيه؟", "صاحبك زعلان. هتعملي إيه؟"),
    "social_sad_ask": "بسأله: مالك؟",
    "social_sad_laugh": "بضحك عليه.",
    "social_sad_leave": "بسيبه وبمشي.",
    "social_scared_prompt": ("صاحبتك خايفة من الضلمة. هتعمل إيه؟", "صاحبتك خايفة من الضلمة. هتعملي إيه؟"),
    "social_scared_stay": "بقعد معاها.",
    "social_scared_tease": "بتريق عليها.",
    "social_scared_dark": "بطفي النور.",
    "social_drawing_prompt": ("صاحبتك بتوريك رسمتها. هتعمل إيه؟", "صاحبتك بتوريكي رسمتها. هتعملي إيه؟"),
    "social_drawing_nice": "بقول: حلوة!",
    "social_drawing_ugly": "بقول: وحشة!",
    "social_drawing_ignore": "مش ببص لها.",
}

# Instructions: clip name -> (activities, boy, girl).
INSTRUCTIONS = {
    "instr_audio_instructions": (["AUDIO_INSTRUCTIONS-0001"], "اسمع والمس الصورة الصح!", "اسمعي والمسي الصورة الصح!"),
    "instr_cause_effect": (["CAUSE_EFFECT-0001"], "بُصّ، واختار إيه اللي هيحصل بعد كده!", "بُصّي، واختاري إيه اللي هيحصل بعد كده!"),
    "instr_color_find": (["COLOR_FIND-0001"], "دوّر على اللون ده!", "دوّري على اللون ده!"),
    "instr_compare_size": (["COMPARE_SIZE-0001"], "المس أكبر واحدة!", "المسي أكبر واحدة!"),
    "instr_counting": (["COUNTING-0001"], "عِدّ، وبعدين المس الرقم!", "عِدّي، وبعدين المسي الرقم!"),
    "instr_drag_puzzle": (["DRAG_PUZZLE-0001"], "ركّب القطع عشان تكمّل الصورة!", "ركّبي القطع عشان تكمّلي الصورة!"),
    "instr_emotion_face": (["EMOTION_FACE-0001", "EMOTION_FACE-0002"], "اختار الوش المناسب!", "اختاري الوش المناسب!"),
    "instr_hidden_objects": (["HIDDEN_OBJECTS-0001"], "دوّر في الصورة على الحاجات اللي في الشريط!", "دوّري في الصورة على الحاجات اللي في الشريط!"),
    "instr_match_object": (["MATCH_OBJECT-0001"], "دوّر على الصورة اللي زيّها بالظبط!", "دوّري على الصورة اللي زيّها بالظبط!"),
    "instr_match_related": (["MATCH_RELATED-0001"], "اختار الحاجة اللي بتمشي مع الصورة دي!", "اختاري الحاجة اللي بتمشي مع الصورة دي!"),
    "instr_maze": (["MAZE-0001"], "خُد الأرنب للجزرة!", "خُدي الأرنب للجزرة!"),
    "instr_memory": (["MEMORY_ANIMAL-0001", "MEMORY_FRUIT-0001", "MEMORY_SHAPE-0001"], "دوّر على كل اتنين زي بعض!", "دوّري على كل اتنين زي بعض!"),
    "instr_missing_part": (["MISSING_PART-0001"], "دوّر على القطعة اللي بتكمّل الصورة!", "دوّري على القطعة اللي بتكمّل الصورة!"),
    "instr_object_function": (["OBJECT_FUNCTION-0001"], "المس الصورة الصح!", "المسي الصورة الصح!"),
    "instr_repeat_sequence": (["REPEAT_SEQUENCE-0001"], "بُصّ على الصور وهي بتنوّر، وبعدين المسها بنفس الترتيب!", "بُصّي على الصور وهي بتنوّر، وبعدين المسيها بنفس الترتيب!"),
    "instr_routine_order": (["ROUTINE_ORDER-0001"], "رتّب خطوات الصبح، وابدأ بأول خطوة!", "رتّبي خطوات الصبح، وابدئي بأول خطوة!"),
    "instr_rule_switch": (["RULE_SWITCH-0001"], "رتّب حسب القاعدة اللي فوق. القاعدة هتتغيّر!", "رتّبي حسب القاعدة اللي فوق. القاعدة هتتغيّر!"),
    "instr_sentence_builder": (["SENTENCE_BUILDER-0001"], "رتّب الكروت عشان تعمل الجملة!", "رتّبي الكروت عشان تعملي الجملة!"),
    "instr_sequence_complete": (["SEQUENCE_COMPLETE-0001"], "اختار الشكل اللي ييجي بعد كده!", "اختاري الشكل اللي ييجي بعد كده!"),
    "instr_social_choice": (["SOCIAL_CHOICE-0001"], "اختار التصرّف المناسب!", "اختاري التصرّف المناسب!"),
    "instr_sort_basket": (["SORT_CLOTHES_HOME-0001", "SORT_FRUIT_ANIMAL-0001"], "حُطّ كل صورة في السَّلّة بتاعتها!", "حُطّي كل صورة في السَّلّة بتاعتها!"),
    "instr_spot_difference": (["SPOT_DIFFERENCE-0001"], "دوّر على تلات اختلافات بين الصورتين!", "دوّري على تلات اختلافات بين الصورتين!"),
    "instr_story": (["STORY-0001"], "اسمع الحكاية، وبعدين جاوب!", "اسمعي الحكاية، وبعدين جاوبي!"),
    "instr_tap_only": (["TAP_ONLY-0001"], "المس الحيوانات بس!", "المسي الحيوانات بس!"),
    "instr_trace": (["TRACE-0001"], "حُطّ صباعك على النقطة الخضرا، وامشي على الخط!", "حُطّي صباعك على النقطة الخضرا، وامشي على الخط!"),
    "instr_what_is_missing": (["WHAT_IS_MISSING-0001"], "بُصّ على الصور. لما تبقى جاهز، دوّر على الصورة اللي اختفت!", "بُصّي على الصور. لما تبقي جاهزة، دوّري على الصورة اللي اختفت!"),
}
# Same sentence as an existing clip: only declare it, nothing to record.
REUSE = {"instr_odd_one_out": ["ODD_OBJECT-0001", "ODD_OBJECT-0002"]}


def load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def main():
    en = {}
    for path in glob.glob("content/en/activities/*.json") + glob.glob("content/en/content-sets/*.json"):
        for key, value in load(path).items():
            if key in WORDS:
                en[key] = value
    clips, declared = [], set()
    for path in sorted(glob.glob("content/shared/activities/*.json")):
        for locale, words in load(path).get("promptAudio", {}).items():
            for key, files in words.items():
                spoken = WORDS[key]
                boy, girl = spoken if isinstance(spoken, tuple) else (spoken, spoken)
                pairs = [(files["audio"], boy if locale == "ar" else en[key])]
                if "audioGirl" in files:
                    pairs.append((files["audioGirl"], girl if locale == "ar" else en[key]))
                for file, text in pairs:
                    if file not in declared and not os.path.exists("content/" + file):
                        declared.add(file)
                        clips.append({"file": file, "locale": locale, "kind": "word", "text": text})
    for name, (activities, boy, girl) in INSTRUCTIONS.items():
        text = load(f"content/en/activities/ACT-{activities[0]}.json")["instruction"]
        clips += [
            {"file": f"ar/audio/instr/{name}.mp3", "locale": "ar", "kind": "instruction", "text": boy, "activities": activities},
            {"file": f"ar/audio/instr/{name}_girl.mp3", "locale": "ar", "kind": "instruction", "text": girl, "activities": activities},
            {"file": f"en/audio/instr/{name}.mp3", "locale": "en", "kind": "instruction", "text": text, "activities": activities},
        ]
    with open(os.path.join(HERE, "voices.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"clips": clips, "reuse": REUSE}, f, ensure_ascii=False, indent=1)
        f.write("\n")
    words = sum(c["kind"] == "word" for c in clips)
    print(len(clips), "clips:", words, "words,", len(clips) - words, "instructions")


if __name__ == "__main__":
    main()

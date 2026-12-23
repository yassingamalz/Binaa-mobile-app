"""BK-134: writes voices.json, the clips that content/ names and that do not exist yet.
Run from the repository root. Generate with ../2026-12-22_question_voices/voices.py --plan.
The Egyptian texts are proposals, to be heard by a native speaker."""
import json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
# The English "beak" alone was heard as "peak" or "speak" three times: "the beak".
# name: (Arabic boy, Arabic girl or None, English)
INSTR = {
    "bubbles_animals": ("فرقع الفقاقيع اللي فيها حيوانات!", "فرقعي الفقاقيع اللي فيها حيوانات!", "Pop the bubbles with animals!"),
    "bubbles_colour": ("فرقع الفقاقيع اللي باللون ده!", "فرقعي الفقاقيع اللي باللون ده!", "Pop the bubbles of this colour!"),
    "bubbles_birds": ("فرقع الفقاقيع اللي فيها طيور!", "فرقعي الفقاقيع اللي فيها طيور!", "Pop the bubbles with birds!"),
    "bubbles_this_fruit": ("فرقع الفقاقيع اللي فيها الفاكهة دي!", "فرقعي الفقاقيع اللي فيها الفاكهة دي!", "Pop the bubbles with this fruit!"),
    "build_steps": ("ابني زي الصورة، وابدأ من تحت.", "ابني زي الصورة، وابدئي من تحت.", "Build it like the picture. Start at the bottom."),
    "build_dress": ("اختار الهدوم المناسبة للجو.", "اختاري الهدوم المناسبة للجو.", "Choose the clothes for the weather."),
    "build_dress_order": ("البس بالترتيب. نلبس إيه الأول؟", "البسي بالترتيب. نلبس إيه الأول؟", "Get dressed in order. What goes on first?"),
    "build_bedtime": ("اختار هدوم النوم.", "اختاري هدوم النوم.", "Choose the clothes for bed."),
    "build_body": ("اختار أجزاء الجسم وركّبها.", "اختاري أجزاء الجسم وركّبيها.", "Choose the parts of the body and put them on."),
    "build_vehicle": ("ركّب الأجزاء زي الصورة.", "ركّبي الأجزاء زي الصورة.", "Put the parts on, like the picture."),
    "coloring_model": ("لوّن الصورة الكبيرة زي الصغيرة.", "لوّني الصورة الكبيرة زي الصغيرة.", "Colour the big picture like the small one."),
    "coloring_free": ("لوّن زي ما تحب، وبعدين المس علامة الصح.", "لوّني زي ما تحبي، وبعدين المسي علامة الصح.", "Colour it as you like, then touch the tick."),
    "routine_evening": ("رتّب خطوات بالليل، وابدأ بأول خطوة.", "رتّبي خطوات بالليل، وابدئي بأول خطوة.", "Put the evening steps in order, starting with the first."),
    "routine_hands": ("رتّب خطوات غسيل الإيدين، وابدأ بأول خطوة.", "رتّبي خطوات غسيل الإيدين، وابدئي بأول خطوة.", "Put the steps of washing hands in order, starting with the first."),
}
WORDS = {
    "body_head": ("الراس", "head"), "body_ears": ("الودان", "ears"), "body_legs": ("الرجلين", "legs"),
    "body_tail": ("الديل", "tail"), "body_eyes": ("العينين", "eyes"), "body_beak": ("المنقار", "the beak"),
    "body_wing": ("الجناح", "wing"), "body_feather": ("الريشة", "feather"),
    "home_fridge": ("تلاجة", "fridge"), "home_cooker": ("بوتاجاز", "cooker"), "thing_pillow": ("مخدة", "pillow"),
    "home_wardrobe": ("دولاب", "wardrobe"), "home_soap": ("صابون", "soap"), "home_towel": ("فوطة", "towel"),
    "home_comb": ("مشط", "comb"), "thing_tv": ("تليفزيون", "television"), "home_sofa": ("كنبة", "sofa"),
    "home_washing_machine": ("غسالة", "washing machine"), "home_fan": ("مروحة", "fan"),
    "thing_broom": ("مكنسة", "broom"), "home_key": ("مفتاح", "key"),
    "function_wash_hands": ("بنغسل إيدينا بإيه؟", "What do we wash our hands with?"),
    "function_dry_hands": ("بننشّف إيدينا بإيه؟", "What do we dry our hands with?"),
    "function_comb_hair": ("بنسرّح شعرنا بإيه؟", "What do we comb our hair with?"),
    "function_bathe": ("بنستحمّى فين؟", "Where do we have a bath?"),
    "function_keep_cold": ("بنحط الأكل فين عشان يفضل ساقع؟", "Where do we keep food cold?"),
    "function_cook": ("بنطبخ الأكل على إيه؟", "What do we cook food on?"),
    "function_wash_clothes": ("إيه اللي بيغسل الهدوم؟", "What washes our clothes?"),
    "function_iron_clothes": ("الكبار بيكووا الهدوم بإيه؟", "What do grown-ups iron clothes with?"),
    "function_fan_air": ("إيه اللي بيحرّك الهوا في الحر؟", "What moves the air when it is hot?"),
    "function_watch": ("بنتفرّج على الكرتون على إيه؟", "What do we watch cartoons on?"),
    "function_light": ("إيه اللي بينوّر الأوضة؟", "What lights up the room?"),
    "function_sweep": ("بننضّف الأرض بإيه؟", "What do we sweep the floor with?"),
}


def declared():
    found = set()
    for root in ("content/shared/activities", "content/shared/content-sets"):
        for name in os.listdir(root):
            with open(os.path.join(root, name), encoding="utf-8") as f:
                found |= set(re.findall(r'"((?:ar|en)/audio/[^"]+\.mp3)"', f.read()))
    return found


def main():
    texts = {}
    for n, (boy, girl, en) in INSTR.items():
        texts[f"ar/audio/instr/instr_{n}.mp3"] = boy
        texts[f"ar/audio/instr/instr_{n}_girl.mp3"] = girl
        texts[f"en/audio/instr/instr_{n}.mp3"] = en
    for n, (ar, en) in WORDS.items():
        texts[f"ar/audio/words/{n}.mp3"] = ar
        texts[f"en/audio/words/{n}.mp3"] = en
    missing = {f for f in declared() if not os.path.exists("content/" + f)}
    print("named in content/, no text here:", sorted(missing - set(texts)))
    print("text here, not needed:", sorted(set(texts) - missing))
    clips = [{"file": f, "locale": f[:2], "kind": "instr" if "/instr/" in f else "word", "text": t}
             for f, t in texts.items() if f in missing]
    # Again: one was cut by hand, one was never made (the third English "well done").
    clips += [{"file": "ar/audio/instr/instr_odd_one_out_girl.mp3", "locale": "ar", "kind": "instr",
               "text": "دوّري على الحاجة المختلفة، ودوسي عليها!"},
              {"file": "app/en/praise_3.mp3", "locale": "en", "kind": "app", "text": "Wonderful! You did it!"}]
    with open(os.path.join(HERE, "voices.json"), "w", encoding="utf-8") as f:
        json.dump({"clips": clips, "reuse": {}}, f, ensure_ascii=False, indent=1)
    print(len(clips), "clips")


if __name__ == "__main__":
    main()

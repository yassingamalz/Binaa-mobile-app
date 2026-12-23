#!/usr/bin/env python3
"""Specialist review list (D6, docs/18): writes docs/review/specialist-review-list.md
from the JSON of content/, for the clinical specialist who approves the content.

Run from the repository root (Python 3.9+, standard library only):
    python3 tool/content/review_list.py            # write the list
    python3 tool/content/review_list.py --check    # exit code 1 when the committed list is stale

The list only shows what is in the files. A level, criterion, voice or text
that is not there is shown as missing; nothing is filled in, judged or
approved, and content/ is never written. The output has no date and no
machine-dependent text, so the same content always gives the same file.

Skill names come from docs/03-skill-taxonomy.md and game names from
docs/04-game-engine-catalog.md. The text keys and item references inside
engineParams come from the engine rules of validate.py.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
from collections import Counter
from dataclasses import dataclass, field
from typing import Any

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import validate as v  # noqa: E402

OUTPUT = os.path.join("docs", "review", "specialist-review-list.md")
COMMAND = "python3 tool/content/review_list.py"

NOT_SET = "**not set**"
MISSING = "**missing**"
DECISION = "☐ Approve   ☐ Change   ☐ Remove"

# The three gap engines are not in the numbered catalog (docs/04 §6.2).
GAP_ENGINE_NAMES = {
    "ENG.RULE_SWITCH": "Sort, then the rule changes (gap engine #26)",
    "ENG.TAP_ONLY": "Tap only the … (gap engine #27)",
    "ENG.CAUSE_EFFECT": "What happens next? (gap engine #28)",
}

# These engines show only the items named in engineParams (packages/engines/*);
# the others also pick items from the content set.
NAMED_ITEMS_ONLY = frozenset({
    "ENG.MATCH_RELATED",
    "ENG.CAUSE_EFFECT",
    "ENG.SOCIAL_CHOICE",
    "ENG.MAZE",
    "ENG.ROUTINE_ORDER",
    "ENG.SENTENCE_BUILDER",
    "ENG.STORY",
    "ENG.COLORING",
    "ENG.BUILD_STEPS",
})

# Plain-English labels. A key that is not here is shown as it is in the file.
PARAM_LABELS = {
    "acceptedOrders": "Other accepted orders",
    "localeOrders": "Other accepted orders in one language",
    "notTogether": "Never on the same question",
    "askLabels": "Word of each question",
    "asks": "Asked, one per question",
    "askTag": "Asked by",
    "answerMode": "How the child answers",
    "basis": "Items are compared by",
    "binLabels": "Basket names",
    "bins": "Baskets",
    "binSamples": "Example picture on each basket",
    "builds": "Things to build",
    "changes": "Kinds of difference",
    "character": "Character",
    "colours": "Colours asked",
    "cols": "Maze columns",
    "commands": "Commands",
    "differenceCount": "Differences per picture",
    "dimension": "Compared by",
    "direction": "Order to repeat",
    "distractorCards": "Extra cards that do not belong",
    "distractorCount": "Other items on the screen",
    "distractors": "Wrong answers come from",
    "emotionSet": "Feelings used",
    "flipBackDelayMs": "Time before cards turn back (milliseconds)",
    "functions": "Uses asked about",
    "ghostImageOpacity": "Faint picture under the puzzle (percent)",
    "goal": "Goal",
    "goPercent": "Share of pictures to tap (percent)",
    "goTag": "What to tap is decided by",
    "goValue": "Tap only",
    "growWithinActivity": "Sequence grows during the activity",
    "guidance": "Guide line",
    "input": "How the child moves",
    "itemCount": "Items in the picture",
    "itemsCount": "Items to compare",
    "itemsPerTrial": "Items per question",
    "itemsShown": "Items shown",
    "layout": "Layout",
    "maxCount": "Largest number",
    "members": "Items that belong together",
    "minCount": "Smallest number",
    "missingPositions": "Position of the gap",
    "modality": "Shown as",
    "mode": "Task",
    "optionsCount": "Answers to choose from",
    "padCount": "Pictures on the screen",
    "pages": "Story pages",
    "pairCount": "Pairs",
    "pairs": "Pairs",
    "pairType": "Kind of pair",
    "paths": "Lines to trace",
    "pattern": "Pattern",
    "patternBy": "Pattern made with",
    "pieceCount": "Pieces",
    "pieceShape": "Piece shape",
    "playbackIntervalMs": "Time per picture (milliseconds)",
    "prefilledSteps": "Steps already in place",
    "question": "Question",
    "questionMode": "Kind of question",
    "questions": "Questions",
    "readBack": "Sentence is read aloud at the end",
    "relation": "Relation",
    "removedCount": "Items taken away",
    "rotation": "Pieces can be turned",
    "rows": "Maze rows",
    "ruleLabels": "Rule texts",
    "rules": "Rules, in order",
    "scenarios": "Situations",
    "sentence": "Sentence, in the right order",
    "sequenceLength": "Sequence length",
    "sequenceType": "Kind of sequence",
    "showArrows": "Arrows on the line",
    "showText": "Words shown on the cards",
    "shuffleAfter": "Items change place",
    "sortBy": "Sorted by",
    "soundType": "Kind of sound",
    "startCorner": "Start corner",
    "steps": "Steps, in the right order",
    "switchAfter": "Rule changes after (questions)",
    "tapToPlace": "Tapping works instead of dragging",
    "targetCount": "Things to find",
    "taskMode": "Task",
    "tolerance": "Tolerance (1 = narrow, 3 = wide)",
    "mode": "Way of colouring",
    "otherCount": "Other bubbles",
    "pace": "Pace (0 = still, 2 = a little faster)",
    "pictures": "Pictures to colour",
    "pots": "Colours to choose from",
    "showPlace": "Shows the place of the next part",
    "visibleLength": "Places in the row, gap included",
}

# engineParams list -> what one entry is called next to its text.
TEXT_ROLES = {
    "askLabels": "Asked word",
    "binLabels": "Basket name",
    "colours": "Colour word",
    "commands": "Command",
    "distractorCards": "Extra card",
    "emotionSet": "Feeling word",
    "functions": "Question",
    "options": "answer",
    "pages": "Page",
    "pairs": "Question",
    "questions": "Question",
    "ruleLabels": "Rule text",
    "scenarios": "Situation",
    "sentence": "Card",
    "shapes": "Shape word",
}

HOME_TEXT_LABELS = {
    "title": "Name",
    "task": "Task",
    "whatItTrains": "What it trains",
    "howToHelp": "How to help",
    "howLong": "How long and how often",
    "ifFrustrated": "If the child gets frustrated",
    "intro": "Introduction",
}


# --------------------------------------------------------------------------
# Reading


def _load(path: str) -> Any:
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def _load_folder(folder: str) -> dict[str, dict]:
    """File name without .json -> JSON object, sorted by name."""
    if not os.path.isdir(folder):
        return {}
    names = sorted(n for n in os.listdir(folder) if n.endswith(".json"))
    return {n[:-5]: _load(os.path.join(folder, n)) for n in names}


def read_skill_names(root: str) -> dict[str, tuple[str, str]]:
    """Skill and domain ID -> (English, Arabic) name, from docs/03."""
    with open(os.path.join(root, v.TAXONOMY_DOC), encoding="utf-8") as f:
        text = f.read()
    names: dict[str, tuple[str, str]] = {}
    for m in re.finditer(r"^\| `([A-Z]{3}\.[A-Z]{3})` \| ([^|]+) \| ([^|]+) \| [^|]+ \|", text, re.M):
        # The first table of an ID is the taxonomy itself; † marks a label under discussion.
        names.setdefault(m[1], (m[2].strip(), m[3].replace("†", "").strip()))
    for m in re.finditer(r"^\| [A-I] \| ([^|]+) \| `([A-Z]{3})` \| ([^|]+) \|", text, re.M):
        if not m[3].strip().isdigit():
            names.setdefault(m[2], (m[1].strip(), m[3].strip()))
    return names


def read_engine_names(root: str) -> dict[str, str]:
    with open(os.path.join(root, v.CATALOG_DOC), encoding="utf-8") as f:
        text = f.read()
    found = re.findall(r"^#### [0-9]+ · (.+?) – `(ENG\.[A-Z_]+)`", text, re.M)
    return {**GAP_ENGINE_NAMES, **{engine: name.strip() for name, engine in found}}


@dataclass
class Content:
    """Everything the list shows, as read from the repository."""

    root: str
    activities: dict[str, dict]
    sets: dict[str, dict]
    tasks: dict[str, dict]
    guides: dict[str, dict]
    texts: dict[str, dict[str, dict[str, dict]]]  # kind -> locale -> ID -> texts
    audio_origin: dict[str, str | None]
    skills: dict[str, tuple[str, str]]
    engines: dict[str, str]

    @classmethod
    def read(cls, root: str) -> "Content":
        base = os.path.join(root, "content")
        shared = os.path.join(base, "shared")
        kinds = ("activities", "content-sets", "offscreen-tasks", "parent-guidance")
        manifest = v.manifest_mod.entries_by_file(v.manifest_mod.load(base))
        return cls(
            root=root,
            activities=_load_folder(os.path.join(shared, "activities")),
            sets=_load_folder(os.path.join(shared, "content-sets")),
            tasks=_load_folder(os.path.join(shared, "offscreen-tasks")),
            guides=_load_folder(os.path.join(shared, "parent-guidance")),
            texts={k: {l: _load_folder(os.path.join(base, l, k)) for l in v.LOCALES} for k in kinds},
            audio_origin={f: e.get("audioOrigin") for f, e in manifest.items()},
            skills=read_skill_names(root),
            engines=read_engine_names(root),
        )

    def exists(self, content_path: str) -> bool:
        return os.path.isfile(os.path.join(self.root, "content", *content_path.split("/")))

    def set_of(self, a: dict) -> dict | None:
        return self.sets.get((a.get("contentRef") or {}).get("contentSetId"))

    def text(self, a: dict, locale: str, key: str) -> Any:
        """Text of [key] as the app finds it: the activity's texts, then its content set's."""
        own = self.texts["activities"][locale].get(a["activityId"]) or {}
        if key in own:
            return own[key]
        set_id = (a.get("contentRef") or {}).get("contentSetId")
        return (self.texts["content-sets"][locale].get(set_id) or {}).get(key)

    def title(self, kind: str, locale: str, ident: str) -> str | None:
        return _wording((self.texts[kind][locale].get(ident) or {}).get("title"))

    def skill(self, ident: str | None) -> str:
        if not ident:
            return NOT_SET
        if ident not in self.skills:
            return f"`{ident}` ({MISSING} in the taxonomy)"
        en, ar = self.skills[ident]
        return f"{en} / {rtl(ar)} (`{ident}`)"


# --------------------------------------------------------------------------
# Markdown helpers


def esc(text: Any) -> str:
    """Text for a table cell, shown exactly as it is in the file."""
    out = str(text).replace("\\", "\\\\").replace("|", "\\|").replace("<", "&lt;")
    return re.sub(r"([*_`\[\]])", r"\\\1", out).replace("\n", "<br>")


def rtl(text: str) -> str:
    return f'<span dir="rtl">{esc(text)}</span>'


def _wording(value: Any, addressee: str = "boy") -> str | None:
    """A text, or the wording for [addressee] of a {boy, girl} text."""
    if isinstance(value, dict):
        value = value.get(addressee)
    return value if isinstance(value, str) and value.strip() else None


def shown(value: str | None, locale: str) -> str:
    if value is None:
        return MISSING
    return rtl(value) if locale == "ar" else esc(value)


def arabic_cells(value: Any) -> tuple[str, str]:
    """Cells "to a boy" and "to a girl"."""
    boy = shown(_wording(value, "boy"), "ar")
    if isinstance(value, dict):
        return boy, shown(_wording(value, "girl"), "ar")
    return boy, "same" if _wording(value) else MISSING


def table(header: list[str], rows: list[list[str]]) -> list[str]:
    out = ["| " + " | ".join(header) + " |", "| " + " | ".join("---" for _ in header) + " |"]
    return out + ["| " + " | ".join(r) + " |" for r in rows] + [""]


def specialist_fields(*extra: str) -> list[str]:
    """The empty fields. Two trailing spaces make a line break in Markdown."""
    lines = [f"**Specialist:** {DECISION}  "]
    lines += [f"{name}: \\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_  " for name in extra]
    return lines + ["Notes:", "", "---", ""]


def yes_no(value: Any) -> str:
    return {True: "yes", False: "no", None: "none"}.get(value, esc(value)) if isinstance(value, bool) or value is None else esc(value)


# --------------------------------------------------------------------------
# One activity


def text_fields(a: dict) -> list[tuple[str, str]]:
    """(role, text key) of every text of the engine parameters, in the order of the file."""
    engine = v.ENGINES.get(a.get("engineId"))
    if engine is None:
        return []
    params = a.get("engineParams") or {}
    fields = list(engine.derived_text_keys(params)) if engine.derived_text_keys else []
    for name in engine.text_key_maps:
        fields += [(f"engineParams.{name}.{k}", key) for k, key in (params.get(name) or {}).items()]
    return [(_role(path), key) for path, key in fields]


def _role(path: str) -> str:
    """engineParams.scenarios[0].options[1].text -> "Situation 1, answer 2";
    engineParams.binLabels.blue -> "Basket name: blue"."""
    out = []
    parts = path.split(".")[1:]
    for part in parts:
        m = re.fullmatch(r"(\w+?)(?:\[(\d+)\])?", part)
        if m and m[1] in TEXT_ROLES:
            out.append(TEXT_ROLES[m[1]] + (f" {int(m[2]) + 1}" if m[2] else ""))
    if not out:
        return esc(path)
    if parts[0] in ("askLabels", "binLabels", "ruleLabels"):
        out[-1] += f": {esc(parts[1])}"
    if parts[0].startswith("emotionSet"):
        # emotion_faces.dart: the word agrees with the face of the question.
        out[-1] += " (boy or girl is the face, not the child)"
    return ", ".join(out)


def activity_texts(c: Content, a: dict) -> list[tuple[str, str]]:
    """(role, key) of every text of the activity: name, instruction, the texts
    the engine reads, then any other text of the activity's own files."""
    out = [("Name", "title")]
    keys = {i.get("text") for i in (a.get("instructions") or {}).values() if isinstance(i, dict)}
    out += [("Instruction", k) for k in sorted(k for k in keys if k)]
    if a.get("objective"):
        out.append(("Objective (for adults)", a["objective"]))
    notes = {k for k in (a.get("specialistNotes") or {}).values() if k}
    out += [("Specialist notes (for adults)", k) for k in sorted(notes)]
    seen = {k for _, k in out}
    for role, key in text_fields(a):
        if key not in seen:
            seen.add(key)
            out.append((role, key))
    for locale in v.LOCALES:
        for key in c.texts["activities"][locale].get(a["activityId"]) or {}:
            if key not in seen:
                seen.add(key)
                out.append(("Card back" if key == "cardBack" else "Other text", key))
    return out


@dataclass
class Voice:
    """Voice files of one instruction: label -> state."""

    states: dict[str, str] = field(default_factory=dict)

    @property
    def missing(self) -> list[str]:
        return [k for k, s in self.states.items() if s in ("no voice", "file missing")]


def instruction_voice(c: Content, a: dict) -> Voice:
    voice = Voice()
    for locale in a.get("locales") or []:
        ins = (a.get("instructions") or {}).get(locale) or {}
        value = c.text(a, locale, ins.get("text") or "")
        name = {"ar": "Arabic", "en": "English"}[locale]
        wanted = [(name, "audio")]
        if isinstance(value, dict):  # one wording for a boy, one for a girl
            wanted = [(f"{name} (boy)", "audio"), (f"{name} (girl)", "audioGirl")]
        for label, key in wanted:
            path = ins.get(key)
            if not path:
                voice.states[label] = "no voice"
            elif not c.exists(path):
                voice.states[label] = "file missing"
            else:
                voice.states[label] = {
                    "tts": "computer test voice",
                    "recorded": "recorded voice",
                }.get(c.audio_origin.get(path) or "", "voice of unknown origin")
    return voice


def question_voices(c: Content, a: dict) -> tuple[int, int]:
    """(needed, missing) recordings of the words and questions the child has
    to hear (promptAudio); none declared counts as missing."""
    engine = v.ENGINES.get(a.get("engineId"))
    if engine is None or not engine.speaks_texts:
        return 0, 0
    needed = missing = 0
    for locale in a.get("locales") or []:
        clips = (a.get("promptAudio") or {}).get(locale) or {}
        for key in dict.fromkeys(k for _, k in engine.derived_text_keys(a["engineParams"])):
            forms = ("audio", "audioGirl") if isinstance(c.text(a, locale, key), dict) else ("audio",)
            for form in forms:
                path = (clips.get(key) or {}).get(form)
                needed += 1
                missing += not (path and c.exists(path))
    return needed, missing


def voice_text(voice: Voice) -> str:
    states = list(voice.states.values())
    if states and len(set(states)) == 1:
        state = states[0]
        return f"**{state}**" if voice.missing else state
    return "; ".join(f"{k}: {s}" for k, s in voice.states.items()) or MISSING


def activity_items(a: dict, content_set: dict | None) -> tuple[list[dict], list[dict]]:
    """(items named in engineParams, items the game may also pick), as the
    engine presets of packages/engines/* select them."""
    items = (content_set or {}).get("items") or []
    engine_id = a.get("engineId")
    p = a.get("engineParams") or {}
    engine = v.ENGINES.get(engine_id)
    refs = [i for _, i in engine.item_refs(p)] if engine and engine.item_refs else []
    if engine_id == "ENG.CATEGORY_SORT":
        refs = list((p.get("binSamples") or {}).values())
    named = [i for r in dict.fromkeys(refs) for i in items if i["itemId"] == r]
    if engine_id in NAMED_ITEMS_ONLY or engine_id == "ENG.TRACE":
        return named, []

    tags = (a.get("contentRef") or {}).get("itemTags") or {}
    pool = [i for i in items if all(i["tags"].get(k) == x for k, x in tags.items())]

    def only(tag: str, values: Any) -> list[dict]:
        return [i for i in pool if i["tags"].get(tag) in (values or [])]

    if engine_id == "ENG.CATEGORY_SORT":
        pool = only(p.get("sortBy"), p.get("bins"))
    elif engine_id == "ENG.EMOTION_FACES":
        pool = only("emotion", p.get("emotionSet"))
    elif engine_id == "ENG.OBJECT_FUNCTION":
        pool = only("function", p.get("functions"))
    elif engine_id == "ENG.COLORS_SHAPES" and p.get("colours"):
        pool = only("color", p["colours"])
    elif engine_id == "ENG.RULE_SWITCH" and len(named) == 2:
        # An item to sort fits one basket by the first rule, the other by the second.
        def basket(item: dict, rule: str) -> int | None:
            for n, sample in enumerate(named):
                if rule in item["tags"] and item["tags"][rule] == sample["tags"].get(rule):
                    return n
            return None

        first, second = p["rules"]
        pool = [
            i for i in pool
            if None not in (basket(i, first), basket(i, second)) and basket(i, first) != basket(i, second)
        ]
    return named, pool


def item_name(c: Content, set_id: str, item: dict, locale: str = "en") -> str:
    return _wording((c.texts["content-sets"][locale].get(set_id) or {}).get(item.get("label"))) or item["itemId"]


def pictures_text(c: Content, a: dict) -> str:
    set_id = (a.get("contentRef") or {}).get("contentSetId")
    content_set = c.set_of(a)
    if content_set is None:
        return f"content set `{set_id}` {MISSING}"
    if a.get("engineId") == "ENG.TRACE":
        return "none: the app draws the lines"
    named, pool = activity_items(a, content_set)

    def names(items: list[dict]) -> str:
        return ", ".join(esc(item_name(c, set_id, i)) for i in items)

    parts = []
    if named:
        parts.append(f"only these {len(named)}: {names(named)}" if not pool else f"named in the settings: {names(named)}")
    if pool:
        count = "all" if len(pool) == len(content_set["items"]) else f"{len(pool)} of the"
        parts.append(f"the game picks from {count} {len(content_set['items'])} pictures of the set: {names(pool)}")
    return "<br>".join(parts) or MISSING


def _words(value: str) -> str:
    """find_colour -> "find colour", tapOption -> "tap option"."""
    return re.sub(r"(?<=[a-z])[A-Z]", lambda m: " " + m[0].lower(), value.replace("_", " "))


def param_value(c: Content, a: dict, value: Any) -> str:
    """A setting in readable form: item IDs become names, text keys become texts."""
    if isinstance(value, bool) or value is None:
        return yes_no(value)
    if isinstance(value, str):
        content_set = c.set_of(a)
        for item in (content_set or {}).get("items") or []:
            if item["itemId"] == value:
                return f"{esc(item_name(c, content_set['contentSetId'], item))} (picture)"
        text = _wording(c.text(a, "en", value))
        return f"“{esc(text)}”" if text else esc(_words(value))
    if isinstance(value, list):
        if not value:
            return "none"
        if all(isinstance(x, dict) for x in value):
            return "<br>".join(f"{n}. {param_value(c, a, x)}" for n, x in enumerate(value, 1))
        return ", ".join(param_value(c, a, x) for x in value)
    if isinstance(value, dict):
        parts = []
        for k, x in value.items():
            if isinstance(x, list) and all(isinstance(y, dict) for y in x):
                inner = "; ".join(f"({n}) {param_value(c, a, y)}" for n, y in enumerate(x, 1))
                parts.append(f"{esc(k)}: {inner}")
            else:
                parts.append(f"{esc(k)}: {param_value(c, a, x)}")
        return ", ".join(parts)
    return esc(value)


def criterion_text(a: dict) -> str:
    s = a.get("successCriteria") or {}
    if not s:
        return NOT_SET
    value = NOT_SET if s.get("value") is None else esc(s["value"])
    metric = f"`{s['metric']}`" if s.get("metric") else NOT_SET
    return f"value {value} (measure in the file: {metric})"


def hints_text(a: dict) -> str:
    h = a.get("hints") or {}
    if not h.get("levels"):
        return "none"
    t = h.get("trigger") or {}
    wrong, idle = t.get("afterWrongAttempts"), t.get("afterIdleSeconds")
    return ", ".join([
        "steps " + " → ".join(str(x) for x in h["levels"]),
        "help button: " + yes_no(bool(t.get("button"))),
        "by itself after wrong answers: " + (str(wrong) if wrong else "never"),
        "by itself after waiting: " + (f"{idle} seconds" if idle else "never"),
    ])


def same_names(c: Content) -> dict[str, list[str]]:
    """Activity ID -> other activities with the same name in a language."""
    out: dict[str, list[str]] = {}
    for locale in v.LOCALES:
        titles = {i: c.title("activities", locale, i) for i in c.activities}
        for i, t in titles.items():
            for other, t2 in titles.items():
                if t and i != other and t == t2 and other not in out.setdefault(i, []):
                    out[i].append(other)
    return {k: x for k, x in out.items() if x}


def gaps(c: Content, a: dict, twins: dict[str, list[str]]) -> list[str]:
    """What the files do not have, or say in two different ways."""
    out = []
    if not a.get("developmentalLevel"):
        out.append("developmental level")
    if (a.get("successCriteria") or {}).get("value") is None:
        out.append("value of the pass criterion")
    voice = instruction_voice(c, a)
    if voice.missing:
        out.append("instruction voice: " + ", ".join(voice.missing))
    needed, missing = question_voices(c, a)
    if missing:
        out.append(f"question voices: {missing} of {needed}, so the app offers it only in a center session")
    if not a.get("objective"):
        out.append("learning objective")
    if not any((a.get("specialistNotes") or {}).values()):
        out.append("specialist notes")
    for role, key in activity_texts(c, a):
        for locale in a.get("locales") or []:
            if _wording(c.text(a, locale, key)) is None:
                out.append(f"{locale} text of {role} (`{key}`)")
    named, pool = activity_items(a, c.set_of(a))
    for item in {i["itemId"]: i for i in named + pool}.values():
        image = (item.get("visual") or {}).get("image")
        if image and not c.exists(image):
            out.append(f"picture file `{image}`")
    if a["activityId"] in twins:
        out.append("own name (same name as " + ", ".join(f"`{t}`" for t in twins[a["activityId"]]) + ")")
    return out


def is_gap_engine(a: dict) -> bool:
    engine = v.ENGINES.get(a.get("engineId"))
    return bool(engine and engine.draft_only)


def activity_section(c: Content, a: dict, twins: dict[str, list[str]]) -> list[str]:
    ident = a["activityId"]
    skills = a.get("targetSkills") or {}
    name_en = c.title("activities", "en", ident)
    name_ar = c.title("activities", "ar", ident)
    review = a.get("review") or {}
    game = c.engines.get(a["engineId"])
    facts = [
        ["ID and version", f"`{ident}`, version {a['version']}"],
        ["Game (engine)", f"{esc(game) if game else MISSING} (`{a['engineId']}`)"],
        ["Primary skill", c.skill(skills.get("primary"))],
        ["Other skills", "<br>".join(c.skill(s) for s in skills.get("secondary") or []) or "none"],
        ["Age", "not in the files (there is no age field)"],
        ["Developmental level", esc(a["developmentalLevel"]) if a.get("developmentalLevel") else NOT_SET],
        ["Difficulty label", f"{esc(a['difficulty'])} (what the label means is not defined yet)" if a.get("difficulty") else NOT_SET],
        ["Pass criterion", criterion_text(a)],
        ["Questions per activity", str(a["questionCount"])],
        ["Wrong answers or other items per question", "not in the file" if a.get("distractorCount") is None else str(a["distractorCount"])],
        ["Time limit", "none" if a.get("timeLimit") is None else esc(json.dumps(a["timeLimit"]))],
        ["Wrong answers before the app shows the answer by itself", str(a.get("attemptsBeforeModel") or "never")],
        ["Help (hints)", hints_text(a)],
        ["Automatic change of difficulty", esc((a.get("adaptation") or {}).get("mode") or "not in the file")],
        ["Reward", param_value(c, a, a.get("reinforcement"))],
    ]
    for key, value in (a.get("engineParams") or {}).items():
        facts.append([f"Setting: {PARAM_LABELS.get(key, esc(key))}", param_value(c, a, value)])
    facts += [
        ["Pictures", pictures_text(c, a)],
        ["Instruction voice", voice_text(instruction_voice(c, a))],
        ["Status in the file", esc(review.get("status") or "not in the file")],
        ["Note in the file", esc(review["note"]) if review.get("note") else "none"],
        ["Missing in the files", "; ".join(gaps(c, a, twins)) or "nothing"],
    ]
    if is_gap_engine(a):
        facts.insert(2, ["Shown to children?", "no: gap engine draft, kept out of the child app until the clinical owner approves it (D29)"])
    rows = []
    for role, key in activity_texts(c, a):
        ar = arabic_cells(c.text(a, "ar", key))
        en = shown(_wording(c.text(a, "en", key)), "en")
        rows.append([role, *ar, en])
    return [
        f'<a id="{ident.lower()}"></a>',
        "",
        f"#### {esc(name_en) if name_en else MISSING} – {rtl(name_ar) if name_ar else MISSING}",
        "",
        *table(["What", "In the files"], facts),
        *table(["Text", "Arabic, to a boy", "Arabic, to a girl", "English"], rows),
        *specialist_fields("Developmental level to use", "Pass criterion to use"),
    ]


# --------------------------------------------------------------------------
# Content sets, off-screen tasks, parent guidance


def set_section(c: Content, set_id: str, twins: dict[str, list[str]]) -> list[str]:
    content_set = c.sets[set_id]
    items = content_set["items"]
    users = [a for a in c.activities.values() if (a.get("contentRef") or {}).get("contentSetId") == set_id]
    rows = []
    for item in items:
        visual = item.get("visual") or {}
        if visual.get("kind") == "image":
            image = visual["image"]
            picture = f'<img src="../../content/{image}" width="64" alt="">' if c.exists(image) else f"{MISSING}: `{image}`"
        elif visual.get("kind") == "drawing":
            parts = [
                " / ".join(
                    esc(_wording((c.texts["content-sets"][l].get(set_id) or {}).get(p["label"])) or MISSING) for l in v.LOCALES
                ) + f": {esc(p['color'])}"
                for p in visual["parts"] if p.get("label")
            ]
            picture = "drawn by the app from parts: " + "; ".join(parts)
        else:
            picture = f"drawn by the app: {esc(visual.get('color'))} {esc(visual.get('shape'))}"
        names = [shown(_wording((c.texts["content-sets"][l].get(set_id) or {}).get(item["label"])), l) for l in v.LOCALES]
        tags = ", ".join(f"{esc(k)}: {esc(x)}" for k, x in item["tags"].items())
        voice = "yes" if any((item.get("audio") or {}).values()) else "none"
        rows.append([picture, *names, tags, voice, "☐", "☐", "☐", " "])
    out = [
        f"### Picture set `{set_id}` (version {content_set['version']}, {len(items)} items, {_plural(len(users), 'activity', 'activities')})",
        "",
        "Item names are read by the screen reader; some games also show them as text.",
        "",
        *table(["Picture", "Arabic name", "English name", "Grouped as", "Voice", "Approve", "Change", "Remove", "Notes"], rows),
    ]
    for a in users:
        out += activity_section(c, a, twins)
    if not users:
        out += ["No activity uses this set.", ""]
    return out


def _plural(n: int, one: str, many: str) -> str:
    return f"{n} {one if n == 1 else many}"


def home_section(c: Content, kind: str, ident: str, entry: dict, facts: list[list[str]]) -> list[str]:
    texts = {l: c.texts[kind][l].get(ident) or {} for l in v.LOCALES}
    rows = []
    for key in dict.fromkeys([*texts["ar"], *texts["en"]]):
        label = HOME_TEXT_LABELS.get(key, esc(key))
        ar, en = texts["ar"].get(key), texts["en"].get(key)
        if isinstance(ar, list) or isinstance(en, list):
            ar, en = ar or [], en or []
            for n in range(max(len(ar), len(en))):
                rows.append([
                    f"{'Tip' if key == 'tips' else label} {n + 1}",
                    shown(ar[n] if n < len(ar) else None, "ar"),
                    shown(en[n] if n < len(en) else None, "en"),
                ])
        elif key == "games":
            # BK-136: per skill, what its games train and how to help.
            for skill in dict.fromkeys([*(ar or {}), *(en or {})]):
                for part in ("whatItTrains", "howToHelp"):
                    rows.append([
                        f"{c.skill(skill)}: {HOME_TEXT_LABELS.get(part, part)}",
                        shown((ar or {}).get(skill, {}).get(part), "ar"),
                        shown((en or {}).get(skill, {}).get(part), "en"),
                    ])
        else:
            rows.append([label, shown(_wording(ar), "ar"), shown(_wording(en), "en")])
    review = entry.get("review") or {}
    facts = [
        ["ID and version", f"`{ident}`, version {entry['version']}"],
        *facts,
        ["Voice and pictures", "none (text for parents)"],
        ["Status in the file", esc(review.get("status") or "not in the file")],
        ["Note in the file", esc(review["note"]) if review.get("note") else "none"],
    ]
    name_en, name_ar = c.title(kind, "en", ident), c.title(kind, "ar", ident)
    return [
        f'<a id="{ident.lower()}"></a>',
        "",
        f"### {esc(name_en) if name_en else MISSING} – {rtl(name_ar) if name_ar else MISSING}",
        "",
        *table(["What", "In the files"], facts),
        *table(["Text", "Arabic", "English"], rows),
        *specialist_fields(),
    ]


def task_section(c: Content, ident: str, t: dict) -> list[str]:
    often = t.get("suggestedFrequencyPerWeek")
    return home_section(c, "offscreen-tasks", ident, t, [
        ["Primary skill", c.skill(t.get("primarySkill"))],
        ["Times per week", NOT_SET if often is None else str(often)],
        ["Age and level", "not in the files (there is no field for them)"],
    ])


def guide_section(c: Content, ident: str, g: dict) -> list[str]:
    return home_section(c, "parent-guidance", ident, g, [
        ["Skill area", c.skill(g.get("domain"))],
        ["Skills", "<br>".join(c.skill(s) for s in g.get("skills") or []) or NOT_SET],
        ["Age and level", "not in the files (there is no field for them)"],
    ])


# --------------------------------------------------------------------------
# The document


def counts(c: Content) -> dict[str, int]:
    """The figures of the summary."""
    acts = list(c.activities.values())
    voices = [instruction_voice(c, a) for a in acts]
    entries = [(a, key) for a in acts for _, key in activity_texts(c, a)]
    wordings = 0
    for a, key in entries:
        for locale in v.LOCALES:
            value = c.text(a, locale, key)
            wordings += len(value) if isinstance(value, dict) else int(value is not None)
    items = [i for s in c.sets.values() for i in s["items"]]
    images = {i["visual"]["image"] for i in items if (i.get("visual") or {}).get("kind") == "image"}
    return {
        "activities": len(acts),
        "draft": sum((a.get("review") or {}).get("status") == "draft" for a in acts),
        "gap_engine": sum(is_gap_engine(a) for a in acts),
        "no_level": sum(not a.get("developmentalLevel") for a in acts),
        "no_criterion": sum((a.get("successCriteria") or {}).get("value") is None for a in acts),
        "texts": len(entries),
        "wordings": wordings,
        "voices_needed": sum(len(x.states) for x in voices),
        "voices_missing": sum(len(x.missing) for x in voices),
        "voices_test": sum(s == "computer test voice" for x in voices for s in x.states.values()),
        "activities_without_voice": sum(bool(x.missing) for x in voices),
        "sets": len(c.sets),
        "items": len(items),
        "items_without_voice": sum(not any((i.get("audio") or {}).values()) for i in items),
        "images": len(images),
        "tasks": len(c.tasks),
        "guides": len(c.guides),
    }


def overview(c: Content) -> list[str]:
    rows = []
    for ident, a in c.activities.items():
        voice = instruction_voice(c, a)
        rows.append([
            f"[`{ident}`](#{ident.lower()})",
            shown(c.title("activities", "en", ident), "en"),
            shown(c.title("activities", "ar", ident), "ar"),
            c.skill((a.get("targetSkills") or {}).get("primary")),
            esc(a.get("developmentalLevel") or "not set"),
            esc(a.get("difficulty") or "not set"),
            "not set" if (a.get("successCriteria") or {}).get("value") is None else "set",
            "missing" if voice.missing else voice_text(voice),
        ])
    return table(["Activity", "English name", "Arabic name", "Primary skill", "Level", "Difficulty", "Criterion", "Voice"], rows)


def coverage(c: Content) -> list[str]:
    """Which skill areas and which built games have no activity."""
    acts = c.activities.values()
    by_domain = Counter(a["domain"] for a in acts)
    domains = [d for d in c.skills if "." not in d]
    rows = [[c.skill(d), str(by_domain[d])] for d in domains]
    used = {a["engineId"] for a in acts}
    unused = [f"{esc(c.engines.get(e, e))} (`{e}`)" for e in sorted(v.ENGINES) if e not in used]
    return [
        *table(["Skill area", "Activities"], rows),
        "Games that are built but have no activity: " + (", ".join(unused) or "none") + ".",
        "",
    ]


def build(root: str) -> str:
    c = Content.read(root)
    n = counts(c)
    twins = same_names(c)
    lines = [
        "# Specialist review list",
        "",
        f"<!-- Generated by tool/content/review_list.py. Do not edit: run `{COMMAND}`. -->",
        "",
        "This list is made by a script from the content files of the app. It shows what is in the files, nothing more. "
        "**Do not fill in this file: it is overwritten.** Fill in a copy, as [README.md](README.md) explains.",
        "",
        f'"{NOT_SET}" and "{MISSING}" mean that the files have no value. "To a boy" and "to a girl" are the two Arabic wordings; '
        '"same" means one wording for both.',
        "",
        "## Summary",
        "",
        *table(["What", "Number"], [
            ["Activities", str(n["activities"])],
            ["… with status draft", str(n["draft"])],
            ["… of the gap engines, not shown to children", str(n["gap_engine"])],
            ["… without a developmental level", str(n["no_level"])],
            ["… without a value for the pass criterion", str(n["no_criterion"])],
            ["… with an instruction voice missing", str(n["activities_without_voice"])],
            ["Texts of the activities", f"{n['texts']} ({n['wordings']} wordings: Arabic to a boy, Arabic to a girl, English)"],
            ["Instruction voices needed", str(n["voices_needed"])],
            ["… missing", str(n["voices_missing"])],
            ["… filled with a computer test voice, for drafts only (D18)", str(n["voices_test"])],
            ["Picture sets", f"{n['sets']} ({n['items']} items, {n['images']} different picture files)"],
            ["… items without a spoken name", str(n["items_without_voice"])],
            ["Off-screen tasks", str(n["tasks"])],
            ["Parent guidance pages", str(n["guides"])],
        ]),
        "The instruction, the item names and the questions (commands, questions, answers) have a place for a voice in the files. "
        "All other texts (story pages, cards, baskets) have none.",
        "",
        *coverage(c),
        "### All activities",
        "",
        *overview(c),
        "## Part 1: activities, by picture set",
        "",
    ]
    for set_id in c.sets:
        lines += set_section(c, set_id, twins)
    orphans = [a for a in c.activities.values() if c.set_of(a) is None]
    if orphans:
        lines += ["### Activities whose picture set is missing", ""]
        for a in orphans:
            lines += activity_section(c, a, twins)
    lines += ["## Part 2: off-screen tasks", "", "Tasks for parents and child away from the screen.", ""]
    for ident, t in c.tasks.items():
        lines += task_section(c, ident, t)
    lines += ["## Part 3: parent guidance", "", "General advice for parents, one page per skill area.", ""]
    for ident, g in c.guides.items():
        lines += guide_section(c, ident, g)
    return "\n".join(lines).rstrip("\n") + "\n"


def first_difference(old: str, new: str) -> str:
    a, b = old.splitlines(), new.splitlines()
    for n in range(max(len(a), len(b))):
        x, y = (s[n] if n < len(s) else "(end of file)" for s in (a, b))
        if x != y:
            return f"line {n + 1}:\n  committed: {x[:200]}\n  content:   {y[:200]}"
    return "line endings at the end of the file"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Write the specialist review list from content/.")
    parser.add_argument("--check", action="store_true", help="write nothing; exit code 1 when the committed list is stale")
    parser.add_argument("--root", default=v.DEFAULT_ROOT, help="repository root")
    args = parser.parse_args(argv)
    path = os.path.join(args.root, OUTPUT)
    shown_path = OUTPUT.replace(os.sep, "/")
    text = build(args.root)
    if args.check:
        if not os.path.isfile(path):
            print(f"{shown_path} is missing: run {COMMAND}", file=sys.stderr)
            return 1
        with open(path, encoding="utf-8") as f:  # reads CRLF checkouts (core.autocrlf) as LF
            committed = f.read()
        if committed != text:
            print(f"{shown_path} is stale: run {COMMAND}\n{first_difference(committed, text)}", file=sys.stderr)
            return 1
        print(f"{shown_path} is up to date")
        return 0
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print(f"{shown_path} written")
    return 0


if __name__ == "__main__":
    if hasattr(sys.stderr, "reconfigure"):
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")
    sys.exit(main())

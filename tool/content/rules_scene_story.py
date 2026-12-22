"""Content rules of the F4 Scene and F7 Story of BK-085.

Copy of the Dart presets (packages/engines/scene, packages/engines/story):
params() + validate(). Merged into ENGINES by validate.py; the drift tests
compare them with the Dart sources.

Not checked here (the rule signature gets no questionCount; the Dart
validate() checks it when the activity loads):
- ENG.AUDIO_INSTRUCTIONS: questionCount is a multiple of len(commands);
- ENG.STORY: questionCount == len(questions).
"""
from __future__ import annotations

from rules_base import Engine, ParamError, _int_param, _pool, _str_map_param, _str_param  # noqa: F401

SCENE = "packages/engines/scene/lib/src/"
STORY = "packages/engines/story/lib/src/"


def _scene_pool(items: list[dict], item_tags: dict) -> list[dict]:
    """scene_board.dart scenePool: items with all the activity's itemTags."""
    return [i for i in items if all(i["tags"].get(k) == v for k, v in item_tags.items())]


def _list(params: dict, key: str, fld: str, min_length: int) -> list:
    v = params.get(key)
    if not isinstance(v, list):
        raise ParamError(fld, "expected a JSON array")
    if len(v) < min_length:
        raise ParamError(fld, f"expected at least {min_length} entries")
    return v


def _obj(v, fld: str) -> dict:
    if not isinstance(v, dict):
        raise ParamError(fld, "expected a JSON object")
    return v


def _str(obj: dict, key: str, fld: str) -> str:
    v = obj.get(key)
    if isinstance(v, str) and v:
        return v
    raise ParamError(f"{fld}.{key}", "expected a non-empty string")


def _int(obj: dict, key: str, fld: str, lo: int, hi: int) -> int:
    v = obj.get(key)
    p = f"{fld}.{key}"
    if not isinstance(v, int) or isinstance(v, bool):
        raise ParamError(p, "expected an integer")
    if v < lo:
        raise ParamError(p, f"must be >= {lo}")
    if v > hi:
        raise ParamError(p, f"must be <= {hi}")
    return v


# -- ENG.HIDDEN_OBJECTS (#8) ------------------------------------------------------

def _hidden_objects(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """hidden_objects.dart HiddenObjectsPreset.params + validate."""
    targets = _int_param(params, "targetCount", 1, 5)
    _int_param(params, "distractorCount", 2, 16)
    pool = _scene_pool(items, item_tags)
    if len(pool) < targets + 1:
        raise ParamError(
            "engineParams.targetCount",
            f"needs {targets + 1} different items (targets and at least one other), the content has {len(pool)}",
        )
    return ["targetCount", "distractorCount"]


# -- ENG.AUDIO_INSTRUCTIONS (#14) -------------------------------------------------

def _audio_commands(params: dict) -> list[dict]:
    """AudioInstructionsPreset.params: commands."""
    raw = _list(params, "commands", "engineParams.commands", 1)
    out: list[dict] = []
    for i, c in enumerate(raw):
        fld = f"engineParams.commands[{i}]"
        c = _obj(c, fld)
        action = c.get("actionType")
        if action is not None and action != "tap":
            raise ParamError(f"{fld}.actionType", f'"{action}" is not supported yet (tap)')
        text = _str(c, "text", fld)
        target = _str(c, "target", fld)
        if any(o["target"] == target for o in out):
            raise ParamError(f"{fld}.target", f"duplicate target {target}")
        out.append({"text": text, "target": target})
    return out


def _audio_instructions(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """audio_instructions.dart AudioInstructionsPreset.params + validate."""
    commands = _audio_commands(params)
    _int_param(params, "distractorCount", 1, 12)
    targets = {c["target"] for c in commands}
    if not any(i["itemId"] not in targets for i in _scene_pool(items, item_tags)):
        raise ParamError("engineParams.distractorCount", "needs at least one item that is not a target")
    return ["commands", "distractorCount"]


def _audio_text_keys(params: dict) -> list[tuple[str, str]]:
    try:
        commands = _audio_commands(params)
    except ParamError:
        return []
    return [(f"engineParams.commands[{i}].text", c["text"]) for i, c in enumerate(commands)]


def _audio_item_refs(params: dict) -> list[tuple[str, str]]:
    try:
        commands = _audio_commands(params)
    except ParamError:
        return []
    return [(f"engineParams.commands[{i}].target", c["target"]) for i, c in enumerate(commands)]


# -- ENG.SPOT_DIFFERENCE (#23) ----------------------------------------------------

DIFFERENCE_KINDS = ("swap", "missing", "recolor")


def _recolor_of(item: dict, pool: list[dict]) -> dict | None:
    """SpotDifferencePreset.recolorOf: an item that differs only in its colour tag."""
    tags = item["tags"]
    if "color" not in tags:
        return None
    for other in pool:
        if other["itemId"] == item["itemId"]:
            continue
        keys = set(tags) | set(other["tags"])
        if other["tags"].get("color") != tags["color"] and all(
            k == "color" or tags.get(k) == other["tags"].get(k) for k in keys
        ):
            return other
    return None


def _spot_difference(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """spot_difference.dart SpotDifferencePreset.params + validate."""
    item_count = _int_param(params, "itemCount", 4, 12)
    difference_count = _int_param(params, "differenceCount", 1, 5)
    if difference_count >= item_count:
        raise ParamError("engineParams.differenceCount", "must be smaller than itemCount")
    kinds = list(DIFFERENCE_KINDS)
    if params.get("changes") is not None:
        raw = _list(params, "changes", "engineParams.changes", 1)
        kinds = []
        for i, k in enumerate(raw):
            if k not in DIFFERENCE_KINDS:
                raise ParamError(f"engineParams.changes[{i}]", "expected swap, missing or recolor")
            if k in kinds:
                raise ParamError(f"engineParams.changes[{i}]", "duplicate change")
            kinds.append(k)
    pool = _scene_pool(items, item_tags)
    needed = item_count + (1 if "swap" in kinds else 0)
    if len(pool) < needed:
        raise ParamError("engineParams.itemCount", f"needs {needed} different items, the content has {len(pool)}")
    if kinds == ["recolor"] and sum(1 for i in pool if _recolor_of(i, pool)) < difference_count:
        raise ParamError("engineParams.changes", 'recolor needs items that differ only in their "color" tag')
    return ["itemCount", "differenceCount", "changes"]


# -- ENG.STORY (#20) --------------------------------------------------------------

def _story_params(params: dict) -> tuple[list[dict], list[dict]]:
    """StoryPreset.params: pages and questions."""
    raw_pages = _list(params, "pages", "engineParams.pages", 1)
    pages = []
    for i, p in enumerate(raw_pages):
        fld = f"engineParams.pages[{i}]"
        p = _obj(p, fld)
        pages.append({"picture": _str(p, "picture", fld), "text": _str(p, "text", fld)})
    if len(pages) > 12:
        raise ParamError("engineParams.pages", "at most 12 pages")
    raw_questions = _list(params, "questions", "engineParams.questions", 1)
    questions = []
    previous = 1
    for i, q in enumerate(raw_questions):
        fld = f"engineParams.questions[{i}]"
        q = _obj(q, fld)
        after = _int(q, "afterPage", fld, 1, len(pages))
        if after < previous:
            raise ParamError(f"{fld}.afterPage", "questions must follow the page order")
        previous = after
        _int(q, "answerPage", fld, 1, after)
        answer = _str(q, "answer", fld)
        options = q.get("options")
        if not isinstance(options, list):
            raise ParamError(f"{fld}.options", "expected a JSON array")
        if len(options) < 2:
            raise ParamError(f"{fld}.options", "expected at least 2 entries")
        seen: list[str] = []
        for k, o in enumerate(options):
            if not isinstance(o, str) or not o:
                raise ParamError(f"{fld}.options[{k}]", "expected an item ID")
            if o in seen:
                raise ParamError(f"{fld}.options[{k}]", f"duplicate option {o}")
            seen.append(o)
        if len(seen) > 4:
            raise ParamError(f"{fld}.options", "at most 4 cards")
        if answer not in seen:
            raise ParamError(f"{fld}.answer", "the answer must be one of the options")
        questions.append({"text": _str(q, "text", fld), "options": seen})
    return pages, questions


def _story(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """story.dart StoryPreset.params + validate (questionCount: see module doc)."""
    _story_params(params)
    return ["pages", "questions"]


def _story_text_keys(params: dict) -> list[tuple[str, str]]:
    try:
        pages, questions = _story_params(params)
    except ParamError:
        return []
    keys = [(f"engineParams.pages[{i}].text", p["text"]) for i, p in enumerate(pages)]
    keys += [(f"engineParams.questions[{i}].text", q["text"]) for i, q in enumerate(questions)]
    return keys


def _story_item_refs(params: dict) -> list[tuple[str, str]]:
    try:
        pages, questions = _story_params(params)
    except ParamError:
        return []
    refs = [(f"engineParams.pages[{i}].picture", p["picture"]) for i, p in enumerate(pages)]
    for i, q in enumerate(questions):
        refs += [(f"engineParams.questions[{i}].options[{k}]", o) for k, o in enumerate(q["options"])]
    return refs


ENGINES: dict[str, Engine] = {
    "ENG.HIDDEN_OBJECTS": Engine(
        SCENE + "hidden_objects.dart",
        frozenset({"ATT.VSR", "VIS.FGR", "ATT.SEL"}),
        _hidden_objects,
        trials_per="targetCount",
    ),
    "ENG.AUDIO_INSTRUCTIONS": Engine(
        SCENE + "audio_instructions.dart",
        frozenset({"AUD.INS", "LNG.INS"}),
        _audio_instructions,
        derived_text_keys=_audio_text_keys,
        speaks_texts=True,
        item_refs=_audio_item_refs,
    ),
    "ENG.SPOT_DIFFERENCE": Engine(
        SCENE + "spot_difference.dart",
        frozenset({"VIS.DSC", "ATT.VIS"}),
        _spot_difference,
        trials_per="differenceCount",
    ),
    "ENG.STORY": Engine(
        STORY + "story.dart",
        frozenset({"LNG.STO", "LNG.QST", "LNG.REC"}),
        _story,
        derived_text_keys=_story_text_keys,
        speaks_texts=True,
        item_refs=_story_item_refs,
    ),
}

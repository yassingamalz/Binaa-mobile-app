"""Content rules of the F3 Slots presets of BK-084, the gap draft #26 of BK-086 and F6 Recall of BK-085.

Copy of the Dart presets (packages/engines/slots, packages/engines/recall):
params() + validate(). Merged into ENGINES by validate.py; the drift tests
compare them with the Dart sources.
"""
from __future__ import annotations

from rules_base import Engine, ParamError, _int_param, _pool, _str_map_param, _str_param  # noqa: F401


def _choice(params: dict, key: str, allowed: tuple, default):
    v = params.get(key)
    if v is None:
        v = default
    if v not in allowed:
        raise ParamError(f"engineParams.{key}", f'{key} "{v}" is not supported yet')
    return v


def _flag(params: dict, key: str, unsupported: bool) -> None:
    """Rejects the value [unsupported] of an optional true/false flag."""
    v = params.get(key)
    if v is None:
        return
    if not isinstance(v, bool):
        raise ParamError(f"engineParams.{key}", "expected true or false")
    if v == unsupported:
        raise ParamError(f"engineParams.{key}", f"{key} {str(v).lower()} is not supported yet")


def _opt_int(params: dict, key: str, lo: int, hi: int) -> int | None:
    if params.get(key) is None:
        return None
    return _int_param(params, key, lo, hi)


def _tag_pool(items: list[dict], item_tags: dict) -> list[dict]:
    return [i for i in items if all(i["tags"].get(k) == v for k, v in item_tags.items())]


# --- ENG.SEQUENCE_COMPLETE (sequence_complete.dart) -------------------------

_PATTERNS = ("AB", "ABB", "AAB", "ABC")


def _sequence_complete(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    _choice(params, "sequenceType", ("pattern",), "pattern")
    _choice(params, "missingPositions", ("last",), "last")
    _choice(params, "answerMode", ("tapOption",), "tapOption")
    pattern = _str_param(params, "pattern")
    if pattern not in _PATTERNS:
        raise ParamError("engineParams.pattern", f"expected one of {', '.join(_PATTERNS)}")
    visible = _int_param(params, "visibleLength", 4, 8)
    if visible <= len(pattern):
        raise ParamError("engineParams.visibleLength", f"must be longer than the pattern ({len(pattern)})")
    by = _str_param(params, "patternBy")
    options = _int_param(params, "optionsCount", 2, 4)
    values = {i["tags"][by] for i in _pool(items, item_tags, by)}
    need = max(len(set(pattern)), options)
    if len(values) < need:
        raise ParamError(
            "engineParams.patternBy",
            f'expected items with at least {need} different "{by}" values, found {len(values)}',
        )
    return ["sequenceType", "missingPositions", "answerMode", "pattern", "visibleLength", "patternBy", "optionsCount"]


# --- ENG.DRAG_PUZZLE (drag_puzzle.dart) --------------------------------------

def _drag_puzzle(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    _choice(params, "pieceShape", ("grid",), "grid")
    _flag(params, "rotation", True)
    _flag(params, "tapToPlace", False)
    _int_param(params, "pieceCount", 4, 4)
    _int_param(params, "ghostImageOpacity", 0, 60)
    if not [i for i in _tag_pool(items, item_tags) if i["visual"].get("kind") == "image"]:
        raise ParamError("contentRef.itemTags", "no picture item in the content set")
    return ["pieceShape", "rotation", "tapToPlace", "pieceCount", "ghostImageOpacity"]


# --- ENG.ROUTINE_ORDER (routine_order.dart) ----------------------------------

def _routine_steps(params: dict) -> list[str]:
    raw = params.get("steps")
    if not isinstance(raw, list):
        raise ParamError("engineParams.steps", "expected a list")
    if len(raw) < 2 or len(raw) > 6:
        raise ParamError("engineParams.steps", "expected 2–6 steps")
    steps: list[str] = []
    for i, v in enumerate(raw):
        if not isinstance(v, str) or not v.strip():
            raise ParamError(f"engineParams.steps[{i}]", "expected an item ID")
        if v in steps:
            raise ParamError(f"engineParams.steps[{i}]", "duplicate step")
        steps.append(v)
    return steps


def _routine_order(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    _choice(params, "layout", ("row",), "row")
    _flag(params, "tapToPlace", False)
    steps = _routine_steps(params)
    prefilled = _opt_int(params, "prefilledSteps", 0, 4) or 0
    if prefilled >= len(steps):
        raise ParamError("engineParams.prefilledSteps", "must be smaller than the number of steps")
    return ["layout", "tapToPlace", "steps", "prefilledSteps"]


def _routine_refs(params: dict) -> list[tuple[str, str]]:
    raw = params.get("steps")
    if not isinstance(raw, list):
        return []
    return [(f"engineParams.steps[{i}]", v) for i, v in enumerate(raw) if isinstance(v, str)]


# --- ENG.SENTENCE_BUILDER (sentence_builder.dart) ----------------------------

def _cards(params: dict, key: str, lo: int, hi: int) -> list[dict]:
    raw = params.get(key)
    if not isinstance(raw, list):
        raise ParamError(f"engineParams.{key}", "expected a list")
    if len(raw) < lo or len(raw) > hi:
        raise ParamError(f"engineParams.{key}", f"expected {lo}–{hi} cards")
    for i, c in enumerate(raw):
        p = f"engineParams.{key}[{i}]"
        if not isinstance(c, dict):
            raise ParamError(p, "expected a JSON object")
        for f in ("text", "item"):
            if c.get(f) is not None and (not isinstance(c[f], str) or not c[f].strip()):
                raise ParamError(f"{p}.{f}", "expected a non-empty string")
        if c.get("text") is None and c.get("item") is None:
            raise ParamError(f"{p}.text", "a card needs a text key, an item or both")
    return raw


def _sentence_builder(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    _flag(params, "readBack", True)
    _flag(params, "showText", False)
    sentence = _cards(params, "sentence", 2, 5)
    if params.get("distractorCards") is not None:
        _cards(params, "distractorCards", 0, 2)
    ids = sorted(f"c{i + 1}" for i in range(len(sentence)))
    by_locale = params.get("localeOrders")
    if by_locale is not None and (not isinstance(by_locale, dict) or not set(by_locale) <= {"ar", "en"}):
        raise ParamError("engineParams.localeOrders", "expected orders per language (ar, en)")
    lists = [("acceptedOrders", params.get("acceptedOrders"))]
    lists += [(f"localeOrders.{loc}", o) for loc, o in (by_locale or {}).items()]
    for name, orders in lists:
        if orders is None and name == "acceptedOrders":
            continue
        if not isinstance(orders, list):
            raise ParamError(f"engineParams.{name}", "expected a list")
        for i, o in enumerate(orders):
            p = f"engineParams.{name}[{i}]"
            if not isinstance(o, str):
                raise ParamError(p, 'expected an order like "c2>c1"')
            if sorted(o.split(">")) != ids:
                raise ParamError(p, f"expected every sentence card once ({', '.join(ids)})")
    scene = params.get("scene")
    if scene is not None and (not isinstance(scene, str) or not scene.strip()):
        raise ParamError("engineParams.scene", "expected an item ID")
    return ["readBack", "showText", "sentence", "distractorCards", "acceptedOrders", "localeOrders", "scene"]


def _card_fields(params: dict, fld: str) -> list[tuple[str, str]]:
    out: list[tuple[str, str]] = []
    for key in ("sentence", "distractorCards"):
        raw = params.get(key)
        if isinstance(raw, list):
            for i, c in enumerate(raw):
                if isinstance(c, dict) and isinstance(c.get(fld), str):
                    out.append((f"engineParams.{key}[{i}].{fld}", c[fld]))
    return out


def _sentence_refs(params: dict) -> list[tuple[str, str]]:
    out = _card_fields(params, "item")
    if isinstance(params.get("scene"), str):
        out.append(("engineParams.scene", params["scene"]))
    return out


def _sentence_texts(params: dict) -> list[tuple[str, str]]:
    return _card_fields(params, "text")


# --- ENG.RULE_SWITCH, gap draft #26 (rule_switch.dart) -----------------------

def _two_strings(params: dict, key: str) -> list[str]:
    raw = params.get(key)
    if not isinstance(raw, list):
        raise ParamError(f"engineParams.{key}", "expected a list")
    if len(raw) != 2:
        raise ParamError(f"engineParams.{key}", "expected exactly 2 values")
    for i, v in enumerate(raw):
        if not isinstance(v, str) or not v.strip():
            raise ParamError(f"engineParams.{key}[{i}]", "expected a non-empty string")
    return raw


def _rule_switch(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    known = ["rules", "binSamples", "switchAfter", "ruleLabels"]
    rules = _two_strings(params, "rules")
    if rules[0] == rules[1]:
        raise ParamError("engineParams.rules[1]", "the two rules must differ")
    samples = _two_strings(params, "binSamples")
    if samples[0] == samples[1]:
        raise ParamError("engineParams.binSamples[1]", "the two bins need different samples")
    # switchAfter < questionCount: checked by the Dart preset (needs questionCount).
    _int_param(params, "switchAfter", 1, 10)
    labels = _str_map_param(params, "ruleLabels")
    for rule in rules:
        if rule not in labels:
            raise ParamError("engineParams.ruleLabels", f'expected a label for rule "{rule}"')
    by_id = {i["itemId"]: i for i in items}
    if any(s not in by_id for s in samples):
        return known  # reported by item_refs
    found = [by_id[s] for s in samples]
    for rule in rules:
        a, b = (f["tags"].get(rule) for f in found)
        if a is None or b is None or a == b:
            raise ParamError("engineParams.binSamples", f'the samples need different "{rule}" values')

    def bin_of(item: dict, rule: str) -> int | None:
        v = item["tags"].get(rule)
        for n, f in enumerate(found):
            if v is not None and f["tags"].get(rule) == v:
                return n
        return None

    pool = [
        i for i in _tag_pool(items, item_tags)
        if i["itemId"] not in samples
        and bin_of(i, rules[0]) is not None
        and bin_of(i, rules[1]) is not None
        and bin_of(i, rules[0]) != bin_of(i, rules[1])
    ]
    if not pool:
        raise ParamError(
            "contentRef.itemTags",
            f'no item fits one bin by "{rules[0]}" and the other by "{rules[1]}"',
        )
    return known


def _rule_switch_refs(params: dict) -> list[tuple[str, str]]:
    raw = params.get("binSamples")
    if not isinstance(raw, list):
        return []
    return [(f"engineParams.binSamples[{i}]", v) for i, v in enumerate(raw) if isinstance(v, str)]


# --- ENG.REPEAT_SEQUENCE (repeat_sequence.dart) ------------------------------

def _repeat_sequence(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    _choice(params, "modality", ("visual",), "visual")
    _choice(params, "direction", ("forward",), "forward")
    _flag(params, "growWithinActivity", True)
    pads = _int_param(params, "padCount", 2, 6)
    _int_param(params, "sequenceLength", 2, 6)
    _int_param(params, "playbackIntervalMs", 600, 3000)
    pool = _tag_pool(items, item_tags)
    if len(pool) < pads:
        raise ParamError("engineParams.padCount", f"expected at least {pads} items, found {len(pool)}")
    return ["modality", "direction", "growWithinActivity", "padCount", "sequenceLength", "playbackIntervalMs"]


# --- ENG.WHAT_IS_MISSING (what_is_missing.dart) ------------------------------

def _what_is_missing(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    _choice(params, "answerMode", ("chooseOption",), "chooseOption")
    removed = _opt_int(params, "removedCount", 1, 3)
    if removed is not None and removed != 1:
        raise ParamError("engineParams.removedCount", "more than one is not supported yet")
    _flag(params, "shuffleAfter", True)
    shown = _int_param(params, "itemsShown", 3, 6)
    options = _int_param(params, "optionsCount", 2, 4)
    _opt_int(params, "studySeconds", 3, 30)
    pool = _tag_pool(items, item_tags)
    need = max(shown, options)
    if len(pool) < need:
        raise ParamError("engineParams.itemsShown", f"expected at least {need} items, found {len(pool)}")
    return ["answerMode", "removedCount", "shuffleAfter", "itemsShown", "optionsCount", "studySeconds"]


_SLOTS = "packages/engines/slots/lib/src/"
_RECALL = "packages/engines/recall/lib/src/"

ENGINES: dict[str, Engine] = {
    "ENG.SEQUENCE_COMPLETE": Engine(
        _SLOTS + "sequence_complete.dart",
        frozenset({"COG.SEQ", "COG.LOG"}),
        _sequence_complete,
    ),
    "ENG.DRAG_PUZZLE": Engine(
        _SLOTS + "drag_puzzle.dart",
        frozenset({"COG.PRB", "VIS.SPA"}),
        _drag_puzzle,
    ),
    "ENG.ROUTINE_ORDER": Engine(
        _SLOTS + "routine_order.dart",
        frozenset({"DLS.RTN", "COG.SEQ"}),
        _routine_order,
        item_refs=_routine_refs,
    ),
    "ENG.SENTENCE_BUILDER": Engine(
        _SLOTS + "sentence_builder.dart",
        frozenset({"LNG.SEN"}),
        _sentence_builder,
        derived_text_keys=_sentence_texts,
        item_refs=_sentence_refs,
    ),
    # Gap draft #26 (BK-086). D29: gap engines come after the pilot, with the
    # clinical owner's approval; review status "draft" only [pending D6].
    "ENG.RULE_SWITCH": Engine(
        _SLOTS + "rule_switch.dart",
        frozenset({"ATT.SHF"}),
        _rule_switch,
        text_key_maps=("ruleLabels",),
        draft_only=True,
        item_refs=_rule_switch_refs,
    ),
    "ENG.REPEAT_SEQUENCE": Engine(
        _RECALL + "repeat_sequence.dart",
        frozenset({"AUD.SEQ", "AUD.MEM", "VIS.MEM", "COG.MEM"}),
        _repeat_sequence,
    ),
    "ENG.WHAT_IS_MISSING": Engine(
        _RECALL + "what_is_missing.dart",
        frozenset({"VIS.MEM", "COG.MEM"}),
        _what_is_missing,
    ),
}

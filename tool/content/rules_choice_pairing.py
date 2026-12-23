"""Content rules of the F1 Choice and F2 Pairing presets of BK-084 and the gap drafts #27, #28 of BK-086.

Copy of the Dart presets (packages/engines/*): params() + validate().
Merged into ENGINES by validate.py; the drift tests compare them with the
Dart sources.
"""
from __future__ import annotations

from rules_base import Engine, ParamError, _int_param, _pool, _str_map_param, _str_param  # noqa: F401

CHOICE = "packages/engines/choice/lib/src/"
PAIRING = "packages/engines/pairing/lib/src/"


def _mode(params: dict, key: str, supported: tuple[str, ...], fallback: str) -> str:
    """choice_util.dart readMode: optional, only the supported values."""
    v = params.get(key)
    if v is None:
        v = fallback
    if not isinstance(v, str) or not v.strip():
        raise ParamError(f"engineParams.{key}", "expected a non-empty string or null")
    if v not in supported:
        raise ParamError(f"engineParams.{key}", f'"{v}" is not supported yet; expected one of {", ".join(supported)}')
    return v


def _list(params: dict, key: str, min_length: int = 0) -> list:
    v = params.get(key)
    p = f"engineParams.{key}"
    if not isinstance(v, list):
        raise ParamError(p, "expected a list")
    if len(v) < min_length:
        raise ParamError(p, f"expected at least {min_length} entries")
    return v


def _obj(v, path: str) -> dict:
    if not isinstance(v, dict):
        raise ParamError(path, "expected a JSON object")
    return v


def _str(obj: dict, key: str, path: str) -> str:
    v = obj.get(key)
    if isinstance(v, str) and v.strip():
        return v
    raise ParamError(f"{path}.{key}", "expected a non-empty string")


def _opt_str(obj: dict, key: str, path: str) -> str | None:
    v = obj.get(key)
    if v is None:
        return None
    if isinstance(v, str) and v.strip():
        return v
    raise ParamError(f"{path}.{key}", "expected a non-empty string or null")


def _distinct_strings(params: dict, key: str) -> list[str]:
    out: list[str] = []
    for i, e in enumerate(_list(params, key)):
        if not isinstance(e, str) or not e.strip() or e in out:
            raise ParamError(f"engineParams.{key}[{i}]", "expected a value not listed before")
        out.append(e)
    return out


def _matching(items: list[dict], item_tags: dict) -> list[dict]:
    return [i for i in items if all(i["tags"].get(k) == v for k, v in item_tags.items())]


# -- ENG.MISSING_PART (#9) -----------------------------------------------------

def _missing_part(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """missing_part.dart MissingPartPreset.params + validate."""
    _mode(params, "answerMode", ("tap",), "tap")
    options = _int_param(params, "optionsCount", 2, 4)
    pool = _matching(items, item_tags)
    if len(pool) < options:
        raise ParamError("engineParams.optionsCount", f"needs {options} different pictures, the content has {len(pool)}")
    return ["answerMode", "optionsCount"]


# -- ENG.COMPARE (#17) -----------------------------------------------------------

COMPARE_QUESTIONS = {"size": ("bigger", "smaller"), "quantity": ("more", "less")}


def _compare(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """compare.dart ComparePreset.params + validate."""
    _mode(params, "mode", ("select_one",), "select_one")
    dimension = _mode(params, "dimension", tuple(COMPARE_QUESTIONS), "size")
    question = _str_param(params, "question")
    if question not in COMPARE_QUESTIONS[dimension]:
        raise ParamError("engineParams.question", f'for dimension "{dimension}" expected one of {", ".join(COMPARE_QUESTIONS[dimension])}')
    count = _int_param(params, "itemsCount", 2, 4)
    max_count = _int_param(params, "maxCount", 2, 10) if params.get("maxCount") is not None else 5
    if dimension == "quantity" and max_count < count:
        raise ParamError("engineParams.maxCount", f"needs at least itemsCount ({count})")
    if not _matching(items, item_tags):
        raise ParamError("contentRef", "no item to compare")
    return ["mode", "dimension", "question", "itemsCount", "maxCount"]


# -- ENG.SOCIAL_CHOICE (#19) -------------------------------------------------------

def _social_scenarios(params: dict) -> list[dict]:
    """social_choice.dart SocialChoicePreset.params."""
    out = []
    for i, raw in enumerate(_list(params, "scenarios", 1)):
        path = f"engineParams.scenarios[{i}]"
        s = _obj(raw, path)
        options = s.get("options")
        if not isinstance(options, list) or len(options) < 2:
            raise ParamError(f"{path}.options", "expected at least 2 entries")
        if len(options) > 4:
            raise ParamError(f"{path}.options", "expected 2–4 responses")
        parsed = []
        for k, o in enumerate(options):
            op = f"{path}.options[{k}]"
            o = _obj(o, op)
            fitting = o.get("fitting", False)
            if not isinstance(fitting, bool):
                raise ParamError(f"{op}.fitting", "expected true or false")
            parsed.append(
                {
                    "text": _str(o, "text", op),
                    "fitting": fitting,
                    "tag": _opt_str(o, "tag", op),
                    "picture": _opt_str(o, "picture", op),
                }
            )
        pictures = sum(1 for o in parsed if o["picture"] is not None)
        if pictures not in (0, len(parsed)):
            raise ParamError(f"{path}.options", "needs a picture for every response or none")
        if not any(o["fitting"] for o in parsed):
            raise ParamError(f"{path}.options", "needs at least one fitting response")
        if all(o["fitting"] for o in parsed):
            raise ParamError(f"{path}.options", "needs a response that does not fit")
        out.append({"picture": _str(s, "picture", path), "prompt": _str(s, "prompt", path), "options": parsed})
    return out


def _social_choice(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    _social_scenarios(params)
    return ["scenarios"]


def _social_text_keys(params: dict) -> list[tuple[str, str]]:
    try:
        scenarios = _social_scenarios(params)
    except ParamError:
        return []
    keys = []
    for i, s in enumerate(scenarios):
        keys.append((f"engineParams.scenarios[{i}].prompt", s["prompt"]))
        keys += [(f"engineParams.scenarios[{i}].options[{k}].text", o["text"]) for k, o in enumerate(s["options"])]
    return keys


def _social_item_refs(params: dict) -> list[tuple[str, str]]:
    try:
        scenarios = _social_scenarios(params)
    except ParamError:
        return []
    refs = []
    for i, s in enumerate(scenarios):
        refs.append((f"engineParams.scenarios[{i}].picture", s["picture"]))
        refs += [
            (f"engineParams.scenarios[{i}].options[{k}].picture", o["picture"])
            for k, o in enumerate(s["options"])
            if o["picture"] is not None
        ]
    return refs


# -- ENG.OBJECT_FUNCTION (#21) ------------------------------------------------------

def _object_function(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """object_function.dart ObjectFunctionPreset.params + validate."""
    _mode(params, "questionMode", ("function_to_object",), "function_to_object")
    options = _int_param(params, "optionsCount", 2, 4)
    functions = _distinct_strings(params, "functions")
    if len(functions) < options:
        raise ParamError("engineParams.functions", f"needs at least optionsCount ({options}) functions")
    pool = _pool(items, item_tags, "function")
    for i, f in enumerate(functions):
        if not any(item["tags"]["function"] == f for item in pool):
            raise ParamError(f"engineParams.functions[{i}]", f'no item has function "{f}"')
    pairs = params.get("notTogether")
    if pairs is not None:
        if not isinstance(pairs, list):
            raise ParamError("engineParams.notTogether", "expected a list")
        for i, pair in enumerate(pairs):
            if not isinstance(pair, list) or len(set(map(str, pair))) != 2 or not all(f in functions for f in pair):
                raise ParamError(f"engineParams.notTogether[{i}]", "expected two of the functions")
        for f in functions:
            if len(functions) - sum(f in pair for pair in pairs) < options:
                raise ParamError("engineParams.notTogether", f'too few cards left for "{f}"')
    return ["questionMode", "optionsCount", "functions", "notTogether"]


def _object_function_keys(params: dict) -> list[tuple[str, str]]:
    """ObjectFunctionPreset.questionKey."""
    v = params.get("functions")
    if not isinstance(v, list):
        return []
    return [(f"engineParams.functions[{i}]", f"function_{f}") for i, f in enumerate(v) if isinstance(f, str)]


# -- ENG.COLORS_SHAPES (#24) --------------------------------------------------------

COLORS_SHAPES_MODES = ("find_colour", "find_shape")


def _colors_shapes_list(mode: str) -> str:
    return "colours" if mode == "find_colour" else "shapes"


def _colors_shapes(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """colors_shapes.dart ColorsShapesPreset.params + validate."""
    mode = _mode(params, "taskMode", COLORS_SHAPES_MODES, "find_colour")
    options = _int_param(params, "optionsCount", 2, 4)
    key = _colors_shapes_list(mode)
    values = _distinct_strings(params, key)
    if len(values) < options:
        raise ParamError(f"engineParams.{key}", f"needs at least optionsCount ({options}) values")
    asked, fixed = ("color", "shape") if mode == "find_colour" else ("shape", "color")
    by_fixed: dict[str, set[str]] = {}
    for i in _pool(items, item_tags, asked):
        if i["tags"][asked] in values and fixed in i["tags"]:
            by_fixed.setdefault(i["tags"][fixed], set()).add(i["tags"][asked])
    if not any(len(v) >= options for v in by_fixed.values()):
        raise ParamError("contentRef", f"needs one {fixed} drawn in at least optionsCount ({options}) of the listed values")
    return ["taskMode", "optionsCount", key]


def _colors_shapes_keys(params: dict) -> list[tuple[str, str]]:
    """ColorsShapesPreset.nameKey."""
    mode = params.get("taskMode") or "find_colour"
    if mode not in COLORS_SHAPES_MODES:
        return []
    key = _colors_shapes_list(mode)
    prefix = "colour_" if mode == "find_colour" else "shape_"
    v = params.get(key)
    if not isinstance(v, list):
        return []
    return [(f"engineParams.{key}[{i}]", prefix + e) for i, e in enumerate(v) if isinstance(e, str)]


# -- ENG.COUNTING (#25) ---------------------------------------------------------------

def _counting(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """counting.dart CountingPreset.params + validate."""
    _mode(params, "answerMode", ("tap_numeral",), "tap_numeral")
    _mode(params, "layout", ("line", "scattered"), "line")
    lo = _int_param(params, "minCount", 1, 10)
    hi = _int_param(params, "maxCount", 1, 10)
    _int_param(params, "optionsCount", 2, 4)
    if hi < lo:
        raise ParamError("engineParams.maxCount", f"must be >= minCount ({lo})")
    if not _matching(items, item_tags):
        raise ParamError("contentRef", "no item to count")
    return ["answerMode", "layout", "minCount", "maxCount", "optionsCount"]


# -- ENG.MATCH_RELATED (#5) -----------------------------------------------------------

def _related_pairs(params: dict) -> list[tuple[str, str]]:
    """match_related.dart MatchRelatedPreset.params (pairs)."""
    out = []
    for i, raw in enumerate(_list(params, "pairs", 2)):
        path = f"engineParams.pairs[{i}]"
        p = _obj(raw, path)
        a, b = _str(p, "item", path), _str(p, "related", path)
        if a == b:
            raise ParamError(f"{path}.related", "must differ from item")
        out.append((a, b))
    return out


def _match_related(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """match_related.dart MatchRelatedPreset.params + validate."""
    _mode(params, "relation", ("goes_with",), "goes_with")
    count = _int_param(params, "itemsPerTrial", 2, 4)
    pairs = _related_pairs(params)
    if len({b for _, b in pairs}) < count:
        raise ParamError("engineParams.pairs", f"needs at least itemsPerTrial ({count}) different related items")
    return ["relation", "itemsPerTrial", "pairs"]


def _match_related_refs(params: dict) -> list[tuple[str, str]]:
    try:
        pairs = _related_pairs(params)
    except ParamError:
        return []
    refs = []
    for i, (a, b) in enumerate(pairs):
        refs += [(f"engineParams.pairs[{i}].item", a), (f"engineParams.pairs[{i}].related", b)]
    return refs


# -- Gap drafts (BK-086; D29: after the pilot, with clinical-owner approval) -------------

def _tap_only(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """tap_only.dart TapOnlyPreset.params + validate (gap #27, draft)."""
    tag = _str_param(params, "goTag")
    value = _str_param(params, "goValue")
    _int_param(params, "goPercent", 30, 80)
    pool = _pool(items, item_tags, tag)
    if not any(i["tags"][tag] == value for i in pool):
        raise ParamError("engineParams.goValue", "no target item")
    if not any(i["tags"][tag] != value for i in pool):
        raise ParamError("engineParams.goValue", "needs items whose goTag is another value")
    return ["goTag", "goValue", "goPercent"]


def _cause_effect_pairs(params: dict) -> list[dict]:
    out = []
    for i, raw in enumerate(_list(params, "pairs", 2)):
        path = f"engineParams.pairs[{i}]"
        p = _obj(raw, path)
        out.append({"cause": _str(p, "cause", path), "effect": _str(p, "effect", path), "prompt": _opt_str(p, "prompt", path)})
    return out


def _cause_effect(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """cause_effect.dart CauseEffectPreset.params + validate (gap #28, draft)."""
    options = _int_param(params, "optionsCount", 2, 4)
    pairs = _cause_effect_pairs(params)
    if len({p["effect"] for p in pairs}) < options:
        raise ParamError("engineParams.pairs", f"needs at least optionsCount ({options}) different effects")
    return ["optionsCount", "pairs"]


def _cause_effect_refs(params: dict) -> list[tuple[str, str]]:
    try:
        pairs = _cause_effect_pairs(params)
    except ParamError:
        return []
    refs = []
    for i, p in enumerate(pairs):
        refs += [(f"engineParams.pairs[{i}].cause", p["cause"]), (f"engineParams.pairs[{i}].effect", p["effect"])]
    return refs


def _cause_effect_keys(params: dict) -> list[tuple[str, str]]:
    try:
        pairs = _cause_effect_pairs(params)
    except ParamError:
        return []
    return [(f"engineParams.pairs[{i}].prompt", p["prompt"]) for i, p in enumerate(pairs) if p["prompt"]]


ENGINES: dict[str, Engine] = {
    "ENG.MISSING_PART": Engine(CHOICE + "missing_part.dart", frozenset({"VIS.CLO"}), _missing_part),
    "ENG.COMPARE": Engine(CHOICE + "compare.dart", frozenset({"ACA.MTH", "COG.LOG"}), _compare),
    "ENG.SOCIAL_CHOICE": Engine(
        CHOICE + "social_choice.dart",
        frozenset({"SOC.RSP", "SOC.SIT", "SOC.DLY"}),
        _social_choice,
        derived_text_keys=_social_text_keys,
        speaks_texts=True,
        item_refs=_social_item_refs,
    ),
    "ENG.OBJECT_FUNCTION": Engine(
        CHOICE + "object_function.dart",
        frozenset({"COG.REL", "LNG.VOC"}),
        _object_function,
        derived_text_keys=_object_function_keys,
        speaks_texts=True,
    ),
    "ENG.COLORS_SHAPES": Engine(
        CHOICE + "colors_shapes.dart",
        frozenset({"VIS.COL", "VIS.SHP"}),
        _colors_shapes,
        derived_text_keys=_colors_shapes_keys,
        speaks_texts=True,
    ),
    "ENG.COUNTING": Engine(CHOICE + "counting.dart", frozenset({"ACA.CNT", "ACA.NUM"}), _counting),
    "ENG.MATCH_RELATED": Engine(
        PAIRING + "match_related.dart",
        frozenset({"COG.REL"}),
        _match_related,
        item_refs=_match_related_refs,
    ),
    "ENG.TAP_ONLY": Engine(CHOICE + "tap_only.dart", frozenset({"ATT.INH"}), _tap_only, draft_only=True),
    "ENG.CAUSE_EFFECT": Engine(
        CHOICE + "cause_effect.dart",
        frozenset({"COG.CAE"}),
        _cause_effect,
        derived_text_keys=_cause_effect_keys,
        speaks_texts=True,
        draft_only=True,
        item_refs=_cause_effect_refs,
    ),
}

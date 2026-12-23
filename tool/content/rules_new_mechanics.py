"""Content rules of the engines with another gesture (BK-130, docs/04 §4.3):
F8 Bubbles, F9 Coloring, F10 Build, and of the drawings they use.

Copy of the Dart presets (packages/engines/bubbles, coloring, build_steps):
params() + validate(), and of Drawing.fromJson (packages/game_engine).
Merged into ENGINES by validate.py; the drift tests compare them with the
Dart sources.

Not checked here (the rule signature gets no hints; the Dart validate()
checks it when the activity loads):
- ENG.COLORING, mode free: no hint level above 1 and no attemptsBeforeModel.
"""
from __future__ import annotations

import re

from rules_base import Engine, ParamError, _int_param, _str_map_param, _str_param

ENGINES: dict[str, Engine] = {}

PAINTS = ("yellow", "orange", "magenta", "purple", "blue", "green")
MIN_PART = 0.37
MAX_BUBBLES = 8
MAX_TRAY = 6

_TOKEN = re.compile(r"[MLQCZ]|-?\d+(?:\.\d+)?")
_NUMBERS_OF = {"M": 2, "L": 2, "Q": 4, "C": 6, "Z": 0}


# --- Drawings (drawing.dart) -------------------------------------------------


def drawing_parts(item: dict) -> list[dict]:
    visual = item.get("visual") or {}
    return visual["parts"] if visual.get("kind") == "drawing" else []


def path_points(d: str) -> list[tuple[float, float]] | None:
    """The points of a path, or None when it is not M, L, Q, C and Z with the right numbers."""
    if re.sub(r"[\s,]", "", _TOKEN.sub("", d)):
        return None
    tokens = _TOKEN.findall(d)
    if not tokens or tokens[0] != "M":
        return None
    points: list[tuple[float, float]] = []
    i = 0
    while i < len(tokens):
        count = _NUMBERS_OF.get(tokens[i])
        numbers = tokens[i + 1:i + 1 + (count or 0)]
        if count is None or len(numbers) != count or any(n in _NUMBERS_OF for n in numbers):
            return None
        points += [(float(numbers[k]), float(numbers[k + 1])) for k in range(0, count, 2)]
        i += 1 + count
    return points


def part_box(part: dict) -> tuple[float, float]:
    """Width and height of the box around a part (control points of curves included)."""
    pts: list[tuple[float, float]] = []
    for s in part["shapes"]:
        if s["kind"] == "rect":
            pts += [(s["x"], s["y"]), (s["x"] + s["w"], s["y"] + s["h"])]
        elif s["kind"] == "ellipse":
            pts += [(s["cx"] - s["rx"], s["cy"] - s["ry"]), (s["cx"] + s["rx"], s["cy"] + s["ry"])]
        else:
            pts += path_points(s["d"]) or []
    xs, ys = [p[0] for p in pts] or [0], [p[1] for p in pts] or [0]
    return max(xs) - min(xs), max(ys) - min(ys)


def drawing_errors(item: dict) -> list[tuple[str, str]]:
    """What the schema cannot say about a drawing: (field below the item, message)."""
    out = []
    seen = set()
    for i, part in enumerate(drawing_parts(item)):
        p = f"visual.parts[{i}]"
        if part["partId"] in seen:
            out.append((f"{p}.partId", f'duplicate part {part["partId"]}'))
        seen.add(part["partId"])
        if not part.get("fixed") and not part.get("label"):
            out.append((f"{p}.label", "a part the child colours or places needs a name"))
        for k, s in enumerate(part["shapes"]):
            if s["kind"] == "path" and path_points(s["d"]) is None:
                out.append((f"{p}.shapes[{k}].d", "expected a path of M, L, Q, C and Z with absolute numbers"))
    return out


def _drawing_of(items: list[dict], item_id: str, fld: str) -> dict:
    for i in items:
        if i["itemId"] == item_id and i["visual"].get("kind") == "drawing":
            return i["visual"]
    raise ParamError(fld, f'needs an item "{item_id}" with a drawing')


def _active(drawing: dict) -> list[dict]:
    return [p for p in drawing["parts"] if not p.get("fixed")]


# --- ENG.BUBBLES (bubbles.dart) ----------------------------------------------


def _bubbles(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    asks = params.get("asks")
    if not isinstance(asks, list) or not asks:
        raise ParamError("engineParams.asks", "expected at least 1 entry")
    for i, a in enumerate(asks):
        if not isinstance(a, str) or not a or a in asks[:i]:
            raise ParamError(f"engineParams.asks[{i}]", "expected a tag value, each only once")
    labels = _str_map_param(params, "askLabels")
    if len(asks) > 1 or labels:
        for a in asks:
            if a not in labels:
                raise ParamError(f"engineParams.askLabels.{a}", "every ask needs its word")
    tag = _str_param(params, "askTag")
    targets = _int_param(params, "targetCount", 1, 5)
    others = _int_param(params, "otherCount", 1, 7)
    _int_param(params, "pace", 0, 2)
    if targets + others > MAX_BUBBLES:
        raise ParamError("engineParams.otherCount", f"at most {MAX_BUBBLES} bubbles in one sky")
    pool = [i for i in items if tag in i["tags"] and all(i["tags"].get(k) == x for k, x in item_tags.items())]
    for a in asks:
        asked = sum(i["tags"][tag] == a for i in pool)
        if asked in (0, len(pool)):
            raise ParamError("engineParams.asks", f'needs items with {tag} "{a}" and items without it')
    return ["askTag", "asks", "askLabels", "targetCount", "otherCount", "pace"]


def _bubbles_words(params: dict) -> list[tuple[str, str]]:
    labels = params.get("askLabels")
    if not isinstance(labels, dict):
        return []
    return [(f"engineParams.askLabels.{k}", key) for k, key in labels.items() if isinstance(key, str)]


# --- ENG.COLORING (coloring.dart) --------------------------------------------


def _coloring(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    mode = params.get("mode")
    if mode not in ("model", "free"):
        raise ParamError("engineParams.mode", "expected model or free")
    pictures = params.get("pictures")
    if not isinstance(pictures, list) or not pictures:
        raise ParamError("engineParams.pictures", "expected at least 1 entry")
    pots = _int_param(params, "pots", 2, 6)
    if mode == "free" and pots > 5:
        raise ParamError("engineParams.pots", "at most 5 beside the finish button")
    for i, pic in enumerate(pictures):
        fld = f"engineParams.pictures[{i}]"
        if not isinstance(pic, str) or pic in pictures[:i]:
            raise ParamError(fld, "expected an item, each only once")
        drawing = _drawing_of(items, pic, fld)
        parts = _active(drawing)
        if len(parts) < 2:
            raise ParamError(fld, "needs at least 2 parts to colour")
        least = min(drawing.get("width", 100), drawing.get("height", 100)) * MIN_PART
        for part in parts:
            if min(part_box(part)) < least:
                raise ParamError(fld, f'part "{part["partId"]}" is too small to touch')
            if part.get("tint") or part["color"] not in PAINTS:
                raise ParamError(fld, f'part "{part["partId"]}" needs a paint colour without tint')
        if mode == "model" and len({p["color"] for p in parts}) > pots:
            raise ParamError(fld, "has more colours than pots")
    return ["mode", "pictures", "pots"]


def _coloring_refs(params: dict) -> list[tuple[str, str]]:
    return [(f"engineParams.pictures[{i}]", p) for i, p in enumerate(params.get("pictures") or []) if isinstance(p, str)]


# --- ENG.BUILD_STEPS (build_steps.dart) --------------------------------------


def _build_steps(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    builds = params.get("builds")
    if not isinstance(builds, list) or not builds:
        raise ParamError("engineParams.builds", "expected at least 1 entry")
    if not isinstance(params.get("showPlace", False), bool):
        raise ParamError("engineParams.showPlace", "expected true or false")
    seen = set()
    for i, b in enumerate(builds):
        fld = f"engineParams.builds[{i}]"
        if not isinstance(b, dict):
            raise ParamError(fld, "expected a JSON object")
        item = b.get("item")
        if not isinstance(item, str) or item in seen:
            raise ParamError(f"{fld}.item", "expected an item, each build only once")
        seen.add(item)
        if not isinstance(b.get("anyOrder", False), bool):
            raise ParamError(f"{fld}.anyOrder", "expected true or false")
        extras = b.get("extras", [])
        if not isinstance(extras, list):
            raise ParamError(f"{fld}.extras", "expected a JSON array")
        ids = {x["itemId"] for x in items}
        for k, e in enumerate(extras):
            if not isinstance(e, str) or e == item or e in extras[:k]:
                raise ParamError(f"{fld}.extras[{k}]", "expected another item, each only once")
            if e not in ids:
                raise ParamError(f"{fld}.extras[{k}]", f'no item "{e}"')
        steps = len(_active(_drawing_of(items, item, f"{fld}.item")))
        if steps < 2 or steps + len(extras) > MAX_TRAY:
            raise ParamError(fld, f"needs at least 2 parts, and at most {MAX_TRAY} parts and extras")
        for key in b:
            if key not in ("item", "extras", "anyOrder"):
                raise ParamError(f"{fld}.{key}", "not read by ENG.BUILD_STEPS")
    return ["builds", "showPlace"]


def _build_refs(params: dict) -> list[tuple[str, str]]:
    out = []
    for i, b in enumerate(params.get("builds") or []):
        out.append((f"engineParams.builds[{i}].item", b["item"]))
        out += [(f"engineParams.builds[{i}].extras[{k}]", e) for k, e in enumerate(b.get("extras") or [])]
    return out


ENGINES.update(
    {
        "ENG.BUBBLES": Engine(
            "packages/engines/bubbles/lib/src/bubbles.dart",
            frozenset({"ATT.SEL", "ATT.VIS", "ATT.VSR"}),
            _bubbles,
            derived_text_keys=_bubbles_words,
            speaks_texts=True,
        ),
        "ENG.COLORING": Engine(
            "packages/engines/coloring/lib/src/coloring.dart",
            frozenset({"VIS.COL", "VIS.DSC", "MOT.HEC", "MOT.FIN"}),
            _coloring,
            item_refs=_coloring_refs,
        ),
        "ENG.BUILD_STEPS": Engine(
            "packages/engines/build_steps/lib/src/build_steps.dart",
            frozenset({"COG.SEQ", "COG.PLN", "DLS.DRS"}),
            _build_steps,
            item_refs=_build_refs,
        ),
    }
)

"""Tests of tool/content/rules_new_mechanics.py (BK-130: Bubbles, Coloring, Build and drawings).

Run: python -m unittest discover -s tool/content/tests
"""
from __future__ import annotations

import copy
import json
import os
import re
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

import rules_new_mechanics as rnm  # noqa: E402
import validate as v  # noqa: E402
from rules_base import ParamError  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
E = rnm.ENGINES


def content(*parts: str) -> dict:
    with open(os.path.join(REPO, "content", *parts), encoding="utf-8") as f:
        return json.load(f)


def part(part_id: str, color: str = "blue", size: float = 40, **more) -> dict:
    return {"partId": part_id, "label": part_id, "color": color,
            "shapes": [{"kind": "rect", "x": 0, "y": 0, "w": size, "h": size}], **more}


def drawn(item_id: str, *parts: dict) -> dict:
    return {"itemId": item_id, "visual": {"kind": "drawing", "parts": list(parts)}, "label": item_id, "tags": {}}


class Rules(unittest.TestCase):
    def err(self, engine: str, params: dict, fld: str, items: list[dict], tags=None) -> None:
        with self.assertRaises(ParamError) as cm:
            E[engine].check(params, items, tags or {})
        self.assertEqual(cm.exception.field, fld, cm.exception.message)


class Bubbles(Rules):
    P = {"askTag": "color", "asks": ["blue", "green"], "askLabels": {"blue": "b", "green": "g"},
         "targetCount": 2, "otherCount": 3, "pace": 1}
    ITEMS = [{"itemId": c, "visual": {"kind": "shape"}, "tags": {"color": c}} for c in ("blue", "green", "orange")]

    def test_good(self):
        self.assertEqual(set(E["ENG.BUBBLES"].check(self.P, self.ITEMS, {})), set(self.P))

    def test_errors(self):
        for change, fld in (
            ({"asks": []}, "engineParams.asks"),
            ({"asks": ["blue", "blue"]}, "engineParams.asks[1]"),
            ({"askLabels": {"blue": "b"}}, "engineParams.askLabels.green"),
            ({"targetCount": 6}, "engineParams.targetCount"),
            ({"targetCount": 5, "otherCount": 4}, "engineParams.otherCount"),
            ({"pace": 3}, "engineParams.pace"),
            ({"asks": ["blue", "red"], "askLabels": {"blue": "b", "red": "r"}}, "engineParams.asks"),
        ):
            with self.subTest(change):
                self.err("ENG.BUBBLES", {**self.P, **change}, fld, self.ITEMS)


class Coloring(Rules):
    P = {"mode": "model", "pictures": ["house"], "pots": 3}
    ITEMS = [drawn("house", part("wall"), part("roof", "orange"), part("window", size=5, fixed=True))]

    def test_good(self):
        self.assertEqual(set(E["ENG.COLORING"].check(self.P, self.ITEMS, {})), set(self.P))
        self.assertEqual(E["ENG.COLORING"].item_refs(self.P), [("engineParams.pictures[0]", "house")])

    def test_errors(self):
        house = "engineParams.pictures[0]"
        for change, items, fld in (
            ({"mode": "copy"}, self.ITEMS, "engineParams.mode"),
            ({"pots": 7}, self.ITEMS, "engineParams.pots"),
            ({"mode": "free", "pots": 6}, self.ITEMS, "engineParams.pots"),
            ({"pictures": ["car"]}, self.ITEMS, house),
            ({"pots": 2}, [drawn("house", part("a"), part("b", "green"), part("c", "purple"))], house),
            ({}, [drawn("house", part("wall"))], house),
            ({}, [drawn("house", part("wall"), part("roof", size=20))], house),
            ({}, [drawn("house", part("wall"), part("roof", "ink"))], house),
            ({}, [drawn("house", part("wall"), part("roof", tint=0.2))], house),
        ):
            with self.subTest((change, items)):
                self.err("ENG.COLORING", {**self.P, **change}, fld, items)


class BuildSteps(Rules):
    ITEMS = [drawn("tower", part("a"), part("b"), part("c")), drawn("one", part("a")),
             {"itemId": "spoon", "visual": {"kind": "image"}, "tags": {}}]

    def test_good(self):
        p = {"builds": [{"item": "tower", "extras": ["spoon"], "anyOrder": True}], "showPlace": True}
        self.assertEqual(E["ENG.BUILD_STEPS"].check(p, self.ITEMS, {}), ["builds", "showPlace"])
        self.assertEqual([r for _, r in E["ENG.BUILD_STEPS"].item_refs(p)], ["tower", "spoon"])

    def test_errors(self):
        b = "engineParams.builds[0]"
        for build, fld in (
            ({"item": "spoon"}, f"{b}.item"),
            ({"item": "one"}, b),
            ({"item": "tower", "extras": ["cup"]}, f"{b}.extras[0]"),
            ({"item": "tower", "extras": ["spoon", "spoon"]}, f"{b}.extras[1]"),
            ({"item": "tower", "anyOrder": "yes"}, f"{b}.anyOrder"),
            ({"item": "tower", "extra": []}, f"{b}.extra"),
        ):
            with self.subTest(build):
                self.err("ENG.BUILD_STEPS", {"builds": [build]}, fld, self.ITEMS)
        self.err("ENG.BUILD_STEPS", {"builds": [{"item": "tower"}] * 2}, "engineParams.builds[1].item", self.ITEMS)


class Drawings(unittest.TestCase):
    def test_paths(self):
        self.assertEqual(rnm.path_points("M 1 2 L 3 -4.5 Q 1 1 2 2 Z"), [(1, 2), (3, -4.5), (1, 1), (2, 2)])
        for bad in ("L 1 2", "M 1", "M 1 2 3 4", "M 1 2 A 3 4", ""):
            self.assertIsNone(rnm.path_points(bad), bad)

    def test_errors(self):
        item = drawn("x", part("a"), part("a"), part("b", label=None))
        item["visual"]["parts"][2].pop("label")
        item["visual"]["parts"][2]["shapes"] = [{"kind": "path", "d": "M 1"}]
        self.assertEqual([f for f, _ in rnm.drawing_errors(item)],
                         ["visual.parts[1].partId", "visual.parts[2].label", "visual.parts[2].shapes[0].d"])

    def test_schema_refuses_unknown_fields(self):
        schema = v.load_schema("content-set.v1.schema.json")
        self.assertIn("drawingVisual", schema["$defs"])
        data = content("shared", "content-sets", "CS-PICTURES-01.json")
        broken = copy.deepcopy(data)
        broken["items"][0]["visual"]["parts"][0]["shapes"][0]["fill"] = "red"
        self.assertEqual(list(v.schema_errors(data, schema, schema)), [])
        self.assertTrue(list(v.schema_errors(broken, schema, schema)))

    def test_colours_match_dart(self):
        with open(os.path.join(REPO, "packages/game_engine/lib/src/drawing.dart"), encoding="utf-8") as f:
            body = re.search(r"enum DrawingColor \{(.*?)\}", f.read(), re.S)[1]
        names = [x.strip() for x in re.sub(r"//.*", "", body).split(",") if x.strip()]
        schema = v.load_schema("content-set.v1.schema.json")["$defs"]["drawingPart"]["properties"]["color"]["enum"]
        self.assertEqual(names, schema)
        with open(os.path.join(REPO, E["ENG.COLORING"].dart_file), encoding="utf-8") as f:
            dart = f.read()
        paints = re.search(r"paints = \[(.*?)\]", dart, re.S)[1]
        self.assertEqual(tuple(re.findall(r"DrawingColor\.(\w+)", paints)), rnm.PAINTS)
        self.assertIn(f"minPart = {rnm.MIN_PART};", dart)


if __name__ == "__main__":
    unittest.main()

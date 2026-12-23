"""Tests of tool/content/rules_choice_pairing.py (BK-084 Choice / Pairing presets, BK-086 gap drafts #27, #28).

Run: python -m unittest discover -s tool/content/tests
"""
from __future__ import annotations

import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

import rules_choice_pairing as rcp  # noqa: E402
from rules_base import ParamError  # noqa: E402
from test_validate import Fixture, has, run  # noqa: E402

E = rcp.ENGINES


def shapes() -> list[dict]:
    return [
        {"itemId": f"{s}_{c}", "tags": {"shape": s, "color": c}}
        for s in ("circle", "square", "star") for c in ("purple", "green", "blue")
    ]


def objects() -> list[dict]:
    return [
        {"itemId": "cup", "tags": {"category": "household", "function": "drink", "group": "kitchen"}},
        {"itemId": "spoon", "tags": {"category": "household", "function": "eat", "group": "kitchen"}},
        {"itemId": "bed", "tags": {"category": "household", "function": "sleep"}},
        {"itemId": "cat", "tags": {"category": "animal"}},
        {"itemId": "dog", "tags": {"category": "animal"}},
        {"itemId": "car", "tags": {"category": "vehicle"}},
    ]


class Params(unittest.TestCase):
    def err(self, engine: str, params: dict, field: str, items=None, tags=None):
        with self.assertRaises(ParamError) as c:
            E[engine].check(params, items if items is not None else objects(), tags or {})
        self.assertEqual(c.exception.field, field, c.exception.message)
        return c.exception.message

    def test_missing_part(self):
        self.assertEqual(E["ENG.MISSING_PART"].check({"optionsCount": 3}, objects(), {}), ["answerMode", "optionsCount"])
        self.err("ENG.MISSING_PART", {"optionsCount": 5}, "engineParams.optionsCount")
        self.err("ENG.MISSING_PART", {"optionsCount": 4}, "engineParams.optionsCount", items=objects()[:3])
        msg = self.err("ENG.MISSING_PART", {"optionsCount": 3, "answerMode": "drag"}, "engineParams.answerMode")
        self.assertIn("not supported yet", msg)

    def test_compare(self):
        ok = {"question": "bigger", "itemsCount": 3}
        E["ENG.COMPARE"].check(ok, objects(), {})
        self.err("ENG.COMPARE", {**ok, "question": "more"}, "engineParams.question")
        self.err("ENG.COMPARE", {**ok, "mode": "order"}, "engineParams.mode")
        self.err("ENG.COMPARE", {"dimension": "quantity", "question": "more", "itemsCount": 4, "maxCount": 3}, "engineParams.maxCount")
        self.err("ENG.COMPARE", {**ok, "maxCount": 11}, "engineParams.maxCount")
        self.err("ENG.COMPARE", ok, "contentRef", tags={"category": "none"})

    def test_social_choice(self):
        scenario = {"picture": "cat", "prompt": "p", "options": [{"text": "a", "fitting": True}, {"text": "b", "tag": "unkind"}]}
        E["ENG.SOCIAL_CHOICE"].check({"scenarios": [scenario]}, objects(), {})
        self.err("ENG.SOCIAL_CHOICE", {"scenarios": []}, "engineParams.scenarios")
        no_fit = {**scenario, "options": [{"text": "a"}, {"text": "b"}]}
        self.err("ENG.SOCIAL_CHOICE", {"scenarios": [no_fit]}, "engineParams.scenarios[0].options")
        all_fit = {**scenario, "options": [{"text": "a", "fitting": True}, {"text": "b", "fitting": True}]}
        self.err("ENG.SOCIAL_CHOICE", {"scenarios": [all_fit]}, "engineParams.scenarios[0].options")
        five = {**scenario, "options": [{"text": str(i), "fitting": i == 0} for i in range(5)]}
        self.err("ENG.SOCIAL_CHOICE", {"scenarios": [five]}, "engineParams.scenarios[0].options")
        keys = E["ENG.SOCIAL_CHOICE"].derived_text_keys({"scenarios": [scenario]})
        self.assertEqual([k for _, k in keys], ["p", "a", "b"])
        self.assertEqual(E["ENG.SOCIAL_CHOICE"].item_refs({"scenarios": [scenario]}), [("engineParams.scenarios[0].picture", "cat")])
        pictured = {**scenario, "options": [{"text": "a", "fitting": True, "picture": "dog"}, {"text": "b", "picture": "fish"}]}
        E["ENG.SOCIAL_CHOICE"].check({"scenarios": [pictured]}, objects(), {})
        self.assertEqual(
            [p for p, _ in E["ENG.SOCIAL_CHOICE"].item_refs({"scenarios": [pictured]})],
            ["engineParams.scenarios[0].picture", "engineParams.scenarios[0].options[0].picture", "engineParams.scenarios[0].options[1].picture"],
        )
        half = {**scenario, "options": [{"text": "a", "fitting": True, "picture": "dog"}, {"text": "b"}]}
        self.err("ENG.SOCIAL_CHOICE", {"scenarios": [half]}, "engineParams.scenarios[0].options")

    def test_object_function(self):
        ok = {"optionsCount": 3, "functions": ["drink", "eat", "sleep"]}
        E["ENG.OBJECT_FUNCTION"].check(ok, objects(), {})
        self.err("ENG.OBJECT_FUNCTION", {**ok, "functions": ["drink", "eat"]}, "engineParams.functions")
        self.err("ENG.OBJECT_FUNCTION", {**ok, "functions": ["drink", "eat", "fly"]}, "engineParams.functions[2]")
        self.err("ENG.OBJECT_FUNCTION", {**ok, "functions": ["drink", "drink", "eat"]}, "engineParams.functions[1]")
        self.err("ENG.OBJECT_FUNCTION", {**ok, "questionMode": "object_to_function"}, "engineParams.questionMode")
        self.err("ENG.OBJECT_FUNCTION", {**ok, "notTogether": [["drink", "fly"]]}, "engineParams.notTogether[0]")
        self.err("ENG.OBJECT_FUNCTION", {**ok, "notTogether": [["drink", "eat"]]}, "engineParams.notTogether")
        keys = [k for _, k in E["ENG.OBJECT_FUNCTION"].derived_text_keys(ok)]
        self.assertEqual(keys, ["function_drink", "function_eat", "function_sleep"])

    def test_colors_shapes(self):
        ok = {"taskMode": "find_colour", "optionsCount": 3, "colours": ["purple", "green", "blue"]}
        self.assertEqual(E["ENG.COLORS_SHAPES"].check(ok, shapes(), {}), ["taskMode", "optionsCount", "colours"])
        self.err("ENG.COLORS_SHAPES", {**ok, "taskMode": "both"}, "engineParams.taskMode", items=shapes())
        self.err("ENG.COLORS_SHAPES", {**ok, "colours": ["purple", "green", "red"]}, "contentRef", items=shapes())
        shape_mode = {"taskMode": "find_shape", "optionsCount": 3, "shapes": ["circle", "square", "star"]}
        E["ENG.COLORS_SHAPES"].check(shape_mode, shapes(), {})
        self.assertEqual([k for _, k in E["ENG.COLORS_SHAPES"].derived_text_keys(shape_mode)], ["shape_circle", "shape_square", "shape_star"])
        self.assertEqual([k for _, k in E["ENG.COLORS_SHAPES"].derived_text_keys(ok)], ["colour_purple", "colour_green", "colour_blue"])

    def test_counting(self):
        ok = {"minCount": 1, "maxCount": 5, "optionsCount": 3}
        E["ENG.COUNTING"].check(ok, objects(), {})
        self.err("ENG.COUNTING", {**ok, "minCount": 6}, "engineParams.maxCount")
        self.err("ENG.COUNTING", {**ok, "maxCount": 11}, "engineParams.maxCount")
        self.err("ENG.COUNTING", {**ok, "answerMode": "drag_n"}, "engineParams.answerMode")
        self.err("ENG.COUNTING", {**ok, "layout": "grid"}, "engineParams.layout")

    def test_match_related(self):
        pairs = [{"item": "cup", "related": "spoon"}, {"item": "cat", "related": "dog"}, {"item": "car", "related": "bed"}]
        E["ENG.MATCH_RELATED"].check({"itemsPerTrial": 3, "pairs": pairs}, objects(), {})
        self.err("ENG.MATCH_RELATED", {"itemsPerTrial": 4, "pairs": pairs}, "engineParams.pairs")
        self.err("ENG.MATCH_RELATED", {"itemsPerTrial": 2, "pairs": [{"item": "a", "related": "a"}, *pairs]}, "engineParams.pairs[0].related")
        self.err("ENG.MATCH_RELATED", {"itemsPerTrial": 2, "pairs": pairs, "relation": "part_whole"}, "engineParams.relation")
        refs = E["ENG.MATCH_RELATED"].item_refs({"pairs": pairs[:2]})
        self.assertEqual(refs[:2], [("engineParams.pairs[0].item", "cup"), ("engineParams.pairs[0].related", "spoon")])

    def test_gap_drafts(self):
        self.assertTrue(E["ENG.TAP_ONLY"].draft_only)
        self.assertTrue(E["ENG.CAUSE_EFFECT"].draft_only)
        for engine_id, engine in E.items():
            if engine_id not in ("ENG.TAP_ONLY", "ENG.CAUSE_EFFECT"):
                self.assertFalse(engine.draft_only, engine_id)
        E["ENG.TAP_ONLY"].check({"goTag": "category", "goValue": "animal", "goPercent": 50}, objects(), {})
        self.err("ENG.TAP_ONLY", {"goTag": "category", "goValue": "fruit", "goPercent": 50}, "engineParams.goValue")
        self.err("ENG.TAP_ONLY", {"goTag": "category", "goValue": "animal", "goPercent": 90}, "engineParams.goPercent")
        self.err("ENG.TAP_ONLY", {"goTag": "category", "goValue": "animal", "goPercent": 50}, "engineParams.goValue",
                 items=[i for i in objects() if i["tags"]["category"] == "animal"])
        pairs = [{"cause": "cat", "effect": "dog", "prompt": "p1"}, {"cause": "car", "effect": "bed"}]
        E["ENG.CAUSE_EFFECT"].check({"optionsCount": 2, "pairs": pairs}, objects(), {})
        self.err("ENG.CAUSE_EFFECT", {"optionsCount": 3, "pairs": pairs}, "engineParams.pairs")
        self.assertEqual(E["ENG.CAUSE_EFFECT"].derived_text_keys({"pairs": pairs}), [("engineParams.pairs[0].prompt", "p1")])
        self.assertEqual(len(E["ENG.CAUSE_EFFECT"].item_refs({"pairs": pairs})), 4)


class DemoContent(Fixture):
    """The demo activities of BK-084 / BK-086 through the whole validator."""

    OWN = ("MISSING_PART", "COMPARE_SIZE", "SOCIAL_CHOICE", "OBJECT_FUNCTION", "COLOR_FIND",
           "COUNTING", "MATCH_RELATED", "TAP_ONLY", "CAUSE_EFFECT", "CS-C3A_")

    def own_errors(self, report) -> int:
        """Errors in the files of this track (other tracks change content in parallel)."""
        return sum(1 for f in report.errors if any(o in f.file for o in self.OWN))

    def test_unknown_item_ref(self):
        self.edit("shared/activities/ACT-MATCH_RELATED-0001.json",
                  lambda a: a["engineParams"]["pairs"][0].update(related="food_pizza"))
        report = run(self.root)
        self.assertTrue(has(report, "error", "ACT-MATCH_RELATED-0001.json", "engineParams.pairs[0].related", 'no item "food_pizza"'))
        self.assertEqual(self.own_errors(report), 1)

    def test_missing_derived_text_key(self):
        self.edit("en/activities/ACT-SOCIAL_CHOICE-0001.json", lambda t: t.pop("social_sad_laugh"))
        report = run(self.root)
        self.assertTrue(has(report, "error", "ACT-SOCIAL_CHOICE-0001.json", "engineParams.scenarios[0].options[1].text", "social_sad_laugh"))

    def test_gap_draft_must_stay_draft(self):
        def approve(a):
            a["review"].update(status="approved", approvedBy="specialist-demo", date="2026-12-21")
        self.edit("shared/activities/ACT-CAUSE_EFFECT-0001.json", approve)
        report = run(self.root)
        self.assertTrue(has(report, "error", "ACT-CAUSE_EFFECT-0001.json", "review.status", "gap engine"))
        # Its draft voices (BK-119) are refused too, one error per clip (D18).
        voices = [f for f in report.errors if "uses TTS audio" in str(f)]
        self.assertEqual(len(voices), 11)  # 8 question words, 3 instructions
        self.assertEqual(self.own_errors(report), 1 + len(voices))


if __name__ == "__main__":
    unittest.main()

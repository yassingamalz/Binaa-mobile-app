"""Tests of tool/content/rules_slots_recall.py (BK-084 Slots presets, BK-085 Recall, BK-086 gap draft #26).

Run: python -m unittest discover -s tool/content/tests
"""
from __future__ import annotations

import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

import rules_slots_recall as rsr  # noqa: E402
from rules_base import ParamError  # noqa: E402
from test_validate import Fixture, has, run  # noqa: E402

E = rsr.ENGINES

DEMOS = {
    "ENG.SEQUENCE_COMPLETE": "ACT-SEQUENCE_COMPLETE-0001",
    "ENG.DRAG_PUZZLE": "ACT-DRAG_PUZZLE-0001",
    "ENG.ROUTINE_ORDER": "ACT-ROUTINE_ORDER-0001",
    "ENG.SENTENCE_BUILDER": "ACT-SENTENCE_BUILDER-0001",
    "ENG.RULE_SWITCH": "ACT-RULE_SWITCH-0001",
    "ENG.REPEAT_SEQUENCE": "ACT-REPEAT_SEQUENCE-0001",
    "ENG.WHAT_IS_MISSING": "ACT-WHAT_IS_MISSING-0001",
}


def shapes() -> list[dict]:
    return [
        {"itemId": f"{s}_{c}", "visual": {"kind": "shape"}, "tags": {"shape": s, "color": c}}
        for s in ("circle", "square", "star") for c in ("orange", "blue")
    ]


def pictures(n: int = 5) -> list[dict]:
    return [{"itemId": f"pic{i}", "visual": {"kind": "image"}, "tags": {"group": "a"}} for i in range(n)]


def err(test: unittest.TestCase, engine: str, params: dict, fld: str, items=None, tags=None) -> ParamError:
    with test.assertRaises(ParamError) as cm:
        E[engine].check(params, items if items is not None else shapes(), tags or {})
    test.assertEqual(cm.exception.field, fld, cm.exception.message)
    return cm.exception


class EngineTable(unittest.TestCase):
    def test_engines(self):
        self.assertEqual(set(E), set(DEMOS))
        self.assertTrue(E["ENG.RULE_SWITCH"].draft_only)
        self.assertEqual(
            [k for k, e in E.items() if e.draft_only], ["ENG.RULE_SWITCH"],
        )


class SequenceComplete(unittest.TestCase):
    P = {"pattern": "AB", "patternBy": "shape", "visibleLength": 6, "optionsCount": 3}

    def test_ok(self):
        self.assertIn("pattern", E["ENG.SEQUENCE_COMPLETE"].check(dict(self.P), shapes(), {}))

    def test_errors(self):
        e = "ENG.SEQUENCE_COMPLETE"
        err(self, e, {**self.P, "pattern": "ABCD"}, "engineParams.pattern")
        err(self, e, {**self.P, "visibleLength": 9}, "engineParams.visibleLength")
        err(self, e, {**self.P, "pattern": "ABC", "visibleLength": 4, "optionsCount": 4}, "engineParams.patternBy")
        err(self, e, {**self.P, "answerMode": "dragIntoSlot"}, "engineParams.answerMode")
        err(self, e, {**self.P, "sequenceType": "numbers"}, "engineParams.sequenceType")
        err(self, e, {**self.P, "missingPositions": "middle"}, "engineParams.missingPositions")


class DragPuzzle(unittest.TestCase):
    P = {"pieceCount": 4, "ghostImageOpacity": 25}

    def test_ok(self):
        E["ENG.DRAG_PUZZLE"].check(dict(self.P), pictures(), {})

    def test_errors(self):
        e = "ENG.DRAG_PUZZLE"
        err(self, e, {**self.P, "pieceCount": 6}, "engineParams.pieceCount", pictures())
        err(self, e, {**self.P, "ghostImageOpacity": 80}, "engineParams.ghostImageOpacity", pictures())
        err(self, e, {**self.P, "rotation": True}, "engineParams.rotation", pictures())
        err(self, e, {**self.P, "tapToPlace": False}, "engineParams.tapToPlace", pictures())
        err(self, e, {**self.P, "pieceShape": "jigsaw"}, "engineParams.pieceShape", pictures())
        err(self, e, dict(self.P), "contentRef.itemTags", shapes())


class RoutineOrder(unittest.TestCase):
    def test_ok_and_refs(self):
        p = {"steps": ["pic0", "pic1", "pic2"], "prefilledSteps": 1}
        E["ENG.ROUTINE_ORDER"].check(p, pictures(), {})
        self.assertEqual(E["ENG.ROUTINE_ORDER"].item_refs(p)[2], ("engineParams.steps[2]", "pic2"))

    def test_errors(self):
        e = "ENG.ROUTINE_ORDER"
        err(self, e, {"steps": ["pic0"]}, "engineParams.steps")
        err(self, e, {"steps": ["pic0", "pic0"]}, "engineParams.steps[1]")
        err(self, e, {"steps": ["pic0", "pic1"], "prefilledSteps": 2}, "engineParams.prefilledSteps")
        err(self, e, {"steps": ["pic0", "pic1"], "layout": "column"}, "engineParams.layout")


class SentenceBuilder(unittest.TestCase):
    P = {
        "sentence": [{"text": "a", "item": "pic0"}, {"text": "b"}],
        "distractorCards": [{"item": "pic1"}],
        "acceptedOrders": ["c2>c1"],
    }

    def test_ok_and_keys(self):
        e = E["ENG.SENTENCE_BUILDER"]
        e.check(dict(self.P), pictures(), {})
        self.assertEqual([k for _, k in e.derived_text_keys(self.P)], ["a", "b"])
        self.assertEqual([i for _, i in e.item_refs(self.P)], ["pic0", "pic1"])

    def test_errors(self):
        e = "ENG.SENTENCE_BUILDER"
        err(self, e, {**self.P, "sentence": [{"text": "a"}]}, "engineParams.sentence")
        err(self, e, {**self.P, "sentence": [{"text": "a"}, {}]}, "engineParams.sentence[1].text")
        err(self, e, {**self.P, "acceptedOrders": ["c1>c3"]}, "engineParams.acceptedOrders[0]")
        err(self, e, {**self.P, "localeOrders": {"ar": ["c1>c3"]}}, "engineParams.localeOrders.ar[0]")
        err(self, e, {**self.P, "localeOrders": {"fr": ["c2>c1"]}}, "engineParams.localeOrders")
        err(self, e, {**self.P, "readBack": True}, "engineParams.readBack")
        err(self, e, {**self.P, "distractorCards": [{"item": "x"}] * 3}, "engineParams.distractorCards")


class RuleSwitch(unittest.TestCase):
    P = {
        "rules": ["color", "shape"],
        "binSamples": ["circle_blue", "square_orange"],
        "switchAfter": 3,
        "ruleLabels": {"color": "rule_color", "shape": "rule_shape"},
    }

    def test_ok(self):
        E["ENG.RULE_SWITCH"].check(dict(self.P), shapes(), {})

    def test_errors(self):
        e = "ENG.RULE_SWITCH"
        err(self, e, {**self.P, "rules": ["color", "color"]}, "engineParams.rules[1]")
        err(self, e, {**self.P, "switchAfter": 0}, "engineParams.switchAfter")
        err(self, e, {**self.P, "ruleLabels": {"color": "x"}}, "engineParams.ruleLabels")
        err(self, e, {**self.P, "binSamples": ["circle_blue", "circle_orange"]}, "engineParams.binSamples")
        only_samples = [i for i in shapes() if i["itemId"] in self.P["binSamples"]]
        err(self, e, dict(self.P), "contentRef.itemTags", only_samples)


class RepeatSequence(unittest.TestCase):
    P = {"padCount": 4, "sequenceLength": 3, "playbackIntervalMs": 1000}

    def test_ok(self):
        E["ENG.REPEAT_SEQUENCE"].check(dict(self.P), pictures(), {})

    def test_errors(self):
        e = "ENG.REPEAT_SEQUENCE"
        err(self, e, {**self.P, "modality": "auditory"}, "engineParams.modality", pictures())
        err(self, e, {**self.P, "direction": "backward"}, "engineParams.direction", pictures())
        err(self, e, {**self.P, "growWithinActivity": True}, "engineParams.growWithinActivity", pictures())
        err(self, e, {**self.P, "playbackIntervalMs": 300}, "engineParams.playbackIntervalMs", pictures())
        err(self, e, {**self.P, "padCount": 6}, "engineParams.padCount", pictures())


class WhatIsMissing(unittest.TestCase):
    P = {"itemsShown": 4, "optionsCount": 3}

    def test_ok(self):
        E["ENG.WHAT_IS_MISSING"].check({**self.P, "studySeconds": 5}, pictures(), {})

    def test_errors(self):
        e = "ENG.WHAT_IS_MISSING"
        err(self, e, {**self.P, "removedCount": 2}, "engineParams.removedCount", pictures())
        err(self, e, {**self.P, "answerMode": "tapEmptyPlace"}, "engineParams.answerMode", pictures())
        err(self, e, {**self.P, "studySeconds": 1}, "engineParams.studySeconds", pictures())
        err(self, e, {**self.P, "itemsShown": 6}, "engineParams.itemsShown", pictures())


class Demos(Fixture):
    def test_demo_activities_are_clean(self):
        report = run(self.root)
        mine = [f for f in report.findings if any(a in f.file for a in DEMOS.values()) or "C3B" in f.file]
        self.assertEqual(mine, [], [str(f) for f in mine])

    def test_rule_switch_is_draft_only(self):
        rel = "shared/activities/ACT-RULE_SWITCH-0001.json"
        self.edit(rel, lambda a: a["review"].update(status="approved", approvedBy="specialist", date="2026-12-01"))
        report = run(self.root)
        self.assertTrue(has(report, "error", "ACT-RULE_SWITCH-0001.json", "review.status", ""), [str(f) for f in report.findings])

    def test_missing_routine_step(self):
        rel = "shared/activities/ACT-ROUTINE_ORDER-0001.json"
        self.edit(rel, lambda a: a["engineParams"]["steps"].__setitem__(0, "nope"))
        report = run(self.root)
        self.assertTrue(has(report, "error", "ACT-ROUTINE_ORDER-0001.json", "engineParams.steps[0]", '"nope"'))
        # Only that error in this activity (other sessions' content is not checked here).
        mine = [f for f in report.errors if "ACT-ROUTINE_ORDER-0001" in f.file]
        self.assertEqual(len(mine), 1, [str(f) for f in mine])

    def test_missing_sentence_card_text(self):
        rel = "en/activities/ACT-SENTENCE_BUILDER-0001.json"
        self.edit(rel, lambda t: t.pop("card_drinks"))
        report = run(self.root)
        self.assertTrue(
            has(report, "error", "ACT-SENTENCE_BUILDER-0001.json", "engineParams.sentence[1].text", "card_drinks"),
            [str(f) for f in report.findings],
        )

    def test_missing_rule_label_text(self):
        rel = "ar/activities/ACT-RULE_SWITCH-0001.json"
        self.edit(rel, lambda t: t.pop("rule_shape"))
        report = run(self.root)
        self.assertTrue(
            has(report, "error", "ACT-RULE_SWITCH-0001.json", "engineParams.ruleLabels.shape", "rule_shape"),
            [str(f) for f in report.findings],
        )


if __name__ == "__main__":
    unittest.main()

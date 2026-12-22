"""Tests of tool/content/rules_scene_story.py (BK-085 Scene and Story presets).

Run: python -m unittest discover -s tool/content/tests
"""
from __future__ import annotations

import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

import rules_scene_story as rss  # noqa: E402
from rules_base import ParamError  # noqa: E402
from test_validate import Fixture, has, run  # noqa: E402

E = rss.ENGINES
HIDDEN = "ACT-HIDDEN_OBJECTS-0001"
AUDIO = "ACT-AUDIO_INSTRUCTIONS-0001"
SPOT = "ACT-SPOT_DIFFERENCE-0001"
STORY = "ACT-STORY-0001"


def shapes() -> list[dict]:
    return [
        {"itemId": f"{s}_{c}", "tags": {"shape": s, "color": c}}
        for s in ("circle", "square", "star") for c in ("purple", "green")
    ]


def story_params() -> dict:
    return {
        "pages": [{"picture": "a", "text": "p1"}, {"picture": "b", "text": "p2"}, {"picture": "c", "text": "p3"}],
        "questions": [
            {"text": "q1", "afterPage": 2, "answerPage": 1, "answer": "a", "options": ["a", "b"]},
            {"text": "q2", "afterPage": 3, "answerPage": 3, "answer": "c", "options": ["c", "a", "b"]},
        ],
    }


class Params(unittest.TestCase):
    def check(self, engine: str, params: dict, items=None, tags=None):
        return E[engine].check(params, items if items is not None else shapes(), tags or {})

    def raises(self, engine: str, params: dict, fld: str, text: str, items=None):
        with self.assertRaises(ParamError) as cm:
            self.check(engine, params, items)
        self.assertEqual(cm.exception.field, fld)
        self.assertIn(text, cm.exception.message)

    def test_hidden_objects(self):
        self.assertEqual(self.check("ENG.HIDDEN_OBJECTS", {"targetCount": 2, "distractorCount": 4}),
                         ["targetCount", "distractorCount"])
        self.raises("ENG.HIDDEN_OBJECTS", {"targetCount": 6, "distractorCount": 4},
                    "engineParams.targetCount", "<= 5")
        self.raises("ENG.HIDDEN_OBJECTS", {"targetCount": 2, "distractorCount": 1},
                    "engineParams.distractorCount", ">= 2")
        self.raises("ENG.HIDDEN_OBJECTS", {"targetCount": 3, "distractorCount": 2},
                    "engineParams.targetCount", "needs 4", items=shapes()[:3])
        self.assertEqual(E["ENG.HIDDEN_OBJECTS"].trials_per, "targetCount")

    def test_audio_instructions(self):
        ok = {"commands": [{"text": "c1", "target": "circle_purple", "actionType": "tap"},
                           {"text": "c2", "target": "star_green"}], "distractorCount": 3}
        self.assertEqual(self.check("ENG.AUDIO_INSTRUCTIONS", ok), ["commands", "distractorCount"])
        self.assertEqual(E["ENG.AUDIO_INSTRUCTIONS"].derived_text_keys(ok),
                         [("engineParams.commands[0].text", "c1"), ("engineParams.commands[1].text", "c2")])
        self.assertEqual(E["ENG.AUDIO_INSTRUCTIONS"].item_refs(ok)[1],
                         ("engineParams.commands[1].target", "star_green"))
        drag = {"commands": [{"text": "c1", "target": "circle_purple", "actionType": "drag"}], "distractorCount": 3}
        self.raises("ENG.AUDIO_INSTRUCTIONS", drag, "engineParams.commands[0].actionType", "not supported yet")
        dup = {"commands": [{"text": "c1", "target": "a"}, {"text": "c2", "target": "a"}], "distractorCount": 3}
        self.raises("ENG.AUDIO_INSTRUCTIONS", dup, "engineParams.commands[1].target", "duplicate")
        self.raises("ENG.AUDIO_INSTRUCTIONS", {"commands": [], "distractorCount": 3},
                    "engineParams.commands", "at least 1")
        self.raises("ENG.AUDIO_INSTRUCTIONS", {"commands": [{"target": "a"}], "distractorCount": 3},
                    "engineParams.commands[0].text", "non-empty string")
        self.raises("ENG.AUDIO_INSTRUCTIONS", {"commands": [{"text": "c", "target": "a"}], "distractorCount": 13},
                    "engineParams.distractorCount", "<= 12")
        only = [{"itemId": "a", "tags": {}}]
        self.raises("ENG.AUDIO_INSTRUCTIONS", {"commands": [{"text": "c", "target": "a"}], "distractorCount": 1},
                    "engineParams.distractorCount", "not a target", items=only)

    def test_spot_difference(self):
        ok = {"itemCount": 4, "differenceCount": 2}
        self.assertEqual(self.check("ENG.SPOT_DIFFERENCE", ok), ["itemCount", "differenceCount", "changes"])
        self.raises("ENG.SPOT_DIFFERENCE", {"itemCount": 4, "differenceCount": 4},
                    "engineParams.differenceCount", "smaller than itemCount")
        self.raises("ENG.SPOT_DIFFERENCE", {"itemCount": 13, "differenceCount": 2}, "engineParams.itemCount", "<= 12")
        self.raises("ENG.SPOT_DIFFERENCE", {"itemCount": 6, "differenceCount": 2},
                    "engineParams.itemCount", "needs 7")
        self.check("ENG.SPOT_DIFFERENCE", {"itemCount": 6, "differenceCount": 2, "changes": ["missing"]})
        self.raises("ENG.SPOT_DIFFERENCE", {"itemCount": 4, "differenceCount": 2, "changes": ["flip"]},
                    "engineParams.changes[0]", "expected swap")
        self.raises("ENG.SPOT_DIFFERENCE", {"itemCount": 4, "differenceCount": 2, "changes": ["swap", "swap"]},
                    "engineParams.changes[1]", "duplicate")
        plain = [{"itemId": f"x{i}", "tags": {"shape": f"s{i}"}} for i in range(6)]
        self.raises("ENG.SPOT_DIFFERENCE", {"itemCount": 4, "differenceCount": 2, "changes": ["recolor"]},
                    "engineParams.changes", "recolor needs", items=plain)
        self.check("ENG.SPOT_DIFFERENCE", {"itemCount": 4, "differenceCount": 2, "changes": ["recolor"]})
        self.assertEqual(E["ENG.SPOT_DIFFERENCE"].trials_per, "differenceCount")

    def test_recolor_of(self):
        pool = shapes()
        self.assertEqual(rss._recolor_of(pool[0], pool)["itemId"], "circle_green")
        self.assertIsNone(rss._recolor_of({"itemId": "q", "tags": {"shape": "x"}}, pool))

    def test_story(self):
        ok = story_params()
        self.assertEqual(self.check("ENG.STORY", ok), ["pages", "questions"])
        keys = E["ENG.STORY"].derived_text_keys(ok)
        self.assertIn(("engineParams.pages[2].text", "p3"), keys)
        self.assertIn(("engineParams.questions[1].text", "q2"), keys)
        refs = E["ENG.STORY"].item_refs(ok)
        self.assertIn(("engineParams.pages[0].picture", "a"), refs)
        self.assertIn(("engineParams.questions[1].options[2]", "b"), refs)

        def bad(change, fld, text):
            p = story_params()
            change(p)
            self.raises("ENG.STORY", p, fld, text)

        bad(lambda p: p["questions"][0].update(afterPage=4), "engineParams.questions[0].afterPage", "<= 3")
        bad(lambda p: p["questions"][1].update(afterPage=1), "engineParams.questions[1].afterPage", "page order")
        bad(lambda p: p["questions"][0].update(answerPage=3), "engineParams.questions[0].answerPage", "<= 2")
        bad(lambda p: p["questions"][0].update(answer="z"), "engineParams.questions[0].answer", "one of the options")
        bad(lambda p: p["questions"][0].update(options=["a"]), "engineParams.questions[0].options", "at least 2")
        bad(lambda p: p["questions"][0].update(options=["a", "a"]), "engineParams.questions[0].options[1]",
            "duplicate")
        bad(lambda p: p["questions"][0].update(options=list("abcde")), "engineParams.questions[0].options",
            "at most 4")
        bad(lambda p: p["pages"][1].pop("text"), "engineParams.pages[1].text", "non-empty string")
        bad(lambda p: p.update(pages=[{"picture": "a", "text": "t"}] * 13), "engineParams.pages", "at most 12")
        bad(lambda p: p.update(questions=[]), "engineParams.questions", "at least 1")


class DemoContent(Fixture):
    # Other tracks add content in parallel: only findings in this track's files count.
    def assertOnlyErrors(self, report, *expected):
        mine = [f for f in report.errors if any(a in f.file for a in (HIDDEN, AUDIO, SPOT, STORY, "CS-C3C_"))]
        for file_end, fld, text in expected:
            self.assertTrue(has(report, "error", file_end, fld, text), [str(f) for f in mine])
        self.assertEqual(len(mine), len(expected), [str(f) for f in mine])

    def test_demo_activities_are_drafts_without_errors(self):
        report = run(self.root)
        for act in (HIDDEN, AUDIO, SPOT, STORY):
            # Words still to be recorded (U01) are listed as warnings.
            self.assertFalse(
                [f for f in report.findings if act in f.file and " recording" not in f.message and "audio not found" not in f.message], act)
            self.assertFalse([f for f in report.errors if act in f.file], act)
            data = self.read(f"shared/activities/{act}.json")
            self.assertEqual(data["review"]["status"], "draft")
            self.assertIn("[pending D6]", data["review"]["note"])

    def test_story_missing_page_text(self):
        self.edit(f"ar/activities/{STORY}.json", lambda d: d.pop("page_3"))
        self.assertOnlyErrors(
            run(self.root),
            (f"shared/activities/{STORY}.json", "engineParams.pages[2].text", '"page_3" missing'),
            (f"ar/activities/{STORY}.json", "page_3", "key missing"),
        )

    def test_story_unknown_picture(self):
        self.edit(f"shared/activities/{STORY}.json",
                  lambda d: d["engineParams"]["pages"][0].update(picture="nothing_here"))
        self.assertOnlyErrors(run(self.root), (f"{STORY}.json", "engineParams.pages[0].picture", "nothing_here"))

    def test_audio_command_text_and_target(self):
        def change(d):
            d["engineParams"]["commands"][0]["text"] = "cmd_missing"
            d["engineParams"]["commands"][1]["target"] = "vehicle_rocket"
        self.edit(f"shared/activities/{AUDIO}.json", change)
        report = run(self.root)
        self.assertTrue(has(report, "error", f"{AUDIO}.json", "engineParams.commands[1].target", "vehicle_rocket"))
        self.assertTrue(has(report, "error", f"{AUDIO}.json", "engineParams.commands[0].text", "cmd_missing"))

    def test_hidden_objects_question_count(self):
        self.edit(f"shared/activities/{HIDDEN}.json", lambda d: d.update(questionCount=5))
        self.assertOnlyErrors(run(self.root), (f"{HIDDEN}.json", "questionCount", "targetCount"))

    def test_spot_difference_unread_param_warns(self):
        self.edit(f"shared/activities/{SPOT}.json", lambda d: d["engineParams"].update(colour="x"))
        report = run(self.root)
        self.assertTrue(has(report, "warning", f"{SPOT}.json", "engineParams.colour", "not read"))


if __name__ == "__main__":
    unittest.main()

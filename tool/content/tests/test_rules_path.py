"""Tests of tool/content/rules_path.py (BK-085 Path family: ENG.TRACE #11, ENG.MAZE #22).

Run: python -m unittest discover -s tool/content/tests
"""
from __future__ import annotations

import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

import rules_path as rp  # noqa: E402
from rules_base import ParamError  # noqa: E402

E = rp.ENGINES
ITEMS = [{"itemId": "rabbit", "tags": {}}, {"itemId": "carrot", "tags": {}}]


class Trace(unittest.TestCase):
    def err(self, params: dict, field: str) -> None:
        with self.assertRaises(ParamError) as c:
            E["ENG.TRACE"].check(params, ITEMS, {})
        self.assertEqual(c.exception.field, field, c.exception.message)

    def test_ok(self):
        known = E["ENG.TRACE"].check({"paths": ["line", "circle"], "tolerance": 3, "guidance": "faded"}, ITEMS, {})
        self.assertIn("showArrows", known)

    def test_paths(self):
        self.err({"paths": []}, "engineParams.paths")
        self.err({"paths": ["letter_alef"]}, "engineParams.paths[0]")

    def test_tolerance_guidance_arrows(self):
        self.err({"paths": ["line"], "tolerance": 4}, "engineParams.tolerance")
        self.err({"paths": ["line"], "guidance": "none"}, "engineParams.guidance")
        self.err({"paths": ["line"], "showArrows": "yes"}, "engineParams.showArrows")


class Maze(unittest.TestCase):
    OK = {"cols": 4, "rows": 5, "character": "rabbit", "goal": "carrot"}

    def err(self, params: dict, field: str) -> None:
        with self.assertRaises(ParamError) as c:
            E["ENG.MAZE"].check({**self.OK, **params}, ITEMS, {})
        self.assertEqual(c.exception.field, field, c.exception.message)

    def test_ok_and_refs(self):
        E["ENG.MAZE"].check(self.OK, ITEMS, {})
        self.assertEqual(
            E["ENG.MAZE"].item_refs(self.OK),
            [("engineParams.character", "rabbit"), ("engineParams.goal", "carrot")],
        )

    def test_errors(self):
        self.err({"cols": 9}, "engineParams.cols")
        self.err({"rows": 2}, "engineParams.rows")
        self.err({"startCorner": "bottom_left"}, "engineParams.startCorner")
        self.err({"input": "swipe"}, "engineParams.input")
        self.err({"goal": "rabbit"}, "engineParams.goal")


if __name__ == "__main__":
    unittest.main()

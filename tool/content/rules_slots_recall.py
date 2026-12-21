"""Content rules of the F3 Slots presets of BK-084, the gap draft #26 of BK-086 and F6 Recall of BK-085.

Copy of the Dart presets (packages/engines/*): params() + validate().
Merged into ENGINES by validate.py; the drift tests compare them with the
Dart sources.
"""
from __future__ import annotations

from rules_base import Engine, ParamError, _int_param, _pool, _str_map_param, _str_param  # noqa: F401

ENGINES: dict[str, Engine] = {}

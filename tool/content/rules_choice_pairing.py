"""Content rules of the F1 Choice and F2 Pairing presets of BK-084 and the gap drafts #27, #28 of BK-086.

Copy of the Dart presets (packages/engines/*): params() + validate().
Merged into ENGINES by validate.py; the drift tests compare them with the
Dart sources.
"""
from __future__ import annotations

from rules_base import Engine, ParamError, _int_param, _pool, _str_map_param, _str_param  # noqa: F401

ENGINES: dict[str, Engine] = {}

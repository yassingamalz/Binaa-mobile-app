"""Content rules of the F4 Scene and F7 Story of BK-085.

Copy of the Dart presets (packages/engines/*): params() + validate().
Merged into ENGINES by validate.py; the drift tests compare them with the
Dart sources.
"""
from __future__ import annotations

from rules_base import Engine, ParamError, _int_param, _pool, _str_map_param, _str_param  # noqa: F401

ENGINES: dict[str, Engine] = {}

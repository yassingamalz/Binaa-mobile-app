"""Content rules of the F5 Path of BK-085 (Flame, D3).

Copy of the Dart presets (packages/engines/*): params() + validate().
Merged into ENGINES by validate.py; the drift tests compare them with the
Dart sources.
"""
from __future__ import annotations

from rules_base import Engine, ParamError, _int_param, _pool, _str_map_param, _str_param  # noqa: F401

ENGINES: dict[str, Engine] = {}

_PATH = "packages/engines/path/lib/src/"

_SHAPES = ("line", "zigzag", "wave", "circle", "square", "triangle")


def _optional_choice(params: dict, key: str, allowed: tuple, default: str) -> str:
    v = params.get(key)
    if v is None:
        return default
    if v not in allowed:
        raise ParamError(f"engineParams.{key}", f"expected {', '.join(allowed)}")
    return v


# --- ENG.TRACE (trace.dart) --------------------------------------------------


def _trace(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    paths = params.get("paths")
    if not isinstance(paths, list) or not paths:
        raise ParamError("engineParams.paths", "expected at least 1 path")
    for i, p in enumerate(paths):
        if p not in _SHAPES:
            raise ParamError(f"engineParams.paths[{i}]", f"expected one of {', '.join(_SHAPES)}")
    if params.get("tolerance") is not None:
        _int_param(params, "tolerance", 1, 3)
    _optional_choice(params, "guidance", ("dotted", "faded", "start_dot"), "dotted")
    arrows = params.get("showArrows")
    if arrows is not None and not isinstance(arrows, bool):
        raise ParamError("engineParams.showArrows", "expected true or false")
    return ["paths", "tolerance", "guidance", "showArrows"]


# --- ENG.MAZE (maze.dart) ----------------------------------------------------


def _maze(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    _optional_choice(params, "startCorner", ("top_left", "top_right"), "top_left")
    _optional_choice(params, "input", ("drag", "tap", "pad"), "tap")
    _int_param(params, "cols", 3, 8)
    _int_param(params, "rows", 3, 8)
    character = _str_param(params, "character")
    goal = _str_param(params, "goal")
    if character == goal:
        raise ParamError("engineParams.goal", "the goal must differ from the character")
    return ["startCorner", "input", "cols", "rows", "character", "goal"]


def _maze_refs(params: dict) -> list[tuple[str, str]]:
    return [
        (f"engineParams.{k}", params[k]) for k in ("character", "goal") if isinstance(params.get(k), str)
    ]


ENGINES.update(
    {
        "ENG.TRACE": Engine(
            _PATH + "trace.dart",
            frozenset({"MOT.TRC", "MOT.FNG", "MOT.HEC", "ACA.WRR"}),
            _trace,
        ),
        "ENG.MAZE": Engine(
            _PATH + "maze.dart",
            frozenset({"COG.PLN", "VIS.SPA"}),
            _maze,
            item_refs=_maze_refs,
        ),
    }
)

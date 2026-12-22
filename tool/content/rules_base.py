"""Shared helpers of the engine rules (tool/content/validate.py, rules_*.py).

The engine rules are a copy of the Dart presets in packages/engines/*.
Each family keeps its rules in its own module (rules_<family>.py) so that
families can be added in parallel; validate.py merges them into ENGINES.
"""
from __future__ import annotations

from dataclasses import dataclass
from typing import Callable


class ParamError(Exception):
    def __init__(self, fld: str, message: str):
        super().__init__(message)
        self.field = fld
        self.message = message


def _int_param(params: dict, key: str, lo: int, hi: int) -> int:
    v = params.get(key)
    p = f"engineParams.{key}"
    if not isinstance(v, int) or isinstance(v, bool):
        raise ParamError(p, "expected an integer")
    if v < lo:
        raise ParamError(p, f"must be >= {lo}")
    if v > hi:
        raise ParamError(p, f"must be <= {hi}")
    return v


def _str_param(params: dict, key: str) -> str:
    v = params.get(key)
    if isinstance(v, str) and v.strip():
        return v
    raise ParamError(f"engineParams.{key}", "expected a non-empty string")


def _str_map_param(params: dict, key: str) -> dict[str, str]:
    v = params.get(key)
    if v is None:
        return {}
    if not isinstance(v, dict):
        raise ParamError(f"engineParams.{key}", "expected a JSON object")
    for k, s in v.items():
        if not isinstance(s, str):
            raise ParamError(f"engineParams.{key}.{k}", "expected a string")
    return v


def _pool(items: list[dict], item_tags: dict[str, str], key: str) -> list[dict]:
    return [
        i for i in items
        if all(i["tags"].get(k) == v for k, v in item_tags.items()) and key in i["tags"]
    ]



@dataclass(frozen=True)
class Engine:
    dart_file: str
    eligible_skills: frozenset[str]
    check: Callable[[dict, list[dict], dict], list[str]]
    # engineParams whose values are text keys of the locale texts.
    text_key_maps: tuple[str, ...] = ()
    # engineParams key whose value must divide questionCount (one trial per unit).
    trials_per: str | None = None
    # Text keys the engine derives from engineParams: (field, key) pairs.
    derived_text_keys: Callable[[dict], list[tuple[str, str]]] | None = None
    # The questions depend on these texts, so they are spoken (U01, Dart
    # EnginePreset.allPromptWords): each needs a recording in promptAudio.
    speaks_texts: bool = False
    # Gap engines #26–#28 (D29: after the pilot, with clinical-owner approval):
    # only review status "draft" is accepted until the clinical owner (D6) approves.
    draft_only: bool = False
    # Content-set item IDs the engine reads from engineParams: (field, item ID) pairs.
    item_refs: Callable[[dict], list[tuple[str, str]]] | None = None

#!/usr/bin/env python3
"""BK-053 content validator: checks content/ (D17) before it reaches a child.

Run from the repository root (Python 3.9+, standard library only):
    python3 tool/content/validate.py
Exit code 1 when there is an error; warnings never fail the run unless
--warnings-as-errors is given. CI job `content` (.github/workflows/content.yml)
runs the same command.

What it checks (docs/12 §8.4, docs/17 §9.1):
  - every JSON file of content/shared, content/ar, content/en parses;
  - activities, content sets and locale texts against the JSON schemas in
    tool/content/schemas/ (one file per schema version);
  - the rules of the app's loader that a schema cannot express
    (ActivityConfig, ContentSet, ContentStrings in packages/game_engine,
    and the engine presets in packages/engines/*): instructions per locale,
    hint levels ascending, primary skill eligible for the engine,
    engineParams and the content set they need;
  - file name = ID, IDs unique, engineId known (docs/04 §4) and played by
    this app version, domain and skill IDs in docs/03-skill-taxonomy.md;
  - contentRef points to an existing content set;
  - text keys: every key an activity or item uses exists in each declared
    locale, and ar and en have the same keys;
  - referenced files exist: a missing picture is an error, missing audio a
    warning (voices are postponed, BK-061 / D18);
  - the app's copy apps/binaa_app/assets/content/ is identical to content/
    (tool/content/bundle.py) and pubspec.yaml lists every folder it needs;
  - off-screen tasks and general parent guidance (BK-090): schema, file
    name = ID, domain and skills in the taxonomy, texts for every declared
    locale with the same keys (and the same number of tips) in ar and en;
  - BK-115: content/manifest.json (tool/content/manifest.py) lists every
    asset file with origin, licence, aiGenerated, audioOrigin, and bytes,
    sha256 and picture size match the file; TTS audio only in "draft"
    activities (NFR-CONT-04); the assets of each activity fit
    BUDGET_BYTES_PER_ACTIVITY (NFR-PERF-05); with --base <git ref>, an
    activity or content set whose JSON or texts changed has a greater
    version than in that ref.

The engine rules below are a copy of the Dart presets. When a preset in
packages/engines changes, change ENGINES here too (the tests name the
Dart files they mirror).
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from dataclasses import dataclass, field
from typing import Any, Callable

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(HERE))
SCHEMA_DIR = os.path.join(HERE, "schemas")

LOCALES = ("ar", "en")
TOPS = ("shared",) + LOCALES
# Same list as tool/content/bundle.py: other files are not copied into the app.
BUNDLED_KINDS = (".json", ".mp3", ".png", ".webp", ".m4a")
AUDIO_KINDS = (".mp3", ".m4a")
IMAGE_KINDS = (".png", ".webp")
ACTIVITY_SCHEMA_VERSIONS = (1,)  # activitySchemaVersion in activity_config.dart
APP_COPY = os.path.join("apps", "binaa_app", "assets", "content")
APP_PUBSPEC = os.path.join("apps", "binaa_app", "pubspec.yaml")
TAXONOMY_DOC = os.path.join("docs", "03-skill-taxonomy.md")
CATALOG_DOC = os.path.join("docs", "04-game-engine-catalog.md")
# BK-115 / NFR-PERF-05: largest download of one activity (the files of
# activity_assets()). 2 MiB (D79, user 2026-12-22): the largest
# activities measured on 2026-12-21 use all 36 pictures of CS-OBJECTS-01,
# 1,001,002 bytes (e.g. ACT-MATCH_OBJECT-0001), so 2 MB leaves room for the recorded voices (BK-061) and still
# fails a picture that slips in at the 1024 px master size. docs/17 §6.2.
BUDGET_BYTES_PER_ACTIVITY = 2 * 1024 * 1024
# BK-115: the asset manifest lives next to the content, outside the folders
# bundle.py copies into the app (so the app copy check ignores it).
MANIFEST_FILE = "manifest.json"
# BK-090: home content that is not a game. kind -> (shared schema, texts schema, ID field).
HOME_KINDS = {
    "offscreen-tasks": ("offscreen-task.v1.schema.json", "offscreen-task-texts.v1.schema.json", "taskId"),
    "parent-guidance": ("parent-guidance.v1.schema.json", "parent-guidance-texts.v1.schema.json", "guideId"),
}


# --------------------------------------------------------------------------
# Report


@dataclass
class Finding:
    level: str  # "error" | "warning"
    file: str  # path relative to the repository root, "/" separators
    field: str  # JSON field path, "" for the whole file
    message: str

    def __str__(self) -> str:
        where = f"{self.file}: {self.field}" if self.field else self.file
        return f"{self.level.upper()} {where}: {self.message}"


@dataclass
class Report:
    findings: list[Finding] = field(default_factory=list)
    notes: list[str] = field(default_factory=list)  # information, never a failure

    def error(self, file: str, fld: str, message: str) -> None:
        self.findings.append(Finding("error", file, fld, message))

    def warning(self, file: str, fld: str, message: str) -> None:
        self.findings.append(Finding("warning", file, fld, message))

    @property
    def errors(self) -> list[Finding]:
        return [f for f in self.findings if f.level == "error"]

    @property
    def warnings(self) -> list[Finding]:
        return [f for f in self.findings if f.level == "warning"]


def join_path(prefix: str, key: str | int) -> str:
    if isinstance(key, int):
        return f"{prefix}[{key}]"
    return f"{prefix}.{key}" if prefix else key


# --------------------------------------------------------------------------
# Minimal JSON Schema (draft 2020-12 subset used by tool/content/schemas)

SUPPORTED_KEYWORDS = {
    "$schema", "$id", "$defs", "$ref", "title", "description",
    "type", "properties", "required", "additionalProperties",
    "enum", "const", "pattern", "minimum", "maximum",
    "minItems", "maxItems", "items", "uniqueItems", "oneOf",
}


def _type_ok(value: Any, t: str) -> bool:
    if t == "null":
        return value is None
    if t == "boolean":
        return isinstance(value, bool)
    if t == "integer":
        return isinstance(value, int) and not isinstance(value, bool)
    if t == "number":
        return isinstance(value, (int, float)) and not isinstance(value, bool)
    if t == "string":
        return isinstance(value, str)
    if t == "array":
        return isinstance(value, list)
    if t == "object":
        return isinstance(value, dict)
    raise ValueError(f"unsupported type {t}")


def _describe(value: Any) -> str:
    if value is None:
        return "null"
    if isinstance(value, bool):
        return "a boolean"
    if isinstance(value, (int, float)):
        return "a number"
    if isinstance(value, str):
        return "a string"
    if isinstance(value, list):
        return "a list"
    return "an object"


def schema_errors(value: Any, schema: dict, root: dict, path: str = "") -> list[tuple[str, str]]:
    """Returns (field path, message) pairs; empty when [value] is valid."""
    out: list[tuple[str, str]] = []
    if "$ref" in schema:
        ref = schema["$ref"]
        if not ref.startswith("#/$defs/"):
            raise ValueError(f"unsupported $ref {ref}")
        return schema_errors(value, root["$defs"][ref[len("#/$defs/"):]], root, path)
    here = path or "$"

    if "oneOf" in schema:
        branches = schema["oneOf"]
        results = [schema_errors(value, b, root, path) for b in branches]
        ok = [r for r in results if not r]
        if len(ok) == 1:
            return out
        if len(ok) > 1:
            return [(here, "matches more than one allowed form")]
        # Pick the branch the value means (same "kind" const), else a summary.
        if isinstance(value, dict) and "kind" in value:
            for b, r in zip(branches, results):
                target = root["$defs"][b["$ref"][len("#/$defs/"):]] if "$ref" in b else b
                kind = target.get("properties", {}).get("kind", {}).get("const")
                if kind == value["kind"]:
                    return r
            kinds = []
            for b in branches:
                target = root["$defs"][b["$ref"][len("#/$defs/"):]] if "$ref" in b else b
                k = target.get("properties", {}).get("kind", {}).get("const")
                if k:
                    kinds.append(f'"{k}"')
            return [(join_path(path, "kind"), "expected " + " or ".join(kinds))]
        # Only one branch has the value's type: its errors are the useful ones.
        typed = [r for b, r in zip(branches, results) if not any(m.startswith("expected ") and p == here for p, m in r)]
        if len(typed) == 1:
            return typed[0]
        return [(here, _oneof_summary(branches, root))]

    types = schema.get("type")
    if types is not None:
        tlist = types if isinstance(types, list) else [types]
        if not any(_type_ok(value, t) for t in tlist):
            return [(here, f"expected {' or '.join(tlist)}, found {_describe(value)}")]
    if "const" in schema and value != schema["const"]:
        return [(here, f"expected {json.dumps(schema['const'])}")]
    if "enum" in schema and value not in schema["enum"]:
        return [(here, "expected one of " + ", ".join(json.dumps(e) for e in schema["enum"]))]

    if isinstance(value, str) and "pattern" in schema:
        if not re.search(schema["pattern"], value):
            if schema["pattern"] == "\\S":
                out.append((here, "expected a non-empty string"))
            else:
                out.append((here, f"does not match {schema['pattern']}"))
    if isinstance(value, (int, float)) and not isinstance(value, bool):
        if "minimum" in schema and value < schema["minimum"]:
            out.append((here, f"must be >= {schema['minimum']}"))
        if "maximum" in schema and value > schema["maximum"]:
            out.append((here, f"must be <= {schema['maximum']}"))
    if isinstance(value, list):
        if "minItems" in schema and len(value) < schema["minItems"]:
            out.append((here, f"expected at least {schema['minItems']} entries"))
        if "maxItems" in schema and len(value) > schema["maxItems"]:
            out.append((here, f"expected at most {schema['maxItems']} entries"))
        if schema.get("uniqueItems"):
            seen: list[Any] = []
            for i, v in enumerate(value):
                if v in seen:
                    out.append((join_path(path, i), "duplicate entry"))
                seen.append(v)
        if "items" in schema:
            for i, v in enumerate(value):
                out += schema_errors(v, schema["items"], root, join_path(path, i))
    if isinstance(value, dict):
        props = schema.get("properties", {})
        for key in schema.get("required", []):
            if value.get(key) is None:
                out.append((join_path(path, key), "required"))
        extra = schema.get("additionalProperties", True)
        for key, v in value.items():
            p = join_path(path, key)
            if key in props:
                out += schema_errors(v, props[key], root, p)
            elif extra is False:
                out.append((p, "unknown field"))
            elif isinstance(extra, dict):
                out += schema_errors(v, extra, root, p)
    return out


def _oneof_summary(branches: list, root: dict) -> str:
    names = []
    for b in branches:
        t = root["$defs"][b["$ref"][len("#/$defs/"):]] if "$ref" in b else b
        names.append("{" + ", ".join(t.get("required", [])) + "}" if t.get("type") == "object" else t.get("type", "?"))
    return "expected " + " or ".join(str(n) for n in names)


def load_schema(name: str) -> dict:
    with open(os.path.join(SCHEMA_DIR, name), encoding="utf-8") as f:
        return json.load(f)


# --------------------------------------------------------------------------
# Engine presets (copy of packages/engines/*/lib/src/*.dart)


import manifest as manifest_mod  # noqa: E402
from rules_base import (  # noqa: E402,F401  (re-exported for the tests)
    Engine,
    ParamError,
    _int_param,
    _pool,
    _str_map_param,
    _str_param,
)


EMOTION_TASK_MODES = ("word_to_face",)


def _emotion_set(params: dict, options: int) -> list[str]:
    v = params.get("emotionSet")
    p = "engineParams.emotionSet"
    if not isinstance(v, list):
        raise ParamError(p, "expected a list")
    out: list[str] = []
    for i, e in enumerate(v):
        if not isinstance(e, str) or not e.strip():
            raise ParamError(f"{p}[{i}]", "expected a non-empty string")
        if e in out:
            raise ParamError(f"{p}[{i}]", f'duplicate emotion "{e}"')
        out.append(e)
    if len(out) < options:
        raise ParamError(p, f"needs at least optionsCount ({options}) emotions")
    return out


def _emotion_faces(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """emotion_faces.dart EmotionFacesPreset.params + validate."""
    mode = _str_param(params, "taskMode")
    if mode not in EMOTION_TASK_MODES:
        raise ParamError("engineParams.taskMode", f'task mode "{mode}" is not supported yet; expected one of {", ".join(EMOTION_TASK_MODES)}')
    options = _int_param(params, "optionsCount", 2, 4)
    emotions = _emotion_set(params, options)
    faces: dict[str, set[str]] = {}
    for i in _pool(items, item_tags, "emotion"):
        if i["tags"]["emotion"] in emotions and "character" in i["tags"]:
            faces.setdefault(i["tags"]["character"], set()).add(i["tags"]["emotion"])
    if not faces:
        raise ParamError("contentRef", 'needs items with tags "emotion" (one of the emotionSet) and "character"')
    for character, found in sorted(faces.items()):
        if len(found) < options:
            raise ParamError("contentRef", f'character "{character}" has faces of {len(found)} emotions; needs at least optionsCount ({options})')
    return ["taskMode", "optionsCount", "emotionSet"]


def _emotion_word_keys(params: dict) -> list[tuple[str, str]]:
    """Text keys emotion_faces.dart reads: EmotionFacesPreset.wordKey."""
    v = params.get("emotionSet")
    if not isinstance(v, list):
        return []
    return [(f"engineParams.emotionSet[{i}]", f"emotion_{e}") for i, e in enumerate(v) if isinstance(e, str)]


def _odd_one_out(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """odd_one_out.dart OddOneOutPreset.params + validate."""
    per_trial = _int_param(params, "itemsPerTrial", 3, 6)
    basis = _str_param(params, "basis")
    members = params.get("members", "same")
    if members not in ("same", "distinct"):
        raise ParamError("engineParams.members", 'expected "same" or "distinct"')
    pool = _pool(items, item_tags, basis)
    if len({i["tags"][basis] for i in pool}) < 2:
        raise ParamError("contentRef", f'needs items with at least two values of tag "{basis}"')
    if members == "distinct":
        counts: dict[str, int] = {}
        for i in pool:
            counts[i["tags"][basis]] = counts.get(i["tags"][basis], 0) + 1
        if not any(c >= per_trial - 1 for c in counts.values()):
            raise ParamError(
                "contentRef",
                f'members "distinct" needs a value of tag "{basis}" with at least {per_trial - 1} items',
            )
    return ["itemsPerTrial", "basis", "members"]


SOUND_TYPES = ("spoken_word",)


def _sound_picture(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """sound_picture.dart SoundPicturePreset.params + validate (BK-056).

    Every activity of this project lists both locales, so both need enough
    recorded words."""
    sound_type = _str_param(params, "soundType")
    if sound_type not in SOUND_TYPES:
        raise ParamError("engineParams.soundType", f'sound type "{sound_type}" is not supported yet; expected one of {", ".join(SOUND_TYPES)}')
    options = _int_param(params, "optionsCount", 2, 4)
    label = params.get("showTextLabel", False)
    if not isinstance(label, bool):
        raise ParamError("engineParams.showTextLabel", "expected true or false")
    if params.get("distractors", "any") not in ("any", "same_group"):
        raise ParamError("engineParams.distractors", 'expected "any" or "same_group"')
    pool = [i for i in items if i.get("audio") and all(i["tags"].get(k) == val for k, val in item_tags.items())]
    for loc in LOCALES:
        words = {i["tags"].get("name", i["itemId"]) for i in pool if (i.get("audio") or {}).get(loc)}
        if len(words) < options:
            raise ParamError(
                "contentRef",
                f'needs items with "audio.{loc}" and at least optionsCount ({options}) different "name" tags; found {len(words)}',
            )
    return ["soundType", "optionsCount", "showTextLabel", "distractors"]


def _match_identical(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """match_identical.dart MatchIdenticalPreset.params + validate."""
    per_trial = _int_param(params, "itemsPerTrial", 2, 6)
    basis = _str_param(params, "basis")
    pool = _pool(items, item_tags, basis)
    if len({i["tags"][basis] for i in pool}) < 2:
        raise ParamError("contentRef", f'needs items with at least two values of tag "{basis}"')
    if len(pool) < per_trial:
        raise ParamError(
            "engineParams.itemsPerTrial",
            f"needs {per_trial} different items, the content has {len(pool)}",
        )
    return ["itemsPerTrial", "basis"]


def _memory_cards(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """memory_cards.dart MemoryCardsPreset.params + validate (questionCount: Engine.trials_per)."""
    pair_type = params.get("pairType")
    if pair_type is not None and pair_type != "identical":
        raise ParamError("engineParams.pairType", 'only "identical" is supported')
    pairs = _int_param(params, "pairCount", 2, 8)
    _int_param(params, "flipBackDelayMs", 0, 5000)
    pool = [i for i in items if all(i["tags"].get(k) == v for k, v in item_tags.items())]
    if len(pool) < pairs:
        raise ParamError("engineParams.pairCount", f"needs {pairs} different items, the content has {len(pool)}")
    return ["pairCount", "pairType", "flipBackDelayMs"]


def _category_sort(params: dict, items: list[dict], item_tags: dict) -> list[str]:
    """category_sort.dart CategorySortPreset.params + validate."""
    raw = params.get("bins")
    if not isinstance(raw, list):
        raise ParamError("engineParams.bins", "expected a list")
    if len(raw) < 2 or len(raw) > 4:
        raise ParamError("engineParams.bins", "expected 2–4 bins")
    bins: list[str] = []
    for i, v in enumerate(raw):
        if not isinstance(v, str) or not v.strip():
            raise ParamError(f"engineParams.bins[{i}]", "expected a tag value")
        if v in bins:
            raise ParamError(f"engineParams.bins[{i}]", "duplicate bin")
        bins.append(v)
    sort_by = _str_param(params, "sortBy")
    labels = _str_map_param(params, "binLabels")
    samples = _str_map_param(params, "binSamples")
    pool = _pool(items, item_tags, sort_by)
    if not pool:
        raise ParamError("engineParams.sortBy", f'no item of the content set has tag "{sort_by}"')
    for i, b in enumerate(bins):
        if not any(item["tags"].get(sort_by) == b for item in pool):
            raise ParamError(f"engineParams.bins[{i}]", f'no item has {sort_by} "{b}"')
    for name, m in (("binLabels", labels), ("binSamples", samples)):
        for key in m:
            if key not in bins:
                raise ParamError(f"engineParams.{name}.{key}", f'"{key}" is not one of the bins')
    for key, item_id in samples.items():
        match = [i for i in items if i["itemId"] == item_id]
        if not match or match[0]["tags"].get(sort_by) != key:
            raise ParamError(f"engineParams.binSamples.{key}", f'expected an item with {sort_by} "{key}"')
    return ["bins", "sortBy", "binLabels", "binSamples"]


ENGINES: dict[str, Engine] = {
    "ENG.ODD_ONE_OUT": Engine(
        "packages/engines/choice/lib/src/odd_one_out.dart",
        frozenset({"COG.CLS", "COG.LOG", "VIS.DSC"}),
        _odd_one_out,
    ),
    "ENG.MATCH_IDENTICAL": Engine(
        "packages/engines/pairing/lib/src/match_identical.dart",
        frozenset({"VIS.MAS", "VIS.DSC"}),
        _match_identical,
    ),
    "ENG.MEMORY_CARDS": Engine(
        "packages/engines/pairing/lib/src/memory_cards.dart",
        frozenset({"COG.MEM", "VIS.MEM"}),
        _memory_cards,
        trials_per="pairCount",
    ),
    "ENG.CATEGORY_SORT": Engine(
        "packages/engines/slots/lib/src/category_sort.dart",
        frozenset({"COG.CLS", "VIS.MAS"}),
        _category_sort,
        text_key_maps=("binLabels",),
    ),
    "ENG.SOUND_PICTURE": Engine(
        "packages/engines/choice/lib/src/sound_picture.dart",
        frozenset({"AUD.REC", "AUD.ENV", "AUD.DSC", "LNG.REC", "LNG.VOC"}),
        _sound_picture,
    ),
    "ENG.EMOTION_FACES": Engine(
        "packages/engines/choice/lib/src/emotion_faces.dart",
        frozenset({"SOC.EMR"}),
        _emotion_faces,
        derived_text_keys=_emotion_word_keys,
        speaks_texts=True,
    ),
}

# Families added in Wave C (BK-084, BK-085, BK-086): one rules module per
# track, merged here. A module never redefines an engine of another one.
import rules_choice_pairing  # noqa: E402
import rules_new_mechanics  # noqa: E402
import rules_path  # noqa: E402
import rules_scene_story  # noqa: E402
import rules_slots_recall  # noqa: E402

RULE_MODULES = (rules_choice_pairing, rules_slots_recall, rules_scene_story, rules_path, rules_new_mechanics)
for _module in RULE_MODULES:
    for _engine_id, _engine in _module.ENGINES.items():
        if _engine_id in ENGINES:
            raise RuntimeError(f"{_engine_id} defined twice ({_module.__name__})")
        ENGINES[_engine_id] = _engine


# --------------------------------------------------------------------------
# Reference lists read from the docs (single source, not copied here)


def read_taxonomy(root: str, report: Report) -> tuple[set[str], set[str]]:
    path = os.path.join(root, TAXONOMY_DOC)
    rel = TAXONOMY_DOC.replace(os.sep, "/")
    try:
        with open(path, encoding="utf-8") as f:
            text = f.read()
    except OSError:
        report.error(rel, "", "missing: skill IDs cannot be checked")
        return set(), set()
    skills = set(re.findall(r"^\| `([A-Z]{3}\.[A-Z]{3}(?:\.[0-9]{2})?)` \|", text, re.M))
    if not skills:
        report.error(rel, "", "no skill rows found (| `XXX.YYY` | …)")
    return skills, {s.split(".")[0] for s in skills}


def read_catalog_engines(root: str, report: Report) -> set[str]:
    path = os.path.join(root, CATALOG_DOC)
    rel = CATALOG_DOC.replace(os.sep, "/")
    try:
        with open(path, encoding="utf-8") as f:
            text = f.read()
    except OSError:
        report.error(rel, "", "missing: engine IDs cannot be checked")
        return set()
    ids = set(re.findall(r"^#### [0-9]+ · .*`(ENG\.[A-Z_]+)`", text, re.M))
    if not ids:
        report.error(rel, "", "no engine headings found (#### n · … – `ENG.X`)")
    return ids


# --------------------------------------------------------------------------
# Validator


def rel(root: str, path: str) -> str:
    try:
        return os.path.relpath(path, root).replace(os.sep, "/")
    except ValueError:  # another drive (publish.py validating a copy)
        return path.replace(os.sep, "/")


class Validator:
    """[root]: repository root (docs and the app copy are read there).
    [content]: content folder, default <root>/content (publish.py validates a
    copy). [app_copy]: compare the app's bundled copy with the content.
    [base]: git ref for the version check (None: skipped)."""

    def __init__(self, root: str, content: str | None = None, app_copy: bool = True, base: str | None = None):
        self.root = os.path.abspath(root)
        self.content = os.path.abspath(content) if content else os.path.join(self.root, "content")
        self.app_copy = app_copy
        self.base = base
        self.manifest: dict[str, dict] = {}  # file -> entry (valid entries only)
        self.activity_bytes: dict[str, int] = {}  # activityId -> bytes of its assets
        self.report = Report()
        self.activity_schema = {v: load_schema(f"activity.v{v}.schema.json") for v in ACTIVITY_SCHEMA_VERSIONS}
        self.set_schema = load_schema("content-set.v1.schema.json")
        self.strings_schema = load_schema("locale-strings.v1.schema.json")
        self.activities: dict[str, tuple[str, dict]] = {}  # id -> (file, json)
        self.sets: dict[str, tuple[str, dict]] = {}
        self.strings: dict[tuple[str, str, str], tuple[str, dict]] = {}  # (locale, kind, id)
        self.valid_activities: set[str] = set()
        self.valid_sets: set[str] = set()
        self.home_schemas = {
            kind: (load_schema(shared), load_schema(texts)) for kind, (shared, texts, _) in HOME_KINDS.items()
        }

    # -- helpers ------------------------------------------------------------

    def _load_json(self, path: str) -> Any:
        r = rel(self.root, path)
        try:
            with open(path, encoding="utf-8") as f:
                return json.load(f)
        except UnicodeDecodeError:
            self.report.error(r, "", "not UTF-8")
        except json.JSONDecodeError as e:
            self.report.error(r, f"line {e.lineno} column {e.colno}", f"invalid JSON: {e.msg}")
        return _INVALID

    def _schema(self, file: str, value: Any, schema: dict) -> bool:
        errs = schema_errors(value, schema, schema)
        for p, m in errs:
            self.report.error(file, p, m)
        return not errs

    def _json_files(self, *parts: str) -> list[str]:
        d = os.path.join(self.content, *parts)
        if not os.path.isdir(d):
            return []
        return sorted(os.path.join(d, f) for f in os.listdir(d) if f.endswith(".json"))

    # -- run ----------------------------------------------------------------

    def run(self) -> Report:
        if not os.path.isdir(self.content):
            self.report.error("content", "", "folder not found")
            return self.report
        self.skills, self.domains = read_taxonomy(self.root, self.report)
        self.catalog = read_catalog_engines(self.root, self.report)
        self.check_all_json_parses()
        self.load_sets()
        self.load_activities()
        self.load_strings()
        for set_id in sorted(self.valid_sets):
            self.check_set_files(set_id)
        for act_id in sorted(self.valid_activities):
            self.check_activity(act_id)
        self.check_text_parity()
        self.check_orphan_texts()
        for kind in HOME_KINDS:
            self.check_home_content(kind)
        self.check_manifest()
        for act_id in sorted(self.valid_activities):
            self.check_activity_assets(act_id)
        if self.base is not None:
            self.check_versions()
        else:
            self.report.notes.append("version check skipped: no --base <git ref> given")
        if self.app_copy:
            self.check_app_copy()
        return self.report

    def check_all_json_parses(self) -> None:
        """Every JSON file anywhere under shared/ar/en, not only the known folders."""
        known = {
            os.path.join(self.content, "shared", "activities"),
            os.path.join(self.content, "shared", "content-sets"),
        } | {os.path.join(self.content, l, k) for l in LOCALES for k in ("activities", "content-sets")} | {
            os.path.join(self.content, t, k) for t in TOPS for k in HOME_KINDS
        }
        for top in TOPS:
            for dirpath, _, files in os.walk(os.path.join(self.content, top)):
                for f in sorted(files):
                    if f.endswith(".json") and dirpath not in known:
                        path = os.path.join(dirpath, f)
                        self._load_json(path)
                        self.report.warning(rel(self.root, path), "", "JSON file outside the known content folders (D17 layout)")

    # -- content sets ---------------------------------------------------------

    def load_sets(self) -> None:
        for path in self._json_files("shared", "content-sets"):
            r = rel(self.root, path)
            data = self._load_json(path)
            if data is _INVALID:
                continue
            ok = self._schema(r, data, self.set_schema)
            set_id = data.get("contentSetId") if isinstance(data, dict) else None
            stem = os.path.basename(path)[: -len(".json")]
            if isinstance(set_id, str):
                if set_id != stem:
                    self.report.error(r, "contentSetId", f'"{set_id}" differs from the file name "{stem}.json"')
                    ok = False
                if set_id in self.sets:
                    self.report.error(r, "contentSetId", f"duplicate ID, also in {self.sets[set_id][0]}")
                    ok = False
                else:
                    self.sets[set_id] = (r, data)
            if not ok:
                continue
            seen: dict[str, int] = {}
            for i, item in enumerate(data["items"]):
                if item["itemId"] in seen:
                    self.report.error(r, f"items[{i}].itemId", f'duplicate item {item["itemId"]} (also items[{seen[item["itemId"]]}])')
                    ok = False
                else:
                    seen[item["itemId"]] = i
                for fld, message in rules_new_mechanics.drawing_errors(item):
                    self.report.error(r, f"items[{i}].{fld}", message)
                    ok = False
                item.setdefault("tags", None)
                if item["tags"] is None:
                    item["tags"] = {}
            if ok:
                self.valid_sets.add(set_id)

    def check_set_files(self, set_id: str) -> None:
        r, data = self.sets[set_id]
        for i, item in enumerate(data["items"]):
            vis = item["visual"]
            if vis["kind"] == "image":
                self.check_file_ref(r, f"items[{i}].visual.image", vis["image"], "shared", required=True)
            for loc, audio in (item.get("audio") or {}).items():
                if audio:
                    self.check_file_ref(r, f"items[{i}].audio.{loc}", audio, loc, required=False)

    # -- activities -----------------------------------------------------------

    def load_activities(self) -> None:
        for path in self._json_files("shared", "activities"):
            r = rel(self.root, path)
            data = self._load_json(path)
            if data is _INVALID:
                continue
            if not isinstance(data, dict):
                self.report.error(r, "$", "expected a JSON object")
                continue
            version = data.get("schemaVersion")
            if not isinstance(version, int) or isinstance(version, bool) or version < 1:
                self.report.error(r, "schemaVersion", "expected an integer >= 1")
                continue
            if version not in self.activity_schema:
                self.report.error(
                    r, "schemaVersion",
                    f"this app reads schema version {max(ACTIVITY_SCHEMA_VERSIONS)} at most",
                )
                continue
            ok = self._schema(r, data, self.activity_schema[version])
            act_id = data.get("activityId")
            stem = os.path.basename(path)[: -len(".json")]
            if isinstance(act_id, str):
                if act_id != stem:
                    self.report.error(r, "activityId", f'"{act_id}" differs from the file name "{stem}.json"')
                    ok = False
                if act_id in self.activities:
                    self.report.error(r, "activityId", f"duplicate ID, also in {self.activities[act_id][0]}")
                    ok = False
                else:
                    self.activities[act_id] = (r, data)
            if ok:
                self.valid_activities.add(act_id)

    def load_strings(self) -> None:
        for loc in LOCALES:
            for kind in ("activities", "content-sets"):
                for path in self._json_files(loc, kind):
                    r = rel(self.root, path)
                    data = self._load_json(path)
                    if data is _INVALID:
                        continue
                    if self._schema(r, data, self.strings_schema):
                        stem = os.path.basename(path)[: -len(".json")]
                        self.strings[(loc, kind, stem)] = (r, data)

    def check_activity(self, act_id: str) -> None:
        r, a = self.activities[act_id]
        rep = self.report
        locales: list[str] = a["locales"]

        # Rules of ActivityConfig.fromJson / TargetSkills / HintSettings.
        for loc in locales:
            if loc not in a["instructions"]:
                rep.error(r, f"instructions.{loc}", "required for every declared locale")
        for loc in a["instructions"]:
            if loc not in locales:
                rep.warning(r, f"instructions.{loc}", f"locale {loc} is not in locales; the app ignores it")
        ts = a["targetSkills"]
        secondary = ts.get("secondary") or []
        if ts["primary"] in secondary:
            rep.error(r, "targetSkills.secondary", "must not repeat the primary skill")
        levels = (a.get("hints") or {}).get("levels") or []
        for i in range(1, len(levels)):
            if levels[i] <= levels[i - 1]:
                rep.error(r, f"hints.levels[{i}]", "levels must be ascending without repeats")

        # Taxonomy (docs/03) and catalog (docs/04).
        if self.domains and a["domain"] not in self.domains:
            rep.error(r, "domain", f'"{a["domain"]}" is not a domain of {TAXONOMY_DOC.replace(os.sep, "/")}')
        if self.skills:
            for p, s in [("targetSkills.primary", ts["primary"])] + [
                (f"targetSkills.secondary[{i}]", s) for i, s in enumerate(secondary)
            ]:
                if s not in self.skills:
                    rep.error(r, p, f'"{s}" is not in {TAXONOMY_DOC.replace(os.sep, "/")}')

        engine_id = a["engineId"]
        engine = ENGINES.get(engine_id)
        if engine is None:
            if engine_id in self.catalog:
                rep.error(r, "engineId", f"{engine_id} is in the catalog but this app version has no engine for it")
            else:
                rep.error(r, "engineId", f"unknown engine {engine_id} (docs/04 §4)")
        elif ts["primary"] not in engine.eligible_skills:
            rep.error(r, "targetSkills.primary", f'{ts["primary"]} is not eligible for {engine_id}')
        if engine is not None and engine.draft_only and (a.get("review") or {}).get("status") != "draft":
            rep.error(
                r, "review.status",
                f"{engine_id} is a gap engine (D29: after the pilot, with clinical-owner approval): "
                "only \"draft\" is allowed until the clinical owner approves it [pending D6]",
            )

        review = a.get("review") or {}
        if review.get("status") in ("approved", "published") and not (review.get("approvedBy") and review.get("date")):
            rep.warning(r, "review", f'status "{review["status"]}" without approvedBy and date')

        # Content set and engine parameters.
        set_id = a["contentRef"]["contentSetId"]
        item_tags = a["contentRef"].get("itemTags") or {}
        content = self.sets.get(set_id)
        if content is None:
            rep.error(r, "contentRef.contentSetId", f"no content set {set_id} in content/shared/content-sets/")
        elif set_id in self.valid_sets and engine is not None:
            items = content[1]["items"]
            if item_tags and not any(all(i["tags"].get(k) == v for k, v in item_tags.items()) for i in items):
                rep.error(r, "contentRef.itemTags", "no item of the content set has all these tags")
            try:
                known = engine.check(a["engineParams"], items, item_tags)
            except ParamError as e:
                rep.error(r, e.field, e.message)
            else:
                unit = a["engineParams"].get(engine.trials_per) if engine.trials_per else None
                if isinstance(unit, int) and unit > 0 and a["questionCount"] % unit != 0:
                    rep.error(r, "questionCount", f"one trial is one unit: expected a multiple of {engine.trials_per} ({unit})")
                if engine.item_refs is not None:
                    ids = {i["itemId"] for i in items}
                    for p, item_id in engine.item_refs(a["engineParams"]):
                        if item_id not in ids:
                            rep.error(r, p, f'no item "{item_id}" in {set_id}')
                for key in a["engineParams"]:
                    if key not in known:
                        rep.warning(r, f"engineParams.{key}", f"not read by {engine_id}")

        # Files referenced per locale.
        for loc, ins in a["instructions"].items():
            for key in ("audio", "audioGirl"):
                if ins.get(key):
                    self.check_file_ref(r, f"instructions.{loc}.{key}", ins[key], loc, required=False)
            if ins.get("demoAnimation"):
                self.check_file_ref(r, f"instructions.{loc}.demoAnimation", ins["demoAnimation"], loc, required=True)

        # Texts per declared locale: the app merges the content-set texts and
        # the activity texts (activity_catalog.dart) and reads keys from both.
        for loc in locales:
            at = self.strings.get((loc, "activities", act_id))
            if at is None:
                if os.path.exists(os.path.join(self.content, loc, "activities", act_id + ".json")):
                    continue  # already reported as invalid
                rep.error(r, "locales", f"missing {loc}/activities/{act_id}.json for declared locale {loc}")
                continue
            st = self.strings.get((loc, "content-sets", set_id))
            if st is None and set_id in self.sets:
                if not os.path.exists(os.path.join(self.content, loc, "content-sets", set_id + ".json")):
                    rep.error(r, "contentRef.contentSetId", f"missing {loc}/content-sets/{set_id}.json for declared locale {loc}")
            merged = dict(st[1]) if st else {}
            merged.update(at[1])
            used: list[tuple[str, str]] = []
            if loc in a["instructions"]:
                used.append((f"instructions.{loc}.text", a["instructions"][loc]["text"]))
            if a.get("objective"):
                used.append(("objective", a["objective"]))
            notes = (a.get("specialistNotes") or {}).get(loc)
            if notes:
                used.append((f"specialistNotes.{loc}", notes))
            if engine is not None:
                for m in engine.text_key_maps:
                    v = a["engineParams"].get(m)
                    if isinstance(v, dict):
                        used += [(f"engineParams.{m}.{k}", key) for k, key in v.items() if isinstance(key, str)]
                if engine.derived_text_keys is not None:
                    used += engine.derived_text_keys(a["engineParams"])
            for p, key in used:
                if key not in merged:
                    rep.error(r, p, f'text key "{key}" missing in {at[0]}')
            self.check_prompt_audio(r, a, loc, engine, merged)
            if st and set_id in self.valid_sets:
                for i, item in enumerate(self.sets[set_id][1]["items"]):
                    if item["label"] not in merged:
                        rep.error(
                            self.sets[set_id][0], f"items[{i}].label",
                            f'text key "{item["label"]}" missing in {st[0]}',
                        )
                    for k, part in enumerate(rules_new_mechanics.drawing_parts(item)):
                        if part.get("label") and part["label"] not in merged:
                            rep.error(
                                self.sets[set_id][0], f"items[{i}].visual.parts[{k}].label",
                                f'text key "{part["label"]}" missing in {st[0]}',
                            )

    def check_prompt_audio(self, r: str, a: dict, loc: str, engine: Engine | None, texts: dict) -> None:
        """U01: the words a question depends on are recorded. A missing
        recording is a warning: the app then offers the activity only in a
        session with an adult (LoadedActivity.needsReader)."""
        rep = self.report
        clips = (a.get("promptAudio") or {}).get(loc) or {}
        spoken: dict[str, str] = {}
        if engine is not None and engine.speaks_texts and engine.derived_text_keys is not None:
            for p, key in engine.derived_text_keys(a["engineParams"]):
                spoken.setdefault(key, p)
        for key, p in spoken.items():
            clip = clips.get(key)
            if clip is None:
                rep.warning(r, p, f'no {loc} recording declared for "{key}": not offered to a child playing alone')
            elif isinstance(texts.get(key), dict) and not clip.get("audioGirl"):
                rep.warning(r, f"promptAudio.{loc}.{key}", "the text has a girl's form: audioGirl is missing")
        for key, clip in clips.items():
            if key not in spoken:
                rep.error(r, f"promptAudio.{loc}.{key}", "not a text the questions of this activity use")
            for field in ("audio", "audioGirl"):
                if clip.get(field):
                    self.check_file_ref(r, f"promptAudio.{loc}.{key}.{field}", clip[field], loc, required=False)

    # -- files ------------------------------------------------------------------

    def check_file_ref(self, file: str, fld: str, ref: str, expected_top: str, required: bool) -> None:
        parts = ref.split("/")
        if ".." in parts or "" in parts or "." in parts:
            self.report.error(file, fld, f'"{ref}" must be a plain path inside content/')
            return
        if parts[0] != expected_top:
            self.report.error(file, fld, f'"{ref}" must be under {expected_top}/')
            return
        ext = os.path.splitext(ref)[1].lower()
        if not ref.endswith(BUNDLED_KINDS):
            self.report.error(file, fld, f'"{ref}": {ext or "no extension"} is not copied into the app (bundle.py: {", ".join(BUNDLED_KINDS)})')
            return
        path = os.path.join(self.content, *parts)
        if not os.path.isfile(path):
            if required:
                self.report.error(file, fld, f"file not found: content/{ref}")
            else:
                self.report.warning(file, fld, f"audio not found: content/{ref} (allowed while voices are postponed)")
            return
        if ext in IMAGE_KINDS and not _image_signature_ok(path, ext):
            self.report.error(file, fld, f"content/{ref} is not a valid {ext[1:].upper()} file")

    # -- ar / en parity -----------------------------------------------------------

    def check_text_parity(self) -> None:
        for kind in ("activities", "content-sets"):
            ids = {k[2] for k in self.strings if k[1] == kind}
            for i in sorted(ids):
                ar = self.strings.get(("ar", kind, i))
                en = self.strings.get(("en", kind, i))
                if not ar or not en:
                    continue
                for key in sorted(set(ar[1]) - set(en[1])):
                    self.report.error(en[0], key, f"key missing (present in {ar[0]})")
                for key in sorted(set(en[1]) - set(ar[1])):
                    self.report.error(ar[0], key, f"key missing (present in {en[0]})")

    def check_orphan_texts(self) -> None:
        # A content set's texts may exist before an activity uses the set.
        for (loc, kind, i), (r, _) in sorted(self.strings.items()):
            shared = os.path.join(self.content, "shared", kind, i + ".json")
            if kind == "activities":
                if not os.path.isfile(shared):
                    self.report.error(r, "", f"no shared/activities/{i}.json for these texts")
                elif i in self.activities:
                    locs = self.activities[i][1].get("locales")
                    if isinstance(locs, list) and loc not in locs:
                        self.report.warning(r, "", f"{i} does not declare locale {loc}; the app does not read this file")
            elif not os.path.isfile(shared):
                self.report.error(r, "", f"no shared/content-sets/{i}.json for these texts")

    # -- off-screen tasks and parent guidance (BK-090) ----------------------------

    def check_home_content(self, kind: str) -> None:
        shared_schema, texts_schema = self.home_schemas[kind]
        id_field = HOME_KINDS[kind][2]
        declared: dict[str, list[str]] = {}
        guide_skills: dict[str, list[str]] = {}
        for path in self._json_files("shared", kind):
            r = rel(self.root, path)
            data = self._load_json(path)
            if data is _INVALID or not self._schema(r, data, shared_schema):
                continue
            stem = os.path.basename(path)[: -len(".json")]
            item_id = data[id_field]
            if item_id != stem:
                self.report.error(r, id_field, f"{item_id} differs from the file name {stem}")
                continue
            domain = data["domain"]
            if self.domains and domain not in self.domains:
                self.report.error(r, "domain", f"{domain} is not a domain of {TAXONOMY_DOC.replace(os.sep, '/')}")
            skills = [data["primarySkill"]] if "primarySkill" in data else list(data.get("skills", []))
            fld = "primarySkill" if "primarySkill" in data else "skills"
            for i, skill in enumerate(skills):
                where = fld if fld == "primarySkill" else join_path(fld, i)
                if self.skills and skill not in self.skills:
                    self.report.error(r, where, f"{skill} is not in {TAXONOMY_DOC.replace(os.sep, '/')}")
                elif skill.split(".")[0] != domain:
                    self.report.error(r, where, f"{skill} is not a skill of domain {domain}")
            declared[stem] = list(data["locales"])
            guide_skills[stem] = [] if "primarySkill" in data else skills
        texts: dict[tuple[str, str], tuple[str, dict]] = {}
        for loc in LOCALES:
            for path in self._json_files(loc, kind):
                r = rel(self.root, path)
                data = self._load_json(path)
                if data is _INVALID or not self._schema(r, data, texts_schema):
                    continue
                stem = os.path.basename(path)[: -len(".json")]
                if not os.path.isfile(os.path.join(self.content, "shared", kind, stem + ".json")):
                    self.report.error(r, "", f"no shared/{kind}/{stem}.json for these texts")
                    continue
                texts[(loc, stem)] = (r, data)
        # BK-136: P08 explains every game by its skill.
        for (loc, stem), (r, data) in sorted(texts.items()):
            if "games" in data and stem in guide_skills:
                for skill in sorted(set(guide_skills[stem]) - set(data["games"])):
                    self.report.error(r, f"games.{skill}", "text missing for a skill of this guide")
                for skill in sorted(set(data["games"]) - set(guide_skills[stem])):
                    self.report.error(r, f"games.{skill}", "not a skill of this guide")
        for stem, locales in sorted(declared.items()):
            for loc in locales:
                if (loc, stem) not in texts and not os.path.isfile(os.path.join(self.content, loc, kind, stem + ".json")):
                    self.report.error(f"content/shared/{kind}/{stem}.json", "locales", f"missing {loc}/{kind}/{stem}.json for declared locale {loc}")
            ar, en = texts.get(("ar", stem)), texts.get(("en", stem))
            if ar and en:
                for key in sorted(set(ar[1]) - set(en[1])):
                    self.report.error(en[0], key, f"key missing (present in {ar[0]})")
                for key in sorted(set(en[1]) - set(ar[1])):
                    self.report.error(ar[0], key, f"key missing (present in {en[0]})")
                if isinstance(ar[1].get("tips"), list) and isinstance(en[1].get("tips"), list) \
                        and len(ar[1]["tips"]) != len(en[1]["tips"]):
                    self.report.error(ar[0], "tips", f"{len(ar[1]['tips'])} tips, {en[0]} has {len(en[1]['tips'])}")

    # -- manifest, TTS, budget (BK-115) ------------------------------------------

    def check_manifest(self) -> None:
        path = os.path.join(self.content, MANIFEST_FILE)
        r = rel(self.root, path)
        fix = "run python3 tool/content/manifest.py"
        if not os.path.isfile(path):
            self.report.error(r, "", f"missing ({fix}, then fill in origin, licence, aiGenerated, audioOrigin)")
            return
        data = self._load_json(path)
        if data is _INVALID:
            return
        if not isinstance(data, dict) or data.get("manifestFormat") != 1 or not isinstance(data.get("assets"), list):
            self.report.error(r, "", 'expected {"manifestFormat": 1, "assets": [...]}')
            return
        files = set(manifest_mod.asset_files(self.content))
        seen: dict[str, int] = {}
        for i, e in enumerate(data["assets"]):
            p = f"assets[{i}]"
            if not isinstance(e, dict) or not isinstance(e.get("file"), str):
                self.report.error(r, p, "expected an object with a file")
                continue
            f = e["file"]
            if f in seen:
                self.report.error(r, f"{p}.file", f"duplicate entry for {f} (also assets[{seen[f]}])")
                continue
            seen[f] = i
            if f not in files:
                self.report.error(r, f"{p}.file", f"no file content/{f} ({fix})")
                continue
            ok = True
            actual = manifest_mod.computed_fields(self.content, f)
            for k in manifest_mod.SCRIPT_FIELDS[1:]:
                if e.get(k) != actual[k]:
                    self.report.error(r, f"{p}.{k}", f"{json.dumps(e.get(k))} does not match content/{f} ({json.dumps(actual[k])}; {fix})")
                    ok = False
            for k in ("origin", "licence"):
                if not isinstance(e.get(k), str) or not e[k].strip():
                    self.report.error(r, f"{p}.{k}", f"required for content/{f}: written by hand (docs/17 §5.2)")
                    ok = False
            if not isinstance(e.get("aiGenerated"), bool):
                self.report.error(r, f"{p}.aiGenerated", f"expected true or false for content/{f}")
                ok = False
            if actual["kind"] == "audio":
                if e.get("audioOrigin") not in manifest_mod.AUDIO_ORIGINS:
                    self.report.error(r, f"{p}.audioOrigin", f'expected "recorded" or "tts" for content/{f}')
                    ok = False
            elif e.get("audioOrigin") is not None:
                self.report.error(r, f"{p}.audioOrigin", "must be null for a picture")
                ok = False
            for k in sorted(set(e) - set(manifest_mod.SCRIPT_FIELDS) - set(manifest_mod.HUMAN_FIELDS)):
                self.report.error(r, f"{p}.{k}", "unknown field")
                ok = False
            if ok:
                self.manifest[f] = e
        for f in sorted(files - set(seen)):
            self.report.error(r, "assets", f"no entry for content/{f} ({fix})")

    def check_activity_assets(self, act_id: str) -> None:
        r, a = self.activities[act_id]
        set_id = a["contentRef"]["contentSetId"]
        content_set = self.sets[set_id][1] if set_id in self.valid_sets else None
        total = 0
        status = (a.get("review") or {}).get("status")
        for f in activity_assets(a, content_set):
            path = os.path.join(self.content, *f.split("/"))
            if not os.path.isfile(path):
                continue  # reported by check_file_ref
            entry = self.manifest.get(f)
            total += entry["bytes"] if entry else os.path.getsize(path)
            if entry and entry["audioOrigin"] == "tts" and status != "draft":
                self.report.error(
                    r, "review.status",
                    f'uses TTS audio content/{f}: only "draft" is allowed until a recorded voice replaces it (NFR-CONT-04, D18)',
                )
        self.activity_bytes[act_id] = total
        if total > BUDGET_BYTES_PER_ACTIVITY:
            self.report.error(
                r, "", f"its assets need {total} bytes, more than the budget of {BUDGET_BYTES_PER_ACTIVITY} bytes per activity "
                "(NFR-PERF-05, BUDGET_BYTES_PER_ACTIVITY in tool/content/validate.py)",
            )

    # -- version bump vs a git ref (BK-115) ----------------------------------------

    def check_versions(self) -> None:
        base = self.base
        git = _Git(self.content)
        if git.error:
            self.report.notes.append(f"version check skipped: {git.error}")
            return
        if not git.has_commit(base):
            self.report.error("content", "", f"--base {base}: no such git commit (CI fetches the history with fetch-depth 0)")
            return
        units: list[tuple[str, str, str, dict]] = [("activities", i, f, d) for i, (f, d) in self.activities.items()]
        units += [("content-sets", i, f, d) for i, (f, d) in self.sets.items()]
        paths = [f"{top}/{kind}/{i}.json" for kind, i, _, _ in units for top in TOPS]
        old = git.read_many(base, paths)
        compared = 0
        for kind, i, file, data in sorted(units, key=lambda u: (u[0], u[1])):
            base_shared = _parse_json_or_none(old.get(f"shared/{kind}/{i}.json"))
            if base_shared is None:
                continue  # new in this change
            compared += 1
            changed = []
            for top in TOPS:
                p = f"{top}/{kind}/{i}.json"
                if _read_json_or_none(os.path.join(self.content, *p.split("/"))) != _parse_json_or_none(old.get(p)):
                    changed.append(p)
            base_v, cur_v = base_shared.get("version") if isinstance(base_shared, dict) else None, data.get("version")
            if changed and isinstance(base_v, int) and isinstance(cur_v, int) and cur_v <= base_v:
                self.report.error(
                    file, "version",
                    f"{', '.join(changed)} changed compared with {base}: version must be greater than {base_v} "
                    "(a published version never changes, D28)",
                )
        self.report.notes.append(f"version check against {base}: {compared} existing activities and content sets compared")

    # -- app copy -----------------------------------------------------------------

    def check_app_copy(self) -> None:
        copy = os.path.join(self.root, APP_COPY)
        copy_rel = APP_COPY.replace(os.sep, "/")
        if not os.path.isdir(copy):
            self.report.error(copy_rel, "", "missing: run python3 tool/content/bundle.py")
            return
        src = _bundled_files(self.content)
        dst = _bundled_files(copy)
        fix = "run python3 tool/content/bundle.py"
        for f in sorted(set(src) - set(dst)):
            self.report.error(f"{copy_rel}/{f}", "", f"missing in the app copy ({fix})")
        for f in sorted(set(dst) - set(src)):
            self.report.error(f"{copy_rel}/{f}", "", f"not in content/ ({fix})")
        for f in sorted(set(src) & set(dst)):
            with open(src[f], "rb") as a, open(dst[f], "rb") as b:
                if a.read() != b.read():
                    self.report.error(f"{copy_rel}/{f}", "", f"differs from content/{f} ({fix})")
        # Flutter does not read sub-folders: pubspec.yaml lists each folder.
        pubspec = os.path.join(self.root, APP_PUBSPEC)
        if not os.path.isfile(pubspec):
            return
        with open(pubspec, encoding="utf-8") as f:
            listed = set(re.findall(r"^\s*-\s*(assets/content/\S+?)/?\s*(?:#.*)?$", f.read(), re.M))
        folders = sorted({os.path.dirname(p) for p in src})
        for d in folders:
            if f"assets/content/{d}" not in listed:
                self.report.error(APP_PUBSPEC.replace(os.sep, "/"), "flutter.assets", f"folder assets/content/{d}/ is not listed; the app cannot load its files")


_INVALID = object()


def activity_assets(a: dict, content_set: dict | None) -> list[str]:
    """The asset files one activity uses, relative to content/, sorted: the
    pictures and item audio (declared locales) of the content-set items it
    selects (contentRef.itemTags, plus items named in engineParams) and the
    instruction and question audio of each declared locale. Same selection for the bundle
    of tool/content/publish.py (BUNDLE_FORMAT.md) and the budget check."""
    locales = [l for l in a.get("locales") or [] if isinstance(l, str)]
    files: set[str] = set()
    if content_set:
        tags = (a.get("contentRef") or {}).get("itemTags") or {}
        refs: set[str] = set()
        engine = ENGINES.get(a.get("engineId"))
        if engine is not None and engine.item_refs is not None:
            try:
                refs = {i for _, i in engine.item_refs(a.get("engineParams") or {})}
            except Exception:  # invalid params are reported by check_activity
                refs = set()
        for item in content_set.get("items") or []:
            item_tags = item.get("tags") or {}
            if not (all(item_tags.get(k) == v for k, v in tags.items()) or item.get("itemId") in refs):
                continue
            visual = item.get("visual") or {}
            if visual.get("kind") == "image" and isinstance(visual.get("image"), str):
                files.add(visual["image"])
            for loc in locales:
                audio = (item.get("audio") or {}).get(loc)
                if isinstance(audio, str) and audio:
                    files.add(audio)
    for loc in locales:
        ins = (a.get("instructions") or {}).get(loc) or {}
        for key in ("audio", "audioGirl", "demoAnimation"):
            v = ins.get(key)
            if isinstance(v, str) and manifest_mod.is_asset(v):
                files.add(v)
        for clip in ((a.get("promptAudio") or {}).get(loc) or {}).values():
            files.update(clip[k] for k in ("audio", "audioGirl") if clip.get(k))
    return sorted(files)


def _read_json_or_none(path: str) -> Any:
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def _parse_json_or_none(data: bytes | None) -> Any:
    if data is None:
        return None
    try:
        return json.loads(data.decode("utf-8"))
    except ValueError:
        return None


class _Git:
    """Reads files of another commit (git cat-file --batch); paths relative to content/."""

    def __init__(self, content: str):
        self.top = ""
        self.prefix = ""
        self.error: str | None = None
        try:
            out = subprocess.run(["git", "-C", content, "rev-parse", "--show-toplevel"], capture_output=True, text=True, check=False)
        except OSError:
            self.error = "git is not available"
            return
        if out.returncode != 0:
            self.error = "the content folder is not in a git checkout"
            return
        self.top = out.stdout.strip()
        self.prefix = os.path.relpath(os.path.realpath(content), os.path.realpath(self.top)).replace(os.sep, "/")
        if self.prefix.startswith(".."):
            self.error = "the content folder is not in the git checkout"

    def has_commit(self, ref: str) -> bool:
        out = subprocess.run(
            ["git", "-C", self.top, "rev-parse", "--verify", "--quiet", ref + "^{commit}"],
            capture_output=True, text=True, check=False,
        )
        return out.returncode == 0

    def read_many(self, ref: str, paths: list[str]) -> dict[str, bytes]:
        """path -> bytes at [ref]; paths missing there are left out."""
        if not paths:
            return {}
        query = "".join(f"{ref}:{self.prefix}/{p}\n" for p in paths).encode("utf-8")
        out = subprocess.run(["git", "-C", self.top, "cat-file", "--batch"], input=query, capture_output=True, check=True).stdout
        result: dict[str, bytes] = {}
        pos = 0
        for p in paths:
            end = out.index(b"\n", pos)
            header = out[pos:end].split()
            pos = end + 1
            if len(header) == 3 and header[1] == b"blob":
                size = int(header[2])
                result[p] = out[pos:pos + size]
                pos += size + 1
        return result


def _bundled_files(base: str) -> dict[str, str]:
    out = {}
    for top in TOPS:
        for dirpath, _, files in os.walk(os.path.join(base, top)):
            for f in files:
                if f.endswith(BUNDLED_KINDS):
                    full = os.path.join(dirpath, f)
                    out[os.path.relpath(full, base).replace(os.sep, "/")] = full
    return out


def _image_signature_ok(path: str, ext: str) -> bool:
    with open(path, "rb") as f:
        head = f.read(12)
    if ext == ".png":
        return head.startswith(b"\x89PNG\r\n\x1a\n")
    if ext == ".webp":
        return head[:4] == b"RIFF" and head[8:12] == b"WEBP"
    return True


# --------------------------------------------------------------------------
# CLI


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Validate content/ (BK-053).")
    ap.add_argument("--root", default=DEFAULT_ROOT, help="repository root (default: this checkout)")
    ap.add_argument("--warnings-as-errors", action="store_true", help="fail on warnings too")
    ap.add_argument("--quiet-warnings", action="store_true", help="print only errors")
    ap.add_argument(
        "--base", default=None,
        help="git ref to compare with (CI: origin/main): a changed activity or content set needs a greater version",
    )
    args = ap.parse_args(argv)

    validator = Validator(args.root, base=args.base)
    report = validator.run()
    gh = os.environ.get("GITHUB_ACTIONS") == "true"
    for f in report.findings:
        if f.level == "warning" and args.quiet_warnings:
            continue
        print(f)
        if gh:
            field_txt = f"{f.field}: " if f.field else ""
            msg = (field_txt + f.message).replace("%", "%25").replace("\n", "%0A")
            print(f"::{f.level} file={f.file},title=content::{msg}")
    for note in report.notes:
        print(f"NOTE {note}")
    if validator.activity_bytes:
        act, size = max(sorted(validator.activity_bytes.items()), key=lambda kv: kv[1])
        print(f"NOTE largest activity download: {act}, {size} bytes (budget {BUDGET_BYTES_PER_ACTIVITY})")
    n_err, n_warn = len(report.errors), len(report.warnings)
    print(f"Content validator: {n_err} error(s), {n_warn} warning(s).")
    return 1 if n_err or (args.warnings_as_errors and n_warn) else 0


if __name__ == "__main__":
    sys.exit(main())

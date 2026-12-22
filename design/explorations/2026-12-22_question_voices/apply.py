"""BK-119: puts the accepted clips of voices.py into content/ and declares the
instruction voices in the activities of voices.json (also `reuse`), raising the
version of each changed activity by one. Question words are already declared.
An activity is changed only when all its
instruction clips exist (Arabic boy and girl, English). Running it twice changes nothing.

Usage, from the repository root: python apply.py <output folder of voices.py> [list of clips]
The accepted take of each clip is `accepted` in report.json (a file name).
"""
import json, os, shutil, sys

HERE = os.path.dirname(os.path.abspath(__file__))


def load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def main():
    out = sys.argv[1]
    plan = load(sys.argv[2] if len(sys.argv) > 2 else os.path.join(HERE, "voices.json"))
    report = load(os.path.join(out, "report.json"))
    copied = 0
    for file, entry in report.items():
        if entry.get("accepted"):
            target = os.path.join("content", file)
            os.makedirs(os.path.dirname(target), exist_ok=True)
            shutil.copyfile(os.path.join(out, os.path.dirname(file), entry["accepted"]), target)
            copied += 1
    names = {}
    for clip in plan["clips"]:
        if clip["kind"] == "instruction":
            for activity in clip["activities"]:
                names[activity] = os.path.basename(clip["file"])[:-4].removesuffix("_girl")
    for name, activities in plan["reuse"].items():
        names.update(dict.fromkeys(activities, name))
    changed = 0
    for activity, name in sorted(names.items()):
        path = f"content/shared/activities/ACT-{activity}.json"
        data, before = load(path), json.dumps(load(path))
        voices = {"ar": {"audio": f"ar/audio/instr/{name}.mp3", "audioGirl": f"ar/audio/instr/{name}_girl.mp3"},
                  "en": {"audio": f"en/audio/instr/{name}.mp3"}}
        if all(os.path.exists("content/" + f) for files in voices.values() for f in files.values()):
            for locale, files in voices.items():
                data["instructions"][locale].update(files)
        if json.dumps(data) != before:
            data["version"] += 1
            changed += 1
            with open(path, "w", encoding="utf-8", newline="\n") as f:
                f.write(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
    print(copied, "clips copied,", changed, "activities changed")


if __name__ == "__main__":
    main()

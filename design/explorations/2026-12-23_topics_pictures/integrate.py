"""AR-039, AR-040: checked pictures -> content/. Run from the repository root:
    python integrate.py <work folder of codex_generate.sh>
For every file of design/prompts/2026-12-23_topics_pictures.md: cuts the faint
halo, frames the subject with 10 % padding (square tiles stay full), keeps the
1024 px original in design/originals/content-images/ and writes the 512 px WebP.
Then the drawings of the content sets become these pictures and the versions of
the changed sets rise by one. Not CS-NATURE_PARTS-01 (made of parts)."""
import glob, json, os, sys
import numpy as np
from PIL import Image

PLAN = "design/prompts/2026-12-23_topics_pictures.md"
ROOT = "content/shared/images/"


def frame(path):
    im = Image.open(path).convert("RGBA")
    a = np.array(im)
    alpha = a[..., 3].astype(float)
    if (alpha > 250).mean() > 0.98:  # a square tile
        return im.convert("RGB").resize((1024, 1024), Image.LANCZOS)
    a[..., 3] = np.clip((alpha - 24) * 255 / (255 - 24), 0, 255).astype("uint8")
    im = Image.fromarray(a)
    ys, xs = np.where(a[..., 3] > 10)
    # Single stray points do not decide the frame.
    x0, x1 = np.percentile(xs, [0.02, 99.98])
    y0, y1 = np.percentile(ys, [0.02, 99.98])
    im = im.crop((max(0, int(x0) - 2), max(0, int(y0) - 2), int(x1) + 3, int(y1) + 3))
    s = min(820 / im.width, 820 / im.height)
    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    out = Image.new("RGBA", (1024, 1024))
    out.paste(im, ((1024 - im.width) // 2, (1024 - im.height) // 2))
    return out


def main():
    work, items = sys.argv[1], {}
    with open(PLAN, encoding="utf-8") as f:
        for line in f:
            c = [x.strip() for x in line.strip().strip("|").split("|")]
            if c[0].startswith(ROOT):
                items[c[1]] = c[0][len(ROOT):]
    for file in sorted(set(items.values())):
        name = os.path.basename(file)[:-5]
        if not os.path.exists(f"{work}/{name}/{name}.png"):
            continue  # not generated yet, or integrated in an earlier run
        im = frame(f"{work}/{name}/{name}.png")
        original = f"design/originals/content-images/{file[:-5]}.png"
        for p in (original, ROOT + file):
            os.makedirs(os.path.dirname(p), exist_ok=True)
        im.save(original, optimize=True)
        im.resize((512, 512), Image.LANCZOS).save(ROOT + file, quality=88, method=6)
    changed = 0
    for path in sorted(glob.glob("content/shared/content-sets/*.json")):
        if "NATURE_PARTS" in path:
            continue
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        n = 0
        # A set changes in one go: drawings beside pictures would be a hint.
        waiting = [i["itemId"] for i in data["items"]
                   if i["itemId"] in items and not os.path.exists(ROOT + items[i["itemId"]])]
        if waiting:
            print(path, "waits for", len(waiting))
            continue
        for item in data["items"]:
            if item["itemId"] in items and item["visual"]["kind"] == "drawing":
                item["visual"] = {"kind": "image", "image": "shared/images/" + items[item["itemId"]]}
                n += 1
        if n:
            data["version"] += 1
            changed += n
            print(path, n)
            with open(path, "w", encoding="utf-8", newline="\n") as f:
                f.write(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
    print(len(set(items.values())), "pictures,", changed, "items")


if __name__ == "__main__":
    main()

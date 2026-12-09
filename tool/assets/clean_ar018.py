"""BK-110: clean the AR-018 girl poses as delivered (design/references/BK-110/).

- removes the faint glow halo (alpha below LOW becomes 0),
- makes the body fully opaque (alpha from HIGH up becomes 255, linear in between),
- crops to the figure and places it on a 1024 x 1024 canvas framed like boy_*.png
  (figure about 990 px tall, centred horizontally, bottom at the boy's bottom line).

The delivered files are never changed. Run from the repository root:
    python3 tool/assets/clean_ar018.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

SRC = Path('design/references/BK-110')
DST = Path('apps/benaa_app/assets/illustrations/characters')
LOW, HIGH = 16, 240
SIZE = 1024
# Framing measured on boy_*.png (alpha > 128): top ~14-29, bottom ~1001-1018.
FRAME = {
    'wave': (14, 1007),
    'cheer': (25, 1001),
    'point': (13, 1009),
    'avatar': (29, 1018),
}


def clean(name: str) -> Image.Image:
    im = Image.open(SRC / f'AR-018_girl_{name}_as_delivered.png').convert('RGBA')
    x = np.array(im).astype(np.float32)
    a = x[..., 3]
    a = np.clip((a - LOW) / (HIGH - LOW), 0, 1) * 255
    x[..., 3] = a
    out = Image.fromarray(x.round().astype(np.uint8), 'RGBA')
    ys, xs = np.where(a > 0)
    out = out.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    top, bottom = FRAME[name]
    h = bottom - top
    w = round(out.width * h / out.height)
    if w > SIZE - 20:  # keep inside the canvas
        w = SIZE - 20
        h = round(out.height * w / out.width)
        top = bottom - h
    out = out.resize((w, h), Image.LANCZOS)
    canvas = Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))
    canvas.alpha_composite(out, ((SIZE - w) // 2, top))
    return canvas


if __name__ == '__main__':
    for n in FRAME:
        clean(n).save(DST / f'girl_{n}.png', optimize=True)
        print('wrote', DST / f'girl_{n}.png')

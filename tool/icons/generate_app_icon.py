"""Generate the app icon (Android, iOS, web) from the provisional logo.

Uses only the flower symbol of apps/benaa_app/assets/brand/logo_transparent.png
(the word mark is unreadable at launcher size) on a white background.
Provisional until the vector logo (AR-001, D36). Run from the repo root:
    python3 tool/icons/generate_app_icon.py
"""
import collections
import json
import os

import numpy as np
from PIL import Image

APP = 'apps/benaa_app'
SRC = f'{APP}/assets/brand/logo_transparent.png'
SEED = (400, 300)  # a pixel inside the flower (y, x)
WHITE = (255, 255, 255, 255)


def flower_symbol():
    im = Image.open(SRC).convert('RGBA')
    arr = np.array(im)
    solid = arr[..., 3] > 40
    h, w = solid.shape
    keep = np.zeros_like(solid)
    q = collections.deque([SEED])
    keep[SEED] = True
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and solid[ny, nx] and not keep[ny, nx]:
                keep[ny, nx] = True
                q.append((ny, nx))
    # keep the soft edge pixels next to the component
    grow = keep.copy()
    for _ in range(2):
        g = grow.copy()
        g[1:] |= grow[:-1]; g[:-1] |= grow[1:]; g[:, 1:] |= grow[:, :-1]; g[:, :-1] |= grow[:, 1:]
        grow = g
    arr[~grow, 3] = 0
    out = Image.fromarray(arr)
    return out.crop(out.getbbox())


def square(symbol, size, fill, bg):
    """Symbol centred in a size×size canvas, its longest side = fill × size."""
    canvas = Image.new('RGBA', (size, size), bg)
    s = symbol.copy()
    scale = fill * size / max(s.size)
    s = s.resize((max(1, round(s.width * scale)), max(1, round(s.height * scale))), Image.LANCZOS)
    canvas.alpha_composite(s, ((size - s.width) // 2, (size - s.height) // 2))
    return canvas


def main():
    sym = flower_symbol()
    os.makedirs('design/app-icon', exist_ok=True)
    square(sym, 1024, 0.78, WHITE).convert('RGB').save('design/app-icon/app_icon_1024.png')

    res = f'{APP}/android/app/src/main/res'
    dens = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
    for d, k in dens.items():
        # legacy icon (48 dp)
        square(sym, round(48 * k), 0.78, WHITE).save(f'{res}/mipmap-{d}/ic_launcher.png')
        # adaptive foreground (108 dp canvas, symbol inside the 66 dp safe zone)
        square(sym, round(108 * k), 0.56, (0, 0, 0, 0)).save(f'{res}/mipmap-{d}/ic_launcher_foreground.png')
    os.makedirs(f'{res}/mipmap-anydpi-v26', exist_ok=True)
    with open(f'{res}/mipmap-anydpi-v26/ic_launcher.xml', 'w') as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n'
                '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
                '    <background android:drawable="@color/ic_launcher_background"/>\n'
                '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
                '</adaptive-icon>\n')
    with open(f'{res}/values/ic_launcher_background.xml', 'w') as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
                '    <color name="ic_launcher_background">#FFFFFF</color>\n</resources>\n')

    ios = f'{APP}/ios/Runner/Assets.xcassets/AppIcon.appiconset'
    for img in json.load(open(f'{ios}/Contents.json'))['images']:
        px = round(float(img['size'].split('x')[0]) * int(img['scale'][0]))
        square(sym, px, 0.78, WHITE).convert('RGB').save(f"{ios}/{img['filename']}")

    web = f'{APP}/web'
    square(sym, 32, 0.84, WHITE).save(f'{web}/favicon.png')
    for n in (192, 512):
        square(sym, n, 0.78, WHITE).save(f'{web}/icons/Icon-{n}.png')
        square(sym, n, 0.56, WHITE).save(f'{web}/icons/Icon-maskable-{n}.png')


if __name__ == '__main__':
    main()

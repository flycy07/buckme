"""Builds the app brand assets from the files supplied in assets/.

Run from the project root:  python tool/build_brand_assets.py
Inputs : assets/buckme logo.png, assets/splash_screen_bg.png
Outputs: assets/images/*.png|jpg, Android/iOS launcher icons.
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

SRC_LOGO = 'assets/buckme logo.png'
SRC_SPLASH = 'assets/splash_screen_bg.png'
OUT = 'assets/images'

ICON_PURPLE = (88, 28, 214)      # disc colour, from the launcher photo
ICON_MARK = (250, 244, 236)      # cream white of the mark
ICON_RING = (246, 238, 226)


def clean_logo():
    rgba = np.array(Image.open(SRC_LOGO).convert('RGBA'))
    alpha = rgba[..., 3]
    solid = alpha > 128
    labels, n = ndimage.label(solid)
    sizes = ndimage.sum(solid, labels, range(1, n + 1))
    big = [i + 1 for i, s in enumerate(sizes) if s > 3000]
    mark_id = big[int(np.argmax([sizes[i - 1] for i in big]))]
    word_ids = [i for i in big if i != mark_id]

    def layer(ids):
        keep = np.isin(labels, ids)
        keep = ndimage.binary_dilation(keep, iterations=3)  # keep antialiased edge
        a = np.where(keep, alpha, 0)
        a[a < 16] = 0
        out = np.zeros_like(rgba)
        out[..., :3] = 255
        out[..., 3] = a
        img = Image.fromarray(out)
        return img.crop(img.getbbox())

    return layer([mark_id]), layer(word_ids), layer(big)


def pattern_tile(mark, size=200, mark_h=30):
    """Seamless tile of staggered, slightly rotated marks (like splash_screen_bg)."""
    tile = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    m = mark.resize((int(mark.width * mark_h / mark.height), mark_h), Image.LANCZOS)
    m = m.rotate(8, resample=Image.BICUBIC, expand=True)
    step = size // 4
    for row in range(4):
        for col in range(4):
            x = col * step + (step // 2 if row % 2 else 0)
            y = row * step + col * (step // 4)
            for dx in (-size, 0, size):          # wrap-around: seamless repeat
                for dy in (-size, 0, size):
                    tile.paste(m, (x + dx, y + dy), m)
    return tile


def tinted(mark, color):
    a = mark.split()[3]
    img = Image.new('RGBA', mark.size, color + (255,))
    img.putalpha(a)
    return img


def place(canvas, mark, height_frac, color, dx_frac=0.02):
    s = canvas.width
    h = int(s * height_frac)
    m = tinted(mark, color).resize((int(mark.width * h / mark.height), h), Image.LANCZOS)
    canvas.alpha_composite(m, ((s - m.width) // 2 + int(s * dx_frac), (s - m.height) // 2))
    return canvas


def round_icon(mark, size, ring=True):
    """Legacy/round launcher icon: purple disc, cream ring, cream mark (launcher photo)."""
    ss = 4
    S = size * ss
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pad = int(S * 0.02)
    if ring:
        d.ellipse([pad, pad, S - pad, S - pad], fill=ICON_RING + (255,))
        inner = int(S * 0.055)
        d.ellipse([inner, inner, S - inner, S - inner], fill=(34, 30, 40, 255))
        disc = int(S * 0.07)
        d.ellipse([disc, disc, S - disc, S - disc], fill=ICON_PURPLE + (255,))
    else:
        d.ellipse([pad, pad, S - pad, S - pad], fill=ICON_PURPLE + (255,))
    place(img, mark, 0.52, ICON_MARK)
    return img.resize((size, size), Image.LANCZOS)


def square_icon(mark, size):
    img = Image.new('RGBA', (size, size), ICON_PURPLE + (255,))
    place(img, mark, 0.54, ICON_MARK)
    return img.convert('RGB')  # iOS: no alpha


def adaptive_foreground(mark, size):
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    return place(img, mark, 0.42, ICON_MARK)  # inside the 66/108 safe zone


def main():
    os.makedirs(OUT, exist_ok=True)
    mark, word, full = clean_logo()
    mark.save(f'{OUT}/logo_mark.png', optimize=True)
    word.save(f'{OUT}/logo_wordmark.png', optimize=True)
    full.save(f'{OUT}/logo_full.png', optimize=True)
    pattern_tile(mark).save(f'{OUT}/pattern_tile.png', optimize=True)
    Image.open(SRC_SPLASH).convert('RGB').save(f'{OUT}/splash_bg.jpg', quality=92)

    # Android legacy + round
    dens = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
    for d, px in dens.items():
        folder = f'android/app/src/main/res/mipmap-{d}'
        os.makedirs(folder, exist_ok=True)
        icon = round_icon(mark, px)
        icon.save(f'{folder}/ic_launcher.png')
        icon.save(f'{folder}/ic_launcher_round.png')
        adaptive_foreground(mark, int(px * 108 / 48)).save(f'{folder}/ic_launcher_foreground.png')

    # Android adaptive icon (API 26+)
    os.makedirs('android/app/src/main/res/mipmap-anydpi-v26', exist_ok=True)
    xml = ('<?xml version="1.0" encoding="utf-8"?>\n'
           '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
           '    <background android:drawable="@color/ic_launcher_background" />\n'
           '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
           '    <monochrome android:drawable="@mipmap/ic_launcher_foreground" />\n'
           '</adaptive-icon>\n')
    for name in ('ic_launcher', 'ic_launcher_round'):
        with open(f'android/app/src/main/res/mipmap-anydpi-v26/{name}.xml', 'w') as f:
            f.write(xml)

    # iOS
    iconset = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    with open(f'{iconset}/Contents.json') as f:
        contents = json.load(f)
    for entry in contents['images']:
        fn = entry.get('filename')
        if not fn:
            continue
        base = float(entry['size'].split('x')[0])
        scale = float(entry['scale'].rstrip('x'))
        px = int(round(base * scale))
        square_icon(mark, px).save(f'{iconset}/{fn}')

    # Preview sheet
    prev = Image.new('RGBA', (3 * 220, 220), (60, 60, 60, 255))
    prev.alpha_composite(round_icon(mark, 200), (10, 10))
    sq = square_icon(mark, 200).convert('RGBA')
    mask = Image.new('L', (200, 200), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, 199, 199], 45, fill=255)
    prev.paste(sq, (230, 10), mask)
    fg = adaptive_foreground(mark, 200)
    ad = Image.new('RGBA', (200, 200), ICON_PURPLE + (255,))
    ad.alpha_composite(fg)
    cm = Image.new('L', (200, 200), 0)
    ImageDraw.Draw(cm).ellipse([0, 0, 199, 199], fill=255)
    prev.paste(ad, (450, 10), cm)
    prev.convert('RGB').save('docs/mockups/11_icone_app.png')
    print('ok', mark.size, word.size)


if __name__ == '__main__':
    main()

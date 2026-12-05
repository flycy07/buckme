"""Graphics layer for the BuckMe reel: typed hook, logo cards, animated
captions.  `render_frame(t)` returns a 1080x1920 RGBA PIL image.

Timeline (seconds) — keep in sync with make_audio.py and render.py:
  0.0 – 1.5   hook "Vibecoding..." typed over the footage
  1.5 – 3.0   brand card: logo pop + wordmark (beat drop)
  3.0 – 28.5  footage + captions
  28.5 – 31.5 outro card + call to action
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1080, 1920
FPS = 30
DUR = 31.5
DROP, OUTRO = 1.5, 28.5

PURPLE = (91, 43, 217)
GOLD = (255, 201, 60)
CREAM = (255, 248, 238)

SHOW_CAPTIONS = True  # render.py --no-captions turns the footage captions off
SHOW_CARD_TEXT = True  # render.py --no-card-text: logo only on intro/outro cards

HOOK_WORD = 'Vibecoding'
HOOK_START, HOOK_STEP = 0.15, 0.085  # one key click per character (13 incl. "...")

CAPTIONS = [  # (start, end, lines) — *word* = gold highlight
    (3.0, 6.0, ["Da 33 foto di un'app", "che *NON esisteva*..."]),
    (6.0, 8.5, ["...a un'app *vera*", "Android + iOS"]),
    (8.5, 10.0, ['Io che "programmo"']),
    (10.0, 12.5, ["(l'*AI* ha fatto tutto)"]),
    (12.5, 16.5, ["Paga chi vuoi", "in *un tap*"]),
    (16.5, 20.5, ["Risparmia con", "la *famiglia*"]),
    (20.5, 23.5, ["Trova lo *sportello*", "più vicino"]),
    (23.5, 28.5, ["Tutto fatto in", "*vibecoding*"]),
]


# ---------------------------------------------------------------- resources
def _font_path(name):
    for d in (os.path.expandvars(r'%LOCALAPPDATA%\Microsoft\Windows\Fonts'), r'C:\Windows\Fonts'):
        p = os.path.join(d, name)
        if os.path.exists(p):
            return p
    return r'C:\Windows\Fonts\arialbd.ttf'


BLACK = _font_path('Montserrat-Black.ttf')
SEMI = _font_path('Montserrat-SemiBold.ttf')
_fonts = {}


def font(path, size):
    key = (path, size)
    if key not in _fonts:
        _fonts[key] = ImageFont.truetype(path, size)
    return _fonts[key]


def _tint(img, color):
    out = Image.new('RGBA', img.size, color + (255,))
    out.putalpha(img.getchannel('A'))
    return out


MARK = _tint(Image.open('assets/images/logo_mark.png').convert('RGBA'), CREAM)
WORD = _tint(Image.open('assets/images/logo_wordmark.png').convert('RGBA'), CREAM)
_bg = Image.open('assets/images/splash_bg.jpg').convert('RGB')
_s = max(W / _bg.width, H / _bg.height) * 1.12  # headroom for the slow zoom
BG = _bg.resize((math.ceil(_bg.width * _s), math.ceil(_bg.height * _s)), Image.LANCZOS)


# ----------------------------------------------------------------- easing
def clamp(x, a=0.0, b=1.0):
    return max(a, min(b, x))


def ease_out_back(x):
    c1 = 1.70158
    c3 = c1 + 1
    return 1 + c3 * (x - 1) ** 3 + c1 * (x - 1) ** 2


def ease_out_cubic(x):
    return 1 - (1 - x) ** 3


# ---------------------------------------------------------------- helpers
def paste_center(base, img, cx, cy, scale=1.0, angle=0.0, alpha=1.0):
    if scale <= 0.01 or alpha <= 0.01:
        return
    im = img
    if abs(scale - 1) > 1e-3:
        im = im.resize((max(1, int(im.width * scale)), max(1, int(im.height * scale))), Image.BICUBIC)
    if abs(angle) > 0.05:
        im = im.rotate(angle, resample=Image.BICUBIC, expand=True)
    if alpha < 0.999:
        a = im.getchannel('A').point(lambda v: int(v * alpha))
        im = im.copy()
        im.putalpha(a)
    base.alpha_composite(im, (int(cx - im.width / 2), int(cy - im.height / 2)))


def text_over(base, xy, text, f, fill):
    """Alpha-blended text (ImageDraw on RGBA replaces pixels instead)."""
    layer = Image.new('RGBA', base.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).text(xy, text, font=f, fill=fill)
    base.alpha_composite(layer)


def sparkle(draw, cx, cy, r, color=(255, 255, 255, 255)):
    if r < 1:
        return
    w = r * 0.22
    pts = []
    for i in range(8):
        ang = i * math.pi / 4 - math.pi / 2
        rad = r if i % 2 == 0 else w
        pts.append((cx + rad * math.cos(ang), cy + rad * math.sin(ang)))
    draw.polygon(pts, fill=color)


def card_background(zoom):
    """Supplied splash background, slowly zooming."""
    z = 1 + 0.05 * zoom
    scale = (BG.width / 1.12) / W  # BG pixels per output pixel at zoom 1
    cw, ch = W * scale / z, H * scale / z
    x0, y0 = (BG.width - cw) / 2, (BG.height - ch) / 2
    return BG.crop((int(x0), int(y0), int(x0 + cw), int(y0 + ch))).resize((W, H), Image.BILINEAR).convert('RGBA')


# --------------------------------------------------------------- captions
def _caption_image(lines):
    f = font(BLACK, 64)
    line_h = 82
    pad_x, pad_y = 38, 24
    widths = []
    for line in lines:
        widths.append(f.getlength(line.replace('*', '')))
    box_w = int(max(widths) + 2 * pad_x)
    box_h = int(len(lines) * line_h + 2 * pad_y - 8)
    img = Image.new('RGBA', (box_w + 40, box_h + 50), (0, 0, 0, 0))
    # soft shadow
    sh = Image.new('RGBA', img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([20, 30, 20 + box_w, 30 + box_h], 34, fill=(20, 8, 50, 140))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(12)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([20, 20, 20 + box_w, 20 + box_h], 34, fill=PURPLE + (245,))
    y = 20 + pad_y
    for line, lw in zip(lines, widths):
        x = 20 + (box_w - lw) / 2
        for i, part in enumerate(line.split('*')):
            if part:  # odd segments are between asterisks → highlighted
                d.text((x, y), part, font=f, fill=(GOLD if i % 2 else (255, 255, 255)) + (255,))
                x += f.getlength(part)
        y += line_h
    return img


_caption_cache = {}


def draw_captions(base, t):
    for start, end, lines in CAPTIONS:
        if not (start <= t < end):
            continue
        key = tuple(lines)
        if key not in _caption_cache:
            _caption_cache[key] = _caption_image(lines)
        img = _caption_cache[key]
        u_in = clamp((t - start) / 0.22)
        u_out = clamp((end - t) / 0.14)
        scale = (0.55 + 0.45 * ease_out_back(u_in)) * (0.92 + 0.08 * u_out)
        alpha = min(clamp(u_in * 2.5), u_out)
        tilt = -2.0 * (1 - u_in) - 1.0
        paste_center(base, img, W / 2, 330 + img.height / 2 - 60, scale, tilt, alpha)


# ------------------------------------------------------------------ hook
def draw_hook(base, t):
    if t >= DROP:
        return
    n = int(clamp((t - HOOK_START) / HOOK_STEP + 1, 0, len(HOOK_WORD) + 3))
    text = (HOOK_WORD + '...')[:n]
    # scrim for readability
    scrim = Image.new('RGBA', (W, H), (10, 0, 30, int(110 * clamp(t / 0.15))))
    base.alpha_composite(scrim)
    if not text:
        return
    f = font(BLACK, 116)
    tw = f.getlength(HOOK_WORD + '...')
    layer = Image.new('RGBA', (W, 260), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x0 = (W - tw) / 2
    d.text((x0, 60), text, font=f, fill=(255, 255, 255, 255))
    # blinking cursor
    if int(t / 0.22) % 2 == 0 or n < len(HOOK_WORD):
        cx = x0 + f.getlength(text) + 10
        d.rectangle([cx, 82, cx + 12, 190], fill=GOLD + (255,))
    glow = _tint(layer, (140, 80, 255)).filter(ImageFilter.GaussianBlur(18))
    comp = Image.new('RGBA', layer.size, (0, 0, 0, 0))
    comp.alpha_composite(glow)
    comp.alpha_composite(glow)
    comp.alpha_composite(layer)
    # zoom-through exit right before the drop
    k = clamp((t - 1.25) / 0.25)
    paste_center(base, comp, W / 2, 900, 1 + 0.03 * t + 0.5 * k ** 2, 0, 1 - k)


# ----------------------------------------------------------------- cards
SPARKS = [(-320, -230, 0.0), (300, -300, 0.35), (350, 120, 0.7), (-360, 160, 0.2), (-150, -420, 0.55), (190, 330, 0.9)]


def draw_logo_lockup(base, u, cy, mark_h, word_w, show_word_at=0.18):
    """Logo pop (overshoot + un-rotate), shock ring, sparkles, wordmark."""
    k = clamp(u / 0.35)
    s_mark = mark_h / MARK.height
    paste_center(base, MARK, W / 2 + 12, cy, s_mark * ease_out_back(k), -14 * (1 - k), clamp(k * 3))
    # shock ring
    rk = clamp(u / 0.45)
    if rk < 1:
        ring = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        r = 140 + 620 * ease_out_cubic(rk)
        ImageDraw.Draw(ring).ellipse([W / 2 - r, cy - r, W / 2 + r, cy + r],
                                     outline=CREAM + (int(200 * (1 - rk)),), width=max(1, int(16 * (1 - rk))))
        base.alpha_composite(ring)
    # sparkles (own layer, so semi-transparent stars blend correctly)
    layer = Image.new('RGBA', base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for dx, dy, ph in SPARKS:
        v = math.sin(math.pi * clamp((u - 0.2 - ph * 0.5) * 1.6))
        if v > 0:
            sparkle(d, W / 2 + dx, cy + dy, 26 * v, (255, 240, 200, int(255 * v)))
    base.alpha_composite(layer)
    # wordmark slides up
    wk = clamp((u - show_word_at) / 0.3)
    if wk > 0:
        s_word = word_w / WORD.width
        paste_center(base, WORD, W / 2, cy + mark_h * 0.5 + 110 + 60 * (1 - ease_out_cubic(wk)), s_word, 0, wk)


def draw_brand_card(base, t):
    u = t - DROP
    if not (0 <= u < 1.5):
        return
    card = card_background(u / 1.5)
    draw_logo_lockup(card, u, 800, 420, 600)
    tk = clamp((u - 0.45) / 0.25) if SHOW_CARD_TEXT else 0
    if tk > 0:
        f = font(SEMI, 50)
        txt = "l'app che non esisteva"
        text_over(card, ((W - f.getlength(txt)) / 2, 1265 + 20 * (1 - tk)), txt, f,
                  (255, 255, 255, int(230 * tk)))
    # white flash on the drop
    if u < 0.15:
        card.alpha_composite(Image.new('RGBA', (W, H), (255, 255, 255, int(170 * (1 - u / 0.15)))))
    # exit: zoom-through
    ek = clamp((u - 1.3) / 0.2)
    if ek > 0:
        paste_center(base, card, W / 2, H / 2, 1 + 0.18 * ek, 0, 1 - ek)
    else:
        base.alpha_composite(card)


def draw_outro(base, t):
    u = t - OUTRO
    if u < 0:
        return
    card = card_background(u / 3)
    if not SHOW_CARD_TEXT:
        # Logo only: same size and position as the intro card.
        draw_logo_lockup(card, u - 0.1, 800, 420, 600)
        _fade_card_in(base, card, u)
        return
    draw_logo_lockup(card, u - 0.1, 690, 340, 500)
    f1, f2 = font(BLACK, 68), font(BLACK, 54)
    for i, (txt, f, y, at, col) in enumerate([
        ('Ti piacerebbe usarla?', f1, 1170, 0.45, (255, 255, 255)),
        ('Scrivilo nei commenti', f2, 1275, 0.65, GOLD),
    ]):
        k = clamp((u - at) / 0.25)
        if k > 0:
            text_over(card, ((W - f.getlength(txt)) / 2, y + 30 * (1 - ease_out_cubic(k))), txt, f,
                      col + (int(255 * k),))
    ak = clamp((u - 0.85) / 0.2)
    if ak > 0:  # bouncing down-arrow
        y = 1410 + 18 * abs(math.sin(2 * math.pi * 1.4 * u))
        c = (255, 255, 255, int(255 * ak))
        arrow = Image.new('RGBA', card.size, (0, 0, 0, 0))
        ImageDraw.Draw(arrow).line([(W / 2 - 34, y), (W / 2, y + 34), (W / 2 + 34, y)], fill=c, width=12, joint='curve')
        card.alpha_composite(arrow)
    _fade_card_in(base, card, u)


def _fade_card_in(base, card, u):
    k = clamp(u / 0.22)  # fade in over the footage
    if k < 1:
        paste_center(base, card, W / 2, H / 2, 1.08 - 0.08 * k, 0, k)
    else:
        base.alpha_composite(card)


# ------------------------------------------------------------------ frame
def render_frame(t):
    base = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    draw_hook(base, t)
    if SHOW_CAPTIONS:
        draw_captions(base, t)
    draw_brand_card(base, t)
    draw_outro(base, t)
    return base


if __name__ == '__main__':
    # Preview sheet of key instants.
    times = [0.4, 0.9, 1.3, 1.55, 1.7, 2.2, 2.9, 3.1, 6.5, 10.3, 13.0, 28.7, 29.2, 30.5]
    th = [render_frame(t).resize((216, 384)) for t in times]
    sheet = Image.new('RGB', (216 * 7, 384 * 2), (60, 60, 60))
    for i, im in enumerate(th):
        bg = Image.new('RGBA', im.size, (90, 90, 90, 255))
        bg.alpha_composite(im)
        sheet.paste(bg.convert('RGB'), ((i % 7) * 216, (i // 7) * 384))
    os.makedirs('build/reel', exist_ok=True)
    sheet.save('build/reel/overlay_preview.jpg', quality=88)
    print('ok')

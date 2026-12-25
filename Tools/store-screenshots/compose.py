#!/usr/bin/env python3
"""App Store mockups in the style of the 1.0-1.3 set (measured from
/Volumes/HIKSEMI/Mockup Iphone ipad): an off-white ground, a heavy headline
in black with the accent words in orange (253,71,2), a dark grey subtitle,
and the screen in a black titanium-rimmed device that glows orange at its
sides.

  compose.py SPEC.json OUTDIR

SPEC: [{"shot": "raw/x.png", "device": "iphone" | "ipad",
        "line1": "See Every", "line2": "Angle",     # iPad: one line, line2 in orange
        "sub": ["Rotate 360°.", "Understand every move."],
        "out": "01-today"}]
"""
import functools, json, os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

BLACK_FONT = '/Library/Fonts/SF-Pro-Display-Heavy.otf'
SUB_FONT = '/Library/Fonts/SF-Pro-Display-Medium.otf'
INK = (0, 0, 0)
ORANGE = (253, 71, 2)
SUB = (52, 52, 55)
GROUND = (253, 252, 250)

# How a set is coloured (`"theme"` in the spec, make_set.py --theme). orange: the sets of 1.0 to 1.8. green: the app's colours
# of 12-24, the mint that Today, the Food page and Progress have over them, and the green of a thing done.
THEMES = {
    'orange': dict(accent=ORANGE, ink=INK, sub=SUB, ground=[GROUND, GROUND], glow=(255, 128, 44), strength=0.58),
    'green': dict(accent=(18, 140, 62), ink=(10, 16, 12), sub=(52, 60, 55), ground=[(211, 240, 220), (243, 246, 248)],
                  glow=(46, 176, 92), strength=0.50),
}


def ground(size, colours):
    """The page behind the phone: one colour, or from the first at the top to the second at 62 % of its height."""
    W, H = size
    top, low = colours
    if top == low:
        return Image.new('RGBA', size, tuple(top) + (255,))
    strip = Image.new('RGB', (1, H))
    for y in range(H):
        t = min(1.0, y / (H * 0.62))
        t = t * t * (3 - 2 * t)
        strip.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(top, low)))
    return strip.resize(size).convert('RGBA')

# Metrics measured on the old 1290x2796 iPhone and 2732x2048 iPad mockups.
LAYOUT = {
    'iphone': dict(W=1290, H=2796, head=156, track=-0.021, cap_top=146, pitch=149,
                   sub=62, sub_gap=46, sub_pitch=69, max_text=1150,
                   dev_top=654, dev_w=1034, bezel=46, bottom_margin=40),
    'ipad': dict(W=2732, H=2048, head=186, track=-0.02, cap_top=111, pitch=0,
                 sub=84, sub_gap=40, sub_pitch=92, max_text=2500,
                 dev_top=430, dev_w=None, bezel=40, bottom_margin=56),
    # Portrait iPad 13" (2064x2752), laid out like the iPhone set (2026-11-23).
    'ipadp': dict(W=2064, H=2752, head=220, track=-0.021, cap_top=150, pitch=211,
                  sub=88, sub_gap=60, sub_pitch=100, max_text=1860,
                  dev_top=640, dev_w=None, bezel=40, bottom_margin=64, dev_gap=70),
}


def tracked_width(text, font, track):
    return font.getlength(text) + track * font.size * max(0, len(text) - 1)


def draw_tracked(d, x, y, text, font, fill, track):
    """Draws `text` with letter spacing `track` (em), keeping kerning."""
    for i, ch in enumerate(text):
        cx = x + font.getlength(text[:i]) + track * font.size * i
        d.text((cx, y), ch, font=font, fill=fill)


def fit(texts, path, size, track, max_w):
    """The largest size up to `size` at which every text fits `max_w`."""
    while size > 40:
        f = ImageFont.truetype(path, size)
        if all(tracked_width(t, f, track) <= max_w for t in texts):
            return f
        size -= 2
    return ImageFont.truetype(path, size)


FINE = 4    # curves are drawn four times as large and scaled down, so their edges come out smooth


class Fine:
    """Rounded shapes on a transparent layer, in the layer's own pixels (corners included, as ImageDraw takes them)."""
    def __init__(self, size):
        self.size = size
        self.img = Image.new('RGBA', (size[0] * FINE, size[1] * FINE), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def rect(self, box, radius, fill):
        x0, y0, x1, y1 = box
        self.d.rounded_rectangle([x0 * FINE, y0 * FINE, (x1 + 1) * FINE - 1, (y1 + 1) * FINE - 1], radius=radius * FINE, fill=fill)

    def done(self):
        return self.img.resize(self.size, Image.LANCZOS)


def rounded(size, radius):
    m = Fine(size)
    m.rect([0, 0, size[0] - 1, size[1] - 1], radius, (255, 255, 255, 255))
    return m.done().split()[-1]


@functools.lru_cache(4)
def frame(kind, screen_w, screen_h):
    """The device without its screen: (frame, bezel, the screen's mask, what lies over the screen or None)."""
    L = LAYOUT[kind]
    b = L['bezel'] if kind == 'iphone' else round(L['bezel'] * screen_w / 2000)
    band = round(b * 0.40)          # titanium band
    dark = round(b * 0.13)          # dark line inside the band
    W, H = screen_w + 2 * b, screen_h + 2 * b
    pad = 14                        # room for the side buttons
    f = Fine((W + 2 * pad, H))
    r_screen = round(screen_w * {'iphone': 0.137, 'ipad': 0.026}.get(kind, 0.022))
    r_out = r_screen + b
    if kind == 'iphone':
        # side buttons: action + volume on the left, power on the right
        def button(x0, y0, y1):
            f.rect([x0, y0, x0 + 22, y1], 6, (38, 38, 40, 255))
            f.rect([x0 + 2, y0 + 3, x0 + 20, y1 - 3], 5, (118, 116, 112, 255))
        for f0, f1 in ((0.170, 0.205), (0.245, 0.315), (0.335, 0.405)):
            button(pad - 10, round(H * f0), round(H * f1))
        button(pad + W - 12, round(H * 0.270), round(H * 0.385))
    # outer dark line, a light edge, the graphite titanium band, an inner
    # light line, a dark line, then the black bezel
    def rr(inset, fill):
        f.rect([pad + inset, inset, pad + W - 1 - inset, H - 1 - inset], max(4, r_out - inset), fill)
    rr(0, (10, 10, 10, 255))
    rr(2, (150, 148, 143, 255))
    rr(4, (92, 90, 87, 255))
    rr(4 + band - 4, (128, 126, 122, 255))
    rr(4 + band - 1, (46, 45, 44, 255))
    rr(4 + band + dark, (4, 4, 5, 255))
    over = None
    if kind == 'iphone':
        # the Dynamic Island (126x37 pt at 11 pt on a 402 pt screen)
        iw, ih = round(screen_w * 0.313), round(screen_w * 0.092)
        ix, iy = (screen_w - iw) // 2, round(screen_w * 0.027)
        over = Fine((screen_w, iy + ih + 4))
        over.rect([ix, iy, ix + iw, iy + ih], ih // 2, (0, 0, 0, 255))
        over = over.done()
    elif kind == 'ipad':
        # the front camera in the middle of the long top bezel
        cx, cy, cr = pad + W // 2, b // 2 + 1, max(5, b // 6)
        f.rect([cx - cr, cy - cr, cx + cr, cy + cr], cr, (28, 30, 36, 255))
    return f.done(), (pad + b, b), rounded((screen_w, screen_h), r_screen), over


def device(shot, kind, screen_w):
    """The screenshot in the device (RGBA)."""
    screen_h = round(shot.height * screen_w / shot.width)
    shot = shot.convert('RGB').resize((screen_w, screen_h), Image.LANCZOS)
    img, at, mask, over = frame(kind, screen_w, screen_h)
    img = img.copy()
    img.paste(shot, at, mask)
    if over is not None:
        img.alpha_composite(over, at)
    return img


def glow(canvas_size, silhouette, pos, colour=(255, 128, 44), strength=0.58):
    """Light beside the device, strongest along its middle and fading
    toward its top and bottom, like the old set."""
    W, H = canvas_size
    layer = Image.new('L', (W, H), 0)
    sil = silhouette.split()[-1].point(lambda a: 255 if a > 8 else 0)
    layer.paste(sil, pos, sil)
    soft = layer.filter(ImageFilter.GaussianBlur(85))
    # a vertical profile over the device: 0.35 at its top, 1 from 25% to 70%, 0.5 at its bottom
    top, h = pos[1], silhouette.height
    prof = Image.new('L', (1, H), 0)
    for y in range(H):
        t = (y - top) / h
        if t < 0: v = max(0.0, 0.35 + t * 2.5)
        elif t < 0.25: v = 0.35 + 0.65 * t / 0.25
        elif t < 0.70: v = 1.0
        elif t <= 1.0: v = 1.0 - 0.5 * (t - 0.70) / 0.30
        else: v = max(0.0, 0.5 - (t - 1.0) * 4)
        prof.putpixel((0, y), int(255 * v))
    prof = prof.resize((W, H))
    from PIL import ImageChops
    soft = ImageChops.multiply(soft, prof)
    color = Image.new('RGBA', (W, H), tuple(colour) + (255,))
    color.putalpha(soft.point(lambda a: int(min(255, a * 1.2) * strength)))
    return color


def compose(item, base, text=None):
    """`text`: draws the headline and the subtitle itself (canvas, layout) and returns where they end (make_set.py's Korean,
    Japanese and Chinese)."""
    kind = item['device']
    L = LAYOUT[kind]
    W, H = L['W'], L['H']
    T = THEMES[item.get('theme', 'orange')]
    canvas = ground((W, H), T['ground'])
    d = ImageDraw.Draw(canvas)
    track = L['track']
    if text is None:
        # headline
        if item.get('upper'):
            item = dict(item, line1=item['line1'].upper(), line2=item['line2'].upper())
            track = item.get('track', -0.03)
        head_font = BLACK_FONT if not item.get('upper') else '/Library/Fonts/SF-Pro-Display-Black.otf'
        if kind in ('iphone', 'ipadp'):
            lines = [(item['line1'], T['ink']), (item['line2'], T['accent'])]
            f = fit([t for t, _ in lines], head_font, item.get('head', L['head']), track, L['max_text'])   # head: the set's one size
            cap = f.getbbox('H')[1]                     # top of the caps below the draw origin
            y = L['cap_top'] - cap
            pitch = round(L['pitch'] * f.size / L['head'] + item.get('lead', 0) * f.size)   # lead: more air where a "g" stands above an accent
            if item.get('upper'):   # room for Vietnamese marks above and below the capitals
                pitch = round(f.size * 1.16)
            for text, color in lines:
                w = tracked_width(text, f, track)
                draw_tracked(d, (W - w) / 2, y, text, f, color, track)
                y += pitch
            base_y = L['cap_top'] + pitch + round(f.size * 0.73)   # under line 2
            if item.get('upper'):   # a dot under the capitals ("VIỆC") keeps clear of the marks above the subtitle's letters
                base_y += round(f.size * 0.13)
        else:
            a, b = item['line1'], item['line2']
            full = a + ' ' + b
            f = fit([full], head_font, L['head'], track, L['max_text'])
            cap = f.getbbox('H')[1]
            y = L['cap_top'] - cap
            wa = tracked_width(a + ' ', f, track)
            w = tracked_width(full, f, track)
            x = (W - w) / 2
            draw_tracked(d, x, y, a + ' ', f, T['ink'], track)
            draw_tracked(d, x + wa + track * f.size, y, b, f, T['accent'], track)
            base_y = L['cap_top'] + round(f.size * 0.73)
        # subtitle: the given lines, each centred
        subs = item['sub'] if isinstance(item['sub'], list) else [item['sub']]
        fs = fit(subs, SUB_FONT, item.get('sub_size', L['sub']), -0.005, L['max_text'])
        sy = base_y + L['sub_gap']
        for line in subs:
            w = tracked_width(line, fs, -0.005)
            draw_tracked(d, (W - w) / 2, sy - fs.getbbox('H')[1], line, fs, T['sub'], -0.005)
            sy += L['sub_pitch']
        end = sy - L['sub_pitch'] + L['sub'] * 1.1
    else:
        end = text(canvas, L)
    # device, below the subtitle when the layout asks for a gap
    top = L['dev_top']
    if 'dev_gap' in L:
        top = max(top, int(end + L['dev_gap']))
    shot = Image.open(os.path.join(base, item['shot'])).convert('RGB')
    # status bar clean-up: boxes painted with the colour just right of them
    for box in item.get('erase', []):
        x0, y0, x1, y1 = box
        color = shot.getpixel((min(shot.width - 1, x1 + 12), (y0 + y1) // 2))
        ImageDraw.Draw(shot).rectangle(box, fill=color)
    for x0, y0, x1, y1 in item.get('mend', []):
        # like erase, with the four corners' colours blended across the box: a ground that shades off stays even
        four, w, h = Image.new('RGB', (2, 2)), x1 - x0, y1 - y0
        for i, at in enumerate([(x0, y0), (x1, y0), (x0, y1), (x1, y1)]):
            four.putpixel((i % 2, i // 2), shot.getpixel(at)[:3])
        shot.paste(four.transform((w, h), Image.AFFINE, (1 / w, 0, .5, 0, 1 / h, .5), Image.BILINEAR), (x0, y0))
    avail_h = H - top - L['bottom_margin']
    if kind == 'iphone':
        screen_w = L['dev_w'] - 2 * L['bezel']
        if round(shot.height * screen_w / shot.width) + 2 * L['bezel'] > avail_h:
            screen_w = int((avail_h - 2 * L['bezel']) * shot.width / shot.height)
    else:
        bz = L['bezel']
        screen_h = avail_h - 2 * bz
        screen_w = int(screen_h * shot.width / shot.height)
        screen_w = min(screen_w, W - 2 * (200 if kind == 'ipadp' else 260))
    dev = device(shot, kind, screen_w)
    pos = ((W - dev.width) // 2, top)
    canvas = Image.alpha_composite(canvas, glow((W, H), dev, pos, T['glow'], T['strength']))
    canvas.alpha_composite(dev, pos)
    return canvas.convert('RGB')


def main():
    spec, out = sys.argv[1], sys.argv[2]
    base = os.path.dirname(os.path.abspath(spec))
    os.makedirs(out, exist_ok=True)
    only = sys.argv[3:]  # optional: names to render
    for item in json.load(open(spec, encoding='utf-8')):
        if only and item['out'] not in only:
            continue
        img = compose(item, base)
        path = os.path.join(out, item['out'] + '.png')
        img.save(path, optimize=True)
        print(path, img.size)


if __name__ == '__main__':
    main()

"""Puts the finished films and their posters into the site.

    python3 place_media.py <lessons folder> <stretches folder> [--site ../../../musq-site]
    python3 place_media.py --jobs       (the films and stills to make, for lessons/make_films.sh)
    python3 place_media.py --starts     (loops.json with every still at the first frame, for share/start)

<lessons folder>    out/<lesson id>.mp4, posters/, cards/, extra/ and share/<lesson id>/f<frame>.png, cards/<lesson id>.mp4  (lessons/make_films.sh)
<stretches folder>  out/<stretch id>.mp4 and .png, app/app-stretch.mp4, share/start and share/end/<stretch id>.png  (stretches/stretch_video.swift)

share/ holds what the share pictures are put together from (1200 x 630, no words in them, one for all languages):
a lesson = its mistake beside the right form, a stretch = its first position beside its last, a page of several = a wall.
"""
import json
import re
import shutil
import sys
from pathlib import Path

from PIL import Image, ImageDraw

import course as C

HERE = Path(__file__).resolve().parent
WEB_REV = re.search(r"^WEB_REV, WEB_VERSION = '(\w+)'", (HERE / 'build_site.py').read_text(), re.M).group(1)
SITE = Path(sys.argv[sys.argv.index('--site') + 1]) if '--site' in sys.argv else HERE.parent.parent.parent / 'musq-site'
# The rest of the course, one still each: lesson id -> frame.
STILLS = {'hip_hinge_cong_lung': 300, 'squat_hip_hinge': 60, 'day_hai_huong': 40, 'keo_hai_huong': 40,
          'squat_ghe_bench': 225, 'squat_ke_got': 560, 'hip_hinge_gay': 500, 'vai_khong_nhun': 850}

# The share picture of a lesson: a frame of its mistake, a frame of the right form.
SHARE = {'squat': (166, 316), 'gong_bung': (187, 291), 'hip_hinge': (187, 319), 'day_ngang': (427, 577), 'day_doc': (442, 577),
         'keo_ngang': (427, 578), 'keo_doc': (171, 321), 'lunge': (435, 328), 'xoay_than': (448, 590), 'mang_vac': (469, 605)}
# What the overviews' and the groups' pictures show: eight in a wall, or two side by side where a group is small.
LESSON_WALL = ['squat', 'hip_hinge', 'day_ngang', 'day_doc', 'keo_ngang', 'keo_doc', 'lunge', 'xoay_than']
STRETCH_WALL = ['pigeon-pose', 'standing-quad-stretch', 'butterfly', 'cobra', 'overhead-triceps', 'half-kneeling-hip-flexor',
                'seated-hamstring', 'neck-side-bend']
PAIRS = {'adductors': ['butterfly', 'side-lunge-stretch']}  # a small group shows its first two unless it is named here
AMBER, GREEN, GROUND = (0xF2, 0xA9, 0x3B), (0x78, 0xD6, 0x96), (0x11, 0x11, 0x11)


def webp(src, out, quality=80):
    Image.open(src).convert('RGB').save(out, quality=quality, method=6)


def wordmark(height, k=6):
    """The MUSQ wordmark as a mask: its file holds plain polygons only."""
    svg = (SITE / 'exercises/assets/musq-wordmark.svg').read_text()
    w, h = map(float, re.search(r'viewBox="0 0 ([\d.]+) ([\d.]+)"', svg).groups())
    scale = height * k / h
    mask = Image.new('L', (round(w * scale), height * k))
    shapes = []
    for d in re.findall(r' d="([^"]+)"', svg):
        for part in d.split('M')[1:]:
            n = [float(x) * scale for x in re.findall(r'-?[\d.]+', part)]
            pts = list(zip(n[::2], n[1::2]))
            shapes.append((sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1])), pts))
    outer = max(shapes, key=lambda s: abs(s[0]))[0] > 0
    for area, pts in sorted(shapes, key=lambda s: -abs(s[0])):
        ImageDraw.Draw(mask).polygon(pts, fill=255 if (area > 0) == outer else 0)
    return mask.resize((round(mask.width / k), height), Image.LANCZOS)


def sign(right, size=64, k=4):
    """A round tick or cross."""
    s = size * k
    im = Image.new('RGBA', (s, s))
    d = ImageDraw.Draw(im)
    d.ellipse((0, 0, s - 1, s - 1), fill=(GREEN if right else AMBER) + (255,))
    lines = [[(.28, .52), (.44, .68), (.73, .35)]] if right else [[(.33, .33), (.67, .67)], [(.67, .33), (.33, .67)]]
    for line in lines:
        d.line([(x * s, y * s) for x, y in line], fill=GROUND + (255,), width=round(s * .095), joint='curve')
        for x, y in (line[0], line[-1]):
            r = s * .0475
            d.ellipse((x * s - r, y * s - r, x * s + r, y * s + r), fill=GROUND + (255,))
    return im.resize((size, size), Image.LANCZOS)


def share(out, pictures, gap=0, signs=False):
    """Two pictures side by side, or eight in two rows, with the wordmark in the corner."""
    im = Image.new('RGB', (1200, 630), GROUND)
    across = 2 if len(pictures) == 2 else 4
    w, h = 1200 // across, 630 // (len(pictures) // across)
    for i, src in enumerate(pictures):
        x, y = i % across * w, i // across * h
        box = (w - (gap if i % across < across - 1 else 0), h - (gap if y == 0 and h < 630 else 0))
        im.paste(Image.open(src).convert('RGB').resize((w, h), Image.LANCZOS).crop((0, 0) + box), (x, y))
        if signs:
            mark = sign(i == 1)
            im.paste(mark, (x + w - 64 - 34, 34), mark)
    name = wordmark(30)
    im.paste(Image.new('RGB', name.size, (255, 255, 255)), (34, 34), name)
    im.save(out, quality=86, optimize=True, progressive=True)


def share_pictures(lessons, stretches):
    zones = C.stretches(WEB_REV)
    start, end = (stretches / 'share' / x for x in ('start', 'end'))
    slug = {m[0]: m[1] for m in C.MOVES}
    for lid, frames in SHARE.items():
        share(SITE / f'foundations/media/{slug[lid]}-og.jpg', [lessons / f'share/{lid}/f{f:04d}.png' for f in frames], signs=True)
    share(SITE / 'foundations/og.jpg', [lessons / f'share/{lid}/f{SHARE[lid][1]:04d}.png' for lid in LESSON_WALL])
    for zone, group in zones.items():
        ids = [s['id'] for s in group]
        for i in ids:
            share(SITE / f'stretches/media/{i}-og.jpg', [start / f'{i}.png', end / f'{i}.png'], gap=4)
        wall = ids[:8] if len(ids) >= 8 else PAIRS.get(zone, ids[:2])
        share(SITE / f'stretches/media/{zone}-og.jpg', [end / f'{i}.png' for i in wall], gap=4)
    share(SITE / 'stretches/og.jpg', [end / f'{i}.png' for i in STRETCH_WALL], gap=4)


def main():
    films = [(m[0], m[1], m[3]) for m in C.MOVES] + [(C.OPENING[0], 'opening', C.OPENING[1])]
    if sys.argv[1] == '--jobs':
        for lid, _, frame in films:
            print('film', lid, frame)
        for lid, (first, last) in C.CARDS.items():
            print('card', lid, first, last)
        for lid, frame in STILLS.items():
            print('still', lid, frame)
        for lid, frames in SHARE.items():
            print('share', lid, '%d,%d' % frames)
        return
    if sys.argv[1] == '--starts':
        loops = json.loads((HERE / 'stretches/loops.json').read_text())
        print(json.dumps({i: dict(l, still=0.0) for i, l in loops.items()}))
        return
    LESSONS, STRETCHES = Path(sys.argv[1]), Path(sys.argv[2])
    media = SITE / 'foundations/media'
    media.mkdir(parents=True, exist_ok=True)
    for lid, slug, frame in films:
        shutil.copyfile(LESSONS / f'out/{lid}.mp4', media / f'{slug}.mp4')
        webp(LESSONS / f'posters/{lid}/f{frame:04d}.png', media / f'{slug}.webp')
        if lid in C.CARDS:
            shutil.copyfile(LESSONS / f'cards/{lid}.mp4', media / f'{slug}-card.mp4')
            webp(LESSONS / f'cards/{lid}/f{C.CARDS[lid][0]:04d}.png', media / f'{slug}-card.webp')
    for lid, frame in STILLS.items():
        webp(LESSONS / f'extra/{lid}/f{frame:04d}.png', media / f'app-{lid}.webp')
    moves = SITE / 'stretches/media'
    moves.mkdir(parents=True, exist_ok=True)
    for film in sorted((STRETCHES / 'out').glob('*.mp4')):
        shutil.copyfile(film, moves / film.name)
        webp(film.with_suffix('.png'), moves / (film.stem + '.webp'))
    share_pictures(LESSONS, STRETCHES)
    app = SITE / 'exercises/assets/app'
    app.mkdir(parents=True, exist_ok=True)
    for film in (STRETCHES / 'app').glob('app-*.mp4'):
        shutil.copyfile(film, app / film.name)
    for d in (media, moves, app):
        files = [f for f in d.iterdir() if f.is_file()]
        print(d.relative_to(SITE), len(files), 'files, %.1f MB' % (sum(f.stat().st_size for f in files) / 1e6))


if __name__ == '__main__':
    main()

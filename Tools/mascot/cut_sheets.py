# Cuts the owner's mascot sprite sheets (~/Desktop/Animation Model, 2026-12-01) into aligned frames.
#   python3 cut_sheets.py <sheet.png> <out dir> <slug[,slug row 2]> [align[,align row 2]] [holes]
# Each sheet is 1-2 rows of 12 frames. Sheets with real transparency use their alpha; white ones go
# through Vision subject lifting (the `lift` tool beside this script, built from lift.swift) one slot at a
# time. Each slot keeps the one connected piece nearest its centre, so number badges, "!" marks, hearts
# and a neighbour's foot drop out. Frames keep the sheet's own heights (jumps stay in the air); feet within
# a few pixels of the row's ground snap to it, and x is aligned by `align`: legs (default: lower body
# centre), head (side-view runs) or feet (push-ups: the rear foot).
import os, subprocess, sys, tempfile
from collections import deque
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
LIFT = os.path.join(HERE, 'lift')
COLS = 12


def components(a, thr=40):
    W, H = a.size; px = a.load(); seen = bytearray(W * H); out = []
    for y in range(H):
        for x in range(W):
            if px[x, y] > thr and not seen[y * W + x]:
                q = deque([(x, y)]); seen[y * W + x] = 1; pts = []
                while q:
                    cx, cy = q.popleft(); pts.append((cx, cy))
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < W and 0 <= ny < H and not seen[ny * W + nx] and px[nx, ny] > thr:
                                seen[ny * W + nx] = 1; q.append((nx, ny))
                out.append(pts)
    return out


def rows_of(fg, min_h=120):
    W, H = fg.size; px = fg.load()
    prof = [sum(1 for x in range(0, W, 3) if px[x, y] > 40) for y in range(H)]
    bands, s = [], None
    for y, v in enumerate(prof + [0]):
        if v > 2 and s is None: s = y
        if v <= 2 and s is not None:
            if y - s >= min_h: bands.append((s, y))
            s = None
    return bands


def enclosed_holes(al):
    """See-through pieces of the figure that do not reach the crop's edge."""
    inv = al.point(lambda v: 255 if v < 60 else 0)
    W, H = inv.size
    return [c for c in components(inv, 128) if not any(x in (0, W - 1) or y in (0, H - 1) for x, y in c)]


def main(sheet, out, slug, align='legs', flags=''):
    slugs, aligns = slug.split(','), align.split(',')
    src = Image.open(sheet)
    alpha_sheet = src.mode == 'RGBA' and src.split()[3].histogram()[0] > 0.3 * src.size[0] * src.size[1]
    rgba = src.convert('RGBA'); W, H = rgba.size
    if alpha_sheet:
        fg = rgba.split()[3]
    else:   # anything not near-white, for the layout only
        fg = rgba.convert('L').point(lambda v: 255 if v < 232 else 0)
    bands = rows_of(fg)
    os.makedirs(out, exist_ok=True)
    tmp = tempfile.mkdtemp(prefix='mascot_')
    step = W / COLS
    for ri, (y0, y1) in enumerate(bands):
        y0, y1 = max(0, y0 - 12), min(H, y1 + 12)
        frames = []
        for ci in range(COLS):
            a, b = int(max(0, ci * step - step * 0.35)), int(min(W, (ci + 1) * step + step * 0.35))
            crop = rgba.crop((a, y0, b, y1))
            if alpha_sheet:
                m = crop.split()[3]
            else:
                p = os.path.join(tmp, f'r{ri}c{ci}.png'); crop.convert('RGB').save(p)
                d = os.path.join(tmp, f'r{ri}c{ci}'); os.makedirs(d, exist_ok=True)
                subprocess.run([LIFT, p, d], capture_output=True)
                m = Image.new('L', crop.size, 0)
                for f in os.listdir(d):
                    if f.startswith('mask_'):
                        mm = Image.open(os.path.join(d, f)).convert('L')
                        m.paste(mm, mask=mm)
            # pick the piece nearest the slot centre (big pieces win ties)
            small = m.resize((m.size[0] // 2, m.size[1] // 2))
            comps = [c for c in components(small) if len(c) > 150]
            if not comps:
                print(f'{slug} r{ri} c{ci}: empty'); continue
            cx = small.size[0] / 2
            def score(c):
                xs = sum(p[0] for p in c) / len(c)
                return len(c) - abs(xs - cx) * 60
            best = max(comps, key=score)
            keep = Image.new('L', small.size, 0); kp = keep.load()
            for x, y in best: kp[x, y] = 255
            keep = keep.resize(m.size).filter(ImageFilter.MaxFilter(7))
            al = Image.composite(m, Image.new('L', m.size, 0), keep)
            al = al.point(lambda v: 255 if v >= 235 else v)
            if 'holes' in flags:   # eat_a: the white rice in front of the chest read as background
                ap = al.load(); rgb = crop.convert('RGB').load()
                for h in enclosed_holes(al):
                    below = [rgb[x, y + 3] for x, y in h if y + 3 < al.size[1] and ap[x, y + 3] > 200]
                    if len(h) >= 30 and sum(1 for c in below if max(c) < 70) >= 10:   # sits on the dark bowl
                        ring = set(h)
                        for _ in range(3):   # and the soft rim around it, which showed as a fringe
                            ring |= {(x + dx, y + dy) for x, y in ring for dx in (-1, 0, 1) for dy in (-1, 0, 1)
                                     if 0 <= x + dx < al.size[0] and 0 <= y + dy < al.size[1]}
                        for x, y in ring: ap[x, y] = 255
            fr = crop.copy(); fr.putalpha(al)
            bb = al.point(lambda v: 255 if v > 100 else 0).getbbox()
            frames.append((ci, fr, bb, a))
        if not frames: continue
        # anchor x per frame (in crop coordinates)
        row_align = aligns[min(ri, len(aligns) - 1)]
        def anchor(fr, bb, align=row_align):
            al = fr.split()[3]; px = al.load(); h = bb[3] - bb[1]
            if align == 'head': ys = range(bb[1], bb[1] + max(10, int(h * .16)))
            elif align == 'feet':
                return bb[0]
            else: ys = range(bb[1] + int(h * .55), bb[3])
            xs = [x for y in ys for x in range(bb[0], bb[2]) if px[x, y] > 128]
            return sum(xs) / len(xs) if xs else (bb[0] + bb[2]) / 2
        ground = sorted(f[2][3] for f in frames)[len(frames) // 2]
        placed = []
        for ci, fr, bb, a in frames:
            ax = anchor(fr, bb)
            dy = ground - bb[3] if abs(ground - bb[3]) <= 6 else 0
            placed.append((ci, fr, bb, ax, dy))
        left = max(ax - bb[0] for _, _, bb, ax, _ in placed) + 8
        right = max(bb[2] - ax for _, _, bb, ax, _ in placed) + 8
        top = min(bb[1] + dy for _, _, bb, _, dy in placed) - 8
        bottom = ground + 10
        cw, ch = int(left + right), int(bottom - top)
        name = slugs[ri] if ri < len(slugs) else f'{slugs[0]}_row{ri + 1}'
        d = os.path.join(out, name); os.makedirs(d, exist_ok=True)
        strip = Image.new('RGBA', (cw * len(placed), ch), (0, 0, 0, 0))
        for k, (ci, fr, bb, ax, dy) in enumerate(placed):
            c = Image.new('RGBA', (cw, ch), (0, 0, 0, 0))
            c.paste(fr, (int(round(left - ax)), int(dy - top)), fr)
            c.save(os.path.join(d, f'{name}_{k:02d}.png'))
            strip.paste(c, (k * cw, 0), c)
        strip.save(os.path.join(d, f'{name}_strip.webp'), 'WEBP', quality=86, method=6)
        print(f'{name}: {len(placed)} frames, canvas {cw}x{ch}, heights {[bb[3]-bb[1] for _,_,bb,_,_ in placed]}')


if __name__ == '__main__':
    main(*sys.argv[1:])

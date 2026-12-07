# Packs the cut frames (cut_sheets.py, frames_all/<action>/) for the app and the preview page:
# - one neutral grey: low-saturation pixels lose their tint (the sheets ran from lavender to cool grey)
#   and every action's light skin is brought to one median brightness; coloured marks (blush, hearts,
#   the anger mark) keep their colour;
# - one size: each action is scaled so the head (a sphere, the same in every sheet) has the same width
#   (headprobe.py: the first peak of the row-run profile, median over the 12 frames);
# - one canvas per action, trimmed to the union of its frames, feet on the bottom edge plus a margin;
# - frames as PNG, a horizontal strip as WebP (for the page) and a GIF on the app's dark card.
#   python3 package.py <frames_all dir> <out dir>
import colorsys, glob, json, os, sys
from PIL import Image
from headprobe import head_d

TARGET_LIGHT = 182
SRC, OUT = sys.argv[1], sys.argv[2]


def head_width(f, side=False):
    a = f.split()[3].point(lambda v: 255 if v > 128 else 0); bb = a.getbbox(); px = a.load()
    if side:   # push-up: the head is the right-hand end of the body; take its height there
        x0 = bb[0] + int((bb[2] - bb[0]) * .78)
        ys = [y for y in range(bb[1], bb[3]) for x in range(x0, bb[2]) if px[x, y]]
        return max(ys) - min(ys)
    h = bb[3] - bb[1]; best = 0
    for y in range(bb[1], bb[1] + int(h * .22)):
        xs = [x for x in range(bb[0], bb[2]) if px[x, y]]
        if xs: best = max(best, xs[-1] - xs[0])
    return best


def median_light(frames):
    lum = []
    for f in frames[:3]:
        px = f.load(); W, H = f.size
        for y in range(0, H, 2):
            for x in range(0, W, 2):
                r, g, b, a = px[x, y]
                if a > 250 and (r + g + b) / 3 > 140: lum.append((r * 299 + g * 587 + b * 114) // 1000)
    lum.sort(); return lum[len(lum) // 2]


def recolour(f, gain):
    f = f.copy(); px = f.load(); W, H = f.size
    for y in range(H):
        for x in range(W):
            r, g, b, a = px[x, y]
            if a == 0: continue
            hh, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if s > 0.28 and v > 0.25:      # a coloured mark: keep it
                continue
            l = (r * 299 + g * 587 + b * 114) / 1000 * gain
            l = int(max(0, min(255, l)))
            px[x, y] = (l, l, l, a)
    return f


def main():
    acts = sorted(os.path.basename(d) for d in glob.glob(SRC + '/*') if os.path.isdir(d))
    info = {}
    for act in acts:
        fs = sorted(glob.glob(f'{SRC}/{act}/{act}_[0-9][0-9].png'))
        frames = [Image.open(p).convert('RGBA') for p in fs]
        ds = sorted(head_d(f, side=act == 'pushup') for f in frames)   # median over the frames: a raised hand only fools a few
        info[act] = dict(frames=frames, head=ds[len(ds) // 2], light=median_light(frames))
    heads = sorted(v['head'] for k, v in info.items() if k != 'pushup')
    target_head = heads[len(heads) // 2]
    manifest = {}
    for act, v in info.items():
        scale = target_head / v['head']; gain = TARGET_LIGHT / v['light']
        frames = [recolour(f, gain) for f in v['frames']]
        # trim to the union of the frames, then scale
        box = None
        for f in frames:
            bb = f.split()[3].point(lambda q: 255 if q > 8 else 0).getbbox()
            box = bb if box is None else (min(box[0], bb[0]), min(box[1], bb[1]), max(box[2], bb[2]), max(box[3], bb[3]))
        pad = 6
        box = (max(0, box[0] - pad), max(0, box[1] - pad), min(frames[0].size[0], box[2] + pad), min(frames[0].size[1], box[3] + 2))
        cw, ch = int(round((box[2] - box[0]) * scale)), int(round((box[3] - box[1]) * scale))
        d = os.path.join(OUT, act); os.makedirs(d, exist_ok=True)
        for old in glob.glob(d + '/*'): os.remove(old)
        strip = Image.new('RGBA', (cw * len(frames), ch), (0, 0, 0, 0)); gif = []
        for k, f in enumerate(frames):
            c = f.crop(box).resize((cw, ch), Image.LANCZOS)
            c.save(os.path.join(d, f'{act}_{k:02d}.png'))
            strip.paste(c, (k * cw, 0), c)
            g = Image.new('RGBA', (cw + 20, ch + 20), (27, 28, 32, 255)); g.alpha_composite(c, (10, 10))
            gif.append(g.convert('RGB').quantize(colors=96, method=Image.Quantize.MEDIANCUT))
        strip.save(os.path.join(d, f'{act}_strip.webp'), 'WEBP', quality=84, method=6)
        gif[0].save(os.path.join(d, f'{act}.gif'), save_all=True, append_images=gif[1:], duration=100, loop=0)
        manifest[act] = dict(frames=len(frames), w=cw, h=ch, scale=round(scale, 3), gain=round(gain, 3))
        print(f'{act:18s} {len(frames)} frames {cw}x{ch}  scale {scale:.2f}  gain {gain:.2f}')
    json.dump(manifest, open(os.path.join(OUT, 'manifest.json'), 'w'), indent=1)


main()

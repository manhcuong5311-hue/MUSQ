# Fills see-through holes enclosed by the figure with the sheet's own pixels (2026-12-01: the white rice
# in eat_a sits in front of the chest and Vision took it for background). Only holes whose pixels touch
# the bowl (dark pixels right below them) are filled, so a real gap between an arm and the body stays open.
#   fill_holes.py <action dir> [--dry]
import glob, os, sys
from collections import deque
from PIL import Image
def holes(a):
    W, H = a.size; px = a.load(); seen = bytearray(W * H); out = []
    for y in range(H):
        for x in range(W):
            if px[x, y] < 60 and not seen[y * W + x]:
                q = deque([(x, y)]); seen[y * W + x] = 1; pts = []; edge = False
                while q:
                    cx, cy = q.popleft(); pts.append((cx, cy))
                    if cx in (0, W - 1) or cy in (0, H - 1): edge = True
                    for nx, ny in ((cx+1,cy),(cx-1,cy),(cx,cy+1),(cx,cy-1)):
                        if 0 <= nx < W and 0 <= ny < H and not seen[ny*W+nx] and px[nx, ny] < 60:
                            seen[ny*W+nx] = 1; q.append((nx, ny))
                if not edge: out.append(pts)
    return out
d = sys.argv[1]; dry = '--dry' in sys.argv
for p in sorted(glob.glob(d + '/*_[0-9][0-9].png')):
    f = Image.open(p); a = f.split()[3]; rgb = f.convert('RGB').load()
    filled = []
    for h in holes(a):
        if len(h) < 30: continue
        xs = [x for x, _ in h]; ys = [y for _, y in h]
        below = [rgb[x, y + 3] for x, y in h if y + 3 < f.size[1] and a.getpixel((x, y + 3)) > 200]
        dark = sum(1 for c in below if max(c) < 70)
        filled.append((len(h), (min(xs), min(ys), max(xs), max(ys)), dark))
    print(os.path.basename(p), filled)

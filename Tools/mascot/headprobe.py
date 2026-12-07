import glob, os, sys
from PIL import Image
def longest_runs(a, bb, y0, y1):
    px = a.load(); out = []
    for y in range(y0, y1):
        best = cur = 0
        for x in range(bb[0], bb[2]):
            if px[x, y] > 128: cur += 1; best = max(best, cur)
            else: cur = 0
        out.append(best)
    return out
def head_d(f, side=False):
    a = f.split()[3]; bb = a.point(lambda v: 255 if v > 128 else 0).getbbox(); h = bb[3] - bb[1]
    if side:   # push-up: columns instead of rows, right end
        a = a.rotate(90, expand=True); bb = a.point(lambda v: 255 if v > 128 else 0).getbbox(); h = bb[3] - bb[1]
        runs = longest_runs(a, bb, bb[1], bb[1] + int(h * .35))
    else:
        runs = longest_runs(a, bb, bb[1], bb[1] + int(h * .45))
    # the head: the first peak of the run profile (smoothed) after it passes 40 px
    sm = [sum(runs[max(0, i - 2):i + 3]) / len(runs[max(0, i - 2):i + 3]) for i in range(len(runs))]
    peak = 0
    for i, v in enumerate(sm):
        if v > peak: peak = v
        elif peak > 40 and v < peak * 0.9: break
    return peak
if __name__ == '__main__':
    for d in sorted(glob.glob(sys.argv[1] + '/*')):
        act = os.path.basename(d)
        fs = sorted(glob.glob(f'{d}/{act}_[0-9][0-9].png'))
        ds = sorted(head_d(Image.open(p), side=act == 'pushup') for p in fs)
        print(f'{act:18s} median {ds[len(ds)//2]:6.1f}  min {ds[0]:6.1f} max {ds[-1]:6.1f}')

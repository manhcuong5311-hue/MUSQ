# Framings and lengths for the website's stretch films: the whole clip inside a square card.
#   B=/Applications/Blender.app/Contents/Resources/5.1/python/bin/python3.13
#   $B loops.py [id ...]        writes loops.json (every stretch of StretchCatalog.swift, or only the named ones; ~1 s each)
# Yaw, pitch and the poster's moment are the app's own; only the zoom is fitted again, to a square and to the whole
# clip (Tools/thumbnails/stretch_tiles.json fits one pose, the app's player a tall screen). A drill that repeats itself
# inside its clip is filmed for one turn only.
import json, os, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'model-pipeline'))
import stretch_frame as sf
from pxr import Usd, UsdGeom

OUT = os.environ.get('OUT') or os.path.join(HERE, 'loops.json')
rng = np.random.default_rng(1)
WAYS = rng.normal(size=(800, 3))


def outer(p):
    """The points furthest out in 800 directions: all a framing needs."""
    return p[np.unique(np.argmax(p @ WAYS.T, axis=0))]


def turn(st, t0, t1):
    """The shortest stretch of frames after which the body is back where it was, moving the same way."""
    sk, q = sf.skeleton(st)
    n = int(round(t1 - t0))
    x = np.array([np.array(q.ComputeJointWorldTransforms(UsdGeom.XformCache(t0 + i)))[:, 3, :3] for i in range(n + 1)])
    seam = lambda k: float(np.abs(x[:4] - x[k:k + 4]).max()) if k + 4 <= n + 1 else float(np.abs(x[0] - x[k]).max())
    for k in range(36, n // 2 + 1):
        if np.abs(x[:n - k + 1] - x[k:]).max() < .02 and seam(k) < .012 and seam(k) <= min(seam(k - 1), seam(k + 1)):
            return k, seam(k)
    return n, float(np.abs(x[0] - x[n]).max())


if __name__ == '__main__':
    rows = json.load(open(OUT)) if os.path.exists(OUT) else {}
    order = []
    for s in sf.catalog():
        order.append(s['id'])
        if s['id'] not in sys.argv[1:] and (len(sys.argv) > 1 or s['id'] in rows):
            continue
        path = sf.MODELS + s['res'] + '.usdc'
        st = Usd.Stage.Open(path)
        t0, t1, fps = st.GetStartTimeCode(), st.GetEndTimeCode(), st.GetTimeCodesPerSecond()
        frames, gap = turn(st, t0, t1)
        seconds = np.linspace(0, frames / fps, 13)
        p = np.vstack([outer(f) for f in sf.figure(path, seconds)])
        z, off, e = sf.solve(p, s['yaw'], s['pitch'], 1., .88, .88, .90, ground=False)
        rows[s['id']] = dict(res=s['res'], yaw=s['yaw'], pitch=s['pitch'], zoom=round(float(z), 3), off=[round(float(v), 3) for v in off],
                             still=s['still'] % (frames / fps), frames=frames, fps=fps)
        print('%-26s zoom %.3f  clip %5.1f s, film %5.1f s (seam %.1f mm)  %s' % (
            s['id'], z, (t1 - t0) / fps, frames / fps, gap * 1000, sf.show(e)), flush=True)
    json.dump({i: rows[i] for i in order if i in rows}, open(OUT, 'w'), indent=1)
    print(len(rows), 'framings')

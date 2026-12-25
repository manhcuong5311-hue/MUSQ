# Framing for the female stretch models (2026-11-28; rewritten 2026-12-23 for the new body and for views from above):
# an offline replica of USDZViewport's camera. Run it with Blender's Python (numpy + pxr):
#   B=/Applications/Blender.app/Contents/Resources/5.1/python/bin/python3.13
#   $B stretch_frame.py measure [Resource ...]          where the drawn figure lands in the player with the framings of
#                                                       StretchCatalog.swift, over the whole clip (1.00 = the edge),
#                                                       and how far its middle strays when it is dragged around
#   $B stretch_frame.py solve <Resource> yaw [pitch]    the largest framing that keeps the whole clip in the player
#   $B stretch_frame.py tile <Resource> yaw pitch still the square framing of the library tile, fitted to that one pose
#
# Player: the joints of the whole clip, 10 cm around each, inside .90 of the half-width and .84 of the half-height (the
# picture is 0.78 wide for 1 high); a lying or seated pose fits by its width and is lowered to where a standing figure's
# feet go. Seen from above (pitch, radians) the floor rises in the picture, so the bottom edge moves up by half the pitch.
# The figure's middle sits on the axis the viewer's drag turns it about (on_axis), so it stays in the picture.
# Tile: the drawn meshes, not the joints (hair and shoes stick out further), inside .88 of the square.
# A pose on the floor reads best from about 0.15-0.35 above; a standing one from pitch 0.
#
# LONGEST and CENTER are the box RealityKit gives the bind pose, the same for every stretch model because they share one
# body (AnatomyBodyFemaleStretch.usdc). A new body: measure it again (the union of its meshes in the bind pose).
import json, math, os, re, sys
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
os.environ.setdefault('PXR_AR_DEFAULT_SEARCH_PATH', ROOT + '/GymWorkout/Resources/Models/Shared')
from pxr import Usd, UsdGeom, UsdSkel

MODELS = ROOT + '/GymWorkout/Resources/Models/Stretch/'
LONGEST, CENTER = 1.89009, np.array([.00003, .94604, .11135])
DISTANCE, TAN, ASPECT = 2.05, math.tan(math.radians(16)), .78
# joints that are not the body: controllers, helpers, the attachment and the support she holds
SKIP = ('MCH', 'CTRL', 'DEF_', 'ORG', 'attachment', 'support', 'guide', 'deltoid_arc', 'HLP_')


def catalog():
    """The stretches of StretchCatalog.swift: id, name, target, res, both, dynamic, still, yaw, pitch, zoom, off."""
    src = open(ROOT + '/GymWorkout/Models/StretchCatalog.swift', encoding='utf-8').read()
    src = re.sub(r'Stretch\(\s+id: ("[^"]+"),\s+name: ("[^"]+"),', r'Stretch(\1, \2,', src)  # the one written with labels
    rows = []
    for m in re.finditer(r'Stretch\("([a-z0-9-]+)", "([^"]+)",\s+target: "([^"]+)"(.*?)tileStill: ([\d.]+)\s*\)', src, re.S):
        f = re.search(r'framing: ModelFraming\((.*?)\)(?:,|$)', m[4], re.S)[1]

        def number(key, default):
            v = re.search(key + r': (-?[\d.]+)', f)
            return float(v[1]) if v else default
        off = re.search(r'offset: \[([^\]]+)\]', f)
        rows.append(dict(id=m[1], name=m[2], target=m[3], res=re.search(r'resource: "([^"]+)"', m[4])[1],
                         both='sides: .both' in m[4], dynamic='.dynamic' in m[4], still=float(m[5]), yaw=number('yaw', 0.),
                         pitch=number('pitch', 0.), zoom=number('zoom', 1.),
                         off=[float(x) for x in off[1].split(',')] if off else [0., 0., 0.]))
    return rows


def skeleton(st):
    sk = next(p for p in st.Traverse() if p.IsA(UsdSkel.Skeleton))
    return sk, UsdSkel.Cache().GetSkelQuery(UsdSkel.Skeleton(sk))


def joints(path, nt=24):
    """Ten centimetres around every joint of the body, over the whole clip."""
    st = Usd.Stage.Open(path)
    t0, t1 = st.GetStartTimeCode(), st.GetEndTimeCode()
    sk, q = skeleton(st)
    names = [str(j).split('/')[-1] for j in q.GetJointOrder()]
    keep = [i for i, n in enumerate(names) if not n.startswith(SKIP) and n != 'root']
    r = .10
    corners = np.array([[a, b, c] for a in (-r, r) for b in (-r, r) for c in (-r, r)])
    out = []
    for i in range(nt):
        x = np.array(q.ComputeJointWorldTransforms(UsdGeom.XformCache(t0 + (t1 - t0) * i / (nt - 1))))[:, 3, :3]
        out.append((x[keep][:, None] + corners[None]).reshape(-1, 3))
        head, neck = x[names.index('head')], x[names.index('neck')]
        up = (head - neck) / np.linalg.norm(head - neck)
        out.append(np.array([head + up * .16 + [a, 0, c] for a in (-.1, .1) for c in (-.1, .1)]))
    return np.vstack(out)


def figure(path, times=None):
    """The drawn figure (skinned meshes, every third point) at the given seconds, or at 17 moments of the clip."""
    st = Usd.Stage.Open(path)
    sk, q = skeleton(st)
    parts = []
    for p in st.Traverse():
        if not p.IsA(UsdGeom.Mesh) or '/Anatomy_MasterRig/' not in p.GetPath().pathString:
            continue
        b = UsdSkel.BindingAPI(p)
        ip = b.GetJointIndicesPrimvar()
        e = ip.GetElementSize() if ip and ip.HasValue() else 0
        if not e:
            continue
        g = np.array(b.GetGeomBindTransformAttr().Get())
        pts = np.array(UsdGeom.Mesh(p).GetPointsAttr().Get(), np.float64) @ g[:3, :3] + g[3, :3]
        s = slice(None, None, 3)
        parts.append((np.c_[pts, np.ones(len(pts))][s], np.array(ip.Get()).reshape(-1, e)[s],
                      np.array(b.GetJointWeightsPrimvar().Get()).reshape(-1, e)[s]))
    t0, t1, fps = st.GetStartTimeCode(), st.GetEndTimeCode(), st.GetTimeCodesPerSecond()
    codes = np.linspace(t0, t1, 17) if times is None else [t0 + s * fps for s in times]
    out = []
    for t in codes:
        skin = np.array(q.ComputeSkinningTransforms(t))
        world = np.array(UsdGeom.XformCache(t).GetLocalToWorldTransform(sk))
        x = np.vstack([np.einsum('vj,vjab,va->vb', w, skin[i], p) for p, i, w in parts]) @ world
        out.append(x[:, :3])
    return out


def project(p, yaw, pitch, zoom, off, aspect=ASPECT):
    """x0, x1, y0, y1 of the points in the picture, -1...1 from edge to edge."""
    w = (p - CENTER) * (zoom / LONGEST) + np.array(off)
    c, s = math.cos(yaw), math.sin(yaw)
    x, z, y = w[:, 0] * c + w[:, 2] * s, -w[:, 0] * s + w[:, 2] * c, w[:, 1]
    c, s = math.cos(pitch), math.sin(pitch)
    y, z = y * c - z * s, y * s + z * c
    d = DISTANCE - z
    xs, ys = x / (d * TAN * aspect), y / (d * TAN)
    return xs.min(), xs.max(), ys.min(), ys.max()


def to_offset(yaw, pitch, screen):
    """A shift in the picture (right, up, toward the camera) as a ModelFraming offset."""
    x, y, z = screen
    c, s = math.cos(pitch), math.sin(pitch)
    y, z = y * c + z * s, -y * s + z * c
    c, s = math.cos(yaw), math.sin(yaw)
    return np.array([x * c - z * s, y, x * s + z * c])


def solve(p, yaw, pitch=0., aspect=ASPECT, mx=.90, mt=.84, mb=.84, ground=True):
    """The largest zoom and its offset with the points inside the margins; ground: lowered onto the bottom margin."""
    def at(z, sc):
        return project(p, yaw, pitch, z, to_offset(yaw, pitch, sc), aspect)
    lo, hi, best = .2, 2.5, None
    for _ in range(40):
        z, sc = (lo + hi) / 2, np.zeros(3)
        for _ in range(8):
            x0, x1, y0, y1 = at(z, sc)
            sc[0] -= (x0 + x1) / 2 * DISTANCE * TAN * aspect
            sc[1] -= (y0 / mb + y1 / mt) / 2 * DISTANCE * TAN * (mt + mb) / 2
        x0, x1, y0, y1 = at(z, sc)
        if max(-x0, x1) <= mx and y1 <= mt + 1e-3 and -y0 <= mb + 1e-3:
            best, lo = (z, sc.copy()), z
        else:
            hi = z
    z, sc = best
    if ground and at(z, sc)[2] > -mb + .02:
        lo, hi = -2., 0.
        for _ in range(40):
            d = (lo + hi) / 2
            if at(z, sc + [0, d, 0])[2] < -mb:
                lo = d
            else:
                hi = d
        sc = sc + [0, hi, 0]
    return z, to_offset(yaw, pitch, sc), at(z, sc)


def on_axis(p, yaw, pitch, zoom, off):
    """The same picture with the figure's middle on the axis a drag turns it about: the offset's depth moves there, zoom
    and the rest of the offset make up for it. Without this a pose on the floor slides out of the picture as it turns."""
    c, s = math.cos(yaw), math.sin(yaw)
    q, o = (p - CENTER) * (zoom / LONGEST), np.array(off)
    depth = -q[:, 0] * s + q[:, 2] * c
    middle = (depth.min() + depth.max()) / 2

    def framing(v):
        return zoom * v[0], np.array([v[1] * c + v[0] * middle * s, v[2], v[1] * s - v[0] * middle * c])

    want = np.array(project(p, yaw, pitch, zoom, off))
    v = np.array([1., o[0] * c + o[2] * s, o[1]])
    for _ in range(12):
        miss = np.array(project(p, yaw, pitch, *framing(v))) - want
        slope = np.stack([(np.array(project(p, yaw, pitch, *framing(v + d))) -
                           np.array(project(p, yaw, pitch, *framing(v - d)))) / 2e-4 for d in np.eye(3) * 1e-4], 1)
        v = v - np.linalg.lstsq(slope, miss, rcond=None)[0]
    return framing(v)


def drift(p, yaw, pitch, zoom, off):
    """How far the figure's middle leaves the middle of the picture on a full turn (1.00 = the edge)."""
    e = [project(p, yaw + a * math.pi / 6, pitch, zoom, off) for a in range(12)]
    return max(abs(x0 + x1) / 2 for x0, x1, _, _ in e)


def player(res, yaw, pitch=0.):
    p = joints(MODELS + res + '.usdc')
    z, off, _ = solve(p, yaw, pitch, mb=.84 - .5 * pitch)
    z, off = on_axis(p, yaw, pitch, z, off)
    return z, off, project(p, yaw, pitch, z, off)


def tile(res, yaw, pitch, still):
    return solve(figure(MODELS + res + '.usdc', [still])[0], yaw, pitch, 1., .88, .88, .88, ground=False)


def show(e):
    return 'x %.2f..%.2f y %.2f..%.2f' % tuple(e)


if __name__ == '__main__':
    cmd, a = sys.argv[1], sys.argv[2:]
    if cmd == 'measure':
        for s in catalog():
            if a and s['res'] not in a:
                continue
            p = np.vstack(figure(MODELS + s['res'] + '.usdc'))
            f = s['yaw'], s['pitch'], s['zoom'], s['off']
            print('%-32s %s  turned: its middle %.2f off' % (s['res'], show(project(p, *f)), drift(p, *f)), flush=True)
    else:
        yaw, pitch = float(a[1]), float(a[2]) if len(a) > 2 else 0.
        z, off, e = player(a[0], yaw, pitch) if cmd == 'solve' else tile(a[0], yaw, pitch, float(a[3]))
        print('%s ModelFraming(yaw: %g, zoom: %.3f, offset: [%s]%s)  %s' % (
            a[0], yaw, z, ', '.join('%.3f' % v for v in off), ', pitch: %g' % pitch if pitch else '', show(e)))

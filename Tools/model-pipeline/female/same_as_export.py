# Every app stretch against the export it came from (2026-12-23): the drawn figure (its fixed seam shapes included) and
# every prop, at seven moments of the clip. A model made right is off by 0.0000 mm.
#   same_as_export.py [Resource ...]            against Resources/Models/Stretch; the pairs are convert_all.py's stretch-1223 jobs
#   PART=0/5 same_as_export.py                  one fifth of them, to run five at once
# The export must still be in SourceExports (on the SSD).
import os, re, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(HERE + '/../../..')
os.environ.setdefault('PXR_AR_DEFAULT_SEARCH_PATH', ROOT + '/GymWorkout/Resources/Models/Shared')
from pxr import Gf, Usd, UsdGeom, UsdSkel

JOBS = re.findall(r'"(stretch-1223/[^"]+)":\s+"Stretch/([^"]+)"', open(HERE + '/../convert_all.py').read())
UPRIGHT = np.array(Gf.Matrix4d().SetRotate(Gf.Rotation(Gf.Vec3d(1, 0, 0), -90)))  # the exports are Z-up


def figure(st, fixed):
    sk = next(p for p in st.Traverse() if p.IsA(UsdSkel.Skeleton))
    q = UsdSkel.Cache().GetSkelQuery(UsdSkel.Skeleton(sk))
    parts = {}
    for p in st.Traverse():
        if not p.IsA(UsdGeom.Mesh) or '/Anatomy_MasterRig/' not in p.GetPath().pathString:
            continue
        b = UsdSkel.BindingAPI(p)
        pts = np.array(UsdGeom.Mesh(p).GetPointsAttr().Get(), np.float64)
        if fixed:
            for name, target in zip(b.GetBlendShapesAttr().Get() or [], b.GetBlendShapeTargetsRel().GetTargets()):
                if str(name).startswith('B4_RestGapClose'):
                    s = UsdSkel.BlendShape(st.GetPrimAtPath(target))
                    o, at = np.array(s.GetOffsetsAttr().Get(), float), s.GetPointIndicesAttr().Get()
                    if at:
                        np.add.at(pts, np.array(at), o)
                    else:
                        pts += o
        ip = b.GetJointIndicesPrimvar()
        e = ip.GetElementSize() if ip and ip.HasValue() else 0
        g = b.GetGeomBindTransformAttr().Get()
        if e and g:
            pts = pts @ np.array(g)[:3, :3] + np.array(g)[3, :3]
        parts['/'.join(p.GetPath().pathString.split('/')[3:])] = (
            p, np.c_[pts, np.ones(len(pts))], np.array(ip.Get()).reshape(-1, e) if e else None,
            np.array(b.GetJointWeightsPrimvar().Get()).reshape(-1, e) if e else None)
    return q, sk, parts


def world(xc, p):
    return np.array(xc.GetLocalToWorldTransform(p))


def drawn(xc, q, sk, part, t):
    p, pts, joints, weights = part
    if joints is None:
        return pts @ world(xc, p)
    s = slice(None, None, 3)
    return np.einsum('vj,vjab,va->vb', weights[s], np.array(q.ComputeSkinningTransforms(t))[joints[s]], pts[s]) @ world(xc, sk)


def points(p, t):
    a = UsdGeom.Mesh(p).GetPointsAttr()
    v = np.array(a.Get(t) or a.Get())
    return np.c_[v, np.ones(len(v))]


part, parts = (int(x) for x in os.environ.get('PART', '0/1').split('/'))
jobs = [j for j in JOBS if not sys.argv[1:] or j[1] in sys.argv[1:]]
for raw, res in jobs[part::parts]:
    a = Usd.Stage.Open(f'{ROOT}/SourceExports/{raw}.usdc')
    b = Usd.Stage.Open(f'{ROOT}/GymWorkout/Resources/Models/Stretch/{res}.usdc')
    qa, sa, A = figure(a, True)
    qb, sb, B = figure(b, False)
    assert set(A) == set(B), set(A) ^ set(B)
    end = int(a.GetEndTimeCode())
    props = [p for p in b.Traverse() if p.IsA(UsdGeom.Mesh) and '/Anatomy_MasterRig/' not in p.GetPath().pathString
             and UsdGeom.Imageable(p).ComputeVisibility() != 'invisible' and a.GetPrimAtPath(p.GetPath())]
    body = prop = 0.
    for t in np.unique(np.linspace(1, end, 7).round()):
        xa, xb = UsdGeom.XformCache(t), UsdGeom.XformCache(t)
        for name in A:
            d = drawn(xa, qa, sa, A[name], t) @ UPRIGHT - drawn(xb, qb, sb, B[name], t)
            body = max(body, np.linalg.norm(d[:, :3], axis=1).max())
        for p in props:
            o = a.GetPrimAtPath(p.GetPath())
            d = points(o, t) @ world(xa, o) @ UPRIGHT - points(p, t) @ world(xb, p)
            prop = max(prop, np.linalg.norm(d[:, :3], axis=1).max())
    print('%-32s figure off by %.4f mm, %d props off by %.4f mm' % (res, body * 1e3, len(props), prop * 1e3), flush=True)

# Normals once per point instead of once per corner (2026-12-23), where every corner of a point has the same one: the look
# does not change and the shared body is 8 MB smaller. A mesh with real hard edges keeps its corners.
#   weld_normals.py <full model.usdc> ...      (in place; before share_body.py / slim_one.sh, on every model the same way)
import os, sys
import numpy as np
from pxr import Usd, UsdGeom, Vt


def weld(path, tol=2e-3):
    st = Usd.Stage.Open(path)
    before = after = 0
    kept = []
    for p in st.Traverse():
        if not p.IsA(UsdGeom.Mesh) or '/Anatomy_MasterRig/' not in p.GetPath().pathString:
            continue
        m = UsdGeom.Mesh(p)
        n = m.GetNormalsAttr().Get()
        if n is None or m.GetNormalsInterpolation() != 'faceVarying':
            continue
        n = np.array(n, np.float64)
        corner = np.array(m.GetFaceVertexIndicesAttr().Get())
        s = np.zeros((len(m.GetPointsAttr().Get()), 3))
        np.add.at(s, corner, n)
        length = np.linalg.norm(s, axis=1, keepdims=True)
        v = s / np.where(length < 1e-12, 1, length)
        off = np.abs(n - v[corner]).max(1)
        before += len(n)
        if off.max() <= tol:
            m.GetNormalsAttr().Set(Vt.Vec3fArray.FromNumpy(v.astype(np.float32)))
            m.SetNormalsInterpolation('vertex')
            after += len(v)
        else:
            kept.append(p.GetPath().pathString.split('/')[3])
            after += len(n)
    tmp = path + '.weld.tmp.usdc'
    st.GetRootLayer().Export(tmp)
    os.replace(tmp, path)
    print(os.path.basename(path), 'normals', before, '->', after, f'{os.path.getsize(path) / 1e6:.1f} MB; still per corner:', len(kept), kept[:14])


for f in sys.argv[1:]:
    weld(f)

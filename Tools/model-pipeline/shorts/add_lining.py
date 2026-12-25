# The lining (2026-12-22). In a deep hinge or squat, and with the thighs opened, the front edge of the adductor longus
# comes through the front of the shorts: the cloth there follows the thighs, the muscle's upper end follows the pelvis.
# It is a spot of 1-3 cm2 on each side of the groin, red on a lift that paints the adductors (the sumo lifts) and grey
# on the others. This gives a model a second layer of cloth over exactly those parts of the muscles, 1.5 mm outside
# them and skinned like them, so what comes through is the colour of the shorts. The parts:
#   adductor longus above the hems; the inner edge of the gluteus maximus beside the tailbone (seen from the front
#   between the legs in a wide leg raise); the top of the semitendinosus.
# It is a skinned mesh of its own, Anatomy_ShortsLining, with the shorts' material and one unlit point of their UVs,
# like Anatomy_ShortsPatch (add_crotch_patch.py); the app dresses it with the shorts by the "Anatomy_Shorts" prefix.
# The shared body and the older models are left as they are: they show the same spots.
#   PXR_AR_DEFAULT_SEARCH_PATH=<repo>/GymWorkout/Resources/Models/Shared python3 add_lining.py <model.usdc>...
# Works on a converted model and on a finished one (it reads the muscles through the shared body); needs plain Python
# with pxr and numpy.
import os, sys
import numpy as np
from pxr import Gf, Sdf, Usd, UsdGeom, UsdShade, UsdSkel, Vt

RIG = "/root/Anatomy_MasterRig"
SURFACE = f"{RIG}/Anatomy_Shorts/Anatomy_Shorts_Surface"
LINING = f"{RIG}/Anatomy_ShortsLining"
UV = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "crotch_patch.npz"))["uv"]
OUT = 0.0015
# rest pose, metres: x across (left +), y to the back, z up
PARTS = {
    "AdductorLongus": lambda p: (p[:, 2] > 0.75) & (p[:, 2] < 0.87),
    "GluteusMaximus": lambda p: (abs(p[:, 0]) < 0.024) & (p[:, 2] > 0.892) & (p[:, 2] < 0.938),
    "Semitendinosus": lambda p: p[:, 2] > 0.845,
}


def triangles_of(mesh):
    counts = np.array(mesh.GetFaceVertexCountsAttr().Get())
    index = np.array(mesh.GetFaceVertexIndicesAttr().Get())
    out, at = [], 0
    for c in counts:
        out += [(index[at], index[at + k], index[at + k + 1]) for k in range(1, c - 1)]
        at += c
    return np.array(out)


def part(prim, wanted):
    """The wanted end of one muscle, moved out along its smooth normals, with its own skin weights."""
    mesh, skin = UsdGeom.Mesh(prim), UsdSkel.BindingAPI(prim)
    assert skin.GetGeomBindTransformAttr().Get() == Gf.Matrix4d(1), prim
    points, faces = np.array(mesh.GetPointsAttr().Get(), float), triangles_of(mesh)
    normals = np.zeros_like(points)
    across = np.cross(points[faces[:, 1]] - points[faces[:, 0]], points[faces[:, 2]] - points[faces[:, 0]])
    for k in range(3):
        np.add.at(normals, faces[:, k], across)
    normals /= np.maximum(np.linalg.norm(normals, axis=1), 1e-12)[:, None]
    faces = faces[wanted(points)[faces].all(1)]
    used, faces = np.unique(faces, return_inverse=True)
    size = skin.GetJointIndicesPrimvar().GetElementSize()
    joints = np.array(skin.GetJointIndicesPrimvar().Get()).reshape(-1, size)[used]
    weights = np.array(skin.GetJointWeightsPrimvar().Get(), float).reshape(-1, size)[used]
    fill = np.zeros((len(used), 4 - size))
    return (points + normals * OUT)[used], normals[used], faces.reshape(-1, 3), \
        np.hstack([joints, fill]).astype(np.int32), np.hstack([weights, fill])


def add(path):
    stage = Usd.Stage.Open(path)
    shorts = stage.GetPrimAtPath(SURFACE)
    if not shorts:
        return "no male shorts"
    if stage.GetPrimAtPath(LINING):
        return "already there"
    pieces, base = [], 0
    for name, wanted in PARTS.items():
        for side in "LR":
            p = part(stage.GetPrimAtPath(f"{RIG}/{name}_{side}/{name}_{side}_Mesh"), wanted)
            pieces.append((p[0], p[1], p[2] + base, p[3], p[4]))
            base += len(p[0])
    points, normals, faces, joints, weights = (np.concatenate([p[i] for p in pieces]) for i in range(5))

    UsdGeom.Xform.Define(stage, LINING)
    mesh = UsdGeom.Mesh.Define(stage, f"{LINING}/Anatomy_ShortsLining_Surface")
    mesh.CreateDoubleSidedAttr(True)
    mesh.CreateSubdivisionSchemeAttr("none")
    mesh.CreatePointsAttr(Vt.Vec3fArray.FromNumpy(points.astype(np.float32)))
    mesh.CreateFaceVertexCountsAttr(Vt.IntArray([3] * len(faces)))
    mesh.CreateFaceVertexIndicesAttr(Vt.IntArray.FromNumpy(faces.astype(np.int32).ravel()))
    mesh.CreateNormalsAttr(Vt.Vec3fArray.FromNumpy(normals.astype(np.float32)))
    mesh.SetNormalsInterpolation("vertex")
    mesh.CreateExtentAttr(Vt.Vec3fArray([Gf.Vec3f(*map(float, points.min(0))), Gf.Vec3f(*map(float, points.max(0)))]))
    uv = UsdGeom.PrimvarsAPI(mesh).CreatePrimvar("st", Sdf.ValueTypeNames.TexCoord2fArray, "vertex")
    uv.Set(Vt.Vec2fArray([Gf.Vec2f(*map(float, UV))] * len(points)))
    skin = UsdSkel.BindingAPI.Apply(mesh.GetPrim())
    skin.CreateGeomBindTransformAttr(Gf.Matrix4d(1))
    skin.CreateJointIndicesPrimvar(False, 4).Set(Vt.IntArray.FromNumpy(joints.ravel()))
    skin.CreateJointWeightsPrimvar(False, 4).Set(Vt.FloatArray.FromNumpy(weights.astype(np.float32).ravel()))
    skin.CreateSkeletonRel().SetTargets(UsdSkel.BindingAPI(shorts).GetSkeletonRel().GetTargets())
    UsdShade.MaterialBindingAPI.Apply(mesh.GetPrim()).Bind(UsdShade.MaterialBindingAPI(shorts).ComputeBoundMaterial()[0])
    tmp = path + ".lining.tmp.usdc"    # compact save, as in rebase_shorts.py
    stage.GetRootLayer().Export(tmp)
    os.replace(tmp, path)
    return f"lining added ({len(points)} points, {len(faces)} triangles)"


if __name__ == "__main__":
    for p in sys.argv[1:]:
        print(f"{os.path.basename(p):52s} {add(p)}")

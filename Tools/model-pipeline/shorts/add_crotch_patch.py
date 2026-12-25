# The crotch patch (2026-12-22). The shared shorts' crotch follows the thighs alone, so past about 95 degrees of
# hip bend the cloth is drawn up into the belly, a hole opens behind the front panel and the pubic ends of the belly
# muscles show ("khi xuống sâu quá bị lòi ở háng", the owner on the Smith deficit deadlifts). The fix made in Blender
# (HIKSEMI BLENDER/Bai_moi_IG_20261221B/tools/shorts_v2.py) is 918 more points of cloth that never move against the
# pelvis: inside the shorts when standing, across the hole when the hips bend.
#
# The shorts themselves are the shared body's in every male model (rebase_shorts.py, share_body.py), so the patch
# goes in as a skinned mesh of its own, Anatomy_ShortsPatch, beside them: same material, pelvis only, every triangle
# at one unlit point of the shorts' UVs. The app dresses it with the shorts (ShortsGluteZone and USDZViewport go by
# the "Anatomy_Shorts" prefix of the mesh names), and the other models stay as they are. An export from a .blend that
# has the patch carries it inside its shorts; rebase_shorts.py puts the body's shorts back first.
#   python3 add_crotch_patch.py <model.usdc>...    after rebase_shorts.py, before pad_one.sh and slim_one.sh
# Which lifts need it: count the bare muscle with HIKSEMI .../Bai_moi_IG_20261221B/tools/bare_groin.py. Not for a
# lift that holds the hips near 83 degrees (the bench-supported hip abduction): nothing is bare there, and the
# patch's front edge shows as a dot.
import os, sys
import numpy as np
from pxr import Gf, Sdf, Usd, UsdSkel, Vt

RIG = "/root/Anatomy_MasterRig"
SHORTS = Sdf.Path(f"{RIG}/Anatomy_Shorts")
PATCH = Sdf.Path(f"{RIG}/Anatomy_ShortsPatch")
DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "crotch_patch.npz")


def add(path):
    layer = Sdf.Layer.FindOrOpen(path)
    if layer.GetPrimAtPath(SHORTS) is None:
        return "no male shorts"
    if layer.GetPrimAtPath(PATCH) is not None:
        return "already there"
    stage = Usd.Stage.Open(path)
    skel = next(p for p in stage.Traverse() if p.IsA(UsdSkel.Skeleton) and RIG in p.GetPath().pathString)
    joints = [str(j).split("/")[-1] for j in UsdSkel.Skeleton(skel).GetJointsAttr().Get()]
    data = np.load(DATA)
    points, triangles, normals = data["points"], data["triangles"], data["normals"]
    n = len(points)

    # The shorts' own prim, so the patch keeps their transform, material and skeleton; then its own shape.
    if not Sdf.CopySpec(layer, SHORTS, layer, PATCH):
        raise SystemExit(f"{path}: cannot copy {SHORTS}")
    holder = layer.GetPrimAtPath(PATCH)
    mesh = holder.nameChildren["Anatomy_Shorts_Surface"]
    mesh.name = "Anatomy_ShortsPatch_Surface"
    for spec in (holder, mesh):
        for prop in list(spec.properties):
            if prop.name.startswith("userProperties:") or prop.name in ("primvars:CLOTH_Contact", "primvars:st:indices"):
                spec.RemoveProperty(prop)
    values = {
        "points": Vt.Vec3fArray.FromNumpy(points),
        "faceVertexCounts": Vt.IntArray([3] * len(triangles)),
        "faceVertexIndices": Vt.IntArray.FromNumpy(triangles.astype(np.int32).ravel()),
        "normals": Vt.Vec3fArray.FromNumpy(normals),
        "extent": Vt.Vec3fArray([Gf.Vec3f(*map(float, points.min(0))), Gf.Vec3f(*map(float, points.max(0)))]),
        "primvars:st": Vt.Vec2fArray([Gf.Vec2f(*map(float, data["uv"]))] * n),
        "primvars:skel:jointIndices": Vt.IntArray([joints.index("pelvis"), 0, 0, 0] * n),
        "primvars:skel:jointWeights": Vt.FloatArray([1.0, 0.0, 0.0, 0.0] * n),
    }
    for name, value in values.items():
        attr = mesh.attributes[name]
        attr.default = value
        if name.startswith("primvars:skel:joint"):
            attr.SetInfo("elementSize", 4)
    mesh.attributes["primvars:st"].SetInfo("interpolation", "vertex")
    tmp = path + ".patch.tmp.usdc"    # compact save, as in rebase_shorts.py
    layer.Export(tmp)
    os.replace(tmp, path)
    return f"patch added ({n} points)"


if __name__ == "__main__":
    for p in sys.argv[1:]:
        print(f"{os.path.basename(p):52s} {add(p)}")

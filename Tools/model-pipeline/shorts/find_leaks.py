# Muscle that shows through the shorts (2026-12-22), measured on a finished app model as the app plays it: its own
# file on the shared body, linear blend skinning, the trainer's camera and a few others.
# At every sampled frame a grid of rays looks at the hips. An island of muscle with cloth all round it is a leak;
# muscle that reaches a hem or the waistband is not. One ray stands for 6.8 mm2 at the hips, so islands of one or
# two rays are noise.
#   Blender -b --factory-startup --python find_leaks.py -- out.json [step=4] [views=0,-0.8,0.8,3.14] <Group/Model>=yaw,zoom,x,y,z ...
# yaw, zoom and offset are the lift's ModelFraming ("trainer camera"); `views` are more yaws, 0 = the lifter's front.
# Takes about 25 s a model at step 4 with six views. MODELS=<folder>/ measures copies instead of the app's files.
# add_lining.py closes what this finds; it left nothing over 7 mm2 on the 15 lifts of JOBS "new-1222".
import json, os, sys, time
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "../../.."))
SHARED = REPO + "/GymWorkout/Resources/Models/Shared"
os.environ.setdefault("PXR_AR_DEFAULT_SEARCH_PATH", SHARED)
sys.path[:0] = [HERE, os.path.dirname(HERE)]
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pxr import Usd, UsdGeom, UsdShade, UsdSkel
from framer import CENTER, D, LONGEST
from slib import lbs, triangulate

MODELS = os.environ.get("MODELS", REPO + "/GymWorkout/Resources/Models/")
RAY = 0.0026          # metres between rays at the hips
HALF = 0.25           # half the width of the window
CLOTH, MUSCLE, OTHER = 1, 2, 3


def paint(prim):
    """bright (primary), dim (secondary) or plain, as tiers.py reads it"""
    material = UsdShade.MaterialBindingAPI(prim).ComputeBoundMaterial()[0]
    shader = material.GetPrim().GetChild("Principled_BSDF") if material else None
    if not shader:
        return "plain"
    colour, glow = (shader.GetAttribute(f"inputs:{k}Color") for k in ("diffuse", "emissive"))
    colour, glow = colour.Get() if colour else None, glow.Get() if glow else None
    if colour is None:
        return "plain"
    red = 0 if abs(colour[0] - colour[1]) < 0.05 and abs(colour[1] - colour[2]) < 0.05 else colour[0]
    if glow is not None and glow[0] > 0.01 and glow[0] > 2 * glow[2]:
        red = max(red, min(1, glow[0] / 0.153))
    return "bright" if red >= 0.6 else "dim" if red >= 0.2 else "plain"


def load(stage):
    """The anatomy rig's skeleton and skinned meshes (some lifts carry a second skeleton for a rope or a chain)."""
    skeleton = next(p for p in stage.Traverse()
                    if p.IsA(UsdSkel.Skeleton) and "Anatomy_MasterRig" in p.GetPath().pathString)
    root = skeleton
    while not root.IsA(UsdSkel.Root):
        root = root.GetParent()
    meshes = []
    for prim in Usd.PrimRange(root):
        skin = UsdSkel.BindingAPI(prim)
        if not prim.IsA(UsdGeom.Mesh) or not skin.GetJointIndicesPrimvar().HasValue():
            continue
        mesh, name = UsdGeom.Mesh(prim), prim.GetName()
        size = skin.GetJointIndicesPrimvar().GetElementSize()
        bind = skin.GetGeomBindTransformAttr().Get()
        bind = np.array(bind, float) if bind is not None else np.eye(4)
        kind = CLOTH if name.startswith("Anatomy_Shorts") else \
            OTHER if any(k in name for k in ("Shoes", "Head", "Hand")) else MUSCLE
        meshes.append(dict(
            name=name.replace("_Mesh", ""), kind=kind, paint=paint(prim),
            points=np.array(mesh.GetPointsAttr().Get(), float) @ bind[:3, :3] + bind[3, :3],
            joints=np.array(skin.GetJointIndicesPrimvar().Get(), int).reshape(-1, size),
            weights=np.array(skin.GetJointWeightsPrimvar().Get(), float).reshape(-1, size),
            tris=triangulate(np.array(mesh.GetFaceVertexCountsAttr().Get()),
                             np.array(mesh.GetFaceVertexIndicesAttr().Get()))[0]))
    return skeleton, UsdSkel.Cache().GetSkelQuery(UsdSkel.Skeleton(skeleton)), meshes


def islands(kinds):
    """Groups of muscle rays (8 neighbours) with nothing but cloth round them."""
    n, seen, found = len(kinds), np.zeros_like(kinds, bool), []
    for start in zip(*np.nonzero(kinds == MUSCLE)):
        if seen[start]:
            continue
        seen[start] = True
        stack, group, edge = [start], [], set()
        while stack:
            y, x = stack.pop()
            group.append((y, x))
            for yy in range(y - 1, y + 2):
                for xx in range(x - 1, x + 2):
                    if not (0 <= yy < n and 0 <= xx < n):
                        edge.add(-1)
                    elif kinds[yy, xx] != MUSCLE:
                        edge.add(int(kinds[yy, xx]))
                    elif not seen[yy, xx]:
                        seen[yy, xx] = True
                        stack.append((yy, xx))
        if edge == {CLOTH}:
            found.append(group)
    return found


def look(tree, owner, meshes, hips, yaw, camera):
    """What each ray of the window meets, from a camera at `yaw` round the lifter."""
    _, zoom, *offset = camera
    scale, c, s = zoom / LONGEST, np.cos(yaw), np.sin(yaw)
    eye = (np.array(((c, 0, -s), (0, 1, 0), (s, 0, c))) @ (0, 0, D) - offset) / scale + CENTER
    ahead = hips - eye
    right = np.cross(ahead, (0, 1, 0))
    right /= np.linalg.norm(right)
    up = np.cross(right, ahead / np.linalg.norm(ahead))
    steps = np.arange(-HALF, HALF, RAY)
    kinds, whose = np.zeros((len(steps),) * 2, np.int8), np.full((len(steps),) * 2, -1)
    for row, v in enumerate(steps[::-1]):
        for col, u in enumerate(steps):
            hit = tree.ray_cast(Vector(eye), Vector(ahead + u * right + v * up))[2]
            if hit is not None:
                whose[row, col] = owner[hit]
                kinds[row, col] = meshes[owner[hit]]["kind"]
    return kinds, whose


def measure(name, camera, step, views):
    stage = Usd.Stage.Open(f"{MODELS}{name}.usdc")
    skeleton, query, meshes = load(stage)
    pelvis = [str(j).split("/")[-1] for j in query.GetJointOrder()].index("pelvis")
    leaks = []
    for frame in range(1, 193 if "OverBarbell" in name else 97, step):     # one rep is 96 frames, that lift 192
        cache = UsdGeom.XformCache(frame)
        skin = np.array(query.ComputeSkinningTransforms(frame), float).reshape(-1, 4, 4)
        world = np.array(cache.GetLocalToWorldTransform(skeleton), float)
        hips = np.array(query.ComputeJointWorldTransforms(cache), float).reshape(-1, 4, 4)[pelvis][3, :3]
        points, tris, owner, base = [], [], [], 0
        for i, m in enumerate(meshes):
            p = lbs(m["points"], m["joints"], m["weights"], skin) @ world[:3, :3] + world[3, :3]
            near = m["tris"][(np.linalg.norm(p - hips, axis=1) < 0.62)[m["tris"]].any(1)]
            if len(near):
                points.append(p)
                tris.append(near + base)
                owner.append(np.full(len(near), i))
                base += len(p)
        used, index = np.unique(np.vstack(tris), return_inverse=True)
        tree = BVHTree.FromPolygons(np.vstack(points)[used].tolist(), index.reshape(-1, 3).tolist())
        owner = np.concatenate(owner)
        for label, yaw in [("trainer", camera[0])] + [(v, v) for v in views]:
            kinds, whose = look(tree, owner, meshes, hips, yaw, camera)
            for group in islands(kinds):
                ids = [whose[p] for p in group]
                m = meshes[max(set(ids), key=ids.count)]
                leaks.append(dict(frame=frame, view=label, mm2=round(len(group) * (RAY * 1000) ** 2, 1),
                                  muscle=m["name"], paint=m["paint"]))
    return leaks


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    options = dict(a.split("=") for a in args[1:] if "/" not in a)
    views = [float(v) for v in options.get("views", "0,-0.8,0.8,3.14").split(",") if v]
    result = {}
    for name, camera in (a.split("=") for a in args[1:] if "/" in a):
        t = time.time()
        result[name] = measure(name, [float(v) for v in camera.split(",")], int(options.get("step", 4)), views)
        for title, own in (("trainer camera", True), ("other views", False)):
            some = sorted((k for k in result[name] if (k["view"] == "trainer") == own), key=lambda k: -k["mm2"])
            worst = "; ".join(f"{k['mm2']:.0f} mm2 {k['paint']} {k['muscle']} frame {k['frame']} view {k['view']}"
                              for k in some[:3])
            print(f"LEAKS {name:46s} {title:14s} {len(some):3d} islands  {worst}", flush=True)
        print(f"LEAKS {name:46s} {time.time() - t:.0f} s", flush=True)
    json.dump(result, open(args[0], "w"), indent=1)

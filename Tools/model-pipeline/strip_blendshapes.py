# Strips UsdSkel blend shapes from a layer, in place (2026-11-28, stretch
# prototype). The female anatomy body carries 1,108 BlendShape prims (~33 MB of
# the 63.7 MB shared stretch body) that RealityKit never plays: it skins the
# meshes but ignores skel:blendShapes and the animation's blendShapeWeights
# (same finding as the arm flex helpers, 11-04). Removes, at the Sdf level:
#   - every prim spec of type BlendShape,
#   - skel:blendShapes / skel:blendShapeTargets on every prim,
#   - blendShapes / blendShapeWeights on every SkelAnimation.
# Works on a full converted model, a shared body or a slim layer; idempotent.
# Run it on the body AND on every model slimmed against it (or on the full
# model before share_body.py), so no layer names shapes the body lacks.
#   python3 strip_blendshapes.py <a.usdc> [<b.usdc> ...]
import os, sys
from pxr import Sdf

PROPS = {"skel:blendShapes", "skel:blendShapeTargets"}
ANIM_PROPS = {"blendShapes", "blendShapeWeights"}


def strip(spec, counts):
    for child in list(spec.nameChildren):
        if child.typeName == "BlendShape":
            del spec.nameChildren[child.name]
            counts[0] += 1
        else:
            strip(child, counts)
    names = PROPS | (ANIM_PROPS if spec.typeName == "SkelAnimation" else set())
    for prop in list(spec.properties):
        if prop.name in names:
            spec.RemoveProperty(prop)
            counts[1] += 1


for path in sys.argv[1:]:
    layer = Sdf.Layer.FindOrOpen(path)
    if layer is None:
        raise SystemExit(f"cannot open {path}")
    counts = [0, 0]
    strip(layer.pseudoRoot, counts)
    if counts != [0, 0]:
        # Export to a fresh file: saving a crate file in place can keep the
        # removed data's space.
        tmp = path[:-5] + ".strip.tmp.usdc"
        layer.Export(tmp)
        os.replace(tmp, path)
    print(f"{path}: {counts[0]} blend shapes, {counts[1]} properties removed")

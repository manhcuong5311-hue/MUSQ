# Capped highlight diffuse (2026-12-01). On a few exports (084 Seated Calf Raise's calves, see the README's
# FF_Highlight note) Blender writes a highlight group's diffuse capped at 0.15 and carries the level in the
# emissive only. RealityKit draws that as a dark red: in the app the calves did not read as highlighted, and
# a re-export from Blender writes the same 0.15. This raises the diffuse of each FF_Highlight_* material to
# its emissive / 0.153 (the level tiers.py and ShortsGluteZone.swift already read), which is the 1.0 / 0.065 /
# 0.01 the other bright groups carry. Only a diffuse below that level changes; unlit groups have no emissive.
# Run after convert_all.py (before or after the slim: the materials stay in the model). Edits in place.
#   lift_capped_diffuse.py <model.usdc> ...
import os, sys
from pxr import Gf, Sdf

BRIGHT_EMISSIVE = 0.153


def lift(path):
    layer = Sdf.Layer.FindOrOpen(path)
    changed = []
    def walk(spec):
        for child in spec.nameChildren:
            if child.name.startswith("FF_Highlight_"):
                for shader in child.nameChildren:
                    d = shader.attributes.get("inputs:diffuseColor")
                    e = shader.attributes.get("inputs:emissiveColor")
                    # one_side_tiers.py blocks the resting side's emissive (a ValueBlock): nothing to lift there.
                    if d is None or e is None or not isinstance(d.default, Gf.Vec3f) or not isinstance(e.default, Gf.Vec3f):
                        continue
                    want = Gf.Vec3f(*(min(1.0, c / BRIGHT_EMISSIVE) for c in e.default))
                    if max(want) > max(d.default) + 0.01:
                        changed.append(f"{child.name} {tuple(round(c, 3) for c in d.default)} -> {tuple(round(c, 3) for c in want)}")
                        d.default = want
            walk(child)
    walk(layer.pseudoRoot)
    if changed:
        tmp = path + ".lift.tmp.usdc"    # compact save: an in-place save keeps the old values as dead data
        layer.Export(tmp)
        os.replace(tmp, path)
    return changed


if __name__ == "__main__":
    for p in sys.argv[1:]:
        res = lift(p)
        print(f"{os.path.basename(p):34s} {len(res)} lifted")
        for line in res:
            print("   ", line)

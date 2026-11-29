# Lights both sides of the named highlight groups (2026-11-28, stretches): the
# alternating warm-up drills (Marching in Place, Reverse Lunge with Overhead
# Reach) work each side in turn, but the export carries one moment's sides,
# so one_side_tiers.py leaves the other leg unlit. Copies the lit side's
# diffuse and emissive onto the other side. Idempotent; works on slim models.
#   both_sides_lit.py <model.usdc> <Group> [<Group> ...]
import os, sys
os.environ.setdefault("PXR_AR_DEFAULT_SEARCH_PATH", "/Users/sammanhcuong/Developer/GymWorkout/GymWorkout/Resources/Models/Shared")
from pxr import Usd, Sdf
path, groups = sys.argv[1], sys.argv[2:]
st = Usd.Stage.Open(path)
def shader(name):
    for p in st.Traverse():
        if p.GetTypeName() == "Material" and p.GetName() == name: return p.GetChild("Principled_BSDF")
def glow(sh):
    a = sh.GetAttribute("inputs:emissiveColor")
    return max(a.Get()) if a and a.Get() is not None else 0.0
done = []
for g in groups:
    l, r = shader(f"FF_Highlight_{g}_L"), shader(f"FF_Highlight_{g}_R")
    src, dst = (l, r) if glow(l) >= glow(r) else (r, l)
    assert glow(src) > 0, (g, "neither side glows")
    dst.GetAttribute("inputs:diffuseColor").Set(src.GetAttribute("inputs:diffuseColor").Get())
    e = src.GetAttribute("inputs:emissiveColor")
    de = dst.GetAttribute("inputs:emissiveColor") or dst.CreateAttribute("inputs:emissiveColor", Sdf.ValueTypeNames.Color3f)
    de.Set(e.Get())
    done.append(f"{g} {src.GetPrim().GetParent().GetName()[-1]}->{dst.GetPrim().GetParent().GetName()[-1]}")
st.Save()
print(os.path.basename(path), "both sides:", ", ".join(done))

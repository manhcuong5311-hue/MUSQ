# Library tiles for the stretches (2026-11-28): per stretch, the clip time
# whose pose is furthest from frame 1 (posetime.py's measure: the hold, or a
# drill's widest moment), then a square framing fitted to that one pose
# (framer_still.py with the female rig's bind-pose box), at the stretch's own
# yaw from StretchCatalog.swift. Writes stretch_tiles.json and a shoot script.
#   stretch_tiles.py > /tmp/shoot_tiles.sh
import os, re, json, sys
os.environ.setdefault("PXR_AR_DEFAULT_SEARCH_PATH", "/Users/sammanhcuong/Developer/GymWorkout/GymWorkout/Resources/Models/Shared")
from pxr import Usd, UsdSkel, UsdGeom, Gf
import framer_still as fs
fs.LONGEST = 1.89065
fs.CENTER = Gf.Vec3d(0.00003, 0.94576, 0.11019)
M = "/Users/sammanhcuong/Developer/GymWorkout/GymWorkout/Resources/Models/Stretch/"
SRC = open("/Users/sammanhcuong/Developer/GymWorkout/GymWorkout/Models/StretchCatalog.swift").read()
rows = []
for m in re.finditer(r'Stretch\("([a-z0-9-]+)".*?resource: "(\w+)",\s*framing: ModelFraming\(yaw: ([-\d.]+)', SRC, re.S):
    rows.append(m.groups())
rows.append(("standing-quad-stretch", "StandingQuadStretch", "1.3"))
ONLY = sys.argv[1:]
out = {}
for sid, res, yaw in rows:
    if ONLY and sid not in ONLY: continue
    st = Usd.Stage.Open(M + res + ".usdc")
    t0, t1, fps = st.GetStartTimeCode(), st.GetEndTimeCode(), st.GetTimeCodesPerSecond()
    sk = next(p for p in sorted(st.Traverse(), key=lambda q: "Anatomy_MasterRig" not in q.GetPath().pathString) if p.GetTypeName() == "Skeleton")
    q = UsdSkel.Cache().GetSkelQuery(UsdSkel.Skeleton(sk))
    names = [str(j).split("/")[-1] for j in q.GetJointOrder()]
    js = [names.index(j) for j in ("hand_L","hand_R","foot_L","foot_R","head","pelvis","patella_L","patella_R","forearm_L","forearm_R")]
    def pose(t):
        w = q.ComputeJointWorldTransforms(UsdGeom.XformCache(t)); return [w[i].ExtractTranslation() for i in js]
    base = pose(t0); best = (0, t0); t = t0
    while t <= t1:
        d = sum((a - b).GetLength() for a, b in zip(pose(t), base))
        if d > best[0] + 1e-6: best = (d, t)
        t += 4
    still = round((best[1] - t0) / fps, 2)
    body, equip = fs.gather(M + res + ".usdc", still)
    z, off = fs.solve(body, float(yaw), 1.0, 0.86, 0.86, 0.86)
    out[sid] = dict(res=res, still=still, yaw=float(yaw), zoom=round(z, 3), off=[round(v, 3) for v in off])
    print(f"# {sid:28s} still {still:5.2f}s yaw {float(yaw):5.2f} zoom {z:.3f}", file=sys.stderr, flush=True)
json.dump(out, open("stretch_tiles.json", "w"), indent=1)
print("#!/bin/zsh\nU=70FBC593-A9B8-4350-96A8-B23BB0B44A57; D=${D:-$PWD/out_stretch}; mkdir -p $D")
for sid, t in out.items():
    fr = ",".join(str(v) for v in [t["yaw"], t["zoom"], *t["off"]])
    print(f'SIMCTL_CHILD_HARNESS_STRETCH_PHOTO="{sid}" SIMCTL_CHILD_HARNESS_FRAMING="{fr}" SIMCTL_CHILD_HARNESS_STILL="{t["still"]}" '
          f'xcrun simctl launch --terminate-running-process $U com.SamCorp.GymWorkout >/dev/null; sleep 12; '
          f'xcrun simctl io $U screenshot --type=png "$D/lib-stretch-{sid}.png" >/dev/null 2>&1; '
          f'sips -c 1140 1140 "$D/lib-stretch-{sid}.png" >/dev/null; sips -Z 400 "$D/lib-stretch-{sid}.png" >/dev/null')

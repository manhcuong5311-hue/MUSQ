# Framing for the female stretch models (2026-11-28): framer.py's offline
# replica of USDZViewport, with the female rig's bind-pose box (every stretch
# model shares it: the union of the rig's meshes, 1.89065 tall, centre
# (0.00003, 0.94576, 0.11019)) in place of the male one. For each model and
# yaw, the largest zoom (and shift) that fits the body's joints across the
# whole clip inside the stretch player's viewport (aspect ~0.78).
#   stretch_frame.py measure <Resource> yaw zoom ox oy oz [aspect]
#   stretch_frame.py solve <Resource> yaw [aspect] [mx my_top my_bot]
import sys, math
import numpy as np
import framer
from pxr import Gf
framer.LONGEST = 1.89065
framer.CENTER = Gf.Vec3d(0.00003, 0.94576, 0.11019)
M = "/Users/sammanhcuong/Developer/GymWorkout/GymWorkout/Resources/Models/Stretch/"
cmd, res = sys.argv[1], sys.argv[2]
body, equip = framer.gather(M + res + ".usdc", nt=24)
if cmd == "measure":
    yaw, zoom, ox, oy, oz = map(float, sys.argv[3:8])
    aspect = float(sys.argv[8]) if len(sys.argv) > 8 else 0.78
    print(res, "body", ["%.2f" % v for v in framer.project(body, yaw, zoom, (ox, oy, oz), aspect)])
    for k, v in equip.items():
        print("   equip", k, ["%.2f" % x for x in framer.project(v, yaw, zoom, (ox, oy, oz), aspect)])
else:
    yaw = float(sys.argv[3]); aspect = float(sys.argv[4]) if len(sys.argv) > 4 else 0.78
    mx, mt, mb = map(float, sys.argv[5:8]) if len(sys.argv) > 7 else (0.90, 0.84, 0.84)
    z, off = framer.solve(body, yaw, aspect, mx, mt, mb)
    ext = framer.project(body, yaw, z, off, aspect)
    # A lying or seated pose fits by its width and would float mid-picture:
    # it is lowered onto the ground, its lowest point where a standing
    # figure's feet go (-mb).
    if ext[2] > -mb + 0.02:
        lo, hi = -2.0, 0.0
        for _ in range(40):
            d = (lo + hi) / 2
            o = (off[0], off[1] + d, off[2])
            if framer.project(body, yaw, z, o, aspect)[2] < -mb: lo = d
            else: hi = d
        off = Gf.Vec3d(off[0], off[1] + hi, off[2])
        ext = framer.project(body, yaw, z, off, aspect)
    print(f"{res} yaw {yaw:.2f} zoom {z:.3f} offset [{off[0]:.3f}, {off[1]:.3f}, {off[2]:.3f}] body {['%.2f' % v for v in ext]}")

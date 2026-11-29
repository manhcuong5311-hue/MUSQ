# Switches off every top-level CAM_* group (cameras + their LBL_* name plates)
# in converted stretch models, in place (2026-11-28; convert_all.py does the
# same for "Stretch/" jobs from now on). Idempotent; works on slim models.
#   stretch_cams_off.py <model.usdc> ...
import os, sys
os.environ.setdefault("PXR_AR_DEFAULT_SEARCH_PATH", "/Users/sammanhcuong/Developer/GymWorkout/GymWorkout/Resources/Models/Shared")
from pxr import Usd
for path in sys.argv[1:]:
    st = Usd.Stage.Open(path)
    off = [c for c in st.GetPrimAtPath("/root").GetChildren() if c.GetName().startswith("CAM_") and c.IsActive()]
    for c in off: c.SetActive(False)
    if off: st.Save()
    print(os.path.basename(path), "off:", [c.GetName() for c in off])

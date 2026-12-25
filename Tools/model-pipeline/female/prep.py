# What a converted female stretch model needs before it is padded and slimmed (2026-12-23), in place:
#   prep.py <full model.usdc> ...
# - joints: only those of keep_joints.json stay (the ones that carry a point or that the app follows); the rest are the
#   .blend's helpers, and a rig that heavy costs the phone time in every frame;
# - the 22 "B4_RestGapClose" shapes, fully on in every export, become part of the figure (RealityKit draws no shapes);
# - the shorts and their liner get their own clean texture layout (shorts_layout.npz: in the owner's layout the left and
#   the right side share the same cloth, so no picture could light one glute alone), rough cloth, and the picture for
#   what the stretch lights: plain, Glutes, GlutesR, GlutesDim, GlutesDimR or GlutesDimL (shorts_bake.py made them);
# - empties and attributes that draw nothing go.
# The two drills that work the legs in turn light both glutes (BOTH), like both_sides_lit.py does for their muscles.
import json, os, sys
import numpy as np
from pxr import Sdf, Usd, UsdGeom, UsdSkel, Vt

HERE = os.path.dirname(os.path.abspath(__file__))
LAYOUT = np.load(HERE + '/shorts_layout.npz')
KEEP = json.load(open(HERE + '/keep_joints.json'))
SHORTS = '/root/_materials/tripo_8c3977aa_52c5_45f4_8f49_4d35b8079c1e'
BRA = '/root/_materials/c56eb78a_ef71_48b3_9693_b95cfcfa65c6'
BOTH = ('MarchingInPlace', 'ReverseLungeReach')


def level(st, group, side):
    """How a highlight group is painted: 2 worked, 1 helping, 0 at rest."""
    e = st.GetPrimAtPath(f'/root/_materials/FF_Highlight_{group}_{side}/Principled_BSDF').GetAttribute('inputs:emissiveColor')
    e = e.Get() if e else None
    return 0 if e is None or max(e) <= 0 else (2 if max(e) > .1 else 1)


def fewer_joints(st, skel, anim):
    s, a = UsdSkel.Skeleton(skel), UsdSkel.Animation(anim)
    joints = [str(x) for x in s.GetJointsAttr().Get()]
    assert [str(x) for x in a.GetJointsAttr().Get()] == joints
    if len(joints) == len(KEEP):
        return
    keep = [joints.index(k) for k in KEEP]
    new = np.full(len(joints), -1)
    new[keep] = np.arange(len(keep))
    for at in (s.GetBindTransformsAttr(), s.GetRestTransformsAttr()):
        v = at.Get()
        at.Set(Vt.Matrix4dArray([v[i] for i in keep]))
    s.GetJointsAttr().Set(Vt.TokenArray(KEEP))
    a.GetJointsAttr().Set(Vt.TokenArray(KEEP))
    if skel.GetAttribute('primvars:blender:bone_lengths'):
        skel.RemoveProperty('primvars:blender:bone_lengths')
    for at, kind in ((a.GetTranslationsAttr(), Vt.Vec3fArray), (a.GetRotationsAttr(), Vt.QuatfArray), (a.GetScalesAttr(), Vt.Vec3hArray)):
        times = at.GetTimeSamples()
        for t in times:
            v = at.Get(t)
            at.Set(kind([v[i] for i in keep]), t)
        if not times:
            v = at.Get()
            at.Set(kind([v[i] for i in keep]))
    for p in st.Traverse():
        if not p.IsA(UsdGeom.Mesh):
            continue
        b = UsdSkel.BindingAPI(p)
        ip, wp = b.GetJointIndicesPrimvar(), b.GetJointWeightsPrimvar()
        if ip and ip.HasValue():
            w, n = np.array(wp.Get()), new[np.array(ip.Get())]
            assert not ((n < 0) & (w > 1e-7)).any(), ('a dropped joint carries a point', p.GetPath())
            ip.GetAttr().Set(Vt.IntArray.FromNumpy(np.where(n < 0, 0, n).astype(np.int32)))
            wp.GetAttr().Set(Vt.FloatArray.FromNumpy(np.where(n < 0, 0, w).astype(np.float32)))
    return f'joints {len(joints)}->{len(KEEP)}'


def bake_fixed_shapes(st, anim):
    a = UsdSkel.Animation(anim)
    shapes = a.GetBlendShapesAttr().Get()
    if not shapes:
        return
    at = a.GetBlendShapeWeightsAttr()
    w = np.array([at.Get(t) for t in at.GetTimeSamples() or [Usd.TimeCode.Default()]], float)
    on = {str(n) for n, lo, hi in zip(shapes, w.min(0), w.max(0)) if lo > .9999 and hi < 1.0001}
    assert len(on) == 22 and all(x.startswith('B4_RestGapClose') for x in on), sorted(on)[:5]
    baked = 0
    for p in st.Traverse():
        if not p.IsA(UsdGeom.Mesh):
            continue
        b = UsdSkel.BindingAPI(p)
        for name, target in zip(b.GetBlendShapesAttr().Get() or [], b.GetBlendShapeTargetsRel().GetTargets()):
            if str(name) not in on:
                continue
            s = UsdSkel.BlendShape(st.GetPrimAtPath(target))
            o, at = np.array(s.GetOffsetsAttr().Get(), np.float32), s.GetPointIndicesAttr().Get()
            pts = np.array(UsdGeom.Mesh(p).GetPointsAttr().Get(), np.float32)
            if at:
                np.add.at(pts, np.array(at), o)
            else:
                pts += o
            UsdGeom.Mesh(p).GetPointsAttr().Set(Vt.Vec3fArray.FromNumpy(pts))
            baked += 1
    return f'fixed shapes baked {baked}'


def dress(st, both):
    for name in ('MUSQ_Shorts', 'MUSQ_Shorts_Liner'):
        p = next(c for c in st.GetPrimAtPath('/root/Anatomy_MasterRig/' + name).GetChildren() if c.IsA(UsdGeom.Mesh))
        assert (np.array(UsdGeom.Mesh(p).GetFaceVertexIndicesAttr().Get()) == LAYOUT[name + '_lv']).all(), 'another garment mesh: unwrap again'
        st_ = UsdGeom.PrimvarsAPI(p).GetPrimvar('st')
        now, clean = np.array(st_.ComputeFlattened(1), np.float32), LAYOUT[name + '_new']
        if np.abs(now - clean).max() > 1e-6:
            assert np.abs(now - LAYOUT[name + '_old']).max() < 1e-5, 'not the layout shorts_layout.npz was made from'
            u, inverse = np.unique(np.round(clean, 7), axis=0, return_inverse=True)
            st_.GetAttr().Clear()        # the export wrote them at one time code: a plain Set would leave those in charge
            st_.GetIndicesAttr().Clear()
            st_.Set(Vt.Vec2fArray.FromNumpy(u.astype(np.float32)))
            st_.SetIndices(Vt.IntArray.FromNumpy(inverse.ravel().astype(np.int32)))
    for m in (SHORTS, BRA):
        q = st.GetPrimAtPath(m + '/Principled_BSDF')
        q.GetAttribute('inputs:roughness').Set(.9)
        q.GetAttribute('inputs:specular').Set(.2)
    left, right = level(st, 'Glutes', 'L'), level(st, 'Glutes', 'R')
    if both:
        left = right = max(left, right)
    key = {(0, 0): '', (2, 2): 'Glutes', (0, 2): 'GlutesR', (1, 1): 'GlutesDim', (0, 1): 'GlutesDimR', (1, 0): 'GlutesDimL'}[(left, right)]
    st.GetPrimAtPath(SHORTS + '/Image_Texture').GetAttribute('inputs:file').Set(Sdf.AssetPath(f'FemaleStretchShorts{key}_basecolor.jpg'))
    return 'shorts ' + (key or 'plain')


def tidy(st):
    for c in list(st.GetPrimAtPath('/root').GetChildren()):
        if c.GetName().startswith(('REVIEW_Direct', 'VIDEO_', 'DARK_FollowPelvis')):
            assert not any(x.IsA(UsdGeom.Mesh) for x in Usd.PrimRange(c)), c.GetPath()
            st.RemovePrim(c.GetPath())
    for p in st.Traverse():
        if '/Anatomy_MasterRig' in p.GetPath().pathString:
            for a in list(p.GetAuthoredProperties()):
                if a.GetName().startswith(('primvars:E_', 'primvars:ST_Glute', 'primvars:orig', 'userProperties:')):
                    p.RemoveProperty(a.GetName())


def prep(path):
    st = Usd.Stage.Open(path)
    skel = next(p for p in st.Traverse() if p.IsA(UsdSkel.Skeleton))
    anim = next(p for p in st.Traverse() if p.IsA(UsdSkel.Animation))
    name = os.path.basename(path)
    said = [fewer_joints(st, skel, anim), bake_fixed_shapes(st, anim), dress(st, name.split('.')[0] in BOTH)]
    tidy(st)
    tmp = path + '.prep.tmp.usdc'
    st.GetRootLayer().Export(tmp)
    os.replace(tmp, path)
    print(name, '; '.join(x for x in said if x), f'{os.path.getsize(path) / 1e6:.1f} MB')


for f in sys.argv[1:]:
    prep(f)

# The clean texture layout of the female shorts and liner (2026-12-23), run inside a stretch's .blend, nothing saved there:
#   blender -b "<stretch>.blend" --python shorts_unwrap.py       -> shorts_layout.npz beside this file
# Keeps for every corner the owner's layout (old), the new one, its point, and per point the left and right glute masks.
import bpy, numpy as np, math, os
A=os.path.dirname(os.path.abspath(__file__))+'/'
new=[]; out={}
for nm in ('MUSQ_Shorts','MUSQ_Shorts_Liner'):
    o=bpy.data.objects[nm]; me=o.data.copy(); me.name='LAY_'+nm; c=bpy.data.objects.new('LAY_'+nm,me); bpy.context.scene.collection.objects.link(c); new.append(c)
    n=len(me.loops); u=np.empty(n*2,np.float32); me.uv_layers[0].data.foreach_get('uv',u); lv=np.empty(n,np.int32); me.loops.foreach_get('vertex_index',lv); pt=np.empty(len(me.polygons),np.int32); me.polygons.foreach_get('loop_total',pt)
    out[nm+'_old']=u.reshape(-1,2); out[nm+'_lv']=lv; out[nm+'_pt']=pt
    for a in ('ST_GluteMask_L','ST_GluteMask_R'):
        if a in me.attributes: b=np.empty(len(me.vertices),np.float32); me.attributes[a].data.foreach_get('value',b); out[nm+'_'+a[-1]]=b
    co=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',co); out[nm+'_co']=co.reshape(-1,3)
    print('LAY',nm,len(me.vertices),len(me.polygons),n,[a.name for a in me.attributes if 'Glute' in a.name],'area m2',round(sum(p.area for p in me.polygons),4))
for o in bpy.context.view_layer.objects: o.select_set(False)
for c in new: c.hide_set(False); c.select_set(True)
bpy.context.view_layer.objects.active=new[0]
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(72),margin_method='FRACTION',island_margin=0.006,area_weight=0.2,correct_aspect=False,scale_to_bounds=False)
bpy.ops.object.mode_set(mode='OBJECT')
for nm,c in zip(('MUSQ_Shorts','MUSQ_Shorts_Liner'),new):
    me=c.data; n=len(me.loops); u=np.empty(n*2,np.float32); me.uv_layers[0].data.foreach_get('uv',u); u=u.reshape(-1,2); out[nm+'_new']=u; print('LAY new',nm,u.min(0),u.max(0))
np.savez_compressed(A+'shorts_layout.npz',**out)

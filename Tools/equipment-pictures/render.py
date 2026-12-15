# The pictures of the equipment picker, rendered from the app's own models.
#   blender -b --python render.py -- <out folder> [id ...]
# pictures.json says which model shows each type and from which side (az).
# Nothing is saved back: the lifter, floor and labels are only left out of
# the picture. compose.py turns the renders into the app's images.
import bpy, sys, json, math, re, os, colorsys
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.join(HERE, '../../GymWorkout/Resources/Models')
RES = 1024
args = sys.argv[sys.argv.index('--') + 1:]
out, only = args[0], set(args[1:])
jobs = [j for j in json.load(open(os.path.join(HERE, 'pictures.json'))) if not only or j['id'] in only]
os.makedirs(out, exist_ok=True)


def shader(material):
    nodes = material.node_tree.nodes if material.use_nodes else []
    return next((n for n in nodes if n.type == 'BSDF_PRINCIPLED'), None)


def names(o):
    n = [o.name] + [m.name for m in getattr(o.data, 'materials', []) if m]
    p = o.parent
    while p:
        n.append(p.name)
        p = p.parent
    return n


def matches(pattern, words):
    return any(re.search(pattern, w, re.I) for w in words)


for J in jobs:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    bpy.ops.wm.usd_import(filepath=os.path.join(MODELS, J['file']))
    bpy.context.view_layer.update()

    # Only the machine stays. "keep" / "del": parts by name.
    drop = []
    for o in list(sc.objects):
        if o.type == 'EMPTY':
            continue
        if o.type != 'MESH':
            drop.append(o)
            continue
        own = [o.name] + [m.name for m in o.data.materials if m]
        if (matches('floor|label|decal|font|logo', own)
                or (J.get('del') and matches(J['del'], names(o)))
                or (J.get('keep') and not matches(J['keep'], names(o)))
                or any(m.type == 'ARMATURE' for m in o.modifiers)):
            drop.append(o)
    for o in drop:
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.context.view_layer.update()
    left = [o for o in sc.objects if o.type == 'MESH']

    # One picture serves the light and the dark card: near-black greys are
    # lifted, near-white ones capped ("cap"), real colours kept. "colors"
    # paints a material, to tell two balls apart.
    for m in {m.name: m for o in left for m in o.data.materials if m}.values():
        b = shader(m)
        if not b:
            continue
        color = b.inputs['Base Color']
        c = list(color.default_value)[:3]
        _, s, v = colorsys.rgb_to_hsv(*c)
        if s < 0.55 and v < 0.035:
            k = min(0.035 / max(v, 0.02), 4)
            color.default_value = (*[min(0.8, x * k) for x in c], 1)
        if J.get('cap') and s < 0.35 and v > J['cap']:
            color.default_value = (*[x * J['cap'] / v for x in c], 1)
        for pattern, paint in J.get('colors', []):
            if re.search(pattern, m.name, re.I):
                for link in list(color.links):
                    m.node_tree.links.remove(link)
                color.default_value = (*paint, 1)
                b.inputs['Metallic'].default_value = 0
                b.inputs['Roughness'].default_value = 0.55
        b.inputs['Alpha'].default_value = 1

    # "thick": ropes swell by this many metres, or they vanish at card size.
    for pattern, t in J.get('thick', []):
        for o in left:
            if matches(pattern, names(o)):
                if o.data.users > 1:
                    o.data = o.data.copy()
                scale = sum(o.matrix_world.to_scale()) / 3
                normals = [v.normal.copy() for v in o.data.vertices]
                for v, n in zip(o.data.vertices, normals):
                    v.co += n * (t / scale)
                o.data.update()

    # "band": two seams round a plain ball.
    if J.get('band'):
        o = left[0]
        centre = sum((o.matrix_world @ Vector(q) for q in o.bound_box), Vector()) / 8
        radius = max(o.dimensions) / 2
        paint = bpy.data.materials.new('band')
        paint.use_nodes = True
        shader(paint).inputs['Base Color'].default_value = (*J['band'], 1)
        shader(paint).inputs['Roughness'].default_value = 0.6
        for tilt in (68, -22):
            bpy.ops.mesh.primitive_torus_add(location=centre, major_radius=radius * 0.985,
                                             minor_radius=radius * 0.05, major_segments=96, minor_segments=16,
                                             rotation=(math.radians(tilt), 0, math.radians(30)))
            bpy.ops.object.shade_smooth()
            bpy.context.object.data.materials.append(paint)
            left.append(bpy.context.object)

    r = sc.render
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items]
    r.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in engines else 'BLENDER_EEVEE_NEXT'
    r.resolution_x = r.resolution_y = RES
    r.film_transparent = True
    r.image_settings.file_format = 'PNG'
    r.image_settings.color_mode = 'RGBA'
    sc.eevee.taa_render_samples = 32
    sc.view_settings.view_transform = 'AgX'
    sc.view_settings.look = 'AgX - Medium High Contrast'
    sc.world = bpy.data.worlds.new('World')
    sc.world.use_nodes = True
    sky = sc.world.node_tree.nodes.get('Background')
    sky.inputs[0].default_value = (0.55, 0.57, 0.62, 1)
    sky.inputs[1].default_value = 0.9

    points = [o.matrix_world @ Vector(c) for o in left for c in o.bound_box]
    low = Vector([min(p[k] for p in points) for k in range(3)])
    high = Vector([max(p[k] for p in points) for k in range(3)])
    centre, size = (low + high) / 2, max((high - low).length, 0.05)

    def aim(o):
        o.rotation_euler = (centre - o.location).to_track_quat('-Z', 'Y').to_euler()

    # Camera on a 70 mm lens, as near as the whole machine allows.
    lens = bpy.data.cameras.new('Camera')
    lens.lens, lens.sensor_width = 70, 36
    cam = bpy.data.objects.new('Camera', lens)
    sc.collection.objects.link(cam)
    sc.camera = cam
    az, el = math.radians(J['az']), math.radians(J.get('el', 18))
    view = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
    edge = math.tan(math.atan(18 / lens.lens) * 0.9)
    near, far = 0.01, size * 50
    for _ in range(40):
        d = (near + far) / 2
        cam.location = centre + view * d
        aim(cam)
        bpy.context.view_layer.update()
        inverse = cam.matrix_world.inverted()
        seen = [inverse @ p for p in points]
        if all(q.z < -1e-4 and max(abs(q.x), abs(q.y)) / -q.z <= edge for q in seen):
            far = d
        else:
            near = d
    cam.location = centre + view * far
    aim(cam)
    lens.clip_start, lens.clip_end = 0.01, far + size * 3

    # Key, fill and rim light, turned with the camera.
    for turn, rise, dist, energy, width, tint in ((-50, 45, 1.6, 260, 0.9, (1, 1, 1)),
                                                  (70, 15, 1.8, 90, 1.2, (0.85, 0.9, 1)),
                                                  (165, 40, 1.6, 320, 0.7, (1, 0.97, 0.92))):
        data = bpy.data.lights.new('Light', 'AREA')
        data.color = tint
        data.size = width * size
        data.energy = energy * (dist * size) ** 2 * 0.3
        light = bpy.data.objects.new('Light', data)
        sc.collection.objects.link(light)
        x, e = az + math.radians(turn), math.radians(rise)
        light.location = centre + Vector((math.sin(x) * math.cos(e), -math.cos(x) * math.cos(e),
                                          math.sin(e))) * dist * size
        aim(light)

    r.filepath = os.path.join(os.path.abspath(out), f"equip-{J['id']}.png")
    bpy.ops.render.render(write_still=True)

"""The game's own models in Blender: reads what tests/look.luau writes (every part: shape, size, place,
colour, material) and builds it with real materials, for pictures. Roblox is Y up; Blender is Z up."""
import bpy, bmesh, json, math, os
from mathutils import Matrix, Vector, Color, Quaternion

HERE = os.path.dirname(os.path.abspath(__file__))
JSON = os.path.join(HERE, '..', 'json')
# (x, y, z) in Roblox is (x, -z, y) here.
TURN = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))

def lin(c):
    def f(v):
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return tuple(f(v / 255) for v in c[:3])
def hexc(h):
    h = h.lstrip('#')
    return lin([int(h[i:i + 2], 16) for i in (0, 2, 4)])
def mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))

def frame(c):
    """A CFrame's twelve numbers, as a matrix here."""
    x, y, z, a, b, c_, d, e, f, g, h, i = c
    m = Matrix(((a, b, c_, x), (d, e, f, y), (g, h, i, z), (0, 0, 0, 1)))
    return TURN @ m @ TURN.inverted()

def fresh():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MESH.clear(); MAT.clear()

# Shapes -------------------------------------------------------------------------------------------------
MESH = {}
def smooth(me, angle=None):
    for p in me.polygons:
        p.use_smooth = True
    if angle is not None:
        me.set_sharp_from_angle(angle=angle)
def finish(bm, name, sharp=None):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    smooth(me, sharp)
    return me
def rounded(sx, sy, sz, r=None, seg=3):
    """A box with soft edges, sized for here (x, y, z)."""
    r = min(sx, sy, sz) * 0.16 if r is None else r
    r = min(r, min(sx, sy, sz) * 0.49)
    key = ('box', round(sx, 3), round(sy, 3), round(sz, 3), round(r, 4), seg)
    if key not in MESH:
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=bm.verts)
        if r > 0.0005:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=r, segments=seg, profile=0.5, affect='EDGES', clamp_overlap=True)
        MESH[key] = finish(bm, 'box', math.radians(50))
    return MESH[key]
def sphere(seg=48, rings=24):
    key = ('ball', seg, rings)
    if key not in MESH:
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=0.5)
        MESH[key] = finish(bm, 'ball')
    return MESH[key]
def drum(across, high, r=None, seg=64):
    """A cylinder standing along z, its edges softened."""
    r = min(across, high) * 0.08 if r is None else r
    key = ('drum', round(across, 3), round(high, 3), round(r, 4), seg)
    if key not in MESH:
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=across / 2, radius2=across / 2, depth=high)
        rim = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-6]
        if r > 0.0005:
            bmesh.ops.bevel(bm, geom=rim, offset=min(r, high * 0.45), segments=3, profile=0.5, affect='EDGES', clamp_overlap=True)
        MESH[key] = finish(bm, 'drum', math.radians(40))
    return MESH[key]
def wedge(sx, sy, sz, corner=False):
    key = ('wedge', round(sx, 3), round(sy, 3), round(sz, 3), corner)
    if key not in MESH:
        x, y, z = sx / 2, sy / 2, sz / 2
        bm = bmesh.new()
        # (Roblox's wedge: full height at its back, +Z there, which is -y here.)
        v = [bm.verts.new(p) for p in ((-x, y, -z), (x, y, -z), (-x, -y, -z), (x, -y, -z), (-x, -y, z), (x, -y, z))]
        for f in ((0, 1, 3, 2), (2, 3, 5, 4), (0, 4, 5, 1), (0, 2, 4), (1, 5, 3)):
            bm.faces.new([v[i] for i in f])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        r = min(sx, sy, sz) * 0.1
        if r > 0.004:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=r, segments=2, profile=0.5, affect='EDGES', clamp_overlap=True)
        MESH[key] = finish(bm, 'wedge', math.radians(35))
    return MESH[key]

# Materials ----------------------------------------------------------------------------------------------
MAT = {}
def shader(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    return m, m.node_tree, b
def put(b, **k):
    names = {'color': 'Base Color', 'rough': 'Roughness', 'metal': 'Metallic', 'coat': 'Coat Weight', 'coat_rough': 'Coat Roughness', 'spec': 'Specular IOR Level',
             'glow': 'Emission Color', 'power': 'Emission Strength', 'trans': 'Transmission Weight', 'alpha': 'Alpha', 'ior': 'IOR', 'sss': 'Subsurface Weight', 'sss_r': 'Subsurface Radius', 'sss_s': 'Subsurface Scale', 'sheen': 'Sheen Weight', 'sheen_rough': 'Sheen Roughness', 'sheen_tint': 'Sheen Tint'}
    for n, v in k.items():
        if n in ('color', 'glow', 'sheen_tint') and len(v) == 3:
            v = (*v, 1)
        b.inputs[names[n]].default_value = v
GOLDS = {(246, 184, 44), (255, 226, 150), (255, 240, 196), (255, 206, 92), (255, 232, 170)}
def plain(colour, kind='SmoothPlastic', fade=0.0, shine=0.0, name=None, glow=4.0):
    key = (tuple(colour), kind, round(fade, 2), round(shine, 2), glow)
    if key in MAT:
        return MAT[key]
    m, t, b = shader(name or 'part')
    c = lin(colour)
    if kind == 'Neon':
        put(b, color=c, glow=c, power=glow, rough=0.4)
        if fade > 0:
            put(b, alpha=1 - fade)
    elif kind in ('Glass', 'ForceField'):
        put(b, color=c, rough=0.06, trans=0.75, ior=1.3, coat=0.6, coat_rough=0.03, glow=c, power=0.35)
    elif tuple(colour) in GOLDS and shine > 0:
        put(b, color=mix(c, (1.0, 0.62, 0.16), 0.25), metal=1.0, rough=0.2)
    elif shine >= 0.25:
        put(b, color=c, rough=0.05, spec=0.8, coat=1.0, coat_rough=0.02, trans=0.25, glow=c, power=0.25)
    elif shine > 0:
        put(b, color=c, rough=0.26, coat=0.7, coat_rough=0.08, metal=0.15)
    else:
        put(b, color=c, rough=0.42, coat=0.18, coat_rough=0.2)
        if fade > 0:
            put(b, alpha=1 - fade)
    MAT[key] = m
    return m

# Building -----------------------------------------------------------------------------------------------
def empty(name, at=None, into=None):
    e = bpy.data.objects.new(name, None)
    e.empty_display_size = 0.5
    (into or bpy.context.scene.collection).objects.link(e)
    if at is not None:
        e.matrix_world = at
    return e
def thing(me, mat=None, name='thing', at=None, parent=None, into=None):
    o = bpy.data.objects.new(name, me)
    (into or bpy.context.scene.collection).objects.link(o)
    if mat is not None:
        if len(me.materials) == 0:
            me.materials.append(None)
        o.material_slots[0].link = 'OBJECT'
        o.material_slots[0].material = mat
    if parent is not None:
        o.parent = parent
    if at is not None:
        o.matrix_local = at
    return o
def part(p, look=None, parent=None, back=None, into=None, soft=None):
    """One of the game's parts. `look(name, colour, kind, fade, shine)` may give it a material of its own;
    `back`: what to take away from where it stands (a kit cell's middle)."""
    name, shape, size, cf, colour, kind, fade, shine = p[:8]
    x, y, z = size
    m = frame(cf)
    if back is not None:
        m = back @ m
    mat = (look and look(name, colour, kind, fade, shine)) or plain(colour, kind, fade, shine)
    if shape == 'Ellipsoid' or shape == 'Ball':
        o = thing(sphere(), mat, name, m @ Matrix.Diagonal((x, z, y, 1)), parent, into)
    elif shape == 'Cylinder':
        # (Along its x: stood up, then laid down.)
        o = thing(drum(min(y, z), x), mat, name, m @ Matrix.Rotation(math.pi / 2, 4, 'Y'), parent, into)
    elif shape == 'Wedge':
        o = thing(wedge(x, z, y), mat, name, m, parent, into)
    else:
        r = None if soft is None else min(soft, min(size) * 0.3)
        o = thing(rounded(x, z, y, r), mat, name, m, parent, into)
    o['colour'] = colour
    return o
def read(name):
    return json.load(open(os.path.join(JSON, name + '.json')))
_kit, _names = None, {}
def kit(kind, name, look=None, into=None, skip=None):
    """A cocoon, pet or weapon by name, standing at the middle of an empty."""
    global _kit
    if _kit is None:
        _kit = read('kit')['parts']
        for l in open(os.path.join(JSON, 'kit.txt')):
            w = l.split()
            if len(w) == 3 and w[1].isdigit():
                _names[(w[0], w[2])] = int(w[1])
    k = _names[(kind, name)]
    cx, cz = k * 40, {'cocoon': 0, 'pet': 100, 'weapon': 200, 'icon': 300, 'golden': 400}[kind]
    root = empty(name, into=into)
    back = Matrix.Translation(Vector((-cx, cz, 0)))
    for p in _kit:
        if abs(p[3][0] - cx) < 20 and abs(p[3][2] - cz) < 20 and not (skip and skip(p)):
            part(p, look, root, back, into)
    return root

# Rendering ----------------------------------------------------------------------------------------------
def camera(at, to, lens=35, roll=0.0, focus=None, fstop=2.8):
    c = bpy.data.cameras.new('cam')
    c.lens = lens; c.sensor_width = 36; c.clip_end = 5000; c.clip_start = 0.05
    o = bpy.data.objects.new('cam', c)
    bpy.context.scene.collection.objects.link(o)
    d = Vector(to) - Vector(at)
    q = d.to_track_quat('-Z', 'Y')
    o.matrix_world = Matrix.Translation(Vector(at)) @ q.to_matrix().to_4x4() @ Matrix.Rotation(roll, 4, 'Z')
    if focus is not None:
        c.dof.use_dof = True
        c.dof.focus_distance = focus if isinstance(focus, (int, float)) else (Vector(focus) - Vector(at)).length
        c.dof.aperture_fstop = fstop
    bpy.context.scene.camera = o
    return o
def area(at, to, size, power, colour=(1, 1, 1), shape='DISK', spread=None, seen=False):
    l = bpy.data.lights.new('area', 'AREA')
    l.energy = power; l.color = colour; l.shape = shape; l.size = size
    if spread:
        l.spread = spread
    o = bpy.data.objects.new('area', l)
    bpy.context.scene.collection.objects.link(o)
    o.matrix_world = Matrix.Translation(Vector(at)) @ (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y').to_matrix().to_4x4()
    o.visible_camera = seen
    return o
def sun(toward, power, colour=(1, 1, 1), soft=0.02):
    l = bpy.data.lights.new('sun', 'SUN')
    l.energy = power; l.color = colour; l.angle = soft
    o = bpy.data.objects.new('sun', l)
    bpy.context.scene.collection.objects.link(o)
    o.matrix_world = Vector(toward).to_track_quat('-Z', 'Y').to_matrix().to_4x4()
    return o
def point(at, power, colour=(1, 1, 1), size=0.5):
    l = bpy.data.lights.new('point', 'POINT')
    l.energy = power; l.color = colour; l.shadow_soft_size = size
    o = bpy.data.objects.new('point', l)
    bpy.context.scene.collection.objects.link(o)
    o.location = at
    return o
def world(stops, strength=1.0):
    """A sky by height: [(height from -1 to 1, colour)]."""
    w = bpy.data.worlds.new('sky')
    bpy.context.scene.world = w
    w.use_nodes = True
    t = w.node_tree
    bg = t.nodes['Background']
    g = t.nodes.new('ShaderNodeTexCoord'); s = t.nodes.new('ShaderNodeSeparateXYZ'); r = t.nodes.new('ShaderNodeMapRange'); c = t.nodes.new('ShaderNodeValToRGB')
    r.inputs[1].default_value = -1; r.inputs[2].default_value = 1
    t.links.new(g.outputs['Generated'], s.inputs[0]); t.links.new(s.outputs[2], r.inputs[0]); t.links.new(r.outputs[0], c.inputs[0]); t.links.new(c.outputs[0], bg.inputs[0])
    e = c.color_ramp.elements
    while len(e) > 1:
        e.remove(e[-1])
    for k, (h, col) in enumerate(stops):
        x = e[0] if k == 0 else e.new((h + 1) / 2)
        x.position = (h + 1) / 2; x.color = (*col, 1)
    bg.inputs[1].default_value = strength
    return w, t, bg, c
def render(path, w, h, samples=64, exposure=0.0, look='AgX - Medium High Contrast', view='AgX', clear=False, exr=None, bounces=6, denoise=True, noise=0.02, crop=None):
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    c = s.cycles
    c.device = 'CPU'; c.samples = samples; c.use_adaptive_sampling = True; c.adaptive_threshold = noise
    c.use_denoising = denoise
    if denoise:
        c.denoiser = 'OPENIMAGEDENOISE'; c.denoising_input_passes = 'RGB_ALBEDO_NORMAL'
    c.max_bounces = bounces; c.diffuse_bounces = 3; c.glossy_bounces = 4; c.transmission_bounces = 6; c.transparent_max_bounces = 16
    c.caustics_reflective = False; c.caustics_refractive = False; c.sample_clamp_indirect = 6; c.sample_clamp_direct = 10; c.blur_glossy = 0.6
    s.render.resolution_x = w; s.render.resolution_y = h; s.render.resolution_percentage = 100
    s.render.film_transparent = clear
    s.render.use_border = s.render.use_crop_to_border = crop is not None
    if crop:
        # (x0, y0, x1, y1 from the top left, 0 to 1.)
        s.render.border_min_x, s.render.border_max_x = crop[0], crop[2]; s.render.border_min_y, s.render.border_max_y = 1 - crop[3], 1 - crop[1]
    s.view_settings.view_transform = view
    try:
        s.view_settings.look = look
    except TypeError:
        s.view_settings.look = 'None'
    s.view_settings.exposure = exposure
    s.render.threads_mode = 'FIXED'; s.render.threads = 4
    if exr:
        s.render.image_settings.file_format = 'OPEN_EXR'; s.render.image_settings.color_depth = '16'; s.render.image_settings.color_mode = 'RGBA'; s.render.image_settings.exr_codec = 'ZIP'
        s.render.filepath = exr
    else:
        s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA' if clear else 'RGB'
        s.render.filepath = path
    bpy.ops.render.render(write_still=True)

def only(light, on, through=False):
    """This light falls on these alone (roots, with all that's under them). through: nothing else gets in its way
    either (a light inside something that glows)."""
    c = bpy.data.collections.new('lit by ' + light.name)
    def add(o):
        c.objects.link(o)
        for k in o.children:
            add(k)
    for o in on:
        add(o)
    light.light_linking.receiver_collection = c
    if through:
        light.light_linking.blocker_collection = c

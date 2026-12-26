"""What's behind the people: evening sky, clouds, and the game's own garden and castle.
python scape.py name w h spp"""
import sys, time, random
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from garden import *
# Clouds ---------------------------------------------------------------------------------------------------
def cloudstuff(light, dark, toward, rim=(1, 0.86, 0.66), power=1.0, name='cloud'):
    """Soft and lit from one side, without any grain: a colour by which way it faces."""
    m = bpy.data.materials.new(name); m.use_nodes = True
    t = m.node_tree; t.nodes.clear()
    o = t.nodes.new('ShaderNodeOutputMaterial'); e = t.nodes.new('ShaderNodeEmission'); g = t.nodes.new('ShaderNodeNewGeometry')
    d = t.nodes.new('ShaderNodeVectorMath'); d.operation = 'DOT_PRODUCT'; d.inputs[1].default_value = Vector(toward).normalized()
    r = t.nodes.new('ShaderNodeValToRGB'); r.color_ramp.interpolation = 'EASE'
    r.color_ramp.elements[0].position = 0.18; r.color_ramp.elements[0].color = (*dark, 1)
    r.color_ramp.elements[1].position = 0.86; r.color_ramp.elements[1].color = (*light, 1)
    k = t.nodes.new('ShaderNodeMath'); k.operation = 'MULTIPLY_ADD'; k.inputs[1].default_value = 0.5; k.inputs[2].default_value = 0.5
    l = t.nodes.new('ShaderNodeLayerWeight'); l.inputs[0].default_value = 0.22
    p = t.nodes.new('ShaderNodeMath'); p.operation = 'MULTIPLY'; q = t.nodes.new('ShaderNodeMath'); q.operation = 'POWER'; q.inputs[1].default_value = 1.6
    x = t.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.inputs[7].default_value = (*(v * 1.25 for v in rim), 1)
    ao = t.nodes.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = 8; ao.samples = 6
    a = t.nodes.new('ShaderNodeMix'); a.data_type = 'RGBA'; a.inputs[6].default_value = (*(v * 0.72 for v in dark), 1)
    t.links.new(g.outputs['Normal'], d.inputs[0]); t.links.new(d.outputs['Value'], k.inputs[0]); t.links.new(k.outputs[0], r.inputs[0])
    t.links.new(l.outputs['Facing'], q.inputs[0]); t.links.new(q.outputs[0], p.inputs[0]); t.links.new(k.outputs[0], p.inputs[1])
    t.links.new(p.outputs[0], x.inputs[0]); t.links.new(r.outputs[0], x.inputs[6])
    t.links.new(ao.outputs['AO'], a.inputs[0]); t.links.new(x.outputs[2], a.inputs[7]); t.links.new(a.outputs[2], e.inputs[0]); e.inputs[1].default_value = power
    t.links.new(e.outputs[0], o.inputs[0])
    return m
def cloud(at, wide, mat, seed=1, tall=0.5, deep=0.6, n=26, detail=0.028):
    """Heaped up, flat underneath."""
    rnd = random.Random(seed)
    bm = bmesh.new()
    for k in range(n):
        u = rnd.uniform(-1, 1)
        env = (1 - abs(u) ** 1.8)
        r = wide * (0.09 + 0.13 * env * rnd.uniform(0.6, 1.1))
        z = wide * tall * env * rnd.uniform(0, 0.62) + r * 0.35
        y = wide * deep * 0.3 * rnd.uniform(-1, 1) * env
        bmesh.ops.create_icosphere(bm, subdivisions=3, radius=r, matrix=Matrix.Translation((u * wide * 0.5, y, z)))
    me = bpy.data.meshes.new('cloud'); bm.to_mesh(me); bm.free()
    o = thing(me, mat, 'cloud', Matrix.Translation(Vector(at)) if not isinstance(at, Matrix) else at)
    v = o.modifiers.new('v', 'REMESH'); v.mode = 'VOXEL'; v.voxel_size = wide * 0.011; v.use_smooth_shade = True
    for size, amount in ((0.17, 1.5), (0.075, 0.45)):
        tex = bpy.data.textures.new('puff', 'CLOUDS'); tex.noise_scale = wide * size; tex.noise_depth = 2; tex.cloud_type = 'GRAYSCALE'
        d = o.modifiers.new('d', 'DISPLACE'); d.texture = tex; d.strength = wide * detail * amount; d.mid_level = 0.45; d.texture_coords = 'GLOBAL'
    s = o.modifiers.new('s', 'SMOOTH'); s.factor = 0.6; s.iterations = 9
    return o
def skyball(stops, strength=1.0, sun_at=None, sun_colour=(1, 0.8, 0.5), sun_power=0.0, wide=6.0):
    """A sky by height, with a glow where the sun is."""
    w, t, bg, c = world(stops, strength)
    c.color_ramp.interpolation = 'EASE' if len(stops) < 3 else 'B_SPLINE'
    if sun_at is not None:
        g = t.nodes.new('ShaderNodeTexCoord'); n = t.nodes.new('ShaderNodeVectorMath'); n.operation = 'DOT_PRODUCT'; n.inputs[1].default_value = Vector(sun_at).normalized()
        p = t.nodes.new('ShaderNodeMath'); p.operation = 'POWER'; p.inputs[1].default_value = wide; p.use_clamp = True
        cl = t.nodes.new('ShaderNodeClamp')
        x = t.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'ADD'; x.inputs[7].default_value = (*(v * sun_power for v in sun_colour), 1)
        t.links.new(g.outputs['Generated'], n.inputs[0]); t.links.new(n.outputs['Value'], cl.inputs[0]); t.links.new(cl.outputs[0], p.inputs[0]); t.links.new(p.outputs[0], x.inputs[0]); t.links.new(c.outputs[0], x.inputs[6]); t.links.new(x.outputs[2], bg.inputs[0])
    return w
EVENING = [(-1, hexc('#6b4fb0')), (-0.12, hexc('#ff9f86')), (0.0, hexc('#ffb58a')), (0.10, hexc('#f58fb0')), (0.26, hexc('#a866dc')), (0.5, hexc('#5a3fc8')), (1, hexc('#2a2390'))]
def castle(at, turn=0.0, size=1.0, look=None):
    """The castle's island, picked up out of the garden and set down somewhere nearer."""
    root = empty('castle')
    for p in read('arena')['parts']:
        x, y, z = p[3][:3]
        if z < -222 and abs(x) < 62 and p[6] < 0.9 and p[0] != 'Cloud':
            part(p, look, root, Matrix.Translation((0, -262, 0)))
    root.matrix_world = Matrix.Translation(Vector(at)) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Scale(size, 4)
    return root
def far(p):
    x, y, z = p[3][:3]
    return p[0] == 'Cloud' or abs(x) > 130 or abs(z) > 130 or p[0] in ('Core', 'Lotus', 'Moon', 'Down', 'Feather', 'Plume', 'Edge_')
if __name__ == '__main__':
    name, w, h, spp = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
    t0 = time.time()
    fresh()
    arena(skip=far)
    skyball(EVENING, 1.0, (0.25, 1, 0.12), (1.0, 0.62, 0.32), 0.9, 10)
    sun((-0.45, -1, -0.42), 5.5, (1, 0.66, 0.40), 0.03)
    sun((0.3, 1, -0.6), 1.1, (0.62, 0.6, 1.0), 0.6)
    at = Vector((-6, -76, 9.0)); yaw = math.radians(-2); pitch = math.radians(14.5)
    look = Vector((math.sin(-yaw) * math.cos(pitch), math.cos(yaw) * math.cos(pitch), math.sin(pitch)))
    castle((58, 40, -6), -0.42, 0.8)
    m = cloudstuff(hexc('#ffe6d2'), hexc('#a77fe0'), (0.35, 0.25, 0.9)); m2 = cloudstuff(hexc('#ffc9c4'), hexc('#8a63d6'), (0.35, 0.25, 0.9))
    cloud((-190, 330, 60), 260, m, 3, 0.5); cloud((150, 380, 88), 300, m, 7, 0.45); cloud((-20, 420, 30), 420, m2, 11, 0.3)
    cloud((-330, 420, 170), 260, m2, 5, 0.4); cloud((330, 400, 200), 240, m, 9, 0.4); cloud((30, 420, 245), 230, m2, 15, 0.35)
    camera(at, at + look, 19.5, math.radians(-5))
    print('built', round(time.time() - t0, 1))
    out = __file__.rsplit('/', 2)[0] + '/out/scape_%s' % name
    render(None, w, h, spp, exr=out + '.exr')
    print('done', round(time.time() - t0, 1))
    from comp import load, grade, bloom, save
    save(grade(bloom(load(out + '.exr')[..., :3], 1.2, 0.3)), out + '.png')

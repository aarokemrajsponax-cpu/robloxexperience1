"""Behind the getaway: the Observatory at night, a big moon, stars, thin clouds.
python night.py name w h spp"""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from scape import *
from mathutils import noise
def moon(at, r, toward, name='moon'):
    """A big soft moon with seas on it: lit flat, so it glows."""
    m = bpy.data.materials.new(name); m.use_nodes = True
    t = m.node_tree; t.nodes.clear()
    o = t.nodes.new('ShaderNodeOutputMaterial'); e = t.nodes.new('ShaderNodeEmission')
    c = t.nodes.new('ShaderNodeTexCoord'); n = t.nodes.new('ShaderNodeTexNoise'); q = t.nodes.new('ShaderNodeValToRGB')
    n.inputs['Scale'].default_value = 1.5; n.inputs['Detail'].default_value = 5; n.inputs['Roughness'].default_value = 0.55
    q.color_ramp.elements[0].position = 0.40; q.color_ramp.elements[0].color = (*hexc('#8fc4f0'), 1)
    q.color_ramp.elements[1].position = 0.60; q.color_ramp.elements[1].color = (*hexc('#e2f5ff'), 1)
    l = t.nodes.new('ShaderNodeLayerWeight'); l.inputs[0].default_value = 0.35
    x = t.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.inputs[7].default_value = (*hexc('#b4e4ff'), 1)
    t.links.new(c.outputs['Object'], n.inputs['Vector']); t.links.new(n.outputs[0], q.inputs[0]); t.links.new(q.outputs[0], x.inputs[6]); t.links.new(l.outputs['Facing'], x.inputs[0]); t.links.new(x.outputs[2], e.inputs[0])
    e.inputs[1].default_value = 0.85
    t.links.new(e.outputs[0], o.inputs[0])
    return thing(sphere(96, 48), m, 'moon', Matrix.Translation(Vector(at)) @ Matrix.Rotation(0.7, 4, 'Z') @ Matrix.Scale(r * 2, 4))
def stars(cam, look, n=420, seed=3, r=900):
    rnd = random.Random(seed)
    mats = [None] * 3
    for i, (c, p) in enumerate((('#ffffff', 3.0), ('#cfd6ff', 2.0), ('#ffe6b8', 2.4))):
        m = bpy.data.materials.new('star'); m.use_nodes = True; t = m.node_tree; t.nodes.clear()
        o = t.nodes.new('ShaderNodeOutputMaterial'); e = t.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value = (*hexc(c), 1); e.inputs[1].default_value = p
        t.links.new(e.outputs[0], o.inputs[0]); mats[i] = m
    me = sphere(8, 6)
    for k in range(n):
        d = (look + Vector((rnd.uniform(-1.1, 1.1), rnd.uniform(-0.2, 0.2), rnd.uniform(-0.35, 0.8)))).normalized()
        if d.z < 0.02: continue
        s = r * 0.0014 * (rnd.random() ** 3 * 2.2 + 0.5)
        thing(me, mats[k % 3], 'star', Matrix.Translation(cam + d * r) @ Matrix.Scale(s * 2, 4))
if __name__ == '__main__':
    name, w, h, spp = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
    t0 = time.time()
    fresh()
    arena('observatory', skip=lambda p: p[0] in ('Cloud', 'Core', 'Lotus', 'Moon', 'Down', 'Feather', 'Plume', 'Sea') or (p[1] in ('Ball',) and max(p[2]) > 30) or (p[5] == 'Neon' and p[1] in ('Ball', 'Ellipsoid') and p[3][1] > 24))
    skyball([(-1, hexc('#1a3f9a')), (-0.05, hexc('#4fd0f2')), (0.05, hexc('#3fb4f0')), (0.18, hexc('#2a78e2')), (0.40, hexc('#1c42bc')), (1, hexc('#0e1a70'))], 1.0)
    sun((-0.35, -1, -0.5), 3.4, (0.80, 0.90, 1.0), 0.04); sun((0.4, 1, -0.7), 1.3, (0.62, 0.78, 1.0), 0.5)
    at = Vector((-16, -72, 8.5)); yaw = math.radians(-9); pitch = math.radians(13)
    look = Vector((math.sin(-yaw) * math.cos(pitch), math.cos(yaw) * math.cos(pitch), math.sin(pitch)))
    tilt = math.radians(5); lens = 21
    r = look.cross(Vector((0, 0, 1))).normalized(); u = r.cross(look); c, s = math.cos(tilt), math.sin(tilt)
    r, u = r * c + u * s, u * c - r * s
    on = lambda x, y, d: at + (look * lens + r * ((x - 0.5) * 36) + u * ((0.5 - y) * 20.25)).normalized() * d
    moon(on(0.440, 0.36, 700), 205, None)
    stars(at, look)
    m = cloudstuff(hexc('#c4ecff'), hexc('#2f62cc'), (-0.2, 0.3, 0.9), (1.0, 0.96, 0.86)); m2 = cloudstuff(hexc('#7fc0f4'), hexc('#2450b4'), (-0.2, 0.3, 0.9), (0.85, 0.92, 1.0))
    cloud(on(0.06, 0.66, 520), 300, m, 3, 0.34); cloud(on(0.86, 0.60, 560), 330, m, 7, 0.34); cloud(on(0.47, 0.68, 560), 420, m2, 11, 0.24); cloud(on(0.985, 0.10, 640), 200, m2, 5, 0.3); cloud(on(0.03, 0.12, 640), 190, m2, 8, 0.3)
    camera(at, at + look, lens, tilt)
    out = __file__.rsplit('/', 2)[0] + '/out/scape_%s' % name
    render(None, w, h, spp, exr=out + '.exr')
    print('done', round(time.time() - t0, 1))
    from comp import load, grade, bloom, save
    save(grade(bloom(load(out + '.exr')[..., :3], 1.2, 0.3)), out + '.png')

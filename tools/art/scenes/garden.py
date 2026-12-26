"""The arena, for behind the people. python garden.py out w h spp shot..."""
import sys, time
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from rbx import *
import numpy as np
def studs_image():
    """Four by four square studs, as heights."""
    n = 512; s = n // 4
    y, x = np.mgrid[0:n, 0:n]
    u = np.abs((x % s) / s - 0.5); v = np.abs((y % s) / s - 0.5)
    d = np.maximum(u, v)
    a = np.clip((0.36 - d) / 0.035, 0, 1)
    im = bpy.data.images.new('studs', n, n, float_buffer=True)
    px = np.ones((n, n, 4), np.float32); px[..., 0] = px[..., 1] = px[..., 2] = a
    im.pixels.foreach_set(px.ravel())
    return im
STUD = {}
# (The cocoons set out in it: only one matters here.)
COCOON = {'Petal', 'Hem', 'Claw', 'Horn', 'Vein', 'Crystal', 'Halo', 'Silk', 'Glint', 'Jewel', 'Star', 'Pearl', 'Ribbon', 'Tip', 'Crown'}
def studded(colour):
    if colour in STUD:
        return STUD[colour]
    m, t, b = shader('studs')
    put(b, color=lin(colour), rough=0.45, coat=0.15, coat_rough=0.2)
    if '_im' not in STUD:
        STUD['_im'] = studs_image()
    g = t.nodes.new('ShaderNodeNewGeometry'); mp = t.nodes.new('ShaderNodeMapping'); i = t.nodes.new('ShaderNodeTexImage'); u = t.nodes.new('ShaderNodeBump')
    mp.inputs['Scale'].default_value = (0.25, 0.25, 0.25)
    i.image = STUD['_im']; i.projection = 'BOX'; i.projection_blend = 0.0
    u.inputs['Strength'].default_value = 0.7; u.inputs['Distance'].default_value = 0.12
    t.links.new(g.outputs['Position'], mp.inputs[0]); t.links.new(mp.outputs[0], i.inputs[0]); t.links.new(i.outputs[0], u.inputs['Height']); t.links.new(u.outputs[0], b.inputs['Normal'])
    STUD[colour] = m
    return m
def arena(name='arena', skip=lambda p: False, look=None):
    d = read(name)
    n = 0
    for p in d['parts']:
        if p[6] > 0.92 or skip(p) or p[0] in COCOON:
            continue
        m = None
        if len(p) > 9 and p[9]:
            m = studded(tuple(p[4]))
        part(p, (lambda *a: m) if m else look)
        n += 1
    return d, n
if __name__ == '__main__':
    out, w, h, spp = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
    t0 = time.time()
    fresh()
    d, n = arena()
    print(n, 'parts', round(time.time() - t0, 1), [len(p) for p in d['parts'][:3]], d['parts'][0], flush=True)
    world([(-1, hexc('#8a80c0')), (-0.02, hexc('#ffe0b8')), (0.12, hexc('#f5bfd0')), (0.35, hexc('#9a98f0')), (1, hexc('#4658cc'))], 1.0)
    sun((0.45, 0.6, -0.5), 4.0, (1, 0.86, 0.66), 0.02)
    SHOTS = json.loads(sys.argv[5])
    for k, (at, to, lens) in enumerate(SHOTS):
        camera(at, to, lens)
        render(out % k, w, h, spp)
    print('done', round(time.time() - t0, 1))

"""Behind the reach: the Garden by day, from high above its middle.
python above.py name w h spp [height] [pitch]"""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from scape import *
if __name__ == '__main__':
    name, w, h, spp = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
    high = float(sys.argv[5]) if len(sys.argv) > 5 else 38; pitch = math.radians(float(sys.argv[6]) if len(sys.argv) > 6 else 50)
    t0 = time.time()
    fresh()
    arena(skip=lambda p: far(p) or (p[0] == 'Bead'))
    skyball([(-1, hexc('#58b8c8')), (0, hexc('#bdf0ff')), (0.3, hexc('#8fd4ff')), (1, hexc('#5aa8f0'))], 0.75)
    sun((0.55, 0.55, -0.75), 4.6, (1, 0.92, 0.74), 0.02)
    look = Vector((0, math.cos(pitch), -math.sin(pitch)))
    at = Vector((1.5, 2, 3)) - look * high / math.sin(pitch)
    camera(at, at + look, 24, math.radians(-7))
    out = __file__.rsplit('/', 2)[0] + '/out/scape_%s' % name
    render(None, w, h, spp, exr=out + '.exr')
    print('done', round(time.time() - t0, 1))
    from comp import load, grade, bloom, save
    save(grade(bloom(load(out + '.exr')[..., :3], 1.2, 0.3)), out + '.png')

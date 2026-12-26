"""Petals and gold dust right in front of the lens, out of focus. python front.py name w h seed"""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from fx import *
name, w, h = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
fresh()
pm, _, pb = shader('blossom'); put(pb, color=hexc(sys.argv[5] if len(sys.argv) > 5 else '#ffb0cc'), rough=0.6, glow=hexc(sys.argv[5] if len(sys.argv) > 5 else '#ff9cc0'), power=0.35)
def on(x, y, d):
    return Vector(((x - 0.5) * 36 / 24 * d, d, (0.5 - y) * 20.25 / 24 * d))
spots = json.loads(sys.argv[4])
petals([(on(x, y, d), s) for x, y, d, s in spots], pm, 8)
gold = lit(hexc('#ffc860'), 5)
rnd = random.Random(4)
DUST = json.loads(sys.argv[6]) if len(sys.argv) > 6 else []
for x, y, d, r in DUST:
    thing(sphere(16, 8), gold, 'dust', Matrix.Translation(on(x, y, d)) @ Matrix.Scale(r, 4))
world([(-1, hexc('#a080d0')), (1, hexc('#ffd8c0'))], 0.9)
c = camera((0, 0, 0), (0, 10, 0), 24, 0, 9.0, 0.32)
o = __file__.rsplit('/', 2)[0] + '/out/front_%s.exr' % name
render(None, w, h, 96, clear=True, exr=o, denoise=True)

"""The stampede: nobody in it but pets, and all of them are coming this way. The Oasis, end of the day, from the sand."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from props import *
import garden
from scape import skyball, cloudstuff, cloud
name, w, h, spp, crop = options('stampede')
fresh(); kitbox()
HERE = Vector((0, -66, 0))
_, n = garden.arena('oasis', skip=lambda p: p[0] in ('Cloud', 'Shell', 'Egg', 'Body', 'Core', 'Glow') or (p[3][1] > 17 and abs(p[3][0]) < 16 and abs(p[3][2]) < 16) or (abs(p[3][0]) < 14 and p[3][2] > 44 and p[3][1] > 0.6)); print(n)
CAM = HERE + Vector((0.4, -9.0, 1.05)); S = Shot(CAM, HERE + Vector((0, 0, 3.0)), 18, -5)
KEEP = ('Pool', 'Ring', 'Aura', 'Ray', 'Moon', 'Ember', 'Spark', 'Wisp', 'Gem')
def pet(who, px, py, d, size=1.0, lean=0.0, nod=0.10, turn=0.0):
    """Its feet at px, py of the picture, d studs away (on the ground, or off it)."""
    at = S.on(px, py, d); at.z = max(at.z, 0.12)
    # (The dragon's tail comes out from behind the penguin, burning.)
    o = prop('run', who, without=KEEP + (('Flame',) if who == 'dragon' else ()))
    return stand(o, at, ((0.5 - px) * 0.55 + turn, -1, 0), size, lean, nod)
pet('lion', 0.300, 0.850, 8.4, 1.12, 0.07, 0.10)
pet('duck', 0.675, 0.945, 5.6, 0.66, -0.12, 0.10)
pet('penguin', 0.510, 0.545, 10.5, 1.0, 0.24, 0.05)
pet('unicorn', 0.835, 0.790, 11.8, 1.02, -0.10, 0.10)
pet('dragon', 0.600, 0.400, 18.5, 1.25, -0.12, 0.20)
pet('piglet', 0.130, 0.965, 7.4, 0.72, 0.14, 0.10)
pet('axolotl', 0.865, 0.960, 8.8, 0.80, -0.06, 0.05)
pet('phoenix', 0.130, 0.420, 18.5, 1.10, 0.22, 0.15)
pet('griffin', 0.775, 0.330, 18.0, 1.05, -0.20, 0.15)
pet('bunny', 0.745, 0.640, 14.0, 1.05, -0.15, 0.08)
pet('pup', 0.090, 0.690, 13.0, 1.05, 0.10, 0.08)
# What they're all after.
M = Matrix((S.r, S.f, S.u)).transposed().to_4x4()
egg = cocoon('Rare', Matrix.Translation(S.on(0.487, 0.745, 5.4)) @ M @ Matrix.Rotation(0.45, 4, 'Y') @ Matrix.Rotation(0.25, 4, 'X') @ Matrix.Scale(0.27, 4), without=('Star', 'Bead'))
puff = cloudstuff(hexc('#ffe0c0'), hexc('#c98a78'), (-0.5, 0.4, 0.8), (1, 0.85, 0.7), 0.95, 'puff')
for x, y, z, q, s_ in ((-8.5, 6, 0.4, 5.0, 2), (-1.5, 9, 0.6, 6.5, 3), (6.5, 8, 0.5, 6.0, 4), (12, 7, 0.4, 5.0, 5), (-3.2, 1.2, 0.2, 2.6, 6), (4.6, 2.6, 0.2, 2.8, 7), (1.0, -1.6, 0.12, 1.3, 8), (-1.0, 3.0, 0.2, 2.4, 9)):
    cloud(HERE + Vector((x, y, z)), q, puff, s_, 0.5, 0.8, 18)
skyball([(-1, hexc('#e08a5a')), (-0.02, hexc('#ffd890')), (0.07, hexc('#ffab5e')), (0.20, hexc('#ff7a5c')), (0.42, hexc('#f04f78')), (1, hexc('#9c2f8c'))], 0.85, sun_at=(-0.35, 1, 0.16), sun_colour=(1, 0.85, 0.5), sun_power=1.2)
m1 = cloudstuff(hexc('#fff0d8'), hexc('#ff9f8c'), (-0.3, 0.5, 0.8), (1, 0.9, 0.7))
cloud((-190, 330, 80), 200, m1, 3, 0.4); cloud((190, 340, 105), 220, m1, 7, 0.38)
sun((0.45, -0.7, -0.62), 3.6, (1, 0.74, 0.48), 0.03)
area(CAM + Vector((-4, -3, 6)), HERE + Vector((0, 0, 3)), 6, 900, (1, 0.93, 0.86)); area(CAM + Vector((7, 0, 2)), HERE + Vector((2, 0, 3)), 4, 380, (1, 0.8, 0.8))
c = S.camera()
out = __file__.rsplit('/', 2)[0] + '/out/stampede_' + name
render(None, w, h, spp, exr=out + '.exr', crop=crop); print('done', round(time.time() - T0, 1))
from comp import *
x = load(out + '.exr')[..., :3]
save(grade(bloom(x, 1.3, 0.14), 1.0, 1.10, contrast=1.10), out + '.png')

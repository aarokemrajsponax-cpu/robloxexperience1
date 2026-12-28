"""The getaway: Bandit tearing straight at us with a cocoon over his head, and everybody he took it from a long way behind.
Broad daylight, in the garden, all of it one place (nothing stuck on afterwards)."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from props import *
import garden
from scape import skyball, cloudstuff, cloud
name, w, h, spp, crop = options('getaway')
fresh(); kitbox()
_, n = garden.arena(skip=lambda p: p[0] in ('Cloud', 'Shell', 'Egg', 'Body', 'Core', 'Glow') or (p[3][1] > 17 and abs(p[3][0]) < 16 and abs(p[3][2]) < 16)); print(n, 'parts', round(time.time() - T0, 1))
HERE = Vector((0, -68, 0)) # where he is: the avenue, below the steps
CAM = HERE + Vector((1.2, -8.9, 1.15)); S = Shot(CAM, HERE + Vector((0.95, 0, 3.45)), 21, 5)
M = Matrix((S.r, S.f, S.u)).transposed().to_4x4()
him = prop('bandit', 'run'); stand(him, HERE + Vector((-0.70, 0, 0.55)), (0.12, -1, 0), 1.10, lean=-0.10, nod=0.16)
bpy.context.view_layer.update()
egg = cocoon('Legendary', Matrix.Translation(HERE + Vector((-0.42, -0.45, 5.50))) @ Matrix.Rotation(-0.22, 4, 'Y') @ Matrix.Rotation(0.16, 4, 'X') @ Matrix.Scale(0.50, 4), without=('Star', 'Bead'))
# The mob.
P = []
def chaser(who, x, y, face, weapon, phase, lean=0.0, size=1.0, up=1.0, far=1.0, **k):
    """Running at us, a weapon over their head."""
    at = HERE + Vector((x, y, 2.05 * size + 0.25 * abs(phase)))
    s = 1 if phase > 0 else -1
    p = who(at=at, turn=aim((-x * 0.07, -1, -0.10), (lean, -0.22, 1)), face=face, size=size, chest=(-6, 10 * s, 0), head=dict(look=CAM + Vector((0, 0, 1.0))),
        armR=dict(to=at + Vector((-2.5, -0.7, 3.5)) * size, bend=(-0.5, 0.2, -0.1), palm=(1, 0, 0.1), hand_at=(0.1, -1, 0.35), curl=1.25, spread=0.2, thumb=0.1),
        armL=dict(to=(2.0, -1.7, 2.6), bend=(0.5, 0.2, -0.3), palm=(0, -1, 0.2), curl=0.3, spread=0.9, thumb=1, local=True),
        legL=dict(to=(0.55, -1.5 * s, -1.25 - 0.4 * (s < 0)), bend=(0.1, -0.6, 0.2), local=True), legR=dict(to=(-0.55, 1.5 * s, -1.25 - 0.4 * (s > 0)), bend=(-0.1, -0.6, 0.2), local=True), **k)
    hold(p, 'R', prop('weapon', weapon), 0.95 * far)
    P.append(p)
chaser(pink, 7.4, 9.5, 'whoop', 'Pan', 1, 0.05)
chaser(blue, 14.6, 12.5, 'grit', 'Squeaker', -1, 0.06)
chaser(froggy, 5.4, 15.5, 'derp', 'Trout', -1, -0.05)
# Dust off his heels, and theirs.
puff = cloudstuff(hexc('#fff6e4'), hexc('#c9b9a4'), (-0.4, -0.5, 0.8), (1, 0.97, 0.9), 0.95, 'puff')
for x, y, z, q, s_ in ((-1.9, 2.6, 0.35, 1.9, 2), (0.9, 3.4, 0.3, 1.7, 3), (-0.6, 4.6, 0.4, 2.2, 4), (2.6, 5.4, 0.2, 1.5, 5), (-3.6, 5.0, 0.2, 1.6, 6)):
    cloud(HERE + Vector((x, y, z)), q, puff, s_, 0.55, 0.8, 16)
coin = [prop('icon', 'Coin') for _ in range(7)]
for o, (x, y, d, q, a, b) in zip(coin, ((0.085, 0.80, 4.6, 0.50, 0.5, 0.4), (0.70, 0.90, 4.4, 0.46, -0.6, 0.9), (0.545, 0.80, 7.0, 0.42, 0.8, -0.5), (0.93, 0.84, 5.2, 0.55, 0.2, 0.7), (0.24, 0.93, 4.2, 0.36, 1.0, 0.2), (0.075, 0.34, 9.0, 0.6, -0.9, 0.3), (0.63, 0.15, 10.0, 0.6, 0.3, -0.8))):
    pose_at(o, S.on(x, y, d), M, q, a, b, 0.3)
skyball([(-1, hexc('#6fae5a')), (-0.02, hexc('#dff4ff')), (0.10, hexc('#a6e2ff')), (0.35, hexc('#45b2fb')), (1, hexc('#1a6fe0'))], 0.85)
m1 = cloudstuff(hexc('#ffffff'), hexc('#a9cdf2'), (-0.4, -0.6, 0.8), (1, 1, 1)); 
cloud((-150, 300, 70), 210, m1, 3, 0.5); cloud((170, 330, 95), 240, m1, 7, 0.45); cloud((20, 380, 150), 260, m1, 11, 0.35)
sun((0.55, 0.75, -0.95), 4.2, (1, 0.93, 0.80), 0.02)
area(CAM + Vector((-5, -2, 5)), HERE + Vector((0, 0, 3)), 5, 520, (1, 0.96, 0.9))
area(HERE + Vector((6, 6, 7)), HERE + Vector((0, 0, 4)), 3, 700, (1.0, 0.90, 0.66)); area(HERE + Vector((-6, 5, 6)), HERE + Vector((0, 0, 4)), 3, 520, (0.75, 0.92, 1.0))
only(area(CAM + Vector((2.5, 0, 6)), HERE + Vector((-0.3, 0, 5.6)), 2, 160, (1, 0.9, 0.7)), [egg])
c = S.camera(); c.data.dof.use_dof = True; c.data.dof.focus_distance = 8.7; c.data.dof.aperture_fstop = 2.0
out = __file__.rsplit('/', 2)[0] + '/out/getaway_' + name
render(None, w, h, spp, exr=out + '.exr', crop=crop)
print('done', round(time.time() - T0, 1))
from comp import load, grade, bloom, save
save(grade(bloom(load(out + '.exr')[..., :3], 1.25, 0.25), 1.0, 1.12, contrast=1.10), out + '.png')

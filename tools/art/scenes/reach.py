"""Everyone wants the one cocoon: seen from above it, a ring of them jumping, all hands up."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from shot import *
name, w, h, spp, crop = options('reach')
fresh(); kitbox()
S = Shot((0, -8, 2.4), (0, 0, 2.4), 22.6, -3)
on, way = S.on, S.way
M = Matrix((S.r, S.f, S.u)).transposed().to_4x4()
PITCH = math.radians(50) # (how far down we look: the picture's own axes are turned by it)
UP = Vector((0, math.cos(PITCH), math.sin(PITCH))); HERE = Vector((0, -math.sin(PITCH), math.cos(PITCH)))
D, SIZE = 6.5, 0.525
EGG = on(0.500, 0.356, D)
egg = cocoon('Mythic', Matrix.Translation(EGG) @ M @ Matrix.Rotation(math.radians(22), 4, 'X') @ Matrix.Rotation(math.radians(-9), 4, 'Y') @ Matrix.Rotation(0.25, 4, 'Z') @ Matrix.Scale(SIZE, 4), without=('Star', 'Halo'))
P = []
def grab(x, y, d, **k):
    q = dict(to=on(x, y, d), curl=0.3, spread=0.95, thumb=1); q.update(k); return q
def jump(who, x, y, d, lean, face, tilt=0.0, look=(0, 0), front=(0, 0), **k):
    """Somebody jumping up at us. x, y, d: their neck; lean: which way their back leans (right, up)."""
    sp = UP + Vector((lean[0], lean[1], 0))
    fr = HERE + Vector((front[0], front[1], 0))
    legs = dict(legL=dict(to=(0.75, -0.1, -2.0), bend=(0.1, -0.7, 0), local=True), legR=dict(to=(-0.7, 0.8, -1.8), bend=(0, -0.6, 0), local=True))
    legs.update(k)
    return S.leap(who, on(x, y, d), sp, fr, face, look=S.cam + S.r * look[0] + S.u * look[1], up=(tilt, 1, 0), **legs)
# In front, the biggest: both hands up, one each side.
P.append(jump(hero, 0.490, 0.868, 8.5, (0.05, 0.1), 'wow_u', tilt=0.05, look=(0.3, 1.0),
    armL=grab(0.626, 0.602, 7.0, bend=(0.35, -0.2, 0.1), palm=(-0.75, 0.5, 0.35), hand_at=(-0.15, 0.95, 0.35), curl=0.38),
    armR=grab(0.368, 0.592, 7.0, bend=(-0.35, -0.2, 0.1), palm=(0.75, 0.5, 0.35), hand_at=(0.15, 0.95, 0.35), curl=0.38), wind=(0.1, -0.2, -0.3)))
# Left.
P.append(jump(blue, 0.192, 0.548, 9.0, (0.55, 0.10), 'grit_r', legL=dict(to=(0.65, -1.05, -1.35), bend=(0.15, -0.7, 0.3), local=True), legR=dict(to=(-0.75, 0.95, -1.75), bend=(-0.1, -0.5, -0.1), local=True), tilt=-0.20, look=(1.6, 0.2),
    armL=grab(0.354, 0.406, 7.2, bend=(0.80, -0.65, 0.0), palm=(0.9, 0.0, 0.3), hand_at=(0.70, 0.45, 0.35)),
    armR=grab(0.098, 0.225, 8.3, bend=(-0.3, 0.0, 0.1), palm=(0.6, -0.1, 0.8), hand_at=(0.45, 0.8, 0.4))))
# (Further down, on his way up.)
P.append(jump(froggy, 0.060, 0.835, 12.2, (0.35, 0.05), 'derp', tilt=-0.16, look=(2.0, 0.8),
    armL=grab(0.128, 0.655, 10.7, bend=(0.2, -0.1, 0.1), palm=(0.4, 0.3, 0.8), hand_at=(0.45, 0.85, 0.3)),
    armR=grab(0.012, 0.660, 11.2, bend=(-0.3, -0.1, 0.1), palm=(0.4, 0.1, 0.9), hand_at=(0.15, 0.95, 0.3))))
# Right.
P.append(jump(pink, 0.804, 0.548, 9.0, (-0.55, 0.10), 'starry_l', legR=dict(to=(-0.65, -1.05, -1.35), bend=(-0.15, -0.7, 0.3), local=True), legL=dict(to=(0.75, 0.95, -1.75), bend=(0.1, -0.5, -0.1), local=True), tilt=0.20, look=(-1.6, 0.2),
    armR=grab(0.650, 0.392, 7.2, bend=(-0.55, -0.55, 0.0), palm=(-0.9, 0.0, 0.3), hand_at=(-0.70, 0.45, 0.35)),
    armL=grab(0.900, 0.200, 8.3, bend=(0.3, 0.0, 0.1), palm=(-0.6, -0.1, 0.8), hand_at=(-0.35, 0.85, 0.4), curl=0.15)))
P.append(jump(red, 0.942, 0.825, 12.2, (-0.35, 0.05), 'whoop_l', tilt=0.16, look=(-2.0, 0.8),
    armR=grab(0.872, 0.645, 10.7, bend=(-0.2, -0.1, 0.1), palm=(-0.4, 0.3, 0.8), hand_at=(-0.45, 0.85, 0.3)),
    armL=grab(0.990, 0.650, 11.2, bend=(0.3, -0.1, 0.1), palm=(-0.4, 0.1, 0.9), hand_at=(-0.15, 0.95, 0.3))))
# Behind it.
P.append(jump(ninja, 0.312, 0.245, 11.4, (0.25, -0.25), 'ninja_r', tilt=-0.10, look=(1.0, -0.6),
    armL=grab(0.402, 0.165, 8.9, bend=(0.1, 0.2, 0.1), palm=(0.5, -0.7, 0.4), hand_at=(0.6, 0.1, 0.8)),
    armR=grab(0.215, 0.070, 9.7, bend=(-0.3, 0.1, 0.1), palm=(0.4, -0.2, 0.9), hand_at=(0.2, 0.9, 0.5))))
P.append(jump(teal, 0.690, 0.238, 11.4, (-0.25, -0.25), 'gasp_l', tilt=0.10, look=(-1.0, -0.6),
    armR=grab(0.602, 0.158, 8.9, bend=(-0.1, 0.2, 0.1), palm=(-0.5, -0.7, 0.4), hand_at=(-0.6, 0.1, 0.8)),
    armL=grab(0.795, 0.060, 9.7, bend=(0.3, 0.1, 0.1), palm=(-0.4, -0.2, 0.9), hand_at=(-0.2, 0.9, 0.5))))
# Speed: all of it toward the cocoon.
rnd = random.Random(8)
for k in range(46):
    a = 2 * math.pi * (k + rnd.uniform(-0.3, 0.3)) / 46; c, s_ = math.cos(a), math.sin(a)
    r0, r1 = rnd.uniform(0.98, 1.25), rnd.uniform(0.62, 0.80)
    p0, p1 = (0.5 + c * 0.62 * r0, 0.42 - s_ * 0.86 * r0), (0.5 + c * 0.62 * r1, 0.42 - s_ * 0.86 * r1)
    streak([on(p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t, 15 - 1.5 * t) for t in (0, 0.33, 0.66, 1)], rnd.uniform(0.05, 0.20), fading(hexc(rnd.choice(('#ffffff', '#fff0b0', '#ffe08a'))), 1.5, a1=rnd.uniform(0.35, 0.7), mid=0.35), face=-S.f)
# Embers off it.
hot = lit(hexc('#ff8a1e'), 7)
for x, y, d, r in ((0.375, 0.060, 7.0, 0.030), (0.440, 0.030, 6.6, 0.042), (0.487, 0.085, 6.4, 0.024), (0.532, 0.040, 6.8, 0.036), (0.605, 0.075, 7.0, 0.026), (0.628, 0.020, 7.4, 0.036), (0.405, 0.110, 7.2, 0.020), (0.560, 0.120, 7.0, 0.020), (0.350, 0.015, 7.6, 0.026), (0.470, 0.012, 7.4, 0.022)):
    thing(sphere(16, 8), hot, 'ember', Matrix.Translation(on(x, y, d)) @ M @ Matrix.Rotation((x - 0.5) * 3, 4, 'Y') @ Matrix.Diagonal((r, r, r * 2.6, 1)))
world([(-1, hexc('#4a78c8')), (0, hexc('#9ad8f0')), (0.3, hexc('#8ac8f0')), (1, hexc('#4a7ad0'))], 0.75)
area(S.cam + Vector((-5, -3, 7)), (0, 0, 2.6), 6, 1250, (1, 0.95, 0.88))
sun((-0.3, -0.9, -0.75), 6, (1.0, 0.92, 0.76), 0.03)
area((9, 4, 6), (0, 0, 2.5), 6, 1500, (0.55, 0.9, 1.0)); area((-9, 4, 6), (0, 0, 2.5), 6, 1500, (0.55, 0.9, 1.0))
l = point(EGG - S.f * 0.1, 2400, (1.0, 0.42, 0.16), 0.7); only(l, [p.root for p in P], through=True)
only(area(EGG - S.f * 4 + S.r * -3 + S.u * 4, EGG, 2.5, 220, (1, 0.95, 0.9)), [egg])
S.finish('reach_' + name, w, h, spp, crop, [(0, '#1f9ea0'), (0.4, '#35c4a8'), (1, '#1a7a8a')])

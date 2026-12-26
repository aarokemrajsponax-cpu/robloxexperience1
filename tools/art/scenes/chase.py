"""The getaway: a leap out of the pack with the Celestial cocoon held high, one of them hanging on to a shoe. At night, in the Observatory."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from shot import *
name, w, h, spp, crop = options('chase')
fresh(); kitbox()
S = Shot((0, -8, 1.6), (0, 0, 3.8), 21, 5)
way = S.way
Z = 1.24 # (how far back the lot of them are)
on = lambda x, y, d: S.on(x, y, d * Z)
D, SIZE = 5.9, 0.485
EGG = on(0.772, 0.352, D)
M = Matrix((S.r, S.f, S.u)).transposed().to_4x4() # (the picture's own axes: right, away, up)
egg = cocoon('Celestial', Matrix.Translation(EGG) @ M @ Matrix.Rotation(0.20, 4, 'Y') @ Matrix.Rotation(0.10, 4, 'X') @ Matrix.Rotation(-0.18, 4, 'Z') @ Matrix.Scale(SIZE, 4), without=('Star',))
P = []
def grab(x, y, d, **k):
    q = dict(to=on(x, y, d), curl=0.3, spread=0.95, thumb=1, palm=(0.7, -0.2, 0.5))
    q.update(k); return q
P.append(S.leap(hero, on(0.545, 0.62, 6.05), (0.42, 0.90, 0.05), (0.18, -0.10, 1), 'wink', up=(0.13, 1, 0),
    armL=dict(to=on(0.742, 0.548, 5.55), bend=(0.35, -0.45, 0.2), palm=(0.15, 1, -0.35), hand_at=(0.55, 0.35, 0.3), curl=[0.35, 0.4, 0.45, 0.5], spread=0.7, thumb=0.8, hand=0.95),
    # (Bye!)
    armR=dict(to=on(0.405, 0.580, 5.6), bend=(-0.55, -0.55, 0.1), palm=(0.1, 0.1, 1), hand_at=(0.0, 1, 0.12), curl=[0.02, 0.02, 1.35, 1.35], spread=1.35, thumb=0.0),
    legL=dict(to=on(0.655, 0.955, 5.7), bend=(0.45, 0.55, 0.5)), legR=dict(to=on(0.335, 0.865, 6.4), bend=(0.15, 0.05, 0.2), foot=(-0.96, -0.1, 0.12), toe=(0.05, -0.75, 0.7)), wind=(-0.5, 0.1, -0.1)))
P.append(S.leap(froggy, on(0.112, 0.905, 7.2), (0.25, 0.9, 0.35), (0.35, 0.1, 1), 'derp', look=S.cam + S.r * 1.5, up=(-0.12, 1, 0),
    armL=grab(0.305, 0.755, 6.7, bend=(-0.1, 0.35, 0.0), palm=(0.2, -1, 0.1), hand_at=(0.95, 0.05, 0.25), curl=[0.75, 0.75, 0.8, 0.85], spread=0.45),
    armR=grab(0.290, 0.985, 6.2, bend=(-0.1, -0.45, 0.1), palm=(0.2, 1, 0.15), hand_at=(0.95, 0.1, 0.25), curl=[0.75, 0.75, 0.8, 0.85], spread=0.45)))
P.append(S.leap(blue, on(0.112, 0.350, 8.4), (0.85, 0.02, 0.5), (0.05, -0.6, 0.9), 'cry', look=S.cam + S.r * 3.0, up=(0.15, 1, 0),
    armR=grab(0.250, 0.250, 7.6, bend=(0, 0.35, 0.1), palm=(0.7, -0.5, 0.5)), armL=grab(0.246, 0.512, 7.0, bend=(0.1, -0.35, 0.2), palm=(0.7, 0.2, 0.6)),
    legL=dict(to=(0.1, 1.2, -1.6), bend=(0, 0.2, 0), local=True), legR=dict(to=(-0.9, 0.2, -2.0), bend=(-0.2, -0.6, 0), local=True), plain=True))
P.append(S.leap(pink, on(0.375, 0.185, 10.0), (0.6, -0.15, 0.75), (0, -0.7, 0.8), 'starry_r', look=S.cam + S.r * 3, up=(0.12, 1, 0),
    armL=grab(0.500, 0.270, 8.8, bend=(0.2, -0.2, 0.1), palm=(0.4, 0.1, 0.8)), armR=grab(0.535, 0.115, 9.0, bend=(0, 0.3, 0), palm=(0.6, -0.5, 0.6)),
    legL=dict(to=(0.8, 0.5, -2.0), bend=(0, -0.5, 0), local=True), legR=dict(to=(-0.8, 0.9, -1.8), bend=(0, -0.7, 0), local=True)))
P.append(S.leap(red, on(0.900, 0.930, 8.2), (-0.22, 0.95, 0.25), (-0.15, 0.05, 1), 'whoop_u', look=S.cam - S.r * 1.0 + S.u * 1.6, up=(-0.07, 1, 0),
    armL=grab(0.978, 0.560, 7.3, bend=(0.35, 0, 0.1), palm=(-0.6, 0.2, 0.8)), armR=dict(to=on(0.735, 1.10, 6.6), bend=(-0.3, 0, 0.1), palm=(0, 0, 1)),
    legL=dict(to=(0.8, 0.5, -2.0), bend=(0, -0.5, 0), local=True), legR=dict(to=(-0.8, 0.9, -1.8), bend=(0, -0.7, 0), local=True)))
# Speed, and feathers off its wings.
Q = lambda d: tuple(v * Z for v in d)
S.rush((-0.08, 0.06), (0.10, 0.20), 6, 0.10, '#bfe6ff', d=Q((15, 11)), seed=2)
S.rush((0.02, -0.16), (0.24, 0.05), 5, 0.07, '#ffd0ea', d=Q((17, 13)), seed=3)
S.rush((1.10, 1.06), (0.98, 0.70), 5, 0.06, '#ffd9b0', d=Q((14, 11)), seed=4)
fm, _, fb = shader('feather'); put(fb, color=hexc('#ffffff'), rough=0.5, sheen=0.4, glow=hexc('#dff0ff'), power=0.30)
ft, _, tb = shader('feather'); put(tb, color=hexc('#8fb4ff'), rough=0.3, coat=0.4, glow=hexc('#6f9cff'), power=0.25)
feathers([(on(x, y, d), s_ * Z) for x, y, d, s_ in ((0.628, 0.075, 7.5, 0.46), (0.958, 0.060, 7.5, 0.42), (0.672, 0.735, 6.6, 0.40), (0.480, 0.055, 9.5, 0.44), (0.742, 0.865, 6.0, 0.36), (0.455, 0.930, 6.0, 0.36), (0.030, 0.235, 9, 0.42), (0.978, 0.36, 7.6, 0.34), (0.405, 0.055, 9, 0.30))], fm, ft, 9, S.cam)
# Light: warm from the front, moonlight behind, and the cocoon itself.
world([(-1, hexc('#3a5aa8')), (0, hexc('#5aa8e8')), (0.3, hexc('#4a78d8')), (1, hexc('#24409c'))], 0.62)
area(S.cam + Vector((-6, -3, 6)), (0, 0, 3.4), 6, 1250, (1, 0.95, 0.89))
area(S.cam + Vector((-3, -1, -3.5)), (0, 0, 3.0), 5, 330, (1, 0.86, 0.80))
sun((-0.15, -1, -0.65), 10, (1.0, 0.92, 0.76), 0.03)
area((9, 5, 9), (0, 0, 4), 6, 2300, (0.45, 0.80, 1.0)); area((-10, 5, 5), (0, 0, 4), 5, 1700, (0.45, 0.80, 1.0))
for l in (point(EGG, 900, (1.0, 0.90, 0.72), 1.0), point(EGG - S.f * 1.6 + S.u * 0.2, 110, (1.0, 0.93, 0.80), 0.6)):
    only(l, [p.root for p in P])
for l in (area(EGG - S.f * 5 + S.r * -3 + S.u * 4, EGG, 2.5, 170, (1, 0.95, 0.88)), area(EGG - S.f * 4 + S.r * 4 - S.u * 3, EGG, 2.5, 150, (1, 0.80, 0.50))):
    only(l, [egg])
S.finish('chase_' + name, w, h, spp, crop, [(0, '#1a2e8a'), (0.5, '#2a70d8'), (1, '#50c0f0')])

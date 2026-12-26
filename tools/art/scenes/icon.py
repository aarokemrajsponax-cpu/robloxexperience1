"""The icon: the hero's face, cheek to cheek with the crowned cocoon, and everybody's hands coming in.
python icon.py name w h spp [face]"""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from shot import *
FACE = 'wink'
if '--face' in sys.argv:
    i = sys.argv.index('--face'); FACE = sys.argv[i + 1]; del sys.argv[i:i + 2]
name, w, h, spp, crop = options('icon', 512, 512)
fresh(); kitbox()
S = Shot((0, -8, 2.6), (0, 0, 3.0), 42, 0, 1.0)
on, way = S.on, S.way
EGG = on(0.728, 0.690, 4.35); SIZE = 0.462
M = Matrix((S.r, S.f, S.u)).transposed().to_4x4()
egg = cocoon('Legendary', Matrix.Translation(EGG) @ M @ Matrix.Rotation(0.20, 4, 'Y') @ Matrix.Rotation(0.16, 4, 'X') @ Matrix.Rotation(0.2, 4, 'Z') @ Matrix.Scale(SIZE, 4), without=('Star', 'Halo', 'Bead'))
def by(x, y, z):
    """From the middle of the cocoon: right, up, toward us."""
    return EGG + S.r * x + S.u * y - S.f * z
P = []
P.append(S.leap(hero, on(0.345, 0.650, 5.25), (-0.10, 1, 0.02), (0.10, 0.0, 1), FACE, look=S.cam + S.r * 0.35, up=(-0.13, 1, 0),
    armL=dict(to=by(0.74, -0.52, 0.40), bend=(0.9, -0.5, -0.5), palm=(-0.85, 0.1, -0.45), hand_at=(-0.25, 0.9, 0.3), curl=[0.35, 0.4, 0.45, 0.5], spread=0.6, thumb=0.7, hand=0.70),
    armR=dict(to=by(-0.62, -0.92, 0.72), bend=(-0.6, -0.6, 0.0), palm=(0.45, 0.6, -0.6), hand_at=(0.85, 0.45, 0.1), curl=[0.35, 0.4, 0.45, 0.5], spread=0.6, thumb=0.7, hand=0.70), wind=(-0.1, 0.2, 0.25)))
def grab(x, y, d, **k):
    q = dict(to=on(x, y, d), curl=0.32, spread=0.95, thumb=1)
    q.update(k); return q
# Hands from the edges.
P.append(S.leap(red, on(1.30, -0.40, 6.9), (-0.65, -0.6, 0.4), (-0.4, -0.4, 0.8), 'whoop', armR=grab(0.868, 0.178, 5.45, bend=(0.05, 0.05, 0.1), palm=(-0.55, -0.70, 0.45), hand_at=(-0.64, -0.76, 0.12), curl=0.38, hand=0.74, thick=0.78, start=(0, 0, -1))))
world([(-1, hexc('#5a3aa8')), (0, hexc('#c890e8')), (0.3, hexc('#9a78f0')), (1, hexc('#4a3cc0'))], 0.7)
area(S.cam + Vector((-5, -3, 5)), (0, 0, 3), 5, 900, (1, 0.96, 0.91))
sun((0.35, -1, -0.8), 9, (1, 0.80, 0.58), 0.03); sun((-0.6, -1, -0.35), 2.2, (0.75, 0.92, 1.0), 0.05)
for l in (point(EGG, 420, (1, 0.62, 0.18), 0.9), point(EGG - S.f * 1.7, 45, (1, 0.72, 0.30), 0.6)):
    only(l, [p.root for p in P])
for l in (area(EGG + S.r * -3 + S.u * 3.5 - S.f * 5, EGG, 2.0, 170, (1, 0.90, 0.66)), area(EGG + S.r * 3.5 - S.u * 3 - S.f * 4, EGG, 2.5, 200, (1, 0.62, 0.30)), area(EGG + S.r * 2.5 + S.u * 2.5 - S.f * 4.5, EGG, 0.6, 60, (1, 0.96, 0.88))):
    only(l, [egg])
S.finish('icon_' + name, w, h, spp, crop, [(0, '#5a2fd0'), (0.5, '#8a4cf0'), (1, '#5a2fd0')])

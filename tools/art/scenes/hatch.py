"""The hatch: an Ember Dragon bursting out of its Mythic cocoon, and two friends who can't believe it."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from shot import *
name, w, h, spp, crop = options('hatch')
fresh(); kitbox()
S = Shot((0, -8, 1.6), (0, 0, 3.8), 21, -3)
on = S.on
M = Matrix((S.r, S.f, S.u)).transposed().to_4x4()
FLOOR = ('Pool', 'Ring', 'Aura')
def pet(which, x, y, d, high, turn=0.0, lean=0.0, nod=0.0, without=()):
    """A pet with its middle at that place in the picture, `high` studs tall, looking at the camera."""
    o = kit('pet', which, skip=lambda p: p[0] in FLOOR or p[0] in without); bpy.context.view_layer.update()
    pts = [c.matrix_world @ Vector(q) for c in o.children for q in c.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)])
    o.matrix_world = Matrix.Translation(on(x, y, d)) @ M @ Matrix.Rotation(lean, 4, 'Y') @ Matrix.Rotation(nod, 4, 'X') @ Matrix.Rotation(math.pi + turn, 4, 'Z') @ Matrix.Scale(high / (hi.z - lo.z), 4) @ Matrix.Translation(-(lo + hi) / 2)
    return o
# The cocoon: its scales, up to where it burst.
D = 7.2
NEST = on(0.500, 0.930, D + 0.1)
CUT = 0.55
def burst(n_, k, mid):
    return 'gone' if mid.z > CUT or n_ in ('Core', 'Horn') else None
egg = cocoon('Mythic', Matrix.Translation(NEST) @ M @ Matrix.Rotation(0.10, 4, 'Y') @ Matrix.Rotation(-0.20, 4, 'X') @ Matrix.Scale(1.22, 4), without=('Star', 'Core'), move=burst, power=0.55)
dragon = pet('dragon', 0.500, 0.465, D + 0.15, 5.3, 0.06, 0.03, 0.10, ('Ember', 'Spark', 'Mote', 'Aura'))
# (Its wings thrown wide, for the picture: in the game they fold to about its own width.)
bpy.context.view_layer.update()
wing = [o for o in dragon.children if o.name.split('.')[0] in ('Skin', 'Bone', 'Hook')]
mid = sum((o.matrix_local.to_translation() for o in wing), Vector()) / len(wing)
root = Vector((0, mid.y, mid.z - 0.25))
for o in wing: o.matrix_local = Matrix.Translation(root) @ Matrix.Scale(1.55, 4) @ Matrix.Translation(-root) @ o.matrix_local
pup = pet('pup', 0.170, 0.340, 7.5, 1.6, 0.22, 0.06, 0.05)
P = []
P.append(S.leap(hero, on(0.150, 0.800, 7.6), (0.22, 1, 0.05), (0.40, 0.05, 1), 'starry_r', look=S.cam + S.r * 3.2 + S.u * 1.6, up=(0.10, 1, 0),
    armL=dict(to=on(0.300, 0.760, 6.7), bend=(0.35, -0.6, 0.2), palm=(0.7, 0.5, 0.5), hand_at=(0.6, 0.8, 0.1), curl=0.15, spread=1.0, thumb=1),
    armR=dict(to=on(0.020, 0.640, 7.0), bend=(-0.4, -0.4, 0.1), palm=(0.2, 0.1, 1), hand_at=(-0.2, 1, 0.05), curl=0.1, spread=1.0, thumb=1)))
P.append(S.leap(pink, on(0.855, 0.800, 7.8), (-0.22, 1, 0.05), (-0.40, 0.05, 1), 'whoop_l', look=S.cam - S.r * 3.2 + S.u * 1.6, up=(-0.10, 1, 0),
    armR=dict(to=on(0.700, 0.760, 6.9), bend=(-0.35, -0.6, 0.2), palm=(-0.7, 0.5, 0.5), hand_at=(-0.6, 0.8, 0.1), curl=0.15, spread=1.0, thumb=1),
    armL=dict(to=on(0.975, 0.560, 7.4), bend=(0.4, -0.4, 0.1), palm=(-0.2, 0.1, 1), hand_at=(0.2, 1, 0.05), curl=0.1, spread=1.0, thumb=1)))
world([(-1, hexc('#5a4a98')), (-0.05, hexc('#d8a8b0')), (0.15, hexc('#a48ad8')), (0.4, hexc('#6a68d8')), (1, hexc('#3a3fb0'))], 0.62)
area(S.cam + Vector((-6, -3, 6)), (0, 0, 3.4), 6, 1250, (1, 0.95, 0.89))
sun((0.25, -1, -0.65), 9, (1.0, 0.78, 0.52), 0.03)
area((9, 6, 9), (0, 0, 4), 6, 1700, (0.72, 0.62, 1.0)); area((-10, 6, 5), (0, 0, 4), 5, 1300, (0.72, 0.62, 1.0))
FIRE = on(0.500, 0.80, D)
only(point(FIRE, 420, (1.0, 0.42, 0.10), 0.9), [dragon] + [p.root for p in P], through=True)
point(FIRE, 60, (1.0, 0.42, 0.10), 0.6)
only(area(S.cam + Vector((3.5, 0, 5)), on(0.5, 0.4, D), 3, 500, (1, 0.9, 0.8)), [dragon])
S.finish('hatch_' + name, w, h, spp, crop, [(0, '#2f2596'), (0.45, '#6f56dc'), (0.8, '#e79cc0'), (1, '#ffd0a0')])

"""The icon: he's got the crowned cocoon, it's splitting with light, and they're right behind him.
python icon.py name w h spp"""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from shot import *
name, w, h, spp, crop = options('icon', 512, 512)
fresh(); kitbox()
S = Shot((0, -8, 2.4), (0, 0, 3.0), 36, 0, 1.0)
on, way = S.on, S.way
M = Matrix((S.r, S.f, S.u)).transposed().to_4x4()
L = dict(egg=(0.705, 0.660, 4.0), size=0.50, neck=(0.335, 0.682, 4.95), up=(-0.16, 1, 0), lean=(-0.12, 1, 0.1))
EGG = on(*L['egg']); Z = L['size'] / 0.462
HELD = Matrix.Translation(EGG) @ M @ Matrix.Rotation(0.16, 4, 'Y') @ Matrix.Rotation(0.14, 4, 'X') @ Matrix.Rotation(-0.25, 4, 'Z') @ Matrix.Scale(L['size'], 4)
def tidy(n, k, c):
    """No jewels on the side by his mouth."""
    if n in ('Jewel', 'Setting', 'Pearl', 'Glint'):
        v = HELD @ c - S.cam
        if 0.5 + v.dot(S.r) / v.dot(S.f) * S.lens / 36 < 0.56: return 'gone'
egg = cocoon('Legendary', HELD, 1.15, without=('Star', 'Halo', 'Bead'), move=tidy)
def by(x, y, z):
    return EGG + S.r * x * Z + S.u * y * Z - S.f * z * Z
def crack(lines, name='crack'):
    """A crack in it, full of light: each line is [(x, y, how wide)…] over the picture, laid on whatever is there."""
    bpy.context.view_layer.update(); g = bpy.context.evaluated_depsgraph_get()
    def hit(x, y):
        x, y = x + 0.005, y + 0.010
        d = (on(x, y, 1) - S.cam).normalized(); ok, p, *_ = bpy.context.scene.ray_cast(g, S.cam, d)
        return (p - S.cam).length if ok else None
    made = []
    for grow, off, mat in ((0.0075, 0.016, lit(hexc('#ff7a10'), 5)), (0.0, 0.034, lit(hexc('#fff0b8'), 13))):
        for line in lines:
            pts = []
            for (x0, y0, w0), (x1, y1, w1) in zip(line, line[1:]):
                for t in range(8):
                    t /= 8; pts.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, w0 + (w1 - w0) * t))
            pts.append(line[-1]); V = []; last = None
            for i, (x, y, wd) in enumerate(pts):
                a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
                dx, dy = b[0] - a[0], b[1] - a[1]; l = math.hypot(dx, dy) or 1; nx, ny = -dy / l, dx / l
                q = wd / 2 + grow * min(1, wd / 0.006 + 0.25); row = []
                for s_ in (-1, 0, 1):
                    u, v = x + nx * q * s_, y + ny * q * s_; z = hit(u, v); last = z or last
                    row.append(on(u + 0.005, v + 0.010, (z or last) - off))
                V.append(row)
            bm = bmesh.new(); V = [[bm.verts.new(c) for c in r] for r in V]
            for r0, r1 in zip(V, V[1:]):
                for k in (0, 1): bm.faces.new((r0[k], r0[k + 1], r1[k + 1], r1[k]))
            me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); made.append((me, mat))
    for me, mat in made: thing(me, mat, name)
crack([[(0.690, 0.428, 0.004), (0.728, 0.492, 0.016), (0.694, 0.545, 0.020), (0.764, 0.598, 0.024), (0.728, 0.655, 0.018), (0.768, 0.728, 0.003)],
           [(0.698, 0.546, 0.014), (0.655, 0.566, 0.010), (0.640, 0.612, 0.002)], [(0.758, 0.596, 0.015), (0.812, 0.578, 0.010), (0.838, 0.612, 0.002)], [(0.728, 0.492, 0.011), (0.778, 0.474, 0.008), (0.800, 0.440, 0.002)]])
def grab(x, y, d, **k):
    q = dict(to=on(x, y, d), curl=0.32, spread=0.95, thumb=1); q.update(k); return q
P = []
H = dict(curl=[0.35, 0.4, 0.45, 0.5], spread=0.6, thumb=0.7, hand=0.67)
P.append(S.leap(hero, on(*L['neck']), L['lean'], (0.05, 0.0, 1), 'loot', look=S.cam + S.r * 0.2, up=L['up'],
    armL=dict(to=by(0.86, -0.45, 0.30), bend=(0.9, -0.5, -0.3), palm=(-0.85, 0.1, -0.45), hand_at=(-0.25, 0.9, 0.3), **H),
    armR=dict(to=by(-0.90, -0.56, 0.56), bend=(-0.7, -0.95, -0.2), palm=(0.85, 0.1, -0.45), hand_at=(0.25, 0.9, 0.3), **H), wind=(-0.1, 0.3, 0.3)))
# Right behind him, a claw out for the crown.
P.append(S.leap(ninja, on(0.700, 0.318, 7.0), (0.0, 1, 0.3), (-0.2, -0.3, 1), 'ninja_l', look=S.cam - S.r * 1.0, up=(-0.18, 1, 0), armL=grab(0.985, 0.155, 5.3, thumb=0.35, bend=(0.9, 0.3, 0), palm=(-0.40, -0.40, 0.8), hand_at=(-0.45, -0.88, 0.15), curl=0.40, hand=0.92, thick=0.92), armR=dict(to=on(0.5, 0.75, 8), hand=0.8)))
rnd = random.Random(4)
# Bits of shell, off with a bang.
from styles import flat
from star import inlit
shell_ = inlit((1.0, 0.47, 0.06), (1.0, 0.80, 0.36), 0.40, 0.8, 0.2, 0.7, tint=(1.0, 0.84, 0.5))
for x, y, d, q in ((0.560, 0.930, 3.3, 0.12), (0.050, 0.640, 3.7, 0.13), (0.455, 0.075, 6.6, 0.20), (0.075, 0.120, 7.2, 0.22), (0.955, 0.900, 3.2, 0.13), (0.300, 0.045, 8.0, 0.16), (0.200, 0.935, 3.5, 0.09)):
    n = rnd.choice((4, 5)); t = rnd.uniform(0, 6)
    pts = [(math.cos(t + 6.283 * k / n) * q * rnd.uniform(0.6, 1.25), math.sin(t + 6.283 * k / n) * q * rnd.uniform(0.6, 1.25)) for k in range(n)]
    thing(flat(pts, q * 0.30, q * 0.07), shell_, 'chip', Matrix.Translation(on(x, y, d)) @ M @ Quaternion((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)), rnd.uniform(0.3, 0.9)).to_matrix().to_4x4() @ Matrix.Rotation(math.pi / 2, 4, 'X'))
# Light: little from the front, a lot from it, and hard edges from behind.
world([(-1, hexc('#3a1a88')), (0, hexc('#b060e0')), (0.3, hexc('#7a48e8')), (1, hexc('#2c1ca0'))], 0.55)
area(S.cam + Vector((-5, -3, 5)), (0, 0, 3), 5, 780, (1, 0.94, 0.90))
area(on(-0.45, 0.02, 13), on(0.4, 0.4, 6), 3, 1100, (0.25, 0.75, 1.0)); area(on(1.35, 0.10, 11), on(0.6, 0.4, 6), 3, 1000, (1.0, 0.30, 0.65))
sun((0.1, -1, -1.0), 5, (1, 0.72, 0.50), 0.03)
only(point(EGG, 1100, (1, 0.60, 0.16), 0.8), [P[0].root] + [p.root for p in P[2:]], through=True); only(point(EGG, 380, (1, 0.55, 0.14), 0.8), [P[1].root], through=True)
only(point(EGG - S.f * 0.9 + S.u * 0.5, 95, (1, 0.68, 0.24), 0.6), [p.root for p in P], through=True)
for l in (area(EGG + S.r * -3 + S.u * 3.5 - S.f * 5, EGG, 2.0, 170, (1, 0.90, 0.66)), area(EGG + S.r * 3.5 - S.u * 3 - S.f * 4, EGG, 2.5, 200, (1, 0.62, 0.30)), area(EGG + S.r * 2.5 + S.u * 2.5 - S.f * 4.5, EGG, 0.6, 60, (1, 0.96, 0.88))):
    only(l, [egg])
S.finish('icon_' + name, w, h, spp, crop, [(0, '#3a1fb0'), (0.5, '#b03cf0'), (1, '#ff7a4a')])

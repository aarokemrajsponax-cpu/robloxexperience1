"""The badges: a round medal each, gold round enamel, with somebody (or something) from the game standing out of it.
python badge.py welcome|pet|arena|vespera|buzzer|shiny|pets|star|secret|justice|fire size spp   ->  out/badge_<which>.exr, and out/badge_<which>_medal.exr with nobody on it"""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
which, size, spp = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); sys.argv = sys.argv[:1]
from shot import *
from star import inlit
from styles import flat
fresh(); kitbox()
D = 14.0
S = Shot((0, -D, 0), (0, 0, 0), 36 * D / 6, 0, 1.0) # six studs across, at the medal
on = S.on
# (enamel, its darker beams, its edge)
COLOURS = {'welcome': ('#56bbff', '#2e97f2', '#1450b4'), 'pet': ('#ffa3bd', '#fb7ea3', '#bf3470'), 'arena': ('#8f56f4', '#6c30dc', '#34108a'),
    'vespera': ('#3fdcc0', '#17b39c', '#0a5f63'), 'buzzer': ('#ffa23a', '#fb7f16', '#a83c08'), 'shiny': ('#3d63e6', '#2546c4', '#101f70'),
    'pets': ('#7fdc55', '#55bd35', '#1f6a20'), 'star': ('#ff6a60', '#ec4143', '#8c1530'), 'secret': ('#4a3a78', '#33265a', '#140c2c'),
    'justice': ('#ffd34e', '#fbb51c', '#b06a06'), 'fire': ('#5a3aa8', '#43268c', '#1e0f4c')}
light_, dark_, edge_ = (hexc(c) for c in COLOURS[which])
def spun(profile, name, n=160):
    """A shape turned about the way we look: profile [(from the middle, toward us)…]."""
    bm = bmesh.new(); rows = []
    for k in range(n):
        a = 2 * math.pi * k / n; rows.append([bm.verts.new((r * math.cos(a), -z, r * math.sin(a))) for r, z in profile])
    for k in range(n):
        p, q = rows[k], rows[(k + 1) % n]
        for i in range(len(profile) - 1): bm.faces.new((p[i], q[i], q[i + 1], p[i + 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(bm, name, math.radians(50))
def arcs(cx, cz, r, a0, a1, n=10):
    return [(cx + r * math.cos(a0 + (a1 - a0) * t / n), cz + r * math.sin(a0 + (a1 - a0) * t / n)) for t in range(n + 1)]
gold = goldy(0.20); pale = goldy(0.12, (1.0, 0.82, 0.46))
enamel, beam, deep = plastic(light_, 0.22, 0.9, name='enamel'), plastic(dark_, 0.24, 0.9, name='beam'), plastic(edge_, 0.25, 0.8, name='edge')
R = 2.93
medal = empty('medal'); add = lambda me, mat: thing(me, mat, 'medal', None, medal)
# The rim: a fat round band, a groove of dark enamel, a thin bright one inside.
add(spun([(R, -0.3)] + arcs(R - 0.17, 0.10, 0.17, 0, math.pi, 16) + [(R - 0.34, -0.3)], 'rim'), gold)
add(spun([(R - 0.30, 0.02), (R - 0.52, 0.02)], 'groove'), deep)
add(spun([(R - 0.47, -0.2)] + arcs(R - 0.53, 0.06, 0.06, 0, math.pi, 12) + [(R - 0.59, -0.2)], 'inner'), pale)
# Pearls of gold set all the way round the groove.
for k in range(32):
    a = 2 * math.pi * (k + 0.5) / 32
    add(sphere(20, 12), pale).matrix_local = Matrix.Translation((math.cos(a) * (R - 0.405), -0.03, math.sin(a) * (R - 0.405))) @ Matrix.Diagonal((0.15, 0.13, 0.15, 1))
# The dish, a little hollow, with beams laid in it.
r0 = R - 0.55
add(spun([(0.0005, -0.32), (0.8, -0.30), (1.5, -0.24), (2.05, -0.14), (r0, 0.0)], 'dish'), enamel)
B = 14
def dish_z(r): return -0.32 + 0.32 * (r / r0) ** 2.6
for k in range(B):
    bm = bmesh.new(); rows = []
    for i in range(16):
        r = 0.12 + (r0 - 0.14) * i / 15; row = []
        for j in range(7):
            a = 2 * math.pi * (k + 0.25 + 0.5 * j / 6) / B
            row.append(bm.verts.new((r * math.sin(a), -dish_z(r) - 0.035, r * math.cos(a))))
        rows.append(row)
    for p, q in zip(rows, rows[1:]):
        for j in range(6): bm.faces.new((p[j], p[j + 1], q[j + 1], q[j]))
    add(finish(bm, 'beam', math.radians(50)), beam)
def bit(me, mat, x, y, d, turn=0.0, tip=(0, 0)):
    return thing(me, mat, 'bit', Matrix.Translation(on(x, y, d)) @ Matrix.Rotation(turn, 4, 'Y') @ Matrix.Rotation(tip[0], 4, 'X') @ Matrix.Rotation(tip[1], 4, 'Z'))
def stars(places, mat=None):
    for x, y, q, t in places: bit(flat(star(q, 0.52), q * 0.42, q * 0.16), mat or sunny, x, y, D - 0.35, t, (0.15, 0.25))
def put_in(kind, name, x, y, d, high, turn, lean=0.0):
    """Something of the game's, its middle at that place in the picture, `high` studs tall."""
    o = kit(kind, name, skip=lambda p: p[0] in ('Pool', 'Ring')); bpy.context.view_layer.update() # (nothing lying on the floor)
    pts = [c.matrix_world @ Vector(q) for c in o.children for q in c.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)])
    o.matrix_world = Matrix.Translation(on(x, y, d)) @ Matrix.Rotation(lean, 4, 'Y') @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Scale(high / (hi.z - lo.z), 4) @ Matrix.Translation(-(lo + hi) / 2)
    return o
sunny = inlit((1.0, 0.62, 0.08), (1.0, 0.86, 0.45), 0.35, 0.0, 0.2, 0.5, tint=(1.0, 0.9, 0.6))
if which == 'welcome':
    # Hello!
    neck = on(0.430, 0.705, 12.8); H = dict(curl=0.06, spread=1.0, thumb=1.0, hand=0.90)
    P = S.leap(hero, neck, (-0.03, 1, 0.02), (0.06, 0.05, 1), 'whoop', look=S.cam + S.r * 0.6 + S.u * 0.3, up=(-0.12, 1, 0),
        armL=dict(to=on(0.758, 0.512, 12.3), bend=(0.50, -0.55, 0.0), palm=(0, 0.05, 1), hand_at=(0.16, 1, 0.05), **H), armR=dict(to=on(0.03, 1.02, 12.4), bend=(-0.4, 0, 0)), wind=(-0.1, 0.1, 0.1))
    stars([(0.165, 0.325, 0.24, 0.3), (0.262, 0.190, 0.15, -0.3), (0.640, 0.175, 0.17, 0.2)])
elif which == 'pet':
    pup = kit('pet', 'pup'); bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in pup.children for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)]); print('pup', lo, hi)
    k = 3.5 / (hi.z - lo.z); mid = (lo + hi) / 2
    pup.matrix_world = Matrix.Translation(on(0.5, 0.500, 12.4)) @ Matrix.Rotation(math.pi - 0.16, 4, 'Z') @ Matrix.Rotation(-0.06, 4, 'X') @ Matrix.Scale(k, 4) @ Matrix.Translation(-mid)
    # The shell it came out of.
    n = 90; bm = bmesh.new(); rows = []; rnd = random.Random(5); teeth = 11; up = [rnd.uniform(0.75, 1.15) for _ in range(teeth)]
    for a_ in range(n):
        a = 2 * math.pi * a_ / n; f = a_ / n * teeth; t = f % 1; top = (1 - abs(t * 2 - 1)) * 0.42 * up[int(f)]; row = []
        for i in range(15):
            v = i / 14; z = -1.28 + (1.28 + top) * v; r = 1.62 * math.sqrt(max(0.0, 1 - min(1, (abs(min(z, 0)) / 1.30)) ** 2.2)) * (1 - 0.10 * max(z, 0)); row.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
        rows.append(row)
    for p, q in zip(rows, rows[1:] + rows[:1]):
        for i in range(14): bm.faces.new((p[i], q[i], q[i + 1], p[i + 1]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    sh = thing(finish(bm, 'shell', math.radians(60)), inlit((1.0, 0.86, 0.66), (1.0, 0.74, 0.44), 0.10, 0.0, 0.25, 0.35), 'shell', Matrix.Translation(on(0.5, 0.735, 12.4)) @ Matrix.Rotation(0.10, 4, 'X'))
    m = sh.modifiers.new('t', 'SOLIDIFY'); m.thickness = 0.12; m.offset = -1; b = sh.modifiers.new('b', 'BEVEL'); b.width = 0.03; b.segments = 3
    red_ = plastic(hexc('#ff2f5e'), 0.2, 0.9, name='heart')
    for x, y, q, t in ((0.185, 0.335, 0.40, -0.25), (0.822, 0.318, 0.33, 0.25), (0.745, 0.195, 0.21, 0.1)): bit(flat(heart(q), q * 0.5, q * 0.18), red_, x, y, D - 0.5, t)
elif which == 'buzzer':
    # A hand on somebody else's cocoon, and the clock all but done.
    put_in('cocoon', 'Rare', 0.49, 0.640, 12.4, 2.9, math.pi - 0.2, -0.10)
    put_in('icon', 'Grab', 0.620, 0.345, 11.6, 2.3, 0.35, math.pi + 0.40)
    put_in('icon', 'Time', 0.250, 0.345, 12.3, 1.75, math.pi + 0.10, -0.14)
    point(on(0.47, 0.5, 13.0), 60, (0.5, 0.8, 1.0), 0.6)
elif which == 'shiny':
    put_in('golden', 'fox', 0.5, 0.525, 12.3, 3.75, math.pi - 0.16)
    stars([(0.190, 0.300, 0.24, 0.3), (0.815, 0.270, 0.20, -0.2), (0.865, 0.560, 0.13, 0.1)], plain((255, 250, 226), 'Neon', 0, 0, glow=2.0))
elif which == 'pets':
    put_in('pet', 'penguin', 0.275, 0.545, 12.9, 2.45, math.pi - 0.40)
    put_in('pet', 'panda', 0.710, 0.530, 12.9, 2.55, math.pi + 0.40)
    put_in('pet', 'pup', 0.5, 0.640, 12.0, 2.15, math.pi)
elif which == 'star':
    for q, d, m in ((2.02, 13.1, plastic(hexc('#fff3d0'), 0.2, 0.9, name='edge')), (1.72, 12.7, sunny)):
        bit(flat(star(q, 0.56), q * 0.52, q * 0.20), m, 0.5, 0.515, d, 0.0, (0.10, 0.16))
    bit(flat(star(0.86, 0.56), 0.45, 0.17), inlit((1.0, 0.80, 0.25), (1.0, 0.95, 0.7), 0.5, 0.0, 0.2, 0.6), 0.5, 0.515, 12.25, 0.0, (0.10, 0.16))
elif which == 'secret':
    put_in('cocoon', 'Secret', 0.5, 0.500, 12.2, 3.75, math.pi - 0.12)
    point(on(0.5, 0.45, 13.2), 220, (0.62, 0.30, 1.0), 0.8)
    stars([(0.185, 0.330, 0.17, 0.3), (0.822, 0.300, 0.22, -0.2), (0.850, 0.600, 0.13, 0.1)], plain((206, 160, 255), 'Neon', 0, 0, glow=2.4))
elif which == 'justice':
    # The thief, caught, and what he took.
    put_in('pet', 'raccoon', 0.545, 0.500, 12.7, 3.7, math.pi - 0.30)
    put_in('cocoon', 'Common', 0.245, 0.655, 11.9, 1.75, math.pi, 0.14)
    stars([(0.205, 0.300, 0.20, 0.3), (0.330, 0.175, 0.13, -0.2)], plain((255, 252, 236), 'Neon', 0, 0, glow=1.6))
elif which == 'fire':
    # A bat in a fire that isn't going out.
    def flame(q):
        half = [(0.0, 1.30), (0.16, 0.98), (0.40, 0.66), (0.52, 0.34), (0.58, 0.62), (0.80, 0.24), (0.86, -0.18), (0.76, -0.58), (0.48, -0.86), (0.0, -0.98)]
        other = [(-0.42, -0.88), (-0.74, -0.60), (-0.88, -0.18), (-0.80, 0.20), (-0.66, 0.66), (-0.48, 0.30), (-0.34, 0.62), (-0.18, 0.86)]
        points = half + other
        for _ in range(3): # (its corners rounded off)
            points = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for a, b in zip(points, points[1:] + points[:1]) for t in (0.25, 0.75)]
        return [(x * q, y * q) for x, y in points]
    for q, y, d, c, e, g in ((2.05, 0.52, 13.1, (1.0, 0.24, 0.05), (1.0, 0.42, 0.10), 0.5), (1.45, 0.60, 12.85, (1.0, 0.52, 0.06), (1.0, 0.72, 0.2), 0.7), (0.92, 0.68, 12.6, (1.0, 0.84, 0.3), (1.0, 0.95, 0.6), 0.9)):
        bit(flat(flame(q), q * 0.22, q * 0.09), inlit(c, e, g, 0.0, 0.2, 0.6), 0.5, y, d, 0.0, (0.06, 0.10))
    put_in('weapon', 'Bat', 0.5, 0.515, 11.7, 4.0, 0.35, 0.62)
    point(on(0.5, 0.6, 12.9), 160, (1.0, 0.5, 0.15), 0.8)
elif which == 'vespera':
    # The queen herself, wings wide behind her. (Her wings are their own size here: in the game they're four times as wide as she is.)
    parts = read('queen')['parts']
    def stand(near, name):
        root = empty(name)
        for p in parts:
            if abs(p[3][0] - near) < 40 and p[6] < 0.95: part(p, None, root, Matrix.Translation((-near, 0, 0)))
        return root
    face = Matrix.Rotation(math.pi, 4, 'Z')
    wings, queen = stand(100, 'wings'), stand(0, 'queen')
    wings.matrix_world = Matrix.Translation(on(0.5, 0.50, 13.45)) @ face @ Matrix.Scale(0.325, 4)
    queen.matrix_world = Matrix.Translation(on(0.5, 0.515, 12.4)) @ Matrix.Rotation(0.10, 4, 'Z') @ face @ Matrix.Scale(0.79, 4) @ Matrix.Translation((0, 0, -9.0))
else:
    for s in (-1, 1):
        w = kit('weapon', 'Bat'); bpy.context.view_layer.update()
        pts = [o.matrix_world @ Vector(c) for o in w.children for c in o.bound_box]
        lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)]); print('bat', lo, hi)
        e = hi - lo; long_ = max(range(3), key=lambda i: e[i]); axis = Vector([1.0 if i == long_ else 0.0 for i in range(3)])
        w.matrix_world = Matrix.Translation(on(0.5, 0.490, 13.0 + 0.12 * s)) @ Matrix.Rotation(s * 0.80, 4, 'Y') @ axis.rotation_difference(Vector((0, 0, 1))).to_matrix().to_4x4() @ Matrix.Scale(4.75 / e[long_], 4) @ Matrix.Translation(-(lo + hi) / 2)
    egg = cocoon('Legendary', Matrix.Translation(on(0.5, 0.560, 11.9)) @ Matrix.Rotation(0.10, 4, 'X') @ Matrix.Rotation(0.0, 4, 'Z') @ Matrix.Scale(0.53, 4), 1.25, without=('Star', 'Halo', 'Bead'))
    stars([(0.5, 0.175, 0.24, 0.0), (0.150, 0.500, 0.17, 0.25), (0.850, 0.500, 0.17, -0.25)])
    # Light from it, on what's behind.
    point(on(0.5, 0.5, 13.0), 60, (1, 0.7, 0.3), 0.6)
# Soft and bright from above, a cool edge, a warm one.
world([(-1, hexc('#5a4a80')), (0, hexc('#cfc4e8')), (0.4, hexc('#ffffff')), (1, hexc('#fff2e0'))], 0.55)
area((-5, -11, 8), (0, 0, 0), 4, 1350, (1, 0.96, 0.90)); area((7, -7, 2), (0, 0, 0), 3, 420, (0.86, 0.92, 1.0)); area((0, -10, -7), (0, 0, 0), 4, 160, (1, 0.8, 0.7))
area((-4.5, -0.6, 4), (0, -1.6, 0), 1.6, 260, (0.75, 0.9, 1.0)); area((4.5, -0.6, 3.5), (0, -1.6, 0), 1.6, 260, (1.0, 0.82, 0.6))
S.camera()
O_ = __file__.rsplit('/', 2)[0] + '/out/badge_' + which
render(None, size, size, spp, clear=True, exr=O_ + '.exr')
for o in bpy.context.scene.objects:
    if o.type == 'MESH' and o.parent is not medal: o.hide_render = True
render(None, size, size, max(8, spp // 2), clear=True, exr=O_ + '_medal.exr')
print('done', round(time.time() - T0, 1))

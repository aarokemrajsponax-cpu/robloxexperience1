"""Hair, hats and clothes for people.py, and who's who."""
from people import *
import random

# Bits ---------------------------------------------------------------------------------------------------
def flat(points, deep, r=0.03, name='flat', seg=3):
    """A flat shape (points in x, z), as thick as `deep`, facing -y."""
    bm = bmesh.new()
    a = [bm.verts.new((x, -deep / 2, z)) for x, z in points]; b = [bm.verts.new((x, deep / 2, z)) for x, z in points]
    bm.faces.new(a); bm.faces.new(b[::-1])
    n = len(a)
    for i in range(n):
        bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if r:
        bmesh.ops.bevel(bm, geom=[e for e in bm.edges], offset=r, segments=seg, profile=0.5, affect='EDGES', clamp_overlap=True)
    return finish(bm, name, math.radians(35))
def star(r, inner=0.5, n=5):
    return [(math.sin(math.pi * k / n) * (r if k % 2 == 0 else r * inner), math.cos(math.pi * k / n) * (r if k % 2 == 0 else r * inner)) for k in range(2 * n)]
def bolt(s):
    return [(x * s, z * s) for x, z in ((0.12, 1.0), (-0.55, -0.12), (-0.08, -0.12), (-0.22, -1.0), (0.55, 0.22), (0.06, 0.22), (0.42, 1.0))]
def heart(s, n=28):
    out = []
    for k in range(n):
        t = 2 * math.pi * k / n
        out.append((s * 0.062 * 16 * math.sin(t) ** 3, s * 0.062 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t) + 2)))
    return out
def ring_mesh(across, thick, n=64, m=16, squash=1.0, arc=(0, 2 * math.pi)):
    bm = bmesh.new()
    full = abs(arc[1] - arc[0] - 2 * math.pi) < 1e-6
    rings = []
    for i in range(n if full else n + 1):
        a = arc[0] + (arc[1] - arc[0]) * i / n
        c = Vector((math.cos(a), math.sin(a), 0))
        rings.append([bm.verts.new(c * (across / 2 + thick / 2 * math.cos(2 * math.pi * j / m)) + Vector((0, 0, thick / 2 * squash * math.sin(2 * math.pi * j / m)))) for j in range(m)])
    for i in range(n):
        A, B = rings[i], rings[(i + 1) % len(rings)]
        for j in range(m):
            bm.faces.new((A[j], B[j], B[(j + 1) % m], A[(j + 1) % m]))
    if not full:
        bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(bm, 'ring', math.radians(60))
def shell(grow, keep, thick=0.06, name='shell', nn=2.5):
    """Part of a shape round the head: keep(az, z) says which."""
    me = skull(grow, name, nn=nn)
    bm = bmesh.new(); bm.from_mesh(me)
    gone = []
    for f in bm.faces:
        c = f.calc_center_median()
        if not keep(math.degrees(math.atan2(c.x, -c.y)), c.z):
            gone.append(f)
    bmesh.ops.delete(bm, geom=gone, context='FACES')
    lay = bm.loops.layers.uv.active
    for f in bm.faces:
        for l in f.loops:
            l[lay].uv = (0.5, 0.12)
    if thick:
        g = bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=thick)
    return finish(bm, name, math.radians(60))

# Hair ---------------------------------------------------------------------------------------------------
class Hair:
    def __init__(self, p, mat, wind=(0, 0, 0)):
        """wind: which way loose ends blow, in the world."""
        self.p, self.mat = p, mat
        w = Vector(wind)
        self.wind = (p.H.to_3x3().inverted() @ w); self.wind = p.hm.to_3x3().inverted() @ self.wind if w.length else w
    def scalp(self, line=0.36, nape=-0.45, side=70):
        self.p.on(shell(0.05, lambda az, z: z > line if abs(az) < side else z > nape + (0.35 if abs(az) < 100 else 0), 0), self.mat)
    def lock(self, az, el, tip, lift=0.12, w=0.5, th=0.2, mid=None, blow=1.0, end=2.0, edge=1.5, root=0.8):
        a, na = on_head(az, el, 0.0)
        b = on_head(*tip)[0] if len(tip) == 3 and abs(tip[0]) + abs(tip[1]) > 3 else Vector(tip[:3])
        if mid is None:
            m = (a + b) / 2
            d = Vector((m.x / HEAD[0], m.y / HEAD[1], m.z / HEAD[2])).normalized()
            m = m + d * lift
        else:
            m = on_head(*mid)[0]
        pts = through([a - na * 0.05, a + na * 0.02, m, b], 10)
        pts = even(pts, 22)
        n = len(pts) - 1
        pts = [q + self.wind * blow * (i / n) ** 2 for i, q in enumerate(pts)]
        self.p.on(lock(pts, w, th, na, tip=end, edge=edge, root=root, raw=True), self.mat)
    def tail(self, base, line, w=0.5, th=0.3, strands=7, wave=0.12, seed=1, spread=0.2, out=(0, 0, 1), end=2.2):
        """A bunch of long hair along a line of points (head space), a few locks twisted together."""
        rnd = random.Random(seed)
        main = even(through([Vector(q) for q in line], 12), 30)
        F = frames(main, out)
        n = len(main) - 1
        for k in range(strands):
            a = 2 * math.pi * k / strands + rnd.random()
            r = spread * (0.0 if k == 0 else 0.6 + 0.6 * rnd.random())
            stop = 1.0 if k == 0 else 0.72 + 0.28 * rnd.random()
            pts = []
            for i, q in enumerate(main):
                t = i / n
                g = r * (math.sin(math.pi * min(1, t * 1.25 + 0.12)) * 0.9 + 0.25 * t)
                b = a + t * 1.7 + wave * math.sin(t * 6 + k)
                pts.append(q + F[i][1] * g * math.cos(b) + F[i][2] * g * math.sin(b) + self.wind * t * t)
            pts = pts[:max(6, int((n + 1) * stop))]
            self.p.on(lock(even(pts, 30), w * (0.9 if k == 0 else 0.62 + 0.2 * rnd.random()), th * (1 if k == 0 else 0.7), F[0][2], tip=end, root=0.45, raw=True), self.mat)

def messy(p, mat, wind=(0, 0, 0)):
    """A thick, tousled mop, brows showing under the fringe."""
    h = Hair(p, mat, wind); h.scalp(0.5)
    # Behind and at the sides, low ones first.
    for az, z, w in ((-100, -0.5, 0.5), (100, -0.5, 0.5), (-128, -0.66, 0.58), (128, -0.66, 0.58), (-155, -0.74, 0.6), (155, -0.74, 0.6), (180, -0.78, 0.62)):
        h.lock(az, 42, (az, math.degrees(math.atan2(z, 0.75)), 0.2), 0.2, w, 0.26, end=2.6)
    for az in (-112, -140, -168, 168, 140, 112):
        h.lock(az, 60, (az * 1.02, -12, 0.3), 0.26, 0.56, 0.26, end=2.4)
    for s in (-1, 1):
        h.lock(s * 74, 46, (s * 82, -38, 0.1), 0.16, 0.42, 0.22, end=2.2, blow=0.3)
        h.lock(s * 64, 54, (s * 70, -12, 0.13), 0.2, 0.4, 0.2, end=2.0, blow=0.3)
        h.lock(s * 88, 48, (s * 98, -20, 0.24), 0.22, 0.5, 0.24, end=2.2, blow=0.6)
    # The fringe, swept to one side: a row behind, a row in front.
    for az, el, taz, tel, o, w in ((-60, 58, -60, 22, 0.08, 0.44), (-36, 64, -37, 29, 0.1, 0.5), (-12, 66, -12, 31, 0.1, 0.5), (12, 66, 12, 31, 0.1, 0.5), (36, 64, 37, 29, 0.1, 0.5), (60, 58, 60, 22, 0.08, 0.44)):
        h.lock(az, el, (taz, tel, o), 0.16, w, 0.2, end=2.4, blow=0.0)
    for az, el, taz, tel, o, w in ((-44, 68, -50, 17, 0.2, 0.52), (-24, 72, -36, 25, 0.26, 0.56), (-2, 74, -17, 19, 0.28, 0.62), (22, 74, 8, 27, 0.28, 0.56), (42, 70, 32, 20, 0.25, 0.56), (62, 64, 54, 14, 0.18, 0.46)):
        h.lock(az, el, (taz, tel, o), 0.3, w, 0.26, end=2.1, blow=0.12)
    # On top, all over the place.
    for az, el, tip, w in ((-30, 78, (-0.62, -0.42, 1.12), 0.5), (20, 80, (0.42, -0.62, 1.2), 0.5), (70, 74, (0.92, -0.02, 1.06), 0.5), (-80, 74, (-0.98, 0.16, 0.98), 0.5), (150, 76, (0.5, 0.72, 1.16), 0.54), (-150, 76, (-0.34, 0.8, 1.1), 0.54), (0, 88, (0.05, 0.1, 1.36), 0.5), (180, 70, (0.1, 1.08, 0.86), 0.54)):
        h.lock(az, el, tip, 0.14, w, 0.26, end=1.7)
def spiky(p, mat, wind=(0, 0, 0)):
    """Up and back, like it's always in the wind."""
    h = Hair(p, mat, wind); h.scalp(0.42)
    rnd = random.Random(4)
    for az in (-100, 100, -135, 135, 180, -160, 160):
        h.lock(az, 30, (az, -42, 0.2), 0.12, 0.5, 0.22, end=2.4)
    for s in (-1, 1):
        h.lock(s * 74, 40, (s * 80, -26, 0.08), 0.1, 0.34, 0.2)
    for ring, (el, n, r, up, w) in enumerate(((34, 9, 1.32, 0.42, 0.56), (54, 8, 1.2, 0.86, 0.6), (74, 6, 0.86, 1.3, 0.6))):
        for k in range(n):
            az = 360 * k / n + ring * 21
            a = math.radians(az)
            front = math.cos(a) # (1 at the face)
            if ring == 0 and front > 0.35:
                continue
            q = r * (1.0 + 0.12 * rnd.uniform(-1, 1))
            h.lock(az, el, (math.sin(a) * q, -math.cos(a) * q * 0.9 + 0.32, up + 0.12 * rnd.uniform(-1, 1) - max(0, -front) * 0.18), 0.1, w, 0.32, end=1.35, root=1.0)
    for az, el, taz, tel, o, w in ((-66, 46, -66, 2, 0.1, 0.4), (-44, 54, -46, 13, 0.12, 0.46), (-20, 58, -22, 15, 0.13, 0.48), (4, 58, 2, 14, 0.13, 0.48), (28, 58, 26, 15, 0.13, 0.48), (50, 52, 48, 12, 0.12, 0.44), (68, 44, 68, 2, 0.1, 0.4)):
        h.lock(az, el, (taz, tel, o), 0.16, w, 0.2, end=2.0)
    for az, el, tip, w in ((-52, 56, (-1.02, -0.92, 0.62), 0.5), (-28, 62, (-0.6, -1.2, 0.82), 0.54), (-4, 64, (-0.1, -1.34, 0.72), 0.56), (22, 62, (0.44, -1.24, 0.92), 0.54), (48, 58, (0.98, -0.96, 0.74), 0.5)):
        h.lock(az, el, tip, 0.22, w, 0.32, end=1.5, root=1.0)
def fringe(h, low=14, out=0.12):
    """A full, soft fringe with a parting."""
    for az, el, taz, tel, w in ((-66, 50, -68, -6, 0.36), (-48, 58, -52, low, 0.42), (-28, 62, -33, low + 3, 0.46), (-8, 64, -14, low + 1, 0.46), (12, 64, 6, low + 5, 0.46), (30, 62, 25, low + 1, 0.46), (48, 58, 46, low, 0.42), (66, 50, 66, -6, 0.36)):
        h.lock(az, el, (taz, tel, out), 0.24, w, 0.17, end=2.6)
def twintails(p, mat, tie, wind=(0, 0, 0), flow=((0.5, 0.5, 0.2), (1.2, 1.3, 0.2), (1.8, 2.2, -0.2)), flow_r=None):
    """Two long tails, up high, streaming out behind. flow: their line from the tie, for the left one (head space)."""
    h = Hair(p, mat, wind); h.scalp(0.36, -0.5, 66)
    fringe(h)
    for s in (-1, 1):
        h.lock(s * 74, 44, (s * 78, -52, 0.1), 0.12, 0.3, 0.17, end=2.2)
        # (Over the edges of what's underneath.)
        h.lock(s * 86, 34, (s * 90, -44, 0.13), 0.12, 0.42, 0.18, end=2.2)
        h.lock(s * 104, 26, (s * 104, -48, 0.10), 0.12, 0.46, 0.18, end=2.2)
    # (Combed back to the ties.)
    for s in (-1, 1):
        tie_at = Vector((s * 0.72, 0.28, 0.62))
        for az, el in ((s * 60, 62), (s * 85, 40), (s * 110, 20), (s * 135, 10), (s * 160, 30), (s * 30, 80), (s * 170, 62), (s * 92, 8)):
            a, na = on_head(az, el, 0.02)
            b = tie_at + (a - tie_at).normalized() * 0.1
            m = (a + b) / 2; m = m + Vector((m.x / HEAD[0], m.y / HEAD[1], m.z / HEAD[2])).normalized() * 0.1
            p.on(lock(even(through([a - na * 0.04, m, b]), 12), 0.44, 0.17, na, tip=9, raw=True), mat)
        d = Vector((s * 0.75, 0.3, 0.55)).normalized()
        q = d.to_track_quat('Z', 'Y').to_matrix().to_4x4(); q.translation = tie_at + d * 0.06
        p.on(ring_mesh(0.4, 0.22), tie, q)
        line = [tie_at - d * 0.1]
        for f in (flow if s == 1 or flow_r is None else flow_r):
            line.append(tie_at + (Vector((s * f[0], f[1], f[2])) if (s == 1 or flow_r is None) else Vector(f)))
        h.tail(None, line, 0.62, 0.34, 8, seed=3 + s, spread=0.27, out=d)
def puffs(p, mat, tie, seed=2):
    """Two round puffs of curls, and curls along the front."""
    rnd = random.Random(seed)
    h = Hair(p, mat); h.scalp(0.42, -0.5, 72)
    def curls(c, r, n, s):
        for k in range(n):
            y = 1 - 2 * (k + 0.5) / n; a = k * 2.39996
            d = Vector((math.cos(a) * math.sqrt(1 - y * y), math.sin(a) * math.sqrt(1 - y * y), y))
            z = s * rnd.uniform(0.85, 1.2)
            o = p.on(sphere(24, 12), mat, Matrix.Translation(c + d * r) @ Matrix.Diagonal((z, z, z * 0.92, 1)))
        p.on(sphere(24, 12), mat, Matrix.Translation(c) @ Matrix.Scale(r * 2.05, 4))
    for s in (-1, 1):
        curls(Vector((s * 0.74, 0.12, 0.92)), 0.46, 34, 0.34)
        q = Vector((s * 0.6, 0.1, 0.7)).normalized().to_track_quat('Z', 'Y').to_matrix().to_4x4(); q.translation = Vector((s * 0.52, 0.1, 0.66))
        p.on(ring_mesh(0.5, 0.17), tie, q)
    for row, (el, sz) in enumerate(((31, 0.27), (44, 0.31), (58, 0.33))):
        for az in range(-72 + row * 8, 73 - row * 8, 14):
            a, n = on_head(az, el + 5 * math.cos(math.radians(az * 1.3)), 0.03)
            p.on(sphere(24, 12), mat, Matrix.Translation(a) @ Matrix.Scale(sz * rnd.uniform(0.9, 1.15), 4))
    for az in (-86, 86, -104, 104):
        for el in (-6, 16, 34):
            a, n = on_head(az, el, 0.03)
            p.on(sphere(24, 12), mat, Matrix.Translation(a) @ Matrix.Scale(0.27, 4))
def short(p, mat, wind=(0, 0, 0), hat=True):
    """What shows under a cap."""
    h = Hair(p, mat, wind); h.scalp(0.4, -0.45, 70)
    for az in (-100, 100, -125, 125, 155, -155, 180):
        h.lock(az, 20, (az, -44, 0.17), 0.12, 0.5, 0.22, end=2.2)
    for s in (-1, 1):
        h.lock(s * 72, 34, (s * 78, -36, 0.08), 0.12, 0.36, 0.2)
        h.lock(s * 86, 30, (s * 92, -34, 0.14), 0.14, 0.4, 0.2)

# On the head --------------------------------------------------------------------------------------------
def cap(p, mat, brim, back=True, mark=None, tilt=0.0):
    """A baseball cap, on backwards."""
    e = Matrix.Rotation(tilt, 4, 'X')
    me = skull(0.12, 'cap', nn=2.3)
    bm = bmesh.new(); bm.from_mesh(me)
    s = 1 if back else -1
    # (Backwards, there's a gap over the forehead, with a strap under it.)
    gone = [f for f in bm.faces if (lambda c: c.z < 0.2 or (c.y * s < -0.35 and c.z < 0.62 and abs(c.x) < 0.4 * math.sqrt(max(0, 1 - ((c.z - 0.34) / 0.28) ** 2)) and c.z > 0.34))(f.calc_center_median())]
    bmesh.ops.delete(bm, geom=gone, context='FACES')
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.07)
    for v in bm.verts:
        if v.co.z > 0.2:
            v.co.z += (v.co.z - 0.2) * 0.16
    p.on(finish(bm, 'cap', math.radians(50)), mat, e)
    def at(x, z, out=0.13):
        q = Vector((x, -s * 1.0, z))
        n = 2.4; A, B = HEAD[0] / 2 + out, HEAD[1] / 2 + out
        y = B * max(0, 1 - abs(x / A) ** n) ** (1 / n)
        zz = z + max(0, z - 0.2) * 0.16
        top = HEAD[2] / 2 + out - 0.36
        if z > top - 0.36 + 0.36:
            k = min(1, (z - top) / 0.36); y *= math.sqrt(max(0.0, 1 - k * k * 0.75))
        return Vector((x, -s * y * -1 if not back else -y, zz))
    arch = [at(0.44 * math.cos(t), 0.33 + 0.31 * math.sin(t)) for t in [math.pi * k / 24 for k in range(25)]]
    p.on(tube(even(arch, 40), 0.1, 0.1, 0.045, front=(0, -1, 0), steps=36, seg=3, name='rim'), mat, e)
    p.on(tube(even([at(-0.62 + 1.24 * k / 20, 0.27, 0.12) for k in range(21)], 24), 0.17, 0.09, 0.03, front=(0, -1, 0), steps=20, seg=3, name='strap'), brim, e)
    p.on(sphere(24, 12), brim, e @ Matrix.Translation((0, 0, 0.99)) @ Matrix.Diagonal((0.2, 0.2, 0.12, 1)))
    # Its brim: a curved leaf.
    bm = bmesh.new(); n, m = 24, 8
    g = []
    for j in range(m + 1):
        row = []
        for i in range(n + 1):
            a = math.pi * i / n
            w = 0.88 - 0.02 * j; q = j / m
            x = math.cos(a) * w * (1 - 0.1 * q)
            y = s * (0.28 + math.sin(a) * (0.58 + 0.66 * q))
            row.append(bm.verts.new((x, y, 0.27 - 0.2 * q * q - 0.24 * (x / w) ** 2 * (0.3 + 0.7 * q))))
        g.append(row)
    for j in range(m):
        for i in range(n):
            bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.09)
    p.on(finish(bm, 'brim', math.radians(50)), brim, e)
def headphones(p, mat, glow, pad):
    """Over the top, a big cup on each ear."""
    p.on(ring_mesh(2.02, 0.2, arc=(0, math.pi), squash=1.7), mat, Matrix.Translation((0, 0.02, 0.0)) @ Matrix.Rotation(math.pi / 2, 4, 'X'))
    p.on(ring_mesh(1.84, 0.16, arc=(0.5, math.pi - 0.5), squash=2.0), pad, Matrix.Translation((0, 0.02, 0.02)) @ Matrix.Rotation(math.pi / 2, 4, 'X'))
    for s in (-1, 1):
        m = Matrix.Translation((s * 0.95, 0.02, -0.04)) @ Matrix.Rotation(s * math.pi / 2, 4, 'Y')
        p.on(drum(0.86, 0.34, 0.12), mat, m)
        p.on(drum(0.84, 0.2, 0.09), pad, Matrix.Translation((s * 0.79, 0.02, -0.04)) @ Matrix.Rotation(s * math.pi / 2, 4, 'Y'))
        p.on(ring_mesh(0.5, 0.075), glow, Matrix.Translation((s * 1.125, 0.02, -0.04)) @ Matrix.Rotation(s * math.pi / 2, 4, 'Y'))
def headband(p, mat, plate=None, tails=None, z=0.4, wind=(0, 0, 0)):
    p.on(shell(0.09, lambda az, q: z - 0.13 < q < z + 0.13, 0.05), mat)
    if plate:
        a, n = on_head(0, 28, 0.0)
        p.on(rounded(0.66, 0.1, 0.24, 0.04, 3), plate, Matrix.Translation((0, -HEAD[1] / 2 - 0.12, z)) @ Matrix.Rotation(0.05, 4, 'X'))
    if tails:
        h = Hair(p, mat, wind)
        p.on(sphere(24, 12), mat, Matrix.Translation((0, 0.88, z)) @ Matrix.Diagonal((0.3, 0.24, 0.28, 1)))
        for line, w in tails:
            q = even(through([Vector((0, 0.86, z))] + [Vector(v) for v in line], 12), 36)
            p.on(tube(q, w, 0.05, 0.02, front=(0, 0, 1), steps=34, seg=2, name='ribbon', size=lambda t: (0.7 + 0.5 * t, 1)), mat)
def ninja_hood(p, mat):
    """Everything but the eyes."""
    p.on(shell(0.06, lambda az, z: not (abs(az) < 64 and -0.2 < z - 0.0 < 0.44 - 0.0012 * abs(az)), 0.07), mat)
def frog(p, mat, pale, black, white, blush, up=0.2, back=0.14):
    """A bucket hat that's a frog."""
    lean = Matrix.Translation((0, 0.06, up)) @ Matrix.Rotation(-back, 4, 'X')
    put_on = p.on
    p = type('On', (), {'on': staticmethod(lambda me, m, at=None: put_on(me, m, lean @ (at or Matrix.Identity(4))))})
    me = skull(0.13, 'hat', nn=2.2)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z < 0.3], context='FACES')
    for v in bm.verts:
        v.co.z += (v.co.z - 0.3) * 0.22
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.08)
    p.on(finish(bm, 'hat', math.radians(50)), mat)
    bm = bmesh.new(); n = 64; g = []
    for j in range(7):
        q = j / 6
        g.append([bm.verts.new((math.cos(2 * math.pi * i / n) * (0.86 + 0.4 * q), math.sin(2 * math.pi * i / n) * (0.82 + 0.4 * q), 0.36 - 0.16 * q - 0.12 * q * q + 0.03 * math.sin(6 * math.pi * i / n) * q)) for i in range(n)])
    for j in range(6):
        for i in range(n):
            bm.faces.new((g[j][i], g[j][(i + 1) % n], g[j + 1][(i + 1) % n], g[j + 1][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.1)
    p.on(finish(bm, 'brim', math.radians(50)), mat)
    for s in (-1, 1):
        c = Vector((s * 0.5, -0.3, 1.04))
        p.on(sphere(), mat, Matrix.Translation(c) @ Matrix.Scale(0.58, 4))
        p.on(sphere(), white, Matrix.Translation(c + Vector((s * 0.02, -0.14, 0.03))) @ Matrix.Scale(0.42, 4))
        p.on(sphere(), black, Matrix.Translation(c + Vector((s * 0.02, -0.265, 0.04))) @ Matrix.Diagonal((0.26, 0.2, 0.28, 1)))
        p.on(sphere(), white, Matrix.Translation(c + Vector((s * 0.02 - 0.05, -0.355, 0.11))) @ Matrix.Scale(0.08, 4))
        p.on(sphere(), blush, Matrix.Translation(Vector((s * 0.52, -0.77, 0.66))) @ Matrix.Diagonal((0.2, 0.06, 0.12, 1)))
    p.on(tube(through([(-0.24, -0.86, 0.72), (-0.12, -0.9, 0.64), (0, -0.88, 0.68), (0.12, -0.9, 0.64), (0.24, -0.86, 0.72)], 8), 0.05, 0.05, 0.024, seg=3, name='smile'), black)
def cat_ears(p, mat, inner):
    for s in (-1, 1):
        for k, (sz, m) in enumerate(((1.0, mat), (0.62, inner))):
            pts = [(-0.3 * sz, 0), (0.3 * sz, 0), (0.05 * sz, 0.58 * sz)]
            p.on(flat(pts, 0.2 if k == 0 else 0.12, 0.05), m, Matrix.Translation((s * 0.5, -0.02 - 0.08 * k, 0.72 + 0.04 * k)) @ Matrix.Rotation(-s * 0.28, 4, 'Y'))

# Clothes ------------------------------------------------------------------------------------------------
def hoodie(p, mat, rib, cord, tip, mark=None, mark_mat=None, pocket=True):
    p.add(p.trunk(2.12, 1.16, (0.0, 1.0), 0.2, name='hoodie'), mat)
    p.add(p.trunk(2.16, 1.2, (0.02, 0.13), 0.2, round0=0.05, round1=0.05, steps=4, name='rib'), rib)
    # The hood, down behind the neck.
    c = p.on_chest(0, 0.3, 0.06)
    p.add(ring_mesh(1.3, 0.46, squash=0.9), mat, c @ Matrix.Rotation(-0.32, 4, 'X') @ Matrix.Diagonal((1.12, 0.96, 1, 1)))
    p.add(sphere(), mat, p.on_chest(0, 0.74, -0.24) @ Matrix.Rotation(0.35, 4, 'X') @ Matrix.Diagonal((1.62, 0.66, 1.05, 1)))
    if pocket:
        p.add(flat([(-0.62, -0.32), (0.62, -0.32), (0.62, -0.02), (0.4, 0.3), (-0.4, 0.3), (-0.62, -0.02)], 0.1, 0.04), mat, p.on_chest(0, -0.62, -1.46))
    for s in (-1, 1):
        a = p.on_chest(s * 0.27, -0.6, -0.16)
        p.add(tube(through([(0, 0, 0.04), (s * 0.03, -0.06, -0.2), (s * 0.05, -0.04, -0.5)], 8), 0.075, 0.075, 0.036, seg=3, name='cord'), cord, a)
        p.add(drum(0.1, 0.16, 0.03, 20), tip, a @ Matrix.Translation((s * 0.05, -0.04, -0.56)))
    if mark:
        p.add(flat(mark, 0.09, 0.03), mark_mat, p.on_chest(0, -0.61, -0.86))
def tee(p, mat, neck=None, mark=None, mark_mat=None, band=None):
    p.add(p.trunk(2.09, 1.13, (0.0, 1.0), 0.19, name='tee'), mat)
    if band:
        p.add(p.trunk(2.12, 1.16, (0.5, 0.68), 0.19, round0=0.02, round1=0.02, steps=4, name='band'), band)
    if neck:
        p.add(ring_mesh(1.06, 0.2, squash=0.8), neck, p.on_chest(0, 0, 0.0) @ Matrix.Diagonal((1.05, 0.86, 1, 1)))
    if mark:
        p.add(flat(mark, 0.09, 0.03), mark_mat, p.on_chest(0, -0.59, -0.92))
def jacket(p, mat, shirt, collar, trim, zip_mat):
    """Open at the front."""
    p.add(p.trunk(2.05, 1.08, (0.0, 1.0), 0.17, name='shirt'), shirt)
    me = p.trunk(2.18, 1.22, (0.03, 1.0), 0.2, name='jacket')
    bm = bmesh.new(); bm.from_mesh(me)
    F = [(q, f) for q, f in zip(even(p.spine, 60), p.tf)]
    gone = []
    for f in bm.faces:
        c = f.calc_center_median()
        q, (T, X, Y) = min(F, key=lambda e: (e[0] - c).length)
        t = (q - p.spine[0]).length / 2
        if (c - q).dot(Y) > 0.5 and abs((c - q).dot(X)) < 0.34 + 0.2 * t:
            gone.append(f)
    bmesh.ops.delete(bm, geom=gone, context='FACES')
    p.add(finish(bm, 'jacket', math.radians(50)), mat)
    p.add(p.trunk(2.22, 1.26, (0.03, 0.14), 0.2, round0=0.05, round1=0.05, steps=4, name='rib'), trim)
    p.add(ring_mesh(1.3, 0.3, arc=(-0.75, math.pi + 0.75), squash=1.5), collar, p.on_chest(0, 0.02, 0.06) @ Matrix.Rotation(-0.14, 4, 'X') @ Matrix.Diagonal((1.1, 0.96, 1, 1)))
def scarf(p, mat, tails, wind=(0, 0, 0)):
    p.add(ring_mesh(1.46, 0.5, squash=0.86), mat, p.on_chest(0, 0.02, 0.1) @ Matrix.Rotation(-0.1, 4, 'X') @ Matrix.Diagonal((1.02, 0.94, 1, 1)))
    p.add(ring_mesh(1.3, 0.42, squash=0.86), mat, p.on_chest(0.03, 0.0, 0.3) @ Matrix.Rotation(0.12, 4, 'Y') @ Matrix.Diagonal((1.02, 0.94, 1, 1)))
    w = p.H.to_3x3().inverted() @ Vector(wind)
    base = p.top + p.C3 @ Vector((0.2, 0.7, 0.1))
    for line, wide in tails:
        pts = [base - p.C3 @ Vector((0, 0.3, 0)), base] + [p.here(q) for q in line]
        p.add(tube(even(through(pts, 12), 50), wide, 0.09, 0.035, front=(0, 0, 1), steps=46, seg=3, name='scarf', size=lambda t: (0.66 + 0.5 * min(1, t * 1.6), 1)), mat)

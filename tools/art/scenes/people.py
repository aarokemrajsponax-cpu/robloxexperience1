"""The people in the pictures: blocky avatars built straight into their pose, arms and legs that bend,
hands that can grab, faces from faces.js. Each faces -y in their own space, up +z, their left +x."""
from rbx import *
FACES = os.path.join(HERE, '..', 'faces')
V3 = Vector

# Long shapes --------------------------------------------------------------------------------------------
def bez(a, b, c, d, n=28):
    a, b, c, d = map(Vector, (a, b, c, d))
    return [a * (1 - t) ** 3 + b * 3 * t * (1 - t) ** 2 + c * 3 * t * t * (1 - t) + d * t ** 3 for t in [k / n for k in range(n + 1)]]
def through(pts, n=10):
    """A smooth line through points (Catmull-Rom)."""
    p = [Vector(x) for x in pts]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        for k in range(n):
            t = k / n
            out.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(p[-2])
    return out
def even(path, n):
    """The same line in n equal steps."""
    d = [0.0]
    for a, b in zip(path, path[1:]):
        d.append(d[-1] + (b - a).length)
    out, j = [], 0
    for k in range(n + 1):
        s = d[-1] * k / n
        while j < len(d) - 2 and d[j + 1] < s:
            j += 1
        g = d[j + 1] - d[j]
        out.append(path[j].lerp(path[j + 1], 0 if g < 1e-9 else (s - d[j]) / g))
    return out
def length(path):
    return sum((b - a).length for a, b in zip(path, path[1:]))
def frames(path, front, end_front=None):
    """At each step: (along, side, front). `front` is where the shape's front looks at the start; if it
    must look somewhere else by the end, it turns evenly on the way."""
    n = len(path)
    T = []
    for i in range(n):
        a, b = path[max(0, i - 1)], path[min(n - 1, i + 1)]
        T.append((b - a).normalized())
    f = Vector(front)
    f = (f - T[0] * f.dot(T[0]))
    if f.length < 1e-4:
        f = T[0].orthogonal()
    f.normalize()
    F = [f]
    for i in range(1, n):
        q = T[i - 1].rotation_difference(T[i])
        f = q @ F[-1]
        f = (f - T[i] * f.dot(T[i])).normalized()
        F.append(f)
    if end_front is not None:
        e = Vector(end_front)
        e = e - T[-1] * e.dot(T[-1])
        if e.length > 1e-4:
            e.normalize()
            ang = math.atan2(F[-1].cross(e).dot(T[-1]), F[-1].dot(e))
            F = [Quaternion(T[i], ang * i / (n - 1)) @ F[i] for i in range(n)]
    return [(T[i], F[i].cross(T[i]).normalized() * -1, F[i]) for i in range(n)]
def section(w, d, r, seg=5):
    """A rounded box seen from its end: [(x, y)]."""
    r = min(r, w * 0.499, d * 0.499)
    out = []
    for cx, cy, a0 in ((w / 2 - r, d / 2 - r, 0), (-w / 2 + r, d / 2 - r, 90), (-w / 2 + r, -d / 2 + r, 180), (w / 2 - r, -d / 2 + r, 270)):
        for k in range(seg + 1):
            a = math.radians(a0 + 90 * k / seg)
            out.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return out
def skin_rings(rings, name, close=True, uv=None, sharp=None, flip=False):
    """Skins a list of rings of points."""
    bm = bmesh.new()
    lay = bm.loops.layers.uv.new('uv')
    V = [[bm.verts.new(p) for p in ring] for ring in rings]
    m = len(rings[0])
    for i in range(len(V) - 1):
        for k in range(m):
            q = (V[i][k], V[i][(k + 1) % m], V[i + 1][(k + 1) % m], V[i + 1][k])
            f = bm.faces.new(q)
            for l, (a, b) in zip(f.loops, ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k))):
                l[lay].uv = (b / m, uv[a] if uv else a / (len(V) - 1))
    if close:
        for end, ring in ((0, V[0][::-1]), (1, V[-1])):
            f = bm.faces.new(ring)
            for l in f.loops:
                l[lay].uv = (0.5, end)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(bm, name, sharp)
def tube(path, w, d, r=0.14, front=(0, -1, 0), end_front=None, steps=28, name='tube', size=None, round0=None, round1=None, seg=5, part=(0, 1), fr=None):
    """A box with soft edges that follows a line. size(t) -> (kw, kd) makes it thicker or thinner on the way.
    part: only this stretch of the line."""
    full = even(path, 60)
    F = fr or frames(full, front, end_front)
    L = length(full)
    t0, t1 = part
    r0 = r if round0 is None else round0
    r1 = r if round1 is None else round1
    span = (t1 - t0) * L
    ts = []
    for k in range(6):
        a = math.pi / 2 * k / 5
        ts.append((t0 * L + r0 * (1 - math.cos(a)), r0 * (1 - math.sin(a))))
    for k in range(1, steps):
        ts.append((t0 * L + r0 + (span - r0 - r1) * k / steps, 0))
    for k in range(6):
        a = math.pi / 2 * k / 5
        ts.append((t1 * L - r1 * (1 - math.sin(a)), r1 * (1 - math.cos(a))))
    rings, uv = [], []
    for s, inset in ts:
        x = max(0.0, min(1.0, s / L)) * 60
        i = min(59, int(x)); f = x - i
        p = full[i].lerp(full[i + 1], f)
        side = F[i][1].lerp(F[i + 1][1], f).normalized(); fr_ = F[i][2].lerp(F[i + 1][2], f).normalized()
        kw, kd = size(s / L) if size else (1, 1)
        rings.append([p + side * x_ + fr_ * y_ for x_, y_ in section(max(0.02 * w, w * kw - 2 * inset), max(0.02 * d, d * kd - 2 * inset), max(0.002, r - inset), seg)])
        uv.append(s / L)
    return skin_rings(rings, name, uv=uv, sharp=math.radians(60))
def lock(pts, w, th, out, tip=2.0, root=0.8, n=18, edge=1.5, name='lock', raw=False):
    """A lock of hair: wide and flat, pointed at the end. `out`: which way its flat side faces at the root."""
    path = pts if raw else even(through(pts), n)
    n = len(path) - 1
    F = frames(path, out)
    rings = []
    m = 14
    for i, (T, s, f) in enumerate(F):
        t = i / n
        k = max(0.012, (root + (1 - root) * min(1, t / 0.35)) * (1 - t ** tip) ** 0.85)
        ring = []
        for j in range(m):
            a = 2 * math.pi * j / m
            c, q = math.cos(a), math.sin(a)
            ring.append(path[i] + s * (w / 2 * k * math.copysign(abs(c) ** (2 / edge), c)) + f * (th / 2 * (0.35 + 0.65 * k) * min(1, k * 3) * math.copysign(abs(q) ** (2 / edge), q)))
        rings.append(ring)
    return skin_rings(rings, name)

# Materials ----------------------------------------------------------------------------------------------
def cloth(c, rough=0.72, bump=0.12, scale=60, sheen=0.35, name='cloth'):
    m, t, b = shader(name)
    put(b, color=c, rough=rough, sheen=sheen, sheen_rough=0.4, sheen_tint=mix(c, (1, 1, 1), 0.5), spec=0.35)
    if bump:
        tc = t.nodes.new('ShaderNodeTexCoord'); n = t.nodes.new('ShaderNodeTexNoise'); u = t.nodes.new('ShaderNodeBump')
        n.inputs['Scale'].default_value = scale; n.inputs['Detail'].default_value = 3
        u.inputs['Strength'].default_value = bump; u.inputs['Distance'].default_value = 0.02
        t.links.new(tc.outputs['Object'], n.inputs['Vector']); t.links.new(n.outputs[0], u.inputs['Height']); t.links.new(u.outputs[0], b.inputs['Normal'])
    return m
def plastic(c, rough=0.36, coat=0.3, metal=0.0, name='plastic'):
    m, t, b = shader(name)
    put(b, color=c, rough=rough, coat=coat, coat_rough=0.12, metal=metal)
    return m
def skin(c, name='skin'):
    m, t, b = shader(name)
    put(b, color=c, rough=0.46, coat=0.12, coat_rough=0.25, sss=0.12, sss_r=(1.0, 0.35, 0.2), sss_s=0.25)
    return m
def goldy(rough=0.22, c=None, name='gold'):
    m, t, b = shader(name)
    put(b, color=c or (1.0, 0.56, 0.12), metal=1.0, rough=rough)
    return m
def lit(c, power=5.0, name='lit'):
    m, t, b = shader(name)
    put(b, color=c, glow=c, power=power)
    return m
def hairy(root, tip, rough=0.34, name='hair'):
    """Darker at the root than at the tip, with a soft shine."""
    m, t, b = shader(name)
    uv = t.nodes.new('ShaderNodeUVMap'); uv.uv_map = 'uv'
    s = t.nodes.new('ShaderNodeSeparateXYZ'); r = t.nodes.new('ShaderNodeValToRGB')
    r.color_ramp.elements[0].color = (*root, 1); r.color_ramp.elements[0].position = 0.1
    r.color_ramp.elements[1].color = (*tip, 1); r.color_ramp.elements[1].position = 0.95
    t.links.new(uv.outputs[0], s.inputs[0]); t.links.new(s.outputs[1], r.inputs[0]); t.links.new(r.outputs[0], b.inputs['Base Color'])
    put(b, rough=rough, coat=0.35, coat_rough=0.25, spec=0.6)
    return m
def faced(c, face, name='face'):
    """Skin with a face drawn on it."""
    m = skin(c, name)
    t = m.node_tree; b = t.nodes['Principled BSDF']
    uv = t.nodes.new('ShaderNodeUVMap'); uv.uv_map = 'uv'
    i = t.nodes.new('ShaderNodeTexImage')
    i.image = bpy.data.images.load(face if os.path.isabs(face) else os.path.join(FACES, face + '.png'), check_existing=True)
    i.extension = 'CLIP'; i.interpolation = 'Cubic'
    x = t.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'
    x.inputs[6].default_value = (*c, 1)
    t.links.new(uv.outputs[0], i.inputs[0]); t.links.new(i.outputs[0], x.inputs[7]); t.links.new(i.outputs[1], x.inputs[0]); t.links.new(x.outputs[2], b.inputs['Base Color'])
    # (The drawing glows a touch, so eyes stay white in any light.)
    e = t.nodes.new('ShaderNodeMix'); e.data_type = 'RGBA'; e.inputs[6].default_value = (0, 0, 0, 1)
    t.links.new(i.outputs[0], e.inputs[7]); t.links.new(i.outputs[1], e.inputs[0]); t.links.new(e.outputs[2], b.inputs['Emission Color'])
    b.inputs['Emission Strength'].default_value = 0.22
    # (And the ink takes no skin-light.)
    q = t.nodes.new('ShaderNodeMath'); q.operation = 'MULTIPLY_ADD'; q.inputs[1].default_value = -0.12; q.inputs[2].default_value = 0.12
    t.links.new(i.outputs[1], q.inputs[0]); t.links.new(q.outputs[0], b.inputs['Subsurface Weight'])
    return m

# The head -----------------------------------------------------------------------------------------------
HEAD = (1.56, 1.46, 1.44) # wide, deep, high
def skull(grow=0.0, name='head', top=1.0, low=0.0, face=1.5, lift=-0.02, nn=2.5):
    """The head's shape (or a shell round it). Its middle is at 0."""
    a, b, h = HEAD[0] / 2 + grow, HEAD[1] / 2 + grow, HEAD[2] / 2 + grow
    r = 0.36 + grow
    prof = []
    for k in range(9):
        t = math.pi / 2 * k / 8
        prof.append((r * (1 - math.sin(t)), -h + r * (1 - math.cos(t))))
    for k in range(1, 12):
        prof.append((0, -h + r + (2 * h - 2 * r) * k / 12))
    for k in range(9):
        t = math.pi / 2 * k / 8
        prof.append((r * (1 - math.cos(t)), h - r * (1 - math.sin(t))))
    prof = [p for p in prof if (p[1] + h) / (2 * h) >= low - 1e-6 and (p[1] + h) / (2 * h) <= top + 1e-6]
    bm = bmesh.new(); lay = bm.loops.layers.uv.new('uv')
    m = 96
    R = (a + b) / 2
    rings = []
    for inset, z in prof:
        ring = []
        for k in range(m):
            f = -math.pi + 2 * math.pi * k / m
            s, c = math.sin(f), math.cos(f)
            ring.append(bm.verts.new(((a - inset) * math.copysign(abs(s) ** (2 / nn), s), -(b - inset) * math.copysign(abs(c) ** (2 / nn), c), z)))
        rings.append(ring)
    def uv(k, i):
        f = -math.pi + 2 * math.pi * k / m
        return (0.5 + f * R / face, 0.5 + (prof[i][1] - lift) / face)
    for i in range(len(rings) - 1):
        for k in range(m):
            f = bm.faces.new((rings[i][k], rings[i][(k + 1) % m], rings[i + 1][(k + 1) % m], rings[i + 1][k]))
            for l, (kk, ii) in zip(f.loops, ((k, i), (k + 1, i), (k + 1, i + 1), (k, i + 1))):
                l[lay].uv = uv(kk, ii)
    for ring, ii in ((rings[0], 0), (rings[-1], len(rings) - 1)):
        f = bm.faces.new(ring)
        for l in f.loops:
            l[lay].uv = (3, 3)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(bm, name)
def on_head(az, el, out=0.0):
    """A point on the head: az degrees round from the face (+ is their left), el degrees up."""
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    n = 3.0
    k = (abs(d.x / (HEAD[0] / 2)) ** n + abs(d.y / (HEAD[1] / 2)) ** n + abs(d.z / (HEAD[2] / 2)) ** n) ** (-1 / n)
    return d * (k + out), d

BIG = 1.28 # how big heads are
# A person -----------------------------------------------------------------------------------------------
class Person:
    """Built from the hips. pose:
      at, turn: where the hips are and how they're turned (a 3x3); chest: (pitch, yaw, roll) of the chest from the hips, degrees
      look: a point to look at, or head: (pitch, yaw, roll); tilt: roll added to a look
      arms / legs: {'L': dict(to=point, bend=vector, palm=vector, curl=, spread=)}: points in the world unless local=True"""
    def __init__(self, name, spec, at=(0, 0, 0), turn=None, chest=(0, 0, 0), size=1.0):
        self.name, self.s = name, spec
        self.root = empty(name)
        self.H = Matrix.Translation(Vector(at)) @ (turn or Matrix.Identity(3)).to_4x4() @ Matrix.Scale(size, 4)
        self.root.matrix_world = self.H
        p, y, r = (math.radians(v) for v in chest)
        self.C3 = Matrix.Rotation(y, 3, 'Z') @ Matrix.Rotation(-p, 3, 'X') @ Matrix.Rotation(r, 3, 'Y')
        up = Vector((0, 0, 1)); cup = self.C3 @ up
        self.spine = bez((0, 0, -0.02), (0, 0, 0.72), Vector((0, 0, 1.1)) + cup * 0.2, Vector((0, 0, 1.05)) + cup * 0.95)
        self.top = self.spine[-1]
        self.skin = skin(spec['skin'])
        self.torso()
    def add(self, me, mat, at=None, name=None):
        return thing(me, mat, name or self.name, at, self.root)
    def here(self, p):
        return self.H.inverted() @ Vector(p)
    def turned(self, d):
        return (self.H.inverted().to_3x3() @ Vector(d)).normalized()
    # (Something fixed to the chest: its middle at the chest's top, straight as the chest is.)
    def on_chest(self, x, y, z):
        return Matrix.Translation(self.top + self.C3 @ Vector((x, y, z))) @ self.C3.to_4x4()
    def torso(self):
        s = self.s
        front, end = (0, -1, 0), self.C3 @ Vector((0, -1, 0))
        self.tf = frames(even(self.spine, 60), front, end)
        coat = s['top']
        wide = 1.98
        self.add(tube(self.spine, wide, 1.02, 0.17, fr=self.tf, name='torso'), coat)
    def trunk(self, w, d, part, r=0.17, **k):
        return tube(self.spine, w, d, r, fr=self.tf, part=part, **k)
    # The head, and whatever it wears: built by styles.py in the head's own space.
    def head(self, look=None, turn=(0, 0, 0), up=None, face=None, out=0.0, side=0.0):
        big = self.s.get('big', BIG)
        c = self.top + self.C3 @ Vector((side, -0.04 - out, HEAD[2] / 2 * big - 0.03))
        if look is not None:
            d = (self.here(look) - c).normalized()
            u = self.C3 @ Vector((0, 0, 1)) if up is None else self.turned(up)
            z = (u - d * u.dot(d)).normalized(); y = -d; x = y.cross(z).normalized()
            m = Matrix((x, y, z)).transposed()
        else:
            m = self.C3.copy()
        p, y, r = (math.radians(v) for v in turn)
        m = m @ Matrix.Rotation(y, 3, 'Z') @ Matrix.Rotation(-p, 3, 'X') @ Matrix.Rotation(r, 3, 'Y')
        self.hm = Matrix.Translation(c) @ m.to_4x4() @ Matrix.Scale(big, 4)
        self.crown = empty(self.name + ' head'); self.crown.parent = self.root; self.crown.matrix_local = self.hm
        self.on = lambda me, mat, at=None: thing(me, mat, self.name + ' head', at, self.crown)
        self.on(skull(), faced(self.s['skin'], face) if face else self.skin)
        return self
    def shoulder(self, side):
        k = 1 if side == 'L' else -1
        return self.top + self.C3 @ Vector((k * 1.36, 0, -0.52)), self.C3 @ Vector((k, 0, 0))
    def arm(self, side, to, bend=None, palm=None, local=False, curl=0.25, spread=0.5, thumb=0.6, reach=None, thick=0.9, hand_at=None, hand=1.0, start=None):
        """An arm from the shoulder to a hand at `to`. bend: which way the elbow goes and how far."""
        s = self.s
        k = 1 if side == 'L' else -1
        S, outw = self.shoulder(side)
        E = Vector(to) if local else self.here(to)
        B = Vector(bend or (0, 0, 0)); B = B if local else self.H.inverted().to_3x3() @ B
        gap = E - S; L = gap.length; g = gap.normalized()
        d0 = (g + outw * 0.25 + B * 0.9).normalized() if start is None else Vector(start).normalized()
        mid = (S + E) / 2 + B
        d1 = ((E - mid).normalized() * 1.0 + g * 0.35).normalized() if hand_at is None else self.turned(hand_at)
        path = bez(S - d0 * 0.36, S + d0 * L * 0.34, E - d1 * L * 0.36, E, 180)
        # (The back of the hand looks away from the palm.)
        front0 = self.C3 @ Vector((0, -1, 0))
        front0 = front0 if abs(front0.dot(d0)) < 0.92 else self.C3 @ Vector((0, 0, 1))
        P = None
        if palm is not None:
            P = Vector(palm).normalized() if local else self.turned(palm)
        fr = frames(even(path, 60), front0, P)
        T, X, F = fr[-1]
        slim = lambda t: (1 - 0.14 * t, 1 - 0.14 * t)
        bare = s.get('sleeve', 0.8)
        self.add(tube(path, thick, thick, 0.17, fr=fr, size=slim, name='arm'), self.skin if bare < 1 else s['arm'])
        if bare > 0:
            at = min(bare, 0.93)
            e = 0.1
            self.add(tube(path, thick + e, thick + e, 0.18, fr=fr, size=slim, part=(0, at), round1=0.06, name='sleeve'), s['arm'])
            if s.get('cuff') is not None:
                q = 0.16 / length(path) * 1.4
                self.add(tube(path, thick + e + 0.07, thick + e + 0.07, 0.18, fr=fr, size=slim, part=(at - q, at + 0.012), round0=0.05, round1=0.05, steps=4, name='cuff'), s['cuff'])
            for stripe in s.get('stripes', ()):
                a, b, mat = stripe
                self.add(tube(path, thick + e + 0.035, thick + e + 0.035, 0.18, fr=fr, size=slim, part=(a, b), round0=0.02, round1=0.02, steps=6, name='stripe'), mat)
        # The hand: z along the arm, y out of its back, x to the thumb's side.
        y = -F; x = y.cross(T).normalized()
        m = Matrix((x, y, T)).transposed().to_4x4(); m.translation = E - T * 0.1
        # (Palm down, a left hand's thumb is on its right.)
        self.palm(m @ Matrix.Scale(hand, 4), 1 if side == 'L' else -1, curl, spread, thumb)
        return m
    def palm(self, m, k, curl, spread, thumb):
        mat = self.s.get('glove') or self.skin
        grow = 1.0
        curls = curl if isinstance(curl, (list, tuple)) else [curl] * 4
        self.add(tube([Vector((0, 0, -0.1)), Vector((0, 0, 0.3)), Vector((0, 0, 0.78))], 0.92, 0.5, 0.2, front=(0, -1, 0), size=lambda t: (0.86 + 0.14 * t, 1.04 - 0.1 * t), steps=8, name='palm'), mat, m)
        for i in range(4):
            u = (i - 1.5) / 1.5
            c = curls[i]
            x0 = -k * u * 0.335
            fan = -k * u * spread * 0.42
            long = (0.235, 0.265, 0.255, 0.205)[i] * 1.0
            p, a = Vector((x0, 0.02, 0.64)), 0.0
            pts = [p.copy()]
            for j in range(4):
                a += c * (0.25, 0.85, 0.8, 0.6)[j]
                d = Vector((math.sin(fan) * math.cos(a), -math.sin(a), math.cos(fan) * math.cos(a)))
                p = p + d * long
                pts.append(p.copy())
            self.add(tube(through(pts, 6), 0.225, 0.25, 0.105, front=(0, -1, 0), size=lambda t: (1 - 0.1 * t, 1 - 0.12 * t), steps=14, seg=4, name='finger'), mat, m)
        b = Vector((k * 0.36, -0.06, 0.12))
        d = Vector((k * (0.55 + 0.75 * thumb), -0.35 * (1 - thumb) - 0.1, 0.8)).normalized()
        e = Vector((k * (0.15 + 0.5 * thumb), -0.42 * (1 - thumb) - 0.12, 1.0)).normalized()
        self.add(tube(through([b, b + d * 0.32, b + d * 0.32 + e * 0.36], 8), 0.27, 0.28, 0.125, front=(0, -1, 0), size=lambda t: (1.05 - 0.18 * t, 1.05 - 0.18 * t), steps=12, seg=4, name='thumb'), mat, m)
    def leg(self, side, to, bend=None, toe=None, local=False, thick=0.96, foot=None):
        s = self.s
        k = 1 if side == 'L' else -1
        S = Vector((k * 0.5, 0, 0.1))
        E = Vector(to) if local else self.here(to)
        B = Vector(bend or (0, 0, 0)); B = B if local else self.H.inverted().to_3x3() @ B
        gap = E - S; L = gap.length; g = gap.normalized()
        d0 = (g + B * 0.9 + Vector((0, 0, -0.25))).normalized()
        mid = (S + E) / 2 + B
        d1 = ((E - mid).normalized() + g * 0.35).normalized() if foot is None else (Vector(foot).normalized() if local else self.turned(foot))
        path = bez(S - d0 * 0.3, S + d0 * L * 0.34, E - d1 * L * 0.36, E, 180)
        T0 = None if toe is None else (Vector(toe) if local else self.turned(toe))
        front0 = Vector((0, -1, 0)) if abs(d0.y) < 0.85 else Vector((0, 0, 1))
        fr = frames(even(path, 60), front0, T0)
        T, X, F = fr[-1]
        self.add(tube(path, thick, thick, 0.17, fr=fr, name='leg'), s['legs'])
        if s.get('hem') is not None:
            self.add(tube(path, thick + 0.07, thick + 0.07, 0.17, fr=fr, part=(0.8, 0.88), round0=0.04, round1=0.04, steps=4, name='hem'), s['hem'])
        z = -T; y = -F; x = y.cross(z).normalized()
        m = Matrix((x, y, z)).transposed().to_4x4(); m.translation = E
        self.shoe(m)
        return m
    def shoe(self, m):
        """Its middle at the end of the leg, toe to -y."""
        s = self.s
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            x, y, z = v.co
            v.co = Vector((x * 1.02, y * 1.36 - 0.14, 0.02 + z * 0.62))
            if y < 0 and z > 0:
                v.co.z -= 0.22; v.co.y += 0.12; v.co.x *= 0.92
            if y > 0 and z > 0:
                v.co.y -= 0.04
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.15, segments=4, profile=0.5, affect='EDGES', clamp_overlap=True)
        self.add(finish(bm, 'shoe'), s['shoe'], m)
        self.add(rounded(1.1, 1.46, 0.2, 0.085, 4), s['sole'], m @ Matrix.Translation((0, -0.15, -0.3)))
        self.add(rounded(1.0, 0.36, 0.2, 0.09, 4), s['sole'], m @ Matrix.Translation((0, -0.72, -0.17)))
        if s.get('shoe_mark') is not None:
            for k in (-1, 1):
                self.add(rounded(0.05, 0.6, 0.12, 0.02, 2), s['shoe_mark'], m @ Matrix.Translation((k * 0.5, 0.05, 0.0)) @ Matrix.Rotation(0.5, 4, 'X'))

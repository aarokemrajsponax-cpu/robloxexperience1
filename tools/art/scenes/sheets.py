"""Every picture on the sheets the game's screens use (src/shared/Art.luau), one at a time, on nothing.
python sheets.py size spp [only a part of the names…]   ->  out/sheet/<kind> <name>.png   (then: putsheets.py)"""
import sys, time
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from rbx import *
import styles
size, spp, want = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3:]
OUT = os.path.join(HERE, '..', 'out', 'sheet'); os.makedirs(OUT, exist_ok=True)
parts = read('sheet')['parts']
cells = {}
for l in open(os.path.join(JSON, 'sheet.txt')):
    w = l.split()
    if len(w) == 3 and w[0].isdigit(): cells[w[1] + ' ' + w[2]] = int(w[0])
# Where each kind is looked at from (as the picture has it: how far round, how far up), and how it's turned.
VIEW = {'style': (0.0, 0.12, 0), 'icon': (-0.30, 0.20, 0), 'weapon': (0.0, 0.0, 0.62), 'cocoon': (-0.22, 0.10, 0), 'pet': (-0.34, 0.13, 0), 'piece': (-0.25, 0.15, 0)}
FLAT = {'icon Target': (-0.42, 0.16, 0), 'icon Boost': (-0.38, 0.12, 0.10), 'icon Coin': (-0.45, 0.14, 0), 'icon Time': (-0.3, 0.12, 0), 'piece Halo': (0, 0.0, 0), 'piece MonarchWings': (0, 0.0, 0),
        'piece Crowned': (0, 0.16, 0), 'piece VesperaCrown': (0, 0.12, 0), 'icon Friends': (-0.2, 0.12, 0), 'icon Crown': (-0.25, 0.22, 0), 'icon Butterfly': (-0.15, 0.1, 0)}
def soft(name, colour, kind, fade, shine):
    """Lit things keep their colour instead of burning out to white; everything else a clean toy plastic."""
    c = tuple(colour)
    if kind == 'Neon':
        return plain(c, kind, fade, shine, glow=1.15 if min(c) > 150 else 1.7)
    if c in GOLDS and shine > 0: # (gold that's still yellow with nothing round it to mirror)
        key = ('gold', c)
        if key not in MAT:
            m, t, b = shader('gold'); put(b, color=mix(lin(c), (1.0, 0.60, 0.06), 0.45), metal=0.45, rough=0.26, coat=0.8, coat_rough=0.08); MAT[key] = m
        return MAT[key]
    return None
def stage():
    world([(-1, (0.55, 0.50, 0.80)), (0, (0.75, 0.75, 0.95)), (1, (1.0, 0.98, 0.95))], 0.75)
def light(cam, to, r, u, f, d):
    k = d * d
    area(to - f * d * 0.9 - r * d * 0.55 + u * d * 0.85, to, d * 0.55, k * 9.5, (1, 0.96, 0.90))
    area(to - f * d * 0.8 + r * d * 0.9 - u * d * 0.2, to, d * 0.7, k * 3.0, (0.80, 0.84, 1.0))
    area(to + f * d * 0.8 + r * d * 0.7 + u * d * 0.7, to, d * 0.4, k * 8, (1, 1, 1))
    area(to + f * d * 0.8 - r * d * 0.8 + u * d * 0.2, to, d * 0.4, k * 5, (0.85, 0.80, 1))
def toy(c, rough=0.3, metal=0.0):
    m, t, b = shader('toy'); put(b, color=lin(c), rough=rough, metal=metal, coat=0.8, coat_rough=0.1); return m
YELLOW, GOLD, INK = (255, 196, 26), (250, 178, 30), (52, 44, 96)
def bolt(root, s, at=None, turn=0.0, c=YELLOW):
    pts = [(0.22, 1.0), (-0.50, -0.14), (-0.06, -0.10), (-0.24, -1.0), (0.50, 0.20), (0.06, 0.16), (0.42, 1.0)]
    thing(styles.flat([(-x * s, y * s) for x, y in pts], 0.42 * s, 0.09 * s), toy(c, 0.22), 'bolt', (at or Matrix()) @ Matrix.Rotation(turn, 4, 'Y'), root)
def gem(root):
    """A cut stone: a flat top, a belt, a point."""
    bm = bmesh.new(); n = 8
    def ring(r, z, t=0.0): return [bm.verts.new((r * math.cos(2 * math.pi * (k + t) / n), r * math.sin(2 * math.pi * (k + t) / n), z)) for k in range(n)]
    a, b, c, d = ring(0.62, 0.62), ring(1.0, 0.22, 0.5), ring(0.62, -0.38), bm.verts.new((0, 0, -1.05))
    bm.faces.new(a)
    for k in range(n):
        j = (k + 1) % n
        bm.faces.new((a[k], b[k], a[j])); bm.faces.new((a[j], b[k], b[j])); bm.faces.new((b[k], c[j], b[j])); bm.faces.new((b[k], c[k], c[j])); bm.faces.new((c[k], d, c[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new('gem'); bm.to_mesh(me); bm.free()
    m, t, sh = shader('gem'); put(sh, color=lin((36, 206, 255)), rough=0.08, spec=0.9, coat=1.0, coat_rough=0.02, glow=lin((20, 120, 240)), power=0.30)
    lay = t.nodes.new('ShaderNodeNewGeometry'); mixr = t.nodes.new('ShaderNodeValToRGB') # (each face a shade of its own)
    dot = t.nodes.new('ShaderNodeVectorMath'); dot.operation = 'DOT_PRODUCT'; dot.inputs[1].default_value = (0.55, 0.35, 0.75)
    t.links.new(lay.outputs['True Normal'], dot.inputs[0]); t.links.new(dot.outputs['Value'], mixr.inputs[0]); t.links.new(mixr.outputs[0], sh.inputs['Base Color'])
    e = mixr.color_ramp.elements; e[0].position, e[0].color = 0.0, (*lin((20, 92, 226)), 1); e[1].position, e[1].color = 0.95, (*lin((178, 246, 255)), 1)
    x = e.new(0.45); x.color = (*lin((34, 184, 252)), 1)
    thing(me, m, 'gem', Matrix.Rotation(0.2, 4, 'Z'), root)
def hat(root):
    v, band = toy((128, 78, 236), 0.32), toy(GOLD, 0.25, 0.3)
    lean = Matrix.Rotation(-0.10, 4, 'Y')
    thing(drum(2.3, 0.22, 0.10), v, 'brim', lean @ Matrix.Translation((0, 0, -0.72)), root)
    bm = bmesh.new(); rows = []
    for r, z in ((0.70, -0.70), (0.70, -0.2), (0.76, 0.4), (0.84, 0.80), (0.82, 0.90), (0.74, 0.94), (0.0005, 0.95)):
        rows.append([bm.verts.new((r * math.cos(2 * math.pi * k / 64), r * math.sin(2 * math.pi * k / 64), z)) for k in range(64)])
    for p, q in zip(rows, rows[1:]):
        for k in range(64): bm.faces.new((p[k], p[(k + 1) % 64], q[(k + 1) % 64], q[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    thing(finish(bm, 'top', math.radians(60)), v, 'top', lean, root)
    thing(drum(1.50, 0.34, 0.06), band, 'band', lean @ Matrix.Translation((0, 0, -0.42)), root)
    thing(styles.flat(styles.star(0.34, 0.52), 0.2, 0.05), toy((255, 250, 240), 0.2), 'star', lean @ Matrix.Translation((0, 0.80, -0.42)), root)
def ribbon(root):
    """What streams out behind somebody: white, for the game to colour."""
    m, t, b = shader('ribbon'); put(b, color=(0.92, 0.92, 0.92), rough=0.45, glow=(1, 1, 1), power=0.12, coat=0.3)
    for k in range(1):
        bm = bmesh.new(); n = 90; rows = []
        for i in range(n):
            q = i / (n - 1); x = -3.2 + 6.4 * q
            wide = 1.02 * (1 - q) ** 0.75 + 0.03
            z = 0.62 * math.sin(q * 5.6 + 0.3) * (0.25 + q) + q * 0.7 - 0.35; tw = math.sin(q * 5.6 + 1.7) * 0.55
            up = Vector((0, math.sin(tw), math.cos(tw))); at = Vector((-x, math.cos(q * 5) * 0.45, z))
            rows.append([bm.verts.new(at + up * wide * s) for s in (-1, -0.5, 0, 0.5, 1)])
        for p, q in zip(rows, rows[1:]):
            for j in range(4): bm.faces.new((p[j], p[j + 1], q[j + 1], q[j]))
        o = thing(finish(bm, 'ribbon'), m, 'ribbon', None, root); s = o.modifiers.new('t', 'SOLIDIFY'); s.thickness = 0.06; s.offset = 0
def make(name, k, root):
    back = Matrix.Translation(Vector((-k * 40, 0, 0)))
    bits = [p for p in parts if abs(p[3][0] - k * 40) < 20]
    if name == 'icon Boost': return bolt(root, 1.0)
    if name == 'icon Gem': return gem(root)
    if name == 'icon Hat': return hat(root)
    if name == 'icon Hatch':
        bits = [p for p in bits if p[0] != 'Bolt']; bolt(root, 0.78, Matrix.Translation((0.1, 1.0, -0.1)), 0.1)
    if name == 'weapon Bat': # (One smooth piece of wood, not a stack.)
        bits = [p for p in bits if p[0] in ('Stud', 'Knob')]
        bm = bmesh.new(); rows = []
        for r, z in ((0.20, -0.7), (0.21, 0.2), (0.27, 0.95), (0.40, 1.7), (0.53, 2.5), (0.62, 3.3), (0.65, 3.9), (0.61, 4.3), (0.48, 4.55), (0.25, 4.68), (0.0005, 4.70)):
            rows.append([bm.verts.new((r * math.cos(2 * math.pi * k / 48), r * math.sin(2 * math.pi * k / 48), z)) for k in range(48)])
        for p, q in zip(rows, rows[1:]):
            for k in range(48): bm.faces.new((p[k], p[(k + 1) % 48], q[(k + 1) % 48], q[k]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        thing(finish(bm, 'wood'), toy((222, 158, 88), 0.32), 'wood', None, root)
        thing(drum(1.36, 0.66, 0.08), toy((226, 52, 52), 0.3), 'band', Matrix.Translation((0, 0, 3.35)), root)
        for i in range(6): thing(drum(0.52, 0.27, 0.10), toy((40, 48, 78), 0.5), 'grip', Matrix.Translation((0, 0, -0.55 + i * 0.25)) @ Matrix.Rotation(0.12, 4, 'Y'), root)
    if name.startswith('pet '): # (Not the pool of light they stand in: on a sticker it's a white plate.)
        bits = [p for p in bits if p[0] not in ('Pool', 'Ring', 'Aura', 'Cloud') and not (p[0] in ('Petal', 'Moon', 'Ray', 'Swirl', 'Point') and p[3][1] < 0.2)]
        # (Nor what circles right in front of a face, or is seen through: small, that's only a smear.)
        out = {'whale': ('Halo', 'Planet'), 'lynx': ('Aurora', 'Spark', 'Bolt'), 'ram': ('Bolt', 'Point'), 'wolf': ('Bolt', 'Spark')}.get(name[4:], ())
        bits = [p for p in bits if p[0] not in out]
        # (Its spout glows white: on white it has to be water.)
        if name == 'pet whale': bits = [p[:4] + [[96, 190, 255], 'SmoothPlastic', 0] + p[7:] if p[0] in ('Spout', 'Drop') else p for p in bits]
    for n, p in enumerate(bits):
        # (Each a hair bigger than the last: two faces in the very same place come out black.)
        p = list(p); p[2] = [v * (1 + 0.004 * (n % 7)) + 0.002 * (n % 5) for v in p[2]]
        part(p, soft, root, back)
def shot(name):
    fresh(); stage()
    kind = name.split()[0]; k = cells.get(name, 0)
    root = empty(name)
    if kind == 'style': ribbon(root)
    else: make(name, k, root)
    turn, up, roll = FLAT.get(name, VIEW[kind])
    if kind == 'weapon': root.matrix_world = Matrix.Rotation(-0.55, 4, 'Z')
    bpy.context.view_layer.update()
    pts = []
    for o in root.children:
        for v in list(o.data.vertices)[::1 if len(o.data.vertices) < 400 else 7]: pts.append(o.matrix_world @ v.co)
    # (The front of everything is +y here.)
    way = Vector((math.sin(turn), math.cos(turn), 0)) * math.cos(up) + Vector((0, 0, math.sin(up)))
    f = -way; r = f.cross(Vector((0, 0, 1))).normalized(); u = r.cross(f)
    c, s = math.cos(roll), math.sin(roll); r, u = r * c + u * s, u * c - r * s
    xs, ys, zs = [p.dot(r) for p in pts], [p.dot(u) for p in pts], [p.dot(f) for p in pts]
    mid = r * (min(xs) + max(xs)) / 2 + u * (min(ys) + max(ys)) / 2 + f * (min(zs) + max(zs)) / 2
    half = max(max(xs) - min(xs), max(ys) - min(ys)) / 2
    d = (half * 1.12) / math.tan(math.radians(11)) + (max(zs) - min(zs)) / 2
    cam = mid - f * d
    o = camera(cam, mid, 18 / math.tan(math.radians(11)))
    o.matrix_world = Matrix.Translation(cam) @ Matrix((r, u, -f)).transposed().to_4x4()
    light(cam, mid, r, u, f, max(half * 3.2, 1.0))
    render(os.path.join(OUT, name + '.png'), size, size, spp, clear=True, view='Standard', look='None', exposure=0.0, bounces=5, noise=0.03)
t0 = time.time()
cells['style Ribbon'] = 0
names = [n for n in cells if not want or any(w.lower() == n.lower() or w.lower() == n.lower().split()[-1] for w in want)]
for n in names:
    if want or not os.path.exists(os.path.join(OUT, n + '.png')): shot(n)
print(len(names), 'drawn in', round(time.time() - t0))

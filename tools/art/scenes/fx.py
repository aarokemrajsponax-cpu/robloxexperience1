"""Things in the air: petals, streaks behind people, drops of sweat, gold dust."""
from styles import *
def fading(c, power=1.0, a0=0.0, a1=0.75, a2=0.0, mid=0.75, name='streak'):
    """Light that thins out toward both ends of a long shape."""
    m = bpy.data.materials.new(name); m.use_nodes = True
    t = m.node_tree; t.nodes.clear()
    o = t.nodes.new('ShaderNodeOutputMaterial'); e = t.nodes.new('ShaderNodeEmission'); q = t.nodes.new('ShaderNodeBsdfTransparent'); x = t.nodes.new('ShaderNodeMixShader')
    uv = t.nodes.new('ShaderNodeUVMap'); uv.uv_map = 'uv'; s = t.nodes.new('ShaderNodeSeparateXYZ'); r = t.nodes.new('ShaderNodeValToRGB')
    r.color_ramp.elements[0].color = (a0, a0, a0, 1); r.color_ramp.elements[1].color = (a2, a2, a2, 1)
    k = r.color_ramp.elements.new(mid); k.color = (a1, a1, a1, 1)
    e.inputs[0].default_value = (*c, 1); e.inputs[1].default_value = power
    t.links.new(uv.outputs[0], s.inputs[0]); t.links.new(s.outputs[1], r.inputs[0]); t.links.new(r.outputs[0], x.inputs[0]); t.links.new(q.outputs[0], x.inputs[1]); t.links.new(e.outputs[0], x.inputs[2]); t.links.new(x.outputs[0], o.inputs[0])
    return m
def streak(pts, w, mat, seed=0, face=(0, -1, 0.2)):
    """A flat ribbon along points, thin at the far end (the first point), full where it meets them."""
    path = even(through([Vector(p) for p in pts], 14), 48)
    F = frames(path, face)
    bm = bmesh.new(); lay = bm.loops.layers.uv.new('uv')
    n = len(path) - 1
    V = []
    for i, (T, s, f) in enumerate(F):
        t = i / n
        # (Its flat side kept to the camera.)
        side = T.cross(Vector(face)).normalized()
        k = w / 2 * math.sin(min(1, t * 1.15 + 0.02) * math.pi / 2) ** 1.2
        V.append((bm.verts.new(path[i] + side * k), bm.verts.new(path[i] - side * k)))
    for i in range(n):
        f = bm.faces.new((V[i][0], V[i][1], V[i + 1][1], V[i + 1][0]))
        for l, (u, v) in zip(f.loops, ((0, i), (1, i), (1, i + 1), (0, i + 1))):
            l[lay].uv = (u, v / n)
    me = bpy.data.meshes.new('streak'); bm.to_mesh(me); bm.free()
    o = thing(me, mat, 'streak')
    o.visible_shadow = False; o.visible_diffuse = False; o.visible_glossy = False
    return o
def petal_mesh():
    bm = bmesh.new(); lay = bm.loops.layers.uv.new('uv')
    n, m = 10, 6; g = []
    for i in range(n + 1):
        t = i / n; w = 0.34 * math.sin(math.pi * min(1, t * 0.9 + 0.08)) ** 0.8 * (1 - 0.25 * t)
        row = []
        for j in range(m + 1):
            u = j / m * 2 - 1
            notch = 0.10 * max(0, 1 - abs(u) * 3) * max(0, t - 0.8) * 5
            row.append(bm.verts.new((u * w, (t - 0.5) - notch * 0.6, 0.16 * u * u + 0.22 * (t - 0.4) ** 2)))
        g.append(row)
    for i in range(n):
        for j in range(m):
            bm.faces.new((g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]))
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.03)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(bm, 'petal', math.radians(60))
def petals(places, mat, seed=5):
    """places: [(point, size)]."""
    rnd = random.Random(seed); me = petal_mesh(); out = []
    for p, s in places:
        m = Matrix.Translation(Vector(p)) @ Quaternion((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))).normalized().to_matrix().to_4x4() @ Matrix.Scale(s, 4)
        out.append(thing(me, mat, 'petal', m))
    return out
def drops(places, mat):
    """Sweat: [(point, which way it flies, size)]."""
    bm = bmesh.new(); rings = []
    prof = [(0.0, 1.0)] + [(math.sin(a) * 0.36, 0.0 - math.cos(a) * 0.36) for a in [math.pi * k / 10 for k in range(7, 0, -1)]] + [(0.0, -0.36)]
    prof = [(0.004, 1.0), (0.05, 0.78), (0.13, 0.52), (0.24, 0.26), (0.33, 0.04), (0.36, -0.12), (0.33, -0.28), (0.22, -0.41), (0.1, -0.47), (0.004, -0.49)]
    me = skin_rings([[(r * math.cos(2 * math.pi * k / 20), r * math.sin(2 * math.pi * k / 20), z) for k in range(20)] for r, z in prof], 'drop')
    for p, d, s in places:
        q = (-Vector(d)).normalized().to_track_quat('Z', 'Y').to_matrix().to_4x4()
        thing(me, mat, 'drop', Matrix.Translation(Vector(p)) @ q @ Matrix.Scale(s, 4))
def water(name='water'):
    m, t, b = shader(name)
    put(b, color=hexc('#7fd4ff'), rough=0.05, coat=1.0, spec=0.9, glow=hexc('#5cc0ff'), power=0.45)
    return m

def feathers(places, white, tip, seed=5, to=None):
    """Loose feathers, made as its wings' are: a long white oval with a coloured end. places: [(point, size)].
    to: where they show their flat side (roughly)."""
    rnd = random.Random(seed); me = sphere(32, 16)
    for p, s in places:
        if to is None:
            q = Quaternion((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))).normalized()
        else:
            q = (Vector(to) - Vector(p)).to_track_quat('Z', 'Y') @ Quaternion((0, 0, 1), rnd.uniform(0, 6.283)) @ Quaternion((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0), rnd.uniform(0.3, 0.75))
        m = Matrix.Translation(Vector(p)) @ q.to_matrix().to_4x4() @ Matrix.Scale(s, 4)
        thing(me, white, 'feather', m @ Matrix.Diagonal((0.42, 1.7, 0.12, 1)))
        thing(me, tip, 'feather', m @ Matrix.Translation((0, 0.56, 0)) @ Matrix.Diagonal((0.33, 0.80, 0.15, 1)))
        thing(me, white, 'feather', m @ Matrix.Translation((0, -0.86, 0)) @ Matrix.Diagonal((0.07, 0.5, 0.07, 1)))

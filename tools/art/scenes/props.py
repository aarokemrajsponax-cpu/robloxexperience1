"""Things from the game caught in the middle of moving (tests/look.luau thumbs), and things put in people's hands."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from shot import *
from star import cocoon, inlit
from styles import flat
_parts, _cell = None, {}
FLOOR = ('Pool', 'Ring', 'Aura', 'Motif', 'Orbit')
def prop(kind, name, look=None, skip=None, without=()):
    """bandit run|stand, run <pet>, weapon <name>, golden <pet>, icon <name>: standing at the middle of an empty."""
    global _parts
    if _parts is None:
        _parts = read('thumbs')['parts']
        for l in open(os.path.join(JSON, 'thumbs.txt')):
            w = l.split()
            if len(w) == 3 and w[1].isdigit(): _cell[(w[0], w[2])] = int(w[1])
    cx = _cell[(kind, name)] * 40
    root = empty(name); back = Matrix.Translation(Vector((-cx, 0, 0)))
    for p in _parts:
        if abs(p[3][0] - cx) < 20 and p[0] not in without and p[6] < 0.95 and not (skip and skip(p)): part(p, look, root, back)
    return root
def bounds(o):
    bpy.context.view_layer.update()
    pts = [c.matrix_world @ Vector(q) for c in o.children_recursive if c.type == 'MESH' for q in c.bound_box]
    return Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)])
def stand(o, at, face=(0, -1, 0), size=1.0, lean=0.0, nod=0.0):
    """Feet at `at`, looking along `face` (a pet looks along +y as it comes). lean: to its left; nod: forward."""
    lo, hi = bounds(o); f = Vector(face)
    o.matrix_world = Matrix.Translation(Vector(at)) @ Matrix.Rotation(math.atan2(-f.x, f.y), 4, 'Z') @ Matrix.Rotation(lean, 4, 'Y') @ Matrix.Rotation(-nod, 4, 'X') @ Matrix.Scale(size, 4) @ Matrix.Translation(Vector((0, 0, -lo.z)))
    return o
def pose_at(o, mid, M, high, turn=0.0, lean=0.0, nod=0.0):
    """Its middle at a place, `high` studs tall, facing the way we look from. M: the picture's own axes."""
    lo, hi = bounds(o)
    o.matrix_world = Matrix.Translation(Vector(mid)) @ M @ Matrix.Rotation(lean, 4, 'Y') @ Matrix.Rotation(nod, 4, 'X') @ Matrix.Rotation(math.pi + turn, 4, 'Z') @ Matrix.Scale(high / (hi.z - lo.z), 4) @ Matrix.Translation(-(lo + hi) / 2)
    return o
def hold(p, side, o, size=1.0, slide=0.0, roll=0.0, tip=0.0):
    """Puts a weapon in a hand: its grip across the palm, its business end out past the thumb."""
    k = -1 if side == 'L' else 1
    bpy.context.view_layer.update()
    o.parent = p.root
    o.matrix_local = p.hands[side] @ Matrix.Translation((0, -0.20, 0.52)) @ Matrix.Rotation(k * math.pi / 2, 4, 'Y') @ Matrix.Rotation(tip, 4, 'X') @ Matrix.Rotation(roll, 4, 'Z') @ Matrix.Translation((0, 0, slide)) @ Matrix.Scale(size, 4)
    return o
def letters(text, high, thick, mat, edge, at, font=None, grow=0.10, back=0.16):
    """A word in fat 3D letters, with a darker, bigger one behind for its outline."""
    root = empty(text)
    for m, off, y in ((mat, 0.0, 0.0), (edge, grow * high, back)):
        c = bpy.data.curves.new(text, 'FONT'); c.body = text; c.align_x = 'CENTER'; c.align_y = 'CENTER'
        if font: c.font = bpy.data.fonts.load(font, check_existing=True)
        c.size = high; c.extrude = thick; c.offset = off * 0.5; c.bevel_depth = thick * 0.45; c.bevel_resolution = 5
        c.materials.append(m)
        o = bpy.data.objects.new(text, c); bpy.context.scene.collection.objects.link(o); o.parent = root
        o.matrix_local = Matrix.Translation((0, y, 0)) @ Matrix.Rotation(math.pi / 2, 4, 'X')
    root.matrix_world = at
    return root

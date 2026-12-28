"""The boss: the back of one small person with a bat, and Vespera filling everything there is above them."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from props import *
from night import moon, stars
from scape import skyball, cloudstuff, cloud
name, w, h, spp, crop = options('boss')
fresh(); kitbox()
CAM = Vector((0.0, -22.0, 1.3)); S = Shot(CAM, (0.0, 0, 7.6), 24, 3); on = S.on
parts = read('queen')['parts']
def stand_(near, nm):
    root = empty(nm)
    for p in parts:
        if abs(p[3][0] - near) < 40 and p[6] < 0.95: part(p, None, root, Matrix.Translation((-near, 0, 0)))
    return root
face = Matrix.Rotation(math.pi, 4, 'Z')
UP, BEND = 1.35, 0.85
queen, wings = stand_(0, 'queen'), stand_(100, 'wings')
A = on(0.580, 0.520, 46.0)
queen.matrix_world = Matrix.Translation(A) @ Matrix.Rotation(-0.20, 4, 'X') @ face @ Matrix.Scale(3.35, 4) @ Matrix.Translation((0, 0, -6.4))
wings.matrix_world = Matrix.Translation(A + Vector((0, 5.0, 5.5))) @ Matrix.Rotation(-0.16, 4, 'X') @ face @ Matrix.Scale(5.3, 4)
# Her arms, up and out over whoever's there: turned at the shoulder and the elbow, the sleeves left hanging.
bpy.context.view_layer.update()
def about(at, q): return Matrix.Translation(Vector(at)) @ Matrix.Rotation(q, 4, 'Y') @ Matrix.Translation(-Vector(at))
by = {o: o.name.split('.')[0] for o in queen.children}
for s in (-1, 1):
    mine = [o for o, nm in by.items() if nm in ('Shoulder', 'Upper', 'Fore', 'Cuff', 'Sleeve', 'Hand', 'Claw') and o.matrix_local.translation.x * s > 0.5 and o.matrix_local.translation.z > 1.5]
    get = lambda nm: next(o for o in mine if by[o] == nm).matrix_local.translation
    sh = get('Shoulder').copy(); el = sh.lerp(get('Upper'), 1.95); wr = get('Hand').copy()
    A1, A2 = about(sh, -s * UP), about(sh, -s * UP) @ about(el, -s * BEND)
    wr2 = A2 @ wr
    for o in mine:
        nm = by[o]
        if nm in ('Fore', 'Cuff', 'Hand', 'Claw'): o.matrix_local = A2 @ o.matrix_local
        elif nm == 'Sleeve': o.matrix_local = Matrix.Translation(wr2) @ Matrix.Rotation(-s * 0.35, 4, 'Y') @ Matrix.Translation(-wr) @ o.matrix_local
        else: o.matrix_local = A1 @ o.matrix_local
    # What she's about to throw.
    bpy.context.view_layer.update()
    orb = queen.matrix_world @ wr2 + Vector((s * 0.6, -3.2, 3.0))
    thing(sphere(), lit(hexc('#7dffe6'), 8), 'orb', Matrix.Translation(orb) @ Matrix.Scale(2.5, 4))
    for k in range(5):
        a = k * 2.4 + s; thing(sphere(24, 12), lit(hexc('#7dffe6'), 5), 'spark', Matrix.Translation(orb + Vector((math.cos(a), -0.3, math.sin(a))) * (2.3 + 0.35 * (k % 3))) @ Matrix.Scale(0.34 + 0.12 * (k % 2), 4))
    point(orb + Vector((0, -2, 0)), 2600, (0.3, 1.0, 0.85), 1.2)
# You.
p = froggy(at=Vector((-7.0, 0.5, 2.02)), turn=aim((0.28, 1, 0.0), (0.02, 0.10, 1)), face='grit', chest=(0, -6, 0), head=dict(look=A),
    armR=dict(to=(-1.75, 0.35, 0.15), bend=(-0.45, 0.25, 0.1), palm=(1, 0, 0), hand_at=(-0.2, 0.35, -1), curl=1.25, spread=0.15, thumb=0.1, local=True),
    armL=dict(to=(1.65, 0.0, 0.0), bend=(0.45, 0.2, 0.1), palm=(-1, 0, 0), hand_at=(0.15, 0.1, -1), curl=1.2, spread=0.15, thumb=0.2, local=True),
    legL=dict(to=(0.95, 0.15, -2.0), bend=(0.1, -0.1, 0), local=True), legR=dict(to=(-0.95, -0.1, -2.0), bend=(-0.1, -0.1, 0), local=True))
P = [p]
bat = prop('weapon', 'Bat')
hold(p, 'R', bat, 1.0)
# Where they stand: dark glass, with her light in it.
floor = plastic(hexc('#1a0a18'), 0.14, 0.8, name='floor')
thing(drum(60, 1.0, 0.1, 128), floor, 'floor', Matrix.Translation((0, 24, -0.5)))
rim = lit(hexc('#35f0cc'), 2.2)
for r in (14.0, 22.0):
    thing(ring_mesh(r * 2, 0.10, 200, 8), rim, 'ring', Matrix.Translation((0, 24, 0.02)))
# Behind her: the moon, stars, black cloud.
F = S.f
big = moon(CAM + (on(0.580, 0.34, 1.0) - CAM) * 300, 128, S.cam)
for n_ in big.active_material.node_tree.nodes: # a red one
    if n_.type == 'VALTORGB': n_.color_ramp.elements[0].color, n_.color_ramp.elements[1].color = (*hexc('#e0200f'), 1), (*hexc('#ff6a1c'), 1)
    if n_.type == 'MIX': n_.inputs[7].default_value = (*hexc('#ff9a3c'), 1)
    if n_.type == 'EMISSION': n_.inputs[1].default_value = 1.25
stars(CAM, F, 700, 5, 700)
skyball([(-1, hexc('#0c0204')), (-0.05, hexc('#7a1426')), (0.10, hexc('#5a0f24')), (0.35, hexc('#2c081a')), (1, hexc('#0c0310'))], 1.0)
# Her light on you.
glow = [area(A + Vector((0, -6, 0)), (0, 0, 2), 9, 5200, (0.25, 1.0, 0.85))]
area((-13, 7, 6), (-7.0, 0.5, 3), 2.2, 1500, (0.30, 1.0, 0.85)); area((-1, 7, 6), (-7.0, 0.5, 3), 2.2, 1600, (1.0, 0.45, 0.25))
only(area(CAM + Vector((-8, 6, 7)), (-7.0, 0.5, 2), 3, 1500, (1.0, 0.88, 0.78)), [p.root])
only(area(on(0.62, 0.95, 20), A, 7, 16000, (0.88, 1.0, 0.98)), [queen]); only(area(on(0.05, 0.05, 24), A, 7, 12000, (0.7, 0.85, 1.0)), [queen]); only(area(on(0.5, 0.6, 16), A, 12, 26000, (0.6, 1.0, 0.95)), [wings])
c = S.camera()
out = __file__.rsplit('/', 2)[0] + '/out/boss_' + name
render(None, w, h, spp, exr=out + '.exr', crop=crop); print('done', round(time.time() - T0, 1))
from comp import *
x = load(out + '.exr')[..., :3]
save(grade(bloom(x, 1.1, 0.35), 1.05, 1.12, contrast=1.12, vignette=0.22), out + '.png')

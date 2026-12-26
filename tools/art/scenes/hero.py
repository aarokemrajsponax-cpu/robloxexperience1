"""The hero shot. python hero.py [name] [w h samples] [plain]"""
import sys, time
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from cast import *
from star import cocoon
from fx import *
LAYER = 'all'
NOLOOK = '--quiet' in sys.argv
if NOLOOK: sys.argv.remove('--quiet')
CROP = None
if '--crop' in sys.argv:
    i = sys.argv.index('--crop'); CROP = [float(v) for v in sys.argv[i + 1:i + 5]]; del sys.argv[i:i + 5]
if '--people' in sys.argv:
    sys.argv.remove('--people'); LAYER = 'people'
t0 = time.time()
name = sys.argv[1] if len(sys.argv) > 1 else 'a'
w, h, spp = (int(v) for v in (sys.argv[2:5] if len(sys.argv) > 4 else (768, 432, 16)))
fresh(); kitbox()
EGG = Vector((0.0, -0.9, 6.25)) # the middle of the cocoon
SIZE = 0.78
CAM = Vector((0.0, -8.7, 2.35))
EGGY = cocoon('Legendary', Matrix.Translation(EGG) @ Matrix.Rotation(0.14, 4, 'Y') @ Matrix.Rotation(0.30, 4, 'X') @ Matrix.Rotation(0.2, 4, 'Z') @ Matrix.Scale(SIZE, 4), without=('Star', 'Bead'))
def at(x, y, z):
    return EGG + Vector((x, y, z))
def leap(who, neck, spine, front, face, look=None, up=(0, 0, 1), headturn=(0, 0, 0), size=1.0, chest=(0, 0, 0), **k):
    """Somebody in the air: where their neck is (from the cocoon), which way their back runs (hips to neck),
    where their front looks; the head is held up by itself."""
    d = Vector(spine).normalized()
    t = flying(d, front)
    hips = EGG + Vector(neck) - d * 2.0 * size
    return who(at=hips, turn=t, face=face, size=size, chest=chest, head=dict(look=look or CAM + Vector((0, 1, 1)), up=up, turn=headturn), **k)
def reach(x, y, z, **k):
    """A hand held out to the cocoon, open, from there."""
    d = dict(to=at(x, y, z), palm=-Vector((x, y * 0.6, z)), curl=0.3, spread=0.95, thumb=1)
    d.update(k); return d
PEOPLE = []
# In the middle, both arms up under it.
PEOPLE.append(hero(at=(0.05, 0.25, 0.62), turn=aim((0.1, -1, 0.05), (0.06, -0.05, 1)), chest=(-4, 5, 4), face='yikes_u', head=dict(turn=(6, -8, -7)),
     armL=dict(to=at(1.36, -0.75, -1.5), palm=(-0.95, 0.45, 0.25), bend=(0.62, -0.25, -0.1), hand_at=(-0.12, 0.05, 1), curl=[0.35, 0.4, 0.45, 0.5], spread=0.75, thumb=0.7, hand=0.92), armR=dict(to=at(-1.40, -0.75, -1.35), palm=(0.95, 0.45, 0.25), bend=(-0.62, -0.25, -0.1), hand_at=(0.12, 0.05, 1), curl=[0.35, 0.4, 0.45, 0.5], spread=0.75, thumb=0.7, hand=0.92),
     legL=dict(to=(1.25, -1.0, -0.75), bend=(0.4, -0.9, 0.3), toe=(0.3, -1, 0.3)), legR=dict(to=(-0.95, 1.3, -0.9), bend=(-0.3, -0.5, -0.4), toe=(0, -0.6, -1)), wind=(0.2, 0.4, 0.3)))
# Left, closest: blue, all teeth.
PEOPLE.append(leap(blue, (-5.15, -0.2, -0.95), (0.8, -0.2, 0.46), (0.1, -1, -0.25), 'grit_r', look=at(0.5, -7, -2.9), up=(0.26, 0, 1),
     armL=reach(-2.36, -1.5, -2.10, bend=(0, -0.2, -0.5)), armR=reach(-2.5, -0.2, 0.55, bend=(-0.1, 0, 0.8)),
     legR=dict(to=(0.7, 0.7, -1.9), bend=(0, -0.6, -0.3), local=True), legL=dict(to=(-0.9, 0.2, -2.0), bend=(-0.2, -0.6, 0), local=True)))
# Right: ninja, scarf behind.
PEOPLE.append(leap(ninja, (5.25, 0.6, -0.35), (-0.8, -0.2, 0.36), (-0.1, -1, -0.25), 'ninja_l', look=at(-0.5, -7, -2.8), up=(-0.26, 0, 1),
     armR=reach(2.75, -0.9, -1.35, bend=(0, -0.2, -0.5)), armL=dict(to=at(7.6, 0.6, 1.9), palm=(0, 0.3, -1), bend=(0, -0.3, 0.5), curl=0.9, spread=0.5),
     legL=dict(to=(-0.7, 0.7, -1.9), bend=(0, -0.6, -0.3), local=True), legR=dict(to=(0.9, 0.2, -2.0), bend=(0.2, -0.6, 0), local=True),
     scarf=[([at(6.4, 1.6, 0.9), at(7.6, 1.9, 1.5), at(9.2, 2.0, 0.9)], 0.8), ([at(6.3, 1.8, 0.4), at(7.6, 2.1, 0.5), at(8.8, 2.2, 1.1)], 0.7)]))
# Up left: pink, tails flying, one arm down to it.
PEOPLE.append(leap(pink, (-3.9, 2.0, 3.35), (0.72, -0.35, -0.42), (0.1, -1, -0.35), 'starry_d', look=at(1.0, -9, -2.4), up=(0.3, 0, 1),
     armR=reach(-1.25, 0.4, 2.75, bend=(-0.1, 0, 0.6)), armL=dict(to=at(-6.0, 1.2, 1.9), palm=(0, -1, -0.4), bend=(-0.3, -0.2, -0.3), curl=0.4, spread=0.9, thumb=1),
     legR=dict(to=(0.6, 0.6, -2.0), bend=(0, -0.4, 0), local=True), legL=dict(to=(-0.9, 0.1, -2.0), bend=(-0.2, -0.6, 0), local=True)))
# Up right: red, shouting.
PEOPLE.append(leap(red, (3.95, 2.0, 3.3), (-0.72, -0.35, -0.42), (-0.1, -1, -0.35), 'whoop_d', look=at(-1.0, -9, -2.4), up=(-0.3, 0, 1),
     armL=reach(1.3, 0.4, 2.7, bend=(0.1, 0, 0.6)), armR=dict(to=at(6.7, 1.7, 3.3), palm=(0, -1, -0.4), bend=(0.3, -0.2, -0.3), curl=0.4, spread=0.9, thumb=1),
     legL=dict(to=(-0.6, 0.6, -2.0), bend=(0, -0.4, 0), local=True), legR=dict(to=(0.9, 0.1, -2.0), bend=(0.2, -0.6, 0), local=True)))
# In the air.
P = Vector((0, -8.7, 2.35))
def on(x, y, d):
    """The point d studs in front of the camera, at x, y of the picture (0 to 1, from the top left)."""
    u, v = (x - 0.5) * 36, (0.5 - y) * 20.25
    c, k = math.cos(TILT), math.sin(TILT)
    u, v = u * c - v * k, u * k + v * c
    f = (Vector((0.05, 0, 5.74)) - CAM).normalized(); r = f.cross(Vector((0, 0, 1))).normalized(); up = r.cross(f)
    return CAM + (f * 19.5 + r * u + up * v).normalized() * d
TILT = math.radians(-5)
rnd = random.Random(12)
def rush(frm, to, n, spread, c, wide=(0.05, 0.2), bow=0.0, a=0.6, d=(15, 12)):
    """n lines between two places in the picture, side by side, ending at different points."""
    A, B = Vector((*frm, 0)), Vector((*to, 0))
    side = Vector((-(B - A).y * 16 / 9, (B - A).x, 0)).normalized()
    side.y *= 1.0; side.x *= 9 / 16
    for k in range(n):
        o = (k + 0.5) / n * 2 - 1 + rnd.uniform(-0.15, 0.15)
        s0, s1 = rnd.uniform(-0.1, 0.35), 1 - rnd.uniform(0, 0.22)
        q = [A.lerp(B, s0 + (s1 - s0) * t) + side * (o * spread * (1.25 - 0.25 * t) + bow * math.sin(math.pi * t)) for t in (0, 0.33, 0.66, 1)]
        streak([on(v.x, v.y, d[0] + (d[1] - d[0]) * t) for v, t in zip(q, (0, 0.33, 0.66, 1))], rnd.uniform(*wide), fading(hexc(c), 1.6, a1=a * rnd.uniform(0.6, 1), mid=rnd.uniform(0.5, 0.7)))
for _ in range(36): rnd.random() # (Where a fourth lot of lines was: the rest stay as they were.)
rush((-0.05, -0.04), (0.23, 0.17), 6, 0.09, '#ffc0dc', d=(18, 14))
rush((1.05, -0.06), (0.75, 0.15), 6, 0.09, '#ffcf8c', d=(18, 14))
rush((1.08, 0.86), (0.90, 0.52), 6, 0.11, '#ff9a90', d=(16, 13))
pm, _, pb = shader('blossom'); put(pb, color=hexc('#ffb6d0'), rough=0.55, sheen=0.3, glow=hexc('#ff9ec0'), power=0.12)
petals([(on(x, y, d), s_) for x, y, d, s_ in ((0.30, 0.10, 10, 0.34), (0.045, 0.36, 9, 0.36), (0.33, 0.72, 7, 0.30), (0.71, 0.77, 7.5, 0.34), (0.86, 0.86, 9, 0.36), (0.66, 0.05, 11, 0.34), (0.95, 0.30, 10, 0.32), (0.24, 0.90, 8, 0.32), (0.44, 0.07, 12, 0.32), (0.12, 0.10, 11, 0.36), (0.79, 0.68, 8.5, 0.26), (0.02, 0.55, 8, 0.3), (0.90, 0.10, 12, 0.3), (0.37, 0.90, 7, 0.24))], pm)
drops([(on(0.4465, 0.655, 6.3), (-0.8, 0, 0.75), 0.19), (on(0.431, 0.712, 6.3), (-1, 0, 0.3), 0.13), (on(0.6175, 0.645, 6.3), (0.8, 0, 0.75), 0.19), (on(0.6335, 0.70, 6.3), (1, 0, 0.25), 0.13)], water())
print('built', round(time.time() - t0, 1))
# Light: a soft key from the front, the low sun behind, and the cocoon itself.
world([(-1, hexc('#5a4a98')), (-0.05, hexc('#d8a8b0')), (0.15, hexc('#a48ad8')), (0.4, hexc('#6a68d8')), (1, hexc('#3a3fb0'))], 0.62)
area((-6.5, -12, 9.5), (0, 0, 5), 6, 1250, (1, 0.95, 0.9))
sun((-0.35, -1, -0.62), 10, (1, 0.78, 0.50), 0.03)
area((9, 7, 10), (0, 0, 6), 6, 1500, (0.72, 0.62, 1.0))
for l in (point(EGG + Vector((0, -0.2, 0)), 2000, (1, 0.60, 0.16), 1.2), point(EGG + Vector((0, -2.4, 0.3)), 230, (1, 0.66, 0.22), 0.8)):
    only(l, [p.root for p in PEOPLE], through=True)
# (The cocoon has lamps of its own: gold is only as good as what it reflects.)
for l in (area(EGG + Vector((-3.5, -6, 4.5)), EGG, 2.2, 210, (1, 0.88, 0.62)), area(EGG + Vector((4.0, -4.5, -3.5)), EGG, 3, 330, (1, 0.60, 0.28)), area(EGG + Vector((-3.0, -4.0, -4.0)), EGG, 3, 200, (1, 0.66, 0.34)), area(EGG + Vector((3.5, -5.5, 3.0)), EGG, 0.7, 90, (1, 0.95, 0.85))):
    only(l, [EGGY])
TILT = math.radians(-5)
camera(CAM, (0.05, 0, 5.74), 19.5, TILT)
out = __file__.rsplit('/', 2)[0] + '/out/hero_%s' % name
render(None, w, h, spp, clear=True, exr=out + '.exr', crop=CROP)
print('done', round(time.time() - t0, 1))
# A quick look at it, on a plain sky.
from comp import *
p = load(out + '.exr'); hh, ww = p.shape[:2]
yy = np.linspace(0, 1, hh)[:, None, None]
stops = [(0, '#2f2596'), (0.45, '#6f56dc'), (0.8, '#e79cc0'), (1, '#ffd0a0')]
sky = np.zeros((hh, ww, 3), np.float32)
for (a, ca), (b, cb) in zip(stops, stops[1:]):
    m = (yy >= a) & (yy <= b); t = (yy - a) / (b - a)
    sky = np.where(m, np.array(hexc(ca)) * (1 - t) + np.array(hexc(cb)) * t, sky)
f = grade(bloom(over(p, sky.astype(np.float32)), 1.1, 0.4)); save(f, out + '.png')
small = Image.open(out + '.png').resize((300, 169), Image.LANCZOS); small.save(out + '_small.png')

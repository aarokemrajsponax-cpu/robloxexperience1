"""BONK: one frying pan, one face, and the cocoon that isn't theirs any more. Side on, two people, one flat bright colour."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from props import *
name, w, h, spp, crop = options('bonk')
fresh(); kitbox()
S = Shot((0, -12, 1.4), (0, 0, 3.0), 26, 4); on, way = S.on, S.way
M = Matrix((S.r, S.f, S.u)).transposed().to_4x4()
P = []
# Her: all the way through the swing, up on one foot.
p = S.leap(pink, on(0.215, 0.600, 10.0), (0.34, 0.94, 0.05), (0.70, -0.02, 0.72), 'whoop_r', look=S.cam + S.r * 5.0 - S.u * 0.2, up=(0.12, 1, 0), size=1.08, chest=(0, -10, 0),
    armR=dict(to=on(0.425, 0.725, 9.9), bend=(-0.1, -0.7, 0.35), palm=(0.76, -0.65, 0), hand_at=(0.25, 0.2, 1), curl=1.25, spread=0.15, thumb=0.1),
    armL=dict(to=on(0.045, 0.330, 10.4), bend=(-0.3, 0.1, 0.0), palm=(0.2, 0, 1), hand_at=(-0.5, 0.85, 0.1), curl=0.2, spread=1.0, thumb=1),
    legL=dict(to=on(0.360, 1.03, 9.6), bend=(0.4, 0.2, 0.3)), legR=dict(to=on(0.040, 0.985, 10.8), bend=(-0.2, 0.3, 0.2), foot=(-0.9, -0.35, 0)), wind=(-0.4, 0.1, 0), tails=dict(), plain=True)
P.append(p)
# Him: his face has just met it, and the rest of him is leaving.
q = S.leap(blue, on(0.775, 0.570, 9.9), (0.30, 0.94, 0.0), (-0.72, 0.10, 0.70), 'bonk', look=S.cam - S.r * 3.0 + S.u * 3.0, up=(0.52, 0.86, 0), size=1.12, headturn=(0, 0, 0),
    armL=dict(to=on(0.945, 0.330, 9.7), bend=(0.35, -0.2, 0.2), palm=(-0.2, 0.0, 1), hand_at=(0.55, 0.85, 0.1), curl=0.1, spread=1.0, thumb=1),
    armR=dict(to=on(0.640, 0.800, 8.9), bend=(-0.3, -0.35, 0.3), palm=(-0.3, -0.2, 1), hand_at=(-0.8, -0.4, 0.3), curl=0.15, spread=1.0, thumb=1),
    legL=dict(to=on(0.930, 0.930, 9.6), bend=(0.3, 0.3, 0.2), foot=(0.8, -0.5, 0.1)), legR=dict(to=on(0.700, 1.05, 9.8), bend=(-0.2, 0.2, 0.3)), wind=(0.5, 0.2, 0))
P.append(q)
pan = hold(p, 'R', prop('weapon', 'Pan'), 1.35, 0.1, roll=float(os.environ.get("ROLL", 0.2)))
egg = cocoon('Epic', Matrix.Translation(on(0.470, 0.175, 9.6)) @ M @ Matrix.Rotation(0.42, 4, 'Y') @ Matrix.Rotation(-0.15, 4, 'X') @ Matrix.Scale(0.50, 4), without=('Star',))
# Where it landed: a jagged star, white on red.
def spiky(r, inner, n, seed):
    rnd = random.Random(seed); out = []
    for k in range(2 * n):
        a = math.pi * k / n; q_ = r * (rnd.uniform(0.86, 1.18) if k % 2 == 0 else inner * rnd.uniform(0.9, 1.1)); out.append((math.sin(a) * q_, math.cos(a) * q_))
    return out
X = (0.640, 0.400)
for r, inner, d, c, pw in ((3.05, 0.62, 12.2, '#ff3b30', 0.9), (2.45, 0.60, 12.0, '#ffffff', 1.15)):
    o = thing(flat(spiky(r, inner, 13, 4), 0.16, 0.03), lit(hexc(c), pw), 'burst', Matrix.Translation(on(*X, d)) @ M); o.visible_shadow = False; o.visible_diffuse = False
# Teeth, stars and sweat.
sunny = inlit((1.0, 0.62, 0.08), (1.0, 0.86, 0.45), 0.35, 0.0, 0.2, 0.5, tint=(1.0, 0.9, 0.6))
for x, y, d, r, t in ((0.865, 0.120, 9.0, 0.40, 0.3), (0.955, 0.205, 9.4, 0.27, -0.3), (0.745, 0.085, 9.4, 0.30, 0.1)):
    thing(flat(star(r, 0.52), r * 0.42, r * 0.16), sunny, 'star', Matrix.Translation(on(x, y, d)) @ M @ Matrix.Rotation(t, 4, 'Y') @ Matrix.Rotation(0.3, 4, 'Z'))
drops([(on(x, y, 8.6), S.way(a, b), q_) for x, y, a, b, q_ in ((0.660, 0.265, -0.3, 1, 0.24), (0.705, 0.215, 0.1, 1, 0.18), (0.565, 0.640, -1, -0.6, 0.20))], water())
world([(-1, hexc('#ffb52e')), (0, hexc('#ffe9b0')), (0.4, hexc('#ffffff')), (1, hexc('#fff3d8'))], 0.75)
area(S.cam + Vector((-5, -1, 7)), (0, 0, 3), 5, 1500, (1, 0.97, 0.92)); area(S.cam + Vector((8, 2, 1)), (0, 0, 3), 5, 650, (1, 0.93, 0.8))
area((-7, 6, 9), (0, 0, 3), 4, 1700, (1.0, 0.86, 0.5)); area((7, 6, 9), (0, 0, 3), 4, 1700, (1.0, 0.86, 0.5))
only(area(on(0.36, 0.0, 6), on(0.470, 0.175, 9.6), 2, 160, (1, 0.95, 1)), [egg])
S.camera()
out = __file__.rsplit('/', 2)[0] + '/out/bonk_' + name
render(None, w, h, spp, clear=True, exr=out + '.exr', crop=crop); print('done', round(time.time() - T0, 1))
# What's behind them: beams of two yellows out of where it landed.
from comp import *
p = load(out + '.exr'); H, W_ = p.shape[:2]
yy, xx = np.mgrid[0:H, 0:W_].astype(np.float32); dx, dy = xx - X[0] * W_, yy - X[1] * H
a = np.arctan2(dy, dx); r = np.hypot(dx, dy) / W_
n = 18; k = np.clip((np.abs(((a / (2 * np.pi) * n) % 1) - 0.5) - 0.25) * 2 * np.pi * r * W_ / n / 1.2 + 0.5, 0, 1)[..., None]
A, B = np.array(hexc('#ffcf1f')), np.array(hexc('#ffb300'))
s = (A * k + B * (1 - k)) * (1.12 - 0.42 * np.clip(r, 0, 1)[..., None] ** 1.3)
# (Dots, fading in toward the corners, as in a comic.)
c, t = W_ / 88, math.radians(30); u, v = (xx * math.cos(t) + yy * math.sin(t)) / c, (-xx * math.sin(t) + yy * math.cos(t)) / c
dot = np.hypot((u % 1) - 0.5, (v % 1) - 0.5); big = 0.44 * np.clip((r - 0.30) / 0.42, 0, 1)
s = s * (1 - 0.20 * np.clip((big - dot) * c / 1.2 + 0.5, 0, 1)[..., None] * (big > 0.02)[..., None])
al = p[..., 3]; edge = np.clip(blur(al, W_ / 960 * 5) * 1.0, 0, 1)
s = s * (1 - 0.35 * edge[..., None])
save(grade(bloom(over(p, s.astype(np.float32)), 1.3, 0.18), 1.0, 1.12, contrast=1.10, vignette=0.10), out + '.png')

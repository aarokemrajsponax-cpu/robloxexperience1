"""Level 1, level 100: the same person twice, a slanted line down the middle. SIDE=left|right draws a half; SIDE=both puts them together."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from props import *
name, w, h, spp, crop = options('split')
OUT = __file__.rsplit('/', 2)[0] + '/out/split_' + name
SIDE = os.environ.get('SIDE', 'both')
if SIDE in ('left', 'right'):
    fresh(); kitbox()
    S = Shot((0, -12, 1.8), (0, 0, 2.9), 27, 0); on, way = S.on, S.way
    M = Matrix((S.r, S.f, S.u)).transposed().to_4x4()
def shades(p):
    """Two dark lenses and a bar."""
    black = plastic(hexc('#0e0c16'), 0.08, 1.0, name='lens'); g = goldy(0.18)
    for s in (-1, 1):
        q = [(-0.36, 0.17), (0.36, 0.20), (0.38, -0.02), (0.24, -0.24), (-0.18, -0.24), (-0.36, -0.06)]
        p.on(flat([(s * x, z) for x, z in q], 0.12, 0.045), black, Matrix.Translation((s * 0.42, -0.94, 0.12)))
        p.on(rounded(0.06, 0.9, 0.10, 0.03, 2), black, Matrix.Translation((s * 0.93, -0.50, 0.22)))
        p.on(flat([(s * x, z) for x, z in ((-0.20, 0.10), (-0.08, 0.10), (-0.20, -0.14), (-0.30, -0.10))], 0.02, 0.004), lit(hexc('#cfe4ff'), 0.9), Matrix.Translation((s * 0.42, -1.01, 0.12)))
    p.on(rounded(0.24, 0.10, 0.09, 0.03, 2), black, Matrix.Translation((0, -0.95, 0.24)))
if SIDE == 'left':
    # Level 1: rain, a duck, and the plainest cocoon there is.
    p = red(at=on(0.270, 0.880, 11.0), turn=aim((0.10, -1, 0), (0.03, -0.10, 1)), face='sad', chest=(2, 0, 0), size=1.25, head=dict(look=S.cam + Vector((0.4, 0, -1.7)), turn=(0, 0, 5)),
        armR=dict(to=(-0.80, -1.40, 0.42), bend=(-0.55, 0.1, -0.3), palm=(0.8, 0.0, 0.55), hand_at=(0.75, -0.55, 0.1), curl=0.5, spread=0.4, thumb=0.6, local=True),
        armL=dict(to=(0.80, -1.40, 0.42), bend=(0.55, 0.1, -0.3), palm=(-0.8, 0.0, 0.55), hand_at=(-0.75, -0.55, 0.1), curl=0.5, spread=0.4, thumb=0.6, local=True),
        legL=dict(to=(0.55, 0.0, -2.0), bend=(0.05, -0.1, 0), local=True), legR=dict(to=(-0.55, 0.0, -2.0), bend=(-0.05, -0.1, 0), local=True))
    egg = cocoon('Common', p.root.matrix_world @ Matrix.Translation((0, -1.45, 0.92)) @ Matrix.Rotation(0.12, 4, 'Y') @ Matrix.Scale(0.30, 4))
    d = prop('run', 'duck'); stand(d, on(0.075, 1.00, 9.6), (0.45, -1, 0), 0.82, 0.05, -0.05)
    world([(-1, hexc('#2c3440')), (0, hexc('#7c8a9c')), (0.5, hexc('#a9b8c9')), (1, hexc('#8494a8'))], 0.8)
    area((-5, -9, 9), (-3, 0, 3), 5, 1300, (0.92, 0.95, 1.0)); area((3, 4, 8), (-3, 0, 3), 3, 700, (0.75, 0.88, 1.0)); area((-9, 3, 6), (-3, 0, 3), 3, 700, (0.75, 0.88, 1.0))
elif SIDE == 'right':
    # Level 100: a crown, a dragon, a lion of gold, and the best one of all held up high.
    p = red(at=on(0.725, 0.850, 12.6), turn=aim((-0.14, -1, 0.06), (0.05, 0.06, 1)), face='rich', chest=(-6, 0, 0), size=1.18, head=dict(look=S.cam + Vector((0.0, 0, 0.6)), turn=(0, 0, -6)),
        armR=dict(to=on(0.592, 0.430, 11.6), bend=(-0.40, 0.1, -0.2), palm=(0.25, 0.0, 1), hand_at=(-0.55, -0.45, 0.55), curl=0.35, spread=0.9, thumb=0.9),
        armL=dict(to=(1.55, -0.55, 0.55), bend=(0.85, 0.2, 0.0), palm=(-1, 0.1, 0), hand_at=(-0.7, -0.35, 0.05), curl=0.9, spread=0.4, thumb=0.7, local=True),
        legL=dict(to=(0.95, -0.2, -2.0), bend=(0.1, -0.1, 0), local=True), legR=dict(to=(-0.75, 0.1, -2.0), bend=(-0.1, -0.1, 0), local=True))
    shades(p)
    c = prop('icon', 'Crown'); lo, hi = bounds(c); c.parent = p.crown
    c.matrix_local = Matrix.Translation((0.05, 0.0, 0.94)) @ Matrix.Rotation(0.10, 4, 'Y') @ Matrix.Scale(1.45 / (hi.x - lo.x), 4) @ Matrix.Translation(-Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z)))
    egg = cocoon('Celestial', Matrix.Translation(on(0.590, 0.240, 11.5)) @ M @ Matrix.Rotation(-0.12, 4, 'Y') @ Matrix.Scale(0.40, 4), 0.6)
    l = prop('golden', 'lion', without=('Pool', 'Ring', 'Ray', 'Spark', 'Aura', 'Gem')); stand(l, on(0.900, 0.880, 12.0), (-0.32, -1, 0), 0.86)
    r = prop('run', 'dragon', without=('Pool', 'Ring', 'Ember', 'Aura', 'Gem')); stand(r, on(0.900, 0.440, 17.0), (-0.35, -1, 0), 0.95, -0.10, 0.1)
    rnd = random.Random(5)
    for x, y, d, q in ((0.775, 0.130, 14.0, 0.70), (0.800, 0.420, 14.5, 0.62), (0.555, 0.760, 8.6, 0.62), (0.545, 0.520, 13.0, 0.60), (0.630, 0.690, 9.0, 0.50)):
        pose_at(prop('icon', 'Coin'), on(x, y, d), M, q, rnd.uniform(-1.1, 1.1), rnd.uniform(-0.8, 0.8), rnd.uniform(-0.6, 0.6))
    world([(-1, hexc('#3a7a50')), (0, hexc('#e8ffe0')), (0.5, hexc('#ffffff')), (1, hexc('#fff4d8'))], 0.75)
    area((-1, -11, 9), (3, 0, 3), 5, 1500, (1, 0.96, 0.88)); area((9, 3, 9), (3, 0, 3), 3, 1500, (1.0, 0.80, 0.42)); area((-4, 4, 9), (3, 0, 3), 3, 1500, (1.0, 0.84, 0.5))
    only(area(on(0.52, 0.02, 6.5), on(0.590, 0.240, 11.5), 2, 160, (1, 0.97, 1)), [egg])
if SIDE != 'both':
    S.camera(); render(None, w, h, spp, clear=True, exr=OUT + '_' + SIDE + '.exr', crop=crop); print('done', SIDE, round(time.time() - T0, 1)); sys.exit()
from comp import *
from PIL import Image, ImageDraw, ImageFont, ImageFilter
L, R = load(OUT + '_left.exr'), load(OUT + '_right.exr'); H, W_ = L.shape[:2]
yy, xx = np.mgrid[0:H, 0:W_].astype(np.float32); u, v = xx / W_, yy / H
line = 0.545 - 0.11 * v # where the two meet, slanting
# Left: grey, going darker down, with rain.
a = np.array(hexc('#6d7c90')) * (1 - v[..., None]) + np.array(hexc('#39434f')) * v[..., None]
rnd = np.random.RandomState(4); im = Image.new('L', (W_, H)); dr = ImageDraw.Draw(im)
for _ in range(150):
    x, y, q = rnd.uniform(-0.05, 0.6) * W_, rnd.uniform(-0.1, 1) * H, rnd.uniform(0.04, 0.10) * H
    dr.line((x, y, x - q * 0.22, y + q), fill=int(rnd.uniform(50, 150)), width=max(1, round(W_ / 960 * rnd.uniform(1, 2.2))))
rain = np.asarray(im, np.float32)[..., None] / 255
left = saturate(over(L, (a + rain * 0.16).astype(np.float32)), 0.45) + rain * 0.10
# Right: beams of gold from behind them.
cx, cy = 0.715 * W_, 0.46 * H; an = np.arctan2(yy - cy, xx - cx); rr = np.hypot(xx - cx, yy - cy) / W_; n = 20
k = np.clip((np.abs(((an / (2 * np.pi) * n) % 1) - 0.5) - 0.25) * 2 * np.pi * rr * W_ / n / 1.2 + 0.5, 0, 1)[..., None]
b = (np.array(hexc('#3ddc6a')) * k + np.array(hexc('#16b85a')) * (1 - k)) * (1.5 - 1.5 * np.clip(rr, 0, 0.6)[..., None])
right = over(R, b.astype(np.float32))
m = np.clip((u - line) * W_ / 1.5 + 0.5, 0, 1)[..., None]
x = left * (1 - m) + right * m
edge = np.clip((0.0065 - np.abs(u - line)) * W_ / 1.5 + 0.5, 0, 1)[..., None]
x = x * (1 - edge) + 1.25 * edge
x = grade(bloom(x.astype(np.float32), 1.3, 0.18), 1.0, 1.10, contrast=1.08, vignette=0.08)
save(x, OUT + '.png')
# The words.
im = Image.open(OUT + '.png').convert('RGBA'); K = W_ / 960; font = '/home/user/robloxexperience1/tools/ui/fonts/FredokaOne.ttf'
def word(text, cx, cy, size, fill, turn, stroke='#1b1230'):
    f = ImageFont.truetype(font, round(size * K)); t = Image.new('RGBA', (W_, H)); d = ImageDraw.Draw(t)
    s = Image.new('RGBA', (W_, H)); ImageDraw.Draw(s).text((W_ / 2, H / 2 + 5 * K), text, font=f, fill=stroke, anchor='mm', stroke_width=round(9 * K), stroke_fill=stroke)
    d.text((W_ / 2, H / 2), text, font=f, fill=fill, anchor='mm', stroke_width=round(8 * K), stroke_fill=stroke)
    d.text((W_ / 2, H / 2), text, font=f, fill=fill, anchor='mm')
    s.alpha_composite(t); s = s.rotate(turn, Image.BICUBIC, translate=(round(cx * W_ - W_ / 2), round(cy * H - H / 2))); im.alpha_composite(s)
word('LEVEL 1', 0.215, 0.110, 68, '#e9eef5', 3)
word('LEVEL 100', 0.770, 0.900, 80, '#ffd62e', 3)
im.convert('RGB').save(OUT + '.png')

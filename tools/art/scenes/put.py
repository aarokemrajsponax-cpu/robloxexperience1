"""Stacks the layers. python put.py people.exr scape.exr out.png [w h]"""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from comp import *
O = __file__.rsplit('/', 2)[0] + '/out/'
def mend(x, spots):
    """Skin over a speck (something that pokes through): (x, y, how big, all as parts of the width and height)."""
    h, w = x.shape[:2]
    for u, v, r in spots:
        R = r * w; a, b = int(u * w), int(v * h); n = int(R * 5)
        y0, x0 = max(b - n, 0), max(a - n, 0); q = x[y0:b + n, x0:a + n]
        yy, xx = np.mgrid[y0:y0 + q.shape[0], x0:x0 + q.shape[1]].astype(np.float32)
        d = np.hypot(xx - u * w, yy - v * h) / R
        keep = (d > 1).astype(np.float32)[..., None]
        fill = blur(q * keep, R * 0.6) / np.maximum(blur(keep[..., 0], R * 0.6)[..., None], 1e-4)
        k = np.clip((1.3 - d) / 0.3, 0, 1)[..., None]
        x[y0:b + n, x0:a + n] = q * (1 - k) + fill * k
    return x
def stack(people, scape, w, h, egg=(0.505, 0.42), soft=1.7, k=1.0, warm=(1.0, 0.42, 0.20), vivid=1.12, beam=(1.0, 0.66, 0.40), front=None, glow=1.0, glints=(), haze=None, lift=0, cool=(1, 1, 1), dim=0.35, wide=0.16, spots=()):
    p = fit(load(people), w, h); s = fit(load(scape)[..., :3], w, h)
    s = blur(s, soft * w / 960)
    # (Quieter behind them than it is by itself, so people stand out.)
    s = saturate(s * np.array(cool, np.float32), vivid) * 0.92 * k
    ex, ey = egg
    # The light from it: a soft pool, then beams.
    H = halo(h, w, ex, ey, wide, 1.7)[..., None]
    s = s * (1 - dim * halo(h, w, ex, ey, 0.30, 2.0)[..., None]) + H * np.array(warm, np.float32) * 0.85 * glow
    R = blur(rays(h, w, ex, ey, 22, 5, reach=0.72), w / 960 * 2.0)[..., None]
    s = s + R * np.array(beam, np.float32) * 0.22 * glow
    if haze is not None:
        hx, hy, hw, hh, col, k_ = haze
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        s = s + (np.exp(-(((xx / w - hx) / hw) ** 2 + ((yy / h - hy) / hh) ** 2)) * k_)[..., None] * np.array(col, np.float32)
    if lift: # (A soft dark edge round everybody, so they stand off what's behind.)
        s = s * (1 - lift * np.clip(blur(p[..., 3], w * 0.014) * 1.25, 0, 1)[..., None])
    x = over(p, s)
    if front is not None:
        x = over(fit(load(front), w, h), x)
    x = mend(x, spots)
    x = bloom(x, 1.15, 0.28, tint=(1, 0.86, 0.70))
    for g in glints:
        x = glint(x, *g)
    return x
GL = (1, 0.94, 0.80)
SETS = {
    'hatch': dict(egg=(0.50, 0.52), soft=1.7, cool=(0.92, 0.80, 1.10), warm=(1.35, 0.55, 0.10), beam=(1.0, 0.62, 0.22), vivid=1.2, k=0.70, glow=1.25, dim=0.70, wide=0.24, lift=0.30, glints=[(0.5130, 0.168, 0.032, 1.1, GL, 0.0, 1.0), (0.4500, 0.262, 0.016, 0.8, GL, 0.1, 1.0), (0.5600, 0.262, 0.016, 0.8, GL, 0.1, 1.0)]),
    'reach': dict(egg=(0.50, 0.345), cool=(0.45, 0.80, 1.12), soft=1.5, warm=(0.55, 1.15, 1.35), beam=(0.7, 0.95, 1.0), vivid=1.3, k=0.76, glow=1.25, dim=0.75, wide=0.20, lift=0.35, glints=[(0.4705, 0.175, 0.030, 1.0, (1, 0.95, 0.85), 0.1, 1.0), (0.566, 0.265, 0.020, 0.9, (1, 0.9, 0.7), 0.1, 1.0)]),
    'hero': dict(egg=(0.507, 0.40), haze=(0.5, 0.80, 0.42, 0.22, (1.0, 0.42, 0.40), 0.26),
                 glints=[(0.5105, 0.128, 0.050, 1.5, GL, 0.0, 1.0), (0.408, 0.398, 0.022, 1.0, GL, 0.2, 1.0), (0.5677, 0.5296, 0.020, 0.9, GL, 0.1, 1.0), (0.436, 0.166, 0.020, 0.9, GL, 0.1, 1.0)]),
    'chase': dict(spots=[(0.7638, 0.5572, 0.0045)], egg=(0.79, 0.33), soft=1.3, warm=(0.08, 0.30, 1.0), beam=(0.70, 0.86, 1.0), vivid=1.15, k=0.95, glow=0.62, haze=(0.45, 1.0, 0.7, 0.25, (0.25, 0.62, 1.0), 0.18),
                  glints=[(0.809, 0.115, 0.040, 1.3, (1, 0.97, 0.9), 0.0, 1.0), (0.695, 0.335, 0.022, 1.0, (1, 0.97, 0.9), 0.1, 1.0), (0.925, 0.36, 0.026, 1.0, (1, 0.97, 0.9), 0.1, 1.0)]),
}
if __name__ == '__main__':
    a = sys.argv; w, h = (int(a[4]), int(a[5])) if len(a) > 5 else (960, 540)
    k = dict(SETS.get(a[6], {})) if len(a) > 6 else {}
    if len(a) > 7: k['front'] = O + a[7]
    x = grade(stack(O + a[1], O + a[2], w, h, **k), 1.0, 1.1, contrast=1.12)
    im = save(x, O + a[3])
    im.resize((300, 169), Image.LANCZOS).save(O + a[3].replace('.png', '_small.png'))

"""The icon, put together: python puticon.py people.exr out.png size [sky,sky…]
(and beside it out_look.png: how it looks big, at 150 and at 60)"""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from comp import *
O = __file__.rsplit('/', 2)[0] + '/out/'
def burst(n, cx, cy, count, turn=0.0, soft=0.06):
    """Broad beams, light and dark in turn."""
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n
    a = (np.arctan2(y - cy, x - cx) / (2 * np.pi) * count + turn) % 1.0
    d = np.minimum(a, 1 - a) * 2 # 0 in the middle of a light one, 1 in the middle of a dark one
    return np.clip((0.5 - d) / soft + 0.5, 0, 1)
SKIES = {'violet': ('#e06cff', '#7a34f2', '#3414a6'), 'blue': ('#8ff2ff', '#22a8f5', '#1246c8'), 'pink': ('#ffc27a', '#ff5fa8', '#8a2be0')}
def main(src, out, n, sky='blue'):
    p = fit(load(O + src), n, n)
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n
    lin3 = lambda h: tolin(np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)], np.float32))
    d = np.hypot(x - 0.60, y - 0.48)
    t = np.clip(d / 0.78, 0, 1)[..., None]
    a, b, c = (lin3(v) for v in SKIES[sky])
    s = np.where(t < 0.5, a * (1 - t * 2) + b * (t * 2), b * (2 - t * 2) + c * (t * 2 - 1))
    s = s * (0.80 + 0.42 * blur(burst(n, 0.60, 0.50, 13, 0.1), n / 512 * 0.8)[..., None] * (0.35 + 0.65 * np.clip(d / 0.5, 0, 1))[..., None])
    # Gold light round the cocoon.
    g = np.exp(-(np.hypot(x - 0.75, y - 0.50) / 0.36) ** 2)[..., None]
    if sky == 'blue': # (Gold over blue goes grey: a paler, brighter blue instead.)
        s = s * (1 - 0.55 * g) + g * 0.55 * np.array([0.42, 1.10, 1.30], np.float32)
    else:
        s = s + g * np.array([1.0, 0.50, 0.12], np.float32) * 0.85
    # A soft dark edge round everybody, so they lift off.
    al = p[..., 3]
    s = s * (1 - 0.35 * np.clip(blur(al, n * 0.022) * 1.2, 0, 1)[..., None])
    # (The light that catches the shoulder at the edge of the picture: no brighter than the rest of the sleeve.)
    c = np.median(p[int(n * 0.74):int(n * 0.80), int(n * 0.12):int(n * 0.18), :3].reshape(-1, 3), axis=0)
    w3 = np.array([0.2126, 0.7152, 0.0722], np.float32); lum = (p[..., :3] @ w3)[..., None]; top = float(c @ w3) * 1.12
    m = np.clip((0.20 - x) / 0.10, 0, 1) * np.clip((y - 0.672) / 0.03, 0, 1) * blur(np.clip((lum[..., 0] / top - 0.72) / 0.25, 0, 1), n * 0.030)
    m = np.clip(m * 1.8, 0, 1)[..., None]
    p = np.concatenate([p[..., :3] * (1 - m) + m * c * 1.08 * p[..., 3:], p[..., 3:]], -1)
    z = over(p, s)
    z = bloom(z, 1.15, 0.26, sizes=(0.012, 0.035, 0.09), tint=(1, 0.86, 0.70))
    G = (1, 0.95, 0.82)
    for g in ((0.7435, 0.363, 0.085, 1.3, G, 0.0, 1.0), (0.545, 0.745, 0.05, 1.0, G, 0.12, 1.0), (0.925, 0.60, 0.05, 1.0, G, 0.1, 1.0)):
        z = glint(z, *g)
    im = save(grade(z, 1.0, 1.12, vignette=0.10, contrast=1.14), O + out)
    return im
if __name__ == '__main__':
    skies = sys.argv[4].split(',') if len(sys.argv) > 4 else ['blue']
    s = Image.new('RGB', (440 * len(skies), 620), (24, 25, 29))
    for i, k in enumerate(skies):
        im = main(sys.argv[1], sys.argv[2] if len(skies) == 1 else sys.argv[2].replace('.png', '_%s.png' % k), int(sys.argv[3]), k)
        s.paste(im.resize((430, 430), Image.LANCZOS), (i * 440 + 4, 4)); s.paste(im.resize((150, 150), Image.LANCZOS), (i * 440 + 20, 450)); s.paste(im.resize((60, 60), Image.LANCZOS), (i * 440 + 220, 490))
    s.save(O + sys.argv[2].replace('.png', '_look.png'))

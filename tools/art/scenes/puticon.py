"""The icon, put together: python puticon.py people.exr out.png size [sky,sky...] (and out_look.png beside it)"""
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
SKIES = {'berry': ('#ff7a3c', '#d822c8', '#4a18c8'), 'grape': ('#ff8a30', '#8f22ee', '#2a10b0'), 'violet': ('#ff5fd0', '#6a1fe0', '#1c0a6a'), 'blue': ('#5fe0ff', '#1664f0', '#0a1470'), 'fire': ('#ffb040', '#e8245c', '#4a0c80'), 'teal': ('#58ffe0', '#0a8ad0', '#101a78')}
CX, CY = 0.715, 0.56
def main(src, out, n, sky='berry'):
    p = fit(load(O + src), n, n); y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n
    lin3 = lambda h: tolin(np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)], np.float32))
    d = np.hypot(x - CX, y - CY); t = np.clip(d / 0.86, 0, 1)[..., None]
    a, b, c = (lin3(v) for v in SKIES[sky])
    s = np.where(t < 0.5, a * (1 - t * 2) + b * (t * 2), b * (2 - t * 2) + c * (t * 2 - 1))
    s = s * (0.80 + 0.95 * blur(burst(n, CX, CY, 15, 0.1), n / 512 * 0.9)[..., None])
    g = np.exp(-(d / 0.36) ** 2)[..., None]
    s = s + g * np.array([1.9, 1.05, 0.30], np.float32) * 1.1
    # Bright behind his hair, so its spikes stand out.
    s = s + np.exp(-(np.hypot(x - 0.30, y - 0.22) / 0.27) ** 2)[..., None] * np.array([0.95, 0.16, 1.05], np.float32) * 0.62
    al = p[..., 3]
    s = s * (1 - 0.40 * np.clip(blur(al, n * 0.020) * 1.2, 0, 1)[..., None] * (1 - 0.6 * g))
    # Dust in the air behind them: small and sharp far off, big and soft up close.
    r = np.random.RandomState(7)
    for k in range(60):
        a, q = r.uniform(0, 6.283), r.uniform(0.30, 0.78); u, v = CX + np.cos(a) * q, CY + np.sin(a) * q
        near = k < 9; e = r.uniform(0.010, 0.020) if near else r.uniform(0.0022, 0.0052)
        disc = np.clip((1 - np.hypot(x - u, y - v) / e) / (0.35 if near else 0.6), 0, 1)[..., None]
        s = s + disc * np.array([1.0, 0.62, 0.18], np.float32) * (0.7 if near else 2.2)
    z = over(p, s)
    # The light that comes out of it, over everything: beams, and a breath of glow.
    R = blur(rays(n, n, CX, CY - 0.02, 13, 6, reach=0.70), n / 512 * 2.5)[..., None] * np.clip(d / 0.10, 0, 1)[..., None]
    R = R * (1 - 0.75 * np.exp(-(np.hypot(x - 0.28, y - 0.50) / 0.24) ** 4))[..., None] # (not over his face)
    z = z + R * np.array([1.0, 0.62, 0.20], np.float32) * 0.42 + np.exp(-(d / 0.15) ** 2)[..., None] * np.array([1.0, 0.55, 0.12], np.float32) * 0.16
    z = bloom(z, 1.1, 0.34, sizes=(0.010, 0.035, 0.10), tint=(1, 0.80, 0.52))
    for g in ((0.7755, 0.2805, 0.075, 1.2, (1, 0.95, 0.82), 0.0, 1.0), (0.678, 0.768, 0.040, 1.0, (1, 0.95, 0.82), 0.1, 1.0), (0.9695, 0.325, 0.045, 1.0, (1, 0.95, 0.82), 0.1, 1.0)):
        z = glint(z, *g)
    im = save(grade(z, 1.0, 1.18, vignette=0.26, contrast=1.36), O + out)
    return im
if __name__ == '__main__':
    skies = sys.argv[4].split(',') if len(sys.argv) > 4 else ['berry']
    s = Image.new('RGB', (440 * len(skies), 620), (24, 25, 29))
    for i, k in enumerate(skies):
        im = main(sys.argv[1], sys.argv[2] if len(skies) == 1 else sys.argv[2].replace('.png', '_%s.png' % k), int(sys.argv[3]), k)
        s.paste(im.resize((430, 430), Image.LANCZOS), (i * 440 + 4, 4)); s.paste(im.resize((150, 150), Image.LANCZOS), (i * 440 + 20, 450)); s.paste(im.resize((60, 60), Image.LANCZOS), (i * 440 + 220, 490))
    s.save(O + sys.argv[2].replace('.png', '_look.png'))

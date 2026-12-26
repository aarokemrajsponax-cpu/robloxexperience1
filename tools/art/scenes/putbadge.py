"""A badge, put together: python putbadge.py which size   ->  out/badge_<which>.png"""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from comp import *
O = __file__.rsplit('/', 2)[0] + '/out/'
which, n = sys.argv[1], int(sys.argv[2])
p, m = fit(load(O + 'badge_%s.exr' % which), n, n), fit(load(O + 'badge_%s_medal.exr' % which), n, n)
y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n
d = np.hypot(x - 0.5, y - 0.5) * 6
# Low down the rim is in front: whoever's in the medal stands inside it.
low = np.clip((y - 0.56) / 0.05, 0, 1); ring = np.clip((d - (2.93 - 0.58)) / 0.018 + 0.5, 0, 1) * low
shade = 1 - 0.55 * np.clip(blur(ring, n * 0.012) * 1.6, 0, 1) * (1 - ring) * low
a = p[..., 3:]; c = p[..., :3] * shade[..., None]
c = c * (1 - ring[..., None]) + m[..., :3] * ring[..., None]
c = np.asarray(bloom(c, 1.2, 0.16, sizes=(0.006, 0.02, 0.06)))
for g in {'welcome': ((0.178, 0.182, 0.05),), 'pet': ((0.178, 0.182, 0.05),), 'arena': ((0.178, 0.182, 0.05),), 'vespera': ((0.178, 0.182, 0.05),)}[which]:
    c = glint(c, *g, 1.0, (1, 0.96, 0.86), 0.0, 1.0)
out = O + 'badge_%s.png' % which
save(grade(c, 1.0, 1.14, vignette=0.0, contrast=1.16), out)
im = Image.open(out).convert('RGB'); al = np.clip((2.925 - d) / (6 / n) + 0.5, 0, 1)
im.putalpha(Image.fromarray((al * 255).astype(np.uint8))); im.save(out)

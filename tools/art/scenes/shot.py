"""What every picture shares: placing things by where they are in the picture, people in the air, options."""
import sys, time
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from cast import *
from star import cocoon
from fx import *
T0 = time.time()
def options(name='a', w=960, h=540, spp=16):
    """name [w h samples] [--crop x0 y0 x1 y1]"""
    a = sys.argv[1:]; crop = None
    if '--crop' in a:
        i = a.index('--crop'); crop = [float(v) for v in a[i + 1:i + 5]]; del a[i:i + 5]
    n = a[0] if a else name
    w, h, spp = (int(v) for v in a[1:4]) if len(a) > 3 else (w, h, spp)
    return n, w, h, spp, crop
class Shot:
    def __init__(self, cam, to, lens, tilt=0.0, wide=16 / 9):
        self.cam, self.to, self.lens, self.tilt, self.wide = Vector(cam), Vector(to), lens, math.radians(tilt), wide
        f = (self.to - self.cam).normalized(); r = f.cross(Vector((0, 0, 1))).normalized(); u = r.cross(f)
        c, s = math.cos(self.tilt), math.sin(self.tilt)
        self.f, self.r, self.u = f, r * c + u * s, u * c - r * s
    def on(self, x, y, d):
        """The point d studs away at x, y of the picture (0 to 1, from the top left)."""
        a, b = (x - 0.5) * 36, (0.5 - y) * 36 / self.wide
        return self.cam + (self.f * self.lens + self.r * a + self.u * b).normalized() * d
    def way(self, x, y, z=0.0):
        """A direction as the picture has it: right, up, toward the camera."""
        return (self.r * x + self.u * y - self.f * z).normalized()
    def camera(self):
        return camera(self.cam, self.to, self.lens, self.tilt)
    def leap(self, who, neck, spine, front, face, look=None, up=(0, 1, 0), headturn=(0, 0, 0), size=1.0, chest=(0, 0, 0), **k):
        """Somebody in the air. neck: a place; spine: which way their back runs, hips to neck; front: where their
        chest looks; up: which way the top of their head points (these three as the picture has them)."""
        d = self.way(*spine); t = flying(d, self.way(*front))
        hips = Vector(neck) - d * 2.0 * size
        for a in ('armL', 'armR', 'legL', 'legR'):
            if a in k:
                q = dict(k[a])
                for v in ('palm', 'bend', 'toe', 'hand_at', 'foot'):
                    if v in q and not q.get('local') and q[v] is not None:
                        w = q[v]; m = Vector(w).length
                        q[v] = self.way(*w) * (m if v == 'bend' else 1)
                k[a] = q
        return who(at=hips, turn=t, face=face, size=size, chest=chest, head=dict(look=look or self.cam, up=self.way(*up), turn=headturn), **k)
    def rush(self, frm, to, n, spread, c, wide=(0.05, 0.2), bow=0.0, a=0.6, d=(15, 12), seed=1, power=1.6):
        """n thin streaks between two places in the picture, side by side."""
        rnd = random.Random(seed)
        A, B = Vector((*frm, 0)), Vector((*to, 0)); W = self.wide
        side = Vector((-(B - A).y / W, (B - A).x * W, 0)); side = Vector((side.x, side.y, 0)).normalized()
        for k in range(n):
            o = (k + 0.5) / n * 2 - 1 + rnd.uniform(-0.15, 0.15)
            s0, s1 = rnd.uniform(-0.1, 0.35), 1 - rnd.uniform(0, 0.22)
            q = [A.lerp(B, s0 + (s1 - s0) * t) + side * (o * spread * (1.25 - 0.25 * t) + bow * math.sin(math.pi * t)) for t in (0, 0.33, 0.66, 1)]
            streak([self.on(v.x, v.y, d[0] + (d[1] - d[0]) * t) for v, t in zip(q, (0, 0.33, 0.66, 1))], rnd.uniform(*wide), fading(hexc(c), power, a1=a * rnd.uniform(0.6, 1), mid=rnd.uniform(0.5, 0.7)), face=-self.f)
    def finish(self, name, w, h, spp, crop=None, sky=None):
        self.camera()
        out = __file__.rsplit('/', 2)[0] + '/out/%s' % name
        render(None, w, h, spp, clear=True, exr=out + '.exr', crop=crop)
        print('done', round(time.time() - T0, 1))
        if sky:
            from comp import load, over, grade, bloom, save
            p = load(out + '.exr'); hh, ww = p.shape[:2]
            yy = np.linspace(0, 1, hh)[:, None, None]; s = np.zeros((hh, ww, 3), np.float32)
            for (a, ca), (b, cb) in zip(sky, sky[1:]):
                m = (yy >= a) & (yy <= b); t = (yy - a) / (b - a)
                s = np.where(m, np.array(hexc(ca)) * (1 - t) + np.array(hexc(cb)) * t, s)
            save(grade(bloom(over(p, s.astype(np.float32)), 1.1, 0.3), 1.0, 1.1, contrast=1.1), out + '.png')
import numpy as np

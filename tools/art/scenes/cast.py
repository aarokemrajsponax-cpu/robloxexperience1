"""Who's who: each one's clothes, hair and hat. A function per person: cast.hero(at=..., pose=...)."""
from styles import *
import functools

def kitbox():
    """The materials everybody shares, made once for a scene."""
    g = globals()
    g['W'] = cloth(hexc('#f1eef6')); g['INK'] = plastic(hexc('#1c1a2c'), 0.4); g['GOLD'] = goldy()
    g['GLOW'] = lit(hexc('#ffd27a'), 6)
def base(**k):
    d = dict(skin=hexc('#f0b98d'), top=W, arm=W, legs=cloth(hexc('#2c2a46')), shoe=plastic(hexc('#f4f2f8')), sole=plastic(hexc('#ffffff')), sleeve=0.86, cuff=None, shoe_mark=None, hem=None)
    d.update(k); return d
def posed(name, spec, pose):
    q = dict(pose)
    p = Person(name, spec, q.pop('at'), q.pop('turn', None), q.pop('chest', (0, 0, 0)), q.pop('size', 1.0))
    p.head(face=q.pop('face'), **q.pop('head', {}))
    p.hands = {}
    for side in 'LR':
        a = q.pop('arm' + side, None)
        if a: p.hands[side] = p.arm(side, **a)
        l = q.pop('leg' + side, None)
        if l: p.leg(side, **l)
    p.more = q
    return p
def hero(**pose):
    v = cloth(hexc('#7440e0')); d = cloth(hexc('#5526b8'))
    p = posed('hero', base(top=v, arm=v, cuff=d, shoe_mark=plastic(hexc('#7440e0'))), pose)
    hoodie(p, v, d, W, GOLD, star(0.34, 0.46), cloth(hexc('#ffc23c')))
    messy(p, hairy(hexc('#1d1226'), hexc('#5b3a78')), p.more.get('wind', (0, 0, 0)))
    return p
def red(**pose):
    r = cloth(hexc('#d8323a'))
    p = posed('red', base(skin=hexc('#d99a6c'), top=r, arm=W, cuff=r, legs=cloth(hexc('#27314e')), shoe_mark=plastic(hexc('#d8323a'))), pose)
    jacket(p, r, W, r, cloth(hexc('#a81c2a')), GOLD)
    for k in (-0.62, -0.95):
        p.add(p.trunk(2.07, 1.1, (0.5 + (k + 0.95) * 0.5, 0.58 + (k + 0.95) * 0.5), 0.17, round0=0.01, round1=0.01, steps=3), cloth(hexc('#27314e')))
    spiky(p, hairy(hexc('#8a2408'), hexc('#ff8a2a')), p.more.get('wind', (0, 0, 0)))
    headphones(p, plastic(hexc('#24243a'), 0.3), GLOW, cloth(hexc('#3a3a56')))
    return p
def blue(**pose):
    b = cloth(hexc('#2a6fe6')); w = W
    p = posed('blue', base(skin=hexc('#f3c6a0'), top=b, arm=b, cuff=w, stripes=[(0.42, 0.50, w)], legs=cloth(hexc('#3a3f58')), shoe=plastic(hexc('#f4f2f8')), shoe_mark=plastic(hexc('#2f74e8'))), pose)
    tee(p, b, w, None if p.more.get('plain') else bolt(0.42), cloth(hexc('#ffd24a')))
    short(p, hairy(hexc('#a86a1c'), hexc('#ffdc7a')), p.more.get('wind', (0, 0, 0)))
    cap(p, cloth(hexc('#2458c0')), cloth(hexc('#f3f1f8')))
    return p
def pink(**pose):
    k = cloth(hexc('#ff7fb2'))
    p = posed('pink', base(skin=hexc('#fbd9bd'), top=W, arm=W, cuff=k, legs=cloth(hexc('#5a4a8a')), shoe=plastic(hexc('#ff7fb2')), shoe_mark=plastic(hexc('#ffffff'))), pose)
    plain = p.more.get('plain')
    hoodie(p, W, k, k, GOLD, None if plain else heart(0.42), k, pocket=not plain)
    twintails(p, hairy(hexc('#c23a80'), hexc('#ffa9cf')), GOLD, p.more.get('wind', (0, 0, 0)), **p.more.get('tails', {}))
    return p
def ninja(**pose):
    n = cloth(hexc('#322f4c'), sheen=0.7); r = cloth(hexc('#e23b46'))
    p = posed('ninja', base(skin=hexc('#e2a878'), top=n, arm=n, cuff=r, legs=n, shoe=plastic(hexc('#1e1d30')), sole=plastic(hexc('#e23b46')), glove=cloth(hexc('#34324f'), 0.5, 0.06, sheen=0.7)), pose)
    tee(p, n); p.add(p.trunk(2.14, 1.18, (0.1, 0.22), 0.2, round0=0.04, round1=0.04, steps=4), r)
    ninja_hood(p, n); headband(p, r, GOLD)
    if p.more.get('scarf'):
        scarf(p, r, p.more['scarf'])
    return p
def froggy(**pose):
    g = cloth(hexc('#4caf50')); y = cloth(hexc('#ffc93c'))
    p = posed('froggy', base(skin=hexc('#8a5230'), top=y, arm=y, cuff=cloth(hexc('#e8a81c')), legs=cloth(hexc('#3b5a86')), shoe=plastic(hexc('#4caf50'))), pose)
    hoodie(p, y, cloth(hexc('#e8a81c')), W, W)
    short(p, hairy(hexc('#120c10'), hexc('#3a2620')))
    frog(p, g, W, INK, W, cloth(hexc('#ff8fa6')))
    return p
def teal(**pose):
    t = cloth(hexc('#17a7a4'))
    p = posed('teal', base(skin=hexc('#7a4526'), top=t, arm=t, cuff=W, legs=W, shoe=plastic(hexc('#17a7a4')), sleeve=0.4), pose)
    tee(p, t, W, None, None, W)
    puffs(p, hairy(hexc('#1a1014'), hexc('#3c2430')), GOLD)
    return p

def aim(forward, up=(0, 0, 1)):
    """A turn that has the front of a body (its -y) look along `forward`, its head end toward `up`."""
    f = Vector(forward).normalized(); u = Vector(up); z = (u - f * u.dot(f)).normalized(); y = -f; x = y.cross(z)
    return Matrix((x, y, z)).transposed()
def flying(head_to, belly, name=''):
    """A turn for somebody in the air: their spine points along head_to, their front looks at belly."""
    z = Vector(head_to).normalized(); f = Vector(belly); f = (f - z * f.dot(z)).normalized(); y = -f; x = y.cross(z)
    return Matrix((x, y, z)).transposed()

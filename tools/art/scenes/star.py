"""The cocoon everyone wants: the game's own model, with light in it."""
from styles import *
def inlit(c, rim, glow=0.35, metal=0.35, rough=0.24, rimlight=0.9, name='petal', tint=None, coat=1.0, blend=0.32):
    """Shiny, warm from inside, bright at the edges that turn away. tint: what colour its shine is."""
    m, t, b = shader(name)
    put(b, color=c, metal=metal, rough=rough, coat=coat, coat_rough=0.06, spec=0.7)
    if tint:
        b.inputs['Coat Tint'].default_value = (*tint, 1); b.inputs['Specular Tint'].default_value = (*tint, 1)
    l = t.nodes.new('ShaderNodeLayerWeight'); l.inputs['Blend'].default_value = blend
    x = t.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'
    x.inputs[6].default_value = (*(v * glow for v in c), 1); x.inputs[7].default_value = (*(v * rimlight for v in rim), 1)
    t.links.new(l.outputs['Facing'], x.inputs[0]); t.links.new(x.outputs[2], b.inputs['Emission Color'])
    b.inputs['Emission Strength'].default_value = 1.0
    return m
def gem(c, name='gem'):
    m, t, b = shader(name)
    put(b, color=c, rough=0.04, coat=1.0, coat_rough=0.0, spec=1.0, glow=c, power=0.55)
    return m
def cocoon(kind, at, power=1.0, into=None, without=(), move=None):
    """move(name, n, middle): where the nth part of that name has gone (a matrix), or None to leave it be, or 'gone'."""
    memo = {}
    def once(key, f):
        if key not in memo:
            memo[key] = f()
        return memo[key]
    def look(name, colour, k, fade, shine):
        c = lin(colour)
        if name == 'Halo':
            return 'skip'
        if name == 'Petal':
            if kind == 'Legendary':
                # (Its own golds, a step richer, so they hold up in warm light.)
                return once(('p', tuple(colour)), lambda: inlit(tuple(v * 1.12 for v in mix(c, (0.98, 0.40, 0.015), 0.42)), (1.0, 0.55, 0.10), 0.09 * power, 0.55, 0.27, 0.5 * power, tint=(1.0, 0.80, 0.45), coat=0.5))
            if kind == 'Celestial':
                return once(('p', tuple(colour)), lambda: inlit(c, (1.0, 0.90, 0.72), 0.13 * power, 0.0, 0.16, 0.62 * power))
            if kind == 'Mythic':
                # (Dark ruby, hot at the edges.)
                return once(('p', tuple(colour)), lambda: inlit(mix(c, (0.42, 0.004, 0.02), 0.45), (1.0, 0.13, 0.02), 0.16 * power, 0.0, 0.14, 0.75 * power, blend=0.42))
            return once(('p', tuple(colour)), lambda: inlit(c, mix(c, (1, 1, 1), 0.4), 0.3 * power, 0.1, 0.2, 0.8 * power))
        if name == 'Lotus' and kind == 'Legendary':
            # (The cup of petals underneath: satin, so it stays gold whatever is round it.)
            return once(('l', colour[2] > 90), lambda: inlit((1.0, 0.60, 0.15) if colour[2] > 90 else (1.0, 0.42, 0.04), (1.0, 0.70, 0.24), 0.16 * power, 0.45, 0.34, 0.55 * power, tint=(1.0, 0.78, 0.40), coat=0.25))
        if name in ('Hem', 'Band', 'Setting') or (name == 'Crown' and kind == 'Legendary'):
            pale = colour[2] > 90
            return once(('g', pale), lambda: inlit((1.0, 0.76, 0.36) if pale else (1.0, 0.47, 0.06), (1.0, 0.78, 0.36), (0.3 if pale else 0.12) * power, 1.0, 0.2, 0.4 * power, tint=(1.0, 0.84, 0.5), coat=0.3))
        if name == 'Jewel':
            return once(('j', tuple(colour)), lambda: gem(mix(c, (1.0, 0.03, 0.06), 0.3) if colour[0] > 180 else c))
        if name == 'Pearl' and k != 'Neon':
            return once('pearl', lambda: inlit((1.0, 0.95, 0.88), (1, 1, 1), 0.12, 0.0, 0.15, 0.5))
        if name == 'Core':
            return once('core', lambda: lit(mix(c, (1.0, 0.62, 0.16), 0.5), 5 * power))
        if k == 'Neon':
            return once(('n', tuple(colour)), lambda: lit(c, 3.2 * power))
        return None
    root = empty(kind, into=into)
    # Its rings, properly round.
    global _kit
    import rbx
    rbx.kit(kind='weapon', name='Bat', into=bpy.data.collections.new('x')) if rbx._kit is None else None
    k = rbx._names[('cocoon', kind)]
    halos, count = {}, {}
    for p in rbx._kit:
        if abs(p[3][0] - k * 40) < 20 and abs(p[3][2]) < 20:
            if p[0] in without:
                continue
            if p[0] == 'Halo':
                halos.setdefault(tuple(p[4]), []).append(p)
                continue
            back = Matrix.Translation(Vector((-k * 40, 0, 0)))
            if move:
                count[p[0]] = count.get(p[0], -1) + 1
                m = move(p[0], count[p[0]], (back @ frame(p[3])).to_translation())
                if m == 'gone':
                    continue
                if m is not None:
                    back = m @ back
            part(p, look, root, back, into)
    for colour, bars in halos.items():
        q = [frame(p[3]).to_translation() - Vector((k * 40, 0, 0)) for p in bars]
        c = sum(q, Vector()) / len(q)
        r = sum((v - c).length for v in q) / len(q)
        n = sum(((q[i] - c).cross(q[(i + 1) % len(q)] - c) for i in range(len(q))), Vector()).normalized()
        thing(ring_mesh(2 * r, 0.12, n=128, m=12), lit(mix(lin(colour), (1.0, 0.46, 0.08), 0.6) if kind == 'Legendary' else mix(lin(colour), (1, 0.6, 0.15), 0.35), 3.4 * power), 'Halo', Matrix.Translation(c) @ n.to_track_quat('Z', 'Y').to_matrix().to_4x4(), root, into)
    root.matrix_world = at
    return root

"""Puts the pictures drawn by scenes/sheets.py on their sheets, the way src/shared/Art.luau lists them.
python putsheets.py [a sheet…]   ->  publish/sheet-<name>.png (1024 x 1024 each), and out/cell/<name>.png one by one"""
import os, re, sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
HERE = os.path.dirname(os.path.abspath(__file__))
IN, CELL, OUT = os.path.join(HERE, 'out', 'sheet'), os.path.join(HERE, 'out', 'cell'), os.path.join(HERE, 'publish')
os.makedirs(CELL, exist_ok=True)
BIG = 3 # (worked on this many times bigger, so that every edge comes out smooth)

def sheets():
    """What's where, read out of the game's own list."""
    text = open(os.path.join(HERE, '..', '..', 'src', 'shared', 'Art.luau')).read()
    out = {}
    for m in re.finditer(r'\n\t(\w+) = \{\n\t\tid = \d+,\n\t\tacross = (\d+),\n\t\tnames = \{(.*?)\n\t\t\},(.*?)\n\t\}', text, re.S):
        wide = {k: [int(v) for v in r.split(',')] for k, r in re.findall(r'\["([^"]+)"\] = \{ ([\d, ]+) \}', m.group(4))}
        out[m.group(1)] = (int(m.group(2)), re.findall(r'"([^"]*)"', m.group(3)), wide)
    return out

def trim(i):
    a = np.array(i)[..., 3]; ys, xs = np.where(a > 8)
    return i.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))

def grow(mask, r):
    """The shape, r bigger all round, with a smooth round edge; and holes too small to see through filled."""
    solid = np.array(mask) > 90
    out = ndimage.distance_transform_edt(~solid) <= r
    out = ndimage.distance_transform_edt(out) > r * 0.0
    holes, n = ndimage.label(~out)
    if n > 1:
        size = ndimage.sum(~out, holes, range(1, n + 1))
        for k, v in enumerate(size):
            if v < (r * 5) ** 2: out |= holes == k + 1
    return Image.fromarray((out * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r * 0.35)).point(lambda v: max(0, min(255, (v - 128) * 3 + 128))).filter(ImageFilter.GaussianBlur(0.8))

def whole(i, least=0.06):
    """Without the bits floating round it (sparkles, orbs): a sticker is one piece."""
    a = np.array(i); marks, n = ndimage.label(a[..., 3] > 40)
    if n > 1:
        size = ndimage.sum(a[..., 3] > 40, marks, range(1, n + 1)); most = max(size)
        for k, v in enumerate(size):
            if v < most * least: a[marks == k + 1] = 0
        a[(marks == 0) & (a[..., 3] <= 40)] = 0
    return Image.fromarray(a, 'RGBA')

def lively(i, more=1.24):
    """A little richer and clearer, so that it still reads at the size of a thumb."""
    a = np.array(i).astype(np.float32); c = a[..., :3] / 255
    grey = c.mean(axis=2, keepdims=True); c = np.clip(grey + (c - grey) * more, 0, 1)
    c = c * 0.86 + (c * c * (3 - 2 * c)) * 0.16
    a[..., :3] = np.clip(c, 0, 1) * 255
    return Image.fromarray(a.astype(np.uint8), 'RGBA')

def sticker(src, size, line, pad=1):
    """On a cell `size` across: a white line round it, and a soft dark one under that, so it's clear on any colour."""
    S = size * BIG; room = S - 2 * (line + pad) * BIG
    i = lively(trim(src)); k = room / max(i.size)
    i = i.resize((max(1, round(i.width * k)), max(1, round(i.height * k))), Image.LANCZOS)
    c = Image.new('RGBA', (S, S)); c.paste(i, ((S - i.width) // 2, (S - i.height) // 2))
    if line:
        edge = grow(c.getchannel('A'), line * BIG)
        white = Image.new('RGBA', (S, S), (255, 255, 255, 0)); white.putalpha(edge)
        white.alpha_composite(c); c = white
    return c.resize((size, size), Image.LANCZOS)

def glow(size):
    y, x = np.mgrid[0:size, 0:size]; d = np.hypot(x - size / 2 + 0.5, y - size / 2 + 0.5) / (size / 2)
    a = np.clip(1 - d, 0, 1) ** 1.7
    return Image.fromarray(np.dstack([np.full_like(a, 255)] * 3 + [a * 255]).astype(np.uint8), 'RGBA')
def ring(w, h):
    """Round somebody's feet: thinner and fainter behind."""
    W, H = w * 4, h * 4; y, x = np.mgrid[0:H, 0:W]; u, v = (x - W / 2) / (W * 0.47), (y - H / 2) / (H * 0.44)
    r = np.hypot(u, v); near = 0.65 + 0.35 * np.clip(v, -1, 1)
    a = np.exp(-((r - 0.93) / 0.022) ** 2) * near + 0.55 * np.exp(-((r - 0.80) / 0.012) ** 2) * near + 0.30 * np.clip(1 - np.abs(r - 0.93) / 0.22, 0, 1) ** 2 * near
    a[r > 1.06] = 0
    return Image.fromarray(np.dstack([np.full_like(a, 255)] * 3 + [np.clip(a, 0, 1) * 255]).astype(np.uint8), 'RGBA').resize((w, h), Image.LANCZOS)
def spark(size):
    S = size * 4; y, x = np.mgrid[0:S, 0:S]; u, v = np.abs(x - S / 2) / (S / 2), np.abs(y - S / 2) / (S / 2)
    a = np.clip((1 - (u ** 0.52 + v ** 0.52)) * 9, 0, 1) + 0.5 * np.clip(1 - np.hypot(u, v) * 2.4, 0, 1) ** 2
    return Image.fromarray(np.dstack([np.full_like(a, 255)] * 3 + [np.clip(a, 0, 1) * 255]).astype(np.uint8), 'RGBA').resize((size, size), Image.LANCZOS)

def cell(name, size):
    kind = name.split()[0]
    if name == 'style Glow': return glow(size)
    path = os.path.join(IN, name + '.png')
    if not os.path.exists(path): print('missing', name); return Image.new('RGBA', (size, size))
    line = {'icon': 5, 'weapon': 7, 'cocoon': 7, 'pet': 6}.get(kind, 0)
    i = Image.open(path).convert('RGBA')
    return sticker(whole(i) if kind in ('cocoon', 'pet') else i, size, line, 2)

if __name__ == '__main__':
    want = sys.argv[1:]
    for name, (across, names, wide) in sheets().items():
        if want and name not in want: continue
        page = Image.new('RGBA', (1024, 1024)); size = 1024 // across
        for k, n in enumerate(names):
            if not n: continue
            c = cell(n, size); c.save(os.path.join(CELL, n + '.png')); page.paste(c, (k % across * size, k // across * size))
        for n, (x, y, w, h) in wide.items():
            if n == 'style Ring': c = ring(w, h)
            elif n == 'style Spark': c = spark(w)
            else:
                i = trim(Image.open(os.path.join(IN, n + '.png')).convert('RGBA')); k = min((w - 8) / i.width, (h - 8) / i.height)
                i = i.resize((round(i.width * k), round(i.height * k)), Image.LANCZOS); c = Image.new('RGBA', (w, h)); c.paste(i, ((w - i.width) // 2, (h - i.height) // 2))
            c.save(os.path.join(CELL, n + '.png')); page.paste(c, (x, y))
        # (Clear parts keep the colour beside them: a black fringe otherwise, where Roblox makes it smaller.)
        a = np.array(page); al = a[..., 3]
        near = np.array(page.filter(ImageFilter.GaussianBlur(4))).astype(np.float32)
        pre = np.array(Image.fromarray((a[..., :3] * (al[..., None] / 255)).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4))).astype(np.float32); den = np.array(page.getchannel('A').filter(ImageFilter.GaussianBlur(4))).astype(np.float32)
        fill = np.clip(pre * 255 / np.maximum(den, 1)[..., None], 0, 255); a[..., :3] = np.where((al < 6)[..., None], np.where((den > 1)[..., None], fill, 255), a[..., :3])
        Image.fromarray(a, 'RGBA').save(os.path.join(OUT, 'sheet-%s.png' % name.lower()), optimize=True)
        print(name, len([n for n in names if n]) + len(wide))

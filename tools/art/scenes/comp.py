"""Puts a picture together: backdrop, people, light; then grades it. All in linear light till the end."""
import numpy as np, os, sys
from scipy.ndimage import gaussian_filter, zoom, map_coordinates
from PIL import Image
def load(path):
    """An EXR or PNG as linear floats, h x w x 4, top row first."""
    if path.endswith('.exr'):
        import bpy
        im = bpy.data.images.load(path); w, h = im.size
        a = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(a)
        bpy.data.images.remove(im)
        return a.reshape(h, w, 4)[::-1].copy()
    a = np.asarray(Image.open(path).convert('RGBA')).astype(np.float32) / 255
    a = a.copy(); a[..., :3] = tolin(a[..., :3])
    return a
def tolin(x):
    return np.where(x <= 0.04045, x / 12.92, ((x + 0.055) / 1.055) ** 2.4)
def tosrgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - 0.055)
def fit(a, w, h):
    """Resizes; bright spots are held down while it does, so edges next to them stay clean."""
    if a.shape[1] == w and a.shape[0] == h:
        return a
    a = np.maximum(a, 0)
    if a.ndim == 2:
        return np.asarray(Image.fromarray(a).resize((w, h), Image.BICUBIC)).clip(0)
    c = a[..., :3]; m = 1 + c.max(-1, keepdims=True)
    b = np.concatenate([c / m, a[..., 3:]], -1)
    how = Image.HAMMING if w < a.shape[1] else Image.BICUBIC
    out = np.stack([np.asarray(Image.fromarray(b[..., k]).resize((w, h), how)) for k in range(b.shape[2])], -1).clip(0)
    c = out[..., :3]; m = 1 - np.minimum(c.max(-1, keepdims=True), 0.985)
    return np.concatenate([c / m, out[..., 3:]], -1)
def blur(a, s):
    if s <= 0:
        return a
    if a.ndim == 2:
        return gaussian_filter(a, s, mode='nearest')
    return np.stack([gaussian_filter(a[..., k], s, mode='nearest') for k in range(a.shape[2])], -1)
def fastblur(a, s):
    """Wide blurs, done small."""
    f = max(1, int(s / 4))
    if f == 1:
        return blur(a, s)
    h, w = a.shape[:2]
    sm = fit(a, max(8, w // f), max(8, h // f))
    return fit(blur(sm, s / f), w, h)
def over(top, under):
    """`top` has alpha already multiplied in (as Blender gives it)."""
    al = top[..., 3:4]
    return top[..., :3] + under * (1 - al)
def tone(x, P=1.0, a=1.0, m=0.22, l=0.4, c=1.33, b=0.0):
    """Gran Turismo's curve (Uchimura 2017): keeps colour strong and rolls off softly."""
    l0 = (P - m) * l / a; S0 = m + l0; S1 = m + a * l0; C2 = a * P / (P - S1); CP = -C2 / P
    w0 = 1 - np.clip((x - 0) / m, 0, 1) ** 2 * (3 - 2 * np.clip(x / m, 0, 1))
    w2 = (x >= m + l0).astype(np.float32); w1 = 1 - w0 - w2
    T = m * np.maximum(x / m, 0) ** c + b; L = m + a * (x - m); S = P - (P - S1) * np.exp(CP * (x - S0))
    return T * w0 + L * w1 + S * w2
def luma(x):
    return x[..., 0] * 0.2126 + x[..., 1] * 0.7152 + x[..., 2] * 0.0722
def saturate(x, k):
    y = luma(x)[..., None]
    return np.maximum(y + (x - y) * k, 0)
def bloom(x, start=1.0, power=0.12, sizes=(0.006, 0.02, 0.06), tint=(1, 1, 1)):
    w = x.shape[1]
    y = np.maximum(x.max(-1, keepdims=True), 1e-5)
    hot = x * np.clip((y - start) / y, 0, 1)
    hot = np.minimum(hot, 12)
    g = sum(fastblur(hot, w * s) * k for s, k in zip(sizes, (0.45, 0.35, 0.3)))
    return x + g * power * np.array(tint, np.float32)
def rays(h, w, cx, cy, n=26, seed=3, soft=0.35, reach=0.75):
    """Beams of light spreading from a point: 0 to 1."""
    rnd = np.random.RandomState(seed)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    dx, dy = (x - cx * w), (y - cy * h)
    a = np.arctan2(dy, dx); r = np.hypot(dx, dy) / w
    v = np.zeros((h, w), np.float32)
    for k in range(n):
        c = 2 * np.pi * (k + rnd.uniform(-0.35, 0.35)) / n; wd = rnd.uniform(0.02, 0.085); p = rnd.uniform(0.35, 1)
        d = np.abs((a - c + np.pi) % (2 * np.pi) - np.pi)
        v += p * np.clip(1 - d / wd, 0, 1) ** (1 + soft * 2)
    return np.clip(v, 0, 1.2) * np.clip(1 - r / reach, 0, 1) ** 1.4
def halo(h, w, cx, cy, r, p=2.0):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.hypot(x - cx * w, y - cy * h) / (r * w)
    return np.exp(-d ** p)
def glint(x, cx, cy, size, power=1.0, colour=(1, 0.95, 0.85), turn=0.0, long=1.0):
    """A four-pointed sparkle, added on."""
    h, w = x.shape[:2]; r = size * w; X, Y = cx * w, cy * h
    a, b, c, d = int(max(0, X - r)), int(min(w, X + r)), int(max(0, Y - r)), int(min(h, Y + r))
    if b <= a or d <= c:
        return x
    yy, xx = np.mgrid[c:d, a:b].astype(np.float32)
    u, v = (xx - X) / r, (yy - Y) / r
    k, s = np.cos(turn), np.sin(turn); u, v = u * k + v * s, -u * s + v * k
    e = np.clip(1 - np.hypot(u, v), 0, 1)
    arm = np.clip(1 - np.abs(v) / (0.045 * (1 - np.abs(u)).clip(0, 1) + 1e-4), 0, 1) * (1 - np.abs(u)).clip(0, 1) * 1.0
    arm2 = np.clip(1 - np.abs(u) / (0.045 * (1 - np.abs(v) / long).clip(0, 1) + 1e-4), 0, 1) * (1 - np.abs(v) / long).clip(0, 1)
    g = np.maximum(arm, arm2) + np.clip(1 - np.hypot(u, v) / 0.16, 0, 1) ** 1.5 + 0.18 * e ** 4
    x[c:d, a:b] += (g[..., None] * np.array(colour, np.float32)) * power
    return x
def grade(x, exposure=1.0, sat=1.08, lift=(0, 0, 0), vignette=0.18, contrast=1.0, sharp=0.5):
    h, w = x.shape[:2]
    x = x * exposure
    if vignette:
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        d = np.hypot((xx / w - 0.5) * 1.05, (yy / h - 0.48) * 0.9) / 0.7
        x = x * (1 - vignette * np.clip(d, 0, 1.2)[..., None] ** 2.6)
    x = tone(saturate(x, sat))
    if contrast != 1:
        x = np.clip(x, 0, 1); x = x + (contrast - 1) * (x * x * (3 - 2 * x) - x)
    x = x + np.array(lift, np.float32) * (1 - x) ** 3
    x = tosrgb(x)
    if sharp:
        b = blur(x, w / 1920 * 1.1)
        x = np.clip(x + (x - b) * sharp, 0, 1)
    return x
def save(x, path, quality=None):
    im = Image.fromarray((np.clip(x, 0, 1) * 255 + 0.5).astype(np.uint8))
    im.save(path) if quality is None else im.save(path, quality=quality, subsampling=0)
    return im

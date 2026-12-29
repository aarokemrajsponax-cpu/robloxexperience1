"""The pictures for the Developer Products page on create.roblox.com, one for each thing in
src/shared/Products.luau: the model out of the game (tests/look.luau, scene "products"), on a
background of its own colour. Roblox rounds them off, so everything that matters is inside the circle.

    python3 tools/art/products.py <folder of prod-1.png ... prod-14.png> <folder to write to>
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SIZE = 1024
HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "..", "ui", "fonts", "Fredoka.ttf")

# number, name, middle colour, corner colour, glow, words, how big, moved (x, y)
LIST = [
    (1, "Moonblade", (104, 118, 214), (24, 24, 70), (190, 206, 255), None, 1.0, (0, 0)),
    (2, "Storm Hammer", (62, 128, 206), (14, 26, 72), (150, 214, 255), None, 1.0, (0, 0)),
    (3, "Bodyguard", (146, 110, 226), (40, 22, 92), (214, 194, 255), None, 1.12, (0, 0)),
    (4, "Glitch", (52, 158, 164), (12, 30, 62), (130, 246, 236), None, 1.0, (0, 0)),
    (5, "Freeze", (96, 182, 236), (18, 56, 122), (214, 244, 255), None, 1.0, (0, 0)),
    (6, "Extra Time", (88, 184, 116), (14, 66, 62), (206, 255, 196), "+30s", 0.92, (0, -50)),
    (7, "5 Extra Times", (238, 176, 72), (128, 58, 24), (255, 236, 160), "x5", 0.98, (0, -50)),
    (8, "Season Style", (150, 128, 224), (44, 36, 98), (255, 232, 190), None, 0.94, (0, 0)),
    (9, "Velvet Trail", (214, 92, 130), (74, 12, 42), (255, 190, 208), None, 1.0, (0, 0)),
    (10, "Emerald Aura", (50, 176, 122), (8, 58, 52), (170, 255, 212), None, 0.98, (0, 0)),
    (11, "Hatch Now", (152, 104, 236), (38, 20, 96), (255, 236, 160), None, 1.0, (0, 0)),
    (12, "Auto Collect", (246, 176, 70), (126, 58, 14), (255, 240, 176), None, 1.0, (0, 0)),
    (14, "Cocoon Storm", (84, 122, 220), (18, 26, 84), (190, 216, 255), None, 1.0, (0, 0)),
    (13, "Starter Pack", (222, 72, 74), (84, 16, 40), (255, 222, 140), None, 1.0, (0, 0)),
]


def backdrop(mid, corner, glow, seed):
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    dx, dy = (x - SIZE / 2) / (SIZE / 2), (y - SIZE * 0.47) / (SIZE / 2)
    r = np.sqrt(dx * dx + dy * dy)
    t = np.clip(r / 1.25, 0, 1)[..., None] ** 1.15
    mid, corner, glow = (np.array(c, np.float32) for c in (mid, corner, glow))
    out = mid * (1 - t) + corner * t
    # Soft beams from behind, and a pool of light in the middle.
    a = np.arctan2(dy, dx)
    beam = np.clip((np.cos(a * 14 + 0.4) + 0.15) * 2.2, 0, 1) * np.clip(1.15 - r, 0, 1) * np.clip(r * 2.4, 0, 1)
    out += (glow - out) * (beam * 0.15)[..., None]
    out += (glow - out) * (np.exp(-(r / 0.46) ** 2) * 0.5)[..., None]
    # A few motes drifting up.
    rng = np.random.default_rng(seed)
    for _ in range(26):
        ang, far, size = rng.uniform(0, 6.283), rng.uniform(0.45, 1.05), rng.uniform(3, 9)
        px, py = SIZE / 2 + np.cos(ang) * far * SIZE / 2, SIZE / 2 + np.sin(ang) * far * SIZE / 2
        d = np.exp(-(((x - px) ** 2 + (y - py) ** 2) / (size * size * 2)))
        out += (glow - out) * (d * rng.uniform(0.35, 0.9))[..., None]
    return out


def star(draw, x, y, size, fill):
    thin = size * 0.15
    draw.polygon([(x, y - size), (x + thin, y - thin), (x + size * 0.72, y), (x + thin, y + thin), (x, y + size), (x - thin, y + thin), (x - size * 0.72, y), (x - thin, y - thin)], fill=fill)


def grow(alpha, by):
    for _ in range(by // 4):
        alpha = alpha.filter(ImageFilter.MaxFilter(9))
    return alpha.filter(ImageFilter.GaussianBlur(1.4))


def bolts(size, seed):
    """Lightning, coming out from the middle."""
    rng = np.random.default_rng(seed)
    image = Image.new("L", (size, size))
    draw = ImageDraw.Draw(image)
    for ang in (-2.5, -0.62, 0.5, 2.75):
        x, y = size / 2 + np.cos(ang) * size * 0.2, size * 0.46 + np.sin(ang) * size * 0.2
        wide, side = 26, 1
        for _ in range(6):
            turn = ang + side * rng.uniform(0.5, 0.9)
            far = size * rng.uniform(0.045, 0.07)
            nx, ny = x + np.cos(turn) * far, y + np.sin(turn) * far
            draw.line((x, y, nx, ny), fill=255, width=int(wide))
            draw.ellipse((nx - wide / 2, ny - wide / 2, nx + wide / 2, ny + wide / 2), fill=255)
            x, y, wide, side = nx, ny, max(4, wide * 0.78), -side
    return image.filter(ImageFilter.GaussianBlur(1.2))


def torn(subject):
    """Cut in strips, some of them slipped sideways, with its colours come apart."""
    rng = np.random.default_rng(5)
    px = np.asarray(subject).copy()
    y = 0
    while y < SIZE:
        tall = int(rng.uniform(26, 74))
        if rng.uniform() < 0.42:
            px[y:y + tall] = np.roll(px[y:y + tall], int(rng.choice([-1, 1]) * rng.uniform(18, 52)), axis=1)
        y += tall
    whole = Image.fromarray(px)
    out = Image.new("RGBA", (SIZE, SIZE))
    for by, colour in ((-26, (70, 240, 228)), (26, (166, 112, 255))):
        ghost = Image.new("RGBA", (SIZE, SIZE), colour + (0,))
        ghost.putalpha(whole.getchannel("A").point(lambda v: int(v * 0.85)))
        out.alpha_composite(ghost.transform(ghost.size, Image.AFFINE, (1, 0, -by, 0, 1, 0)))
    out.alpha_composite(whole)
    return out


def make(folder, to, k, name, mid, corner, glow, words, big, moved):
    raw = Image.open(os.path.join(folder, f"prod-{k}.png")).convert("RGBA")
    side = int(SIZE * big)
    raw = raw.resize((side, side), Image.LANCZOS)
    subject = Image.new("RGBA", (SIZE, SIZE))
    subject.paste(raw, ((SIZE - side) // 2 + moved[0], (SIZE - side) // 2 + moved[1]))
    if name == "Glitch":
        subject = torn(subject)
    # Livelier than the renderer leaves it.
    px = np.asarray(subject, np.float32) / 255
    rgb, alpha = px[..., :3], px[..., 3:]
    if name == "Freeze":
        # (Ice that can be seen: thicker, and bluer where it's thin.)
        thick = alpha ** 0.5
        thin = np.clip(1.6 - alpha * 1.6, 0, 1)
        rgb = rgb * (1 - thin * 0.35) + np.array((0.42, 0.74, 1.0), np.float32) * thin * 0.35
        rgb = np.clip((rgb - 0.5) * 1.35 + 0.47, 0, 1)
        alpha = thick
        subject.putalpha(Image.fromarray((alpha[..., 0] * 255).astype(np.uint8)))
    grey = rgb.mean(axis=2, keepdims=True)
    rgb = np.clip(grey + (rgb - grey) * 1.12, 0, 1)
    rgb = np.clip(rgb ** 0.86 * 1.08, 0, 1)
    # A light along its top edges, in the colour of the glow.
    mask = subject.getchannel("A")
    low = np.asarray(mask.transform(mask.size, Image.AFFINE, (1, 0, 0, 0, 1, -9)).filter(ImageFilter.GaussianBlur(5)), np.float32)[..., None] / 255
    rim = np.clip(alpha - low, 0, 1)
    rgb = rgb + (np.array(glow, np.float32) / 255 - rgb) * rim * 0.75

    out = backdrop(mid, corner, glow, k)
    tone = np.array(glow, np.float32)
    if name == "Storm Hammer":
        zig = bolts(SIZE, 3)
        soft = np.asarray(zig.filter(ImageFilter.GaussianBlur(20)), np.float32)[..., None] / 255
        out += (tone - out) * np.clip(soft * 1.4, 0, 1) * 0.8
        out += (np.array((255, 255, 255), np.float32) - out) * (np.asarray(zig, np.float32)[..., None] / 255)
    # Its glow, its shadow, then a clean pale line round it.
    halo = np.asarray(mask.filter(ImageFilter.GaussianBlur(44)), np.float32)[..., None] / 255
    out += (tone - out) * halo * 0.55
    line = grow(mask, 12)
    drop = line.transform(line.size, Image.AFFINE, (1, 0, 0, 0, 1, -16)).filter(ImageFilter.GaussianBlur(14))
    out += (np.array(corner, np.float32) * 0.5 - out) * (np.asarray(drop, np.float32)[..., None] / 255) * 0.6
    out += (np.array((255, 255, 255), np.float32) - out) * (np.asarray(line, np.float32)[..., None] / 255)
    out = out * (1 - alpha) + rgb * 255 * alpha
    # What's lit in it, spilling over.
    lit = np.clip((rgb.min(axis=2, keepdims=True) - 0.86) * 6, 0, 1) * alpha
    spill = np.asarray(Image.fromarray((lit[..., 0] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(16)), np.float32)[..., None] / 255
    out += (np.array(glow, np.float32) - out) * spill * 0.35

    image = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
    draw = ImageDraw.Draw(image)
    pale = tuple(int(c + (255 - c) * 0.6) for c in glow)
    for x, y, size in () if name == "Storm Hammer" else ((212, 262, 40), (806, 220, 30), (838, 700, 38), (190, 716, 26)):
        if np.asarray(line)[max(0, y - size):y + size, max(0, x - size):x + size].max() < 40:
            star(draw, x, y, size, pale)
    if words:
        font = ImageFont.truetype(FONT, 210)
        font.set_variation_by_axes([700, 100]) if len(font.get_variation_axes()) == 2 else font.set_variation_by_axes([700])
        ink = tuple(int(c * 0.6) for c in corner)
        at = (SIZE / 2, SIZE * 0.79)
        draw.text((at[0], at[1] + 10), words, font=font, fill=ink, anchor="mm", stroke_width=26, stroke_fill=ink)
        draw.text(at, words, font=font, fill=(255, 255, 255), anchor="mm", stroke_width=20, stroke_fill=ink)
    image = image.resize((512, 512), Image.LANCZOS)
    image.save(os.path.join(to, f"{k:02d} {name}.png"), optimize=True)


if __name__ == "__main__":
    os.makedirs(sys.argv[2], exist_ok=True)
    for row in LIST:
        if not os.path.exists(os.path.join(sys.argv[1], f"prod-{row[0]}.png")):
            continue  # (only the ones that have been drawn again)
        make(sys.argv[1], sys.argv[2], *row)

#!/usr/bin/env python3
"""Draws a UI snapshot (written by `lune run tests/client.luau full <folder>`) to a PNG, close
enough to Roblox to judge layout, sizes, overlaps, colours and type without opening Studio.

It lays GuiObjects out the way Roblox does (UDim2 against the parent, AnchorPoint, UIScale,
UIPadding, UIListLayout, ClipsDescendants, AutomaticSize for lists and wrapped text) and draws
Frames (colour, transparency, UICorner, UIGradient, UIStroke, rotation) and text. The 3D world
is not drawn: what isn't covered by UI is plain dark grey.

Usage: python3 tools/ui/render.py <snapshot.json> [out.png] [--scale 1]
"""

import json
import math
import os
import re
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

FONT_FILES = {
    "Light": "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "Regular": "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "Medium": "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "SemiBold": "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "Bold": "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "Heavy": "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
}
SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf"
_fonts = {}
PICTURES = "."
TOPBAR = 58  # Roblox's top bar inset, for ScreenGuis that don't ignore it

# The house's own faces (tools/ui/get_fonts.sh fetches them from Google Fonts), by the Creator
# Store id the game loads them from. Without them the previews fall back to DejaVu.
FONT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fonts")
WEIGHTS = {"Thin": 100, "ExtraLight": 200, "Light": 300, "Regular": 400, "Medium": 500, "SemiBold": 600, "Bold": 700, "ExtraBold": 800, "Heavy": 900}
POPPINS = {300: "Poppins-Light.ttf", 400: "Poppins-Regular.ttf", 500: "Poppins-Medium.ttf", 600: "Poppins-SemiBold.ttf", 700: "Poppins-SemiBold.ttf"}


def house_font(family, weight, style, px):
    w = WEIGHTS.get(weight, 400)
    if "12187374765" in family:  # Playfair Display
        name = "PlayfairDisplay-Italic[wght].ttf" if style == "Italic" else "PlayfairDisplay[wght].ttf"
        path = os.path.join(FONT_DIR, name)
        if os.path.exists(path):
            f = ImageFont.truetype(path, px)
            try:
                f.set_variation_by_axes([max(400, min(900, w))])
            except Exception:
                pass
            return f
    if "12187366657" in family:  # Lora
        path = os.path.join(FONT_DIR, "Lora[wght].ttf")
        if os.path.exists(path):
            f = ImageFont.truetype(path, px)
            try:
                f.set_variation_by_axes([max(400, min(700, w))])
            except Exception:
                pass
            return f
    if "GothamSSm" in family or "Montserrat" in family:
        # Gotham SSm (Roblox's own, not distributable): Montserrat, the same geometric build, stands in.
        path = os.path.join(FONT_DIR, "Montserrat[wght].ttf")
        if os.path.exists(path):
            f = ImageFont.truetype(path, px)
            try:
                f.set_variation_by_axes([max(100, min(900, w))])
            except Exception:
                pass
            return f
    if "FredokaOne" in family and os.path.exists(os.path.join(FONT_DIR, "FredokaOne.ttf")):
        return ImageFont.truetype(os.path.join(FONT_DIR, "FredokaOne.ttf"), px) # (npm: @fontsource/fredoka-one)
    for word, file in (("Fredoka", "Fredoka.ttf"), ("Nunito", "Nunito.ttf")):
        path = os.path.join(FONT_DIR, file)
        if word in family and os.path.exists(path):
            f = ImageFont.truetype(path, px)
            try:
                f.set_variation_by_axes([700, 100] if word == "Fredoka" else [max(400, min(900, w))])
            except Exception:
                pass
            return f
    if "Michroma" in family:
        path = os.path.join(FONT_DIR, "Michroma-Regular.ttf")
        if os.path.exists(path):
            return ImageFont.truetype(path, px)
    if "RobotoMono" in family:
        path = os.path.join(FONT_DIR, "RobotoMono[wght].ttf")
        if os.path.exists(path):
            f = ImageFont.truetype(path, px)
            try:
                f.set_variation_by_axes([max(100, min(700, w))])
            except Exception:
                pass
            return f
    if "LuckiestGuy" in family:
        path = os.path.join(FONT_DIR, "LuckiestGuy-Regular.ttf")
        if os.path.exists(path):
            return ImageFont.truetype(path, px)
    if "11702779409" in family:  # Poppins
        nearest = min(POPPINS, key=lambda k: abs(k - w))
        path = os.path.join(FONT_DIR, POPPINS[nearest])
        if os.path.exists(path):
            return ImageFont.truetype(path, px)
    return None


def font(weight, size, family="", style="Normal"):
    # (Roblox's TextSize is the height of a whole line, not the font's own size: measured from phone screenshots.)
    px = max(4, round(size / (1.19 if "Fredoka" in family else 1.333 if "Nunito" in family else 1), 1))
    key = (family, weight, style, px)
    if key in _fonts:
        return _fonts[key]
    f = house_font(family, weight, style, px)
    if f is None:
        path = SERIF if ("Merriweather" in family or "Garamond" in family or "12187365769" in family) else FONT_FILES.get(weight, FONT_FILES["Regular"])
        # DejaVu runs wide next to the house faces: shrink a touch so widths match better.
        f = ImageFont.truetype(path, max(4, int(round(size * 0.88))))
    _fonts[key] = f
    return f


def kids_of(node, cls):
    return [k for k in node["kids"] if k["class"] == cls]


def first(node, cls):
    for k in node["kids"]:
        if k["class"] == cls:
            return k
    return None


def pads(node, w, h):
    """A node's UIPadding (top, bottom, left, right) in its own unscaled pixels: offset plus
    scale of its own size, as Roblox does."""
    padn = first(node, "UIPadding")
    if not padn:
        return 0, 0, 0, 0
    pt, pb, pl, pr = padn["pad"]
    ps = padn.get("padS")
    if ps:
        pt, pb, pl, pr = pt + ps[0] * h, pb + ps[1] * h, pl + ps[2] * w, pr + ps[3] * w
    return pt, pb, pl, pr


GUI_CLASSES = {"Frame", "TextLabel", "TextButton", "TextBox", "CanvasGroup", "ImageLabel", "ImageButton", "ScrollingFrame", "ViewportFrame"}


def is_gui(n):
    return n["class"] in GUI_CLASSES


def fitted_size(n, width, height):
    """TextScaled: the largest size (up to UITextSizeConstraint's max) whose text fits."""
    cons = first(n, "UITextSizeConstraint")
    hi = cons["maxText"] if cons else 100
    lo = cons["minText"] if cons else 1
    size = hi
    while size > lo:
        f = font(n.get("weight", "Regular"), size, n.get("family", ""), n.get("style", "Normal"))
        try:
            long = f.getlength(n.get("text", ""))
        except Exception:  # (a glyph the preview's fonts can't lay out: estimate instead)
            long = len(n.get("text", "")) * size * 0.55
        if long <= width and size <= height + 1:
            break
        size -= 0.5
    return size


def plain(text):
    """RichText's words without their tags, and the colour each letter has been given (None: the label's own)."""
    out, inks, colour = "", [], None
    for bit in re.split(r"(<[^>]*>)", text):
        if bit.startswith("<"):
            m = re.search(r'color="#([0-9A-Fa-f]{6})"', bit)
            colour = tuple(int(m.group(1)[k:k + 2], 16) for k in (0, 2, 4)) if m else None
            continue
        bit = bit.replace("&lt;", "<").replace("&gt;", ">").replace("&amp;", "&")
        out += bit
        inks += [(c, colour) for c in bit if c != " "]
    return out, inks


def text_block(n, width):
    """Lines and height of a label's text when wrapped to `width`."""
    f = font(n.get("weight", "Regular"), n.get("textSize", 14), n.get("family", ""), n.get("style", "Normal"))
    text = n.get("text", "")
    lines = []
    for para in text.split("\n"):
        if not n.get("wrap") or width <= 0:
            lines.append(para)
            continue
        words, cur = para.split(" "), ""
        for w in words:
            trial = (cur + " " + w).strip() if cur else w
            if f.getlength(trial) <= width or not cur:
                cur = trial
            else:
                lines.append(cur)
                cur = w
        lines.append(cur)
    line_h = n.get("textSize", 14)
    return lines, line_h * len(lines), f


class Box:
    def __init__(self, x, y, w, h):
        self.x, self.y, self.w, self.h = x, y, w, h


def measure(node, parent):
    """Computes node['_rect'] (and children's) given the parent's content Box."""
    pos, size = node["pos"], node["size"]
    w = parent.w * size[0] + size[1]
    h = parent.h * size[2] + size[3]
    sc = first(node, "UIScale")
    s = sc["scale"] if sc else 1.0
    node["_s"] = s
    cons = first(node, "UISizeConstraint")
    if cons:
        # (An unbounded MaxSize, math.huge, comes through the JSON as null.)
        hi = cons.get("max") or [None, None]
        lo = cons.get("min") or [0, 0]
        if hi[0] is not None:
            w = min(w, hi[0])
        if hi[1] is not None:
            h = min(h, hi[1])
        w, h = max(w, lo[0] or 0), max(h, lo[1] or 0)
    # Automatic width from a single line of text (tabs and the like): the words plus padding.
    if node.get("auto") in ("X", "XY") and "text" in node and not node.get("wrap"):
        f = font(node.get("weight", "Regular"), node.get("textSize", 14), node.get("family", ""), node.get("style", "Normal"))
        _, _, pl, pr = pads(node, w, h)
        w = max(w, max((f.getlength(line) for line in node.get("text", "").split("\n")), default=0) + pl + pr)
    # Automatic height from wrapped text.
    if node.get("auto") in ("Y", "XY") and "text" in node:
        _, th, _ = text_block(node, w)
        h = max(h, th)
    node["_w0"], node["_h0"] = w, h
    return w * s, h * s


def place(node, parent, at=None):
    w, h = measure(node, parent)
    if at is None:
        ax, ay = node["anchor"]
        px = parent.x + parent.w * node["pos"][0] + node["pos"][1]
        py = parent.y + parent.h * node["pos"][2] + node["pos"][3]
        x, y = px - ax * w, py - ay * h
    else:
        x, y = at
    node["_rect"] = Box(x, y, w, h)
    layout_children(node)
    # Automatic height from a list of children.
    if node.get("auto") in ("Y", "XY") and "text" not in node:
        lst = first(node, "UIListLayout")
        content_h = node.get("_content_h", 0)
        pt, pb, _, _ = pads(node, w, h)
        if lst or any(is_gui(k) for k in node["kids"]):
            new_h = max(h, (content_h + pt + pb) * node["_s"])
            cons = first(node, "UISizeConstraint")
            if cons and cons.get("min"):
                new_h = max(new_h, (cons["min"][1] or 0) * node["_s"])
            if abs(new_h - h) > 0.5:
                ax, ay = node["anchor"]
                if at is None:
                    py = parent.y + parent.h * node["pos"][2] + node["pos"][3]
                    y = py - ay * new_h
                node["_rect"] = Box(x, y, w, new_h)
                layout_children(node)


def layout_children(node):
    r = node["_rect"]
    s = node["_s"]
    pt, pb, pl, pr = pads(node, r.w / s if s else r.w, r.h / s if s else r.h)
    content = Box(r.x + pl * s, r.y + pt * s, r.w - (pl + pr) * s, r.h - (pt + pb) * s)
    # A scrolled ScrollingFrame: its children move up (and left) by where it's scrolled to.
    cv = node.get("canvas")
    if cv:
        content = Box(content.x - cv[0] * s, content.y - cv[1] * s, content.w, content.h)
    # Children are laid out in the unscaled space, then scaled with the parent.
    inner = Box(content.x, content.y, content.w / s if s else content.w, content.h / s if s else content.h)
    lst = first(node, "UIListLayout")
    grid = first(node, "UIGridLayout")
    guis = [k for k in node["kids"] if is_gui(k)]
    if grid:
        cw = inner.w * grid["cell"][0] + grid["cell"][1]
        ch = inner.h * grid["cell"][2] + grid["cell"][3]
        px = inner.w * grid["cellPad"][0] + grid["cellPad"][1]
        py = inner.h * grid["cellPad"][2] + grid["cellPad"][3]
        per_row = max(1, int((inner.w + px) // (cw + px)))
        vis = sorted([k for k in guis if k.get("visible", True)], key=lambda k: k.get("order", 0))
        rows = math.ceil(len(vis) / per_row) if vis else 0
        for i, k in enumerate(vis):
            col, row = i % per_row, i // per_row
            in_row = min(per_row, len(vis) - row * per_row)
            used = in_row * cw + (in_row - 1) * px
            x0 = inner.x + ((inner.w - used) / 2 if grid["hAlign"] == "Center" else 0)
            k["size"] = [0, cw, 0, ch]
            place(k, inner, (x0 + col * (cw + px), inner.y + row * (ch + py)))
        node["_content_h"] = rows * ch + max(0, rows - 1) * py
        for k in guis:
            if "_rect" not in k:
                place(k, inner)
    elif lst:
        guis_v = [k for k in guis if k.get("visible", True)]
        guis_v.sort(key=lambda k: k.get("order", 0))
        padding = lst["padding"][1] + lst["padding"][0] * (inner.h if lst["dir"] == "Vertical" else inner.w)
        sizes = [measure(k, inner) for k in guis_v]
        if lst["dir"] == "Vertical":
            # First pass: lay each child out where it stands, to learn its real (automatic) height.
            heights = []
            for k, (kw, kh) in zip(guis_v, sizes):
                place(k, inner, (inner.x, inner.y))
                heights.append(k["_rect"].h)
            total = sum(heights) + padding * max(0, len(heights) - 1)
            node["_content_h"] = total
            y = inner.y
            if lst["vAlign"] == "Center":
                y = inner.y + (inner.h - total) / 2
            elif lst["vAlign"] == "Bottom":
                y = inner.y + inner.h - total
            for k, (kw, kh) in zip(guis_v, sizes):
                kw = k["_rect"].w
                if lst["hAlign"] == "Center":
                    x = inner.x + (inner.w - kw) / 2
                elif lst["hAlign"] == "Right":
                    x = inner.x + inner.w - kw
                else:
                    x = inner.x
                place(k, inner, (x, y))
                y += k["_rect"].h + padding
        else:
            total = sum(sz[0] for sz in sizes) + padding * max(0, len(sizes) - 1)
            node["_content_h"] = max([sz[1] for sz in sizes] + [0])
            x = inner.x
            if lst["hAlign"] == "Center":
                x = inner.x + (inner.w - total) / 2
            elif lst["hAlign"] == "Right":
                x = inner.x + inner.w - total
            for k, (kw, kh) in zip(guis_v, sizes):
                if lst["vAlign"] == "Center":
                    y = inner.y + (inner.h - kh) / 2
                elif lst["vAlign"] == "Bottom":
                    y = inner.y + inner.h - kh
                else:
                    y = inner.y
                place(k, inner, (x, y))
                x += kw + padding
            # (Side by side, the row is as tall as its tallest child once that child has grown to
            # fit its words: an automatic height is only known after it's laid out.)
            node["_content_h"] = max([k["_rect"].h for k in guis_v] + [node["_content_h"]])
        for k in guis:
            if "_rect" not in k:
                place(k, inner)
    else:
        bottom = 0
        for k in guis:
            place(k, inner)
            bottom = max(bottom, k["_rect"].y + k["_rect"].h - inner.y)
        node["_content_h"] = bottom
    if s != 1:
        for k in guis:
            scale_tree(k, content.x, content.y, s)


def scale_tree(node, ox, oy, s):
    """Applies a parent's UIScale to a laid-out subtree, about the parent's content corner."""
    if "_rect" in node:
        r = node["_rect"]
        node["_rect"] = Box(ox + (r.x - ox) * s, oy + (r.y - oy) * s, r.w * s, r.h * s)
        node["_S"] = node.get("_S", 1) * s
    for k in node["kids"]:
        if is_gui(k):
            scale_tree(k, ox, oy, s)


def gradient_fill(w, h, grad, base_rgb, base_t):
    w, h = max(1, int(round(w))), max(1, int(round(h))
    )
    u = (np.arange(w) + 0.5) / w
    v = (np.arange(h) + 0.5) / h
    U, V = np.meshgrid(u, v)
    rgb = np.ones((h, w, 3)) * np.array(base_rgb)
    alpha = np.full((h, w), 1 - base_t)
    if grad and grad.get("enabled", True):
        rad = math.radians(grad.get("rot", 0))
        off = grad.get("offset", [0, 0])
        t = 0.5 + (U - 0.5 - off[0]) * math.cos(rad) + (V - 0.5 - off[1]) * math.sin(rad)
        t = np.clip(t, 0, 1)
        cs = grad["colors"]
        ts = [c[0] for c in cs]
        for ch in range(3):
            rgb[..., ch] = rgb[..., ch] * np.interp(t, ts, [c[1 + ch] for c in cs])
        tr = grad["trans"]
        alpha = alpha * (1 - np.interp(t, [x[0] for x in tr], [x[1] for x in tr]))
    arr = np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(alpha, 0, 1) * 255]).astype(np.uint8)
    return Image.fromarray(arr, "RGBA")


def rounded_mask(size, box, radius):
    m = Image.new("L", size, 0)
    # (A shape smaller than its own inset, a speck in a small illustration, draws nothing.)
    if box[2] < box[0] or box[3] < box[1]:
        return m
    ImageDraw.Draw(m).rounded_rectangle(box, radius=max(0, radius), fill=255)
    return m


# Uploaded pictures, by the number in "rbxassetid://". IMAGES: folders to look in for <number>.png (and
# "avatar.png", which stands for a player's own picture).
IMAGES = [p for p in os.environ.get("IMAGES", "").split(":") if p]
_pictures = {}


def picture(name):
    if name not in _pictures:
        found = None
        key = "avatar" if name.startswith("rbxthumb://") else "".join(c for c in name if c.isdigit())
        for folder in IMAGES:
            path = os.path.join(folder, key + ".png")
            if found is None and key and os.path.exists(path):
                found = Image.open(path).convert("RGBA")
        if found is None:
            print("no picture for", name)
        _pictures[name] = found
    return _pictures[name]


def draw_image(layer, node, pic, X, Y, W, H, radius, grad, amul):
    ox, oy, rw, rh = node.get("rect", [0, 0, 0, 0])
    if rw > 0 and rh > 0:
        pic = pic.crop((int(ox), int(oy), int(ox + rw), int(oy + rh)))
    w, h = max(1, int(round(W))), max(1, int(round(H)))
    how = node.get("scaling", "Stretch")
    if how == "Fit":
        q = min(w / pic.width, h / pic.height)
        small = pic.resize((max(1, round(pic.width * q)), max(1, round(pic.height * q))), Image.LANCZOS)
        full = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        full.paste(small, ((w - small.width) // 2, (h - small.height) // 2))
    elif how == "Crop":
        q = max(w / pic.width, h / pic.height)
        small = pic.resize((max(1, round(pic.width * q)), max(1, round(pic.height * q))), Image.LANCZOS)
        x, y = (small.width - w) // 2, (small.height - h) // 2
        full = small.crop((x, y, x + w, y + h))
    else:
        full = pic.resize((w, h), Image.LANCZOS)
    a = np.array(full).astype(np.float32)
    a[..., :3] *= np.array(node.get("tint", [1, 1, 1]))
    a[..., 3] *= (1 - node.get("imageT", 0)) * amul
    if grad:
        g = np.array(gradient_fill(w, h, grad, [1, 1, 1], 0)).astype(np.float32)[:h, :w]
        a[: g.shape[0], : g.shape[1], :3] *= g[..., :3] / 255
        a[: g.shape[0], : g.shape[1], 3] *= g[..., 3] / 255
    if radius > 0:
        a[..., 3] *= np.array(rounded_mask((w, h), (0, 0, w - 1, h - 1), radius)).astype(np.float32) / 255
    layer.alpha_composite(Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA"), (int(round(X)), int(round(Y))))


def draw_node(canvas, node, alpha_mul, k, clip=None):
    if not node.get("visible", True):
        return
    r = node["_rect"]
    # (TIGHT: also what's over the edge of the screen.)
    if os.environ.get("TIGHT") and node.get("text") and node.get("textT", 1) < 0.9 and (r.x < -1 or r.y < -1 or (r.x + r.w) * k > canvas.width + 1 or (r.y + r.h) * k > canvas.height + 1):
        print("TIGHT off", node.get("name"), repr(node["text"]), "%d,%d %dx%d" % (r.x, r.y, r.w, r.h))
    group_t = node.get("groupT", 0)
    amul = alpha_mul * (1 - group_t)
    rot = node.get("rot", 0) or 0
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0)) if rot else canvas
    W, H = r.w * k, r.h * k
    X, Y = r.x * k, r.y * k
    corner = first(node, "UICorner")
    radius = 0
    if corner:
        radius = min(W, H) * corner["radius"][0] + corner["radius"][1] * k * node["_s"] * node.get("_S", 1)
        radius = min(radius, min(W, H) / 2)
    grad = first(node, "UIGradient")
    if node["class"] in ("Frame", "TextLabel", "TextButton", "CanvasGroup", "TextBox", "ScrollingFrame") and node.get("bgT", 1) < 1 and W >= 1 and H >= 1:
        fill = gradient_fill(W, H, grad, node["bg"], node["bgT"])
        m = rounded_mask(fill.size, (0, 0, fill.size[0] - 1, fill.size[1] - 1), radius)
        a = np.array(fill)
        a[..., 3] = (a[..., 3].astype(np.float32) * np.array(m) / 255 * amul).astype(np.uint8)
        layer.alpha_composite(Image.fromarray(a, "RGBA"), (int(round(X)), int(round(Y))))
    stroke = first(node, "UIStroke")
    # On a text object a stroke outlines the letters (ApplyStrokeMode Contextual, Roblox's default);
    # only Border draws round the box.
    text_stroke = None
    if stroke and node["class"] in ("TextLabel", "TextButton", "TextBox") and stroke.get("mode", "Contextual") != "Border":
        text_stroke, stroke = stroke, None
    if stroke and stroke.get("enabled", True) and stroke["trans"] < 1 and W >= 1:
        t = max(1, stroke["thickness"] * k * node["_s"] * node.get("_S", 1))
        pad = int(t + 2)
        ow, oh = int(W + 2 * pad), int(H + 2 * pad)
        outer = rounded_mask((ow, oh), (pad - t, pad - t, pad + W - 1 + t, pad + H - 1 + t), radius + t)
        inner = rounded_mask((ow, oh), (pad, pad, pad + W - 1, pad + H - 1), radius)
        ring = np.clip(np.array(outer, dtype=np.int16) - np.array(inner, dtype=np.int16), 0, 255)
        sg = first(stroke, "UIGradient")
        col = gradient_fill(ow, oh, sg, stroke["color"], stroke["trans"])
        a = np.array(col)
        a[..., 3] = (a[..., 3].astype(np.float32) * ring / 255 * amul).astype(np.uint8)
        layer.alpha_composite(Image.fromarray(a, "RGBA"), (int(round(X - pad)), int(round(Y - pad))))
    if node["class"] == "ViewportFrame" and node.get("picture") and W >= 2 and H >= 2:
        # (A small 3D picture, drawn by tools/view into the snapshot's folder.)
        src = os.path.join(PICTURES, node["picture"] + ".png")
        if os.path.exists(src):
            side = int(round(min(W, H)))
            pic = Image.open(src).convert("RGBA")
            pw, ph = side, side
            if node.get("aspect"):
                # (Drawn square, with this much of it to be seen.)
                a, s = W / H, pic.width
                cw, ch = (s * a, s) if a < 1 else (s, s / a)
                pic = pic.crop((int((s - cw) / 2), int((s - ch) / 2), int((s + cw) / 2), int((s + ch) / 2)))
                pw, ph = int(round(W)), int(round(H))
            pic = pic.resize((pw, ph), Image.LANCZOS)
            a = np.array(pic).astype(np.float32)
            a[..., :3] *= np.array(node.get("tint", [1, 1, 1]))
            a[..., 3] *= (1 - node.get("pictureT", 0)) * amul
            layer.alpha_composite(Image.fromarray(a.astype(np.uint8), "RGBA"), (int(round(X + (W - pw) / 2)), int(round(Y + (H - ph) / 2))))
    if node["class"] == "ImageLabel" and node.get("image") and node.get("imageT", 0) < 1 and W >= 2 and H >= 2:
        pic = picture(node["image"])
        if pic is not None:
            draw_image(layer, node, pic, X, Y, W, H, radius, grad, amul)
    if node.get("text") == "\ue002":
        # (Roblox's fonts have a mark of their own for Robux there; no other font does. A plain hexagon coin.)
        side = node.get("textSize", 14) * node["_s"] * node.get("_S", 1) * k * 0.74
        big = 8
        coin = Image.new("L", (int(side * big), int(side * big)), 0)
        d = ImageDraw.Draw(coin)
        q = coin.width / 2

        def hexagon(r):
            return [(q + r * q * math.sin(math.pi / 3 * n), q - r * q * math.cos(math.pi / 3 * n)) for n in range(6)]

        d.polygon(hexagon(0.98), fill=255)
        d.polygon(hexagon(0.72), fill=0)
        d.rectangle((q * 0.74, q * 0.74, q * 1.26, q * 1.26), fill=255)
        coin = coin.resize((max(1, int(side)), max(1, int(side))), Image.LANCZOS)
        ink = Image.new("RGBA", coin.size, tuple(int(255 * v) for v in node["textColor"]) + (255,))
        ink.putalpha(coin.point(lambda v: int(v * amul)))
        layer.alpha_composite(ink, (int(X + (W - side) / 2), int(Y + (H - side) / 2)))
    elif "text" in node and node.get("text") and node.get("textT", 1) < 1:
        ts = node["_s"] * node.get("_S", 1)
        pt, pb, pl, pr = pads(node, r.w / ts, r.h / ts)
        avail_w = r.w / ts - pl - pr
        avail_h = r.h / ts - pt - pb
        if node.get("scaled"):
            node = dict(node)
            node["textSize"] = fitted_size(node, avail_w, avail_h)
        inks, said = None, 0
        if node.get("rich"):
            node = dict(node)
            node["text"], inks = plain(node["text"])
        lines, th, f0 = text_block(node, avail_w)
        f = font(node.get("weight", "Regular"), node.get("textSize", 14) * ts * k, node.get("family", ""), node.get("style", "Normal"))
        line_h = node.get("textSize", 14) * ts * k
        X, W = X + pl * ts * k, W - (pl + pr) * ts * k
        Y, H = Y + pt * ts * k, H - (pt + pb) * ts * k
        total = line_h * len(lines)
        ya = node.get("yAlign", "Center")
        y = Y + (H - total) / 2 if ya == "Center" else (Y if ya == "Top" else Y + H - total)
        d = ImageDraw.Draw(layer)
        c = node.get("textColor", [1, 1, 1])
        tcol = tuple(int(255 * v) for v in c) + (int(255 * (1 - node["textT"]) * amul),)
        # (TIGHT: also says which words don't fit where they're put.)
        if os.environ.get("TIGHT") and node["textT"] < 0.9 and amul > 0.3:
            widest = max([f.getlength(line) for line in lines] or [0])
            if widest > W + 1:
                print("TIGHT wide", node.get("name"), repr(" / ".join(lines)), "%d in %d" % (widest, W))
            elif total > H + line_h * 0.12:
                print("TIGHT tall", node.get("name"), repr(" / ".join(lines)), "%d in %d" % (total, H))
        # TextTruncate AtEnd: a line too long for its box ends in "…" (Roblox's own).
        if node.get("truncate") == "AtEnd" and not node.get("scaled"):
            cut = []
            for line in lines:
                if f.getlength(line) > W + 0.5:
                    while line and f.getlength(line + "…") > W:
                        line = line[:-1]
                    line = line + "…"
                cut.append(line)
            lines = cut
        for line in lines:
            lw = f.getlength(line)
            xa = node.get("xAlign", "Center")
            x = X + (W - lw) / 2 if xa == "Center" else (X if xa == "Left" else X + W - lw)
            if text_stroke and text_stroke.get("enabled", True) and text_stroke["trans"] < 1:
                sw = max(1, int(round(text_stroke["thickness"] * ts * k)))
                sc = tuple(int(255 * v) for v in text_stroke["color"]) + (int(255 * (1 - text_stroke["trans"]) * amul),)
                d.text((x, y), line, font=f, fill=sc, stroke_width=sw, stroke_fill=sc)
            blend = first(node, "UIGradient")
            if inks and not blend:
                # (Words in colours of their own, a letter at a time: near enough, and it lands where the line does.)
                past = ""
                for letter in line:
                    if letter == " ":
                        past += letter
                        continue
                    while said < len(inks) and inks[said][0] != letter:
                        said += 1
                    own = inks[said][1] if said < len(inks) else None
                    said += 1
                    d.text((x + f.getlength(past), y), letter, font=f, fill=tuple(own) + (tcol[3],) if own else tcol)
                    past += letter
            elif blend and node["bgT"] >= 1:
                # (A blend on words goes across the whole of what they're in.)
                ink = Image.new("L", canvas.size, 0)
                ImageDraw.Draw(ink).text((x, y), line, font=f, fill=tcol[3])
                wash = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
                wash.paste(gradient_fill(int(W), int(H), blend, c, 0), (int(X), int(Y)))
                a = np.array(wash)
                a[..., 3] = (a[..., 3].astype(np.float32) * np.array(ink) / 255).astype(np.uint8)
                layer.alpha_composite(Image.fromarray(a, "RGBA"))
            else:
                d.text((x, y), line, font=f, fill=tcol)
            y += line_h
    kids = [kk for kk in node["kids"] if is_gui(kk)]
    kids.sort(key=lambda kk: kk.get("z", 1))
    child_clip = clip
    clips = node.get("clip") or node["class"] in ("CanvasGroup", "ScrollingFrame")
    if clips and not rot:
        child_clip = (X, Y, X + W, Y + H)
    for kk in kids:
        if child_clip and clips:
            sub = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
            draw_node(sub, kk, amul, k, child_clip)
            m = Image.new("L", canvas.size, 0)
            ImageDraw.Draw(m).rectangle(child_clip, fill=255)
            a = np.array(sub)
            a[..., 3] = (a[..., 3].astype(np.float32) * np.array(m) / 255).astype(np.uint8)
            layer.alpha_composite(Image.fromarray(a, "RGBA"))
        else:
            draw_node(layer, kk, amul, k, child_clip)
    if rot:
        cx, cy = X + W / 2, Y + H / 2
        rotated = layer.rotate(-rot, resample=Image.BICUBIC, center=(cx, cy))
        canvas.alpha_composite(rotated)


def render(snapshot, out, k=1.0):
    global PICTURES
    PICTURES = os.path.dirname(os.path.abspath(snapshot))
    data = json.load(open(snapshot))
    vw, vh = data["viewport"]
    canvas = Image.new("RGBA", (int(vw * k), int(vh * k)), (34, 34, 38, 255))
    # BACKDROP: a picture of the game to put behind the screen.
    behind = os.environ.get("BACKDROP")
    if behind:
        pic = Image.open(behind).convert("RGBA")
        grow = max(canvas.width / pic.width, canvas.height / pic.height)
        pic = pic.resize((math.ceil(pic.width * grow), math.ceil(pic.height * grow)), Image.LANCZOS)
        canvas.paste(pic.crop((0, 0, canvas.width, canvas.height)))
    guis = [g for g in data["guis"] if g.get("enabled", True)]
    guis.sort(key=lambda g: g.get("order", 0))
    for g in guis:
        inset = 0 if g.get("ignoreInset") else TOPBAR
        screen = Box(0, inset, vw, vh - inset)
        scale = first(g, "UIScale")
        s = scale["scale"] if scale else 1.0
        # A ScreenGui's UIScale scales its whole canvas.
        base = Box(0, inset, vw / s, (vh - inset) / s)
        for n in [kk for kk in g["kids"] if is_gui(kk)]:
            place(n, base)
            if s != 1:
                scale_tree(n, 0, inset, s)
        layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
        for n in sorted([kk for kk in g["kids"] if is_gui(kk)], key=lambda kk: kk.get("z", 1)):
            draw_node(layer, n, 1.0, k)
        canvas.alpha_composite(layer)
    canvas.convert("RGB").save(out)


if __name__ == "__main__":
    src = sys.argv[1]
    dst = sys.argv[2] if len(sys.argv) > 2 and not sys.argv[2].startswith("--") else src.replace(".json", ".png")
    # (SCALE=2: twice as sharp.)
    render(src, dst, float(os.environ.get("SCALE", "1")))
    print(dst)

"""Makes all placeholder pixel art for the test room.

Run from the project folder:  python3 tools/make_art.py
Needs Pillow and numpy. Every file it writes can be replaced by hand-drawn art of the same size.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "art")
W, H = 640, 360
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def save(img, name):
    img.save(os.path.join(OUT, name + ".png"))


def bayer(h, w):
    return np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]


def noise(w, h, cell_x, cell_y, seed, octaves=4):
    """Smooth value noise that repeats horizontally."""
    r = np.random.default_rng(seed)
    out = np.zeros((h, w))
    amp, total = 1.0, 0.0
    for o in range(octaves):
        nx = max(1, round(w / max(1, cell_x / 2 ** o)))
        ny = max(1, round(h / max(1, cell_y / 2 ** o))) + 2
        g = r.random((ny, nx))
        xs = np.arange(w) * nx / w
        ys = np.arange(h) * (ny - 2) / h
        x0, y0 = xs.astype(int), ys.astype(int)
        fx, fy = xs - x0, ys - y0
        fx, fy = fx * fx * (3 - 2 * fx), (fy * fy * (3 - 2 * fy))[:, None]
        x1 = (x0 + 1) % nx
        a = g[y0][:, x0 % nx] * (1 - fx) + g[y0][:, x1] * fx
        b = g[y0 + 1][:, x0 % nx] * (1 - fx) + g[y0 + 1][:, x1] * fx
        out += amp * (a * (1 - fy) + b * fy)
        total += amp
        amp *= 0.5
    return out / total


def ramp(value, colors, dither=0.9):
    """Maps 0..1 to a list of colours with ordered dithering between neighbours."""
    h, w = value.shape
    pal = np.array([rgb(c) for c in colors], dtype=np.uint8)
    v = np.clip(value, 0, 1) * (len(colors) - 1)
    idx = np.floor(v + (bayer(h, w) - 0.5) * dither + 0.5).astype(int)
    return pal[np.clip(idx, 0, len(colors) - 1)]


def grid(rows, pal, name):
    w = max(len(r) for r in rows)
    img = Image.new("RGBA", (w, len(rows)))
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in pal:
                img.putpixel((x, y), rgb(pal[c]) + (255,))
    save(img, name)


# --------------------------------------------------------------------------- the icon
def icon():
    """The duckling itself has no art files. scripts/duck_body.gd draws it."""
    img = Image.new("RGBA", (32, 32), rgb("#2f5d66") + (255,))
    d = ImageDraw.Draw(img)
    dark, red, deep = rgb("#10181f"), rgb("#e2463f"), rgb("#b52b34")
    d.pieslice([2, 1, 30, 25], 180, 360, fill=dark)
    d.pieslice([3, 2, 29, 24], 180, 360, fill=red)
    d.pieslice([11, 2, 21, 24], 180, 360, fill=deep)
    d.line([(16, 13), (16, 18)], fill=dark, width=3)
    d.line([(16, 13), (16, 18)], fill=rgb("#c9d3d0"))
    d.ellipse([8, 15, 24, 31], fill=dark)
    d.rectangle([7, 25, 25, 31], fill=dark)
    d.ellipse([9, 16, 23, 30], fill=rgb("#f3efe2"))
    d.rectangle([8, 26, 24, 31], fill=rgb("#f3efe2"))
    d.rectangle([23, 23, 28, 26], fill=dark)
    d.rectangle([23, 24, 27, 25], fill=rgb("#f08a3e"))
    d.rectangle([19, 21, 20, 23], fill=dark)
    img.resize((128, 128), 0).save(os.path.join(OUT, "..", "icon.png"))


# --------------------------------------------------------------------------- the heron
def feathered(w, h, outline, colors, name, light=(-0.35, -0.95), row=5, seed=3, streak=None):
    """Fills a polygon with rows of overlapping feathers, lit from one side."""
    s = 4
    big = Image.new("L", (w * s, h * s))
    ImageDraw.Draw(big).polygon([(x * s, y * s) for x, y in outline], fill=255)
    mask = np.array(big.resize((w, h), Image.BOX)) > 110
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    top = np.where(mask.any(0), mask.argmax(0), 0)
    bot = np.where(mask.any(0), h - 1 - mask[::-1].argmax(0), 1)
    v = (ys - top) / np.maximum(1, bot - top)
    u = xs / w
    shade = 0.86 - v * 0.75 + (u - 0.5) * -light[0] * 0.5
    slant = xs + ys * 0.55
    band = np.floor(ys / row)
    phase = (slant + band * row * 0.9) % (row * 1.9)
    edge = (ys % row) > row - 1.6 + np.abs(phase / (row * 1.9) - 0.5) * 1.8
    shade = shade - edge * 0.2 + (np.random.default_rng(seed).random((h, w)) - 0.5) * 0.05
    img = np.zeros((h, w, 4), np.uint8)
    img[..., :3] = ramp(shade, colors, 0.45)
    if streak:
        for (x0, y0, x1, y1, c) in streak:
            n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
            for i in range(n):
                x, y = int(x0 + (x1 - x0) * i / n), int(y0 + (y1 - y0) * i / n)
                if 0 <= x < w and 0 <= y < h:
                    img[y, x, :3] = rgb(c)
    img[..., 3] = mask * 255
    save(Image.fromarray(img), name)


HERON = ["#1c2836", "#2a3b4c", "#3c5265", "#547084", "#7793a2", "#a4bcc2", "#d3e0dc"]


def heron():
    feathered(54, 32, [(0, 23), (7, 16), (18, 7), (32, 2), (44, 3), (52, 9), (53, 16), (48, 24),
                       (38, 30), (25, 30), (13, 26), (5, 26)], HERON[1:6], "heron_body")
    feathered(46, 20, [(0, 18), (8, 9), (20, 2), (34, 0), (44, 4), (45, 10), (38, 15), (24, 17),
                       (12, 19)], HERON[0:5], "heron_wing", row=4, seed=9)
    # Head, 24x15. The beak is drawn by the game because it opens.
    grid([
        "......kkkkkk........",
        "kkkkkkkkkkkkkk......",
        ".kkkkkkkkkkkkkkk....",
        "...wwwkkkkkkkkkkk...",
        "..wwwwwwwkkyykkkww..",
        "..wwwwwwwwwyKwwwwww.",
        "...wwwwwwwwwwwwwwww.",
        "...swwwwwwwwwwwws...",
        "....sswwwwwwsss.....",
        "......sssss.........",
    ], {"k": "#1c2836", "w": "#d3e0dc", "s": "#8aa3ab", "y": "#ffd34d", "K": "#1a1016"},
        "heron_head")


# --------------------------------------------------------------------------- backgrounds
def sky():
    ys, xs = np.mgrid[0:H, 0:W].astype(float)
    v = ys / 300.0
    sun = np.hypot(xs - 452, (ys - 208) * 1.15)
    v = v + np.exp(-sun / 120) * 0.42
    streaks = noise(W, H, 190, 16, 5, 5)
    v = v + (streaks - 0.5) * 0.38 * np.clip(ys / 170, 0.15, 1)
    cols = ["#12303f", "#173c4b", "#1f4b58", "#2b5d66", "#3d7073", "#5a837c", "#83967f",
            "#b0a47c", "#d6ab72", "#edb872", "#f8cd88", "#fde2a6"]
    img = ramp(v * 0.93, cols, 0.95)
    disc = sun < 25
    img[disc] = rgb("#fff3cd")
    img[(sun >= 25) & (sun < 28)] = rgb("#fde2a6")
    for y, thick, x0, x1 in ((209, 1, 432, 482), (215, 2, 420, 470), (222, 2, 436, 480), (229, 3, 426, 476)):
        img[y:y + thick, x0:x1] = rgb("#f3c27c")
    save(Image.fromarray(img), "bg_sky")


def layer(w=1280, h=H):
    return Image.new("RGBA", (w, h))


def haze(img, start, end, color, strength):
    """Fades a layer into dusty air towards the ground."""
    a = np.array(img)
    h, w = a.shape[:2]
    t = np.clip((np.arange(h)[:, None] - start) / (end - start), 0, 1) * strength
    on = (t + (bayer(h, w) - 0.5) * 0.16) * np.ones((h, w))
    q = np.round(np.clip(on, 0, 1) * 7) / 7
    c = np.array(rgb(color))
    a[..., :3] = (a[..., :3] * (1 - q[..., None]) + c * q[..., None]).astype(np.uint8)
    return Image.fromarray(a)


def rim_light(img, color, amount=0.6, dx=1):
    """Lights the pixels that face the sun."""
    a = np.array(img).astype(float)
    alpha = a[..., 3] > 0
    beside = np.roll(alpha, -dx, axis=1)
    above = np.roll(alpha, 1, axis=0)
    edge = alpha & (~beside | ~above)
    a[edge, :3] = a[edge, :3] * (1 - amount) + np.array(rgb(color)) * amount
    return Image.fromarray(a.astype(np.uint8))


def ridge(draw, base, amp, color, seed, w=1280, h=H):
    n = noise(w, 1, 260, 1, seed, 5)[0]
    pts = [(x, base - (n[x] - 0.4) * amp) for x in range(w)]
    draw.polygon([(0, h)] + pts + [(w, h)], fill=rgb(color) + (255,))


def lid(d, cx, base, half, tall, colors):
    """The giant lid that was meant to close over the plant. Half of it has its plates, the rest never got them."""
    plate, dark, lite = (rgb(c) + (255,) for c in colors)

    def at(a, k):
        return cx + math.cos(a) * half * k, base - math.sin(a) * tall * k
    steps = 40
    for i in range(steps):
        a, b = math.pi * i / steps, math.pi * (i + 1) / steps
        if i >= 17:  # The finished side.
            d.polygon([at(a, 1.0), at(b, 1.0), at(b, 0.8), at(a, 0.8)], fill=plate)
            if i % 3 == 0:
                d.line([at(a, 1.0), at(a, 0.8)], fill=dark)
        else:
            d.line([at(a, 0.8), at(b, 1.0)] if i % 2 else [at(a, 1.0), at(b, 0.8)], fill=dark)
        for k in (0.8, 0.9, 1.0) if i >= 17 else (0.8, 1.0):
            d.line([at(a, k), at(b, k)], fill=lite if k == 1.0 and i < 24 else dark, width=1 if k == 0.9 else 2)
    for i in range(1, 8):  # Bare ribs further in, and the scaffold that still holds them up.
        a = math.pi * i / 26
        x, y = at(a, 0.8)
        d.line([(x, y), (x, base)], fill=dark)
        if i % 2:
            d.line([(x, (y + base) / 2), (at(math.pi * (i + 1) / 26, 0.8)[0], (y + base) / 2 + 6)], fill=dark)
    x = int(cx + half + 26)  # A crane that was left with its hook down.
    d.line([(x, base), (x, base - tall - 34)], fill=dark, width=3)
    d.line([(x - 74, base - tall - 20), (x + 24, base - tall - 24)], fill=dark, width=2)
    d.line([(x, base - tall - 36), (x - 60, base - tall - 20)], fill=dark)
    d.line([(x, base - tall - 36), (x + 22, base - tall - 24)], fill=dark)
    d.rectangle([x + 16, base - tall - 23, x + 24, base - tall - 15], fill=dark)
    d.line([(x - 58, base - tall - 20), (x - 58, base - tall + 14)], fill=dark)
    d.rectangle([x - 60, base - tall + 14, x - 57, base - tall + 18], fill=dark)


def far():
    img = layer()
    d = ImageDraw.Draw(img)
    ridge(d, 262, 70, "#6d8a80", 21)
    img = rim_light(img, "#c8b487", 0.5)
    d = ImageDraw.Draw(img)
    c, dark, lite = "#4d6d6e", "#426062", "#5d7d79"
    ox = 760  # The plant sits left of the sun when the heron fight starts.

    def tower(x, top, waist):
        for y in range(top, 290):
            t = (y - top) / (290 - top)
            half = waist * math.sqrt(1 + ((t - 0.28) / 0.55) ** 2)
            for px in range(int(x - half), int(x + half) + 1):
                k = (px - x) / half
                col = lite if k > 0.62 else (c if k > -0.25 else dark)
                if y < top + 2:
                    col = dark
                img.putpixel((px % 1280, y), rgb(col) + (255,))
    tower(ox, 142, 23)
    tower(ox + 72, 158, 19)
    for x, top, w in ((ox + 128, 74, 7), (ox + 150, 98, 6), (ox - 62, 116, 6)):
        d.rectangle([x, top, x + w, 290], fill=rgb(c) + (255,))
        d.rectangle([x, top, x + 1, 290], fill=rgb(dark) + (255,))
        d.rectangle([x + w - 1, top, x + w, 290], fill=rgb(lite) + (255,))
        for i, yy in enumerate(range(top, top + 32, 5)):
            if i % 2 == 0:
                d.rectangle([x, yy, x + w, yy + 4], fill=rgb("#8a5f55") + (255,))
        d.rectangle([x - 1, top - 1, x + w + 1, top], fill=rgb(dark) + (255,))
    lid(d, ox + 322, 290, 82, 108, (c, dark, lite))
    r = random.Random(4)
    lamps = layer()  # The windows are a picture of their own, because one day they go out.
    order = random.Random(12)
    x = ox - 120
    while x < ox + 230:
        w, h = r.randint(16, 40), r.randint(26, 66)
        d.rectangle([x, 286 - h, x + w, 300], fill=rgb(r.choice([c, dark, c])) + (255,))
        if r.random() < 0.5:
            d.rectangle([x + 4, 286 - h - 6, x + 9, 286 - h], fill=rgb(dark) + (255,))
        for wy in range(290 - h, 276, 7):
            for wx in range(x + 3, x + w - 2, 5):
                if r.random() < 0.13:
                    ImageDraw.Draw(lamps).rectangle([wx, wy, wx + 1, wy + 1], fill=rgb("#ffd98a") + (order.randint(130, 254),))
        x += w + r.randint(-6, 8)
    for y in (232, 250):  # Pipe bridges between the buildings.
        d.line([(ox - 110, y), (ox + 220, y)], fill=rgb(dark) + (255,), width=2)
    img = haze(img, 190, 300, "#d9ae78", 0.86)
    save(img, "bg_far")
    save(lamps, "bg_lamps")


def branch(d, x, y, ang, ln, w, color, r, depth):
    if depth == 0 or ln < 3:
        return
    x2, y2 = x + math.cos(ang) * ln, y + math.sin(ang) * ln
    d.line([(x, y), (x2, y2)], fill=rgb(color) + (255,), width=max(1, round(w)))
    for _ in range(r.choice([1, 2, 2, 3])):
        branch(d, x2, y2, ang + r.uniform(-0.75, 0.75), ln * r.uniform(0.58, 0.85), w * 0.62,
               color, r, depth - 1)


def mid():
    img = layer()
    d = ImageDraw.Draw(img)
    r = random.Random(11)
    c = "#2f5358"
    ridge(d, 292, 34, c, 8)
    F = rgb(c) + (255,)
    # Pylons with sagging wires, for the power that still runs.
    pylons = [(110, 128), (430, 140), (750, 126), (1070, 138)]
    for x, top in pylons:
        d.line([(x - 15, 300), (x - 3, top)], fill=F, width=2)
        d.line([(x + 15, 300), (x + 3, top)], fill=F, width=2)
        for i in range(9):
            t0, t1 = i / 9, (i + 1) / 9
            y0, y1 = 300 + (top - 300) * t0, 300 + (top - 300) * t1
            h0, h1 = 15 - 12 * t0, 15 - 12 * t1
            d.line([(x - h0, y0), (x + h1, y1)], fill=F)
            d.line([(x + h0, y0), (x - h1, y1)], fill=F)
        for k, arm in ((8, 21), (24, 27), (40, 21)):
            d.line([(x - arm, top + k), (x + arm, top + k)], fill=F, width=2)
            d.line([(x - arm, top + k), (x, top + k - 6)], fill=F)
            d.line([(x + arm, top + k), (x, top + k - 6)], fill=F)
    for i, (x, top) in enumerate(pylons):
        x2, t2 = pylons[(i + 1) % 4]
        x2 += 1280 if x2 < x else 0
        for k, arm in ((8, 21), (24, 27), (40, 21)):
            for px in range(x + arm, x2 - arm):
                t = (px - x - arm) / (x2 - x - 2 * arm)
                y = (top + k) * (1 - t) + (t2 + k) * t + 4 * 24 * t * (1 - t)
                if px % 7:
                    img.putpixel((px % 1280, int(y)), F)
    # Drowned houses and a water tower.
    for x, w, h, lean in ((236, 62, 42, 5), (322, 44, 30, -4), (872, 70, 48, -6), (960, 40, 34, 3)):
        d.polygon([(x, 302), (x + lean, 292 - h), (x + w + lean, 292 - h + lean), (x + w, 302)], fill=F)
        d.polygon([(x - 6 + lean, 293 - h), (x + w / 2 + lean, 272 - h),
                   (x + w + 6 + lean, 293 - h + lean)], fill=F)
        for wx in range(x + 10, x + w - 8, 17):
            d.rectangle([wx + lean, 304 - h, wx + 6 + lean, 312 - h], fill=rgb("#1f3d45") + (255,))
    x = 560
    d.ellipse([x - 19, 168, x + 19, 192], fill=F)
    d.rectangle([x - 19, 180, x + 19, 206], fill=F)
    d.polygon([(x - 21, 180), (x, 162), (x + 21, 180)], fill=F)
    for k in (-16, -5, 5, 16):
        d.line([(x + k * 0.8, 206), (x + k * 1.25, 300)], fill=F, width=2)
    d.line([(x - 17, 240), (x + 17, 240)], fill=F)
    for x in (30, 505, 660, 1190):
        branch(d, x, 298, -math.pi / 2 + r.uniform(-0.1, 0.1), r.randint(26, 36), 6, c, r, 7)
    img = rim_light(img, "#a99f78", 0.55)
    img = haze(img, 215, 312, "#b79a74", 0.66)
    save(img, "bg_mid")


def reed(d, x, base, h, lean, color, r, cattail):
    pts = [(x + lean * (i / 8) ** 2, base - h * i / 8) for i in range(9)]
    d.line(pts, fill=rgb(color) + (255,), width=1)
    tx, ty = pts[-1]
    if cattail:
        d.rectangle([tx - 1, ty, tx + 1, ty + 9], fill=rgb(color) + (255,))
        d.line([(tx, ty), (tx, ty - 5)], fill=rgb(color) + (255,))
    elif r.random() < 0.5:
        j = r.randint(3, 6)
        d.line([pts[j], (pts[j][0] + r.choice([-1, 1]) * r.randint(6, 13), pts[j][1] + r.randint(-3, 9))],
               fill=rgb(color) + (255,))


def near():
    img = layer()
    d = ImageDraw.Draw(img)
    r = random.Random(23)
    c = "#1b3b44"
    ridge(d, 306, 22, c, 31)
    for x, s in ((70, 40), (600, 46), (980, 36)):
        branch(d, x, 306, -math.pi / 2 + r.uniform(-0.16, 0.16), s, 11, c, r, 8)
    F = rgb(c) + (255,)
    for x in range(730, 900, 22):  # A broken fence.
        lean = r.randint(-4, 4)
        d.line([(x, 306), (x + lean, 272)], fill=F, width=3)
    d.line([(728, 284), (812, 279)], fill=F, width=2)
    d.line([(834, 281), (900, 290)], fill=F, width=2)
    # A road sign nobody needs any more.
    d.line([(380, 306), (386, 238)], fill=F, width=3)
    d.polygon([(362, 232), (386, 212), (411, 236), (386, 258)], fill=F)
    d.line([(384, 226), (386, 238)], fill=rgb("#4d7272") + (255,), width=2)
    d.rectangle([386, 242, 387, 244], fill=rgb("#4d7272") + (255,))
    for _ in range(330):
        x = r.gauss(r.choice([190, 300, 500, 690, 940, 1110, 1230]), 42) % 1280
        reed(d, x, 312, r.randint(22, 72), r.randint(-14, 20), c, r, r.random() < 0.3)
    img = rim_light(img, "#6f8e80", 0.5)
    img = haze(img, 236, 322, "#7f8468", 0.42)
    save(img, "bg_near")


def fore():
    img = layer(1280, 150)
    d = ImageDraw.Draw(img)
    r = random.Random(77)
    for cx in (40, 330, 700, 1010, 1240):
        for _ in range(26):
            x = r.gauss(cx, 36)
            h, lean = r.randint(40, 128), r.randint(-34, 40)
            pts = [(x + lean * (i / 9) ** 2, 150 - h * i / 9) for i in range(10)]
            for i in range(9):
                d.line([pts[i], pts[i + 1]], fill=(8, 21, 28, 255), width=3 if i < 5 else 2)
            if r.random() < 0.3:
                tx, ty = pts[-1]
                d.rounded_rectangle([tx - 3, ty - 2, tx + 3, ty + 15], 3, fill=(8, 21, 28, 255))
    save(img, "bg_fore")


# --------------------------------------------------------------------------- ground
def tiles():
    """Two 64x64 repeating fills (mud, concrete) and matching 64x16 top strips."""
    r = np.random.default_rng(6)
    n = noise(64, 64, 22, 9, 3, 4)
    mud = ramp(n * 1.25 - 0.18, ["#0f232b", "#142c34", "#1b373d", "#254548", "#31524f"], 0.5)
    for _ in range(16):
        x, y, w, h = r.integers(0, 58), r.integers(0, 60), r.integers(3, 8), r.integers(2, 4)
        mud[y:y + h, x:x + w] = rgb("#2b4b4c")
        mud[y:y + 1, x:x + w] = rgb("#4b6a62")
        mud[y + h - 1:y + h, x:x + w] = rgb("#122a32")
    save(Image.fromarray(mud), "fill_mud")

    top = np.zeros((16, 64, 4), np.uint8)
    depth = 5 + (noise(64, 1, 11, 1, 9, 3)[0] * 9).astype(int)
    cols = ["#d0b56a", "#a89a57", "#78824f", "#506a49", "#345346", "#26443f", "#1f3b3c"]
    for x in range(64):
        for y in range(min(16, depth[x])):
            i = min(len(cols) - 1, y + (1 if (x * 7 + y * 3) % 5 == 0 else 0))
            top[y, x] = rgb(cols[i]) + (255,)
    save(Image.fromarray(top), "top_mud")

    n = noise(64, 64, 30, 30, 13, 5)
    con = ramp(n * 0.9 + 0.02, ["#22383f", "#2c454b", "#375257", "#446064", "#526e6f"], 0.45)
    for y0 in (0, 32):
        con[y0] = rgb("#1b3038")
        con[y0 + 1] = np.maximum(con[y0 + 1], np.array(rgb("#4c686a")))
    for y0, x0 in ((0, 20), (32, 50)):
        con[y0:y0 + 32, x0] = rgb("#1b3038")
    x, y = 8, 4
    for _ in range(46):
        con[y % 64, x % 64] = rgb("#162a32")
        x += int(r.integers(-1, 2))
        y += 1
    save(Image.fromarray(con), "fill_concrete")
    top = np.zeros((16, 64, 4), np.uint8)
    for x in range(64):
        for y, c in enumerate(["#d9c08a", "#9aa58c", "#6d8580", "#4f6b6c"]):
            if y < 3 or (x * 5) % 7 < 4:
                top[y, x] = rgb(c) + (255,)
        moss = int(noise(64, 1, 9, 1, 4, 2)[0][x] * 13) - 4
        for y in range(max(0, moss)):
            top[y, x] = rgb(["#b3a861", "#76844f", "#50694a", "#3a5a49"][min(3, y // 2)]) + (255,)
    save(Image.fromarray(top), "top_concrete")


def props():
    r = random.Random(5)
    nest = Image.new("RGBA", (54, 17))
    d = ImageDraw.Draw(nest)
    for _ in range(170):
        a = r.uniform(0.05, math.pi - 0.05)
        rad = r.uniform(0.72, 1.0)
        x, y = 27 + math.cos(a) * 24 * rad, 2 + math.sin(a) * 13 * rad
        l, t = r.uniform(5, 12), r.uniform(-0.5, 0.5) + (math.pi / 2 - a) * -0.9
        c = r.choice(["#5b4130", "#7b5a3b", "#9d7848", "#c79c5b", "#3e2e28", "#e6c27a"])
        d.line([(x - math.cos(t) * l / 2, y - math.sin(t) * l / 2),
                (x + math.cos(t) * l / 2, y + math.sin(t) * l / 2)], fill=rgb(c) + (255,))
    for x, y in ((16, 6), (36, 7)):  # Bits of your own eggshell.
        d.polygon([(x - 4, y), (x - 2, y - 4), (x, y - 1), (x + 2, y - 5), (x + 4, y),
                   (x + 2, y + 3), (x - 2, y + 3)], fill=rgb("#efe6cf") + (255,))
        d.line([(x - 2, y + 3), (x + 2, y + 3)], fill=rgb("#b9b39c") + (255,))
    save(nest, "nest")
    grid([
        "......kk......",
        "......kk......",
        ".....kccc.....",
        "....kccccc....",
        "...krrrrrrc...",
        "..krrrrrrrrc..",
        ".krrrrrrrrrrc.",
        "krrrrrrrrrrrrc",
        ".yyyyyyyyyyyy.",
        "....wwwwww....",
        ".....wwww.....",
    ], {"k": "#26303a", "c": "#8fa0a0", "r": "#8c4a3c", "y": "#ffb84f", "w": "#fff0c0"}, "lamp")
    grid([
        ".wwwwwwww.",
        "wwwwwwwwwk",
        "wkkkkwkwwk",
        "wwwwwwwwwk",
        "wkkwkkkwwk",
        "wwwwwwwwwk",
        "wkkkwkkwsk",
        "wwwwwwwssk",
        ".kkkkkkkk.",
    ], {"w": "#efe7cd", "k": "#8b8571", "s": "#cfc6a8"}, "note")
    grid([
        "kkkkkkkkkkkkkkkkkkkkkkkkkkkkkk",
        "kccccccccccccccccccccccccccccd",
        "kcddcddcddcddcddcddcddcddcddcd",
        "kcddcddcddcddcddcddcddcddcddcd",
        "kdddddddddddddddddddddddddddddd",
    ], {"k": "#c7a878", "c": "#6d8580", "d": "#1a2f36"}, "vent")
    # Soft round light, dithered in rings so it still reads as pixel art.
    n = 128
    ys, xs = np.mgrid[0:n, 0:n] - (n - 1) / 2
    v = np.clip(1 - np.hypot(xs, ys) / (n / 2), 0, 1) ** 1.8
    q = np.floor(v * 14 + bayer(n, n) * 0.8) / 14
    a = np.zeros((n, n, 4), np.uint8)
    a[..., :3] = 255
    a[..., 3] = np.clip(q * 255, 0, 255)
    save(Image.fromarray(a), "glow")
    # Repeating smoke for the fog shader.
    f = noise(256, 256, 64, 64, 2, 5)
    f = (f + f[::-1]) / 2
    save(Image.fromarray((np.clip((f - 0.2) * 1.6, 0, 1) * 255).astype(np.uint8)), "noise")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for step in (icon, heron, sky, far, mid, near, fore, tiles, props):
        step()
    print("Wrote", len(os.listdir(OUT)), "files to", os.path.normpath(OUT))

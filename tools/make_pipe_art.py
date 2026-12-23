"""Makes the pixel art for The Long Throat, the waste pipe under the world.

Run from the project folder:  python3 tools/make_pipe_art.py
Needs Pillow and numpy. The room is dark and lit while the game runs, so everything here is
painted brighter than it will look.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

from make_art import OUT, bayer, noise, rgb, save

BRICK = ["#10181c", "#1a272b", "#273a3c", "#38504e", "#4d6660", "#6b8174", "#93a08a"]
STONE = ["#121b20", "#1e2c31", "#2e4145", "#435a5b", "#5c7470", "#7c9184", "#a9b59b"]
METAL = ["#0e1519", "#1b282e", "#2c3f46", "#435b61", "#5f7b7e", "#86a09b", "#bccabb"]
RUST = ["#150f10", "#2a1a18", "#472a22", "#6b3d2c", "#8f5637", "#b87a4a", "#dcab72"]
MOSS = ["#0d1814", "#16281f", "#22402c", "#35593a", "#507548", "#78955a", "#aab876"]
PALETTES = np.array([[rgb(c) for c in p] for p in (BRICK, STONE, METAL, RUST, MOSS)], dtype=np.uint8)
B, S, M, R, G = range(5)


def light(height, material, shade=0.0, strength=0.16, dither=0.55, alpha=None):
    """Lights a height map from above and a little from the left, then paints it by material."""
    h, w = height.shape
    up = height - np.roll(height, 1, 0)
    left = height - np.roll(height, 1, 1)
    up[0] = 0
    v = 0.42 + up * strength + left * strength * 0.45 + shade
    v = np.clip(v, 0, 1) * 6
    i = np.clip(np.floor(v + (bayer(h, w) - 0.5) * dither + 0.5), 0, 6).astype(int)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = PALETTES[material, i]
    out[..., 3] = 255 if alpha is None else alpha * 255
    return out


def bricks(w, h, bw, bh, seed):
    """Height and random tone of a running-bond brick wall that repeats sideways."""
    r = np.random.default_rng(seed)
    ys, xs = np.mgrid[0:h, 0:w]
    row = ys // bh
    shifted = xs + (row % 2) * (bw // 2)
    col = (shifted // bw) % (w // bw)
    edge = (ys % bh == bh - 1) | (shifted % bw == bw - 1)
    tone = r.random((h // bh + 1, w // bw))[row, col]
    missing = r.random((h // bh + 1, w // bw))[row, col] < 0.035
    height = np.where(edge, 0.0, 1.0) - missing * 1.6
    return height, (tone - 0.5) * 0.16 - missing * 0.2


def tube(d, width):
    """Profile of a round pipe: d is the distance from its middle."""
    return np.sqrt(np.clip(1 - (d / (width / 2)) ** 2, 0, 1)) * width * 0.42


def wall():
    """The back of the pipe, 1280x640. Its side mouths are holes you can see deeper through."""
    w, h = 1280, 640
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    height, tone = bricks(w, h, 20, 8, 5)
    mat = np.full((h, w), B)
    n = noise(w, h, 90, 70, 8, 5)
    # Round overall: lit across the upper middle, falling into darkness at the top and bottom.
    curve = 0.17 - np.abs((ys - 280) / 330) ** 1.7 * 0.42
    shade = tone + curve + (n - 0.5) * 0.35
    # Old concrete skin that has come off in patches.
    skin = noise(w, h, 210, 120, 17, 4) > 0.56
    lip = skin & ~np.roll(skin, 1, 0)
    height = np.where(skin, 1.6 + n * 1.5, height)
    mat[skin] = S
    shade = np.where(skin, curve + (n - 0.5) * 0.3 + 0.03, shade)
    shade[lip] += 0.22
    alpha = np.ones((h, w))

    # Cast rings that hold the pipe together.
    for cx in (80, 400, 720, 1040):
        d = np.abs((xs - cx + w / 2) % w - w / 2)
        ring = d < 19
        height = np.where(ring, 5 + np.where(d > 14, -2.2, 0), height)
        mat[ring] = S
        shade = np.where(ring, curve + (n - 0.5) * 0.22 + 0.05 - (d > 14) * 0.08, shade)
        dark = (d >= 19) & (d < 27)
        shade[dark] -= 0.16 * (1 - (d[dark] - 19) / 8)
        for by in range(30, h, 46):  # Bolts.
            for bx in (-10, 10):
                bolt = np.hypot((xs - cx - bx + w / 2) % w - w / 2, ys - by) < 3.2
                height[bolt] = 8.5
                mat[bolt] = R

    # Side mouths.
    r = random.Random(3)
    for cx, cy, rad in ((240, 300, 62), (880, 270, 44), (1190, 330, 34), (565, 380, 28)):
        d = np.hypot((xs - cx + w / 2) % w - w / 2, ys - cy)
        rim = (d < rad + 12) & (d >= rad)
        height = np.where(rim, tube(d - rad - 6, 13) + 3, height)
        mat[rim] = S if rad > 40 else M
        shade = np.where(rim, curve + 0.1 + (n - 0.5) * 0.3, shade)
        inside = d < rad
        alpha[inside] = 0
        throat = inside & (d > rad - 9)  # The lit lip inside the opening.
        alpha[throat] = 1
        height[throat] = 0
        mat[throat] = S
        shade[throat] = -0.32 + 0.3 * np.clip((ys[throat] - cy) / rad, -0.2, 1)
        for _ in range(int(rad / 5)):  # Everything that ran out of them for years.
            x0 = int(cx + r.uniform(-rad * 0.7, rad * 0.7))
            y0 = int(cy + math.sqrt(max(0, rad ** 2 - (x0 - cx) ** 2)) + 6)
            y1 = min(h - 1, y0 + r.randint(30, 210))
            wide = r.randint(1, 4)
            for y in range(y0, y1):
                k = 1 - (y - y0) / (y1 - y0)
                x = (x0 + int(math.sin(y * 0.05 + x0) * 1.5)) % w
                shade[y, x:x + wide] -= 0.2 * k
                if k > 0.35:
                    mat[y, x:x + wide] = R if rad < 40 else G

    # Pipes bolted along the wall.
    for y0, wide, kind in ((150, 15, M), (171, 7, R), (452, 21, R), (478, 8, M)):
        d = ys - y0
        body = np.abs(d) < wide / 2
        joint = (np.abs((xs + y0 * 3) % 160 - 80) < 5) & (np.abs(d) < wide / 2 + 3)
        height = np.where(body, tube(d, wide) + 4, height)
        height = np.where(joint, tube(d, wide + 6) + 6, height)
        mat[body | joint] = kind
        shade = np.where(body | joint, 0.05 + (n - 0.5) * 0.3 + curve * 0.6, shade)
        under = (d >= wide / 2) & (d < wide / 2 + 6) & ~joint & (alpha > 0)
        shade[under] -= 0.17
        alpha[body | joint] = 1

    # Long stains, moss that likes ledges, and cracks.
    for _ in range(150):
        x0, y0 = r.randrange(w), r.randrange(0, h - 40)
        ln, wide = r.randint(18, 150), r.choice([1, 1, 2, 3])
        for y in range(y0, min(h, y0 + ln)):
            shade[y, x0:x0 + wide] -= 0.11 * (1 - (y - y0) / ln)
    fuzz = noise(w, h, 26, 20, 29, 4)
    damp = (fuzz + (noise(w, h, 300, 200, 31, 3) - 0.5) * 0.9 + (ys / h - 0.5) * 0.25) > 0.69
    mat[damp & (alpha > 0)] = G
    height = height + damp * 0.6
    for _ in range(26):
        x, y = r.uniform(0, w), r.uniform(20, h - 90)
        for _ in range(r.randint(20, 90)):
            ix, iy = int(x) % w, int(y)
            if 0 <= iy < h:
                shade[iy, ix] -= 0.3
                shade[iy, (ix + 1) % w] += 0.08
            x += r.uniform(-1.2, 1.2)
            y += r.uniform(0.2, 1.1)
    img = Image.fromarray(light(height, mat, shade, alpha=alpha))
    stencil(img, 470, 232, "OUTFALL 1", 0.2)
    stencil(img, 960, 420, "HARROW", 0.25)
    d = ImageDraw.Draw(img)
    for x in range(474, 560, 1):  # An arrow towards the sea.
        if img.getpixel((x, 262))[3] and (x * 7) % 11 < 8:
            d.line([(x, 261), (x, 264)], fill=rgb("#8f9c86") + (255,))
    d.polygon([(560, 255), (572, 262), (560, 270)], fill=rgb("#8f9c86") + (255,))
    save(img, "pipe_wall")


FONT = {
    "A": "0110 1001 1001 1111 1001 1001", "F": "1111 1000 1110 1000 1000 1000", "H": "1001 1001 1111 1001 1001 1001",
    "L": "1000 1000 1000 1000 1000 1111", "O": "0110 1001 1001 1001 1001 0110", "R": "1110 1001 1001 1110 1010 1001",
    "T": "1111 0110 0110 0110 0110 0110", "U": "1001 1001 1001 1001 1001 0110", "W": "1001 1001 1001 1011 1111 0110",
    "1": "0010 0110 0010 0010 0010 0111", " ": "0000 0000 0000 0000 0000 0000",
}


def stencil(img, x, y, text, wear):
    """Painted letters, half worn away."""
    r = random.Random(x)
    for ch in text:
        for j, row in enumerate(FONT[ch].split()):
            for i, on in enumerate(row):
                if on == "1":
                    for k in range(9):
                        px, py = x + i * 3 + k % 3, y + j * 3 + k // 3
                        if r.random() > wear * 0.6 and img.getpixel((px, py))[3]:
                            img.putpixel((px, py), rgb("#8f9c86") + (255,))
        x += 15 if ch != " " else 9


def deep():
    """What shows through the side mouths: a second tunnel, arch behind arch, 1280x480."""
    w, h = 1280, 480
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    n = noise(w, h, 80, 60, 41, 4)
    v = 0.12 + (n - 0.5) * 0.16 + np.exp(-((ys - 250) / 120) ** 2) * 0.13
    for depth, (gap, half, tone) in enumerate(((160, 58, 0.30), (128, 42, 0.21), (80, 25, 0.13))):
        cx = (xs + depth * 37) % gap - gap / 2
        opening = (np.abs(cx) < half * np.sqrt(np.clip(1 - np.clip((250 - ys) / (half * 1.7), 0, 1) ** 2, 0, 1))) & (ys < 330 - depth * 14)
        edge = opening ^ np.roll(opening, 2, 1)
        v = np.where(opening, v * 0.72, v + tone * 0.35)
        v = np.where(edge, v + 0.1, v)
    v[(ys > 318) & (ys < 321)] += 0.18
    img = np.zeros((h, w, 4), np.uint8)
    pal = np.array([rgb(c) for c in ["#0a1114", "#111d21", "#1a2c30", "#263e40", "#365352", "#4d6d67"]], np.uint8)
    i = np.clip(np.floor(np.clip(v, 0, 1) * 7 + bayer(h, w) * 0.9), 0, 5).astype(int)
    img[..., :3] = pal[i]
    img[..., 3] = 255
    save(Image.fromarray(img), "pipe_deep")


def tiles():
    """Stone blocks for the ground, a wet mossy top edge, and what hangs under a ceiling."""
    w = h = 64
    ys, xs = np.mgrid[0:h, 0:w]
    height, tone = bricks(w, h, 32, 16, 9)
    n = noise(w, h, 16, 14, 2, 4)
    mat = np.where(noise(w, h, 20, 16, 12, 3) > 0.62, G, S)
    save(Image.fromarray(light(height * 1.6 + n * 1.2, mat, tone * 0.8 + (n - 0.5) * 0.4 - 0.1)), "fill_pipe")

    top = np.zeros((16, 128, 4), np.uint8)
    lump = noise(128, 1, 13, 1, 9, 3)[0]
    for x in range(128):
        moss = int(lump[x] * 14) - 3
        for y in range(16):
            if y < 4:
                top[y, x] = rgb(["#c3d0b4", "#8ba294", "#5c7470", "#3f5556"][y]) + (255,)
            elif y == 4:
                top[y, x] = rgb("#182328") + (255,)
            if y < moss:
                top[y, x] = rgb(["#c9cf8c", "#91a961", "#5d8250", "#3a5f41", "#294733", "#1d3528"][min(5, y // 2 + (x * 5 + y * 3) % 3 // 2)]) + (255,)
    save(Image.fromarray(top), "top_pipe")

    r = random.Random(12)
    under = Image.new("RGBA", (128, 26))
    d = ImageDraw.Draw(under)
    for x in range(128):
        d.point([(x, 0)], fill=rgb("#5c7470") + (255,))
        d.point([(x, 1)], fill=rgb("#2a3b3f") + (255,))
        d.point([(x, 2)], fill=rgb("#131d21") + (255,))
    for _ in range(26):  # Slime, roots and mineral teeth.
        x, ln = r.randrange(128), r.randint(3, 22)
        c = r.choice(["#35593a", "#22402c", "#507548", "#5c7470", "#273a3c"])
        for y in range(ln):
            d.point([((x + int(math.sin(y * 0.4 + x) * 0.8)) % 128, 2 + y)], fill=rgb(c) + (255,))
        if ln < 12:
            d.line([(x + 1, 2), (x + 1, 2 + ln // 2)], fill=rgb("#16281f") + (255,))
    save(under, "under_pipe")

    # A rusty walkway to stand on.
    iron = Image.new("RGBA", (32, 14))
    d = ImageDraw.Draw(iron)
    d.rectangle([0, 0, 31, 1], fill=rgb("#dcab72") + (255,))
    d.rectangle([0, 1, 31, 3], fill=rgb("#8f5637") + (255,))
    d.rectangle([0, 4, 31, 4], fill=rgb("#2a1a18") + (255,))
    for x in range(0, 32, 4):
        d.line([(x, 2), (x + 1, 2)], fill=rgb("#2a1a18") + (255,))
    for x in range(-14, 32, 16):  # Trusses.
        d.line([(x, 4), (x + 8, 12)], fill=rgb("#6b3d2c") + (255,))
        d.line([(x + 8, 12), (x + 16, 4)], fill=rgb("#6b3d2c") + (255,))
    d.line([(0, 12), (31, 12)], fill=rgb("#472a22") + (255,))
    save(iron, "walk_iron")


def prop(name, w, h, paint):
    """Runs a function that fills height, material, shade and alpha for one object."""
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    f = {"h": np.zeros((h, w)), "m": np.full((h, w), M), "s": np.zeros((h, w)), "a": np.zeros((h, w))}
    paint(f, xs, ys, noise(w * 2, h, 18, 14, len(name) * 7 + w, 4)[:, :w])
    save(Image.fromarray(light(f["h"], f["m"], f["s"], alpha=f["a"])), name)


def put(f, where, height, material, shade=0.0):
    f["h"] = np.where(where, height, f["h"])
    f["m"] = np.where(where, material, f["m"])
    f["s"] = np.where(where, shade, f["s"])
    f["a"] = np.where(where, 1.0, f["a"])


def props():
    def mouth(f, xs, ys, n):  # A side pipe that sticks out of the wall and pours.
        d = np.hypot(xs - 32, ys - 32)
        put(f, d < 31, tube(d - 25, 13) + 4, R, (n - 0.5) * 0.4 + 0.08)
        put(f, d < 19, 0, S, -0.42 + np.clip((ys - 32) / 60, 0, 1) * 0.5)
        for k in range(8):
            a = k * math.pi / 4 + 0.2
            put(f, np.hypot(xs - 32 - math.cos(a) * 25, ys - 32 - math.sin(a) * 25) < 2.4, 9, M, 0.1)
        drool = (np.abs(xs - 32) < 11) & (ys > 48) & (ys < 62)
        put(f, drool, 2 + np.sin(xs * 1.3) * 1.2, G, 0.05)
    prop("pipe_mouth", 64, 64, mouth)

    def bars(f, xs, ys, n):  # Heavy bars, 96 wide and 200 high. Repeats sideways.
        for x in range(8, 96, 16):
            put(f, np.abs(xs - x) < 4, tube(xs - x, 8) + 2, R, (n - 0.5) * 0.4)
        for y in (18, 100, 182):
            put(f, np.abs(ys - y) < 5, 6 + tube(ys - y, 10) * 0.5, M, (n - 0.5) * 0.3)
            for x in range(8, 96, 16):
                put(f, np.hypot(xs - x, ys - y) < 3, 10, R, 0.12)
    prop("pipe_bars", 96, 200, bars)

    def valve(f, xs, ys, n):
        d = np.hypot(xs - 20, ys - 20)
        a = np.arctan2(ys - 20, xs - 20)
        put(f, (d < 17) & (np.abs(np.sin(a * 2.5)) < 0.2), 3, R, 0)
        put(f, np.abs(d - 16) < 2.6, 5 + tube(d - 16, 6), R, (n - 0.5) * 0.3 + 0.06)
        put(f, d < 5, 7 - d * 0.5, M, 0.1)
    prop("pipe_valve", 40, 40, valve)

    def cage(f, xs, ys, n):  # A work light in a wire cage.
        put(f, (ys < 5) & (np.abs(xs - 8) < 7), 4, M, 0)
        put(f, (ys >= 5) & (np.hypot(xs - 8, (ys - 10) * 0.8) < 5.5), 5, S, 0.5)
        for x in (3, 8, 13):
            put(f, (np.abs(xs - x) < 0.6) & (ys >= 4) & (ys < 17), 7, M, -0.1)
        put(f, (np.abs(ys - 11) < 0.6) & (np.abs(xs - 8) < 6), 7, M, -0.1)
    prop("pipe_cage", 16, 18, cage)

    def shaft(f, xs, ys, n):  # The mouth of a grate in the ceiling, 120 wide.
        rim = (ys > 2) & (ys < 16)
        put(f, rim, 4 + tube(ys - 9, 14), S, (n - 0.5) * 0.3 + 0.05)
        put(f, rim & (np.abs((xs % 20) - 10) < 2) & (np.abs(ys - 9) < 2), 11, R, 0.1)
    prop("pipe_collar", 120, 18, shaft)

    def drum(f, xs, ys, n):  # A leaking waste drum, half sunk.
        put(f, (ys > 1) & (np.abs(xs - 13) < 11), tube(xs - 13, 23), M, (n - 0.5) * 0.35)
        for y in (3, 13, 23, 33):
            put(f, (np.abs(ys - y) < 1.5) & (np.abs(xs - 13) < 12), tube(xs - 13, 25) + 2, M, 0.08)
        hole = np.hypot(xs - 9, (ys - 26) * 1.3) < 4
        put(f, hole, 0, S, -0.4)
        put(f, (ys > 27) & (np.abs(xs - 9) < 2 + np.sin(ys) * 0.7), 11, G, 0.35)
        band = (ys > 5) & (ys < 11) & (np.abs(xs - 13) < 10)
        put(f, band, tube(xs - 13, 23) + 1, R, 0.2 * (((xs + ys) // 4) % 2) - 0.05)
    prop("pipe_drum", 26, 36, drum)


def fore():
    """Shapes close to the camera: pipes and cables above, rubble below. Nearly black."""
    r = random.Random(8)
    ink, edge = (5, 9, 12, 255), (17, 29, 33, 255)
    top = Image.new("RGBA", (1280, 170))
    d = ImageDraw.Draw(top)
    for x, w in ((150, 34), (700, 26), (1090, 42)):
        end = r.randint(84, 128)  # Broken off, with torn metal at the end.
        teeth = [(x + w * k / 7, end + (r.randint(4, 26) if k % 2 else -r.randint(0, 6))) for k in range(8)]
        d.polygon([(x, 0)] + teeth + [(x + w, 0)], fill=ink)
        d.line([(x, 0), teeth[0]], fill=edge)
        for y in (30,):
            d.rectangle([x - 5, y, x + w + 5, y + 12], fill=ink)
            d.line([(x - 5, y), (x + w + 5, y)], fill=edge)
    for _ in range(17):
        x0, x1 = r.randrange(-60, 1240), 0
        x1 = x0 + r.randint(90, 260)
        sag = r.randint(24, 104)
        pts = [(x0 + (x1 - x0) * t / 24, 4 * sag * (t / 24) * (1 - t / 24) + r.randint(-10, 2) * 0) for t in range(25)]
        for off in (-1280, 0, 1280):
            d.line([(x + off, y) for x, y in pts], fill=ink, width=r.choice([2, 3]))
    save(top, "pipe_fore_top")
    low = Image.new("RGBA", (1280, 120))
    d = ImageDraw.Draw(low)
    for cx in (90, 420, 840, 1130):
        for _ in range(7):
            x, w, h = cx + r.randint(-70, 70), r.randint(20, 60), r.randint(14, 62)
            t = r.randint(-9, 9)
            d.polygon([(x, 120), (x + 3, 120 - h), (x + w, 120 - h + t), (x + w + 6, 120)], fill=ink)
            d.line([(x + 3, 120 - h), (x + w, 120 - h + t)], fill=edge)
        for _ in range(3):  # Bent reinforcing bars.
            x = cx + r.randint(-60, 60)
            pts = [(x + math.sin(t * 0.5) * t * 0.9, 120 - t * 5) for t in range(r.randint(10, 19))]
            d.line(pts, fill=ink, width=2)
    save(low, "pipe_fore_low")


if __name__ == "__main__":
    for step in (wall, deep, tiles, props, fore):
        step()
    print("Wrote the pipe art to", os.path.normpath(OUT))

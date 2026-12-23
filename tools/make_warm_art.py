"""Makes the pixel art for the first two rooms: The Warm Place and the reeds.

Run from the project folder:  python3 tools/make_warm_art.py
Names of steps after it draw only those:  python3 tools/make_warm_art.py house tables
Needs Pillow and numpy.

Everything here stands in a golden evening. Shadows are teal, and light falls from above and from the sun on
the right. A few things exist twice: once in the size of the game, and once three times as fine, because the
hatching looks at them from very close.
"""
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

from make_art import bayer, grid, noise, rgb, save

# From dark to light. The last colour is what the sun catches.
PAL = {
    "iron": ["#0c1c24", "#152d36", "#204049", "#33565c", "#567774", "#93a283", "#e2c98c"],
    "wood": ["#17171b", "#2a2627", "#44392f", "#645240", "#887251", "#b49760", "#ecc983"],
    "clay": ["#241519", "#412324", "#643629", "#8a4d36", "#b06a44", "#d3905a", "#f3c688"],
    "leaf": ["#0e221f", "#19362b", "#2a4e36", "#44683d", "#6b8447", "#a19f56", "#dcc675"],
    "fern": ["#0c2125", "#153433", "#244d46", "#3b6852", "#5f845c", "#97a266", "#dcc97c"],
    "tin": ["#13222a", "#223740", "#385055", "#576c6b", "#81907f", "#b6b68e", "#f0dfaa"],
    "rust": ["#1b1518", "#352221", "#563129", "#7e4632", "#a5633e", "#cc9053", "#f2c884"],
    "paper": ["#35352f", "#565244", "#7d765f", "#a49a7a", "#c7bb95", "#e3d8b1", "#faf2d2"],
    "straw": ["#2a1f1b", "#463120", "#6d4e2d", "#99733e", "#c19750", "#e0bc69", "#fae09a"],
    "boat": ["#10232c", "#1b3841", "#2b5056", "#456c6b", "#6d8d7f", "#a7b08d", "#ecd79c"],
    "white": ["#26363a", "#40504f", "#637067", "#8b937d", "#b4b492", "#dad1a6", "#faedc0"],
    "mud": ["#0b1a22", "#11262e", "#193239", "#244246", "#355450", "#5e6e55", "#b79f63"],
    "gold": ["#3a2517", "#63401c", "#925f23", "#c0862c", "#e2ab3d", "#f8cd62", "#fff0a6"],
    "sign": ["#2c2518", "#4d3f20", "#7a632b", "#a78a3b", "#cbad50", "#e8cd70", "#fdeda2"],
    "rose": ["#2b1b20", "#4b2b30", "#734141", "#9b5c50", "#bf7f62", "#dea878", "#f8d79c"],
    "dark": ["#070f14", "#0a161d", "#0e1f27", "#142a32", "#1c363d", "#2b4649", "#4c5f58"],
}
NAMES = list(PAL)
TABLE = np.array([[rgb(c) for c in PAL[n]] for n in NAMES], dtype=np.uint8)
ID = {n: i for i, n in enumerate(NAMES)}


class Sheet:
    """A picture made of heights and materials, like the one in make_city_art.py but in the colours of the swamp."""

    def __init__(self, w, h, seed=1):
        self.w, self.h = w, h
        self.ys, self.xs = np.mgrid[0:h, 0:w].astype(float)
        self.z = np.zeros((h, w))
        self.m = np.zeros((h, w), int)
        self.s = np.zeros((h, w))
        self.a = np.zeros((h, w))
        self.n = noise(max(w, 32), max(h, 8), 20, 15, seed, 4)[:h, :w] - 0.5
        self.r = random.Random(seed)

    def put(self, where, z, mat, shade=0.0, grain=0.3, alpha=1.0):
        self.z = np.where(where, z, self.z)
        self.m = np.where(where, ID[mat], self.m)
        self.s = np.where(where, shade + self.n * grain, self.s)
        self.a = np.where(where, alpha, self.a)

    def box(self, x0, y0, x1, y1, z, mat, shade=0.0, grain=0.3):
        self.put((self.xs >= x0) & (self.xs < x1) & (self.ys >= y0) & (self.ys < y1), z, mat, shade, grain)

    def beam(self, x0, y0, x1, y1, wide, z, mat, shade=0.0, grain=0.3, wide1=None):
        """A bar from one point to another, a little round."""
        dx, dy = x1 - x0, y1 - y0
        ln = max(0.01, math.hypot(dx, dy))
        t = np.clip(((self.xs + 0.5 - x0) * dx + (self.ys + 0.5 - y0) * dy) / (ln * ln), 0, 1)
        d = np.hypot(self.xs + 0.5 - x0 - t * dx, self.ys + 0.5 - y0 - t * dy)
        half = (wide + ((wide1 if wide1 is not None else wide) - wide) * t) / 2
        self.put(d <= half, z + np.sqrt(np.clip(1 - (d / np.maximum(half, 0.1)) ** 2, 0, 1)) * min(2.2, wide * 0.3), mat, shade, grain)

    def oval(self, cx, cy, rx, ry, z, mat, shade=0.0, dome=2.0, grain=0.3, where=True):
        d = np.hypot((self.xs + 0.5 - cx) / rx, (self.ys + 0.5 - cy) / ry)
        self.put((d <= 1) & where, z + np.sqrt(np.clip(1 - d * d, 0, 1)) * dome, mat, shade, grain)

    def poly(self, pts, z, mat, shade=0.0, grain=0.3):
        im = Image.new("L", (self.w * 3, self.h * 3))
        ImageDraw.Draw(im).polygon([(x * 3, y * 3) for x, y in pts], fill=255)
        self.put(np.array(im.resize((self.w, self.h), Image.BOX)) > 127, z, mat, shade, grain)

    def cut(self, where):
        self.a = np.where(where, 0, self.a)

    def dark(self, x0, y0, x1, y1, by):
        self.s[max(0, int(y0)):int(y1), max(0, int(x0)):int(x1)] -= by

    def planks(self, x0, y0, x1, y1, every, z=3, mat="wood", shade=0.0, across=False):
        """Boards with dark gaps, each a little different."""
        self.box(x0, y0, x1, y1, z, mat, shade, 0.5)
        a, b = (x0, x1) if across else (y0, y1)
        k = a
        while k < b:
            tone, e = self.r.uniform(-0.07, 0.07), k + every
            if across:
                self.s[int(y0):int(y1), max(0, int(k)):int(min(e, b))] += tone
                self.box(min(e, b) - 1, y0, min(e, b), y1, z - 1.6, mat, shade - 0.22)
            else:
                self.s[max(0, int(k)):int(min(e, b)), int(x0):int(x1)] += tone
                self.box(x0, min(e, b) - 1, x1, min(e, b), z - 1.6, mat, shade - 0.22)
            k = e

    def moss(self, amount, seed=4, low=0.0, mat="leaf"):
        """Moss that starts on anything facing up."""
        f = noise(max(self.w, 32), max(self.h, 8), 12, 9, seed, 4)[:self.h, :self.w]
        up = np.zeros_like(self.z)
        edge = (self.a > 0) & ((np.roll(self.a, 1, 0) == 0) | (self.z - np.roll(self.z, 1, 0) > 1.5))
        edge[0] = self.a[0] > 0
        for k in range(9):
            up = np.maximum(up, np.roll(edge, k, 0) * (1 - k / 9))
        where = (f + up * 0.34 + (self.ys / self.h - 0.5) * low * 0.2 > 0.9 - amount * 0.3) & (self.a > 0)
        self.m = np.where(where, ID[mat], self.m)
        self.z = self.z + where * 0.8

    def streaks(self, count, dark=0.12, long=60):
        for _ in range(count):
            x, y = self.r.randrange(self.w), self.r.randrange(max(1, self.h - 6))
            ln, wide = self.r.randint(5, max(6, long)), self.r.choice([1, 1, 2, 3])
            for k in range(ln):
                if y + k < self.h:
                    self.s[y + k, x:x + wide] -= dark * (1 - k / ln)

    def image(self, base=0.42, strength=0.17, dither=0.5):
        up = self.z - np.roll(self.z, 1, 0)
        right = self.z - np.roll(self.z, -1, 1)
        up[0] = 0
        # The outer edge catches the light, except from below.
        solid = self.a > 0
        rim = solid & (~np.roll(solid, 1, 0) | ~np.roll(solid, -1, 1))
        plant = (self.m == ID["leaf"]) | (self.m == ID["fern"])  # Too many bright edges hide who stands before them.
        v = np.clip(base + np.clip(up, -3, np.where(plant, 1.7, 3)) * strength + np.clip(right, -3, 3) * strength * 0.5 + self.s + rim * np.where(plant, 0.02, 0.12), 0, 1) * 6
        i = np.clip(np.floor(v + (bayer(self.h, self.w) - 0.5) * dither + 0.5), 0, 6).astype(int)
        out = np.zeros((self.h, self.w, 4), np.uint8)
        out[..., :3] = TABLE[self.m, i]
        out[..., 3] = np.clip(self.a, 0, 1) * 255
        return Image.fromarray(out)


# --------------------------------------------------------------------------- the nest, near and far

def nest():
    """A few handfuls of straw, in two layers, so that whoever sits in it really sits in it."""
    for s, name in ((1, ""), (3, "_3")):
        w, h = 60, 22
        for layer in ("back", "front"):
            img = Image.new("RGBA", (w * s, h * s))
            d = ImageDraw.Draw(img)
            r = random.Random(8 if layer == "back" else 5)
            count = 330 if layer == "back" else 330
            if layer == "back":  # The dark bottom of the bowl.
                d.ellipse([5 * s, 8.6 * s, 55 * s, 17 * s], fill=rgb(PAL["straw"][0]) + (255,))
            pieces = []
            for _ in range(count):
                a = r.uniform(0, math.pi)
                if layer == "back":  # The far wall, seen over the near one.
                    k = r.random() ** 0.9
                    x, y = 30 + math.cos(a) * 24.5 * (1 - k * 0.42), 12.6 - math.sin(a) * 5.4 * (1 - k * 0.6) + k * 3.4
                    tone, t = 0.66 - k * 0.6 + r.uniform(-0.16, 0.14), math.cos(a) * 0.55 * (1 - k) + r.uniform(-0.5, 0.5)
                else:
                    k = r.random() ** 0.8
                    x, y = 30 + math.cos(a) * (27 - k * 8), 12.8 + math.sin(a) * (2.6 + k * 5.0)
                    tone, t = 0.95 - k * 0.8 + r.uniform(-0.18, 0.12), -math.cos(a) * 0.6 + r.uniform(-0.55, 0.55)
                pieces.append((tone, x, y, t, r.uniform(4, 11), r.random()))
            pieces.sort(key=lambda p: p[0] + p[5] * 0.5)
            cols = PAL["straw"]
            for tone, x, y, t, ln, _ in pieces:
                i = max(0, min(6, int(tone * 5.6 + 0.6)))
                ax, ay = x - math.cos(t) * ln / 2, y - math.sin(t) * ln / 2
                bx, by = x + math.cos(t) * ln / 2, y + math.sin(t) * ln / 2
                if s == 1:
                    d.line([(ax, ay), (bx, by)], fill=rgb(cols[i]) + (255,))
                else:  # From close by a straw has a shadow side, and a knot now and then.
                    d.line([(ax * s, ay * s + 2), (bx * s, by * s + 2)], fill=rgb(cols[max(0, i - 2)]) + (255,), width=1)
                    d.line([(ax * s, ay * s), (bx * s, by * s)], fill=rgb(cols[i]) + (255,), width=2)
                    d.line([(ax * s, ay * s), ((ax + bx) / 2 * s, (ay + by) / 2 * s)], fill=rgb(cols[min(6, i + 1)]) + (255,), width=1)
            save(img, "warm_nest_%s%s" % (layer, name))


def lamp():
    """The heat lamp: a tin hood, a red bulb and a wire guard. Three times as fine as lamp.png."""
    s = Sheet(48, 40, 4)
    s.box(21, 0, 27, 7, 5, "iron", 0.02)
    s.box(19, 6, 29, 10, 6, "tin", 0.0)
    hood = (s.ys >= 9) & (s.ys < 25) & (np.abs(s.xs - 23.5) < 5 + 17 * np.clip((s.ys - 9) / 15, 0, 1) ** 0.62)
    s.put(hood, 7 - np.abs(s.xs - 20) * 0.13, "rust", 0.02, 0.5)
    s.put(hood & (s.ys >= 23), 8, "tin", 0.12)
    s.s -= hood * np.clip((s.xs - 30) / 14, 0, 1) * 0.2
    s.s += hood * (np.abs(s.xs - 13 - (24 - s.ys) * 0.5) < 1.6) * 0.3
    s.oval(23.5, 26, 9.5, 9, 6, "gold", 0.42, 2, 0.1, s.ys >= 25)
    s.oval(23.5, 27, 5.5, 6, 6, "gold", 0.62, 1, 0.1, s.ys >= 25)
    for x in (12, 18, 29, 35):  # The guard.
        s.beam(x, 25, 23.5 + (x - 23.5) * 0.35, 37, 1.2, 9, "iron", -0.1)
    s.beam(13, 31, 34, 31, 1.2, 9, "iron", -0.1)
    save(s.image(), "warm_lamp_3")


# --------------------------------------------------------------------------- the greenhouse

BAY, WALL, EAVES, PEAK = 186, 44, 150, 244  ## Width of one gable, and heights above the floor.


def vines(s, x0, y0, x1, y1, amount, seed, mat="leaf", z=5):
    """Leaves in clumps that thin out towards the edge, each a few pixels, lit on top. Dark ones lie behind."""
    f = noise(max(s.w, 32), max(s.h, 32), 34, 26, seed, 4)[:s.h, :s.w]
    r = random.Random(seed)
    leaves = []
    for _ in range(int((x1 - x0) * (y1 - y0) * 0.16)):
        u, v = r.random(), r.random()
        x, y = x0 + (x1 - x0) * u, y0 + (y1 - y0) * v
        ix, iy = min(s.w - 1, max(0, int(x))), min(s.h - 1, max(0, int(y)))
        thin = 0.16 * (1 - min(1, 5 * min(u, 1 - u))) + 0.12 * (1 - min(1, 6 * min(v, 1 - v)))
        if f[iy, ix] - thin > 1.0 - amount:
            leaves.append((r.random(), x, y, f[iy, ix] - thin - 1.0 + amount))
    for k, x, y, deep in sorted(leaves):
        a, ln = r.uniform(-0.6, 2.2), r.uniform(1.8, 4.4)
        shade = -0.3 + 0.52 * k ** 1.4 + min(0.1, deep * 0.6)
        s.beam(x, y, x + math.cos(a) * ln, y + math.sin(a) * ln, 2.6, z + k * 2, mat, shade, 0.1, 0.8)


def house():
    """Four iron gables in a row, seen from the side. Half the glass is gone, and what is left is thirty years dirty."""
    w, h = BAY * 4 + 40, PEAK + 22
    s = Sheet(w, h, 12)
    r = random.Random(20)
    floor = h
    grime = noise(w, h, 60, 40, 31, 5)
    left = 14

    def roof(x):
        """Height of the gable over x."""
        u = ((x - left) % BAY) / BAY
        return EAVES + (PEAK - EAVES) * (1 - np.abs(u * 2 - 1))
    inside = (s.xs >= left) & (s.xs < left + BAY * 4)
    top = floor - roof(s.xs)
    # The panes. alpha says how much you see of the evening behind them.
    col = BAY / 5
    rows = [floor - WALL, floor - 97, floor - EAVES, floor - 196, floor - PEAK - 4]
    for b in range(4):
        for c in range(5):
            for k in range(4):
                x0, x1 = left + BAY * b + col * c, left + BAY * b + col * (c + 1)
                y1, y0 = rows[k], rows[k + 1]
                here = (s.xs >= x0) & (s.xs < x1) & (s.ys >= y0) & (s.ys < y1) & (s.ys >= top) & inside
                if not here.any():
                    continue
                luck = r.random()
                gone = luck < 0.2 or (b == 0 and k >= 2 and c in (2, 3)) or (b == 3 and (c >= 3 or (k >= 2 and c > 0)))
                broken = not gone and luck < 0.44
                near = np.minimum(np.minimum(s.xs - x0, x1 - s.xs), np.minimum(s.ys - y0, y1 - s.ys))
                dirt = np.clip(0.17 + (grime - 0.42) * 1.5 + np.clip(9 - near, 0, 9) * 0.035 + (s.ys - y0) / (y1 - y0) * 0.16, 0.1, 0.86)
                glint = np.abs(((s.xs - x0) + (s.ys - y0) * 0.8) - r.uniform(20, 60)) < r.choice([2, 4, 5])
                steps = np.floor(dirt * 7 + bayer(h, w)) / 7
                if gone:  # A few splinters in the putty.
                    keep = here & (near < 1.5 + 5 * np.clip(noise(w, h, 9, 9, 40 + b * 20 + c * 4 + k, 2) - 0.55, 0, 1) * 4)
                    s.put(keep, 0.4, "tin", 0.16, 0.2, 0.55)
                    continue
                if broken:
                    cx, cy = x0 + col * r.uniform(0.3, 0.7), y0 + (y1 - y0) * r.uniform(0.25, 0.75)
                    a = np.arctan2(s.ys - cy, s.xs - cx)
                    size = r.uniform(9, 17)
                    jag = size + size * 0.7 * np.abs(((a * r.uniform(1.1, 1.8) + 3) % 2) - 1) + 3 * np.sin(a * 5 + c)
                    here = here & (np.hypot(s.xs - cx, s.ys - cy) > jag)
                    s.put(here, 0.5, "fern", -0.12, 0.35)
                    s.a = np.where(here, np.clip(steps, 0.14, 0.86), s.a)
                    edge = here & (np.hypot(s.xs - cx, s.ys - cy) < jag + 1.3)
                    s.put(edge, 1, "tin", 0.3, 0.1, 0.8)
                else:
                    s.put(here, 0.5, "fern", -0.12, 0.35)
                    s.a = np.where(here, np.clip(steps, 0.14, 0.86), s.a)
                s.put(here & glint, 0.7, "tin", 0.32, 0.1, 0.34)
    # Moss that creeps up the glass from the wall.
    creep = inside & (s.ys >= top) & (s.a > 0) & (grime * 40 + noise(w, h, 14, 10, 8, 3) * 26 > (floor - WALL - s.ys) * 0.75 + 34)
    s.put(creep, 1.2, "leaf", -0.1, 0.5, 0.94)
    # Thin bars between the panes, then the frame.
    for b in range(4):
        x0 = left + BAY * b
        for c in range(1, 5):
            x = x0 + col * c
            y = floor - float(roof(np.array(x + 0.01)))
            low = floor - WALL
            if b == 3 and c >= 3:  # These two hang loose.
                s.beam(x, y, x + 7 * (c - 2), y + 46, 2, 2, "iron", 0.0)
                continue
            s.box(x - 1, y, x + 1, low, 2.2, "iron", 0.04, 0.3)
        for k in (1, 2):
            y = rows[k]
            s.box(x0, y - 1, x0 + BAY * (1 if b < 3 else 0.62), y + 1, 2.6, "iron", 0.05, 0.3)
    for b in range(4):
        x0, x1 = left + BAY * b, left + BAY * (b + 1)
        mid, eave, peak = (x0 + x1) / 2, floor - EAVES, floor - PEAK
        bent = 1 if b == 3 else 0
        for q in range(13):  # A curved rib on either side.
            a0, a1 = q / 13 * math.pi / 2, (q + 1) / 13 * math.pi / 2
            for side in (-1, 1):
                if bent and side == 1 and q > 5:
                    continue
                p = [(mid + side * (BAY / 2 - 4) * math.cos(a), eave + 26 - (EAVES * 0 + 88) * math.sin(a)) for a in (a0, a1)]
                s.beam(p[0][0], p[0][1], p[1][0], p[1][1], 3, 4, "iron", 0.05)
        for side in (-1, 1):
            ex, ey = (x1, eave) if side == 1 else (x0, eave)
            if bent and side == 1:  # The last gable gave way under the snow of some winter.
                s.beam(mid, peak, mid + 34, peak + 40, 6, 6, "iron", 0.06)
                s.beam(mid + 34, peak + 40, mid + 47, peak + 74, 5, 6, "iron", 0.0)
                continue
            s.beam(mid, peak, ex, ey, 6, 6, "iron", 0.06)
            for q in range(1, 9):  # Iron lace along the ridge.
                x, y = mid + (ex - mid) * q / 9, peak + (ey - peak) * q / 9
                s.beam(x, y - 2, x, y - 8, 1.6, 5, "iron", 0.04)
                s.oval(x + 0.2, y - 9, 1.9, 1.9, 5, "iron", 0.1)
        if not bent:
            s.beam(x0, eave, x1, eave, 3, 5, "iron", 0.06)
            s.beam(mid, eave, mid, peak, 2.4, 5, "iron", 0.02)
        for side in (-1, 1):  # Rings in the corners.
            if bent and side == 1:
                continue
            cx, cy = mid + side * (BAY / 2 - 19), eave + 13
            d = np.hypot(s.xs + 0.5 - cx, s.ys + 0.5 - cy)
            s.put(np.abs(d - 9) < 1.2, 5, "iron", 0.05)
        s.beam(mid, peak + 2, mid, peak - 14, 3, 6, "iron", 0.05, wide1=1.2)
        s.oval(mid, peak - 8, 3.4, 3.4, 6, "iron", 0.12)
    for b in range(5):
        x = left + BAY * b
        s.box(x - 5, floor - EAVES - 4, x + 5, floor, 6 - 0, "iron", 0.02, 0.4)
        s.box(x - 1, floor - EAVES + 6, x + 1, floor - WALL, 7, "iron", 0.08, 0.3)
        s.box(x - 8, floor - EAVES - 7, x + 8, floor - EAVES - 1, 8, "iron", 0.08)
        s.box(x - 7, floor - 10, x + 7, floor, 8, "iron", 0.0)
    # The low wall it all stands on.
    y0 = floor - WALL
    row = (s.ys - y0) // 8
    brick = inside & (s.ys >= y0 + 5)
    if True:
        joint = ((s.ys - y0) % 8 == 5) | ((s.xs + (row % 2) * 9) % 18 == 17)
        s.put(brick, np.where(joint, 2.0, 3.0), "clay", -0.2, 0.5)
        plaster = brick & (noise(w, h, 44, 26, 17, 4) > 0.42)
        s.put(plaster, 3.6, "white", -0.22, 0.6)
        s.box(left, y0, left + BAY * 4, y0 + 6, 5, "white", -0.08, 0.4)
        s.dark(left, y0 + 6, left + BAY * 4, y0 + 10, 0.14)
        s.s -= brick * np.clip((s.ys - y0 - 10) / 34, 0, 1) * 0.12
    for b in range(1, 4):  # The frame stands in front of it.
        x = left + BAY * b
        s.box(x - 5, y0 - 2, x + 5, floor, 7, "iron", 0.0, 0.4)
        s.box(x - 7, floor - 9, x + 7, floor, 8, "iron", 0.02)
    # A way out, without its door.
    x = left + BAY * 3 + 116
    s.cut((s.xs > x) & (s.xs < x + 64) & (s.ys > y0 - 60) & (s.a > 0) & (s.m != ID["iron"]))
    s.cut((s.xs > x) & (s.xs < x + 64) & (s.ys >= y0 - 3))
    s.box(x - 4, y0 - 62, x, floor, 7, "iron", 0.05), s.box(x + 64, y0 - 62, x + 68, floor, 7, "iron", 0.05)
    s.box(x - 6, y0 - 66, x + 70, y0 - 61, 7, "iron", 0.08)
    s.streaks(130, 0.1, 40)
    s.moss(0.42, 23, 0.4)
    vines(s, left + BAY * 0.62, floor - EAVES - 60, left + BAY * 1.45, floor - 70, 0.52, 51)
    vines(s, left + BAY * 1.9, floor - EAVES - 40, left + BAY * 2.5, floor - 30, 0.5, 52)
    vines(s, left - 4, floor - EAVES - 20, left + 40, floor - 20, 0.55, 53)
    vines(s, left + BAY * 2.7, floor - 120, left + BAY * 3.4, floor - 20, 0.5, 54, "fern")
    save(s.image(0.4, 0.14), "warm_house")


# --------------------------------------------------------------------------- things in the greenhouse

def thing(name, w, h, make, seed=1, moss=0.0, streaks=0, base=0.42):
    s = Sheet(w, h, seed)
    make(s)
    if streaks:
        s.streaks(streaks, 0.09, h // 2)
    if moss:
        s.moss(moss, seed + 9, 0.25)
    save(s.image(base), name)


def pot(s, x, y, w, h, z=5, shade=0.0, soil=True, mat="clay"):
    """A flower pot. x and y are the middle of its foot."""
    top, bottom = w / 2, w * 0.33
    s.poly([(x - top + 1, y - h + 3), (x + top - 1, y - h + 3), (x + bottom, y), (x - bottom, y)], z, mat, shade - 0.02)
    s.s -= ((s.xs < x - w * 0.12) & (np.abs(s.xs - x) < top) & (s.ys > y - h) & (s.ys < y)) * 0.12
    s.box(x - top, y - h, x + top, y - h + 4, z + 1.2, mat, shade + 0.06)
    if soil:
        s.box(x - top + 1, y - h - 1, x + top - 1, y - h, z + 0.4, "mud", -0.05)


def leaf(s, x, y, a, ln, wide, z, mat, shade=0.0):
    """One leaf that hangs a little at its end."""
    for k in range(4):
        x1, y1 = x + math.cos(a) * ln / 4, y + math.sin(a) * ln / 4
        w0, w1 = wide * [0.5, 1.0, 0.95, 0.5][k], wide * [1.0, 0.95, 0.5, 0.1][k]
        s.beam(x, y, x1, y1, w0, z + k * 0.2, mat, shade + (0.07 if math.sin(a) < 0.2 else -0.05), 0.15, w1)
        x, y, a = x1, y1, a + (0.2 if math.cos(a) > 0 else -0.2)


def bush(s, x, y, w, h, count, seed, mat="leaf", long=(7, 13), wide=4.0, z=6):
    """A plant that nobody has cut back for thirty years: arching stems with leaves on both sides."""
    r = random.Random(seed)
    for i in range(count):
        a = -math.pi / 2 + (i / max(1, count - 1) - 0.5) * 2.0 + r.uniform(-0.2, 0.2)
        px, py = x + (i / max(1, count - 1) - 0.5) * w * 0.3, y
        reach = h * r.uniform(0.7, 1.05) / 7
        for k in range(7):
            qx, qy = px + math.cos(a) * reach * (w / h if abs(math.cos(a)) > 0.7 else 1), py + math.sin(a) * reach
            s.beam(px, py, qx, qy, 1.6, z - 1, mat, -0.18)
            if k > 0:
                for side in (-1, 1):
                    leaf(s, qx, qy, a + side * r.uniform(0.5, 1.1), r.uniform(*long) * (1.1 - k * 0.08), wide, z + r.random() * 2, mat, r.uniform(-0.14, 0.1))
            px, py = qx, qy
            a += (0.13 if math.cos(a) > 0 else -0.13) + r.uniform(-0.12, 0.12)
        leaf(s, px, py, a, r.uniform(*long), wide, z + 2, mat, 0.08)


def packet(s, x, y, tone, lean=0):
    """A seed packet on a stick, still telling the empty tray what it will become."""
    s.beam(x, y, x + lean, y - 9, 1.2, 6, "wood", 0.1)
    s.box(x + lean - 4, y - 19, x + lean + 4, y - 8, 7, "paper", 0.02)
    s.oval(x + lean, y - 13, 2.6, 2.6, 7, tone, 0.1, 1)
    s.box(x + lean - 1, y - 18, x + lean + 1, y - 15, 8, "leaf", 0.1)


def bench(s, x0, x1, top, floor, shelf=True):
    """A plant table: planks on an iron frame, with a second row of planks below."""
    for x in (x0 + 7, x1 - 11):
        s.box(x, top + 4, x + 4, floor, 4, "iron", 0.02)
        s.box(x - 2, floor - 3, x + 6, floor, 5, "iron", 0.04)
    if shelf:
        s.planks(x0 + 4, floor - 25, x1 - 4, floor - 20, 38, 3.4, "wood", -0.12, True)
        s.beam(x0 + 9, floor - 22, x1 - 9, top + 6, 2, 2.4, "iron", -0.08)
    s.planks(x0, top, x1, top + 5, 47, 7, "wood", 0.08, True)
    s.box(x0 + 2, top + 5, x1 - 2, top + 8, 4, "iron", -0.08)
    s.dark(x0, top + 8, x1, top + 13, 0.12)


def tables():
    def tidy(s):  # Somebody swept up here before they left.
        bench(s, 2, 158, 40, 114)
        for x, k in ((24, 0), (37, 0), (31, 1), (128, 0), (139, 0)):
            pot(s, x, 92 - k * 9, 14, 12, 4 + k, -0.1, False)
        s.box(66, 74, 108, 92, 4, "tin", -0.12), s.box(66, 74, 108, 77, 5, "tin", 0.05)
        s.box(12, 33, 60, 40, 8, "wood", -0.02), s.box(14, 31, 58, 33, 7, "mud", 0.0)  # A tray for seedlings.
        for x, tone, lean in ((18, "gold", -1), (35, "clay", 1), (52, "white", 0)):
            packet(s, x, 33, tone, lean)
        for x, y, a in ((26, 31, -1.9), (28, 31, -1.2), (43, 31, -1.7), (46, 31, -1.0)):
            leaf(s, x, y, a, 7, 2.4, 9, "leaf", 0.1)
        s.box(114, 36, 134, 40, 8, "paper", -0.06), s.box(116, 33, 135, 36, 9, "rust", 0.02)  # The shift book, and a cup on it.
        s.box(121, 26, 130, 33, 10, "white", 0.06), s.box(130, 28, 132, 31, 9, "white", -0.1)
        pot(s, 148, 40, 13, 13, 8), leaf(s, 148, 27, -1.9, 9, 3, 9, "fern", 0.05), leaf(s, 148, 27, -1.1, 11, 3, 9, "fern", 0.0), leaf(s, 148, 27, -1.5, 13, 3, 9, "fern", 0.1)
    thing("warm_table_a", 160, 114, tidy, 3, 0.22, 20)

    def wild(s):  # Tomatoes that have sown themselves for thirty summers.
        bench(s, 2, 158, 76, 150)
        for x in (22, 80, 134):
            pot(s, x, 76, 26, 22, 8)
        for x, h, k in ((22, 62, 1), (80, 70, 2), (134, 56, 3)):
            s.beam(x, 58, x + 2, 58 - h + 4, 1.6, 5, "wood", 0.0)
            bush(s, x, 56, 44, h * 0.92, 5, 60 + k, "leaf", (7, 12), 4.4)
        r = random.Random(5)
        for _ in range(17):
            x, y = r.gauss(r.choice([24, 80, 132]), 15), r.uniform(14, 72)
            s.oval(x, y, 3.0, 3.0, 11, "gold", r.uniform(-0.1, 0.12), 2.4)
        for x in (8, 40, 58, 102, 116, 150):  # Over the edge.
            for k in range(r.randint(3, 6)):
                leaf(s, x + math.sin(k) * 2, 78 + k * 8, 1.3 + r.uniform(-0.6, 0.6), 9, 4, 9, "leaf", r.uniform(-0.15, 0.05))
        for x in (36, 52, 118):
            pot(s, x, 128, 15, 13, 4, -0.12, False)
        bush(s, 90, 128, 40, 20, 4, 64, "fern", (6, 10), 3.6, 4)
    thing("warm_table_b", 160, 150, wild, 4, 0.4, 20)

    def broken(s):  # One leg gave way. Everything slid to one end and went on growing there.
        for x0, y0, x1, y1 in ((12, 44, 14, 104), (118, 78, 124, 104)):
            s.beam(x0, y0, x1, y1, 4, 4, "iron", 0.02)
        s.poly([(0, 36), (146, 84), (145, 90), (0, 42)], 7, "wood", 0.06)
        s.poly([(0, 42), (145, 90), (144, 93), (0, 46)], 4, "iron", -0.1)
        pot(s, 18, 41, 16, 15, 8, 0.0, False)
        for x, y in ((104, 74), (122, 82)):
            pot(s, x, y, 18, 16, 8)
        s.oval(120, 104, 32, 9, 5, "mud", 0.04, 4)
        bush(s, 112, 66, 60, 50, 7, 71, "fern", (9, 15), 4.6)
        bush(s, 134, 98, 40, 30, 5, 72, "leaf", (7, 11), 4.0)
        s.oval(52, 102, 10, 5, 5, "clay", -0.02, 3)
    thing("warm_table_c", 160, 104, broken, 5, 0.4, 16)


def small_things():
    def crate(s):
        s.planks(1, 2, 45, 36, 9, 4, "wood", 0.0)
        for x in (1, 39):
            s.box(x, 0, x + 6, 36, 6, "wood", 0.06)
        s.box(0, 0, 46, 4, 7, "wood", 0.1)
        s.box(14, 13, 32, 23, 5, "wood", 0.12)
        s.oval(23, 18, 4, 3.4, 6, "fern", 0.0, 1)
    thing("warm_crate", 46, 36, crate, 6, 0.3, 10)

    def sack(s):  # Soil. Something has sprouted out of a tear.
        s.oval(24, 20, 23, 15, 4, "paper", -0.12, 6)
        s.oval(24, 27, 24, 10, 4, "paper", -0.14, 5)
        s.box(12, 13, 34, 24, 9, "leaf", -0.04)
        s.oval(23, 18, 5, 4, 9, "gold", 0.0, 1)
        s.oval(39, 24, 6, 4, 8, "mud", 0.0, 2)
        for a in (-2.2, -1.6, -1.0):
            leaf(s, 39, 21, a, 12, 3.4, 11, "leaf", 0.08)
    thing("warm_sack", 50, 36, sack, 7, 0.2, 8)

    def can(s):  # The watering can. There is still water in it, because the roof leaks.
        s.poly([(8, 9), (25, 9), (27, 25), (6, 25)], 5, "tin", -0.02)
        s.s -= ((s.xs < 13) & (s.xs > 5) & (s.ys > 9)) * 0.14
        s.box(8, 8, 25, 11, 7, "tin", 0.08), s.box(6, 23, 27, 25, 6, "tin", -0.06)
        s.beam(26, 21, 38, 6, 3.4, 5, "tin", 0.0, 0.3, 2.4), s.beam(36, 4, 41, 8, 3.4, 7, "tin", 0.06)
        d = np.hypot((s.xs - 10) / 9.5, (s.ys - 11) / 10.5)
        s.put((np.abs(d - 0.92) < 0.11) & (s.xs < 13) | (np.abs(np.hypot((s.xs - 16) / 8, (s.ys - 9) / 8) - 0.9) < 0.13) & (s.ys < 9), 7, "tin", 0.04)
        s.box(9, 14, 24, 17, 6, "boat", 0.0)
    thing("warm_can", 44, 26, can, 8, 0.1, 5)

    def loose(s):  # Three pots to knock over, side by side in one picture.
        pot(s, 9, 18, 16, 17, 5), pot(s, 27, 18, 13, 13, 5, 0.03), pot(s, 44, 18, 17, 14, 5, -0.03, False)
    thing("warm_pots", 54, 18, loose, 9)

    def butt(s):  # The rain barrel, under a hole in the roof. It has been full for a long time.
        body = (s.ys > 4) & (np.abs(s.xs - 21.5) < 17 + 4 * np.sin(np.clip((s.ys - 4) / 52, 0, 1) * math.pi))
        s.put(body, 4 + 5 * np.sqrt(np.clip(1 - ((s.xs - 21.5) / 22) ** 2, 0, 1)), "wood", -0.04, 0.4)
        s.s -= body * (s.xs.astype(int) % 7 == 0) * 0.2
        for y in (10, 28, 47):
            s.put(body & (s.ys >= y) & (s.ys < y + 4), 11, "iron", 0.08)
        s.oval(21.5, 5, 18, 4.2, 9, "boat", -0.1, 0.5), s.oval(21.5, 5.4, 15, 2.6, 8, "gold", 0.1, 0.2)
    thing("warm_butt", 44, 56, butt, 10, 0.36, 14)

    def barrow(s):  # Left on the path with its last load, which has grown into a hedge.
        s.poly([(18, 24), (74, 22), (64, 44), (30, 44)], 5, "rust", 0.0)
        s.box(17, 21, 76, 25, 7, "rust", 0.08)
        s.beam(34, 44, 24, 56, 3, 4, "iron", 0.0), s.beam(60, 40, 98, 25, 3, 4, "wood", 0.04)
        d = np.hypot(s.xs - 16, s.ys - 47)
        s.put(np.abs(d - 7.5) < 2, 6, "iron", 0.02), s.beam(16, 47, 34, 40, 2.6, 6, "iron", 0.04)
        bush(s, 46, 24, 60, 24, 7, 91, "leaf", (7, 12), 4.2)
    thing("warm_barrow", 102, 57, barrow, 11, 0.3, 10)

    def leaned(s):  # The door, off its hinges.
        s.poly([(0, 114), (34, 4), (58, 10), (26, 114)], 4, "boat", -0.04)
        for k in range(3):
            u0, u1 = 0.1 + k * 0.29, 0.34 + k * 0.29
            f = [(34 - 34 * u + 6 + d, 4 + 110 * u) for u, d in ((u0, 0), (u0, 13), (u1, 13), (u1, 0))]
            s.cut(np.zeros_like(s.a, bool))
            s.poly(f, 1, "fern", -0.16)
            where = (s.z == 1) & (s.a > 0)
            s.a = np.where(where, 0.5, s.a)
        s.beam(14, 78, 19, 80, 3, 8, "gold", 0.0)
    thing("warm_door", 60, 114, leaned, 12, 0.34, 10)

    def basket(s):  # It hangs from the frame and nobody waters it, but the roof does.
        s.oval(24, 14, 17, 10, 4, "wood", -0.06, 5, 0.5, s.ys >= 12)
        for x in (12, 20, 28, 36):
            s.beam(x, 13, 24 + (x - 24) * 0.4, 24, 1.2, 9, "iron", 0.0)
        s.box(6, 11, 42, 14, 8, "iron", 0.06)
        bush(s, 24, 13, 50, 14, 7, 95, "fern", (8, 13), 3.6)
    thing("warm_basket", 48, 28, basket, 13)

    def pumpkin(s):
        for k, x in enumerate((9, 27, 13, 23, 18)):
            s.oval(x, 15, 9, 9.5, 4 + k, "gold", -0.12 + k * 0.03, 4)
        s.beam(18, 6, 21, 1, 3, 10, "leaf", 0.0)
        leaf(s, 21, 4, 0.1, 13, 6, 9, "leaf", 0.0)
    thing("warm_pumpkin", 38, 25, pumpkin, 14)


def flowers():
    """Sunflowers. They look at the lamp and not at the sun, because the lamp was always there. All of them
    look left here; the game turns them round. Head and stem are apart, so that the head can nod."""
    s = Sheet(3 * 34, 34, 15)
    for i in range(3):
        cx, cy = 34 * i + 17, 17
        r = random.Random(30 + i)
        for ring, (ra, tone) in enumerate(((13.5, -0.12), (11.5, 0.08))):
            for k in range(13):
                a = k / 13 * math.tau + ring * 0.24
                if i == 2 and r.random() < 0.4:
                    continue
                q = 0.62 + 0.38 * abs(math.cos(a / 2 + 0.3))
                s.beam(cx + math.cos(a) * 3, cy + math.sin(a) * 4, cx - 2 + math.cos(a) * ra * 0.72, cy + math.sin(a) * ra * q ** 0.2, 4.2, 5 + ring, "gold", tone + r.uniform(-0.08, 0.08), 0.1, 1.2)
        s.oval(cx - 2, cy, 5.4, 7.2, 8, "clay", -0.24, 3, 0.8)
        s.oval(cx - 3, cy - 1, 2.8, 4.4, 10, "wood", -0.18, 1, 0.8)
        s.oval(cx + 8, cy + 1, 3, 5, 4, "leaf", -0.05, 2)
    save(s.image(), "warm_sunflower")
    s = Sheet(4 * 40, 26, 16)  # Leaves for the stems, and one closed bud that opens when it gets water.
    for i in range(3):
        for side in (-1, 1):
            leaf(s, 40 * i + 20, 16, -0.5 if side > 0 else math.pi + 0.5, 17 - i * 2, 8 - i, 5, "leaf", 0.02 * side)
    s.oval(140, 13, 5, 8, 5, "leaf", 0.0, 3), s.beam(140, 6, 139, 2, 3, 7, "gold", 0.0, 0.3, 1)
    save(s.image(), "warm_sunleaves")
    s = Sheet(3 * 54, 40, 17)  # Plants that came up between the tables: fern, dock, nettles.
    bush(s, 27, 40, 26, 26, 7, 101, "fern", (4, 8), 2.4)
    bush(s, 81, 40, 20, 14, 5, 102, "leaf", (9, 14), 5.6)
    bush(s, 135, 40, 14, 30, 4, 103, "leaf", (5, 8), 3.0)
    for i in (1, 2):  # They grow right up to the edge of their picture, but not over it.
        s.a[:, 54 * i] = 0
    save(s.image(), "warm_weeds")
    grid(["........bbbd.",  # One brown feather.
          "....bbBBBbbd.",
          "..bBBBbbswd..",
          ".bbbsswwdd...",
          "..swwddd.....",
          "ww..........."], {"b": "#8a5732", "B": "#a86f3f", "d": "#4f3020", "s": "#c9a36c", "w": "#efe0b8"}, "warm_feather")
    # A vine that hangs down: four leaves to draw along a string.
    s = Sheet(4 * 9, 8, 19)
    for i, a in enumerate((0.5, 0.9, 2.2, 2.6)):
        leaf(s, 9 * i + (1 if i < 2 else 8), 1.5, a, 7, 4.0, 5, "leaf", (-0.12, 0.06, -0.04, 0.1)[i])
    save(s.image(), "warm_vine")


# --------------------------------------------------------------------------- the reeds

def pylon():
    """One of the masts that still carry power from the plant. It stands a little crooked, up to its knees in mud."""
    w, h = 190, 380
    s = Sheet(w, h, 21)
    cx, lean = 95, 10

    def side(y, k):
        """The left or right leg at a height."""
        u = y / h
        half = 7 + 44 * u ** 1.7
        return cx + lean * (1 - u) + k * half
    ys = [8, 40, 72, 106, 142, 182, 228, 280, 338, 380]
    for a, b in zip(ys, ys[1:]):  # Behind: the far lattice.
        s.beam(side(a, -1) + 4, a - 4, side(b, 1) - 4, b - 4, 1.4, 1, "dark", 0.2)
    for i, (a, b) in enumerate(zip(ys, ys[1:])):
        s.beam(side(a, -1), a, side(b, 1), b, 2.2, 3, "iron", -0.02)
        s.beam(side(a, 1), a, side(b, -1), b, 2.2, 3, "iron", 0.0)
        s.beam(side(b, -1), b, side(b, 1), b, 2.2, 4, "iron", 0.02)
        for k in (-1, 1):
            s.beam(side(a, k), a, side(b, k), b, 4.4, 5, "iron", 0.02 + 0.03 * k)
    for y, arm in ((44, 74), (84, 88), (126, 74)):
        x = side(y, 0)
        for k in (-1, 1):
            s.beam(x, y, x + k * arm, y - 2, 3.0, 6, "iron", 0.04)
            s.beam(x, y - 17, x + k * arm, y - 3, 2.0, 5, "iron", 0.0)
            for q in range(1, 5):
                s.beam(x + k * arm * q / 5, y - 1, x + k * arm * (q - 0.5) / 5, y - 15 * (1 - (q - 0.5) / 5), 1.3, 4, "iron", -0.04)
            for q in range(4):  # Glass insulators.
                s.oval(x + k * (arm - 2), y + 3 + q * 3.4, 2.6, 1.9, 6, "boat", 0.12, 1)
    s.box(side(300, 0) - 12, 292, side(300, 0) + 12, 308, 8, "sign", 0.02)
    s.poly([(side(300, 0) - 2, 294), (side(300, 0) + 4, 294), (side(300, 0), 300), (side(300, 0) + 4, 300), (side(300, 0) - 3, 307), (side(300, 0) - 1, 301), (side(300, 0) - 5, 301)], 9, "dark", -0.1)
    s.streaks(60, 0.12, 30)
    s.moss(0.3, 25, 0.9)
    vines(s, side(330, -1) - 8, 250, side(330, -1) + 22, 380, 0.6, 81)
    vines(s, side(330, 1) - 26, 300, side(330, 1) + 8, 380, 0.56, 82)
    save(s.image(0.36), "reeds_pylon")


def planks_and_posts():
    s = Sheet(4 * 16, 9, 22)  # Four different planks, seen from their ends.
    for i in range(4):
        s.box(16 * i + 1, 1, 16 * i + 15, 5, 5, "wood", (0.08, 0.0, 0.12, 0.04)[i], 0.5)
        s.box(16 * i + 1, 5, 16 * i + 15, 6, 3, "wood", -0.2)
        s.box(16 * i + (4, 7, 5, 9)[i], 2, 16 * i + (5, 8, 6, 10)[i], 3, 3, "iron", -0.2)
    s.box(16 + 12, 0, 16 + 16, 9, 0, "wood"), s.cut((s.xs >= 28) & (s.xs < 32))  # One is broken off short.
    s.moss(0.3, 26)
    save(s.image(), "reeds_plank")
    s = Sheet(10, 150, 23)  # A pile that goes down into the mud.
    s.beam(5, 2, 5, 150, 7, 4, "wood", -0.08, 0.5)
    s.box(1, 0, 9, 3, 6, "wood", 0.1), s.box(1, 13, 9, 16, 7, "iron", 0.0)
    s.streaks(12, 0.16, 40), s.moss(0.4, 27, 1.2)
    s.s -= np.clip((s.ys - 40) / 110, 0, 1) * 0.2
    save(s.image(), "reeds_pile")


def boats():
    def boat(s, name_board=True):  # An old rowing boat, seen from the side. The water comes up to row 24.
        def edge(x):
            return 9 - 7 * np.clip((np.abs(x - 66) - 34) / 34, 0, 1) ** 1.8 - 0 * x
        up = edge(s.xs)
        keel = 33 - 17 * np.clip((np.abs(s.xs - 66) - 44) / 22, 0, 1) ** 1.5
        hull = (s.ys >= up) & (s.ys <= keel) & (s.xs > 2) & (s.xs < 130)
        s.put(hull, 5 - np.abs(s.xs - 66) * 0.012, "boat", -0.02, 0.6)
        for k in range(1, 5):  # Clinker planks.
            line = up + (keel - up) * k / 5
            s.s -= hull * (np.abs(s.ys - line) < 0.7) * 0.22
            s.s += hull * (np.abs(s.ys - line - 1.2) < 0.7) * 0.1
        s.put(hull & (s.ys < up + 3), 7, "white", 0.02)
        bare = hull & (noise(s.w, s.h, 16, 9, 33, 3) > 0.62)
        s.put(bare & (s.ys > up + 3), 4, "wood", -0.06)
        s.put(hull & (s.ys > 25), 4.5, "leaf", -0.2)
    s = Sheet(132, 36, 24)
    boat(s)
    s.beam(40, 4, 40, 9, 2.4, 8, "iron", 0.1), s.beam(84, 4, 84, 9, 2.4, 8, "iron", 0.1)
    save(s.image(), "reeds_boat")
    s = Sheet(110, 14, 25)  # Its inside, behind whoever stands in it: two benches and a coil of rope.
    s.poly([(0, 0), (110, 0), (100, 14), (10, 14)], 2, "wood", -0.24)
    s.box(26, 2, 40, 5, 5, "wood", 0.06), s.box(72, 2, 86, 5, 5, "wood", 0.06)
    s.oval(56, 8, 8, 4, 5, "straw", 0.0, 2)
    save(s.image(), "reeds_boat_in")

    # Another one, turned over and propped up on a trestle, to be tarred next Saturday. Now it is a roof.
    w, h = 172, 62
    s = Sheet(w, h, 26)
    dome = 58 - 52 * np.sqrt(np.clip(1 - ((s.xs - 86) / 84) ** 2, 0, 1)) ** 0.8
    inside = (s.ys >= dome) & (s.ys < 58) & (s.xs > 4) & (s.xs < 168)
    s.put(inside, 1, "dark", -0.12, 0.3)
    for x in range(22, 160, 17):  # Its ribs, from below.
        s.put(inside & (np.abs(s.xs - x - (86 - x) * 0.12 * (58 - s.ys) / 50) < 1.6), 3, "wood", -0.26)
    s.put(inside & (s.ys < dome + 5), 2, "wood", -0.3)
    s.box(128, 40, 158, 58, 4, "wood", -0.14), s.box(131, 34, 150, 41, 4, "paper", -0.24)  # A crate and a folded tarpaulin.
    save(s.image(), "reeds_over_in")
    s = Sheet(w, h, 27)
    shell = (s.ys >= dome) & (s.ys < 60) & (s.xs > 2) & (s.xs < 170)
    s.put(shell, 6 + 0 * s.xs, "boat", 0.0, 0.6)
    for k in range(1, 6):
        line = dome + (60 - dome) * k / 6
        s.s -= shell * (np.abs(s.ys - line) < 0.8) * 0.22
        s.s += shell * (np.abs(s.ys - line - 1.3) < 0.7) * 0.1
    s.put(shell & (noise(w, h, 20, 11, 34, 3) > 0.6), 5.4, "wood", -0.04)
    s.box(78, 3, 94, 8, 9, "wood", 0.08)
    # A hole where the planks have gone: you see who hides inside.
    r = random.Random(28)
    lo, hi = [], []
    for x in range(26, 142, 6):
        lo.append((x, 60)), hi.append((x + r.uniform(-1, 1), 23 + 13 * abs((x - 84) / 58) ** 2.4 + r.uniform(-2.6, 2.6)))
    im = Image.new("L", (w, h))
    ImageDraw.Draw(im).polygon(hi + lo[::-1], fill=255)
    hole = np.array(im) > 0
    near = np.zeros_like(hole)
    for dx, dy in ((0, 2), (2, 0), (-2, 0), (1, 1), (-1, 1)):
        near |= np.roll(np.roll(hole, -dy, 0), dx, 1)
    s.put(near & ~hole & (s.a > 0), 3, "wood", -0.2)
    s.cut(hole)
    s.cut((s.xs < 26) & (s.ys > 40) & (s.xs > 8))  # And the way in.
    s.moss(0.44, 35)
    s.beam(12, 60, 20, 38, 3, 6, "wood", 0.0)
    save(s.image(), "reeds_over")


def scarecrow():
    """It wears what somebody left at the plant: a work coat, a vest that shone once, and a hard hat."""
    s = Sheet(74, 58, 29)
    s.beam(4, 17, 70, 15, 4, 3, "wood", -0.04)
    coat = [(24, 13), (50, 13), (54, 50), (46, 47), (41, 53), (34, 48), (27, 54), (20, 49)]
    s.poly(coat, 5, "boat", -0.12)
    s.poly([(24, 13), (24, 25), (8, 27), (2, 24), (6, 13)], 5, "boat", -0.06), s.poly([(50, 13), (50, 25), (64, 28), (71, 23), (68, 13)], 5, "boat", -0.1)
    s.poly([(27, 13), (47, 13), (49, 38), (25, 38)], 7, "gold", -0.1)
    s.box(26, 28, 49, 32, 8, "white", 0.06), s.box(30, 13, 33, 38, 8, "white", 0.0), s.box(42, 13, 45, 38, 8, "white", 0.02)
    for x, y, a in ((3, 25, 2.2), (5, 26, 1.6), (70, 24, 1.0), (68, 26, 1.6), (22, 50, 1.8), (28, 53, 1.4), (45, 48, 1.7), (52, 49, 1.3)):
        s.beam(x, y, x + math.cos(a) * 6, y + math.sin(a) * 6, 1.2, 6, "straw", 0.06)
    s.poly([(33, 5), (42, 5), (44, 15), (31, 15)], 6, "straw", -0.02)
    s.streaks(24, 0.12, 14)
    save(s.image(), "reeds_scarecrow")
    s = Sheet(26, 22, 30)  # Its head is a sack with a face that a child drew. The hat comes apart from it.
    s.oval(13, 12, 9.5, 9.5, 6, "paper", -0.06, 3)
    for x in (9.5, 16.5):
        s.beam(x - 1.4, 10, x + 1.4, 13, 1.2, 10, "dark", -0.1), s.beam(x + 1.4, 10, x - 1.4, 13, 1.2, 10, "dark", -0.1)
    s.beam(8, 16.4, 13, 17.6, 1.2, 10, "dark", -0.1), s.beam(13, 17.6, 18, 16, 1.2, 10, "dark", -0.1)
    s.box(6, 19, 20, 22, 7, "straw", 0.0)
    save(s.image(), "reeds_scare_head")
    s = Sheet(28, 13, 31)
    s.oval(14, 11, 11, 10, 6, "gold", 0.0, 4, 0.4, s.ys < 11), s.box(1, 10, 27, 13, 8, "gold", 0.04)
    s.box(12, 1, 16, 10, 9, "gold", 0.1)
    save(s.image(), "reeds_scare_hat")


def signs():
    def warning(s):  # Everybody knows what it means. The duck thinks it is a flower.
        s.beam(33, 40, 29, 108, 4, 3, "wood", -0.04)
        s.poly([(33, 0), (66, 54), (0, 54)], 5, "sign", 0.06)
        s.poly([(33, 7), (59, 50), (7, 50)], 6, "sign", 0.12)
        for k in range(3):
            a = -math.pi / 2 + k * math.tau / 3 + math.pi
            d = np.hypot(s.xs + 0.5 - 33, s.ys + 0.5 - 35)
            turn = np.abs((np.arctan2(s.ys + 0.5 - 35, s.xs + 0.5 - 33) - a + math.pi) % math.tau - math.pi)
            s.put((d > 4.4) & (d < 13) & (turn < 0.52), 7, "dark", -0.04)
        s.oval(33, 35, 2.8, 2.8, 7, "dark", -0.04, 0.5)
        s.put((s.a > 0) & (s.ys < 56) & (noise(66, 108, 12, 10, 36, 3) > 0.66), 5, "rust", -0.05)
    thing("reeds_warning", 66, 108, warning, 32, 0.2, 14)

    def horn(s):  # The siren. Two horns on a mast, one for each side of the valley.
        s.beam(40, 14, 40, 220, 5, 3, "iron", 0.0, 0.3, 7)
        for y in (60, 108, 156, 204):
            s.box(36, y, 45, y + 3, 6, "rust", 0.0)
        for k in (-1, 1):
            s.poly([(40 + k * 6, 16), (40 + k * 34, 6), (40 + k * 34, 38), (40 + k * 6, 27)], 5, "tin", -0.02 + 0.04 * k)
            s.oval(40 + k * 34, 22, 5, 16.5, 8, "rust", 0.0, 1), s.oval(40 + k * 34.5, 22, 3.2, 13, 7, "dark", -0.1, 0.4)
        s.box(33, 13, 47, 30, 8, "rust", 0.04)
        s.box(34, 128, 47, 150, 7, "tin", 0.02), s.box(37, 132, 44, 138, 8, "gold", 0.1)
        s.beam(45, 150, 46, 220, 1.4, 6, "dark", 0.1)
    thing("reeds_horn", 80, 220, horn, 33, 0.24, 24)

    def board(s):
        s.beam(10, 8, 10, 76, 4.4, 4, "wood", -0.04), s.beam(56, 8, 57, 76, 4.4, 4, "wood", -0.04)
        s.planks(4, 10, 62, 44, 9, 5, "wood", 0.02)
        s.poly([(0, 11), (33, 0), (66, 11), (66, 14), (33, 4), (0, 14)], 8, "rust", 0.02)
        for x, y, ww, hh, sh in ((9, 15, 13, 17, -0.18), (47, 18, 10, 13, -0.2)):  # Older notices. Nothing on them can still be read.
            s.box(x, y, x + ww, y + hh, 6, "paper", sh)
    thing("reeds_board", 66, 76, board, 34, 0.24, 12)

    def fence(s):  # Sinking, one post after the other.
        r = random.Random(37)
        tops = []
        for i in range(6):
            x, y = 14 + i * 38, 8 + i * 3 + r.randint(-3, 5)
            lean = r.uniform(-5, 7)
            s.beam(x + lean, y, x, 56, 5, 4, "wood", -0.02), tops.append((x + lean, y))
        for (x0, y0), (x1, y1) in zip(tops, tops[1:]):
            for k in (7, 18):
                last = (x0, y0 + k)
                for q in range(1, 9):
                    u = q / 8
                    p = (x0 + (x1 - x0) * u, y0 + k + (y1 - y0) * u + math.sin(u * math.pi) * r.uniform(3, 6))
                    s.beam(last[0], last[1], p[0], p[1], 1.1, 3, "iron", 0.1)
                    last = p
    thing("reeds_fence", 214, 56, fence, 35, 0.34, 12)


def hide():
    """A hut for people who came here to look at birds. The slit is for their eyes, and the chart for their pencils."""
    s = Sheet(134, 92, 38)
    s.planks(8, 14, 126, 92, 8, 2, "wood", -0.2)
    s.cut((s.xs >= 26) & (s.xs < 108) & (s.ys >= 40) & (s.ys < 58))
    s.box(24, 37, 110, 40, 5, "wood", -0.02), s.box(22, 58, 112, 62, 6, "wood", 0.06)
    s.box(66, 40, 68, 58, 4, "wood", -0.1)
    s.box(30, 80, 76, 84, 6, "wood", 0.0), s.box(34, 84, 38, 92, 4, "wood", -0.1), s.box(68, 84, 72, 92, 4, "wood", -0.1)
    s.beam(92, 22, 92, 34, 1.4, 5, "iron"), s.beam(100, 22, 103, 36, 4, 5, "dark", 0.1)  # Somebody's field glasses on a hook.
    s.box(98, 34, 107, 38, 5, "dark", 0.16)
    s.streaks(40, 0.1, 40)
    save(s.image(0.38), "reeds_hide_in")
    s = Sheet(150, 26, 39)
    s.poly([(0, 14), (75, 0), (150, 14), (150, 20), (75, 6), (0, 20)], 7, "rust", 0.0)
    for x in range(4, 150, 7):
        s.s += (np.abs(s.xs - x) < 1.5) * (s.a > 0) * 0.12
    s.moss(0.6, 40)
    save(s.image(), "reeds_hide_roof")
    s = Sheet(10, 78, 41)
    s.beam(5, 0, 5, 78, 7, 5, "wood", -0.02, 0.5), s.streaks(8, 0.12, 30), s.moss(0.3, 42)
    save(s.image(), "reeds_hide_post")


def perch():
    """A cartwheel on a pole, put up for the storks. They were very pleased with it, once."""
    s = Sheet(116, 40, 43)
    r = random.Random(44)
    for _ in range(210):
        a, k = r.uniform(0, math.pi), r.random()
        x, y = 58 + math.cos(a) * (50 - 12 * k) * (0.7 + 0.3 * r.random()), 14 + math.sin(a) * (4 + 11 * k) + r.uniform(-4, 3)
        t, ln = -math.cos(a) * 0.4 + r.uniform(-0.5, 0.5), r.uniform(8, 20)
        s.beam(x - math.cos(t) * ln / 2, y - math.sin(t) * ln / 2, x + math.cos(t) * ln / 2, y + math.sin(t) * ln / 2, 1.5, 3 + (1 - k) * 3, "wood" if r.random() < 0.7 else "straw", 0.1 - k * 0.3, 0.2)
    s.box(12, 27, 104, 31, 6, "iron", -0.04), s.oval(58, 30, 8, 6, 7, "wood", 0.0, 2)
    save(s.image(), "reeds_perch")


def floating():
    s = Sheet(26, 40, 45)  # A buoy with a bell. Water comes up to row 26.
    s.oval(13, 26, 11.5, 11, 5, "rust", 0.0, 4), s.box(2, 24, 24, 27, 8, "white", 0.0)
    s.beam(6, 18, 11, 3, 1.8, 6, "iron", 0.04), s.beam(20, 18, 15, 3, 1.8, 6, "iron", 0.04), s.box(9, 1, 17, 4, 7, "iron", 0.08)
    s.poly([(11, 7), (15, 7), (17, 14), (9, 14)], 6, "gold", -0.02), s.box(12, 14, 14, 16, 6, "gold", -0.1)
    s.moss(0.3, 46, 1.0)
    save(s.image(), "reeds_buoy")
    s = Sheet(30, 20, 47)  # A wooden duck. Water comes up to row 15. Somebody painted it brown, like real ones.
    s.oval(13, 13, 12, 6.4, 4, "wood", -0.04, 4), s.poly([(0, 6), (7, 9), (4, 14)], 5, "wood", -0.08)
    s.poly([(17, 11), (18, 4), (24, 4), (23, 12)], 6, "wood", -0.06), s.oval(21.5, 5, 4.6, 4.2, 7, "wood", -0.16, 3)
    s.poly([(25, 4), (30, 6), (25, 8)], 6, "gold", -0.06), s.box(17, 9, 24, 10, 9, "wood", 0.14)
    s.oval(11, 11, 8, 3.6, 8, "straw", -0.22, 2)
    s.box(22, 4, 23, 5, 12, "dark", -0.1)
    save(s.image(), "reeds_decoy")
    s = Sheet(3 * 26, 9, 48)  # Lily pads, and one flower.
    for i, (w0, x) in enumerate(((22, 13), (15, 39), (18, 65))):
        s.oval(x, 6, w0 / 2, 2.4, 3, "fern", 0.06, 1), s.cut((np.abs(s.xs - x - 3) < 1.4 - (s.ys - 5) * 0.5) & (s.ys < 6))
    for a in (-2.6, -2.1, -1.57, -1.0, -0.5):
        s.beam(65, 5, 65 + math.cos(a) * 5, 5 + math.sin(a) * 4.6, 2.6, 6, "white", 0.14, 0.1, 0.8)
    s.box(64, 2, 67, 4, 8, "gold", 0.1)
    save(s.image(), "reeds_pads")
    s = Sheet(5 * 8, 16, 49)  # Heads of cattails: four full ones and the bare stalk that is left.
    for i in range(4):
        s.beam(8 * i + 4, 4, 8 * i + 4, 13, 4.4, 4, "clay", (-0.12, -0.02, -0.18, 0.04)[i], 0.6)
        s.beam(8 * i + 4, 0, 8 * i + 4, 4, 1, 3, "straw", 0.1)
        if i == 3:  # This one is coming apart already.
            s.oval(29, 6, 3, 2.6, 6, "paper", 0.12, 1), s.oval(27.4, 10, 2, 2, 6, "paper", 0.16, 1)
    s.beam(36, 5, 36, 14, 1.4, 3, "clay", -0.12)
    save(s.image(), "reeds_heads")
    s = Sheet(20, 26, 50)  # A drum that nobody dares to move.
    s.box(1, 2, 19, 26, 4, "rust", -0.02), s.s.__isub__(((s.xs < 6) & (s.ys > 1)) * 0.14)
    for y in (2, 12, 23):
        s.box(0, y, 20, y + 3, 7, "rust", 0.04)
    s.poly([(10, 5), (15, 12), (5, 12)], 8, "sign", 0.1)
    s.streaks(10, 0.14, 14)
    save(s.image(), "reeds_drum")


def chart():
    """What hangs in the hut: the water birds of the valley, and a pencil mark for every one that was seen. At
    the bottom are the brown ducks with their young. The marks beside them are many, and then they stop."""
    w, h = 220, 150
    img = Image.new("RGBA", (w, h), rgb("#e6dbb8") + (255,))
    d = ImageDraw.Draw(img)
    ink, pale, pencil = rgb("#4a5a58"), rgb("#8f8a6c"), rgb("#4d4b4a")
    r = random.Random(52)

    def tally(x, y, count, wrap_at=9):
        for i in range(count):
            g, k = divmod(i, 5)
            gx, gy = x + (g % wrap_at) * 15, y + (g // wrap_at) * 11
            if k < 4:
                d.line([(gx + k * 3, gy + r.randint(-1, 0)), (gx + k * 3 + r.choice([0, 0, 1]), gy + 7)], fill=pencil)
            else:
                d.line([(gx - 2, gy + 6), (gx + 11, gy + 1)], fill=pencil)
    # A stork, a heron and a coot.
    d.ellipse([22, 14, 40, 24], fill=ink), d.line([(38, 16), (44, 5)], fill=ink, width=2), d.line([(44, 5), (54, 9)], fill=rgb("#b0583a"), width=1), d.ellipse([42, 3, 47, 8], fill=ink)
    d.line([(29, 24), (28, 36)], fill=rgb("#b0583a")), d.line([(33, 24), (34, 36)], fill=rgb("#b0583a")), d.polygon([(22, 16), (12, 20), (24, 22)], fill=rgb("#22302f"))
    d.ellipse([20, 54, 40, 63], fill=rgb("#6f8288")), d.line([(38, 57), (45, 50), (42, 45)], fill=rgb("#6f8288"), width=2), d.ellipse([41, 42, 47, 47], fill=rgb("#6f8288")), d.line([(46, 45), (56, 47)], fill=rgb("#b58a3c"))
    d.line([(28, 63), (27, 76)], fill=ink), d.line([(33, 63), (35, 76)], fill=ink), d.line([(42, 43), (35, 41)], fill=rgb("#22302f"))
    for y in (40, 80):
        d.line([(10, y), (w - 10, y)], fill=rgb("#c4b78f"))
    tally(74, 12, 7), tally(74, 50, 4)
    # The ducks: a mother and four small ones, all of them brown.
    body, dark, lit = rgb("#7b5636"), rgb("#4d3626"), rgb("#a77d4e")
    d.ellipse([18, 98, 48, 114], fill=body), d.polygon([(18, 104), (10, 99), (20, 110)], fill=dark), d.ellipse([44, 88, 56, 100], fill=dark), d.rectangle([45, 97, 50, 104], fill=body)
    d.polygon([(55, 93), (62, 96), (55, 98)], fill=rgb("#c98a3a")), d.ellipse([24, 100, 41, 109], fill=lit), d.point([(51, 93)], fill=rgb("#f4ecd0"))
    for i in range(4):
        x, y = 14 + i * 14, 124 + (i % 2)
        d.ellipse([x, y, x + 9, y + 7], fill=body), d.ellipse([x + 6, y - 4, x + 12, y + 2], fill=dark), d.point([(x + 13, y - 1), (x + 14, y - 1)], fill=rgb("#c98a3a"))
    tally(74, 90, 42, 9)
    d.line([(74, 124), (74, 131)], fill=pencil)  # One more was begun.
    d.line([(6, 6), (w - 7, 6), (w - 7, h - 7), (6, h - 7), (6, 6)], fill=pale)
    for _ in range(420):  # Damp.
        x, y = r.gauss(w, 40), r.gauss(h, 30)
        if 0 <= x < w and 0 <= y < h:
            p = img.getpixel((int(x), int(y)))
            img.putpixel((int(x), int(y)), tuple(int(v * 0.86) for v in p[:3]) + (255,))
    save(img, "reeds_chart")
    save(img.resize((30, 20), Image.BOX), "reeds_chart_small")


STEPS = [nest, lamp, house, tables, small_things, flowers, pylon, planks_and_posts, boats, scarecrow, signs, hide, perch, floating, chart]

if __name__ == "__main__":
    wanted = sys.argv[1:]
    for step in STEPS:
        if not wanted or step.__name__ in wanted:
            step()
            print("drew", step.__name__)

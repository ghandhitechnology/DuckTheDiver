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

from make_art import bayer, branch, noise, rgb, save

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
        v = np.clip(base + np.clip(up, -3, 3) * strength + np.clip(right, -3, 3) * strength * 0.5 + self.s + rim * 0.12, 0, 1) * 6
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


STEPS = [nest, lamp]

if __name__ == "__main__":
    wanted = sys.argv[1:]
    for step in STEPS:
        if not wanted or step.__name__ in wanted:
            step()
            print("drew", step.__name__)

"""Makes the skies, the plant and the city far away for Empty Windows.

Run from the project folder:  python3 tools/make_sky_art.py            everything
                              python3 tools/make_sky_art.py plant near  only these
Needs Pillow and numpy.

Nothing here has a colour of its own. Every picture stores numbers, and the shaders look them up in
the colours of the hour (scripts/sky_palette.gd). That is how one painting can be dusk, a storm and
the golden evening after it:
  red    which of the 8 tones this pixel has, dark to light
  green  how much the plant's own light touches it
  blue   what it is made of: 0 walls, 1 water, 2 leaves that move in the wind
  alpha  there or not
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

from make_art import OUT, bayer, noise

WALL, WATER, LEAF = 0, 1, 2


class Plate:
    """One painted layer. y counts down, x wraps around, so every layer can repeat sideways."""

    def __init__(self, w, h, seed=1):
        self.w, self.h = w, h
        self.t = np.zeros((h, w))
        self.g = np.zeros((h, w))
        self.m = np.zeros((h, w), int)
        self.a = np.zeros((h, w), bool)
        self.r = random.Random(seed)
        self.ys, self.xs = np.mgrid[0:h, 0:w].astype(float)

    def box(self, x0, y0, x1, y1, tone, mat=WALL):
        """Fills from x0 up to but not including x1."""
        x0, x1, y0, y1 = int(round(x0)), int(round(x1)), max(0, int(round(y0))), min(self.h, int(round(y1)))
        if y1 <= y0 or x1 <= x0:
            return
        cols = np.arange(x0, x1) % self.w
        self.t[y0:y1, cols] = tone
        self.m[y0:y1, cols] = mat
        self.a[y0:y1, cols] = True

    def tint(self, x0, y0, x1, y1, by):
        x0, x1, y0, y1 = int(round(x0)), int(round(x1)), max(0, int(round(y0))), min(self.h, int(round(y1)))
        if y1 > y0 and x1 > x0:
            self.t[y0:y1, np.arange(x0, x1) % self.w] += by

    def cut(self, x0, y0, x1, y1):
        y0, y1 = max(0, int(y0)), min(self.h, int(y1))
        if y1 > y0 and x1 > x0:
            self.a[y0:y1, np.arange(int(x0), int(x1)) % self.w] = False

    def dot(self, x, y, tone, mat=WALL):
        x, y = int(round(x)) % self.w, int(round(y))
        if 0 <= y < self.h:
            self.t[y, x], self.m[y, x], self.a[y, x] = tone, mat, True

    def line(self, x0, y0, x1, y1, tone, wide=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n + 1):
            x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
            if wide <= 1:
                self.dot(x, y, tone)
            else:
                self.box(round(x - wide / 2), round(y), round(x - wide / 2) + wide, round(y) + 1, tone)

    def wire(self, x0, y0, x1, y1, sag, tone):
        """Hangs between two points. Drawn as an unbroken line of single pixels."""
        last = None
        for x in range(int(x0), int(x1) + 1):
            f = (x - x0) / max(1, x1 - x0)
            y = int(round(y0 + (y1 - y0) * f + sag * 4 * f * (1 - f)))
            for q in range(min(y, last if last is not None else y), max(y, last if last is not None else y) + 1):
                self.dot(x, q, tone)
            last = y

    def where(self, mask, tone, mat=WALL):
        self.t = np.where(mask, tone, self.t)
        self.m = np.where(mask, mat, self.m)
        self.a = self.a | mask

    def rim(self, by=1.6, top=1.0, only=None):
        """The last light catches every edge that looks up or to the right."""
        up = self.a & ~np.roll(self.a, 1, 0)
        up[0] = False
        side = self.a & ~np.roll(self.a, -1, 1)
        if only is not None:
            up, side = up & only, side & only
        self.t = self.t + side * by + (up & ~side) * top

    def image(self, dither=0.7):
        t = np.floor(self.t + 0.5 + (bayer(self.h, self.w) - 0.47) * dither)
        out = np.zeros((self.h, self.w, 4), np.uint8)
        out[..., 0] = np.clip(t, 0, 7) * 36
        out[..., 1] = np.clip(self.g, 0, 1) * 255
        out[..., 2] = self.m * 100
        out[..., 3] = self.a * 255
        out[~self.a] = 0
        return Image.fromarray(out)

    def save(self, name, dither=0.7):
        self.image(dither).save(os.path.join(OUT, name + ".png"), optimize=True)


# --------------------------------------------------------------------------- air
def fbm(size, cell, seed, octaves, sharp=None):
    """Noise that repeats in both directions."""
    r = np.random.default_rng(seed)
    out, amp, total = np.zeros((size, size)), 1.0, 0.0
    for o in range(octaves):
        n = max(2, round(size / (cell / 2 ** o)))
        g = r.random((n, n))
        u = np.arange(size) * n / size
        i = u.astype(int)
        f = u - i
        f = f * f * f * (f * (f * 6 - 15) + 10)
        j = (i + 1) % n
        a = g[i][:, i] * (1 - f) + g[i][:, j] * f
        b = g[j][:, i] * (1 - f) + g[j][:, j] * f
        v = a * (1 - f[:, None]) + b * f[:, None]
        if sharp:
            v = 1 - np.abs(v * 2 - 1)
        out += amp * v
        total += amp
        amp *= 0.5
    out = out / total
    return (out - out.min()) / (out.max() - out.min())


def cells(size, count, seed):
    """1 in the middle of every cell, 0 on the borders. This is what makes clouds look like clouds."""
    r = np.random.default_rng(seed)
    pts = r.random((count, 2)) * size
    ys, xs = np.mgrid[0:size, 0:size].astype(float)
    best = np.full((size, size), 1e9)
    for px, py in pts:
        dx, dy = np.abs(xs - px), np.abs(ys - py)
        dx, dy = np.minimum(dx, size - dx), np.minimum(dy, size - dy)
        best = np.minimum(best, dx * dx + dy * dy)
    d = np.sqrt(best)
    return np.clip(1 - d / np.percentile(d, 99), 0, 1)


def air():
    """Three kinds of noise in one picture: heaped clouds, torn ones, and long thin ones."""
    s = 256
    heaps = cells(s, 26, 3) * 0.5 + cells(s, 110, 4) * 0.3 + cells(s, 420, 5) * 0.2
    heaps = heaps * 0.62 + fbm(s, 120, 6, 5) * 0.55
    torn = fbm(s, 90, 7, 6)
    thin = fbm(s, 64, 8, 5, True)
    out = np.stack([(q - q.min()) / (q.max() - q.min()) for q in (heaps, torn, thin)], -1)
    Image.fromarray((out * 255).astype(np.uint8)).save(os.path.join(OUT, "sky_air.png"), optimize=True)


def lumps(shape, cell, seed, octaves=4):
    """Noise in a block of space. It repeats along x, so a cloud can go round the edge of a picture."""
    d, h, w = shape
    r = np.random.default_rng(seed)
    out, amp, total = np.zeros(shape, np.float32), 1.0, 0.0
    for o in range(octaves):
        c = max(2.0, cell / 2 ** o)
        nz, ny, nx = int(d / c) + 3, int(h / c) + 3, max(2, round(w / c))
        g = r.random((nz, ny, nx)).astype(np.float32)

        def along(n, size, step, wrap):
            u = np.arange(size) / step if not wrap else np.arange(size) * n / size
            i = u.astype(int)
            f = (u - i).astype(np.float32)
            return i % n, (i + 1) % n, f * f * (3 - 2 * f)
        i, j, f = along(nz, d, c, False)
        g = g[i] * (1 - f[:, None, None]) + g[j] * f[:, None, None]
        i, j, f = along(ny, h, c, False)
        g = g[:, i] * (1 - f[None, :, None]) + g[:, j] * f[None, :, None]
        i, j, f = along(nx, w, w / nx, True)
        g = g[:, :, i] * (1 - f) + g[:, :, j] * f
        out += amp * (1 - np.abs(g * 2 - 1) if o else g)  # Folded noise, for the cauliflower edges.
        total += amp
        amp *= 0.56
    return out / total


def cloud(w, h, d, balls, seed, name, cell=44, rough=1.5, thick=0.16, wispy=0):
    """Fills a block of space with mist, sends the light of the sun through it from low on the right,
    and the light of the sky from above, and takes a picture. balls: x, y, z, rx, ry, rz."""
    zs, ys, xs = np.mgrid[0:d, 0:h, 0:w].astype(np.float32)
    body = np.full((d, h, w), -9, np.float32)
    for x, y, z, rx, ry, rz in balls:
        dx = (xs - x + w / 2) % w - w / 2
        body = np.maximum(body, 1 - np.sqrt((dx / rx) ** 2 + ((ys - y) / ry) ** 2 + ((zs - z) / rz) ** 2))
    soft = np.clip((ys - wispy) / 30, 0, 1) if wispy else 1.0  # High up the wind has combed it flat.
    body = body * 1.7 + (lumps((d, h, w), cell, seed) - 0.56) * rough * soft
    if wispy:
        body += (np.repeat(lumps((d, h, w // 8), 9, seed + 1, 3), 8, 2) - 0.5) * 2.2 * (1 - soft)
    den = np.clip(body, 0, 0.42) * 2.4
    del zs, body

    def through(sx, sy, slices):
        """How much light is left after coming from the side sx, sy."""
        left = np.ones((h, w), np.float32)
        out = np.zeros_like(den)
        for k in slices:
            left = np.roll(left, (sy, sx), (0, 1))
            left = left * 0.94 + 0.06
            out[k] = left
            left = left * np.exp(-den[k] * thick * 1.5)
        return out
    back, front = range(d - 1, -1, -1), range(d)
    sun = through(-2, -1, back) * 0.3 + through(-1, -1, back) * 0.3 + through(-3, -1, front) * 0.4 + through(-1, -2, front) * 0.2
    sky = np.exp(-np.cumsum(den, 1) * 0.05)
    seen, dark = np.ones((h, w), np.float32), np.zeros((h, w), np.float32)
    a, b, c = np.zeros((h, w), np.float32), np.zeros((h, w), np.float32), np.zeros((h, w), np.float32)
    for k in range(d):  # Nearest first.
        part = seen * (1 - np.exp(-den[k] * thick * 1.7))
        a, b, c = a + part * sun[k], b + part * sky[k], c + part * (k / d)
        seen = seen * np.exp(-den[k] * thick * 1.7)
    there = 1 - seen
    q = np.maximum(there, 0.001)
    out = np.stack([a / q, b / q, c / q, there], -1)
    for i in range(3):
        v = out[..., i][there > 0.3]
        lo, hi = np.percentile(v, 2), np.percentile(v, 98)
        out[..., i] = np.clip((out[..., i] - lo) / (hi - lo), 0, 1)
    out[there < 0.06] = 0
    Image.fromarray((np.clip(out, 0, 1) * 15).round().astype(np.uint8) * 17).save(os.path.join(OUT, name + ".png"), optimize=True)


def clouds():
    """The mountain of cloud behind the plant, and the long low banks that pass in front of it."""
    r = random.Random(11)
    w, h, d = 760, 320, 84
    balls = []
    for x, top, wide in ((150, 226, 90), (260, 168, 84), (360, 84, 92), (450, 52, 100), (545, 128, 84), (630, 206, 80), (700, 244, 60)):
        y = 300
        while y > top + 20:
            f = (y - top) / (300 - top)
            balls.append((x + r.uniform(-16, 16) + (1 - f) * 14, y, d * r.uniform(0.35, 0.65), wide * (0.5 + 0.5 * f) * r.uniform(0.85, 1.1), wide * 0.46, d * 0.5))
            y -= 24
    for i in range(9):  # The flat top, drawn out by a wind nobody feels down here.
        f = i / 8
        balls.append((470 - f * 400, 48 - 16 * math.sin(f * 2.4), d * 0.5, 74 - f * 26, 22 - f * 13, d * 0.42))
    cloud(w, h, d, balls, 5, "sky_tower", 54, 2.1, 0.16, 70)
    w, h, d = 1024, 150, 44
    balls = []
    for x, y, long, q in ((120, 40, 250, 15), (470, 66, 330, 21), (840, 34, 200, 12), (700, 112, 300, 14), (190, 118, 280, 16), (960, 122, 220, 11)):
        for i in range(9):
            f = i / 4 - 1
            balls.append((x + f * long / 2, y + r.uniform(-3, 3) - (1 - abs(f)) * q * 0.4, d * r.uniform(0.35, 0.65), long * 0.14, q * (1.25 - abs(f)) * r.uniform(0.7, 1.1), d * 0.5))
    cloud(w, h, d, balls, 9, "sky_banks", 24, 1.5, 0.2)


def stars():
    """red: how bright. green: when it twinkles. One of the pictures up there is a flying bird."""
    w, h = 512, 256
    r = random.Random(23)
    out = np.zeros((h, w, 3), np.uint8)
    band_ = noise(w, h, 120, 60, 5, 4)
    ys, xs = np.mgrid[0:h, 0:w]
    milky = np.exp(-(((ys - 60 - xs * 0.22 + 40 * band_) % 256 - 70) / 34.0) ** 2) * (0.4 + band_)
    dust = (np.random.default_rng(4).random((h, w)) < 0.03 * milky ** 2)
    out[dust, 0] = 46
    for _ in range(430):
        x, y = r.randrange(w), r.randrange(h)
        b = r.random() ** 3
        out[y, x] = (70 + int(b * 150), r.randrange(256), 0)
        if b > 0.8:
            for q in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                out[(y + q[1]) % h, (x + q[0]) % w] = (60, out[y, x, 1], 0)
    bird = [(300, 70), (318, 78), (334, 88), (352, 96), (376, 101), (330, 62), (326, 44), (338, 112), (346, 132), (362, 148)]
    for x, y in bird:
        out[y, x] = (235, r.randrange(256), 0)
        for q in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            out[y + q[1], x + q[0]] = (90, 0, 0)
    # blue: the moon, lying on its back with one edge in the dark. The shader hangs it up.
    ys, xs = np.mgrid[0:44, 0:44] - 21.5
    d = np.hypot(xs, ys)
    seas = noise(44, 44, 15, 13, 14, 3)
    face = 0.86 - 0.2 * (seas > 0.55) * (d < 18) - 0.1 * (seas > 0.62) + 0.08 * (seas < 0.36) - 0.12 * np.clip((d - 13) / 8, 0, 1)
    # Lit from below, like everything up there.
    face = face * np.clip(1.5 - np.hypot(xs - 7, ys - 6) / 21.0, 0.14, 1)
    out[:44, 400:444, 2] = np.where(d < 20.5, np.clip(np.floor(face * 8 + (bayer(44, 44) - 0.5) * 0.8 + 0.5) / 8, 0.05, 1) * 255, 0)
    Image.fromarray(out).save(os.path.join(OUT, "sky_stars.png"), optimize=True)


# --------------------------------------------------------------------------- the plant
def cooling(p, cx, top, base, waist, tone, seed, bite=None):
    """A cooling tower. bite: a function that says, for a point on its wall, whether the wall is gone."""
    n = noise(p.w, p.h, 8, 90, seed, 4) - 0.5  # Thirty years of rain, straight down.
    for y in range(int(top) - 6, int(base)):
        f = (y - top) / (base - top)
        half = waist * math.sqrt(1 + ((max(0.0, f) - 0.3) / 0.52) ** 2)
        lip = 5 * (half / waist)
        for x in range(int(cx - half), int(cx + half) + 1):
            k = (x - cx) / half
            front = top + lip * math.sqrt(max(0, 1 - k * k))
            back = top - lip * math.sqrt(max(0, 1 - k * k))
            if y < back:
                continue
            gone = bite is not None and bite(k, y - top)
            if y < front or gone:  # You look in, at the far wall.
                if gone and bite(-k * 0.9, y - top - 26):
                    continue
                p.dot(x, y, tone - 0.9 - 0.9 * k)
                deep = min(1.0, max(0.0, (y - top) / 100.0))
                p.g[y, x] = (0.1 + 0.8 * deep ** 1.5) * (1 - 0.5 * abs(k + 0.15)) * (0.8 if (y - top) % 13 < 2 else 1)
                continue
            light = 1.5 * k + (1.3 if k > 0.72 else 0) - (0.5 if k < -0.8 else 0)
            p.dot(x, y, tone + light + n[y, x % p.w] * 2.6 + (0.5 if y - front < 3 else 0))
    if bite is None:
        return
    a = p.a & (np.abs(p.xs - cx) < waist * 1.5) & (p.ys < base)
    torn = a & (p.g == 0) & ((np.roll(p.g, 1, 0) > 0) | (np.roll(p.g, 1, 1) > 0) | (np.roll(p.g, -1, 1) > 0) | (np.roll(p.g, 2, 0) > 0))
    p.t = p.t + torn * 1.7
    p.g = np.where(torn, 0.4, p.g)


def pylon(p, x, top, base, tone, wide=0.16):
    tall = base - top
    for s in (-1, 1):
        p.line(x + s * tall * wide, base, x + s * 1.5, top + tall * 0.2, tone)
        p.line(x + s * 1.5, top + tall * 0.2, x, top, tone)
    for i, f in enumerate((0.16, 0.27, 0.38)):
        arm = tall * (0.15, 0.2, 0.15)[i]
        p.line(x - arm, top + tall * f, x + arm, top + tall * f, tone)
    y, k = top + tall * 0.42, 1
    while y < base:
        half = tall * wide * (y - top - tall * 0.2) / (tall * 0.8)
        nxt = min(base, y + max(4, half * 1.6))
        h2 = tall * wide * (nxt - top - tall * 0.2) / (tall * 0.8)
        p.line(x - half, y, x + h2, nxt, tone)
        p.line(x + half, y, x - h2, nxt, tone)
        y = nxt


def crane(p, x, top, base, arm, tone, load=0, lean=0.0):
    """A tower crane. arm is how far it reaches, to the left if it is below zero."""
    s = 1 if arm > 0 else -1
    y = top
    while y < base:
        q = x + lean * (base - y)
        p.dot(q - 1, y, tone)
        p.dot(q + 1, y, tone)
        if y % 3 == 0:
            p.dot(q, y, tone)
        y += 1
    q = x + lean * (base - top)
    for i in range(abs(arm)):
        p.dot(q + s * i, top + 1, tone)
        if i % 2 == 0:
            p.dot(q + s * i, top - 1, tone)
    for i in range(abs(arm) // 3):
        p.dot(q - s * i, top + 1, tone)
    p.box(q - s * (abs(arm) // 3) - 2, top + 1, q - s * (abs(arm) // 3) + 2, top + 5, tone)
    p.line(q, top - 7, q, top, tone)
    p.line(q, top - 7, q + s * abs(arm) * 0.7, top - 1, tone)
    p.line(q, top - 7, q - s * abs(arm) * 0.3, top, tone)
    if load:
        hook = q + s * abs(arm) * 0.8
        p.line(hook, top + 1, hook, top + load, tone)


def plant():
    """This is where it began. The reactor stood beside the big tower, and took a bite out of it."""
    p = Plate(460, 300, 3)
    base = 282
    wild = noise(460, 300, 26, 30, 12, 3) - 0.5

    def bite(k, down):
        edge = 20 + 108 * (1 / (1 + math.exp(-(k + 0.02) * 7.5))) - 46 * max(0.0, k - 0.55) / 0.45
        x = int(200 + k * 60) % 460
        return k > -0.62 and down < edge + wild[int(max(0, min(299, down + 40))), x] * 46 + (x * 7 % 5) * 1.3
    cooling(p, 92, 128, base, 27, 3.2, 5)
    pylon(p, 30, 204, base, 2.6)
    for x, top, wide in ((302, 26, 8), (326, 52, 7)):  # The chimneys, with their rings and ladders.
        for y in range(top, base):
            w = wide + (1 if y > 170 else 0)
            for i in range(w):
                p.dot(x + i, y, 2.2 + 2.6 * (i / (w - 1)) ** 2 + (0.9 if (y - top) // 17 % 2 == 0 and y < top + 70 else 0))
        for y in range(top + 1, 240, 34):
            p.box(x - 2, y, x + wide + 2, y + 2, 3.0)
            p.box(x - 2, y + 2, x + wide + 2, y + 3, 1.6)
        p.box(x - 1, top - 1, x + wide + 1, top + 1, 3.4)
    cooling(p, 200, 64, base, 50, 3.0, 9, bite)
    for k, up, lean in ((-0.36, 30, -3), (-0.1, 44, 2), (0.1, 40, 7), (0.3, 30, 10), (0.52, 26, 13), (0.72, 34, 9), (0.88, 30, 4)):
        x = 200 + k * 52  # Bent ribs where the wall was.
        y = 64 + 34 + 86 / (1 + math.exp(-(k + 0.02) * 7.5)) - 40 * max(0.0, k - 0.55) / 0.45
        p.line(x, y + 8, x + lean * 0.4, y - up * 0.5, 2.0)
        p.line(x + lean * 0.4, y - up * 0.5, x + lean * 1.3, y - up * 0.8, 2.0)
    # The halls at its feet, and what is left of the reactor.
    r = random.Random(6)
    for x, top, w, t in ((120, 238, 44, 2.6), (150, 250, 90, 2.3), (252, 222, 46, 2.9), (268, 206, 26, 2.7), (296, 214, 30, 2.4), (322, 230, 60, 2.8), (344, 218, 24, 2.5), (380, 244, 58, 2.4)):
        p.box(x, top, x + w, base, t)
        p.box(x + w - max(2, w * 0.1), top, x + w, base, t + 1.6)
        p.box(x, top, x + w, top + 1, t + 1)
        for q in range(x + 4, x + w - 6, 5):
            if r.random() < 0.6:
                p.box(q, top + 5, q + 2, top + 8, t - 1.2)
        for q in range(x + 3, x + w - 4, 9):
            p.box(q, top + 14, q + 1, base, t - 0.5)
    p.box(262, 212, 290, 224, 1.6)  # The roof that is not there any more.
    for q, up in ((262, 9), (267, 4), (272, 7), (279, 3), (286, 10), (290, 6)):
        p.line(q, 214, q + 2, 214 - up - 4, 1.8)
    p.g[208:226, 264:290] = np.where(p.t[208:226, 264:290] < 2.0, 0.5, p.g[208:226, 264:290])
    for x0, y0, x1, y1 in ((230, 236, 256, 230), (374, 238, 420, 246), (104, 246, 140, 244)):  # Pipes on stilts.
        p.line(x0, y0, x1, y1, 3.2)
        p.line(x0, y0 + 1, x1, y1 + 1, 2.0)
        for q in range(x0 + 4, x1, 9):
            p.line(q, y0 + (y1 - y0) * (q - x0) / (x1 - x0), q, base, 2.2)
    crane(p, 250, 168, base, 52, 2.2, 24, 0.0)
    crane(p, 398, 190, base, -44, 2.2, 0, 0.05)
    pylon(p, 440, 214, base, 2.6)
    p.wire(30 + 8, 220, 118, 238, 7, 2.6)
    p.wire(380, 236, 432, 226, 6, 2.6)
    p.box(0, base, 460, 300, 2.6)
    up = noise(460, 300, 40, 300, 8, 4)
    p.where(p.ys > base - 4 - up * 12, 2.2)
    p.rim(1.5, 0.9, p.g < 0.2)
    p.save("sky_plant")


def wheel():
    """The big wheel of a fairground that never opened. It looks the same again after every seat, so
    eight pictures are enough to turn it for ever."""
    s, seats, frames = 47, 12, 8
    p = Plate(s * frames, s + 4, 2)
    for f in range(frames):
        cx, cy = f * s + s // 2, s // 2
        for i in range(seats):
            a = (i + f / frames) * math.tau / seats
            x, y = cx + math.cos(a) * 20, cy + math.sin(a) * 20
            b = a + math.tau / seats
            p.line(cx, cy, x, y, 2.4)
            p.line(x, y, cx + math.cos(b) * 20, cy + math.sin(b) * 20, 2.8)
            p.line(cx + math.cos(a) * 14, cy + math.sin(a) * 14, cx + math.cos(b) * 14, cy + math.sin(b) * 14, 2.4)
            p.box(round(x) - 1, round(y) + 1, round(x) + 2, round(y) + 3, 3.4 if i % 3 else 4.4)
        p.line(cx, cy, cx - 9, s + 3, 2.2)
        p.line(cx, cy, cx + 9, s + 3, 2.2)
        p.box(cx - 1, cy - 1, cx + 2, cy + 2, 3)
    out = np.zeros((p.h, p.w, 4), np.uint8)
    out[p.a] = 255
    Image.fromarray(out).save(os.path.join(OUT, "sky_wheel.png"), optimize=True)


# --------------------------------------------------------------------------- the city
def twig(p, x, y, ang, ln, wide, tone, r, depth, tips=None):
    """A bare branch and everything that grows on it. Collects the tips, for leaves."""
    if depth == 0 or ln < 2:
        if tips is not None:
            tips.append((x, y))
        return
    x2, y2 = x + math.cos(ang) * ln, y + math.sin(ang) * ln
    p.line(x, y, x2, y2, tone, max(1, round(wide)))
    if tips is not None and depth <= 3:
        tips.append((x2, y2))
    for _ in range(r.choice([2, 2, 3])):
        twig(p, x2, y2, ang + r.uniform(-0.7, 0.7) - 0.06 * math.cos(ang), ln * r.uniform(0.6, 0.86), wide * 0.6, tone, r, depth - 1, tips)


def crown(p, x, y, rad, tone, r, count, size=2):
    """Leaves: dark below, a little light on top."""
    for _ in range(count):
        a, q = r.uniform(0, math.tau), rad * math.sqrt(r.random())
        px, py = x + math.cos(a) * q, y + math.sin(a) * q * 0.72
        up = -math.sin(a) * q / rad
        w = r.randint(1, size)
        p.box(px, py, px + w, py + max(1, w - 1), tone + up * 1.3 + r.uniform(-0.6, 0.5) + 0.3 * math.cos(a), LEAF)


def tree(p, x, y, tall, tone, r, bare=False, poplar=False):
    tips = []
    if poplar:  # Tall, narrow, and every leaf in motion.
        p.box(x - 1, y - tall * 0.2, x + max(1, tall / 50), y, tone - 0.8)
        for i in range(int(tall * 0.93)):
            f = i / (tall * 0.93)
            wide = tall * 0.115 * min(1, f * 5 + 0.25) * (1 - f ** 2.6) ** 0.8 * (1 + 0.16 * math.sin(i * 0.33 + x) + r.uniform(-0.16, 0.16))
            sway = math.sin(f * 2.2 + x) * tall * 0.012
            for q in range(int(-wide), int(wide) + 1):
                k = q / max(1, wide)
                if r.random() < 1.1 - 0.42 * abs(k) ** 3:
                    dark = 0.9 if (q * 3 + i * 2 + int(3 * math.sin(i * 0.5))) % 11 < 3 else 0
                    p.box(x + q + sway, y - tall * 0.07 - i, x + q + sway + 1, y - tall * 0.07 - i + 1, tone + k * 0.9 - dark + r.uniform(-0.4, 0.4), LEAF)
        return
    twig(p, x, y, -math.pi / 2 + r.uniform(-0.12, 0.12), tall * 0.3, max(1, tall / 16), tone - 0.5, r, 4 if tall < 40 else 6, tips)
    if not bare:
        r.shuffle(tips)
        for tx, ty in tips[:20 if tall < 40 else 70]:
            crown(p, tx, ty, tall * 0.115, tone, r, max(4, int(tall * 0.42)), 2 if tall < 60 else 3)


def block(p, x, top, w, base, tone, u, r, face=0.16, holes=0.25, mural=False, green=0.3, dark=2.2):
    """A block of flats. u is how high one storey is, in pixels. The right side is in the last light."""
    x, top, w = int(x), int(top), int(w)
    side = max(1, int(w * face))
    front = w - side
    p.box(x, top, x + front, base, tone)
    p.box(x + front, top, x + w, base, tone + 1.5)
    if u >= 3:
        p.box(x, top, x + front, top + max(1, u // 9), tone + 0.8)
    stairs = r.randint(1, 3) if front > u * 7 else 0
    pitch = max(3, round(u * r.choice([0.72, 0.86, 1.0])))
    ww, wh = max(1, round(pitch * 0.46)), max(1, round(u * 0.42))
    balcony = [r.random() < 0.34 for _ in range(200)]
    rows = int((base - top) / u)
    for k in range(rows):
        y = top + k * u + max(2, round(u * 0.34))
        if u >= 9:
            p.tint(x, top + (k + 1) * u, x + front, top + (k + 1) * u + 1, -0.5)
        c = 0
        while x + 2 + c * pitch + ww < x + front - 1:
            q = x + max(2, pitch // 3) + c * pitch
            c += 1
            if stairs and c % (4 * stairs + 1) == 0:  # A staircase behind milky glass.
                if u >= 6:
                    p.box(q, y - 1, q + ww, y + wh + 2, tone - 0.7)
                    p.box(q, y + wh // 2, q + ww, y + wh // 2 + 1, tone + 0.2)
                continue
            z = r.random()
            t = tone - dark if z < 0.72 else tone - dark * 0.6 if z < 0.86 else tone + 0.5 if z < 0.92 else tone - dark - 0.8
            p.box(q, y, q + ww, y + wh, t)
            if u >= 13:
                p.box(q, y + wh, q + ww, y + wh + 1, tone + 0.9)
                if t < tone and z < 0.72:
                    p.box(q + ww // 2, y, q + ww // 2 + 1, y + wh, tone - 0.5)
                if z > 0.92:  # No glass, and a curtain that still hangs there.
                    p.box(q, y, q + 2, y + wh - r.randint(0, 3), tone + 0.2)
            if balcony[c] and u >= 7:
                h = max(2, round(u * 0.34))
                p.box(q - 2, y + wh - h + 1, q + ww + 2, y + wh + 1, tone + (0.7 if r.random() < 0.7 else -0.6))
                p.box(q - 2, y + wh + 1, q + ww + 2, y + wh + 2, tone - 1.3)
        if side >= 7 and u >= 7 and r.random() < 0.8:
            q = x + front + side // 2 - 1
            p.box(q, y, q + max(1, side // 5), y + wh, tone - 0.4)
    # Where the wall has come down you see floors, like a doll's house.
    if r.random() < holes and u >= 5 and rows > 4:
        cx, wide, deep = x + front - r.randint(0, front // 4), r.uniform(0.2, 0.42) * front, r.randint(2, max(3, rows // 2))
        for k in range(deep):
            half = wide * (1 - (k / deep) ** 1.7) * r.uniform(0.85, 1.1)
            y = top + k * u
            x0, x1 = max(x, cx - half), min(x + w, cx + half * 0.7)
            if k < deep * 0.35:
                p.cut(x0 + r.randint(0, 3), 0 if k == 0 else y, x1, y + u)
            else:
                p.box(x0, y, x1, y + u, tone - 2.3)
                p.box(x0, y + u - 1, x1 + r.randint(-3, 3), y + u, tone + 0.3)
                for q in range(int(x0), int(x1), max(4, pitch)):
                    p.box(q, y, q + 1, y + u, tone - 1.2)
    elif u >= 3:  # Roof: lift houses, tanks, aerials, and a tree now and then.
        for _ in range(r.randint(1, 2 + w // 60)):
            q, z = x + r.randint(2, max(3, front - u * 2)), r.randint(max(2, u // 2), max(3, round(u * 1.1)))
            p.box(q, top - z, q + round(u * r.uniform(0.9, 1.8)), top, tone - 0.3)
        for _ in range(r.randint(0, 2 + w // 40)):
            q, z = x + r.randint(2, max(3, front - 3)), round(u * r.uniform(0.7, 1.5))
            p.line(q, top, q, top - z, tone - 0.4)
            if u >= 7 and r.random() < 0.6:
                for i in range(3):
                    p.box(q - 4 + i, top - z + 1 + i * 2, q + 5 - i, top - z + 2 + i * 2, tone - 0.4)
        if r.random() < green:
            tree(p, x + r.randint(front // 6, max(front // 6 + 1, front * 5 // 6)), top + 1, round(u * r.uniform(2.0, 3.4)), tone - 0.3, r, r.random() < 0.4)
    if u >= 9 and r.random() < green + 0.25:  # Ivy, from the ground up.
        q = x + r.randint(0, front)
        for _ in range(int(front * 5)):
            f = r.random()
            px, py = q + r.gauss(0, 1) * front * 0.13 * (1.25 - f), base - f * (base - top) * r.uniform(0.5, 0.95)
            if x <= px < x + front:
                p.box(px, py, px + 2, py + 1, tone + r.uniform(-1.5, 0.1), LEAF)
    if mural and side >= 16:  # Geese, painted when there still were some.
        for i in range(7):
            q, y = x + front + 3 + (i % 4) * (side - 8) / 4, top + u * 2 + abs(i - 3) * 6
            p.line(q, y, q + 2, y + 2, tone - 0.5)
            p.line(q + 2, y + 2, q + 5, y, tone - 0.5)


def water(p, top, bottom, by=-0.6, keep=0.75):
    """Mirrors what stands above it, darker and drawn out, on a sky that shines a little."""
    for y in range(top, min(bottom, p.h)):
        src = int(top - 1 - (y - top) * 1.15)
        if src < 0:
            break
        f = (y - top) / (bottom - top)
        p.t[y] = np.where(p.a[src], p.t[src] * keep + 0.7 + by, 5.4 - f * 2.6)
        p.t[y] += (noise(p.w, p.h, 34, 3, 77, 3)[y] - 0.5) * 2.2
        p.m[y], p.a[y] = WATER, True
        p.g[y] = p.g[src] * 0.6


def far():
    """The other end of the city, where the river is."""
    p = Plate(1280, 190, 31)
    r, base = p.r, 104
    for row, (tone, low, high, wide) in enumerate(((4.2, 20, 52, (9, 24)), (3.4, 14, 44, (10, 28)), (2.7, 8, 32, (12, 34)))):
        x = r.randint(0, 9)
        while x < 1272:
            w = r.randint(*wide)
            swell = 0.62 + 0.38 * math.sin(x * math.tau / 1280 * 3 + row * 1.7) + 0.2 * math.sin(x * math.tau / 1280 * 8 + row)
            tall = max(6, (low + (high - low) * r.random() ** 1.5) * swell)
            block(p, x, base - tall, w, base, tone + r.uniform(-0.3, 0.3), 4 if row < 2 else 5, r, 0.18, 0.12, green=0.05, dark=1.0)
            x += w + (r.randint(0, 2) if r.random() < 0.7 else r.randint(4, 22))
    # A church, older than everything here.
    x = 214
    p.box(x, 62, x + 12, base, 2.6); p.box(x + 9, 62, x + 12, base, 4.2)
    for i in range(34):
        half = 6 * (1 - i / 34)
        p.box(x + 6 - half, 62 - i, x + 6 + half + 1, 63 - i, 2.7 + (1.2 if i % 9 == 0 else 0))
    p.line(x + 6, 22, x + 6, 30, 2.6); p.box(x + 4, 24, x + 9, 25, 2.6)
    p.box(x + 4, 70, x + 7, 76, 0.8); p.box(x - 26, 82, x, base, 2.5)
    for i in range(9):
        p.box(x - 27 + i, 82 - i, x, 83 - i, 2.3)
    crane(p, 452, 34, base, 40, 2.4, 17)
    crane(p, 486, 50, base, -30, 2.4, 9)
    crane(p, 1088, 30, base, -46, 2.4, 26, 0.06)
    for x, wide, tall in ((742, 30, 26), (776, 24, 22)):  # Gas holders: empty drums in cages.
        p.box(x, base - tall * 0.5, x + wide, base, 2.8); p.box(x + wide - 5, base - tall * 0.5, x + wide, base, 4.4)
        for q in range(x, x + wide + 1, 5):
            p.line(q, base - tall, q, base, 2.4)
        p.box(x, base - tall, x + wide + 1, base - tall + 1, 2.4); p.box(x, base - tall * 0.7, x + wide + 1, base - tall * 0.7 + 1, 2.4)
    p.line(912, 8, 912, base, 2.6); p.line(910, 40, 910, base, 2.6); p.line(914, 40, 914, base, 2.6)  # The mast that sent the warning.
    for y in range(12, base, 7):
        p.box(911, y, 914, y + 1, 2.6)
    p.box(908, 36, 917, 40, 2.6)
    p.rim(1.3, 0.8)
    water(p, base, 190, -0.3)
    for x, long in ((60, 210), (560, 150), (980, 190)):  # Sandbanks with willows.
        for i in range(long):
            up = 3 * math.sin(i / long * math.pi)
            p.box(x + i, base + 8 - up, x + i + 1, base + 11 + up * 0.6, 1.8)
        for _ in range(5):
            tree(p, x + r.randint(20, long - 20), base + 8, r.randint(8, 15), 2.0, r)
    p.save("city_far")


def sea():
    """Block after block after block."""
    p = Plate(1280, 330, 47)
    r, base = p.r, 170
    for row, (tone, low, high, wide, u) in enumerate(((3.9, 50, 128, (26, 52), 6), (3.0, 26, 100, (30, 74), 7))):
        x = r.randint(0, 20)
        while x < 1262:
            w = min(r.randint(*wide), 1279 - x)
            swell = 0.6 + 0.4 * math.sin(x * math.tau / 1280 * 2 + row * 2.1 + 0.4) + 0.22 * math.sin(x * math.tau / 1280 * 7 + row)
            tall = max(16, (low + (high - low) * r.random() ** 1.3) * swell)
            block(p, x, base - tall, w, base, tone + r.uniform(-0.3, 0.3), u, r, 0.17, 0.3, green=0.25, dark=1.5)
            x += w + (r.randint(1, 5) if r.random() < 0.45 else r.randint(12, 46))
    for x in (120, 700, 1010):  # Chimneys of the heating works.
        p.box(x, base - 118, x + 5, base, 2.7); p.box(x + 3, base - 118, x + 5, base, 4.2); p.box(x - 1, base - 118, x + 6, base - 115, 3.4)
    for _ in range(60):
        tree(p, r.randrange(1280), base + 2, r.randint(9, 20), 2.2, r)
    p.rim(1.2, 0.7)
    water(p, base, 330, -0.5)
    for _ in range(34):  # Only the roofs of the lower streets look out of the water.
        x, y = r.randrange(1280), base + 8 + int(r.random() ** 1.6 * 110)
        w = round((10 + (y - base) * 0.4) * r.uniform(0.8, 1.5))
        p.box(x, y - 2 - w // 8, x + w, y, 1.6); p.box(x + w * 0.8, y - 2 - w // 8, x + w, y, 3.4); p.box(x, y - 3 - w // 8, x + w, y - 2 - w // 8, 3.0)
        for i in range(3):
            p.tint(x + i, y + i * 2, x + w - i, y + i * 2 + 1, -1.4)
        if r.random() < 0.5:
            tree(p, x + r.randint(2, w), y - 2 - w // 8, w * 0.6 + 5, 1.9, r)
    for i in range(6):  # A line of pylons wades across.
        x = 90 + i * 213
        pylon(p, x, base - 30 + i % 2 * 6, base + 24, 1.8)
        for dy in (6, 15):
            p.wire(x, base - 30 + i % 2 * 6 + dy, x + 213, base - 30 + (i + 1) % 2 * 6 + dy, 6, 2.0)
    p.save("city_sea")


LIT = (1020, 196)  # Where the one lit window is, in the painting of the middle layer.
CURTAIN = (101, 217)  # And the dark one where a curtain moves sometimes.


def goose(p, x0, x1, cy, s, by):
    """A wild goose as high as four storeys, painted on a house and nearly washed off again."""
    u, v = (p.xs - (x0 + x1) / 2) / s, (p.ys - cy) / s
    body = (u / 0.62) ** 2 + ((v - 0.1 * u) / 0.15) ** 2 < 1
    neck = (np.abs(v + 0.02 - (u + 0.5) * 0.24) < 0.05) & (u < -0.4) & (u > -1.0)
    head = ((u + 1.02) / 0.1) ** 2 + ((v + 0.14) / 0.07) ** 2 < 1
    far_ = (v < 0) & (v > -0.86) & (np.abs(u - 0.02 + v * 0.34) < 0.27 * (1 - np.clip(-v / 0.88, 0, 1) ** 2.2))
    close = (v > 0) & (v < 0.62) & (np.abs(u - 0.1 - v * 0.5) < 0.24 * (1 - np.clip(v / 0.64, 0, 1) ** 2))
    tail = (u > 0.5) & (u < 0.86) & (np.abs(v - 0.07) < (u - 0.4) * 0.3)
    worn = noise(p.w, p.h, 24, 18, 6, 4) > 0.4
    p.t = p.t + ((body | neck | head | far_ | close | tail) & worn & (p.xs >= x0) & (p.xs < x1) & p.a & (p.m == WALL)) * by


def mid():
    p = Plate(1280, 520, 59)
    r, base = p.r, 520
    # x, top, wide, how high a storey is, tone. The gaps between them are as important as they are.
    for x, top, w, u, tone in ((1130, 236, 150, 14, 3.5), (420, 268, 132, 14, 3.6), (640, 190, 74, 13, 3.6), (0, 276, 90, 13, 3.6)):
        block(p, x, top, w, base, tone, u, r, 0.18, 0.0, green=0.5)
    for x, top, w, u, tone, hole, mural in ((66, 128, 116, 16, 2.8, 0, False), (196, 226, 196, 17, 2.7, 1, False), (516, 300, 170, 17, 2.7, 0.0, False),
            (742, 160, 104, 16, 2.8, 1, False), (870, 288, 116, 17, 2.7, 0, False), (970, 152, 126, 17, 2.75, 0, True), (1170, 306, 160, 17, 2.7, 0, False)):
        block(p, x, top, w, base, tone, u, r, 0.2, hole, mural, 0.8)
    goose(p, 66, 158, 300, 50, 1.15)
    goose(p, 970, 1070, 296, 54, 1.0)
    for x, y in (LIT, CURTAIN):
        p.box(x - 1, y - 1, x + 10, y + 12, 0.6)
        p.box(x - 3, y + 12, x + 12, y + 13, 3.8)
    for i in range(7):  # A sign on a roof. The wind has taken all of it but the frame.
        p.line(534 + i * 20, 300, 534 + i * 20, 258, 1.7)
        if i < 6:
            p.line(534 + i * 20, 298, 554 + i * 20, 262, 1.7)
    for y in (258, 278):
        p.box(530, y, 658, y + 2, 1.9)
    p.box(576, 261, 598, 277, 2.6)
    for x, y, tall in ((392, 420, 60), (470, 400, 74), (716, 420, 66), (858, 410, 80), (1128, 420, 70), (300, 440, 50), (600, 430, 56)):
        tree(p, x, 520, 520 - y + tall, 2.1, r)
    for y0, sag, seed in ((236, 13, 0), (244, 15, 2), (330, 12, 4)):  # Overhead wires from roof to roof.
        for i in range(4):
            p.wire(i * 320 + seed, y0, i * 320 + 320 + seed, y0, sag, 1.6)
    p.wire(182, 140, 640, 200, 34, 1.7)
    for i in range(9):  # Washing nobody took in.
        f = 0.2 + i * 0.05
        q = 182 + 458 * f
        p.box(q, 140 + 60 * f + 136 * f * (1 - f) + 1, q + r.randint(3, 6), 140 + 60 * f + 136 * f * (1 - f) + r.randint(5, 9), r.choice([2.2, 3.8, 3.2]))
    p.rim(1.3, 1.0)
    p.save("city_mid")


def near():
    p = Plate(1280, 440, 71)
    r = p.r
    for x, top, w, u in ((30, 232, 190, 34), (372, 268, 150, 30), (690, 214, 214, 33), (1010, 262, 170, 31)):
        block(p, x, top, w, 440, 3.0, u, r, 0.12, 0.0, green=0.0, dark=1.7)
        if (x // 10) % 2:  # Roofs with tiles missing.
            for i in range(26):
                q = x - 6 + i * 1.5
                p.box(q, top - i - 1, x + w + 6 - i * 1.5, top - i, 1.8 + (0.7 if i % 4 == 0 else 0) + (0.8 if i > 23 else 0))
            for _ in range(5):
                q = x + r.randint(20, w - 40)
                p.box(q, top - r.randint(8, 18), q + r.randint(5, 14), top - 5, 0.4)
            p.box(x + w * 0.7, top - 40, x + w * 0.7 + 10, top - 14, 2.4); p.box(x + w * 0.7 - 1, top - 42, x + w * 0.7 + 11, top - 39, 3.4)
    x = 566  # A water tower. The tank came down on one side.
    for s in (-1, 1):
        p.line(x + s * 22, 440, x + s * 15, 214, 1.8, 3)
        p.line(x + s * 7, 440, x + s * 5, 214, 1.6, 2)
    for y in range(230, 440, 34):
        p.line(x - 20, y + 30, x + 18, y, 1.7); p.line(x + 20, y + 30, x - 18, y, 1.7); p.box(x - 20, y, x + 21, y + 2, 1.9)
    for i in range(52):
        k = i / 51 * 2 - 1
        p.box(x + k * 26, 168 + 3 * abs(k) + k * 3, x + k * 26 + 2, 214 + 5 * (1 - k * k) + k * 3, 2.3 + 1.6 * k + (1.0 if k > 0.8 else 0))
    for i in range(16):
        p.box(x - 28 * (1 - i / 17), 168 - i, x + 28 * (1 - i / 17) + 1, 169 - i, 2.0 + (0.8 if i % 5 == 0 else 0))
    p.box(x - 28, 186, x + 29, 188, 1.4); p.box(x - 28, 204, x + 29, 206, 1.4)
    for x, tall, kind in ((262, 186, 0), (296, 150, 1), (340, 128, 1), (560, 90, 0), (640, 170, 1), (664, 140, 1), (940, 200, 0), (984, 132, 1), (1206, 190, 0), (1240, 146, 1), (1262, 118, 1)):
        tree(p, x, 440, tall, 2.4, r, poplar=bool(kind))
    for x in (238, 536, 922, 1194):  # Lamps that will never be lit again.
        p.box(x, 246, x + 3, 440, 1.6)
        p.line(x + 1, 246, x + 24, 238, 1.6, 3)
        p.box(x + 20, 236, x + 36, 241, 3.2); p.box(x + 21, 241, x + 35, 242, 1.0)
    for x0, x1 in ((239, 537), (537, 923), (923, 1195), (1195, 1519)):
        p.wire(x0, 256, x1, 256, 20, 1.2)
        p.wire(x0, 262, x1, 262, 23, 1.2)
    p.rim(1.3, 0.9)
    p.save("city_near")


def big_wheel():
    """The same wheel from the playground, where it stands right behind the houses."""
    s, seats, frames, rad = 131, 16, 8, 58
    p = Plate(s * frames, s + 10, 3)
    for f in range(frames):
        cx, cy = f * s + s // 2, s // 2
        for i in range(seats):
            a = (i + f / frames) * math.tau / seats
            b = a + math.tau / seats
            for k, t in ((1.0, 3), (0.94, 2.4), (0.5, 2.4)):
                p.line(cx + math.cos(a) * rad * k, cy + math.sin(a) * rad * k, cx + math.cos(b) * rad * k, cy + math.sin(b) * rad * k, t)
            p.line(cx, cy, cx + math.cos(a) * rad, cy + math.sin(a) * rad, 2.4)
            p.line(cx + math.cos(a) * rad * 0.5, cy + math.sin(a) * rad * 0.5, cx + math.cos(b) * rad * 0.94, cy + math.sin(b) * rad * 0.94, 2.4)
        for i in range(seats):
            a = (i + f / frames) * math.tau / seats
            x, y = round(cx + math.cos(a) * rad), round(cy + math.sin(a) * rad)
            p.line(x, y, x, y + 3, 2)
            p.box(x - 3, y + 3, x + 4, y + 4, 3)  # A little roof, and the seat under it.
            p.box(x - 3, y + 6, x + 4, y + 9, 3)
            p.dot(x - 3, y + 5, 3)
            p.dot(x + 3, y + 5, 3)
        for d in (-1, 1):
            p.line(cx, cy, cx + d * 26, s + 9, 2.2, 2)
            p.line(cx, cy + 34, cx + d * 13, s + 9, 2.2)
        p.box(cx - 3, cy - 3, cx + 4, cy + 4, 3)
    out = np.zeros((p.h, p.w, 4), np.uint8)
    out[p.a] = 255
    Image.fromarray(out).save(os.path.join(OUT, "sky_wheel_big.png"), optimize=True)


def yard():
    """Behind the playground: poplars, a row of garages, and the end of a block."""
    p = Plate(1280, 440, 83)
    r = p.r
    block(p, 60, 196, 170, 440, 3.0, 33, r, 0.14, 0.0, green=0.0, dark=1.7)
    block(p, 840, 228, 210, 440, 3.0, 32, r, 0.12, 0.0, green=0.0, dark=1.7)
    for i in range(8):  # Garages. Two doors are open, and nothing is inside.
        x = 330 + i * 44
        p.box(x, 330, x + 44, 440, 2.6)
        p.box(x - 1, 326, x + 45, 330, 3.5)
        p.box(x + 5, 342, x + 39, 440, 0.6 if i in (2, 5) else 2.0)
        for y in range(346, 440, 7):
            if i not in (2, 5):
                p.box(x + 5, y, x + 39, y + 1, 1.3)
    p.line(330 + 2 * 44 + 5, 342, 330 + 2 * 44 - 12, 440, 2.4, 3)
    for i in range(5):
        p.box(362 + i * 60 + r.randint(0, 20), 320 - r.randint(0, 5), 386 + i * 60, 326, 2.2, LEAF)
    for x, tall in ((22, 250), (262, 300), (290, 262), (316, 316), (700, 280), (728, 330), (760, 296), (790, 258), (1086, 312), (1112, 270), (1240, 296)):
        tree(p, x, 440, tall, 2.3, r, poplar=True)
    tree(p, 548, 440, 210, 2.3, r)
    tree(p, 1176, 440, 190, 2.3, r)
    for x in (238, 640, 1064):
        p.box(x, 246, x + 3, 440, 1.6)
        p.line(x + 1, 246, x - 22, 238, 1.6, 3)
        p.box(x - 34, 236, x - 18, 241, 3.2)
    for x0, x1 in ((239, 641), (641, 1065), (1065, 1519)):
        p.wire(x0, 256, x1, 256, 24, 1.2)
        p.wire(x0, 262, x1, 262, 28, 1.2)
    p.rim(1.3, 0.9)
    p.save("city_yard")


def stop():
    """The road out of the city went over this river. Most of the bridge still hangs from its own
    cables. On the far left is the last of the city, with one light in it."""
    p = Plate(1280, 320, 97)
    r, base = p.r, 150
    hills = noise(1280, 320, 210, 300, 12, 4)[0]
    for x in range(1280):
        p.box(x, base - 6 - hills[x] * 26, x + 1, base, 4.4)
        p.box(x, base - 2 - noise_line(x) * 9, x + 1, base, 3.8)
    x = 4
    while x < 470:  # The houses get lower and fewer, and then there are none.
        f = x / 470
        w = r.randint(16, 34)
        block(p, x, base - (18 + 74 * (1 - f) ** 1.2 * r.uniform(0.5, 1.0)), w, base, 3.4 + r.uniform(-0.4, 0.3), 6, r, 0.2, 0.25, green=0.2, dark=1.3)
        x += w + r.randint(0, int(6 + 60 * f))
    p.box(216, 74, 246, base, 3.0); block(p, 214, 74, 34, base, 3.0, 7, r, 0.2, 0.0, green=0.0, dark=1.5)
    for i in range(7):  # Pylons that walk away to the edge of the world.
        f = i / 6
        tall = 66 * (1 - f) + 12
        pylon(p, 1240 - 330 * f ** 0.7, base + 4 - tall, base + 2, 2.4 + f * 1.4)
    p.rim(1.2, 0.7)
    water(p, base, 320, 0.2, 0.7)
    # The bridge. Two towers with their cables spread like wings.
    deck, foot = 112, 176
    for cx, left, right in ((560, 168, 150), (930, 60, 176)):
        for s in (-1, 1):  # An A of concrete.
            p.line(cx + s * 13, foot + 6, cx + s * 2, 4, 2.0, 5)
        p.box(cx - 6, 58, cx + 7, 62, 2.0)
        p.box(cx - 3, 0, cx + 4, 8, 2.2)
        p.box(cx - 24, foot, cx + 25, foot + 9, 1.8); p.box(cx - 24, foot, cx + 25, foot + 1, 3.6)
        for s, long in ((-1, left), (1, right)):
            for i in range(9):
                q = (i + 1) * 20
                if q <= long:
                    p.line(cx, 10 + i * 3, cx + s * q, deck, 2.6)
                else:  # Nothing hangs from this one any more.
                    p.wire(min(cx, cx + s * (12 + i * 3)), 10 + i * 3 if s > 0 else deck - 20 + i * 8, max(cx, cx + s * (12 + i * 3)), deck - 20 + i * 8 if s > 0 else 10 + i * 3, 4, 2.4)
            x0, x1 = (cx - long, cx) if s < 0 else (cx, cx + long)
            p.box(x0, deck, x1, deck + 5, 2.2); p.box(x0, deck, x1, deck + 1, 4.4); p.box(x0, deck + 5, x1, deck + 7, 1.4)
            for q in range(int(x0), int(x1), 4):
                p.dot(q, deck - 2, 2.6)
            p.box(x0, deck - 3, x1, deck - 2, 2.6)
            e = x0 if s < 0 else x1
            for i in range(7):  # Torn steel at the end.
                p.line(e, deck + i % 6, e + s * r.randint(3, 11), deck + i % 6 + r.randint(1, 10), 2.0)
    for cx in (60, 178, 296, 392):  # The road that leads up to it, on its legs.
        p.box(cx - 4, deck + 7, cx + 5, foot + 4, 2.0); p.box(cx + 3, deck + 7, cx + 5, foot + 4, 3.6); p.box(cx - 9, deck + 6, cx + 10, deck + 10, 1.8)
    p.box(0, deck, 393, deck + 6, 2.2); p.box(0, deck, 393, deck + 1, 4.4); p.box(0, deck - 3, 393, deck - 2, 2.6)
    for x in range(20, 372, 1):  # A queue of cars and buses that never got across.
        if x % 17 == 0:
            w = r.choice([7, 8, 9, 15])
            p.box(x, deck - (7 if w == 15 else 4), x + w, deck, 1.8); p.box(x + 1, deck - (6 if w == 15 else 5), x + w - 2, deck - (4 if w == 15 else 4), 3.4)
    for i in range(66):  # One piece slid down and leans in the water.
        p.box(720 + i, 124 + i * 0.78, 721 + i, 131 + i * 0.78, 2.0); p.dot(720 + i, 124 + i * 0.78, 4.2)
    for cx in (1180, 1262):
        p.box(cx - 4, deck + 7, cx + 5, foot + 4, 2.0); p.box(cx + 3, deck + 7, cx + 5, foot + 4, 3.6)
    p.box(1150, deck, 1280, deck + 6, 2.2); p.box(1150, deck, 1280, deck + 1, 4.4); p.box(1150, deck - 3, 1280, deck - 2, 2.6)
    # Its reflection, broken by the current, and the banks.
    for y in range(foot + 10, 306):
        src = int(foot + 8 - (y - foot - 10) * 1.3)
        if src < 0:
            break
        there = (p.m[src] == WALL) & p.a[src] & (p.t[src] < 3.2) & (np.arange(1280) > 0)
        there &= np.arange(1280) % 1280 > 480 if src > base else np.ones(1280, bool)
        p.t[y] = np.where(there & (p.ys[src] < base), p.t[y] - 0.9, p.t[y])
    for x, y, long in ((0, 196, 330), (420, 214, 150), (640, 262, 260), (1020, 200, 210), (930, 238, 120)):
        for i in range(long):
            up = (4 + (y - 190) * 0.09) * math.sin(i / long * math.pi) + r.uniform(0, 1.4)
            p.box(x + i, y - up, x + i + 1, y + up * 0.7 + 2, 1.9 - (y - 190) * 0.006)
        for _ in range(long // 5):
            q = x + r.uniform(0.08, 0.92) * long
            p.line(q, y, q + r.uniform(-3, 4), y - r.uniform(4, 11), 1.6)
        if long > 200:
            for _ in range(3):
                tree(p, x + r.randint(20, long - 20), y - 1, r.randint(16, 30), 1.8, r, r.random() < 0.6)
    p.save("city_stop")


def noise_line(x):
    return 0.5 + 0.3 * math.sin(x * math.tau / 1280 * 5) + 0.2 * math.sin(x * math.tau / 1280 * 13 + 1)


def verge():
    """The edge of the road out of the city: crash barriers, leaning poles and a lot of nothing."""
    p = Plate(1280, 300, 89)
    r = p.r
    for x, lean in ((90, 0.03), (410, -0.05), (730, 0.02), (1050, 0.09)):  # Telegraph poles.
        p.line(x + lean * 230, 60, x, 300, 1.8, 4)
        p.line(x + lean * 220 - 15, 70 + lean * 40, x + lean * 220 + 15, 70 - lean * 40, 1.8, 2)
        p.line(x + lean * 212 - 11, 80 + lean * 40, x + lean * 212 + 11, 80 - lean * 40, 1.8, 2)
    for x0, y0, x1, y1, sag in ((104, 66, 388, 74, 26), (394, 74, 742, 64, 34), (748, 64, 1078, 70, 30), (1082, 70, 1360, 66, 24), (88, 70, 372, 72, 34), (420, 74, 728, 72, 92)):
        p.wire(x0, y0, x1, y1, sag, 1.4)
    for x in range(0, 1280, 40):  # The barrier, with one long gap.
        if 560 < x < 690:
            continue
        p.box(x + 8, 236, x + 12, 300, 1.8)
        p.box(x, 230, x + 40, 233, 3.4); p.box(x, 233, x + 40, 239, 2.2); p.box(x, 239, x + 40, 241, 1.2)
    p.line(560, 234, 600, 262, 2.4, 4)
    for _ in range(900):
        x = r.gauss(r.choice([40, 220, 480, 640, 860, 980, 1200]), 70)
        tall, lean = r.uniform(12, 52), r.uniform(-8, 10)
        for i in range(int(tall)):
            f = i / tall
            p.box(x + lean * f * f, 299 - i, x + lean * f * f + 1, 300 - i, 1.8 + f * 1.4, LEAF)
    p.rim(0.8, 0.5)
    p.save("city_verge")


# --------------------------------------------------------------------------- close to the camera
INK = ((11, 16, 28), (19, 26, 40))


def dark(p, name):
    """Things right in front of the camera are only shapes, so they need no light."""
    out = np.zeros((p.h, p.w, 4), np.uint8)
    out[p.a] = INK[0] + (255,)
    out[p.a & (p.t > 1), :3] = INK[1]
    Image.fromarray(out).save(os.path.join(OUT, name + ".png"), optimize=True)


def fore():
    """Branches, a wire that came down, and the lamp it carried."""
    p = Plate(1280, 190, 41)
    r = p.r
    for x, y, a in ((-10, 40, 0.15), (900, -8, 1.9), (1290, 56, math.pi - 0.2)):
        tips = []
        twig(p, x, y, a, 60, 9, 0, r, 6, tips)
        for tx, ty in tips:
            for _ in range(r.randint(0, 5)):  # The last leaves, each one a slanted stroke.
                q, b, s = r.uniform(0, 11), r.uniform(0, math.tau), r.randint(3, 6)
                for i in range(s):
                    p.box(tx + math.cos(b) * q + i, ty + math.sin(b) * q + i * 0.6, tx + math.cos(b) * q + i + 2, ty + math.sin(b) * q + i * 0.6 + 2 - (i in (0, s - 1)), r.choice([0, 0, 2]))
    p.wire(330, -20, 640, -14, 62, 0)
    p.wire(330, -22, 640, -30, 88, 0)
    p.line(470, 40, 470, 78, 0)
    for i in range(13):  # An enamel lamp shade, seen from below.
        p.box(470 - 3 - i * 1.3, 78 + i, 471 + 3 + i * 1.3, 79 + i, 2 if i < 11 else 0)
    p.box(466, 91, 475, 96, 0)
    dark(p, "city_fore")


def fore_low():
    """Weeds and railings at the lower edge, where there is only ground to see."""
    p = Plate(1280, 74, 43)
    r = p.r
    for x0, long in ((60, 190), (700, 150), (1080, 120)):  # Railings, bent here and there.
        for x in range(x0, x0 + long, 13):
            lean = r.uniform(-2, 2) if r.random() < 0.8 else r.uniform(-9, 9)
            p.line(x, 74, x + lean, 18, 0, 3)
            p.box(x + lean - 2, 14, x + lean + 2, 18, 0)
        p.box(x0 - 4, 26, x0 + long - 6, 30, 0)
        p.box(x0 - 4, 56, x0 + long - 6, 60, 0)
    for _ in range(330):
        x = r.gauss(r.choice([20, 300, 420, 610, 920, 1010, 1230]), 44)
        tall, lean = r.uniform(10, 50) * r.uniform(0.6, 1.0), r.uniform(-12, 14)
        for i in range(int(tall)):
            f = i / tall
            p.box(x + lean * f * f, 74 - i, x + lean * f * f + (2 if f < 0.6 else 1), 75 - i, 0 if r.random() < 0.8 else 2)
        if tall > 36 and r.random() < 0.6:  # Seed heads.
            for i in range(7):
                p.box(x + lean - 1 + r.randint(-1, 1), 74 - tall + i, x + lean + 2, 75 - tall + i, 0)
    dark(p, "city_fore_low")


# --------------------------------------------------------------------------- small things
BITS = 12  ## Every little picture sits in a cell of this many pixels.


def bits():
    """Leaves, birds, bats, seeds and rain, all in one picture, white. The shader gives them colour.
    Rows: leaf, small bird, big bird, bat, then dust, seed and glow, then rain in three sizes."""
    w, h = BITS * 8, BITS * 5 + 24
    a = np.zeros((h, w, 4), np.uint8)
    a[..., :3] = 255

    def dot(cx, cy, x, y, alpha=255):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < BITS and 0 <= y < BITS:
            a[cy * BITS + y, cx * BITS + x, 3] = max(a[cy * BITS + y, cx * BITS + x, 3], alpha)

    def line(cx, cy, x0, y0, x1, y1):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for i in range(n + 1):
            dot(cx, cy, x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n)
    for f in range(8):
        turn = f / 8 * math.pi  # A leaf that tumbles.
        thin = 0.35 + 0.65 * abs(math.cos(f / 8 * math.tau))
        for y in range(BITS):
            for x in range(BITS):
                u, v = x - 5.5, y - 5.5
                p, q = u * math.cos(turn) + v * math.sin(turn), -u * math.sin(turn) + v * math.cos(turn)
                if (p / 2.9) ** 2 + (q / (1.7 * thin)) ** 2 < 1:
                    dot(f, 0, x, y)
        up = math.sin(f / 8 * math.tau)
        line(f, 1, 4, 6, 7, 6)  # Small bird: a body and two wings.
        line(f, 1, 5, 6, 3 + abs(up) * 0.8, 6 - up * 3)
        line(f, 1, 6, 6, 8, 6 - up * 2.4)
        for s, reach in ((-1, 5), (1, 5)):  # Big bird: long wings with an elbow.
            line(f, 2, 5.5, 6, 5.5 + s * 2.4, 6 - up * 2.2)
            line(f, 2, 5.5 + s * 2.4, 6 - up * 2.2, 5.5 + s * reach, 6 - up * 1.1 + 1)
        line(f, 2, 4, 6, 8, 6)
        line(f, 2, 5, 7, 6, 7)
        for s in (-1, 1):  # Bat: the wing hangs in points.
            line(f, 3, 5.5, 5, 5.5 + s * 4, 4 - up * 2.4)
            for q in (1.3, 2.6, 4):
                line(f, 3, 5.5 + s * q, 5 - (1 + up * 2.4) * q / 4, 5.5 + s * q, 6.4 - (1 + up * 1.6) * q / 4)
        line(f, 3, 5, 5, 5, 7)
        line(f, 3, 6, 5, 6, 7)
    dot(0, 4, 5, 5)
    for x, y in ((5, 5), (6, 5), (5, 6), (6, 6)):
        dot(1, 4, x, y)
    for x, y, alpha in ((5, 8, 230), (5, 7, 110), (6, 6, 90), (4, 4, 150), (6, 4, 170), (8, 5, 130), (7, 4, 90), (5, 5, 70), (3, 5, 110)):  # A seed under its fluff.
        dot(2, 4, x, y, alpha)
    for y in range(BITS):
        for x in range(BITS):
            d = math.hypot(x - 5.5, y - 5.5)
            if d < 5.6:
                dot(3, 4, x, y, int(150 * (1 - d / 5.6)) // 30 * 30 + 12)
    for x, y in ((5, 5), (6, 5), (5, 6), (6, 6)):
        dot(3, 4, x, y)
    for c, long in ((0, 22), (1, 14), (2, 8)):
        for i in range(long):
            y, x = BITS * 5 + 23 - i, c * 16 + 2 + round(i * 0.45)
            a[y, x, 3] = 255 if i < long * 0.7 else 150
    Image.fromarray(a).save(os.path.join(OUT, "sky_bits.png"), optimize=True)


STEPS = {}


def step(f):
    STEPS[f.__name__] = f
    return f


for f in (air, clouds, stars, plant, wheel, far, sea, mid, near, yard, stop, verge, big_wheel, fore, fore_low, bits):
    step(f)

if __name__ == "__main__":
    for name in sys.argv[1:] or STEPS:
        STEPS[name]()
    print("Wrote the sky art to", os.path.normpath(OUT))

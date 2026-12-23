"""Paints The Good Boy and his bus stop.

Run from the project folder:  python3 tools/make_dog_art.py
Needs Pillow and numpy.

He is not painted in colours. Every part of him holds how light it is (red), what it is made of (green)
and how grey it has gone (blue). The game bends the parts into a pose first, and shaders/dog.gdshader
then turns them into dithered pixels. That way he looks painted by hand in any pose.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

from make_art import OUT, bayer, noise, rgb, save
from make_city_art import ID, thing

SS = 4  # He is painted four times as big.
# Palettes from dark to light. Their order is the number in the green channel.
COATS = {
    "gold": ["#23151b", "#432820", "#6b4427", "#94652f", "#ba8c42", "#d7ae67", "#edcf98", "#f8e6c4"],
    "nose": ["#0d0c12", "#17151d", "#24212b", "#35313c", "#4c4853", "#6b6771", "#918d95", "#c4c0c4"],
    "leather": ["#0f1a26", "#182a3a", "#23404f", "#315a68", "#457682", "#62949b", "#8ab4b4", "#b9d3cb"],
    "iron": ["#17121a", "#2c2024", "#4a322b", "#6e4a34", "#946844", "#b98f63", "#d9bd94", "#f4e6c4"],
    "tongue": ["#2c141c", "#4a2029", "#6f323a", "#95494d", "#b56563", "#cb837c", "#dfa59a", "#f0c8bb"],
    "rubber": ["#0b0d14", "#131720", "#1d232e", "#29313e", "#394352", "#4f5a68", "#6b7581", "#949ca2"],
}
GREY = ["#201d28", "#3a353f", "#5a535a", "#7e7575", "#a39991", "#c3b9ab", "#ddd4c4", "#efe8da"]
MATS = list(COATS)


class Coat:
    """One part of him: round shapes first, then the light on them, then locks of fur laid like shingles."""

    def __init__(self, w, h, seed=1):
        self.w, self.h = w, h
        self.ys, self.xs = (np.mgrid[0:h * SS, 0:w * SS] + 0.5) / SS
        self.z = np.full((h * SS, w * SS), -1.0)
        self.mat = np.zeros((h * SS, w * SS), int)
        self.r = random.Random(seed)
        self.mask = Image.new("L", (w * SS, h * SS))
        self.tone = None
        self.age = np.zeros((h * SS, w * SS))
        self.lit = None

    def blob(self, x, y, rx, ry, turn=0.0, tall=None, power=2.0):
        c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        dx, dy = self.xs - x, self.ys - y
        u, v = (dx * c + dy * s) / rx, (-dx * s + dy * c) / ry
        d = 1 - (np.abs(u) ** power + np.abs(v) ** power)
        tall = min(rx, ry) if tall is None else tall
        self.z = np.maximum(self.z, np.where(d > 0, tall * np.sqrt(np.clip(d, 0, 1)), -1))
        return self

    def limb(self, x0, y0, r0, x1, y1, r1):
        dx, dy = x1 - x0, y1 - y0
        k = np.clip(((self.xs - x0) * dx + (self.ys - y0) * dy) / (dx * dx + dy * dy), 0, 1)
        r = r0 + (r1 - r0) * k
        d = r * r - (self.xs - x0 - dx * k) ** 2 - (self.ys - y0 - dy * k) ** 2
        self.z = np.maximum(self.z, np.where(d > 0, np.sqrt(np.clip(d, 0, None)), -1))
        return self

    def light(self, soft=1.6, base=0.2, strength=0.62, side=0.22):
        """Light from above, a little from the front. Undersides fall off into shadow."""
        inside = self.z >= 0
        z = np.where(inside, self.z, 0)
        z = blur(z, soft * SS)
        gy, gx = np.gradient(z * SS)
        n = np.sqrt(gx ** 2 + gy ** 2 + 0.55)
        dot = (gy * 0.9 - gx * side + 0.42 * 0.74) / n
        self.lit = base + strength * np.clip(dot + 0.32, 0, 1.3) / 1.3
        self.tone = Image.fromarray(self.lit.astype(np.float32), "F")
        self.mask = Image.fromarray((inside * 255).astype(np.uint8))
        self.pen, self.pen_mask = ImageDraw.Draw(self.tone), ImageDraw.Draw(self.mask)
        return self

    def at(self, a, x, y):
        return float(a[int(np.clip(y * SS, 0, a.shape[0] - 1)), int(np.clip(x * SS, 0, a.shape[1] - 1))])

    def lock(self, x, y, angle, long, wide, tone, curl=0.0, spill=False, deep=0.12):
        """One lock of hair: a leaf with a lit back and a dark edge below it."""
        pts, n = [], 5
        px, py, a = x, y, angle
        line = [(px, py)]
        for _ in range(n):
            a += curl / n
            px += math.cos(a) * long / n
            py += math.sin(a) * long / n
            line.append((px, py))
        def leaf(scale, off):
            left, right = [], []
            for i, (qx, qy) in enumerate(line):
                f = i / n
                half = wide * 0.5 * scale * (math.sin(min(1.0, f * 1.5 + 0.3) * math.pi / 2) if f < 0.5 else (1 - f) * 2 * 0.98 + 0.02)
                b = angle + curl * f
                nx, ny = -math.sin(b), math.cos(b)
                left.append(((qx + nx * half + off[0]) * SS, (qy + ny * half + off[1]) * SS))
                right.append(((qx - nx * half + off[0]) * SS, (qy - ny * half + off[1]) * SS))
            return left + right[::-1]
        whole = leaf(1.0, (0, 0))
        self.pen.polygon(whole, fill=tone - deep)
        self.pen.polygon(leaf(0.66, (0.1, -0.24)), fill=tone)
        if spill:
            self.pen_mask.polygon(whole, fill=255)

    def fur(self, count, flow, long, wide, vary=0.06, where=None, curl=0.0, spill=False, order=None, lift=0.0, deep=0.12):
        """Covers him in locks. flow(x, y) is the way the hair grows, in degrees."""
        inside = np.array(self.mask) > 0
        spots = []
        tries = 0
        while len(spots) < count and tries < count * 30:
            tries += 1
            x, y = self.r.uniform(0, self.w), self.r.uniform(0, self.h)
            if inside[min(int(y * SS), inside.shape[0] - 1), min(int(x * SS), inside.shape[1] - 1)] and (where is None or where(x, y)):
                spots.append((x, y))
        spots.sort(key=order or (lambda p: math.cos(math.radians(flow(*p))) * -p[0] + math.sin(math.radians(flow(*p))) * -p[1]))
        for x, y in spots:
            a = math.radians(flow(x, y) + self.r.uniform(-13, 13))
            ln = (long(x, y) if callable(long) else long) * self.r.uniform(0.7, 1.25)
            self.lock(x, y, a, ln, wide * self.r.uniform(0.75, 1.25), self.at(self.lit, x, y) + lift + self.r.uniform(-vary, vary), curl * self.r.uniform(0.2, 1.6), spill, deep)
        return self

    def fringe(self, line, angle, long, wide, step=1.6, vary=0.06, curl=0.0, lift=0.0, rows=1, deep=0.14):
        """Long hair hanging from a line, over the edge of him."""
        for row in range(rows):
            for (x0, y0), (x1, y1) in zip(line, line[1:]):
                n = max(1, int(math.hypot(x1 - x0, y1 - y0) / step))
                for i in range(n):
                    f = (i + self.r.random()) / n
                    x, y = x0 + (x1 - x0) * f, y0 + (y1 - y0) * f - row * 2.5
                    a = angle(x, y) if callable(angle) else angle
                    ln = (long(x, y) if callable(long) else long) * self.r.uniform(0.6, 1.2)
                    self.lock(x, y, math.radians(a + self.r.uniform(-14, 14)), ln, wide * self.r.uniform(0.7, 1.3), max(0.12, self.at(self.lit, x, y)) + lift + row * 0.05 + self.r.uniform(-vary, vary), curl * self.r.uniform(0.3, 1.5), True, deep)
        return self

    def paint(self, where, mat, tone=None, add=0.0, age=None):
        """Something that isn't fur: a nose, a claw."""
        t = np.array(self.tone)
        self.mat[where] = MATS.index(mat)
        if tone is not None:
            t[where] = tone if np.isscalar(tone) else tone[where]
        t[where] += add
        self.tone = Image.fromarray(t.astype(np.float32), "F")
        m = np.array(self.mask)
        m[where] = 255
        self.mask = Image.fromarray(m)
        self.pen, self.pen_mask = ImageDraw.Draw(self.tone), ImageDraw.Draw(self.mask)
        if age is not None:
            self.age[where] = age
        return self

    def shade(self, f):
        """Changes how light it is everywhere, by a picture of the same size."""
        self.tone = Image.fromarray((np.array(self.tone) + f).astype(np.float32), "F")
        self.pen = ImageDraw.Draw(self.tone)
        return self

    def grey(self, f):
        self.age = np.clip(np.maximum(self.age, f), 0, 1)
        return self

    def save(self, name):
        def small(a):
            return a.reshape(self.h, SS, self.w, SS).mean((1, 3))
        m = (np.array(self.mask) > 0).astype(float)
        cover = small(m)
        tone = small(np.array(self.tone) * m) / np.maximum(cover, 0.001)
        age = small(self.age * m) / np.maximum(cover, 0.001)
        votes = np.stack([small((self.mat == i) * m) for i in range(len(MATS))])
        mat = votes.argmax(0)
        out = np.zeros((self.h, self.w, 4), np.uint8)
        out[..., 0] = np.clip(tone * 200, 0, 255)
        out[..., 1] = mat * 16
        out[..., 2] = np.clip(age * 255, 0, 255)
        out[..., 3] = (cover > 0.45) * 255
        out[cover <= 0.45] = 0
        img = Image.fromarray(out)
        save(img, name)
        return img


def blur(a, sigma):
    n = int(sigma * 3) | 1
    k = np.exp(-np.arange(-n, n + 1) ** 2 / (2 * sigma ** 2))
    k /= k.sum()
    a = np.apply_along_axis(lambda v: np.convolve(v, k, "same"), 0, a)
    return np.apply_along_axis(lambda v: np.convolve(v, k, "same"), 1, a)


def seen(img):
    """What the shader makes of a part, for looking at it here."""
    a = np.array(img).astype(float)
    h, w = a.shape[:2]
    v = a[..., 0] / 200 * 7
    i = np.clip(np.floor(v + (bayer(h, w) - 0.5) * 0.55 + 0.5), 0, 7).astype(int)
    pal = np.array([[rgb(c) for c in COATS[m]] for m in MATS])
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = pal[(a[..., 1] / 16).astype(int), i]
    old = (a[..., 2] / 255 > bayer(h, w) * 0.9 + 0.05) & (a[..., 1] == 0)
    out[old, :3] = np.array([rgb(c) for c in GREY])[i[old]]
    out[..., 3] = a[..., 3]
    return Image.fromarray(out)


# --------------------------------------------------------------------------- the dog
def torso():
    c = Coat(132, 84, 3)
    c.blob(25, 34, 22, 21).blob(52, 32, 30, 18).blob(82, 37, 32, 24).blob(102, 38, 22, 24).blob(66, 25, 46, 10)
    c.light(2.6, 0.2, 0.6)
    flow = lambda x, y: 180 - 24 - (y - 20) * 0.9 - max(0, x - 96) * 0.4
    c.fur(900, flow, lambda x, y: 6 + max(0, y - 34) * 0.12, 2.7, 0.07, curl=-0.3)
    c.fringe([(30, 46), (56, 47), (74, 55), (92, 58), (112, 52)], lambda x, y: 112 - (x - 70) * 0.12, lambda x, y: 9 + 8 * math.exp(-((x - 88) / 24) ** 2), 3.4, 1.5, curl=0.5, rows=3, lift=-0.02)
    c.fringe([(118, 28), (121, 40), (116, 52)], 78, 12, 3.6, 1.5, curl=0.5, rows=2, lift=0.05)
    # A dark saddle of older, coarser hair, and dust on his back.
    c.shade(-0.05 * np.exp(-((c.ys - 26) / 9) ** 2) * (noise(132 * SS, 84 * SS, 90, 60, 3)[:84 * SS, :132 * SS] > 0.5))
    c.grey(np.clip(0.34 - (c.ys - 12) / 60, 0, 0.3) * (noise(132 * SS, 84 * SS, 60, 40, 7)[:84 * SS, :132 * SS] * 1.4))
    return c.save("dog_torso")


def neck():
    """From the shoulders on the left to the skull on the right. His throat is below."""
    c = Coat(60, 62, 5)
    c.blob(14, 30, 26, 23).blob(34, 29, 24, 18).blob(50, 28, 13, 15)
    c.light(2.6, 0.22, 0.6)
    flow = lambda x, y: 180 - 26 - (y - 16) * 1.25
    c.fur(420, flow, lambda x, y: 8 + max(0, y - 26) * 0.18, 3.2, 0.08, curl=-0.4)
    c.fringe([(4, 47), (20, 47), (38, 43), (52, 40)], lambda x, y: 104, 13, 3.8, 1.5, curl=0.6, rows=3, lift=0.04)
    c.grey(np.clip((c.xs - 30) / 40, 0, 0.6) * np.clip((c.ys - 20) / 20, 0.15, 1))
    return c.save("dog_neck")


def head():
    """From the side, looking right. It hangs from (13, 22)."""
    c = Coat(64, 52, 7)
    c.blob(22, 20, 17, 15).blob(18, 27, 14, 13).limb(30, 24, 11, 48, 27, 7.6).blob(48, 25.5, 8.5, 6.4).blob(28, 14.5, 10, 7).blob(26, 30, 12, 9)
    c.light(1.7, 0.24, 0.6, 0.12)
    flow = lambda x, y: 180 - 10 - max(0, y - 22) * 2.2 + (12 if y < 14 else 0)
    c.fur(330, flow, lambda x, y: 5.5 - max(0, x - 30) * 0.12, 2.2, 0.05, curl=-0.3)
    c.fringe([(8, 34), (18, 39), (28, 39)], 116, 8, 3.2, 1.6, curl=0.5, rows=2, lift=0.12)
    c.shade(0.1 * np.clip((c.ys - 34) / 6, 0, 1))
    X, Y = c.xs, c.ys
    # The frost of thirty years: his muzzle, his cheeks, and rings around his eyes.
    frost = np.clip((X - 24) / 10, 0, 1) * np.clip((Y - 13) / 7, 0, 1)
    frost = np.maximum(frost, 1.1 - np.hypot((X - 33) / 8, (Y - 17) / 6.5))
    frost = np.maximum(frost, np.clip((Y - 28) / 8, 0, 1) * 0.9)
    frost = np.maximum(frost, 0.62 * np.clip((25 - Y) / 14, 0, 1))
    c.grey(np.clip(frost, 0, 1))
    c.shade(0.07 * np.clip((X - 26) / 12, 0, 1) - 0.13 * np.exp(-((X - 30.5) / 3.4) ** 2 - ((Y - 21.5) / 2.4) ** 2))
    c.shade(-0.12 * np.exp(-((X - 21 - (Y - 16) * 0.2) / 3) ** 2) * (Y > 12) * (Y < 30))  # Where the ear lies.
    # His mouth: a long line that turns down at the back.
    lip = 31.2 + np.where(X > 44, (X - 44) ** 2 * -0.05, 0) + np.where(X < 36, (36 - X) * 0.14, 0)
    c.paint((np.abs(Y - lip) < 0.6) & (X > 31) & (X < 53), "nose", 0.2)
    c.shade(-0.14 * ((Y > lip) & (Y < lip + 3) & (X > 30)))
    for x, y in ((43, 26.6), (46.4, 28), (43.6, 29)):  # Whisker spots.
        c.shade(-0.2 * (np.hypot(X - x, Y - y) < 0.55))
    nose = (np.hypot((X - 54.2) / 4.3, (Y - 21.6) / 3.7) < 1)
    c.paint(nose, "nose", 0.36 + (22.5 - Y) * 0.05)
    c.paint(np.hypot((X - 53.2) / 1.7, (Y - 19.6) / 0.8) < 1, "nose", 0.86)
    c.paint(np.hypot((X - 56) / 1.3, (Y - 22.6) / 0.9) < 1, "nose", 0.05)
    return c.save("dog_head")


def jaw():
    """Hinged at (4, 5)."""
    c = Coat(36, 18, 8)
    c.limb(5, 6, 5, 27, 6, 3.6)
    c.light(1.2, 0.2, 0.5, 0.1)
    c.fur(80, lambda x, y: 150, 5, 2.2, 0.05)
    c.fringe([(6, 9), (16, 9), (26, 8)], 112, 6, 2.6, 1.5, curl=0.4)
    c.grey(np.ones_like(c.xs))
    c.paint((c.ys < 3.6) & (c.ys > 1.6) & (c.xs > 6) & (c.xs < 28), "tongue", 0.42 + (c.xs - 6) * 0.008)
    c.paint((c.ys < 2.9) & (c.ys > 0.6) & (np.abs(c.xs - 27) < 0.8), "nose", 0.95)
    return c.save("dog_jaw")


def ear():
    """Hangs from (11, 4)."""
    c = Coat(24, 38, 9)
    c.blob(11, 12, 8.6, 10).blob(11.5, 21, 7.6, 10)
    c.light(1.6, 0.16, 0.5, 0.2)
    c.fur(120, lambda x, y: 96 - (x - 11) * 3, 8, 2.8, 0.07, curl=0.3)
    c.fringe([(5, 24), (11, 29), (17, 24)], lambda x, y: 94 - (x - 11) * 2.4, 8, 3, 1.3, curl=0.4, rows=2)
    c.shade(-0.05 * np.ones_like(c.xs))
    c.grey(np.clip((c.ys - 22) / 26, 0, 0.35))
    return c.save("dog_ear")


def face():
    """Looking at you. It hangs from (28, 24), and tilts."""
    c = Coat(56, 56, 11)
    c.blob(28, 21, 18, 16).blob(28, 30, 16.5, 12).blob(28, 12, 13, 7).blob(28, 33.5, 12, 9.6, tall=17)
    c.light(1.7, 0.27, 0.58, 0.1)
    c.fur(330, lambda x, y: 90 + (28 - x) * 5.0 if y > 16 else 90 + (28 - x) * 7.0, 5.2, 2.2, 0.05)
    c.fringe([(12, 33), (17, 38), (24, 40)], lambda x, y: 108, 7, 3, 1.5, rows=2, lift=0.1)
    c.fringe([(44, 33), (39, 38), (32, 40)], lambda x, y: 72, 7, 3, 1.5, rows=2, lift=0.1)
    X, Y = np.abs(c.xs - 28), c.ys
    c.shade(0.12 * np.clip((Y - 36) / 6, 0, 1))
    frost = np.maximum(1.3 - np.hypot(X / 13, (Y - 34) / 11), 1.15 - np.hypot((X - 9) / 6, (Y - 20) / 6.5))
    frost = np.maximum(frost, 0.9 - np.hypot(X / 4.5, (Y - 20) / 14))
    frost = np.maximum(frost, 0.5 * (Y < 26))
    c.grey(np.clip(frost, 0, 1))
    # Hollows for his eyes, and a line down his forehead.
    c.shade(-0.15 * np.exp(-((X - 9) / 4) ** 2 - ((Y - 23) / 3) ** 2) - 0.07 * np.exp(-(X / 1.6) ** 2) * (Y < 24) * (Y > 9))
    # The muzzle comes towards you: bright on top, with soft cheeks either side of a split lip.
    c.shade(0.13 * np.exp(-(X / 6) ** 2 - ((Y - 25) / 4) ** 2) + 0.1 * np.exp(-((X - 5) / 4.5) ** 2 - ((Y - 34) / 4) ** 2))
    c.paint((X < 0.6) & (Y > 32) & (Y < 37.5), "nose", 0.16)
    mouth = 38.2 - np.abs(X - 4.6) ** 1.5 * 0.22
    c.paint((np.abs(Y - mouth) < 0.75) & (X < 9.4), "nose", 0.16)
    for x, y in ((5.4, 33.6), (8, 32.8), (7, 35.4)):
        c.shade(-0.2 * (np.hypot(X - x, Y - y) < 0.6))
    c.paint(np.hypot(X / 5.8, (Y - 29) / 4) < 1, "nose", 0.32 + (30 - Y) * 0.05)
    c.paint(np.hypot(X / 3, (Y - 26.6) / 0.9) < 1, "nose", 0.9)
    c.paint(np.hypot((X - 2.5) / 1.4, (Y - 30) / 1) < 1, "nose", 0.03)
    return c.save("dog_face")


def legs():
    # Front leg, straight down: shoulder at y 8, elbow at 36, wrist at 62. His front is on the right.
    c = Coat(40, 74, 13)
    c.blob(20, 14, 14, 15).limb(20, 20, 11.5, 18, 38, 8).limb(18, 38, 7.6, 20, 64, 6.2)
    c.light(1.6, 0.2, 0.5, 0.42)
    c.fur(330, lambda x, y: 96 + (12 - x) * 1.2, 6.5, 2.5, 0.06)
    c.fringe([(12, 24), (11, 36), (13, 48), (15, 58)], 128, lambda x, y: 11 - y * 0.08, 3.2, 1.7, curl=-0.4, rows=2)
    c.grey(np.clip((c.ys - 50) / 30, 0, 0.42))
    front = c.save("dog_foreleg")

    # Back leg, straight down: hip at y 12, knee at 42, hock at 68, foot at 86.
    c = Coat(56, 94, 14)
    c.blob(28, 20, 23, 23).blob(27, 30, 18, 20).limb(28, 36, 14, 28, 50, 9).limb(28, 50, 9, 28, 70, 5.6).limb(28, 70, 5.4, 29, 88, 5.2)
    c.light(2.0, 0.2, 0.56, 0.3)
    c.fur(520, lambda x, y: 100 + (24 - x) * 0.8, lambda x, y: 8 - y * 0.03, 2.8, 0.07, curl=0.2)
    c.fringe([(8, 24), (10, 38), (16, 50), (21, 62)], 122, lambda x, y: 13 - y * 0.08, 3.6, 1.6, curl=-0.4, rows=3)
    c.grey(np.clip((c.ys - 66) / 30, 0, 0.42))
    back = c.save("dog_hindleg")

    # A paw. The wrist sits at (8, 3).
    c = Coat(26, 15, 15)
    c.limb(8, 5, 6, 15, 9, 5).blob(18, 9.4, 6.4, 4.8)
    c.light(1.0, 0.24, 0.55, 0.1)
    c.fur(60, lambda x, y: 40, 4, 2, 0.05)
    for x in (16.4, 20.2):
        c.shade(-0.24 * (np.abs(c.xs - x + (c.ys - 9) * 0.2) < 0.45) * (c.ys > 7.4))
    for x in (15.4, 19.4, 23.6):
        c.paint(np.hypot((c.xs - x) / 1.2, (c.ys - 13) / 0.8) < 1, "nose", 0.3)
    c.grey(np.full_like(c.xs, 0.42))
    c.save("dog_paw")
    return front, back


def tail():
    """From its root on the left. The bone runs along y 12 and the long hair hangs below."""
    c = Coat(92, 46, 16)
    c.limb(5, 13, 7, 40, 12, 5.6).limb(40, 12, 5.6, 74, 12, 2.4)
    c.light(1.4, 0.26, 0.56, 0.0)
    c.fringe([(6, 15), (34, 14), (56, 13), (72, 12)], lambda x, y: 58 - x * 0.42, lambda x, y: 8 + 14 * math.sin(min(1.0, x / 74) * math.pi * 0.8), 4, 1.3, curl=-0.5, rows=3)
    c.fur(260, lambda x, y: 10 + (y - 12) * 3, 8, 2.8, 0.07, curl=0.3)
    c.fringe([(58, 11), (68, 12), (74, 13)], lambda x, y: 6 + (y - 11) * 9, 14, 3.4, 0.9)
    c.grey(np.clip((c.xs - 60) / 40, 0, 0.4))
    return c.save("dog_tail")


def collar():
    """Five pictures: whole, cracked, bent, hanging open, and the ring it leaves in his fur. The neck runs
    from left to right and his throat is below. Hair has grown over its edges."""
    wide, tall = 26, 56
    sheet = Image.new("RGBA", (wide * 5, tall))
    for k in range(5):
        c = Coat(wide, tall, 40 + k)
        X, Y = c.xs, c.ys
        c.light(1.0, 0.3, 0.3)
        mid = 13 + 2.6 * (1 - ((Y - 24) / 19) ** 2)
        length = (Y > 6) & (Y < 42)
        ragged = noise(wide * SS, tall * SS, 14, 9, 70 + k)[:tall * SS, :wide * SS] - 0.5
        glow = 0.66 - np.abs(Y - 16) / 60
        # Fur worn short and dark, pressed in by all those years.
        c.paint(length & (np.abs(X - mid) < 5.6 + ragged * 4), "gold", 0.2 + glow * 0.14 + ragged * 0.2)
        if k < 4:
            loose = [0, 0, 1.4, 3.0][k] * (Y - 24) / 20
            band = length & (np.abs(X - mid + loose) < [3.6, 3.5, 3.3, 3.0][k])
            for q in [(21, 1.3), (12, 1.1), (30, 1.5)][:k]:  # Cracks in the leather, one more each time.
                band &= ~((np.abs(Y - q[0] - (X - 13) * 0.7) < q[1]) & (X > 13.5))
            if k == 3:
                band &= (Y < 31) | (Y > 35)
            c.paint(band, "leather", glow + 0.1 - (X - mid + loose) * 0.03 + ragged * 0.08)
            c.paint(band & (np.abs(X - mid + loose - 2.6) < 0.6), "leather", glow - 0.2)
            c.paint(band & (np.abs(X - mid + loose + 2.6) < 0.5), "leather", glow + 0.24)
            for y in (12, 19, 26):
                if not (k >= 2 and y == 19):
                    c.paint(np.hypot(X - 13 - 2.6 * (1 - ((y - 24) / 19) ** 2), Y - y) < 1.3, "iron", 0.8 + (y - Y) * 0.16)
            # The buckle: an iron square with a pin through it. This is what holds him.
            bend = [0, 0.04, 0.3, 0.5][k]
            bx, by = 12 + [0, 0, 0.8, -0.6][k], 38.5 + [0, 0.3, 1.0, 3.6][k]
            u, v = (X - bx) + (Y - by) * bend, (Y - by) - (X - bx) * bend * 0.6
            box = (np.abs(u / 7.6) ** 4 + np.abs(v / 6.6) ** 4) ** 0.25
            frame = (box < 1) & (box > 0.66)
            if k >= 2:
                frame &= ~((u > 3) & (v < -2))
            c.paint((box < 1.14) & (k < 3), "iron", 0.02)
            c.paint((box <= 0.7) & (k < 3), "leather", 0.24)
            c.paint(frame, "iron", 0.6 - v * 0.035 + u * 0.014 + ragged * 0.2)
            c.paint(frame & (v < -5.0), "iron", 0.92)
            c.paint((np.abs(v - u * 0.1) < 1.1) & (np.abs(u) < 8), "iron", 0.86 - (v > 0.1) * 0.36)
            if k == 0:  # His name was on it once.
                c.paint(np.hypot((X - 11.6) / 4.3, (Y - 50.4) / 4.4) < 1, "iron", 0.02)
                c.paint(np.hypot((X - 11.6) / 3.5, (Y - 50.4) / 3.6) < 1, "iron", 0.8 - (Y - 50) * 0.09 - (X - 11) * 0.03)
        # Hair from his neck lies over the edge nearest his head.
        hair = Image.new("L", c.mask.size)
        for y in range(8, 33, 3):
            x = 13 + 2.6 * (1 - ((y - 24) / 19) ** 2) + 5.6
            keep, c.pen_mask = c.pen_mask, ImageDraw.Draw(hair)
            c.lock(x + c.r.uniform(0, 1.2), y + c.r.random(), math.radians(180 - 34 + c.r.uniform(-16, 16)), c.r.uniform(3.2, 5.6), 2.4, 0.66 - abs(y - 14) * 0.012, spill=True)
            c.pen_mask = keep
        over = np.array(hair) > 0
        c.mat[over] = 0
        c.mask = Image.fromarray(np.maximum(np.array(c.mask), np.array(hair)))
        c.grey(over * 0.3)
        sheet.paste(c.save("dog_collar"), (wide * k, 0))
    save(sheet, "dog_collar")
    return sheet


def palette():
    img = Image.new("RGB", (8, len(MATS) + 1))
    for j, m in enumerate(MATS + ["grey"]):
        for i, col in enumerate(COATS.get(m, GREY)):
            img.putpixel((i, j), rgb(col))
    save(img, "dog_coats")


# --------------------------------------------------------------------------- the last stop

def bus(k):
    """An old city bus that has sunk into the road up to its axles. Its door is open, and it has a ladder at the
    back. A second picture holds only its lights: the windows, the open door and the headlamp."""
    paint, trim, seed = (("teal", "china", 61), ("rose", "china", 62), ("green", "ochre", 63))[k]
    w, h = 214, 122
    windows = [(34, 26, 66, 60), (71, 26, 103, 60), (108, 26, 136, 60), (180, 28, 203, 62)]
    door = (142, 24, 174, 122)

    def make(s):
        shell = (s.xs > 20) & (s.xs < 210) & (s.ys > 4 + np.clip(24 - s.xs, 0, 9) + np.clip(s.xs - 203, 0, 9)) & (s.ys < 116)
        s.put(shell, 5 - np.abs(s.ys - 40) * 0.02, paint, -0.12)
        s.box(22, 3, 208, 9, 7, trim, -0.14)
        s.box(20, 68, 210, 74, 6.4, trim, -0.2)
        s.box(20, 98, 210, 101, 6.4, trim, -0.26)
        s.dark(20, 101, 210, 116, 0.1)
        for x0, y0, x1, y1 in windows:
            s.box(x0 - 3, y0 - 3, x1 + 3, y1 + 3, 6.4, "metal", -0.14)
            s.box(x0, y0, x1, y1, 0, "glass", -0.2)
            seat = (s.xs > x0 + 6) & (s.xs < x0 + 17) & (s.ys > y1 - 13) & (s.ys < y1)
            s.put(seat, 0.4, "rust", -0.26)
        for n, (x, y) in enumerate(((112, 46), (50, 30), (86, 52))):  # Broken panes.
            if n == k:
                q = np.arctan2(s.ys - y, s.xs - x)
                hole = np.hypot(s.xs - x, s.ys - y) < 9 + 4 * np.abs((q * 2.6) % 2 - 1) + 2 * np.sin(q * 5)
                s.put(hole & (s.m == ID["glass"]), -1, "glass", -0.42)
        x0, y0, x1, y1 = door  # It is still open.
        s.box(x0, y0, x1, y1, -1, "metal", -0.44)
        s.box(x0 - 3, y0 - 2, x0 + 1, y1, 7, "metal", -0.06)
        s.box(x1 - 1, y0 - 2, x1 + 3, y1, 7, "metal", -0.06)
        s.box(x0 - 3, y0 - 4, x1 + 3, y0, 7, "metal", 0)
        s.box(x0 + 2, y0 + 1, x0 + 8, y1 - 8, 2, "metal", -0.2)  # Folded doors.
        s.box(x0 + 3, y0 + 6, x0 + 7, y0 + 44, 0, "glass", -0.06)
        for q, y in ((0, 106), (5, 97)):  # The steps up.
            s.box(x0 + 9, y + 2, x1 - 1, y + 10, 1 + q * 0.2, "metal", -0.3)
            s.box(x0 + 9, y, x1 - 1, y + 2, 4, "metal", 0.02)
        s.box(x1 - 8, 44, x1 - 6, 88, 3, "ochre", 0)
        for x in (58, 192):  # What still shows of the wheels.
            s.put(np.hypot(s.xs - x, s.ys - 120) < 23, 0, "metal", -0.44)
            s.put(np.hypot(s.xs - x, s.ys - 122) < 18, 5, "road", -0.16)
            s.put(np.hypot(s.xs - x, s.ys - 122) < 8, 7, "metal", -0.14)
        s.box(200, 80, 211, 92, 8, "metal", -0.06)  # The headlamp and a dead tail light.
        s.put(np.hypot((s.xs - 206) / 5, (s.ys - 86) / 4.6) < 1, 7, "china", -0.05)
        s.box(20, 80, 24, 90, 7, "rust", 0)
        s.box(208, 104, 214, 112, 7, "metal", -0.06)
        for x in (4, 17):  # The ladder to the roof rack.
            s.box(x, 0, x + 3, 118, 6, "metal", 0.02)
        for y in range(2, 118, 10):
            s.box(4, y, 20, y + 2, 7, "metal", 0.12)
        for y in (40, 80):  # Two rungs somebody widened, to hand luggage up.
            s.box(0, y, 26, y + 5, 9, "wood", 0.08)
        s.box(26, 0, 30, 5, 8, "metal", 0)
        s.box(30, 0, 200, 2, 8, "metal", 0.02)
        rusty = noise(w, h, 40, 26, seed, 4) + (s.ys / h) * 0.2 > 0.66
        s.m = np.where(rusty & (s.m == ID[paint]) & (s.a > 0), ID["rust"], s.m)
        s.s -= np.clip((s.ys - 70) / 60, 0, 1) * 0.12
        # The road has closed around it.
        s.a = np.where(s.ys > 113 + noise(w, h, 18, 20, seed + 5, 3) * 9, 0, s.a)
    thing("stop_bus_%d" % k, w, h, make, seed, 0.4, 70)

    img = Image.new("RGBA", (w, h))
    px = img.load()
    glow = ["#7a4a22", "#b8762c", "#e6a83c", "#ffd061", "#ffe998"]
    dots = bayer(h, w)
    for x0, y0, x1, y1 in windows + [door]:
        for y in range(y0, min(y1, 112)):
            for x in range(x0, x1):
                near = 1 - (y - y0) / (y1 - y0) * (0.85 if y1 < 100 else 0.7)
                i = int(np.clip(near * 4 + (dots[y, x] - 0.5) * 0.9 + 0.5, 0, 4))
                px[x, y] = rgb(glow[i]) + (255,)
        if y1 < 100:  # Empty seats, and the bars between the panes.
            for x in range(x0 + 6, x0 + 17):
                for y in range(y1 - 13, y1):
                    if not (y == y1 - 13 and x in (x0 + 6, x0 + 16)):
                        px[x, y] = rgb("#4d2c1c") + (255,)
        else:
            for x in range(x0 + 1, x0 + 8):
                for y in range(y0, 112):
                    if x in (x0 + 1, x0 + 7) or (y - y0) % 40 < 3:
                        px[x, y] = rgb("#4d2c1c") + (255,)
            for y in range(44, 88):
                px[x1 - 7, y] = rgb("#8a4f26") + (255,)
    for y in range(81, 92):
        for x in range(200, 212):
            if math.hypot((x - 206) / 5, (y - 86) / 4.6) < 1:
                px[x, y] = rgb("#fff6c8") + (255,)
    save(img, "stop_bus_lit_%d" % k)


def stop():
    def shelter(s):  # Glass on three sides, a flat roof, and a frame with nothing left to read.
        for x in (6, 78, 156):
            s.box(x, 10, x + 5, 122, 5, "metal", -0.02)
        for x0, x1 in ((11, 78), (83, 156)):
            s.box(x0, 20, x1, 102, 0, "teal", -0.18)
            band = ((s.xs + s.ys * 0.6) % 58 < 9) & (s.xs >= x0) & (s.xs < x1) & (s.ys >= 20) & (s.ys < 102)
            s.s += band * 0.14
            s.box(x0, 100, x1, 104, 4, "metal", -0.06)
            s.box(x0, 18, x1, 21, 4, "metal", -0.06)
        q = np.arctan2(s.ys - 40, s.xs - 128)  # One pane fell out long ago.
        gone = np.hypot(s.xs - 128, s.ys - 44) < 25 + 9 * np.abs((q * 2.1) % 2 - 1) + 4 * np.sin(q * 6)
        s.a = np.where(gone & (s.m == ID["teal"]), 0, s.a)
        s.box(0, 4, 168, 14, 7, "metal", 0.02)
        s.box(0, 2, 168, 6, 8, "china", -0.14)
        s.dark(0, 14, 168, 20, 0.2)
        s.box(26, 34, 62, 84, 3, "wood", -0.1)
        s.box(29, 37, 59, 81, 2, "china", -0.1)
        for y in range(48, 78, 4):
            s.box(32, y, 32 + s.r.randint(10, 24), y + 1, 2, "metal", -0.26)
        s.box(32, 41, 54, 44, 2, "teal", -0.1)
    thing("stop_shelter", 168, 122, shelter, 71, 0.44, 30)

    def sign(s):  # A round plate on a pole, and the timetable under it.
        s.box(17, 20, 21, 128, 4, "metal", -0.02)
        s.box(11, 122, 27, 128, 5, "grey", 0)
        s.put(np.hypot(s.xs - 19, s.ys - 18) < 17, 6, "china", -0.04)
        s.put(np.hypot(s.xs - 19, s.ys - 18) < 14.6, 5, "teal", 0.06)
        s.box(10, 11, 28, 24, 7, "china", 0.02)  # The picture of a bus.
        s.box(12, 13, 26, 18, 6, "teal", -0.12)
        s.box(12, 24, 15, 26, 7, "china", 0)
        s.box(23, 24, 26, 26, 7, "china", 0)
        s.box(4, 46, 34, 92, 6, "metal", 0)
        s.box(6, 48, 32, 90, 5, "china", 0)
        for y in range(56, 88, 4):  # Every hour of every day.
            for x in range(8, 30, 5):
                if s.r.random() < 0.8:
                    s.box(x, y, x + 3, y + 1, 5, "metal", -0.2)
        s.box(8, 50, 24, 53, 5, "teal", -0.12)
        s.dark(6, 48, 32, 52, 0.06)
    thing("stop_sign", 38, 128, sign, 72, 0.12, 12)

    def cases(s):  # A queue of luggage, still in the order its owners stood in.
        def case(x, w, h, mat, strap):
            y = 46 - h
            s.box(x, y, x + w, 46, 5 - 0, mat, -0.04)
            s.box(x, y, x + w, y + 2, 6, mat, 0.1)
            s.box(x + w // 2 - 5, y - 4, x + w // 2 + 5, y - 2, 5, "metal", 0)
            for q in (x + w // 2 - 5, x + w // 2 + 4):
                s.box(q, y - 4, q + 1, y, 5, "metal", 0)
            for q in strap:
                s.box(x + q, y, x + q + 3, 46, 7, "wood", -0.1)
            for cx in (x, x + w - 4):
                s.box(cx, y, cx + 4, y + 4, 7, "metal", -0.02)
                s.box(cx, 42, cx + 4, 46, 7, "metal", -0.1)
        case(2, 40, 30, "wood", (8, 28))
        case(47, 30, 38, "teal", ())
        case(82, 44, 26, "ochre", (10,))
        s.put((np.hypot((s.xs - 104) / 13, (s.ys - 14) / 8) < 1) & (s.ys < 21), 6, "rose", 0.02)  # A rolled blanket on top.
        s.put(np.hypot(s.xs - 114, s.ys - 14) < 4, 7, "rose", -0.12)
        case(131, 24, 34, "rust", (4, 16))
        # A child's rucksack.
        s.put((np.hypot((s.xs - 172) / 13, (s.ys - 32) / 15) < 1) & (s.ys < 46), 6 - np.abs(s.xs - 172) * 0.12, "green", 0.06)
        s.box(163, 33, 181, 43, 7, "green", -0.06)
        s.box(171, 33, 173, 37, 8, "ochre", 0.1)
        case(190, 38, 24, "teal", (6, 28))
    thing("stop_cases", 230, 46, cases, 73, 0.36, 26)

    def pile(s):  # Two trunks and a hat box, high enough to climb.
        s.box(0, 40, 62, 72, 4, "wood", -0.04)
        s.box(0, 40, 62, 43, 6, "wood", 0.08)
        for x in (10, 46):
            s.box(x, 40, x + 4, 72, 6, "ochre", -0.08)
        s.box(27, 48, 35, 54, 7, "metal", 0.1)
        s.box(6, 14, 50, 40, 5, "rose", -0.06)
        s.box(6, 14, 50, 17, 7, "rose", 0.06)
        s.box(14, 14, 17, 40, 7, "wood", -0.06)
        s.box(39, 14, 42, 40, 7, "wood", -0.06)
        s.box(24, 9, 34, 11, 5, "metal", 0)
        s.box(24, 9, 25, 14, 5, "metal", 0)
        s.box(33, 9, 34, 14, 5, "metal", 0)
    thing("stop_pile", 62, 72, pile, 74, 0.3, 8)

    def tyre(s):
        q = np.hypot(s.xs + 0.5 - 14, s.ys + 0.5 - 14)
        a = np.arctan2(s.ys + 0.5 - 14, s.xs + 0.5 - 14)
        s.put(q < 14, 6 - np.abs(q - 10.4) * 1.0, "road", -0.08, 0.2)
        s.s += ((a * 18 / math.pi) % 2 < 1) * (q > 12) * -0.18
        s.put((q < 7), -3, "metal", -0.5)
        s.a[q < 5.6] = 0
    thing("stop_tyre", 28, 28, tyre, 75)

    def ball(s):  # It was red once. He has chewed most of that off.
        q = np.hypot(s.xs + 0.5 - 6.5, s.ys + 0.5 - 6.5)
        s.put(q < 6.4, 5 - q * 0.6, "ochre", 0.12, 0.2)
        s.put((q < 6.4) & (np.abs(s.xs - 6 + (s.ys - 6) * 0.4) < 1.6), 5 - q * 0.6, "china", 0.04)
        s.a[(np.hypot(s.xs - 11, s.ys - 3) < 2.6)] = 0
    thing("stop_ball", 13, 13, ball, 76)

    def boots(s):  # His master's. They still smell of the night shift.
        def boot(x, y, m):
            s.box(x, y, x + 11, y + 14, 5, m, -0.04)
            s.put((np.hypot((s.xs - x - 14) / 9, (s.ys - y - 12) / 5.6) < 1) & (s.ys < y + 15), 5 - np.abs(s.xs - x - 14) * 0.1, m, 0.02)
            s.box(x, y, x + 11, y + 2, 6, m, 0.1)
            s.box(x - 1, y + 14, x + 23, y + 17, 4, "metal", -0.14)
            for q in (5, 8, 11):
                s.box(x + 7, y + q, x + 12, y + q + 1, 7, "china", -0.1)
        boot(14, 3, "wood")
        boot(3, 5, "rust")
    thing("dog_boots", 40, 23, boots, 79, 0.0, 6)

    def gate(s):  # The way in from the playground: a park gate that nobody closed.
        for x in (4, 62):
            s.box(x, 18, x + 10, 116, 6, "rose", -0.04)
            s.box(x - 3, 10, x + 13, 18, 7, "china", -0.1)
        for x in range(17, 40, 6):
            s.box(x, 36 + (40 - x) // 3, x + 2, 108, 4, "metal", 0.04)
        s.box(14, 46, 42, 49, 5, "metal", 0.04)
        s.box(14, 96, 42, 99, 5, "metal", 0.04)
    thing("stop_gate", 80, 116, gate, 77, 0.6, 10)

    def bridge(s):  # Where the road stops. Bent iron still reaches for the other side.
        top = 34
        edge = 150 + noise(260, 190, 20, 14, 5, 3) * 34
        s.put((s.ys > top) & (s.ys < top + 30) & (s.xs < edge), 5, "grey", -0.06)
        s.put((s.ys > top) & (s.ys < top + 5) & (s.xs < edge + 4), 7, "road", 0.1)
        s.put((s.ys > top + 30) & (s.xs > 26) & (s.xs < 76 + (s.ys - 64) * 0.06), 4, "grey", -0.16)
        s.put((s.ys > top + 30) & (s.ys < top + 40) & (s.xs > 14) & (s.xs < 92), 6, "grey", -0.04)
        for k in range(7):  # Reinforcing iron.
            y = top + 8 + k * 3.4
            bend = np.clip((s.xs - 160) / 60, 0, 1) ** 2 * (26 + k * 7)
            s.put((np.abs(s.ys - y - bend) < 0.9) & (s.xs > 150) & (s.xs < 186 + (k * 37) % 40), 3, "rust", 0.06)
        for x in range(4, 150, 20):  # The railing.
            s.box(x, 8, x + 3, top + 2, 4, "metal", 0)
        rail = np.clip((s.xs - 128) / 60, 0, 1) ** 2 * 34
        for y in (8, 20):
            s.put((np.abs(s.ys - y - rail) < 1.5) & (s.xs < 182), 5, "metal", 0.06)
    thing("stop_bridge", 260, 190, bridge, 78, 0.4, 50)

    # The City of tall lights, on the other side of the river. It still has power.
    img = Image.new("RGBA", (520, 260))
    d = ImageDraw.Draw(img)
    r = random.Random(9)
    for x, w, t in ((20, 34, 120), (64, 26, 70), (100, 44, 150), (156, 30, 34), (196, 40, 96), (246, 28, 12), (286, 46, 130), (344, 32, 58), (386, 40, 104), (438, 30, 160), (474, 40, 128)):
        c, dark, lit = "#4a5374", "#3a4365", "#767a98"
        d.rectangle([x, t, x + w, 260], fill=rgb(c) + (255,))
        d.rectangle([x + w - 3, t, x + w, 260], fill=rgb(lit) + (255,))
        d.line([(x + w // 2, t), (x + w // 2, t - r.randint(10, 26))], fill=rgb(c) + (255,))
        for wy in range(t + 5, 256, 7):
            for wx in range(x + 4, x + w - 6, 6):
                d.rectangle([wx, wy, wx + 2, wy + 3], fill=rgb(r.choice([dark] * 7 + ["#8fc4d8", "#ffcf86"])) + (255,))
    save(img, "stop_far_side")


if __name__ == "__main__":
    palette()
    parts = {"torso": torso(), "neck": neck(), "head": head(), "jaw": jaw(), "ear": ear(), "face": face(), "tail": tail(), "collar": collar()}
    parts["foreleg"], parts["hindleg"] = legs()
    parts["paw"] = Image.open(os.path.join(OUT, "dog_paw.png"))
    if os.environ.get("LOOK"):  # A sheet of everything, big enough to judge.
        sheet = Image.new("RGBA", (460, 260), rgb("#4a5270") + (255,))
        x = y = 4
        tall = 0
        for n, p in parts.items():
            if x + p.width > 456:
                x, y, tall = 4, y + tall + 4, 0
            q = seen(p)
            sheet.paste(q, (x, y), q)
            x += p.width + 6
            tall = max(tall, p.height)
        sheet.resize((460 * 3, 780), 0).save(os.environ["LOOK"])
    for k in range(3):
        bus(k)
    stop()
    print("Wrote the dog")

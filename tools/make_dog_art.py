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
GREY = ["#2a1d1f", "#4d3b33", "#75604d", "#9c8770", "#bfa98c", "#dbc9ab", "#efe3cb", "#fdf6e6"]  # The white of an old golden: cream, not ash.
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


# --------------------------------------------------------------------------- his face

class Portrait:
    """His head is drawn by hand, not grown: flat planes of light with clean edges, each at one of the eight
    steps of his palette. The rest of him may be shaggy, but a face has to be readable at a glance.

    Shapes are smooth outlines through a few points. step is how light a plane is (0 to 7), old means the
    white of his age instead of gold."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.step = np.zeros((h * SS, w * SS))
        self.mat = np.zeros((h * SS, w * SS), int)
        self.old = np.zeros((h * SS, w * SS))
        self.on = np.zeros((h * SS, w * SS), bool)
        self.ys, self.xs = (np.mgrid[0:h * SS, 0:w * SS] + 0.5) / SS

    @staticmethod
    def smooth(pts, closed=True, per=10):
        n = len(pts)
        out = []
        for i in range(n if closed else n - 1):
            p = [pts[(i + k) % n] if closed else pts[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2)]
            for s in range(per):
                f = s / per
                out.append(tuple(0.5 * (2 * p[1][a] + (p[2][a] - p[0][a]) * f + (2 * p[0][a] - 5 * p[1][a] + 4 * p[2][a] - p[3][a]) * f * f
                                        + (3 * p[1][a] - p[0][a] - 3 * p[2][a] + p[3][a]) * f ** 3) for a in (0, 1)))
        return out if closed else out + [pts[-1]]

    def area(self, pts, smooth=True):
        m = Image.new("L", (self.w * SS, self.h * SS))
        ImageDraw.Draw(m).polygon([(x * SS, y * SS) for x, y in (self.smooth(pts) if smooth else pts)], fill=255)
        return np.array(m) > 0

    def shape(self, pts, step, old=None, mat=None, grow=False, smooth=True):
        """grow=True adds to his outline. Anything else stays inside it."""
        a = self.area(pts, smooth)
        if grow:
            self.on |= a
        self._put(a & self.on, step, old, mat)
        return self

    def _put(self, a, step, old=None, mat=None):
        self.step[a] = step
        if old is not None:
            self.old[a] = old
        self.mat[a] = 0 if mat is None else MATS.index(mat)

    def add(self, pts, by):
        """Makes a plane lighter or darker by a step, whatever colour it is."""
        a = self.area(pts) & self.on & (self.mat == 0)
        self.step[a] = np.clip(self.step[a] + by, 0, 7)
        return self

    def stroke(self, pts, wide, step=None, old=None, mat=None, by=None, grow=False, taper=False):
        """A line of hair or a crease. taper makes it end in a point."""
        m = Image.new("L", (self.w * SS, self.h * SS))
        d = ImageDraw.Draw(m)
        line = self.smooth(pts, False)
        for i, (x, y) in enumerate(line):
            r = wide * 0.5 * (1 - 0.85 * i / len(line) if taper else 1.0)
            d.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS], fill=255)
        a = np.array(m) > 0
        if grow:
            self.on |= a
        a &= self.on
        if by is not None:
            a &= self.mat == 0
            self.step[a] = np.clip(self.step[a] + by, 0, 7)
        else:
            self._put(a, step, old, mat)
        return self

    def tufts(self, roots, angle, long, wide, **kw):
        """A row of short locks. angle in degrees, or a function of x and y."""
        for k, (x, y) in enumerate(roots):
            a = math.radians(angle(x, y) if callable(angle) else angle) + (0.16 if k % 2 else -0.12)
            ln = long * (1.0 if k % 2 else 0.72)
            self.stroke([(x, y), (x + math.cos(a) * ln * 0.55, y + math.sin(a) * ln * 0.55), (x + math.cos(a + 0.25) * ln, y + math.sin(a + 0.25) * ln)], wide, taper=True, **kw)
        return self

    def image(self):
        def small(a):
            return a.reshape(self.h, SS, self.w, SS).mean((1, 3))
        on = self.on.astype(float)
        cover = small(on)
        votes = np.stack([small((self.mat == i) * on) for i in range(len(MATS))])
        mat = votes.argmax(0)
        same = np.repeat(np.repeat(mat, SS, 0), SS, 1) == self.mat
        w = np.maximum(small(on * same), 0.001)
        step = np.rint(small(self.step * on * same) / w)
        old = small(self.old * on * same) / w > 0.5
        out = np.zeros((self.h, self.w, 4), np.uint8)
        out[..., 0] = np.clip(np.rint(step / 7 * 200), 0, 255)
        out[..., 1] = mat * 16
        out[..., 2] = old * 255
        out[..., 3] = (cover > 0.45) * 255
        out[cover <= 0.45] = 0
        return Image.fromarray(out)

    def save(self, name):
        img = self.image()
        save(img, name)
        return img


def head():
    """From the side, looking right. It hangs from (15, 26). In the second picture the corner of his mouth goes up."""
    sheet = Image.new("RGBA", (144, 60))
    for k in range(2):
        sheet.paste(_side_head(k == 1), (72 * k, 0))
    save(sheet, "dog_head")
    return sheet


def _side_head(open_mouth):
    p = Portrait(72, 60)
    # A broad skull, nearly flat on top, a clear step down to the muzzle, and a deep, square snout.
    p.shape([(3, 36), (2.4, 25), (5, 15.6), (12, 9.6), (21, 7.8), (29, 8.6), (35, 11.4), (39.6, 15.8), (46, 17.4), (53, 18), (58, 18.8), (61, 22),
             (60.6, 27), (59.8, 31.4), (56, 35.4), (48, 37.4), (41, 39.4), (35, 43), (26, 46.6), (14, 47), (6, 43)], 5, 0, grow=True)
    # Light on his forehead, shadow under his cheek and at the back of his skull.
    p.shape([(8, 14.6), (14, 10), (22, 8.2), (29, 9), (35, 12.2), (30, 14), (20, 13)], 6)
    p.shape([(2, 26), (8, 26), (12, 34), (20, 39), (30, 41.4), (37, 40), (30, 50), (4, 50)], 4)
    p.shape([(2, 34), (8, 38), (17, 43), (30, 44.6), (24, 52), (2, 50)], 3)
    # The white of thirty years: his muzzle, his cheek, and round his eye.
    p.shape([(30, 13.4), (35.4, 12), (40, 15.6), (47, 17), (63, 17), (63, 40), (46, 39), (39, 40), (33.4, 41), (30, 36), (30.6, 30), (27, 25.6), (26, 19)], 6, 1)
    p.tufts([(31, 30), (30.6, 33), (31.6, 36), (33.6, 39), (36.6, 40.4)], 158, 7, 3.0, step=6, old=1)
    p.tufts([(28.6, 17), (27.4, 20.6), (28, 24.4)], 196, 5, 2.6, step=6, old=1)
    # The top of his muzzle catches the light. Below, it rolls away to the lip.
    p.shape([(39.6, 16), (47, 17), (57, 18), (57, 21.6), (47, 21.4), (40.6, 20.6)], 7)
    p.shape([(35, 32), (42, 29.6), (50, 30), (60.8, 28.6), (60, 36), (50, 39), (40, 41), (34, 42)], 5)
    p.shape([(38, 37), (46, 36.2), (54, 35), (60, 32), (56.4, 36.4), (48, 38.6), (40, 41.4)], 4)
    # A soft hollow in front of his eye, down his cheek.
    p.shape([(37, 24), (40, 22), (41.4, 25), (38.4, 30), (35.6, 29.4)], 5)
    # His mouth is one long soft line. It ends in a fold under his cheek.
    if open_mouth:
        p.stroke([(59.8, 29.8), (56.4, 32.8), (51, 34.6), (45, 35.4), (39.6, 34.4), (36, 31.4)], 1.2, step=1, mat="nose")
        p.stroke([(36.4, 29.4), (34, 31.4), (34, 34.4)], 1.0, step=4)
    else:
        p.stroke([(59.8, 29.8), (56.4, 32.6), (51, 33.8), (45, 34.3), (40.4, 35), (37.4, 36.2)], 1.05, step=2, mat="nose")
        p.stroke([(38, 32.6), (35.8, 35), (35.4, 38.2)], 1.0, step=4)
    for x, y in ((49.4, 26.6), (53, 28), (49.8, 30)):  # Where his whiskers grow.
        p.stroke([(x, y), (x + 0.1, y)], 1.0, step=4)
    # A big soft nose.
    p.shape([(54.6, 17.8), (58.6, 17), (62.4, 18.8), (63, 22), (60.8, 25), (57.4, 25), (55, 22.4)], 1, mat="nose", grow=True)
    p.shape([(56, 18.4), (58.8, 17.8), (61.4, 19.2), (58.6, 20)], 4, mat="nose")
    p.shape([(59.4, 21.4), (61.8, 21), (61.4, 23), (59.6, 23.2)], 0, mat="nose")
    p.stroke([(59.8, 25), (59.8, 29.6)], 1.0, step=2, mat="nose")
    # Hair on his cheek, down to his throat.
    p.tufts([(8, 44), (12, 45.6), (16, 46), (20, 46), (24, 45.6), (28, 44.6), (32, 43.6)], 112, 8, 4.0, step=4, old=0, grow=True)
    p.tufts([(20, 42.6), (25, 42.4), (30, 41.4)], 118, 6, 2.6, step=5, old=0)
    p.tufts([(14, 13.4), (20, 12), (26, 12.6)], 176, 6, 1.5, by=-1)
    # The shadow his ear throws.
    p.shape([(20, 18), (23.6, 23), (23.6, 31), (19, 38), (12, 39), (12, 20)], 4)
    return p.image()


def jaw():
    """Hinged at (4, 5)."""
    p = Portrait(38, 20)
    p.shape([(2, 4), (8, 2.6), (20, 3), (27, 3.4), (28.6, 6), (26, 9), (17, 10.4), (6, 11.6), (1.6, 8.6)], 5, 1, grow=True)
    p.shape([(2, 8), (12, 7.6), (24, 7), (27, 8), (18, 12), (4, 13)], 4, 1)
    p.tufts([(5, 10), (9, 10.4), (13, 10), (17, 9.4)], 118, 6, 3.4, step=4, old=1, grow=True)
    p.shape([(5, 1.8), (16, 2), (26, 2.6), (27, 4.4), (16, 4.6), (5, 4.6)], 2, mat="tongue", grow=True)
    p.shape([(9, 1.6), (18, 1.2), (25, 2), (25, 3.6), (16, 3.6), (9, 3.4)], 5, mat="tongue", grow=True)
    p.stroke([(26.4, 0.6), (26.6, 2.6)], 1.3, step=7, old=1, grow=True)
    return p.save("dog_jaw")


def ear():
    """Hangs from (12, 5): a soft triangle, folded where it grows, darker than the rest of him."""
    p = Portrait(28, 42)
    p.shape([(3.4, 7), (7, 3), (13, 1.8), (19, 3), (22.4, 7), (22, 14), (20.4, 21), (17.4, 28), (13.6, 32.4), (9.6, 30), (6.4, 24), (3.8, 16)], 3, 0, grow=True)
    p.shape([(4, 8), (8, 3.4), (14, 2.4), (20, 4), (21.6, 7.6), (16, 7.4), (9, 8.4)], 5)
    p.shape([(9, 8), (16, 7), (22, 7.4), (21.6, 15), (19.4, 22), (16, 25), (14, 18), (11, 12)], 4)
    p.shape([(3, 8), (6, 11), (8, 18), (11, 25), (14, 31), (10, 34), (4, 24)], 2)
    p.tufts([(10, 29), (12.4, 30.6), (15, 29), (17.4, 25.6)], lambda x, y: 100 - (x - 11) * 2.4, 8, 4.0, step=2, old=0, grow=True)
    p.tufts([(13, 9), (16.6, 9), (19.6, 9)], 97, 11, 1.8, step=5)
    p.tufts([(11, 14), (15, 18), (18, 18)], 92, 9, 1.8, step=3)
    return p.save("dog_ear")


def face():
    """Looking at you. It hangs from (32, 27), and tilts. The second picture has his mouth open."""
    sheet = Image.new("RGBA", (128, 64))
    for k in range(2):
        p = Portrait(64, 64)

        def both(f):
            f(lambda pts: pts)
            f(lambda pts: [(64 - x, y) for x, y in pts])
        # A broad skull, and cheeks that are wider still, with long hair on them.
        p.shape([(32, 6.6), (40, 7.4), (47, 11), (50.4, 18), (50.6, 26), (52, 34), (49.6, 41), (43, 46), (32, 48), (21, 46), (14.4, 41), (12, 34), (13.4, 26), (13.6, 18), (17, 11), (24, 7.4)], 5, 0, grow=True)
        both(lambda m: p.tufts(m([(51, 33), (50, 37.4), (47, 41.6), (43, 44.6), (39, 46)]), (lambda x, y: 118 - (x - 38) * 3.4) if m([(1, 0)])[0][0] == 1 else (lambda x, y: 62 + (26 - x) * 3.4), 8, 5.0, step=4, old=0, grow=True))
        both(lambda m: p.shape(m([(47, 10), (52, 18), (53, 34), (50, 44), (42, 48), (45, 40), (47.4, 32), (47, 22), (45, 15)]), 4))
        both(lambda m: p.shape(m([(53, 33), (49, 36), (46, 42), (40, 48), (50, 48)]), 3))
        p.shape([(32, 7.4), (39, 8.2), (43.6, 11.4), (39, 13.4), (32, 11.4), (25, 13.4), (20.4, 11.4), (25, 8.2)], 6)
        both(lambda m: p.tufts(m([(35, 12), (39, 12.6), (42.4, 14)]), 78 if m([(1, 0)])[0][0] == 1 else 102, 5, 2.2, step=6, old=0))
        # White round his eyes, down his nose, and all over his muzzle.
        both(lambda m: p.shape(m([(35, 20), (39, 17), (44, 18.4), (46.6, 23), (45.4, 28.4), (40, 31), (35, 29)]), 6, 1))
        both(lambda m: p.tufts(m([(38, 20), (41, 19.4), (44, 20.6)]), -84 if m([(1, 0)])[0][0] == 1 else 264, 5.4, 2.8, step=6, old=1))
        p.shape([(32, 13.6), (34, 18), (36.4, 24), (41, 29), (45.4, 34), (44.6, 41), (38, 46), (32, 47), (26, 46), (19.4, 41), (18.6, 34), (23, 29), (27.6, 24), (30, 18)], 6, 1)
        both(lambda m: p.tufts(m([(45, 32), (45, 36), (43.4, 40)]), 34 if m([(1, 0)])[0][0] == 1 else 146, 5.4, 3.2, step=6, old=1))
        p.shape([(32, 15), (33.8, 20), (36, 26), (38, 29), (32, 30), (26, 29), (28, 26), (30.2, 20)], 7)
        both(lambda m: p.shape(m([(35.6, 23), (38, 27), (43, 30), (45, 35), (43, 31), (39, 28.4), (36.4, 27)]), 4))  # Beside the bridge of his nose.
        # Two heavy lips. Light on top, dark where they meet the chin.
        both(lambda m: p.shape(m([(33, 36), (38, 33), (42.4, 36), (42, 41), (38, 43.4), (33.6, 41)]), 7))
        both(lambda m: p.shape(m([(34, 41), (38, 41.4), (42.4, 38.6), (42, 42), (38, 44.4), (33.4, 42.6)]), 5))
        if k == 0:
            p.shape([(27, 43), (32, 42.4), (37, 43), (36, 47.4), (32, 48.6), (28, 47.4)], 5, 1, grow=True)
            both(lambda m: p.stroke(m([(32, 40.4), (34.6, 42.4), (38.4, 43.4), (42, 42.6), (43.6, 43.8)]), 1.2, step=1, mat="nose"))
        else:
            p.shape([(23, 42), (32, 41), (41, 42), (39.6, 48), (36, 52.4), (32, 53.6), (28, 52.4), (24.4, 48)], 4, 1, grow=True)
            p.shape([(23.4, 42), (32, 41), (40.6, 42), (38.4, 47.6), (32, 51), (25.6, 47.6)], 0, mat="tongue")
            p.shape([(27, 45.4), (32, 44.4), (37, 45.4), (36.6, 50), (32, 52), (27.4, 50)], 4, mat="tongue", grow=True)
            p.stroke([(32, 45.4), (32, 50)], 1.0, step=3, mat="tongue")
            both(lambda m: p.stroke(m([(32, 40.6), (34.6, 42.4), (38.4, 43), (42, 41.4), (43.6, 39.6)]), 1.2, step=1, mat="nose"))
        p.stroke([(32, 36), (32, 41)], 1.0, step=2, mat="nose")
        for x, y in ((37.2, 37), (40.4, 36.4), (39, 39.4)):
            both(lambda m: p.stroke(m([(x, y), (x + 0.1, y)]), 1.0, step=4))
        # A big soft nose.
        p.shape([(32, 28.6), (37, 28.8), (38.8, 31.4), (36.6, 35), (32, 37), (27.4, 35), (25.2, 31.4), (27, 28.8)], 1, mat="nose")
        p.shape([(32, 29.4), (36, 29.6), (36.4, 31), (32, 30.8), (27.6, 31), (28, 29.6)], 4, mat="nose")
        both(lambda m: p.shape(m([(33.8, 32.4), (36.4, 32), (36.2, 34), (34.2, 34.4)]), 0, mat="nose"))
        both(lambda m: p.stroke(m([(33.8, 9.4), (33.2, 13), (33, 17)]), 1.3, by=-1, taper=True))  # Two soft folds between his eyes.
        sheet.paste(p.image(), (64 * k, 0))
    save(sheet, "dog_face")
    return sheet


# His eyes, pixel by pixel. K black, k and n nearly black, b B A brown, W the light in them, w c the white fur
# around them, d D golden fur in shadow. The side views look right. The front ones are his right eye, on the
# left of the picture, so their inner corner is on the right. The other eye is made from it.
EYE = {
    "side": ["............",
             "....KKKK....",
             "...KKKKKK...",
             "..KKKWWKKK..",
             "..KbKKWKKK..",
             "..KBbKKKKKK.",
             "...KBBbKK...",
             "....KKKK....",
             "............",
             "............"],
    "side_sad": [".......dDd..",
                 ".....dDwwwD.",
                 "....wwwKKww.",
                 "...wwKKKKKw.",
                 "..wKKKWWKKw.",
                 "..KKbKKWKKK.",
                 "..KKBbKKKKKK",
                 "...KKBBbKK..",
                 "....KKKKK...",
                 ".....WWWWc.."],
    "side_half": ["............",
                  "............",
                  "....wwwww...",
                  "..wwcccccw..",
                  "..wcccccccw.",
                  "..KcccccKKK.",
                  "..KKKKKKKKK.",
                  "...KBbKKK...",
                  "....WWWW....",
                  "............"],
    "side_glad": ["............",
                  "............",
                  "....wwww....",
                  "...KKKKKK...",
                  "..KKccccKK..",
                  "..KcccccccK.",
                  "...ccccc....",
                  "............",
                  "............",
                  "............"],
    "side_shut": ["............",
                  "............",
                  "............",
                  "...wcccccw..",
                  "..Kccccccc..",
                  "..KK....cK..",
                  "...KKKKKK...",
                  "....WWWW....",
                  "............",
                  "............"],
    "front": ["............",
              "......wwww..",
              "....KKKKKw..",
              "..KKKKKKKK..",
              "..KKWWKKKK..",
              "..KKWKKbKK..",
              "..KKKKbBKK..",
              "...KbBBbK...",
              "....KKKK....",
              "............"],
    "front_sad": [".........dD.",
                  "......dDDww.",
                  "....dwwKKKw.",
                  "...wwKKKKKK.",
                  "..wKKWWKKKK.",
                  "..KKKWKKbKK.",
                  "..KKKKKbBKK.",
                  "...KKbBBbK..",
                  "....KKKKK...",
                  ".....WWWc..."],
    "front_half": ["........dD..",
                   "......dDwww.",
                   "....wwwcccw.",
                   "...wccccKKK.",
                   "..wccKKKKKK.",
                   "..KKKKKKKKK.",
                   "..KKWKKbBK..",
                   "...KKbBBK...",
                   "....KKKK....",
                   ".....WWw...."],
    "front_glad": ["............",
                   "............",
                   "............",
                   "...KKKKKK...",
                   "..KKwwwwKK..",
                   "..KwwwwwwK..",
                   "............",
                   "............",
                   "............",
                   "............"],
    "front_shut": ["............",
                   "............",
                   "............",
                   "............",
                   "..K......K..",
                   "..KK....KK..",
                   "...KKKKKK...",
                   "............",
                   "............",
                   "............"],
}
INK = {"K": ("nose", 0, 0), "k": ("nose", 1, 0), "n": ("nose", 2, 0), "b": ("iron", 2, 0), "B": ("iron", 3, 0), "A": ("iron", 4, 0), "W": ("gold", 7, 1),
       "w": ("gold", 6, 1), "c": ("gold", 5, 1), "d": ("gold", 3, 0), "D": ("gold", 2, 0)}
LOOKS = ["", "_sad", "_half", "_shut", "_glad"]


def eyes():
    """One row for the side, one for each eye from the front. The columns are LOOKS."""
    img = Image.new("RGBA", (12 * len(LOOKS), 30))
    for col, look in enumerate(LOOKS):
        for row, (kind, flip) in enumerate((("side", False), ("front", False), ("front", True))):
            rows = EYE[kind + look]
            for y, line in enumerate(rows):
                for x in range(12):
                    ch = line[11 - x] if flip else line[x]
                    if flip:  # The light comes from the same side in both eyes.
                        here = line[x - 1] if x > 0 else "."
                        ch = "W" if here == "W" and y < 7 and ch != "." else "K" if ch == "W" and y < 7 else ch
                    if ch != ".":
                        mat, step, old = INK[ch]
                        img.putpixel((col * 12 + x, row * 10 + y), (round(step / 7 * 200), MATS.index(mat) * 16, old * 255, 255))
    save(img, "dog_eyes")
    return img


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
            s.box(x, y, x + 11, y + 14, 5, m, 0.1)
            s.put((np.hypot((s.xs - x - 14) / 9, (s.ys - y - 12) / 5.6) < 1) & (s.ys < y + 15), 5 - np.abs(s.xs - x - 14) * 0.1, m, 0.16)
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
    parts = {"torso": torso(), "neck": neck(), "head": head(), "jaw": jaw(), "ear": ear(), "face": face(), "eyes": eyes(), "tail": tail(), "collar": collar()}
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

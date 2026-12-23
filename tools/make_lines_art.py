"""Makes the pixel art for the washing lines, high between two blocks of flats in Empty Windows.

Run from the project folder:  python3 tools/make_lines_art.py
Needs Pillow and numpy. Everything has hung out here for thirty years, so every colour has gone grey.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

from make_art import OUT, bayer, noise, rgb, save
from make_city_art import ID, Sheet, edge_light, haze, leaves, tower_block


def shape(w, h, *polys):
    """A mask from polygons."""
    img = Image.new("L", (w, h))
    d = ImageDraw.Draw(img)
    for p in polys:
        d.polygon([(round(x), round(y)) for x, y in p], fill=255)
    return np.array(img) > 0


# --------------------------------------------------------------------------- the washing
def cloth(name, w, h, polys, mat, paint=None, seed=1, shade=-0.06, holes=2, ragged=4, folds=0.5, grain=0.26):
    """Something that hangs from its top edge. Folds run down from the pegs, and the hem has frayed."""
    s = Sheet(w, h, seed)
    where = shape(w, h, *polys)
    drop = s.ys / h
    fold = np.sin(s.xs * folds + np.sin(s.ys * 0.09 + seed) * 1.2) * (0.5 + drop)
    s.put(where, 3 + fold * 0.9, mat, shade - drop * 0.07, grain)
    if paint:
        paint(s, where)
    s.s += where * np.where(np.roll(where, -1, 0), 0, -0.12)  # The hem.
    fray = noise(max(w, 32), 8, 5, 8, seed + 3, 2)[0, :w] * ragged * 1.7 - ragged * 0.5
    bottom = np.where(where.any(0), h - 1 - where[::-1].argmax(0), 0)
    s.a = np.where(s.ys > bottom - np.maximum(0, fray), 0, s.a)
    for _ in range(holes):
        x, y = s.r.randrange(4, max(5, w - 4)), s.r.randrange(h // 3, max(h // 3 + 1, h - 6))
        r = s.r.uniform(1.0, 2.6)
        q = np.hypot(s.xs - x, (s.ys - y) * 0.8)
        s.s -= (q < r + 1.4) * 0.16
        s.a = np.where(q < r, 0, s.a)
    s.streaks(max(2, w // 8), 0.07, h // 2)
    save(s.image(0.46, 0.13), name)


def washing():
    def sheet(s, on):  # Two blue lines along the hem, nearly gone.
        for y in (58, 62):
            s.s -= on * (np.abs(s.ys - y) < 1) * 0.12
    cloth("w_sheet", 96, 72, [[(0, 0), (95, 0), (94, 71), (1, 71)]], "china", sheet, 3, -0.14, 4, 6, 0.21, 0.16)

    def mended(s, on):
        s.put(on & (s.xs > 50) & (s.xs < 68) & (s.ys > 24) & (s.ys < 42), 4, "teal", -0.12)
        for k in range(50, 68, 3):
            s.dark(k, 24, k + 1, 25, 0.25)
            s.dark(k, 41, k + 1, 42, 0.25)
        s.s += on * ((s.xs // 7 + s.ys // 7) % 2 == 0) * 0.035
    cloth("w_sheet_b", 84, 64, [[(0, 0), (83, 0), (83, 63), (2, 63)]], "rose", mended, 9, 0.02, 3, 7, 0.26, 0.18)

    def shirt(w, h, arm):
        """Hung by its shoulders. The sleeves hang down on both sides."""
        a = arm
        return [[(a, 0), (w - a, 0), (w - a, h), (a, h)],
                [(a, 0), (a + 2, h * 0.24), (a * 0.55, h * 0.72), (0, h * 0.7), (a * 0.4, h * 0.1)],
                [(w - a, 0), (w - a - 2, h * 0.24), (w - a * 0.55, h * 0.72), (w - 1, h * 0.7), (w - a * 0.4, h * 0.1)]]

    def buttons(s, on):
        s.dark(22, 4, 23, 46, 0.12)
        for y in (9, 17, 25, 33):
            s.box(24, y, 25, y + 1, 5, "china", 0.2)
        s.put(on & (np.abs(s.xs - 22) + s.ys < 7), 0, "metal", -0.2)
        s.box(28, 13, 35, 20, 4, "teal", -0.12)
        s.s -= on * ((np.abs(s.xs - 10) < 1) | (np.abs(s.xs - 34) < 1)) * 0.14
    cloth("w_shirt", 45, 47, shirt(45, 46, 10), "teal", buttons, 5, -0.1, 2, 3, 0.45)

    def stripes(s, on):
        s.put(on & (s.ys % 8 < 3), 3.2, "china", -0.24)
        s.put(on & (np.hypot((s.xs - 20) / 6, s.ys / 4) < 1), 0, "metal", -0.2)
        s.s -= on * ((np.abs(s.xs - 9) < 1) | (np.abs(s.xs - 31) < 1)) * 0.14
    cloth("w_shirt_b", 41, 42, shirt(41, 41, 9), "metal", stripes, 6, -0.04, 1, 4, 0.5)

    def trousers(s, on):
        s.s -= on * (np.abs(s.xs - 8) < 1) * 0.1 + on * (np.abs(s.xs - 24) < 1) * 0.1
        s.box(2, 0, 30, 4, 4, "wood", 0.0)
        s.put(on & (np.hypot((s.xs - 8) / 5, (s.ys - 40) / 6) < 1), 4, "rust", -0.1)
    cloth("w_trousers", 32, 66, [[(1, 0), (31, 0), (31, 20), (29, 65), (18, 65), (16, 22), (14, 65), (3, 65), (1, 20)]], "wood", trousers, 7, -0.1, 2, 4, 0.6)

    def overalls(s, on):
        """Work clothes from the plant. The round badge is still clean."""
        s.s -= on * (np.abs(s.xs - 21) < 1) * (s.ys > 30) * 0.12
        s.box(9, 34, 33, 37, 4, "metal", -0.18)  # A belt.
        s.box(19, 34, 23, 37, 5, "ochre", 0.1)
        for x in (6, 28):
            s.box(x, 62, x + 9, 70, 4, "metal", -0.14)  # Patched knees.
        q = np.hypot(s.xs - 27, s.ys - 17)
        s.put(q < 5.4, 5, "china", 0.0, 0.0)
        s.put(q < 4.2, 5, "ochre", 0.08, 0.0)
        a = (np.arctan2(s.ys - 17, s.xs - 27) + math.pi / 2) % (math.tau / 3)
        s.put((q < 4.0) & (q > 1.3) & (a < math.tau / 6), 5, "metal", -0.45, 0.0)
        s.put(q < 0.9, 5, "metal", -0.45, 0.0)
    cloth("w_overalls", 42, 92, [[(10, 0), (32, 0), (34, 34), (37, 91), (24, 91), (21, 46), (18, 91), (5, 91), (8, 34)],
                                 [(10, 0), (12, 14), (5, 48), (0, 46), (4, 6)], [(32, 0), (30, 14), (37, 48), (41, 46), (38, 6)]],
          "teal", overalls, 8, -0.16, 2, 3, 0.55)

    def dress(s, on):  # A child's, for best. It was red once.
        for x in range(4, 30, 7):
            for y in range(20, 40, 7):
                s.box(x + (y // 7 % 2) * 3, y, x + 1 + (y // 7 % 2) * 3, y + 1, 4, "china", 0.0)
        s.box(9, 14, 23, 16, 5, "china", -0.1)
        s.put(on & (np.hypot((s.xs - 16) / 4, s.ys / 4) < 1), 0, "metal", -0.2)
    cloth("w_dress", 32, 40, [[(9, 0), (23, 0), (23, 15), (31, 38), (1, 38), (9, 15)], [(9, 0), (4, 3), (3, 10), (9, 9)], [(23, 0), (28, 3), (29, 10), (23, 9)]],
          "rust", dress, 10, -0.02, 1, 3, 0.7)

    for name, mat, seed in (("w_sock", "ochre", 11), ("w_sock_b", "rose", 12)):
        def sock(s, on):
            s.s += on * (s.ys < 4) * 0.1
            s.s -= on * ((s.ys // 3) % 2 == 0) * (s.ys > 5) * 0.09
        cloth(name, 13, 22, [[(1, 0), (8, 0), (8, 12), (12, 17), (11, 21), (5, 21), (1, 14)]], mat, sock, seed, -0.12, 0, 0, 0.9)

    def blanket(s, on):
        """The dog's. It has his paw prints on it, and he has chewed one corner off."""
        for k in (12, 36, 60):
            s.s -= on * (np.abs(s.xs - k) < 3) * 0.1
        for k in (10, 32):
            s.s -= on * (np.abs(s.ys - k) < 3) * 0.1
        for x, y, r in ((24, 20, 1.0), (46, 30, 1.0), (30, 42, 0.9)):
            pad = np.hypot((s.xs - x) / 3.4, (s.ys - y) / 2.6) < r
            for dx, dy in ((-4, -4), (-1.4, -5.6), (1.8, -5.6), (4.4, -4)):
                pad |= np.hypot(s.xs - x - dx, s.ys - y - dy) < 1.35
            s.put(on & pad, 3, "wood", -0.34, 0.1)
        for x, y in ((62, 48), (69, 42), (56, 50), (71, 34)):
            s.a = np.where(np.hypot(s.xs - x, s.ys - y) < 6, 0, s.a)
    cloth("w_blanket", 72, 50, [[(0, 0), (71, 0), (71, 49), (1, 49)]], "ochre", blanket, 13, -0.1, 1, 3, 0.24)

    def towel(s, on):
        for y in (32, 36, 40):
            s.s -= on * (np.abs(s.ys - y) < 1) * 0.16
    cloth("w_towel", 27, 48, [[(0, 0), (26, 0), (26, 47), (1, 47)]], "green", towel, 14, 0.0, 1, 5, 0.4)

    # One jumper, knitted again every autumn, always one size bigger. The last size is the one she never wore out.
    sizes = [(15, 16), (20, 21), (25, 26), (30, 31), (36, 37), (43, 43)]
    for i, (w, h) in enumerate(sizes):
        def jumper(s, on, w=w, h=h):
            s.s += on * (np.sin(s.ys * 1.5 + np.abs((s.xs % 4) - 2)) > 0.5) * 0.05
            s.s -= on * (s.ys > h - max(3, h * 0.1)) * 0.1
            s.put(on & (np.hypot((s.xs - w / 2) / (w * 0.13), s.ys / (h * 0.08)) < 1), 0, "metal", -0.2)
            k, cx, cy = w / 43, w / 2, h * 0.46  # The same little brown duck on every one.
            body = np.hypot((s.xs - cx) / (6.5 * k), (s.ys - cy - 2 * k) / (4 * k)) < 1
            head = np.hypot((s.xs - cx - 4.6 * k), (s.ys - cy + 3.4 * k)) < 3 * k
            s.put(on & (body | head), 4, "wood", -0.02, 0.0)
            s.box(cx + 7 * k, cy - 4 * k, cx + 10 * k, cy - 2.4 * k, 4, "ochre", 0.1)
        cloth("w_kid_%d" % i, w, h, shirt(w, h - 1, w * 0.22), ["ochre", "green", "ochre", "rose", "green", "ochre"][i], jumper, 20 + i, -0.02 - i * 0.012, 1 if i > 1 else 0, 2, 0.6)


# --------------------------------------------------------------------------- the blocks of flats
def balconies():
    s = Sheet(136, 18, 31)  # What you stand on: a slab, and the shadow under it.
    s.box(0, 0, 136, 5, 5, "china", -0.1)
    s.box(3, 5, 133, 13, 3, "grey", -0.08)
    s.box(8, 13, 128, 18, 1, "grey", -0.3)
    s.streaks(12, 0.12, 10)
    s.moss(0.5, 5)
    save(s.image(), "w_slab")

    s = Sheet(136, 40, 32)  # The railing, in front of you. You are smaller than the gaps are wide.
    s.box(0, 0, 136, 3, 5, "metal", 0.12)
    s.box(0, 34, 136, 36, 4, "metal", 0.0)
    for x in range(1, 136, 12):
        bent = 2 * math.sin(x * 1.7)
        s.put((np.abs(s.xs - x - bent * np.sin(s.ys / 40 * math.pi)) < 1) & (s.ys < 40), 4, "metal", -0.02)
    for x in (0, 133):
        s.box(x, 0, x + 3, 40, 5, "metal", 0.04)
    rusty = noise(136, 40, 18, 12, 33, 4) > 0.58
    s.m = np.where(rusty & (s.a > 0), ID["rust"], s.m)
    img = s.image()
    d = ImageDraw.Draw(img)
    r = random.Random(6)
    for x0 in (14, 96):  # Bindweed.
        for _ in range(7):
            x, y = x0 + r.randint(-10, 16), 38
            for _ in range(r.randint(10, 34)):
                d.point([(x, y)], fill=rgb("#36483d") + (255,))
                if r.random() < 0.3:
                    d.rectangle([x - 1, y, x + 1, y + 1], fill=rgb(r.choice(["#4a5c44", "#5f6d48", "#77784a"])) + (255,))
                x, y = max(0, min(135, x + r.choice([-1, 0, 0, 1]))), y - 1
    save(img, "w_rail")

    s = Sheet(48, 34, 34)  # An air conditioner. The drip has drawn a line down the house.
    s.box(1, 0, 47, 25, 4, "china", -0.18)
    s.box(0, 0, 48, 3, 6, "china", -0.02)
    q = np.hypot(s.xs - 17, s.ys - 14)
    s.put(q < 9.4, 1, "metal", -0.2)
    s.s += (q < 9.4) * ((np.floor(q * 0.5) % 2 == 0) * 0.14)
    a = np.arctan2(s.ys - 14, s.xs - 17)
    s.put((q < 8) & (np.sin(a * 3 + q * 0.16) > 0.6), 2, "metal", 0.0)
    s.put(q < 2, 4, "rust", 0)
    for y in range(7, 23, 3):
        s.box(31, y, 44, y + 1, 1, "metal", -0.16)
    for x in (7, 37):
        s.put((s.xs >= x) & (s.xs < x + 3) & (s.ys >= 25) & (s.ys < 34), 3, "rust", -0.1)
    s.box(4, 25, 44, 28, 5, "rust", -0.04)
    s.streaks(12, 0.14, 18)
    s.moss(0.3, 8)
    save(s.image(), "w_cooler")

    img = Image.new("RGBA", (72, 40))  # A window box. Nobody waters it, and it never minded.
    s = Sheet(72, 40, 35)
    s.box(2, 24, 70, 37, 4, "rust", -0.02)
    s.box(0, 22, 72, 26, 6, "rust", 0.06)
    s.box(10, 37, 14, 40, 3, "metal", -0.1)
    s.box(58, 37, 62, 40, 3, "metal", -0.1)
    s.moss(0.4, 3)
    box = s.image()
    d = ImageDraw.Draw(img)
    r = random.Random(17)
    for _ in range(46):
        x, tall = r.randint(4, 67), r.randint(5, 20)
        lean = r.uniform(-0.4, 0.4)
        c = r.choice(["#36483d", "#4a5c44", "#5f6d48", "#77784a", "#8b8f5a"])
        for k in range(tall):
            d.point([(x + lean * k, 23 - k)], fill=rgb(c) + (255,))
        if r.random() < 0.3:
            d.rectangle([x + lean * tall - 1, 22 - tall, x + lean * tall + 1, 24 - tall], fill=rgb(r.choice(["#b59f93", "#d5b875", "#b8944f", "#957f7c"])) + (255,))
    img.alpha_composite(box)
    save(img, "w_flowers")

    img = Image.new("RGBA", (86, 46))  # Pots that someone meant to take along.
    s = Sheet(86, 46, 36)
    for x, w, h, m in ((4, 22, 20, "rust"), (30, 16, 14, "ochre"), (58, 24, 24, "rust")):
        s.put((s.ys > 46 - h) & (np.abs(s.xs - x - w / 2) < w / 2 - (s.ys - 46 + h) * 0.16), 5 - np.abs(s.xs - x - w / 2) * 0.25, m, 0.0)
        s.box(x - 1, 46 - h, x + w + 1, 50 - h, 6, m, 0.08)
    s.moss(0.36, 2)
    pots = s.image()
    d = ImageDraw.Draw(img)
    for x, y, rad, n in ((14, 18, 11, 120), (38, 26, 7, 50), (70, 12, 12, 150)):
        d.line([(x, y), (x, 40)], fill=rgb("#4c4237") + (255,), width=2)
        leaves(d, x, y, rad, r, ["#36483d", "#4a5c44", "#5f6d48", "#77784a"], n, (1, 3))
        leaves(d, x + 2, y - 4, rad * 0.6, r, ["#7d8a58", "#9a9258"], n // 5, (1, 2))
    img.alpha_composite(pots)
    save(img, "w_pots")


def frame(s, x, y, w, h):
    s.box(x - 5, y - 5, x + w + 5, y, 4, "china", -0.14)
    s.box(x - 5, y, x, y + h, 4, "china", -0.2)
    s.box(x + w, y, x + w + 5, y + h, 4, "china", -0.1)


def windows():
    """The three windows that matter: where you came from, where you are going, and the lit one."""
    s = Sheet(66, 104, 41)  # The balcony door you came out of. Stairs go down behind it.
    s.box(5, 5, 61, 104, 0, "metal", -0.42)
    s.s += ((s.xs > 5) & (s.xs < 61)) * np.clip((s.ys - 60) / 60, 0, 1) * 0.1
    for k in range(6):  # Steps into the dark.
        s.box(12, 98 - k * 7, 54 - k * 4, 100 - k * 7, 2, "grey", -0.18 - k * 0.05)
    frame(s, 5, 5, 56, 99)
    s.put((s.xs > 46) & (s.xs < 61) & (s.ys > 5 + (61 - s.xs) * 0.35), 4 + (61 - s.xs) * 0.12, "wood", -0.1)  # The door, open inwards.
    s.box(50, 22, 57, 56, 1, "glass", -0.06)
    s.box(48, 60, 50, 66, 6, "ochre", 0.1)
    s.streaks(10, 0.1, 50)
    save(s.image(), "w_way_down")

    s = Sheet(66, 104, 43)  # A balcony door that nobody opened again.
    s.box(5, 5, 61, 104, 1, "wood", -0.12)
    s.box(12, 13, 54, 66, 0, "glass", -0.1, 0.2)
    refl = (s.xs + s.ys * 0.7) % 60
    s.s += ((s.xs > 12) & (s.xs < 54) & (s.ys > 13) & (s.ys < 66)) * ((refl < 13) * 0.2 + (np.abs(refl - 19) < 2) * 0.12)
    s.put((s.xs >= 12) & (s.xs < 26 + np.sin(s.ys * 0.1) * 2) & (s.ys >= 13) & (s.ys < 66), 0.6 + np.sin(s.xs * 1.1) * 0.6, "rose", -0.2)
    s.box(32, 13, 34, 66, 2.6, "wood", -0.05)
    s.box(12, 74, 54, 96, 0, "wood", -0.2)
    s.box(14, 76, 52, 94, 1, "wood", -0.1)
    s.box(55, 58, 58, 68, 6, "ochre", 0.1)
    frame(s, 5, 5, 56, 99)
    s.streaks(12, 0.1, 50)
    s.moss(0.24, 5)
    save(s.image(), "w_shut_door")

    def casement(s, x0, x1, y0, y1, lean):
        """Half of a window, swung open towards you."""
        slope = (s.xs - x0) * lean
        on = (s.xs >= x0) & (s.xs < x1) & (s.ys >= y0 + slope) & (s.ys < y1 + slope)
        s.put(on, 5, "china", -0.1)
        s.put(on & (s.xs >= x0 + 3) & (s.xs < x1 - 3) & (s.ys >= y0 + slope + 4) & (s.ys < y1 + slope - 4), 3, "glass", 0.04)
        s.put(on & (np.abs(s.ys - (y0 + y1) / 2 - slope) < 2), 5, "china", -0.12)

    s = Sheet(112, 110, 42)  # The way in. Pale light from a stairwell.
    s.box(27, 8, 85, 98, 0, "glass", -0.24, 0.15)
    glow = np.clip(1 - np.hypot((s.xs - 62) / 40, (s.ys - 74) / 60), 0, 1)
    s.s += ((s.xs > 27) & (s.xs < 85) & (s.ys > 8) & (s.ys < 98)) * glow * 0.42
    for k in range(5):  # A banister, seen through it.
        s.box(36 + k * 10, 62 - k * 6, 38 + k * 10, 98, 1, "wood", -0.26)
    s.put((np.abs(s.ys - 62 + (s.xs - 36) * 0.6) < 2) & (s.xs > 30) & (s.xs < 84), 2, "wood", -0.1)
    frame(s, 27, 8, 58, 90)
    casement(s, 6, 24, 6, 92, 0.34)
    casement(s, 88, 106, 12, 98, -0.34)
    s.box(20, 98, 92, 104, 6, "china", 0.0)
    s.dark(22, 104, 90, 110, 0.2)
    s.moss(0.24, 7)
    save(s.image(), "w_way_in")

    img = Image.new("RGBA", (72, 100))  # The only light in the city, from the courtyard side. Net curtains.
    d = ImageDraw.Draw(img)
    ys, xs = np.mgrid[0:88, 0:62].astype(float)
    near = np.clip(1 - np.hypot((xs - 20) / 52, (ys - 46) / 64), 0, 1)
    v = 0.34 + near * 0.62 + (np.sin(xs * 1.25) > 0.2) * 0.05 + (np.sin(xs * 0.5) * 0.04)
    pal = np.array([rgb(c) for c in ("#5a3524", "#7d4c2b", "#a46a35", "#cc8f48", "#eeb566", "#ffd68c")])
    i = np.clip(np.floor(v * 5 + bayer(88, 62) * 0.9), 0, 5).astype(int)
    glass = np.zeros((88, 62, 4), np.uint8)
    glass[..., :3] = pal[i]
    glass[..., 3] = 255
    # Shadows on the net curtain: a lamp, the radio on its table, and the back of a chair that isn't empty.
    dark = np.zeros((88, 62), bool)
    dark |= (ys > 62) & (ys < 65) & (xs < 30)
    dark |= (ys > 46) & (ys <= 62) & (xs > 7) & (xs < 26)
    dark |= (np.abs(xs - 25 - (46 - ys) * 0.36) < 0.8) & (ys > 26) & (ys <= 46)
    side = np.abs(xs - 45)
    dark |= (ys > 53 + np.clip(side - 9, 0, 9) ** 2 * 0.3) & (side < 14)  # A wing chair.
    dark |= (ys > 70) & (side < 17)
    dark |= np.hypot(xs - 43.5, (ys - 46) * 0.9) < 5.2  # His head has sunk to one side, and he still has his cap on.
    dark |= (ys > 38) & (ys < 43 + (xs - 43) * 0.12) & (np.abs(xs - 43.5) < 6.4)
    glass[dark, :3] = (glass[dark, :3] * 0.44 + np.array(rgb("#2a1620")) * 0.3).astype(np.uint8)
    glass[50:54, 19:23, :3] = rgb("#ffe9b0")  # Its dial.
    img.paste(Image.fromarray(glass), (5, 5))
    for r in ((0, 0, 71, 4), (0, 0, 4, 97), (67, 0, 71, 97), (34, 5, 36, 92), (5, 34, 66, 36)):
        d.rectangle(r, fill=rgb("#5a4c4c") + (255,))
        d.line([(r[0], r[1]), (r[2], r[1])], fill=rgb("#e8b47a") + (255,))
    d.rectangle((0, 93, 71, 99), fill=rgb("#8b8e96") + (255,))
    d.line([(0, 93), (71, 93)], fill=rgb("#ffe0ac") + (255,))
    save(img, "w_lit")


def walls():
    for i, mat in enumerate(("grey", "rose", "green")):  # The same walls as the houses on the street, without a window.
        s = Sheet(110, 190, 150 + i)
        s.put(np.ones((190, 110), bool), 1 + s.n * 0.8, mat, -0.02, 0.34)
        row = s.ys // 7
        joint = (s.ys % 7 == 6) | ((s.xs + (row % 2) * 7) % 14 == 13)
        peel = noise(110, 190, 60, 46, 170 + i, 4) - np.abs(s.xs - 55) / 500 > 0.6
        s.put(peel, np.where(joint, -0.6, 0.3), "rose" if mat != "rose" else "grey", -0.16, 0.4)
        s.box(0, 0, 110, 5, 3, mat, 0.1)
        s.dark(0, 5, 110, 10, 0.12)
        s.streaks(22, 0.1, 80)
        s.grow(noise(110, 190, 38, 60, 190 + i, 5) + (s.ys / 190) * 0.05 > 0.7)
        save(s.image(0.42, 0.14), "w_bare_%d" % i)

    s = Sheet(30, 190, 51)  # Round the corner of a block: its side, in shadow, with a drainpipe.
    s.box(0, 0, 30, 190, 1, "grey", -0.2)
    s.box(0, 0, 30, 5, 3, "grey", -0.06)
    s.box(12, 0, 18, 190, 5 - 0, "rust", -0.12)
    s.box(12, 0, 14, 190, 4, "rust", -0.24)
    for y in (30, 125):
        s.box(9, y, 21, y + 5, 6, "metal", -0.02)
    s.streaks(24, 0.12, 80)
    s.grow(noise(32, 190, 14, 40, 52, 4)[:, :30] > 0.66)
    save(s.image(0.4, 0.12), "w_corner")

    s = Sheet(70, 16, 53)  # An iron arm with a pulley, for the washing.
    s.box(0, 4, 60, 8, 4, "rust", -0.02)
    s.put(np.abs(s.ys - 16 + s.xs * 0.45) < 1.4, 3, "rust", -0.14)
    q = np.hypot(s.xs - 62, s.ys - 7)
    s.put(q < 6, 5, "metal", 0.02)
    s.put(q < 3.6, 2, "metal", -0.24)
    s.put(q < 1.4, 6, "rust", 0.1)
    s.box(0, 0, 4, 16, 5, "metal", -0.04)
    save(s.image(), "w_arm")


def mast():
    s = Sheet(30, 60, 61)  # A drying mast: iron lattice, one piece of it.
    for x in (2, 24):
        s.box(x, 0, x + 4, 60, 5, "metal", -0.02)
        s.box(x, 0, x + 1, 60, 4, "metal", -0.16)
    for k in (-1, 1):
        s.put((np.abs(s.ys - 30 - (s.xs - 15) * k * 1.32) < 1.5) & (s.xs > 5) & (s.xs < 25) & (s.a == 0), 3, "metal", -0.1)
    s.box(4, 0, 26, 3, 4, "metal", 0.0)
    s.m = np.where((noise(32, 60, 14, 22, 62, 4)[:, :30] > 0.52) & (s.a > 0), ID["rust"], s.m)
    save(s.image(), "w_mast")

    s = Sheet(172, 22, 63)  # Its arms, with a pulley at each end.
    s.box(6, 6, 166, 11, 5, "metal", 0.02)
    for x, k in ((86, 1), (86, -1)):
        s.put((np.abs(s.ys - 21 + np.abs(s.xs - x) * 0.32) < 1.4) & ((s.xs - x) * k > 0) & (np.abs(s.xs - x) < 46), 3, "metal", -0.12)
    for x in (6, 166):
        q = np.hypot(s.xs - x, s.ys - 9)
        s.put(q < 6, 5, "metal", 0.06)
        s.put(q < 3.6, 2, "metal", -0.22)
        s.put(q < 1.4, 6, "rust", 0.1)
    s.m = np.where((noise(172, 22, 16, 9, 64, 4) > 0.54) & (s.a > 0), ID["rust"], s.m)
    save(s.image(), "w_arms")

    s = Sheet(92, 14, 65)  # Somewhere for the man who oils the pulleys to stand.
    s.box(0, 0, 92, 4, 5, "metal", 0.1)
    s.box(2, 4, 90, 8, 2, "metal", -0.2)
    for x in range(4, 90, 6):
        s.box(x, 4, x + 2, 8, 4, "metal", -0.04)
    for x in (14, 72):
        s.box(x, 8, x + 5, 14, 3, "metal", -0.1)
    s.m = np.where((noise(92, 32, 14, 9, 66, 4)[:14] > 0.55) & (s.a > 0), ID["rust"], s.m)
    s.moss(0.3, 4)
    save(s.image(), "w_stand")


def canvas():
    """Wide cloth that sags: seen from the front, it repeats sideways."""
    ys, xs = np.mgrid[0:36, 0:128]
    s = Sheet(128, 36, 71)  # An army tarpaulin, patched, with eyelets.
    hem = 26 + np.abs((xs % 32) - 16) * 0.34 + np.sin(xs * math.tau / 128 * 3) * 1.4
    s.put(s.ys < hem, 3 + np.sin(xs * math.tau / 32) * 0.8 + np.sin(xs * math.tau / 128 * 5 + ys * 0.3) * 0.6, "green", -0.1)
    s.s -= (s.ys < hem) * (s.ys / 36) * 0.16
    s.box(0, 0, 128, 3, 5, "green", 0.08)
    s.box(40, 8, 58, 22, 4, "wood", -0.1)
    s.box(96, 12, 108, 24, 4, "teal", -0.16)
    for x in range(0, 128, 32):
        s.put(np.hypot(s.xs - x - 0.5, s.ys - 5) < 2, 5, "metal", 0.1)
        s.put(np.hypot(s.xs - x - 0.5, s.ys - 5) < 1, 0, "metal", -0.4)
    s.streaks(20, 0.1, 18)
    save(s.image(), "w_tarp")
    s = Sheet(128, 36, 72)  # The awning of a shop that sold fruit.
    hem = 30 - np.abs((xs % 16) - 8) ** 2 * 0.08
    s.put(s.ys < hem, 3 + np.sin(xs * math.tau / 64) * 0.5, "china", -0.22)
    s.put((s.ys < hem) & (xs % 32 < 16), 3, "ochre", -0.1)
    s.s -= (s.ys < hem) * np.where(s.ys > 20, 0.1, 0)
    s.box(0, 0, 128, 3, 5, "metal", 0.0)
    s.streaks(26, 0.12, 22)
    s.moss(0.3, 5)
    save(s.image(), "w_awning")


# --------------------------------------------------------------------------- further away
def courtyards():
    """The next blocks behind these ones, and the ones behind them."""
    for i, (c, dark, lit, mist, most) in enumerate((("#39425f", "#2b3350", "#565c7a", "#8f85a0", 0.62), ("#4c5474", "#3c4465", "#70728f", "#c4a6a8", 0.74))):
        img = Image.new("RGBA", (330, 900))
        d = ImageDraw.Draw(img)
        r = random.Random(80 + i)
        tower_block(d, 6, 40, 318, 900, c, dark, lit, r, (32, 48) if i == 0 else (24, 36), (17, 25) if i == 0 else (11, 17))
        for y in range(74 if i == 0 else 60, 860, 48 if i == 0 else 36):  # Sills and balconies.
            for x in range(11, 300, 32 if i == 0 else 24):
                if r.random() < 0.26:
                    d.rectangle([x - 4, y - 8, x + 24, y + 5], fill=rgb(r.choice([dark, lit, c])) + (255,))
                    d.line([(x - 4, y - 8), (x + 24, y - 8)], fill=rgb(lit) + (255,))
        d.rectangle([0, 36, 330, 41], fill=rgb(lit) + (255,))
        for _ in range(16):
            x, y = r.randint(10, 320), r.randint(40, 700)
            leaves(d, x, y, r.randint(8, 24), r, ["#3b4a4e", "#4a5650"] if i == 0 else ["#5d6860", "#4d5a5c"], 60, (2, 4))
        img = edge_light(img, "#a99aa8", 0.3)
        save(haze(img, 200, 860, mist, most), "w_block_%d" % i)


FAR = ["sheet", "shirt", "shirt_b", "trousers", "towel", "sheet_b", "dress", "overalls", "blanket"]


def far_washing():
    """The same washing seen through the haze, in cells of 100. Two rows: near, and further away."""
    out = Image.new("RGBA", (100 * len(FAR), 200))
    for j, (mist, most) in enumerate((("#5a6184", 0.72), ("#9d92a8", 0.76))):
        for i, name in enumerate(FAR):
            a = np.array(Image.open(os.path.join(OUT, "w_%s.png" % name))).astype(float)
            a[..., :3] = a[..., :3] * (1 - most) + np.array(rgb(mist)) * most
            img = Image.fromarray(a.astype(np.uint8))
            out.paste(img, (i * 100 + 50 - img.width // 2, j * 100))
    save(out, "w_far")


if __name__ == "__main__":
    for step in (washing, balconies, windows, walls, mast, canvas, courtyards, far_washing):
        step()
    print("Wrote the washing lines art to", os.path.normpath(OUT))

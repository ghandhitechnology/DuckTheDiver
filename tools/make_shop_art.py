"""Makes the pixel art for the supermarket and for the curtain bat's face.

Run from the project folder:  python3 tools/make_shop_art.py
Needs Pillow and numpy. It borrows the city's palettes and its way of painting with light.
"""
import math
import random

import numpy as np
from PIL import Image, ImageDraw

import make_city_art as city
from make_art import noise, rgb, save

# Colours only the shop has: cold light behind glass, and the third label of the tin crabs' cans.
for _name, _tones in {
    "ice": ["#0f2036", "#183757", "#255a80", "#3f88a8", "#74b9cc", "#aedde2", "#eafaf4"],
    "violet": ["#1c1a2c", "#2d2942", "#443d60", "#5f5680", "#7a6a9a", "#a093b8", "#cdc4d4"],
    "card": ["#241b1a", "#3d2e28", "#5d4738", "#80644a", "#a5865f", "#c4a77d", "#dfc8a2"],
    "night": ["#0b1018", "#111924", "#192431", "#243140", "#334353", "#485a69", "#66798a"],
}.items():
    city.ID[_name] = len(city.ID)
    city.PAL[_name] = _tones
    city.TABLE = np.append(city.TABLE, np.array([[rgb(c) for c in _tones]], dtype=np.uint8), 0)
Sheet, ID = city.Sheet, city.ID


def out(s, name, base=0.44, strength=0.17):
    img = s.image(base, strength)
    save(img, name)
    return img


# --------------------------------------------------------------------------- the building
def wall():
    """The back wall, 620 high, from the skirting board up to the steel under the roof."""
    s = Sheet(256, 620, 31)
    up = 620 - s.ys  # Height above the floor.
    s.put(up > 0, 1, "green", -0.12, 0.3)
    s.put(up > 318, 1 + ((s.xs % 16) < 8) * 1.2, "night", 0.1, 0.4)  # Bare metal sheets, high up.
    tile = (up <= 118) & (up > 14)
    s.put(tile, np.where((up % 13 < 1) | ((s.xs + (up // 13 % 2) * 8) % 16 < 1), 0, 1.3), "china", -0.27, 0.36)
    s.put((up <= 128) & (up > 118), 2.6, "teal", -0.06)
    s.put((up <= 14), 2.6, "metal", -0.12)
    s.put((up <= 330) & (up > 312), 5 - np.abs(up - 321) * 0.2, "metal", -0.08)
    for q in range(8, 256, 16):
        s.put(np.hypot(s.xs - q, up - 321) < 1.6, 7, "metal", 0.02)
    s.box(0, 0, 13, 620, 5, "metal", -0.12)  # A column every 256 pixels.
    s.box(4, 0, 9, 620, 2.5, "metal", -0.2)
    s.box(120, 0, 124, 292, 3, "metal", -0.05)  # A pipe that comes down and turns.
    peel = noise(256, 620, 60, 50, 8, 4)
    s.put((peel > 0.68) & (up > 128) & (up < 312) & (s.xs > 13), 0.2, "grey", -0.24, 0.5)
    s.put((noise(256, 620, 30, 26, 18, 4) > 0.72) & tile, -0.4, "grey", -0.26, 0.4)
    s.streaks(130, 0.08, 130)
    s.s -= np.clip((60 - up) / 60, 0, 1) * 0.08
    s.grow((noise(256, 620, 34, 24, 28, 4) + np.clip((70 - up) / 70, 0, 1) * 0.2 + np.clip((up - 270) / 50, 0, 1) * (up < 312) * 0.12 - (up > 312) * 0.3) > 0.83)
    out(s, "shop_wall", 0.4, 0.1)


def floors():
    s = Sheet(64, 64, 41)
    s.put(s.ys >= 0, noise(64, 64, 10, 9, 6, 3) * 1.4, "night", 0.02, 0.6)
    for _ in range(18):
        x, y = s.r.randrange(60), s.r.randrange(62)
        s.box(x, y, x + s.r.randint(2, 6), y + 2, 2.2, "grey", -0.3)
    out(s, "shop_fill")
    s = Sheet(256, 16, 42)  # Two colours of floor tiles, seen from the side.
    pick = (s.xs // 16) % 2 == 0
    s.put((s.ys >= 1) & (s.ys < 5), 3, "china", -0.02)
    s.put((s.ys >= 1) & (s.ys < 5) & pick, 3, "teal", -0.02)
    s.put((s.ys >= 1) & (s.ys < 5) & (s.xs % 16 < 1), 0, "metal", -0.3)
    s.put(s.ys >= 5, 1.4, "night", 0.06)
    s.put((s.ys > 10 + noise(256, 16, 22, 30, 7, 3) * 7), 1, "night", -0.1)
    for x in (52, 140, 212):  # Tiles that came loose.
        s.box(x, 1, x + 11, 5, 0.4, "road", -0.12)
        s.box(x + 2, 0, x + 7, 2, 3, "moss", 0.06)
    s.moss(0.3, 9)
    out(s, "shop_top")
    s = Sheet(128, 18, 43)  # The gallery's edge: tiles, a steel beam, and plaster coming off.
    s.box(0, 0, 128, 4, 3, "china", -0.06)
    s.put((s.ys < 4) & ((s.xs // 16) % 2 == 0), 3, "teal", -0.04)
    s.box(0, 4, 128, 16, 2, "metal", -0.02)
    s.box(0, 4, 128, 6, 4, "metal", 0.08)
    s.box(0, 14, 128, 16, 4, "metal", -0.04)
    for x in range(6, 128, 20):
        s.put(np.hypot(s.xs - x, s.ys - 10) < 1.8, 5, "metal", 0.12)
    s.a = np.where(s.ys >= 16, 0, s.a)
    s.streaks(14, 0.12, 10)
    s.moss(0.4, 5)
    out(s, "shop_deck")
    s = Sheet(256, 26, 44)  # A hung ceiling. Half of the panels are gone.
    s.box(0, 0, 256, 3, 3, "metal", 0.04)
    for i in range(8):
        x = i * 32
        s.box(x, 0, x + 2, 9, 4, "metal", 0.08)
        if i in (2, 5, 6):
            for k in range(5):  # Wires where a panel was.
                q = x + 6 + k * 5
                ln = s.r.randint(5, 24)
                s.box(q, 3, q + 1, ln, 2, "metal", -0.2)
            continue
        s.box(x + 2, 3, x + 32, 8, 2.4, "china", -0.2 - (i % 3) * 0.05)
        s.dark(x + 2, 7, x + 32, 8, 0.2)
    s.moss(0.24, 6)
    out(s, "shop_ceiling")


def shutter():
    """The shop's own shutter, seen from inside. One corner is bent up, and the evening comes in under it."""
    s = Sheet(176, 164, 51)
    s.box(0, 0, 176, 164, 3, "metal", -0.22)
    s.box(12, 22, 164, 164, 1, "metal", -0.1)
    slat = (s.xs > 12) & (s.xs < 164) & (s.ys > 22)
    s.z = np.where(slat, 1 + (8 - s.ys % 9) * 0.28, s.z)
    s.box(4, 0, 172, 22, 6, "metal", -0.04)
    s.box(4, 18, 172, 22, 7, "teal", -0.06)
    for x in (0, 164):
        s.box(x, 0, x + 12, 164, 6, "metal", -0.06)
    s.streaks(60, 0.12, 60)
    rust = noise(176, 164, 24, 40, 5, 4) + (s.ys / 164) * 0.16 > 0.76
    s.m = np.where(rust & slat, ID["rust"], s.m)
    edge = 164 - np.clip((s.xs - 60) / 96, 0, 1) ** 1.6 * 62  # The bent corner.
    gap = (s.xs > 58) & (s.xs < 164) & (s.ys > edge)
    lip = (s.xs > 58) & (s.xs < 164) & (np.abs(s.ys - edge + 2) < 3.2)
    s.put(lip, 7, "metal", 0.1)
    s.a = np.where(gap, 0, s.a)
    s.moss(0.2, 7)
    out(s, "shop_shutter")


def window():
    """A shop window's frame. The glass is left out, so the real sky shows through."""
    s = Sheet(172, 150, 52)
    s.box(0, 0, 172, 150, 4, "metal", -0.1)
    s.box(0, 0, 172, 4, 6, "metal", 0.04)
    s.box(0, 138, 172, 144, 7, "china", -0.04)  # The sill.
    s.box(0, 144, 172, 150, 3, "metal", -0.2)
    s.cut(8, 8, 164, 138)
    for x in (58, 110):
        s.box(x, 8, x + 4, 138, 4, "metal", -0.06)
    s.box(8, 40, 164, 43, 4, "metal", -0.06)
    r = random.Random(3)
    for x, y, w, h, sx, sy in ((114, 43, 50, 95, 1, 1), (8, 8, 50, 32, -1, -1)):  # What is left of the broken panes.
        cx, cy = x + w * (0.35 if sx > 0 else 0.6), y + h * (0.42 if sy > 0 else 0.6)
        a = np.arctan2(s.ys - cy, s.xs - cx)
        jag = min(w, h) * 0.5 * (0.72 + 0.5 * np.abs(((a * 2.6) % 2) - 1))
        pane = (s.xs >= x) & (s.xs < x + w) & (s.ys >= y) & (s.ys < y + h)
        s.put(pane & (np.hypot(s.xs - cx, s.ys - cy) > jag) & ((s.xs + s.ys) % 9 < 2), 2, "glass", 0.24)
        s.put(pane & (np.abs(np.hypot(s.xs - cx, s.ys - cy) - jag) < 0.9), 3, "glass", 0.4)
    for x, y in ((14, 104), (66, 96)):  # Old prices, still stuck to the glass.
        s.box(x, y, x + 24, y + 30, 1, "china", -0.18)
        s.box(x + 4, y + 5, x + 20, y + 14, 1, "ochre", -0.16)
        for k in range(3):
            s.box(x + 4, y + 18 + k * 3, x + 20 - k * 4, y + 19 + k * 3, 1, "metal", -0.1)
    s.streaks(24, 0.1, 40)
    s.moss(0.36, 8)
    out(s, "shop_window")


# --------------------------------------------------------------------------- shelves and what is on them
def shelf_parts():
    s = Sheet(64, 42, 61)  # The back of a shelf: metal sheet full of holes.
    s.put(s.ys >= 0, 1.2, "night", 0.05, 0.3)
    s.put((s.xs % 8 < 2) & (s.ys % 7 < 2), -0.6, "night", -0.14)
    s.s -= np.clip((14 - s.ys) / 14, 0, 1) * 0.14  # The board above throws a shadow.
    out(s, "shop_back", 0.4, 0.09)
    s = Sheet(128, 10, 62)  # One board, with its row of price tags.
    s.box(0, 0, 128, 3, 4, "metal", 0.1)
    s.box(0, 3, 128, 8, 3, "metal", -0.04)
    x = 3
    while x < 118:
        w = s.r.choice([9, 9, 13])
        if s.r.random() < 0.62:
            s.box(x, 3, x + w, 7, 4, s.r.choice(["china", "china", "ochre"]), -0.02 - s.r.random() * 0.14)
        x += w + s.r.randint(3, 16)
    s.box(0, 8, 128, 10, 1, "metal", -0.26)
    s.streaks(14, 0.12, 8)
    s.moss(0.3, 4)
    out(s, "shop_board")
    s = Sheet(8, 64, 63)
    s.box(0, 0, 8, 64, 4, "metal", 0.0)
    s.box(2, 0, 6, 64, 5, "metal", 0.02)
    s.put((np.abs(s.xs - 3.5) < 1) & (s.ys % 8 < 4), 0, "metal", -0.3)
    out(s, "shop_post")


def can(s, x, y, mat, shade=0.0):
    """Exactly the size of the can a tin crab lives in, so nobody can tell them apart."""
    s.box(x, y, x + 14, y + 10, 4, "metal", 0.12 + shade)
    s.box(x + 4, y, x + 13, y + 10, 4.4, mat, 0.08 + shade)
    s.box(x + 4, y + 3, x + 13, y + 6, 4.4, "ochre", 0.36 + shade)
    s.box(x, y, x + 14, y + 1, 5, "metal", 0.34 + shade)
    s.box(x, y + 9, x + 14, y + 10, 3, "metal", -0.2 + shade)
    s.box(x, y + 1, x + 1, y + 9, 5, "metal", 0.3 + shade)


GOODS = ["cans", "tins", "boxes", "bottles", "jars", "towels", "bare", "milk", "stores"]


def goods():
    """Rows of things to buy, 34 pixels high. Every row repeats after 256 pixels."""
    sheet = Image.new("RGBA", (256, 34 * len(GOODS)))
    for i, kind in enumerate(GOODS):
        s = Sheet(256, 34, 70 + i)
        r = random.Random(80 + i)
        if kind in ("cans", "tins"):
            mat = "teal" if kind == "cans" else "violet"
            for c in range(18):
                stack = 3 if kind == "cans" else r.choice([0, 1, 2, 2, 3])
                if r.random() < 0.12:
                    stack = max(0, stack - 1)
                for k in range(stack):
                    can(s, c * 14 + (k % 2) * 0, 24 - k * 10, mat, -0.03 * k)
        elif kind == "boxes":
            x = 2
            while x < 238:
                w, h = r.randint(11, 19), r.randint(20, 32)
                m = r.choice(["teal", "ochre", "rose", "violet", "green", "china"])
                if r.random() < 0.86:
                    s.box(x, 34 - h, x + w, 34, 3 + r.random() * 2, m, r.uniform(-0.12, 0.04))
                    s.box(x + 2, 37 - h, x + w - 2, 42 - h, 5, "china", -0.04)
                    s.put(np.hypot(s.xs - x - w / 2, (s.ys - 45 + h)) < 3, 5, "ochre", 0.05)
                    s.box(x + w - 1, 34 - h, x + w, 34, 2, m, -0.3)
                x += w + r.choice([0, 0, 1, 1, 9])
        elif kind == "bottles":
            x = 3
            while x < 246:
                h = r.randint(22, 30)
                m = r.choice(["green", "ice", "ochre", "green"])
                if r.random() < 0.8:
                    s.box(x, 34 - h + 9, x + 7, 34, 4, m, -0.08)
                    s.box(x + 2, 34 - h, x + 5, 34 - h + 9, 4, m, -0.02)
                    s.box(x + 2, 33 - h, x + 5, 35 - h, 5, "metal", 0.2)
                    s.box(x, 22, x + 7, 28, 5, "china", -0.1)
                    s.box(x + 1, 34 - h + 10, x + 2, 32, 5, m, 0.3)
                x += r.choice([8, 8, 8, 9, 20])
        elif kind == "jars":
            x = 3
            while x < 244:
                if r.random() < 0.78:
                    for k in range(r.choice([1, 1, 2])):
                        y = 21 - k * 14
                        s.box(x, y, x + 11, y + 13, 4, "glass", 0.0)
                        s.box(x + 2, y + 4 + r.randint(0, 4), x + 9, y + 12, 3, r.choice(["moss", "rust", "moss", "ochre"]), -0.06)
                        s.box(x, y - 1, x + 11, y + 2, 5, "metal", 0.1)
                        s.box(x + 1, y + 3, x + 2, y + 10, 5, "glass", 0.34)
                x += r.choice([12, 12, 13, 25])
        elif kind == "towels":
            x = 2
            while x < 238:
                n = r.choice([0, 1, 1, 1])
                for k in range(n):
                    s.box(x, 10, x + 15, 34, 4 - 0, "china", 0.02)
                    s.z -= ((s.xs >= x) & (s.xs < x + 15) & (s.ys >= 10)) * np.abs(s.xs - x - 7) * 0.22
                    s.put(np.hypot((s.xs - x - 7) / 7, (s.ys - 10) / 2.6) < 1, 5, "china", 0.12)
                    s.put(np.hypot((s.xs - x - 7) / 2, (s.ys - 10) / 1) < 1, 0, "card", -0.2)
                    if r.random() < 0.35:  # One has come undone.
                        s.box(x + 13, 14, x + 17, 34, 4, "china", 0.0)
                x += 17 if n else 15
        elif kind == "bare":
            for x, w in ((20, 26), (92, 12), (150, 30), (214, 18)):
                s.box(x, 34 - w * 0.4, x + w, 34, 3, "card", -0.14)
                s.box(x, 34 - w * 0.4, x + w, 36 - w * 0.4, 4, "card", 0.02)
            for x in (62, 128):
                can(s, x, 24, "teal", -0.06)
            for q in range(26):  # A cobweb in the corner.
                s.box(246 - q * 0.9, q * 0.8, 247 - q * 0.9, q * 0.8 + 1, 2, "china", -0.22)
                s.box(255 - q * 0.36, q, 256 - q * 0.36, q + 1, 2, "china", -0.22)
        elif kind == "milk":
            x = 2
            while x < 240:
                h = r.randint(24, 28)
                if r.random() < 0.82:
                    fat = r.choice([0, 0, 1, 2])  # Some have swollen.
                    s.put((s.xs >= x - fat) & (s.xs < x + 13 + fat) & (s.ys >= 40 - h) & (s.ys < 34) & (np.abs(s.xs - x - 6.5) < 6.8 + fat * np.sin((s.ys - 40 + h) / (h - 6) * 3.1)), 4, "china", 0.0)
                    s.put((np.abs(s.xs - x - 6.5) < 1.5 + (s.ys - 34 + h) * 0.9) & (s.ys >= 34 - h) & (s.ys < 41 - h), 5, "china", 0.08)
                    s.box(x + 5, 32 - h, x + 9, 35 - h, 5, "china", 0.12)
                    s.box(x, 24, x + 13, 28, 5, "ice", -0.02)
                x += r.choice([14, 14, 15, 24])
            f = noise(256, 34, 30, 16, 5, 4)
            s.grow(f + s.ys / 34 * 0.2 > 0.66)
        else:  # The storeroom: boxes nobody ever unpacked.
            x = 1
            while x < 226:
                w, h = r.randint(24, 42), r.randint(20, 32)
                w = min(w, 254 - x)
                s.box(x, 34 - h, x + w, 34, 3 + r.random(), "card", r.uniform(-0.12, 0.02))
                s.box(x + w * 0.42, 34 - h, x + w * 0.42 + 4, 34, 4.5, "card", 0.14)
                s.box(x + w - 1, 34 - h, x + w, 34, 2, "card", -0.3)
                s.box(x + 4, 26, x + 12, 31, 4.5, "china", -0.16)
                x += w + r.choice([0, 0, 1, 6])
        if kind not in ("milk",):
            f = noise(256, 34, 40, 20, 90 + i, 4)
            s.s -= (f > 0.6) * 0.07
            s.grow((f > 0.74) & (s.ys > 14))
        sheet.paste(s.image(0.42, 0.13), (0, 34 * i))
    save(sheet, "shop_goods")


# --------------------------------------------------------------------------- furniture of a shop
def things():
    def till(s):
        s.box(4, 40, 186, 82, 3, "metal", -0.06)
        s.box(4, 60, 186, 70, 4, "teal", -0.02)
        for x in range(4, 186, 26):
            s.box(x, 44, x + 1, 82, 1, "metal", -0.26)
        s.box(4, 78, 186, 82, 1, "metal", -0.3)
        s.box(0, 38, 190, 43, 6, "metal", 0.1)
        s.box(8, 37, 120, 41, 5, "night", -0.1)  # The belt.
        s.box(124, 36, 136, 40, 6, "glass", 0.1)
        s.box(140, 12, 172, 38, 5, "china", -0.2)  # The cash register.
        s.box(143, 16, 160, 25, 2, "night", 0.0)
        s.box(144, 17, 159, 18, 2, "ice", -0.05)
        for i in range(4):
            for j in range(3):
                s.box(143 + i * 5, 28 + j * 3, 146 + i * 5, 30 + j * 3, 6, "metal", 0.1)
        s.box(163, 14, 170, 36, 4, "metal", -0.1)
        s.box(182, 0, 185, 40, 4, "metal", 0.0)  # A lamp on a pole, to call for help.
        s.box(176, 0, 190, 13, 6, "ochre", -0.06)
        s.box(179, 3, 187, 10, 6, "ochre", -0.24)
    city.thing("shop_till", 190, 82, till, 101, 0.2, 24)

    def dogfood(s):
        s.box(0, 54, 196, 64, 3, "wood", -0.06)
        for x in range(4, 196, 40):
            s.box(x, 58, x + 26, 64, 0, "wood", -0.34)
        s.box(0, 52, 196, 56, 5, "wood", 0.04)
        for i in range(5):
            x = 5 + i * 38
            if i == 2:  # One bag is gone. The board under it is still clean.
                s.box(x + 1, 52, x + 33, 54, 6, "wood", 0.28)
                continue
            lean = [1, -1, 0, 1, -2][i]
            q = (s.xs - x - 17 - (52 - s.ys) * lean * 0.02) / 16.5
            v = (s.ys - 8) / 44
            fat = 0.9 + 0.12 * np.sin(np.clip(v, 0, 1) * 3.1)
            s.put((np.abs(q) < fat) & (v >= 0) & (v < 1), 5 - np.abs(q) * 2.4, "ochre", -0.02)
            s.put((np.abs(q) < 0.94) & (s.ys >= 4) & (s.ys < 9), 5, "ochre", 0.12)
            s.put((np.abs(q) < 0.94) & (s.ys >= 9) & (s.ys < 11), 3, "ochre", -0.2)
            s.put((np.abs(q) < fat * 0.96) & (v > 0.24) & (v < 0.86), 5.2 - np.abs(q) * 2, "china", -0.02)
            # A golden retriever, looking out at whoever comes by.
            cx = x + 17
            for w in (-1, 1):
                s.put(np.hypot((s.xs - cx - w * 7.5) / 3, (s.ys - 33) / 7.5) < 1, 6, "ochre", -0.16)
            s.put(np.hypot((s.xs - cx) / 7, (s.ys - 29) / 7.4) < 1, 6.4, "ochre", 0.3)
            s.put(np.hypot((s.xs - cx) / 4.4, (s.ys - 35) / 5) < 1, 6.8, "ochre", 0.44)
            for w in (-1, 1):
                s.box(cx + w * 3 - 1, 28, cx + w * 3 + 1, 30, 6.5, "night", -0.3)
            s.box(cx - 2, 33, cx + 2, 35, 7, "night", -0.3)
            s.box(cx - 1, 38, cx + 1, 41, 7, "rose", 0.1)
    city.thing("shop_dogfood", 196, 64, dogfood, 102, 0.16)

    def fridge(s, on):
        s.box(0, 0, 104, 196, 4, "china", -0.2)
        s.box(0, 0, 104, 22, 6, "china", -0.08)
        s.box(6, 5, 98, 17, 6, "ice" if on else "metal", 0.1 if on else -0.1)
        s.box(6, 28, 98, 172, 0, "ice" if on else "night", 0.0 if on else -0.06)
        r = random.Random(6 if on else 7)
        for k in range(4):
            y = 60 + k * 37
            if y < 172:
                x = 10
                while x < 88:
                    w, h = r.randint(8, 13), r.randint(14, 25)
                    if r.random() < (0.7 if on else 0.5):
                        s.box(x, y - h, x + w, y, 1, r.choice(["china", "teal", "ochre"] if on else ["moss", "china", "green"]), -0.2 if on else -0.3)
                    x += w + r.choice([1, 2, 10])
                s.box(6, y, 98, y + 3, 3, "ice" if on else "metal", 0.2 if on else -0.1)
        if on:  # Frost has grown in from the edges.
            edge = np.minimum(np.minimum(s.xs - 6, 98 - s.xs), np.minimum(s.ys - 28, 172 - s.ys))
            f = noise(104, 196, 16, 16, 4, 4)
            s.put((edge >= 0) & (edge < 3 + f * 22), 2, "ice", 0.34 - 0.02 * edge)
            s.s += ((s.xs + s.ys * 0.6) % 90 < 8) * (edge >= 0) * 0.16
        for x in (2, 50, 98):
            s.box(x, 24, x + 4, 176, 6, "metal", 0.06)
        s.box(2, 24, 102, 28, 6, "metal", 0.08)
        s.box(2, 172, 102, 177, 6, "metal", 0.02)
        for x in (44, 57):
            s.box(x, 88, x + 3, 116, 8, "metal", 0.2)
        for y in range(181, 194, 4):
            s.box(6, y, 98, y + 2, 1, "metal", -0.26)
    city.thing("shop_fridge_on", 104, 196, lambda s: fridge(s, True), 103, 0.12, 24)
    city.thing("shop_fridge_off", 104, 196, lambda s: fridge(s, False), 104, 0.46, 50)

    def chest(s, on):
        s.box(0, 12, 168, 58, 4, "china", -0.14)
        s.box(0, 26, 168, 33, 5, "ice" if on else "teal", 0.0 if on else -0.1)
        s.box(4, 52, 164, 58, 1, "metal", -0.26)
        s.box(0, 8, 168, 14, 6, "metal", 0.12)
        s.box(6, 2, 162, 9, 1, "ice" if on else "night", 0.42 if on else 0.0)
        if on:
            s.put((s.ys > 1) & (s.ys < 9) & (s.xs > 6) & (s.xs < 162) & (noise(168, 58, 12, 8, 4, 3) > 0.52), 3, "ice", 0.5)
        for x in (4, 82, 160):
            s.box(x, 0, x + 4, 12, 7, "metal", 0.1)
        s.box(4, 0, 164, 2, 6, "metal", 0.16)
    city.thing("shop_chest_on", 168, 58, lambda s: chest(s, True), 105, 0.14, 24)
    city.thing("shop_chest_off", 168, 58, lambda s: chest(s, False), 106, 0.44, 34)

    def towels(s):  # A big box of paper towels, on its side. Dry, soft, and out of the wind.
        s.box(0, 0, 104, 66, 3, "card", -0.04)
        s.box(6, 6, 98, 66, -1, "card", -0.3)
        s.box(0, 0, 104, 6, 5, "card", 0.08)
        s.box(0, 6, 6, 66, 5, "card", 0.02)
        s.box(98, 6, 104, 66, 5, "card", 0.02)
        s.box(6, 62, 98, 66, 4, "card", -0.02)
        for x, y in ((12, 44), (30, 44), (72, 44), (20, 26), (80, 26)):
            s.put((s.xs >= x) & (s.xs < x + 17) & (s.ys >= y) & (s.ys < y + 18), 3 - np.abs(s.xs - x - 8) * 0.2, "china", -0.18)
            s.put(np.hypot((s.xs - x - 8) / 8, (s.ys - y) / 2.4) < 1, 3.4, "china", -0.06)
        s.put((s.xs > 46) & (s.xs < 72) & (s.ys > 57 + np.sin(s.xs * 0.5) * 1.5), 5, "china", 0.06)
        s.box(42, 1, 60, 5, 5.6, "china", -0.06)
    city.thing("shop_towels", 104, 66, towels, 107, 0.14)

    def sack(s, full):
        h = 44 if full else 13
        v = (s.ys - (48 - h)) / h
        q = np.abs(s.xs - 23) / 21
        s.put((v >= 0) & (v < 1) & (q < (0.78 + 0.22 * np.sin(np.clip(v, 0, 1) * 3)) + (0 if full else 0.1)), 5 - q * 2.6 + np.sin(s.xs * 0.9 + s.ys * 0.3) * (0.3 if full else 0.9), "card", 0.02)
        if full:
            s.put((q < 0.5) & (s.ys >= 2) & (s.ys < 8), 5, "card", 0.14)
            s.put((q < 0.62) & (s.ys >= 8) & (s.ys < 10), 6, "ochre", 0.1)
            for k in range(3):  # An ear of corn.
                s.put(np.hypot((s.xs - 23 - (k - 1) * 5) / 2.2, (s.ys - 28 + abs(k - 1) * 2) / 5) < 1, 5.4, "ochre", 0.16)
            s.box(22, 32, 24, 39, 5.4, "moss", 0.05)
    city.thing("shop_sack", 46, 48, lambda s: sack(s, True), 108, 0.1)
    city.thing("shop_sack_empty", 46, 48, lambda s: sack(s, False), 109, 0.1)

    def hole(s):  # The floor gave way over the big sewer. Only the iron in the concrete is left.
        s.put((s.ys > 2) & (s.xs > 4 + noise(128, 30, 9, 30, 2, 3) * 9) & (s.xs < 124 - noise(128, 30, 8, 30, 3, 3) * 9), -2, "night", -0.6)
        for x in range(10, 122, 13):
            s.put((np.abs(s.xs - x - np.sin(s.ys * 0.2 + x) * 1.2) < 1) & (s.ys > 1) & (s.ys < 14 + (x * 7 % 12)), 3, "rust", 0.0)
        s.put((np.abs(s.ys - 3 - np.sin(s.xs * 0.09) * 1.2) < 1.2), 4, "rust", 0.1)
        s.put((np.abs(s.ys - 11 - np.sin(s.xs * 0.07 + 2) * 1.6) < 0.9) & (s.xs > 6) & (s.xs < 122), 3, "rust", -0.1)
    city.thing("shop_hole", 128, 30, hole, 110)


def trolley():
    """A shopping trolley, as tall as three ducks. Drawn as wire, so you can see through it."""
    img = Image.new("RGBA", (96, 76))
    d = ImageDraw.Draw(img)
    dark, mid, lit = (rgb(c) + (255,) for c in ("#3a4a58", "#6d7f8c", "#b9c6ca"))
    left = lambda y: 10 + (y - 8) * 0.34
    for i in range(12):  # Upright wires, then the ones across.
        x = 12 + i * 6.6
        d.line([(x, 9), (left(44) + i * 5.3, 44)], fill=mid if i % 3 else dark)
    for y in range(12, 46, 6):
        d.line([(left(y), y), (84, y)], fill=mid if y % 4 else dark)
    d.line([(9, 8), (86, 8)], fill=lit, width=2)
    d.line([(9, 10), (86, 10)], fill=dark)
    d.line([(left(45), 45), (84, 45)], fill=lit, width=2)
    d.line([(85, 8), (85, 60)], fill=mid, width=2)
    d.line([(86, 8), (93, 2)], fill=mid, width=2)
    d.rectangle([88, 0, 95, 3], fill=rgb("#406874") + (255,))
    d.line([(88, 0), (95, 0)], fill=rgb("#82aaaa") + (255,))
    d.line([(85, 60), (18, 62)], fill=mid, width=2)
    d.line([(84, 46), (74, 61)], fill=dark)
    d.line([(18, 63), (86, 63)], fill=dark)
    for x in (22, 80):
        d.line([(x, 62), (x, 68)], fill=lit, width=2)
    d.rectangle([12, 14, 34, 24], fill=rgb("#927038") + (255,))
    d.rectangle([12, 14, 34, 15], fill=rgb("#d5b875") + (255,))
    save(img, "shop_trolley")
    fall = img.crop((0, 0, 96, 70)).transpose(Image.FLIP_TOP_BOTTOM)  # The same one, with its wheels in the air.
    d = ImageDraw.Draw(fall)
    for x in (22, 80):
        d.ellipse([x - 4, 0, x + 5, 9], fill=rgb("#10161f") + (255,))
        d.ellipse([x - 2, 2, x + 3, 7], fill=rgb("#495968") + (255,))
        d.point([(x, 4)], fill=lit)
    save(fall, "shop_trolley_down")


def signs():
    """Hanging signs without a word on them: what was sold here, for people in a hurry."""
    sheet = Image.new("RGBA", (92 * 4, 38))
    for i, kind in enumerate(("bread", "fish", "milk", "can")):
        s = Sheet(92, 38, 120 + i)
        s.box(0, 0, 92, 38, 4, "teal", -0.12)
        s.box(3, 3, 89, 35, 3, "teal", -0.02)
        x, y = s.xs - 28, s.ys - 19
        if kind == "bread":
            s.put((np.hypot(x / 17, (y - 1) / 9) < 1) & (y < 8), 5, "china", 0.0)
            for k in (-8, 0, 8):
                s.put((np.abs(x - k - y * 0.5) < 1.2) & (np.abs(y + 2) < 5), 4, "teal", 0)
        elif kind == "fish":
            s.put(np.hypot((x + 2) / 14, y / 7) < 1, 5, "china", 0)
            s.put((x > 9) & (x < 18) & (np.abs(y) < (x - 9) * 0.9), 5, "china", 0)
            s.box(18, 16, 20, 18, 4, "teal", -0.2)
        elif kind == "milk":
            s.put((np.abs(x) < 7) & (y > -4) & (y < 13), 5, "china", 0)
            s.put((np.abs(x) < 3.4) & (y > -13) & (y < 0), 5, "china", 0)
            s.box(21, 21, 35, 24, 4, "ice", 0)
        else:
            s.put((np.abs(x) < 9) & (np.abs(y) < 11), 5, "china", 0)
            s.box(19, 14, 37, 24, 4, "ochre", 0)
        for k, w in enumerate((30, 22, 26)):
            s.box(54, 10 + k * 7, 54 + w, 13 + k * 7, 4, "china", -0.14)
        s.streaks(12, 0.12, 20)
        s.moss([0.1, 0.34, 0.2, 0.26][i], 5 + i)
        sheet.paste(s.image(), (92 * i, 0))
    save(sheet, "shop_signs")

    img = Image.new("RGBA", (46, 22), rgb("#1c3b33") + (255,))  # The way out. It never went off.
    d = ImageDraw.Draw(img)
    d.rectangle([1, 1, 44, 20], fill=rgb("#2f8f68") + (255,))
    d.rectangle([2, 2, 43, 9], fill=rgb("#3fae7e") + (255,))
    pale = rgb("#e9fff0") + (255,)
    d.rectangle([28, 4, 30, 6], fill=pale)  # A small running man.
    d.line([(28, 8), (25, 13)], fill=pale, width=3)
    d.line([(27, 8), (32, 10)], fill=pale)
    d.line([(27, 9), (22, 9)], fill=pale)
    d.line([(25, 13), (28, 16)], fill=pale, width=2)
    d.line([(25, 13), (20, 16)], fill=pale, width=2)
    d.rectangle([35, 4, 41, 17], outline=pale)
    d.line([(6, 10), (16, 10)], fill=pale, width=2)
    d.line([(6, 10), (10, 6)], fill=pale)
    d.line([(6, 11), (10, 15)], fill=pale)
    save(img, "shop_exit")

    sheet = Image.new("RGBA", (48 * 3, 64))
    for i in range(3):  # Posters. The sun has eaten the colours.
        s = Sheet(48, 64, 130 + i)
        s.box(0, 0, 48, 64, 2, "china", -0.12)
        s.box(3, 3, 45, 44, 2, ["ochre", "ice", "green"][i], -0.02 if i != 1 else -0.1)
        if i == 0:
            s.put(np.hypot(s.xs - 24, s.ys - 24) < 11, 3, "ochre", 0.3)
            for k in range(10):
                a = k * math.tau / 10
                s.put(np.hypot(s.xs - 24 - math.cos(a) * 16, s.ys - 24 - math.sin(a) * 16) < 1.8, 3, "ochre", 0.3)
        elif i == 1:  # A cow, looking content.
            s.put(np.hypot((s.xs - 24) / 12, (s.ys - 24) / 13) < 1, 3, "china", 0.12)
            s.put(np.hypot((s.xs - 24) / 9, (s.ys - 33) / 6) < 1, 3.4, "rose", 0.12)
            for w in (-1, 1):
                s.put(np.hypot((s.xs - 24 - w * 14) / 5, (s.ys - 17) / 3) < 1, 3, "card", 0)
                s.box(24 + w * 6 - 1, 20, 24 + w * 6 + 2, 23, 3.4, "night", -0.3)
                s.box(24 + w * 3, 32, 24 + w * 3 + 1, 34, 3.4, "night", -0.2)
            s.put(np.hypot((s.xs - 17) / 5, (s.ys - 16) / 5) < 1, 3.2, "card", -0.06)
        else:
            s.put(np.hypot((s.xs - 24) / 15, (s.ys - 28) / 9) < 1, 3, "card", 0.24)
            for k in (-7, 0, 7):
                s.put((np.abs(s.xs - 24 - k - (s.ys - 24) * 0.4) < 1.2) & (np.abs(s.ys - 25) < 5), 2, "card", -0.06)
        for k in range(3):
            s.box(6, 49 + k * 4, 40 - k * 9, 51 + k * 4, 2, "metal", -0.04)
        s.a = np.where((s.xs + s.ys < 8 + i * 5) | ((48 - s.xs) + (64 - s.ys) < 16 - i * 5), 0, s.a)
        s.streaks(14, 0.1, 40)
        s.moss([0.0, 0.2, 0.36][i], 5 + i, 0.4)
        sheet.paste(s.image(0.4, 0.1), (48 * i, 0))
    save(sheet, "shop_posters")


def growth():
    """What became of the milk."""
    img = Image.new("RGBA", (72 * 3, 52))
    d = ImageDraw.Draw(img)
    r = random.Random(19)
    for k in range(3):
        caps = []
        for _ in range((5, 8, 11)[k]):
            x = 72 * k + r.randint(12, 60)
            caps.append((r.randint(9, (26, 34, 44)[k]), x, r.uniform(4, 9) * (1, 1.1, 1.25)[k]))
        for tall, x, rad in sorted(caps, reverse=True):
            y, bend = 52 - tall, r.randint(-4, 4)
            for i in range(int(tall)):
                f = i / tall
                q = x + bend * f * f
                d.line([(q - 1, 52 - i), (q + 1, 52 - i)], fill=rgb("#8d8aa0" if i % 3 else "#77779a") + (255,))
                d.point([(q + 1, 52 - i)], fill=rgb("#c9c4cc") + (255,))
            x += bend
            for i in range(int(rad)):
                w = rad * math.sqrt(max(0.0, 1 - (i / rad) ** 2))
                c = ["#b7b4cc", "#a39fc0", "#8783ab"][min(2, int(i == 0) + (i < 2))] if i < 2 else ["#c4c2d6", "#dcd9e4"][i > rad * 0.6]
                d.line([(x - w, y - i), (x + w, y - i)], fill=rgb(c) + (255,))
            d.line([(x - rad, y + 1), (x + rad, y + 1)], fill=rgb("#5d5a80") + (255,))
            for _ in range(3):
                d.point([(x + r.uniform(-rad, rad) * 0.7, y - r.uniform(1, rad * 0.7))], fill=rgb("#f2f0ee") + (255,))
        for _ in range(60):
            q = 72 * k + r.triangular(2, 70, 36)
            d.line([(q, 51), (q + r.randint(-1, 1), 51 - r.randint(0, 5))], fill=rgb(r.choice(["#304b32", "#486641", "#688453"])) + (255,))
    save(img, "shop_mushrooms")
    s = Sheet(64, 40, 140)  # Painted on the wall by the cellar: boxes, this way.
    for x, y, w, h in ((4, 14, 24, 20), (10, 2, 15, 12)):
        s.box(x, y, x + w, y + h, 1, "ochre", 0.1)
        s.box(x + 2, y + 2, x + w - 2, y + h - 2, 0.6, "ochre", -0.3)
        s.box(x + w * 0.4, y, x + w * 0.4 + 3, y + h, 1, "ochre", 0.06)
    s.box(33, 18, 50, 23, 1, "ochre", 0.1)
    s.put((s.xs >= 48) & (np.abs(s.ys - 20.5) < (60 - s.xs) * 0.9), 1, "ochre", 0.1)
    s.a = np.where(noise(64, 40, 9, 8, 3, 3) > 0.66, 0, s.a)  # Thirty years have scratched at it.
    out(s, "shop_mark")
    s = Sheet(24, 96, 141)  # Warning stripes around the cellar shutter.
    s.box(0, 0, 24, 96, 3, "ochre", -0.04)
    s.m = np.where(((s.xs + s.ys) // 8) % 2 == 0, ID["night"], s.m)
    s.a = np.where((s.xs >= 4) & (s.xs < 20) & (s.ys > 12), 0, s.a)
    s.a = np.where((s.ys > 12) & (s.xs >= 20), 0, s.a)
    s.streaks(12, 0.14, 30)
    out(s, "shop_stripes")
    img = Image.new("RGBA", (30, 7))  # A few coins. He counted them twice.
    d = ImageDraw.Draw(img)
    for x, y, c in ((1, 4, "ochre"), (7, 5, "china"), (13, 4, "ochre"), (14, 2, "ochre"), (22, 5, "china")):
        t = city.PAL[c]
        d.line([(x, y), (x + 5, y)], fill=rgb(t[6]) + (255,))
        d.line([(x, y + 1), (x + 5, y + 1)], fill=rgb(t[3]) + (255,))
    save(img, "shop_coins")


# --------------------------------------------------------------------------- the curtain bat
def bat():
    """A pug's face that has seen the bill. Sad, asleep, startled, and trying to look fierce."""
    fur, dark, deep, lit = (rgb(c) + (255,) for c in ("#6e5a5e", "#4a3b44", "#2a2029", "#97807c"))
    ink, white, pink = (rgb(c) + (255,) for c in ("#120d14", "#f3ead8", "#b98488"))
    sheet = Image.new("RGBA", (21 * 4, 18))
    for i in range(4):
        img = Image.new("RGBA", (21, 18))
        d = ImageDraw.Draw(img)
        d.ellipse([3, 2, 17, 16], fill=fur)
        d.ellipse([2, 8, 18, 17], fill=fur)  # Jowls.
        d.arc([3, 2, 17, 16], 200, 330, fill=lit)
        flop = 2 if i in (0, 1) else 0  # Its ears fold down when it is sad.
        for w in (0, 1):
            m = (lambda x: 20 - x) if w else (lambda x: x)
            d.polygon([(m(5), 5), (m(1), 1 + flop), (m(2), 6 + flop), (m(5), 7)], fill=dark)
            d.line([(m(2), 3 + flop), (m(3), 5 + flop)], fill=pink)
        d.ellipse([6, 8, 14, 15], fill=dark)  # The dark mask around its flat nose.
        d.line([(8, 6), (10, 5), (12, 6)], fill=dark)  # Wrinkles.
        d.line([(8, 3), (12, 3)], fill=dark)
        d.line([(9, 9), (11, 9)], fill=ink)
        d.point([(10, 10)], fill=ink)
        for w in (0, 1):
            x = 3 if w == 0 else 13
            if i == 1:
                d.line([(x + 1, 9), (x + 3, 9)], fill=ink)
                d.point([(x, 8), (x + 4, 8)], fill=ink)
                continue
            d.ellipse([x, 5, x + 4, 10], fill=white)
            if i == 2:
                d.rectangle([x + 2, 7, x + 2, 8], fill=ink)
            else:
                d.rectangle([x + 1, 6, x + 3, 9], fill=ink)
                d.point([(x + 1 + w, 6)], fill=white)
                d.point([(x + 3 - w, 9)], fill=rgb("#8a93a8") + (255,))  # Always close to tears.
            if i == 0:
                d.line([(x + (0 if w == 0 else 4), 6), (x + (4 if w == 0 else 0), 4)], fill=deep)
            elif i == 3:
                d.line([(x + (0 if w == 0 else 4), 4), (x + (4 if w == 0 else 0), 6)], fill=deep)
        if i in (0, 1):
            d.line([(7, 14), (10, 12), (13, 14)], fill=ink)
            d.point([(8, 12), (12, 12)], fill=white)  # An underbite.
        elif i == 2:
            d.ellipse([8, 11, 12, 15], fill=ink)
            d.rectangle([9, 14, 11, 14], fill=pink)
        else:
            d.rectangle([7, 12, 13, 14], fill=ink)
            for x in (7, 9, 11, 13):
                d.point([(x, 14), (x, 13)], fill=white)
        sheet.paste(img, (21 * i, 0))
    save(sheet, "bat_face")


if __name__ == "__main__":
    for step in (wall, floors, shutter, window, shelf_parts, goods, things, trolley, signs, growth, bat):
        step()
    print("Wrote the shop's art")

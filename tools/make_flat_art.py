"""Makes the pixel art for the radio flat, the last lit window in Empty Windows.

Run from the project folder:  python3 tools/make_flat_art.py
Needs Pillow and numpy. Uses the palettes and the Sheet from make_city_art.py.
"""
import math
import random

import numpy as np
from PIL import Image, ImageDraw

from make_art import noise, rgb, save
from make_city_art import ID, Sheet, thing

HIGH = 206  # From the floor to the ceiling.


# --------------------------------------------------------------------------- walls
def walls():
    """Four strips of wallpaper, 64 wide: the hall, the girl's room, the kitchen and the room with the radio.
    Someone still cared about this flat, so it has fallen apart less than the others."""
    ys, xs = np.mgrid[0:HIGH, 0:64]
    sheet = Image.new("RGBA", (64 * 4, HIGH))
    for i, (mat, seed) in enumerate((("teal", 31), ("rose", 32), ("green", 33), ("ochre", 34))):
        s = Sheet(64, HIGH, seed)
        s.put(np.ones((HIGH, 64), bool), 1, mat, -0.05, 0.26)
        if i == 0:  # Panelling below, plain paint above.
            s.box(0, 112, 64, HIGH, 1, "wood", -0.16)
            for x in range(0, 64, 16):
                s.box(x, 116, x + 1, HIGH, 0, "wood", -0.32)
            s.box(0, 110, 64, 115, 3, "wood", 0.04)
        elif i == 1:  # Small clouds, and here and there a star.
            for fx, fy in ((12, 14), (44, 36), (20, 60), (54, 82)):
                dx, dy = (xs - fx + 32) % 64 - 32, ys % 92 - fy
                s.s += (((dx / 7.0) ** 2 + (dy / 2.6) ** 2 < 1) | ((dx - 1) ** 2 + (dy + 2) ** 2 < 9)) * 0.13
            for fx, fy in ((34, 10), (4, 46), (40, 68)):
                dx, dy = np.abs((xs - fx + 32) % 64 - 32), np.abs(ys % 92 - fy)
                s.s += ((dx + dy < 3) | ((dx == 0) & (dy < 4)) | ((dy == 0) & (dx < 4))) * 0.2
            s.box(0, 132, 64, 134, 2, "china", -0.2)
        elif i == 2:  # Tiles.
            s.put(ys > 106, np.where((ys % 13 == 0) | ((xs + (ys // 13 % 2) * 8) % 16 == 0), 0, 1.4), "china", -0.2, 0.3)
            s.box(0, 104, 64, 108, 2.6, "teal", 0.0)
        else:  # Stripes with a small flower in every second one.
            s.s += np.where(xs % 16 < 8, 0.07, -0.04)
            q = np.abs(xs % 32 - 4) + np.abs((ys + (xs // 32) * 13) % 26 - 13)
            s.s += (q < 4) * 0.13 - (q < 1) * 0.3
        s.streaks(9, 0.08, 90)
        f = noise(64, HIGH, 30, 34, seed + 40, 4)
        s.put(f > (0.76 if i != 3 else 0.8), 0.2, "grey", -0.2, 0.5)
        s.box(0, HIGH - 9, 64, HIGH, 2.6, "wood", -0.02)
        s.box(0, 0, 64, 4, 3, "china", -0.2)
        s.s -= np.clip((ys - 150) / 56, 0, 1) * 0.07 + np.clip((22 - ys) / 22, 0, 1) * 0.1
        s.grow((noise(64, HIGH, 16, 14, seed + 80, 4) + ys / HIGH * 0.3) > (0.96 if i != 3 else 1.02))
        sheet.paste(s.image(0.42, 0.1), (64 * i, 0))
    save(sheet, "flat_walls")


# --------------------------------------------------------------------------- him
def line(s, x0, y0, x1, y1, half, z, mat, shade=0.0, half2=None, grain=0.2):
    """A thick line that can get thinner, for sleeves and legs. Rounded like cloth."""
    half2 = half if half2 is None else half2
    dx, dy = x1 - x0, y1 - y0
    u = np.clip(((s.xs - x0) * dx + (s.ys - y0) * dy) / (dx * dx + dy * dy), 0, 1)
    q = np.hypot(s.xs - x0 - u * dx, s.ys - y0 - u * dy)
    h = half + (half2 - half) * u
    s.put(q < h, z + np.sqrt(np.clip(1 - (q / h) ** 2, 0, 1)) * 3, mat, shade, grain)


def father():
    """M., night shift. Still in his coat, his boots and his cap. He sat down to wait."""
    s = Sheet(126, 122, 61)
    cx = 60

    # The armchair, with a high back that a head can lean against.
    back = (np.abs(s.xs - cx) < 37 - np.clip(24 - s.ys, 0, 24) ** 2 * 0.032) & (s.ys > 5) & (s.ys < 96)
    s.put(back, 3 + np.cos((s.xs - cx) / 40 * 1.5) * 2, "rust", -0.1)
    rim = back & ~np.roll(np.roll(back, 4, 0), 0, 1)
    s.put(rim, 6, "rust", 0.02)
    for x, y in ((38, 24), (82, 24), (32, 44), (88, 44)):  # Buttons, with creases running to them.
        q = np.hypot(s.xs - x, s.ys - y)
        s.s -= (back & (q < 7)) * (0.1 * (1 - q / 7))
        s.put(q < 1.5, 2, "rust", -0.3)
    s.box(24, 84, 96, 98, 7, "rust", 0.0)
    s.box(24, 98, 96, 115, 4, "rust", -0.16)
    for x0 in (10, 92):
        arm = (s.xs >= x0) & (s.xs < x0 + 18) & (s.ys > 57 + ((s.xs - x0 - 8.5) / 9) ** 2 * 5) & (s.ys < 116)
        s.put(arm, 9 - np.abs(s.xs - x0 - 8.5) * 0.35, "rust", -0.03)
        q = np.hypot(s.xs - x0 - 8.5, s.ys - 65)
        s.s -= (arm & (np.abs(q - 6) < 1)) * 0.16
        s.s -= (arm & (s.ys > 74)) * 0.05
    for x in (14, 98):
        s.box(x, 115, x + 8, 121, 4, "wood", -0.12)
    s.dark(28, 82, 92, 86, 0.14)

    # His coat. Thirty years have made it a little too big for him.
    body = (np.abs(s.xs - cx) < 15 + np.clip(s.ys - 44, 0, 9) * 0.75 - np.clip(s.ys - 62, 0, 40) * 0.05) & (s.ys > 43 + ((s.xs - cx) / 20) ** 2 * 4) & (s.ys < 90)
    s.put(body, 9 + np.cos((s.xs - cx) / 22 * 1.5) * 3, "metal", -0.02)
    s.s -= (body & (np.abs(s.xs - cx - 1 - (s.ys - 60) * 0.03) < 1)) * 0.2
    for fold, y in ((-9, 70), (8, 66), (-6, 80), (11, 78)):
        s.s -= (body & (np.abs(s.ys - y - (s.xs - cx - fold) * 0.5) < 1) & (np.abs(s.xs - cx - fold) < 6)) * 0.13
    for y in (60, 70, 80):
        s.put(np.hypot(s.xs - cx - 4, s.ys - y) < 1.4, 14, "ochre", 0.02)
    for side in (-1, 1):  # Lapels, and a collar that he turned up.
        s.put((np.abs(s.xs - cx - side * (7 - (s.ys - 46) * 0.32)) < 4.4 - (s.ys - 46) * 0.12) & (s.ys > 44) & (s.ys < 64), 13, "metal", 0.07)
        s.put((np.abs(s.xs - cx - side * 8) < 5) & (np.abs(s.ys - 42 + side * (s.xs - cx) * 0.24) < 4.5), 14, "metal", 0.1)
    s.box(66, 62, 74, 72, 15, "china", 0.0)  # His pass, good for one hour.
    s.box(67, 64, 70, 68, 15, "road", 0.0)
    s.box(71, 65, 73, 66, 15, "road", 0.05)
    s.box(67, 70, 73, 71, 15, "road", 0.1)

    # Knees, trousers and the boots he never took off.
    for k, x in ((-1, 47), (1, 73)):
        line(s, cx + k * 9, 86, x, 89, 8.5, 12, "road", 0.04, 8)
        line(s, x, 90, x + k, 108, 7.2, 9, "road", -0.04, 6)
        s.s -= ((np.abs(s.xs - x) < 7) & (np.abs(s.ys - 97 - (s.xs - x) * 0.3 * k) < 1)) * 0.12
        boot = (np.abs(s.xs - x - k * 1.6) < 9.2 - np.clip(109 - s.ys, 0, 9) * 0.26) & (s.ys > 101) & (s.ys < 121)
        s.put(boot, 13 - np.abs(s.xs - x - k * 1.6) * 0.4, "wood", -0.06)
        toe = ((s.xs - x - k * 2.4) / 10) ** 2 + ((s.ys - 114) / 6.4) ** 2 < 1
        s.put(toe & (s.ys < 120), 17 - np.abs(s.xs - x - k * 2.4) * 0.35, "wood", 0.05)
        s.put((np.abs(s.xs - x - k * 2) < 10.4) & (s.ys >= 118) & (s.ys < 121), 17, "wood", -0.3)
        for y in (103, 106, 109):  # Laces, tied twice, the way he taught her.
            s.put((np.abs(s.xs - x - k * 1.6) < 3.4) & (np.abs(s.ys - y - (s.xs - x) * 0.3 * k) < 0.8), 19, "ochre", 0.08)

    # The arm that rests on the chair, and the one that has slipped down. They end in small bones.
    line(s, 42, 52, 27, 66, 7.4, 12, "metal", 0.04, 6.4)
    line(s, 27, 66, 21, 62, 6.4, 13, "metal", 0.08, 5.6)
    line(s, 79, 52, 98, 65, 7.4, 12, "metal", 0.0, 6.4)
    line(s, 98, 65, 111, 76, 6.4, 13, "metal", -0.02, 5.2)
    s.s -= ((np.abs((s.xs - 107.6) * 0.75 + (s.ys - 73) * 0.66) < 1) & (np.hypot(s.xs - 107.6, s.ys - 73) < 6)) * 0.22
    for k in range(4):
        line(s, 18 - k * 0.6, 58 + k * 1.5, 11 + k * 0.5, 60.5 + k * 1.9, 0.95, 17, "china", 0.02, 0.7, 0.0)
        line(s, 110 + k * 1.7, 79, 109.4 + k * 1.7, 87.5 - abs(k - 1.4) * 1.4, 0.95, 15, "china", -0.02, 0.7, 0.0)

    # His head leans towards the radio. The cap has slid down over his eyes.
    hx, hy, lean = 63.0, 32.0, 0.27
    u = (s.xs - hx) * math.cos(lean) + (s.ys - hy) * math.sin(lean)
    v = -(s.xs - hx) * math.sin(lean) + (s.ys - hy) * math.cos(lean)
    skull = (u / 7.6) ** 2 + (v / 8.8) ** 2 < 1
    jaw = (np.abs(u) < 5.0 - np.clip(v - 8, 0, 9) * 0.4) & (v > 4) & (v < 12.4)
    face = skull | jaw
    s.put(face, 18 - (u / 6) ** 2 - np.abs(v) * 0.1, "china", 0.0, 0.08)
    s.s -= face * np.clip((8.5 - v) / 6, 0, 1) * 0.42  # Most of it is in the shade of the peak.
    for side in (-1, 1):  # Hollow cheeks. His eyes are out of sight.
        s.s -= face * (np.hypot((u - side * 5.0) * 0.8, v - 8.4) < 1.8) * 0.16
    s.put((np.abs(u) < 0.9) & (np.abs(v - 6.2) < 1.0), 14, "wood", -0.2, 0.0)
    cap = (np.abs(u) < 10 - np.clip(-4 - v, 0, 9) * 0.3) & (v < 1.4) & (v > -9.4 + (u / 9) ** 2 * 2.6)
    s.put(cap, 22 - np.abs(u) * 0.25, "road", 0.03)
    s.put((np.abs(u) < 9.6) & (np.abs(v + 0.4) < 1.5), 23, "road", -0.18)
    peak = ((u / 9.2) ** 2 + ((v - 1.4) / 3.2) ** 2 < 1) & (v > 1.0)
    s.put(peak, 24, "metal", -0.2)
    s.put(np.hypot(u, v + 4.2) < 1.5, 25, "ochre", 0.12, 0.0)

    s.streaks(12, 0.06, 40)
    dust = noise(126, 122, 7, 5, 66, 3)
    up = (s.a > 0) & (s.z - np.roll(s.z, 1, 0) > 1.2)
    fall = np.maximum(up, np.roll(up, 1, 0)) & (dust > 0.42)
    s.s += fall * 0.12
    f = noise(126, 122, 14, 11, 70, 4) + (s.ys / 122 - 0.5) * 0.2
    s.grow((f > 0.72) & (s.m != ID["china"]) & (s.ys > 40))
    img = s.image(0.42, 0.15)
    d = ImageDraw.Draw(img)
    for a, b in (((72, 19), (92, 12)), ((73, 22), (94, 25)), ((82, 16), (84, 24))):  # A spider has lived here too.
        d.line([a, b], fill=(214, 211, 203, 70))
    save(img, "flat_father")


# --------------------------------------------------------------------------- the radio and the lamp
def radio():
    def make(s):
        s.box(4, 46, 74, 52, 6, "wood", 0.06)
        s.box(8, 52, 70, 60, 3, "wood", -0.1)
        s.put(np.hypot(s.xs - 39, s.ys - 56) < 1.7, 7, "ochre", 0.1)
        for x in (9, 63):
            s.box(x, 60, x + 6, 98, 4, "wood", -0.04)
            s.box(x, 60, x + 1, 98, 2, "wood", -0.24)
        s.box(14, 86, 64, 90, 4, "wood", -0.08)
        for k, (m, w) in enumerate((("teal", 26), ("rose", 22), ("grey", 24))):  # Three years of her school books.
            s.box(24 + k, 82 - k * 4, 24 + k + w, 86 - k * 4, 5, m, -0.1)
        case = (s.xs > 10) & (s.xs < 68) & (s.ys < 46) & (s.ys > 10 + np.clip(15 - s.xs, 0, 5) ** 2 * 0.2 + np.clip(s.xs - 62, 0, 6) ** 2 * 0.2)
        s.put(case, 8, "wood", 0.02)
        s.put(case & (s.ys > 41), 9, "wood", -0.12)
        s.put(case & (s.ys < 13), 10, "wood", 0.14)
        s.put((s.xs > 14) & (s.xs < 41) & (s.ys > 15) & (s.ys < 39), 4, "ochre", -0.22)  # Speaker cloth behind its slats.
        for y in (18, 23, 28, 33):
            s.box(14, y, 41, y + 2, 9, "wood", -0.04)
        s.box(44, 15, 64, 27, 3, "ochre", 0.05)  # The dial. The game lights it.
        for x in (49, 59):
            s.put(np.hypot(s.xs - x, s.ys - 34) < 3.6, 12 - np.hypot(s.xs - x, s.ys - 34) * 0.5, "metal", 0.04)
            s.box(x, 31, x + 1, 34, 12, "china", 0)
    thing("flat_radio", 78, 98, make, 62, -0.1)


def lamp():
    def make(s):
        s.box(23, 40, 26, 146, 5, "metal", 0.0)
        s.put(((s.xs - 24.5) / 15) ** 2 + ((s.ys - 150) / 6) ** 2 < 1, 6, "metal", -0.06)
        s.box(9, 150, 40, 154, 6, "metal", -0.02)
        half = 10 + np.clip(s.ys - 2, 0, 40) * 0.34
        shade = (np.abs(s.xs - 24.5) < half) & (s.ys >= 2) & (s.ys < 40)
        s.put(shade, 8 - np.abs(s.xs - 24.5) * 0.12 + np.sin((s.xs - 24.5) / half * 12) * 0.5, "ochre", 0.16)
        s.put(shade & (s.ys < 5), 9, "rust", 0.02)
        s.put(shade & (s.ys > 35), 9, "rust", 0.05)
        for x in range(4, 46, 3):  # A fringe.
            s.box(x, 40, x + 1, 44, 6, "ochre", 0.05)
        s.box(31, 40, 32, 56, 4, "metal", 0.1)
        s.box(30, 56, 33, 59, 5, "ochre", 0.12)
    thing("flat_lamp", 49, 154, make, 63)


# --------------------------------------------------------------------------- small things
def hall():
    def coats(s):  # Hers, a scarf, and a hook for a lead with nothing on it.
        s.box(0, 6, 96, 13, 5, "wood", 0.04)
        for x in (10, 34, 58, 84):
            s.box(x, 11, x + 2, 19, 7, "metal", 0.12)
            s.box(x - 2, 17, x + 2, 19, 7, "metal", 0.12)
        rain = (np.abs(s.xs - 12) < 6 + np.clip(s.ys - 20, 0, 40) * 0.17) & (s.ys > 17) & (s.ys < 62 + np.sin(s.xs * 0.8) * 1.5)
        s.put(rain, 6 + np.sin(s.xs * 0.7 + s.ys * 0.04) * 1.4, "ochre", 0.1)
        s.put(((s.xs - 12) / 6) ** 2 + ((s.ys - 22) / 6) ** 2 < 1, 9, "ochre", 0.02)
        line(s, 5, 27, 2, 47, 3.6, 7, "ochre", 0.04, 3.2)
        line(s, 19, 27, 23, 47, 3.6, 7, "ochre", 0.12, 3.2)
        for y in (32, 41, 50):
            s.put(np.hypot(s.xs - 12, s.ys - y) < 1.2, 10, "metal", 0.1)
        scarf = (np.abs(s.xs - 35 - np.sin(s.ys * 0.12) * 0.8) < 4.2) & (s.ys > 16) & (s.ys < 54 + (s.xs > 35) * -5)
        s.put(scarf & ((s.ys < 47) | (s.xs % 2 == 0)), 6 + np.sin(s.xs * 1.4), "rose", 0.12)  # With a fringe.
        s.s += (scarf & (s.ys % 11 < 4)) * -0.2
        s.put((np.abs(s.xs - 59) < 7) & (np.abs(s.ys - 20) < 2.4), 8, "green", -0.1)  # An old cap: his other one.
        s.put((np.abs(s.xs - 59) < 5) & (s.ys > 13) & (s.ys < 20), 7, "green", -0.04)
    thing("flat_coats", 96, 64, coats, 64, 0.04)

    def shoes(s):  # Two pairs of small ones. Next to them, room for one big pair.
        for x, m in ((1, "ochre"), (12, "ochre"), (27, "rose"), (37, "rose")):
            s.put((s.xs >= x) & (s.xs < x + 6) & (s.ys > (0 if m == "ochre" else 6)) & (s.ys < 12), 5, m, 0.05)
            s.put(((s.xs - x - 5) / 5.5) ** 2 + ((s.ys - 10) / 3.6) ** 2 < 1, 6, m, 0.08)
            s.box(x, 12, x + 11, 14, 6, "wood", -0.2)
        s.a = np.where(s.ys >= 14, 0, s.a)
    thing("flat_shoes", 50, 14, shoes, 65)

    def basket(s):  # Wicker, and a blanket with yellow hair in it.
        inner = ((s.xs - 52) / 44) ** 2 + ((s.ys - 11) / 9) ** 2 < 1
        s.put(inner, 1, "wood", -0.3)
        s.put(((s.xs - 50) / 38) ** 2 + ((s.ys - 14) / 8) ** 2 < 1, 4 + np.sin(s.xs * 0.3) * 0.9, "teal", -0.02)
        s.s += (((s.xs // 7 + s.ys // 5) % 2) * 0.08) * (s.m == ID["teal"])
        wall = (np.abs(s.xs - 52) < 50 - np.clip(s.ys - 16, 0, 20) * 0.35) & (s.ys > 14 - np.abs(s.xs - 52) ** 2 * 0.0032 + 4) & (s.ys < 32)
        s.put(wall, 7, "ochre", -0.1)
        s.s += wall * (np.where((s.xs // 4 + s.ys // 3) % 2 == 0, 0.09, -0.09))
        s.put(wall & ~np.roll(wall, 3, 0), 10, "ochre", 0.06)
    thing("flat_basket", 104, 32, basket, 66, 0.1)

    def stand(s):  # For umbrellas. There was only ever one in it.
        s.put((np.abs(s.xs - 10) < 8.6) & (s.ys > 3) & (s.ys < 34), 5 - np.abs(s.xs - 10) * 0.3, "teal", 0.03)
        s.put(((s.xs - 10) / 9) ** 2 + ((s.ys - 4) / 3) ** 2 < 1, 6, "teal", 0.14)
        s.put(((s.xs - 10) / 7) ** 2 + ((s.ys - 4) / 1.8) ** 2 < 1, 0, "metal", -0.4)
        for y in (11, 27):
            s.put((np.abs(s.xs - 10) < 8.6) & (s.ys >= y) & (s.ys < y + 2), 7 - np.abs(s.xs - 10) * 0.3, "china", -0.06)
    thing("flat_stand", 20, 34, stand, 67)

    def bowls(s):  # Water, long dry, and one that is still full.
        for x, m in ((1, "teal"), (32, "rust")):
            s.put((np.abs(s.xs - x - 12) < 9 + (s.ys - 4) * 0.36) & (s.ys >= 4) & (s.ys < 11), 5, m, 0.08)
            s.box(x, 3, x + 25, 5, 7, "china", 0.05)
        s.put(((s.xs - 44) / 9) ** 2 + ((s.ys - 3) / 3) ** 2 < 1, 6, "ochre", -0.16, 0.9)
        s.box(1, 3, 1, 4, 7, "china", 0)
    thing("flat_bowls", 58, 11, bowls, 68)

    def calendar(s):  # Three days are crossed out.
        s.box(0, 2, 26, 32, 3, "china", 0.0)
        s.box(0, 2, 26, 10, 4, "rust", 0.0)
        s.box(12, 0, 14, 3, 6, "metal", 0.1)
        for j in range(3):
            for i in range(4):
                if j == 1 and i < 3:
                    for k in range(5):
                        s.box(2 + i * 6 + k, 18 + k, 3 + i * 6 + k, 19 + k, 5, "rust", 0.05, 0.0)
                        s.box(6 + i * 6 - k, 18 + k, 7 + i * 6 - k, 19 + k, 5, "rust", 0.05, 0.0)
                else:
                    s.box(3 + i * 6, 13 + j * 6, 6 + i * 6, 15 + j * 6, 3, "road", 0.08)
    thing("flat_calendar", 26, 32, calendar, 69)

    def desk(s):  # Hers. Everything on it is still where she put it down.
        s.box(0, 18, 104, 24, 6, "wood", 0.08)
        s.box(6, 24, 98, 28, 2, "wood", -0.2)
        for x in (6, 92):
            s.box(x, 28, x + 6, 62, 4, "wood", -0.06)
        s.box(66, 26, 94, 52, 5, "wood", 0.0)
        for y in (28, 40):
            s.box(69, y, 91, y + 10, 7, "wood", 0.03)
            s.put(np.hypot(s.xs - 80, s.ys - y - 5) < 1.5, 9, "ochre", 0.1)
        s.put((s.xs > 20) & (s.xs < 52) & (s.ys > 15) & (s.ys < 19), 7, "china", 0.1)
        for k, m in enumerate(("rust", "ochre", "teal", "green", "rose")):  # A jar of pencils.
            line(s, 63 + k * 1.6, 12, 60 + k * 3, 1 + (k * 7) % 5, 1.0, 7, m, 0.18, 0.9, 0.0)
        s.box(61, 9, 71, 18, 9, "glass", 0.24)
        s.put(np.hypot(s.xs - 88, s.ys - 8) < 8, 7 - np.hypot(s.xs - 86, s.ys - 6) * 0.3, "teal", 0.08)  # The world.
        s.put((np.hypot(s.xs - 88, s.ys - 8) < 8) & (noise(104, 62, 9, 7, 5, 2) > 0.52), 8, "green", 0.04)
        s.box(82, 16, 95, 18, 8, "metal", 0.0)
    thing("flat_desk", 104, 62, desk, 71, 0.14)

    def plush(s):  # A yellow dog to sleep with, when the real one is not allowed on the bed.
        s.put(((s.xs - 14) / 9) ** 2 + ((s.ys - 13) / 5) ** 2 < 1, 5, "ochre", 0.08)
        s.put(np.hypot(s.xs - 6, s.ys - 8) < 5.4, 7, "ochre", 0.14)
        s.put(((s.xs - 9) / 2.4) ** 2 + ((s.ys - 9) / 5) ** 2 < 1, 9, "ochre", -0.12)
        s.box(1, 9, 3, 11, 9, "wood", -0.4)
        s.box(4, 6, 6, 8, 9, "wood", -0.4)
        line(s, 21, 12, 25, 6, 1.6, 6, "ochre", 0.1, 1.2)
        s.box(3, 12, 10, 14, 8, "rust", 0.05)
    thing("flat_plush", 27, 18, plush, 72)


# --------------------------------------------------------------------------- her drawings
RED, DARK_RED = "#d8402f", "#9c2b2c"


class Crayon:
    """Draws the way a seven-year-old does: with wax, in a hurry, and never quite straight."""

    def __init__(self, w, h, k, seed):
        self.img = Image.new("RGBA", (w * k, h * k), rgb("#e4dcc4") + (255,))
        self.px, self.k, self.r = self.img.load(), k, random.Random(seed)
        self.w, self.h = w * k, h * k

    def dot(self, x, y, wide, color, wax=0.86):
        n = max(1, round(wide * self.k * 0.5)) if self.k > 1 else 1
        for j in range(n):
            for i in range(n):
                px, py = int(x * self.k + i - n / 2), int(y * self.k + j - n / 2)
                if 0 <= px < self.w and 0 <= py < self.h and self.r.random() < (wax if self.k > 1 else 1):
                    self.px[px, py] = rgb(color) + (255,)

    def line(self, pts, color, wide=1.0):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = max(2, int(math.hypot(x1 - x0, y1 - y0) * self.k * 1.3))
            ph, amp = self.r.uniform(0, 6), 0.0 if self.k == 1 else 0.22
            for i in range(n + 1):
                u = i / n
                self.dot(x0 + (x1 - x0) * u + math.sin(u * 7 + ph) * amp, y0 + (y1 - y0) * u + math.cos(u * 6 + ph) * amp, wide, color)

    def fill(self, inside, box, color, gap=0.72):
        """Scribbles something full, mostly inside the lines."""
        x0, y0, x1, y1 = box
        for py in range(int(y0 * self.k), int(y1 * self.k) + 1):
            for px in range(int(x0 * self.k), int(x1 * self.k) + 1):
                x, y = px / self.k, py / self.k
                stroke = 1.0 if self.k == 1 else 0.5 + 0.5 * math.sin((px * 0.9 + py * 1.7) * 0.55)
                if inside(x + self.r.uniform(-0.2, 0.2), y) and self.r.random() < gap + 0.28 * stroke and 0 <= px < self.w and 0 <= py < self.h:
                    self.px[px, py] = rgb(color) + (255,)

    def disc(self, x, y, rx, ry, color, gap=0.72):
        self.fill(lambda a, b: ((a - x) / rx) ** 2 + ((b - y) / ry) ** 2 < 1, (x - rx, y - ry, x + rx, y + ry), color, gap)

    def umbrella(self, x, y, r, tilt=0.0):
        self.fill(lambda a, b: math.hypot(a - x, (b - y) * 1.25) < r and b < y, (x - r, y - r, x + r, y), RED, 0.86)
        self.line([(x - r, y), (x - r * 0.33, y - 0.6), (x + r * 0.33, y), (x + r, y - 0.2)], DARK_RED, 0.8)
        self.line([(x, y - r * 0.82), (x + tilt, y + r * 1.15), (x + tilt - 1.4, y + r * 1.15)], "#4a3a36", 0.8)

    def person(self, x, y, tall, coat, hair, cap=False):
        self.disc(x, y - tall * 0.42, tall * 0.2, tall * 0.26, coat)
        self.disc(x, y - tall * 0.82, tall * 0.14, tall * 0.15, "#e0b48c", 0.9)
        for q in (-1, 1):
            if self.k > 1:  # Two eyes, two arms and a smile, whenever there is room.
                self.dot(x + q * tall * 0.055, y - tall * 0.85, 0.7, "#33241f", 1)
                self.line([(x + q * tall * 0.15, y - tall * 0.56), (x + q * tall * 0.3, y - tall * 0.4)], coat, 1.0)
            self.line([(x + q * tall * 0.08, y - tall * 0.2), (x + q * tall * 0.1, y)], "#4a3a36", 0.9)
        if self.k > 1:
            self.line([(x - tall * 0.05, y - tall * 0.77), (x, y - tall * 0.75), (x + tall * 0.05, y - tall * 0.77)], "#a0402f", 0.6)
        if cap:
            self.line([(x - tall * 0.16, y - tall * 0.94), (x + tall * 0.2, y - tall * 0.92)], "#50685c", 1.4)
        else:
            for q in (-1, 1):
                self.line([(x + q * tall * 0.1, y - tall * 0.94), (x + q * tall * 0.24, y - tall * 0.66)], hair, 1.0)

    def dog(self, x, y, s, way=1):
        for q in (-0.7, -0.4, 0.4, 0.7):
            self.line([(x + q * s, y - s * 0.4), (x + q * s, y)], "#c9912f", 1.0)
        self.disc(x, y - s * 0.62, s * 0.95, s * 0.36, "#dca53c")
        self.disc(x + way * s * 0.98, y - s * 1.06, s * 0.4, s * 0.34, "#dca53c")
        self.line([(x + way * s * 0.8, y - s * 1.2), (x + way * s * 0.72, y - s * 0.8)], "#a8701f", 1.0)
        self.line([(x - way * s * 0.9, y - s * 0.7), (x - way * s * 1.35, y - s * 1.25)], "#c9912f", 1.2)
        self.dot(x + way * s * 1.06, y - s * 1.12, 1.0, "#33241f", 1)

    def duck(self, x, y, s, color):
        self.disc(x, y - s * 0.3, s * 0.7, s * 0.34, color)
        self.disc(x + s * 0.62, y - s * 0.78, s * 0.28, s * 0.26, color)
        self.line([(x + s * 0.88, y - s * 0.76), (x + s * 1.15, y - s * 0.7)], "#dc8a2f", 0.9)

    def rain(self, n, keep=None):
        for _ in range(n):
            x, y = self.r.uniform(1, self.w / self.k - 2), self.r.uniform(0, self.h / self.k * 0.8)
            if keep is None or not keep(x, y):
                self.line([(x, y), (x - 0.5, y + 1.6)], "#7ea0b8", 0.7)

    def ground(self, y, color="#7d9a55"):
        self.line([(0, y), (self.w / self.k * 0.5, y + 0.4), (self.w / self.k, y - 0.2)], color, 1.3)


def drawing(which, k, seed=3):
    c = Crayon(32, 23, k, seed + which)
    if which == 0:  # All three of them, and one umbrella that is not big enough.
        c.rain(26, lambda x, y: 6 < x < 23 and y > 4)
        c.ground(20.6)
        c.person(10.5, 20.5, 11.5, "#4f6276", "", True)
        c.person(17.6, 20.5, 7.6, "#e0b13a", "#7a4a26")
        c.dog(25.2, 20.5, 3.3, -1)
        c.umbrella(15.4, 7.6, 6.6)
    elif which == 1:  # Him, dry.
        c.rain(30, lambda x, y: 6 < x < 26 and y > 5)
        c.ground(20.6)
        c.dog(15.5, 20.5, 5.4)
        c.umbrella(16, 9.4, 8.2, 0.6)
    elif which == 2:  # The pond. Every one of them is brown.
        c.fill(lambda x, y: y > 15 + math.sin(x * 0.6) * 0.5, (0, 14, 31.9, 22.9), "#86aec2", 0.6)
        for x, y, s in ((4, 17.6, 3.1), (10.4, 18.8, 2.6), (15.6, 17.8, 2.2), (20.2, 19, 2.2), (24.6, 18, 2.2)):
            c.duck(x, y, s, "#8a5f36")
        c.umbrella(26.4, 6.8, 4.6)
        c.person(26.8, 14.4, 6.6, "#e0b13a", "#7a4a26")
        c.disc(5, 4.4, 2.6, 2.6, "#e8b53a", 0.8)
    elif which == 3:  # If the wind is strong enough.
        c.ground(21.4)
        c.fill(lambda x, y: 3 < x < 9 and 15 < y < 21, (3, 15, 9, 21), "#a8745c", 0.7)
        c.line([(2.4, 15), (6, 11.6), (9.8, 15)], "#7b3b34", 1.2)
        c.umbrella(20.6, 7.8, 6.0, 0.4)
        c.person(20.4, 19.2, 6.4, "#e0b13a", "#7a4a26")
        c.dog(12.6, 21.2, 2.2, 1)
    else:  # Asleep. The umbrella is a tent.
        c.fill(lambda x, y: y < 14, (0, 0, 31.9, 14), "#41557c", 0.55)
        for x, y in ((4, 3), (27, 5), (22, 2), (9, 7)):
            c.dot(x, y, 1.4, "#f2dc84", 1)
        c.ground(19.4, "#6b7f4d")
        c.umbrella(16, 15.4, 10)
        c.dog(18.4, 19.4, 3.2)
        c.disc(10.6, 17.8, 3.4, 1.4, "#e0b13a", 0.8)
        c.disc(7.4, 17, 1.2, 1.2, "#e0b48c", 0.95)
    return c


def drawings():
    """Small ones for the wall, in a row, and two big ones to look at closely."""
    sheet = Image.new("RGBA", (34 * 5, 25))
    for i in range(5):
        img = drawing(i, 1).img
        d = ImageDraw.Draw(sheet)
        d.rectangle([i * 34, 0, i * 34 + 33, 24], fill=rgb("#efe7d0") + (255,))
        d.line([(i * 34, 24), (i * 34 + 33, 24)], fill=rgb("#a59a80") + (255,))
        sheet.paste(img, (i * 34 + 1, 1))
        d.point([(i * 34 + 16, 1), (i * 34 + 17, 1)], fill=rgb("#c23838") + (255,))
    save(sheet, "flat_drawings")
    save(drawing(0, 7).img, "flat_drawing_rain")
    save(drawing(2, 7).img, "flat_drawing_pond")


if __name__ == "__main__":
    for step in (walls, father, radio, lamp, hall, drawings):
        step()
    print("Wrote the art of the radio flat")

"""Makes the pixel art for the fish ponds in The Quiet Mud.

Run from the project folder:  python3 tools/make_pond_art.py
Names of steps after it draw only those:  python3 tools/make_pond_art.py hut photo
Needs Pillow and numpy. It uses the light of make_city_art.py, but its own colours: teal shadows, mud
brown and the last golden light. The city's purple stays in the city.
"""
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

import make_city_art as city
from make_art import bayer, noise, ramp, rgb, save
from make_city_art import ID, Sheet, haze, thing
from make_yard_art import rust, tube

PAL = {
    "stone": ["#10222a", "#1b333b", "#2a474d", "#416265", "#63807a", "#95a183", "#d9c892"],
    "plank": ["#14191c", "#27292a", "#433b32", "#66533c", "#8d7049", "#b99457", "#e8c67e"],
    "tin": ["#12222b", "#1c3640", "#2d5059", "#4a6e71", "#74928a", "#abb796", "#e8dfac"],
    "brick": ["#19191f", "#30262a", "#523833", "#764c3b", "#9a6847", "#c08d5a", "#e6bd7a"],
    "net": ["#1a2b30", "#2b4446", "#446060", "#657d74", "#8a9880", "#b3b38c", "#dccf9c"],
    "gloom": ["#091318", "#0d1a20", "#13242b", "#1b3037", "#274044", "#385451", "#54695c"],
    "lime": ["#2b3d3c", "#4a5e55", "#74836e", "#9ca587", "#c2c4a2", "#dfdcba", "#f4efd4"],
}
for name, colors in PAL.items():
    ID[name] = len(city.TABLE)
    city.TABLE = np.concatenate([city.TABLE, np.array([[rgb(c) for c in colors]], np.uint8)])
city.TABLE[ID["moss"]] = [rgb(c) for c in ("#14231f", "#21382d", "#34503a", "#506a49", "#76844f", "#a89d56", "#d6b96c")]


def boards(s, x0, y0, x1, y1, wide, mat, z=3.0, shade=0.0, up=True):
    """A wall of boards, no two quite the same."""
    s.box(x0, y0, x1, y1, z, mat, shade)
    n = 0
    for p in range(int(x0 if up else y0), int(x1 if up else y1), wide):
        tone = shade + s.r.uniform(-0.09, 0.07)
        if up:
            s.box(p, y0, min(p + wide - 1, x1), y1 - (s.r.randint(0, 3) if n % 3 else 0), z + 0.4, mat, tone)
            s.box(p + wide - 1, y0, min(p + wide, x1), y1, z - 1.4, mat, shade - 0.24)
        else:
            s.box(x0, p, x1, min(p + wide - 1, y1), z + 0.4, mat, tone)
            s.box(x0, p + wide - 1, x1, min(p + wide, y1), z - 1.4, mat, shade - 0.24)
        n += 1


def tin_roof(s, x0, x1, y_left, y_right, thick, z=7.0, mat="tin", shade=0.03):
    """Corrugated iron from the side. It never lies quite flat."""
    f = np.clip((s.xs - x0) / max(1, x1 - x0), 0, 1)
    top = y_left + (y_right - y_left) * f + np.sin(s.xs * 0.09) * 0.8
    on = (s.xs >= x0) & (s.xs < x1) & (s.ys >= top) & (s.ys < top + thick)
    s.put(on, z + (s.xs.astype(int) % 5 < 2) * 1.4, mat, shade)
    s.put(on & (s.ys < top + 1), z + 2, mat, shade + 0.18)
    s.put(on & (s.ys > top + thick - 1.2), z - 1, mat, shade - 0.2)


# --------------------------------------------------------------------------- the hut on stilts
HUT_DECK = 104  ## How far below the top of the picture you stand.


def hut():
    w, h = 214, 234

    def back(s):
        for x, lean in ((22, -3), (72, 0), (138, 1), (188, 4)):  # The stilts. They go on under the water.
            tube(s, x, HUT_DECK, x + lean, h, 3.4, "plank", -0.12, 2)
            tube(s, x, HUT_DECK + 4, x + lean * 0.5, HUT_DECK + 40, 1.2, "plank", 0.0, 5)
        tube(s, 22, HUT_DECK + 8, 72, h - 40, 1.6, "plank", -0.2, 1)
        tube(s, 188, HUT_DECK + 8, 138, h - 40, 1.6, "plank", -0.2, 1)
        for y in range(HUT_DECK + 14, h, 12):  # A ladder nobody would trust.
            s.box(196, y, 211, y + 2, 4, "plank", -0.05)
        s.box(196, HUT_DECK, 198, h, 5, "plank", -0.1)
        s.box(209, HUT_DECK, 211, h, 5, "plank", -0.1)
        boards(s, 36, 40, 176, HUT_DECK, 9, "gloom", 1, 0.06)  # The room behind.
        s.dark(36, 40, 176, 56, 0.16)
        s.dark(36, 56, 176, 66, 0.07)
        s.box(94, 52, 122, 76, 0, "lime", 0.04, 0.1)  # A window, and the evening in it.
        s.box(94, 62, 122, 76, 0, "plank", 0.36, 0.2)
        for r in ((92, 50, 124, 53), (92, 75, 124, 79), (92, 50, 95, 78), (121, 50, 124, 78), (107, 52, 109, 76)):
            s.box(*r, 4, "plank", -0.05)
        s.box(132, 62, 170, 65, 5, "plank", 0.02)  # A shelf: tins, a jar, a clock without hands.
        for x, y, ww, mat in ((135, 55, 6, "brick"), (143, 53, 7, "tin"), (152, 56, 5, "stone"), (160, 54, 7, "lime")):
            s.box(x, y, x + ww, 62, 5, mat, -0.12)
        s.box(134, 90, 172, HUT_DECK, 4, "plank", -0.1)  # A bunk, made.
        s.box(132, 87, 174, 92, 6, "net", -0.05)
        s.box(160, 83, 173, 88, 7, "lime", -0.12)
        tube(s, 46, 46, 46, 66, 0.8, "stone", -0.1, 3)  # A coat on its nail, and boots under it.
        s.put((np.abs(s.xs - 48) < 5 + (s.ys - 58) * 0.12) & (s.ys > 57) & (s.ys < 82), 5, "tin", -0.12)
        s.box(42, 96, 47, HUT_DECK, 5, "brick", -0.22)
        s.box(50, 96, 55, HUT_DECK, 5, "brick", -0.22)
        s.box(6, HUT_DECK, 208, HUT_DECK + 7, 7, "plank", 0.06)  # The deck.
        for x in range(6, 208, 13):
            s.box(x, HUT_DECK, x + 1, HUT_DECK + 7, 3, "plank", -0.2)
        s.box(6, HUT_DECK + 7, 208, HUT_DECK + 9, 3, "plank", -0.24)
        for x in (8, 200):  # What is left of the rail.
            s.box(x, HUT_DECK - 20, x + 3, HUT_DECK, 5, "plank", 0.0)
        tube(s, 9, HUT_DECK - 17, 34, HUT_DECK - 13, 1.2, "plank", 0.05, 5)
        rust(s, ["tin"], 11, 0.62)
    thing("pond_hut", w, h, back, 11, 0.2, 14)

    def front(s):
        boards(s, 34, 38, 62, HUT_DECK, 8, "plank", 4, -0.02)
        boards(s, 88, 38, 178, HUT_DECK, 8, "plank", 4, 0.0)
        s.box(62, 38, 88, 54, 4, "plank", -0.05)
        s.box(60, 52, 63, HUT_DECK, 6, "plank", 0.08)
        s.box(87, 52, 90, HUT_DECK, 6, "plank", 0.08)
        s.box(60, 50, 90, 54, 6, "plank", 0.1)
        s.box(118, 56, 146, 78, 0, "gloom", 0.05)  # A window with one shutter.
        for r in ((116, 54, 148, 57), (116, 77, 148, 81), (116, 54, 119, 80), (145, 54, 148, 80), (131, 56, 133, 78)):
            s.box(*r, 6, "plank", 0.06)
        boards(s, 149, 53, 164, 81, 5, "tin", 6, -0.05)
        tin_roof(s, 22, 192, 34, 18, 9)
        tube(s, 164, 22, 164, 2, 2.6, "tin", -0.05, 6)  # The stove pipe.
        s.box(159, 0, 170, 3, 7, "tin", 0.05)
        tube(s, 104, 58, 100, 88, 1.0, "net", 0.1, 6)  # A net on a hook, and three floats.
        for k in range(5):
            tube(s, 104, 58, 94 + k * 4, 86 - abs(k - 2) * 3, 0.7, "net", 0.0, 6)
        for x, y in ((96, 84), (102, 88), (109, 83)):
            s.put(np.hypot(s.xs - x, s.ys - y) < 2.6, 8, "brick", 0.1)
        rust(s, ["tin"], 12, 0.55)
    thing("pond_hut_front", w, h, front, 12, 0.42, 18)


# --------------------------------------------------------------------------- sheds, tanks and tables

def boat():
    """The last boat. Somebody turned it over and propped it up, so that it would be dry when they came back."""
    def make(s):
        k = np.clip((s.xs - 6) / 100, 0, 1)
        top = 30 - 24 * np.sin(k * math.pi) ** 0.6 + k * 2  # The keel is on top now.
        low = 30 + 5 * np.sin(k * math.pi)
        hull = (s.xs > 5) & (s.xs < 107) & (s.ys > top) & (s.ys < low + 2)
        s.put(hull, 4 - np.abs(s.ys - (top + low) / 2) * 0.05, "plank", -0.02)
        for n in range(1, 5):  # Planks that follow its shape.
            y = top + (low - top) * n / 5
            s.put(hull & (np.abs(s.ys - y) < 0.8), 2, "plank", -0.24)
        s.put(hull & (s.ys > low - 1.5), 7, "tin", 0.02)
        s.put((np.abs(s.ys - top) < 1.6) & (s.xs > 20) & (s.xs < 92), 8, "plank", 0.16)
        for x in (13, 95):  # Two trestles.
            tube(s, x, 32, x - 5, 56, 1.7, "plank", -0.05, 3)
            tube(s, x, 32, x + 5, 56, 1.7, "plank", -0.1, 2)
        tube(s, 60, 36, 74, 55, 1.4, "plank", 0.1, 6)  # An oar.
        s.put(np.hypot((s.xs - 76) / 3, (s.ys - 55) / 5) < 1, 6, "plank", 0.14)
        s.box(30, 48, 44, 56, 5, "tin", -0.05)
        s.box(29, 46, 45, 49, 6, "tin", 0.1)
        rust(s, ["tin"], 25, 0.6)
    thing("pond_boat", 112, 56, make, 25, 0.42, 14)


def shed():
    def make(s):
        boards(s, 12, 16, 156, 82, 10, "gloom", 0, 0.1)
        s.a = np.where((s.ys > 60 + noise(168, 88, 18, 9, 4, 3)[:s.h, :s.w] * 34) & (s.xs > 70) & (s.xs < 120), 0, s.a)  # A hole in the back.
        s.dark(12, 16, 156, 30, 0.16)
        for x in (8, 78, 152):
            s.box(x, 14, x + 6, 88, 5, "plank", -0.03)
            s.box(x, 14, x + 1, 88, 3, "plank", -0.2)
        s.box(6, 18, 162, 22, 4, "plank", -0.12)
        for x0, seed in ((18, 1), (92, 2)):  # Nets hung up under the roof.
            for k in range(8):
                y = 24 + 25 * math.sin(math.pi * (k + 0.5) / 8) ** 0.7
                tube(s, x0 + k * 6, 22, x0 + 4 + k * 5.5, y, 0.7, "net", -0.05, 4)
                tube(s, x0 + k * 6, 34, x0 + 6 + k * 6, 31, 0.6, "net", -0.12, 4)
        for x, y in ((22, 47), (48, 49), (100, 48), (128, 46)):
            s.put(np.hypot(s.xs - x, s.ys - y) < 2.4, 6, "brick", 0.12)
        s.box(126, 66, 146, 88, 5, "tin", -0.08)  # A tub and a stack of boxes.
        s.box(124, 64, 148, 67, 6, "tin", 0.08)
        for y in (56, 67, 78):
            s.box(18 + y % 3, y, 50 + y % 3, y + 10, 5, "plank", -0.08)
            s.box(18 + y % 3, y + 4, 50 + y % 3, y + 6, 3, "plank", -0.28)
        tin_roof(s, 0, 168, 6, 11, 8)
        rust(s, ["tin"], 21, 0.52)
    thing("pond_shed", 168, 88, make, 21, 0.44, 16)

    def tank(s):
        s.put((np.abs(s.xs - 34) < 30) & (s.ys > 8) & (s.ys < 58), 3 + 4 * np.sqrt(np.clip(1 - ((s.xs - 34) / 30) ** 2, 0, 1)), "tin", 0.02)
        for y in (10, 26, 42, 56):
            s.put((np.abs(s.xs - 34) < 31) & (np.abs(s.ys - y) < 1.4), 9, "tin", 0.05)
        s.put((np.abs(s.xs - 34) < 32) & (s.ys >= 5) & (s.ys < 9), 9, "tin", 0.14)
        for x in (10, 30, 52):
            s.box(x, 58, x + 6, 74, 4, "stone", -0.08)
        tube(s, 62, 50, 74, 50, 2.4, "tin", 0, 6)
        tube(s, 74, 50, 74, 60, 2.4, "tin", -0.05, 6)
        rust(s, ["tin"], 22, 0.56, 18)
    thing("pond_tank", 80, 74, tank, 22, 0.4, 14)

    def table(s):  # The scale still knows its job. It says that nothing weighs nothing.
        for x in (6, 78):
            s.box(x, 32, x + 5, 60, 4, "plank", -0.08)
        s.box(0, 27, 90, 33, 6, "plank", 0.08)
        s.box(6, 44, 82, 47, 3, "plank", -0.16)
        s.box(12, 24, 40, 27, 6, "tin", 0.1)
        s.box(24, 19, 28, 24, 5, "tin", -0.02)
        s.put(np.hypot(s.xs - 26, s.ys - 11) < 9.5, 7, "tin", 0.02)
        s.put(np.hypot(s.xs - 26, s.ys - 11) < 7.2, 5, "lime", 0.02, 0.1)
        tube(s, 26, 11, 26, 5.5, 0.8, "brick", -0.3, 8)
        s.box(52, 20, 74, 27, 5, "plank", 0.02)
        s.box(54, 22, 72, 24, 3, "plank", -0.24)
        rust(s, ["tin"], 23, 0.6)
    thing("pond_table", 90, 60, table, 23, 0.2, 6)

    def drums(s):  # Somebody rolled them in here so that nobody would see them.
        for cx, cy, turn in ((26, 26, 0.0), (58, 34, 1.2)):
            u = (s.xs - cx) * math.cos(turn) + (s.ys - cy) * math.sin(turn)
            v = -(s.xs - cx) * math.sin(turn) + (s.ys - cy) * math.cos(turn)
            on = (np.abs(u) < 11) & (np.abs(v) < 18)
            s.put(on, 3 + 3 * np.sqrt(np.clip(1 - (u / 11) ** 2, 0, 1)), "ochre", -0.05)
            for k in (-17, -6, 6, 17):
                s.put(on & (np.abs(v - k) < 1.4), 7, "ochre", -0.12)
            s.put(on & (np.hypot(u, v) < 5), 6, "gloom", -0.1)
        s.put(on & (np.abs(v - 17) < 2), 2, "gloom", -0.2)
        rust(s, ["ochre"], 24, 0.5, 14)
        crust = noise(84, 56, 12, 9, 6, 3) + s.ys / 56 * 0.35
        s.put((s.a > 0) & (crust > 0.82), 6, "lime", 0.0)
    thing("pond_drums", 84, 56, drums, 24)


# --------------------------------------------------------------------------- the tower and the pump house

def tower():
    def mid(s):  # Goes on for ever. 64 high, and it fits onto itself.
        for x in (8, 100):
            s.box(x, 0, x + 6, 64, 5, "tin", 0.02)
            s.box(x, 0, x + 1, 64, 3, "tin", -0.18)
        s.box(8, 30, 106, 33, 4, "tin", 0.0)
        for a, b in (((14, 0), (100, 31)), ((100, 0), (14, 31)), ((14, 33), (100, 64)), ((100, 33), (14, 64))):
            tube(s, *a, *b, 1.3, "tin", -0.14, 2)
        for x in (48, 62):
            s.box(x, 0, x + 2, 64, 6, "tin", 0.05)
        for y in range(3, 64, 8):
            s.box(48, y, 64, y + 2, 6, "tin", 0.08)
        rust(s, ["tin"], 31, 0.55)
    s = Sheet(114, 64, 31)
    mid(s)
    save(s.image(), "pond_tower_mid")

    def foot(s):
        for x, q in ((8, -1), (100, 1)):
            tube(s, x + 3, 0, x + 3 + q * 4, 142, 3.4, "tin", 0.0, 5)
            s.box(x - 6, 134, x + 14, 150, 6, "stone", 0.05)
        tube(s, 12, 4, 104, 74, 1.4, "tin", -0.14, 2)
        tube(s, 104, 4, 12, 74, 1.4, "tin", -0.14, 2)
        s.box(6, 72, 110, 76, 4, "tin", 0.02)
        for x in (48, 62):
            s.box(x, 0, x + 2, 92, 6, "tin", 0.05)
        for y in range(5, 92, 8):
            s.box(48, y, 64, y + 2, 6, "tin", 0.08)
        boards(s, 24, 98, 92, 150, 8, "plank", 3, -0.06)  # The little house at its foot.
        s.box(44, 104, 70, 150, 0, "gloom", -0.1)
        s.box(41, 101, 73, 105, 6, "plank", 0.06)
        s.box(41, 104, 44, 150, 6, "plank", 0.02)
        s.box(70, 104, 73, 150, 6, "plank", 0.02)
        s.put((s.xs > 70) & (s.xs < 84) & (s.ys > 106 + (s.xs - 70) * 0.3) & (s.ys < 150), 7, "plank", 0.0)  # Its door, open.
        s.box(74, 124, 76, 128, 8, "tin", 0.2)
        tin_roof(s, 12, 104, 96, 92, 7)
        rust(s, ["tin"], 32, 0.52)
    thing("pond_tower_foot", 114, 150, foot, 32, 0.36, 14)


def pump():
    """The brick pump house. It was built to last, and it is the only thing here that did."""
    def make(s):
        gable = 22 + np.abs(s.xs - 104) * 0.3
        wall = (s.xs > 14) & (s.xs < 194) & (s.ys > gable)
        row = (s.ys // 5).astype(int)
        joint = (s.ys.astype(int) % 5 == 4) | ((s.xs.astype(int) + (row % 2) * 5) % 10 == 9)
        s.put(wall, np.where(joint, 2.2, 3), "brick", -0.02 + ((row * 7 + (s.xs.astype(int) + (row % 2) * 5) // 10 * 5) % 6 - 3) * 0.018)
        s.s -= joint * wall * 0.1
        s.put(wall & (s.ys < gable + 5), 7, "stone", 0.06)
        for x in (14, 184):
            s.put((s.xs >= x) & (s.xs < x + 10) & (s.ys > gable), 6, "brick", 0.04)
        s.box(10, 146, 198, 164, 6, "stone", 0.0)
        for cx in (48, 160):  # Tall windows with round heads.
            arch = np.hypot(s.xs - cx, np.minimum(0, s.ys - 72)) < 13
            arch &= s.ys < 118
            ring = (np.hypot(s.xs - cx, np.minimum(0, s.ys - 72)) < 16) & (s.ys < 118) & (s.ys > 54)
            s.put(ring, 5, "stone", 0.0)
            s.put(arch, 0, "gloom", 0.0)
            for k in (-7, 0, 7):
                s.put(arch & (np.abs(s.xs - cx - k) < 0.8), 3, "stone", -0.14)
            for y in (74, 88, 102):
                s.put(arch & (np.abs(s.ys - y) < 0.8), 3, "stone", -0.14)
            s.box(cx - 19, 117, cx + 19, 122, 7, "stone", 0.08)
        s.put(np.hypot(s.xs - 104, s.ys - 46) < 11, 6, "stone", 0.04)  # Where a clock was.
        s.put(np.hypot(s.xs - 104, s.ys - 46) < 8, 1, "gloom", 0.06)
        s.box(84, 88, 124, 164, 5, "stone", 0.0)  # The door.
        s.box(88, 94, 120, 164, 0, "gloom", -0.12)
        boards(s, 88, 94, 104, 164, 5, "tin", 3, -0.08)
        s.box(101, 126, 103, 133, 6, "tin", 0.25)
        tin_roof(s, 74, 134, 82, 82, 6, 9)
        for x in (76, 130):
            tube(s, x, 88, x + (8 if x < 100 else -8), 98, 1.4, "tin", -0.1, 6)
        for y, x0, x1 in ((134, 0, 22), (134, 186, 208)):  # And the pipes, thicker than you are tall.
            s.box(x0, y - 9, x1, y + 9, 6 + 0, "tin", 0.0)
            f = np.clip(1 - ((s.ys - y) / 9) ** 2, 0, 1)
            s.put((s.xs >= x0) & (s.xs < x1) & (np.abs(s.ys - y) < 9), 5 + 4 * np.sqrt(f), "tin", 0.0)
            for x in (x0 + 4, x1 - 6):
                s.box(x, y - 11, x + 4, y + 11, 10, "tin", 0.06)
        rust(s, ["tin"], 41, 0.56)
    thing("pond_pump", 208, 164, make, 41, 0.42, 26)


# --------------------------------------------------------------------------- small things that move

def bits():
    def cart_back(s):
        for x in (12, 60):
            s.put(np.hypot(s.xs - x, s.ys - 6) < 6, 6, "tin", 0.08)
            s.put(np.hypot(s.xs - x, s.ys - 6) < 2, 8, "brick", 0.0)
            tube(s, x, 8, x - (4 if x < 30 else -4), 54, 1.8, "tin", 0.0, 5)
        s.box(10, 12, 62, 15, 5, "tin", 0.0)
        s.box(4, 46, 68, 56, 1, "gloom", 0.12)
        rust(s, ["tin"], 51, 0.55, 14)
    thing("pond_cart", 72, 64, cart_back, 51)

    def cart_front(s):
        s.put((s.ys >= 0) & (s.ys < 18) & (np.abs(s.xs - 36) < 35 - s.ys * 0.5), 5, "tin", 0.05)
        s.box(1, 0, 71, 3, 8, "tin", 0.14)
        for x in (18, 36, 54):
            s.box(x, 3, x + 2, 17, 7, "tin", 0.0)
        rust(s, ["tin"], 52, 0.5, 14)
    thing("pond_cart_front", 72, 18, cart_front, 52, 0.1)

    def post(s):
        s.box(6, 6, 12, 106, 5, "tin", 0.0)
        s.box(6, 6, 7, 106, 3, "tin", -0.2)
        s.box(0, 0, 18, 6, 7, "tin", 0.08)
        tube(s, 9, 26, 17, 8, 1.4, "tin", -0.08, 4)
        s.box(3, 98, 15, 106, 7, "stone", 0.04)
        rust(s, ["tin"], 53, 0.5, 16)
    thing("pond_post", 18, 106, post, 53, 0.3, 5)

    def pillar(s):  # A feeding post in the middle of the water.
        s.box(13, 10, 27, 128, 4, "stone", -0.06)
        s.box(13, 10, 15, 128, 2, "stone", -0.2)
        s.box(24, 10, 27, 128, 5, "stone", 0.04)
        for y in (56, 29):
            s.box(9, y + 2, 31, y + 6, 3, "stone", -0.16)
        s.box(4, 0, 36, 5, 7, "stone", 0.08)
        s.box(7, 5, 33, 11, 5, "stone", -0.06)
    thing("pond_pillar", 40, 128, pillar, 64, 0.5, 16)

    def rail(s):
        s.box(0, 0, 64, 2, 8, "tin", 0.16)
        s.box(0, 2, 64, 5, 4, "tin", -0.08)
        s.box(0, 5, 64, 7, 6, "tin", 0.02)
        rust(s, ["tin"], 54, 0.52, 14)
    thing("pond_rail", 64, 7, rail, 54)

    def crate(s):
        boards(s, 0, 0, 48, 20, 7, "plank", 4, 0.02, False)
        for x in (0, 22, 44):
            s.box(x, 0, x + 4, 20, 7, "plank", 0.06)
        s.box(8, 8, 18, 12, 4, "lime", -0.1)
    thing("pond_crate", 48, 20, crate, 55, 0.3)

    def buoy(s):
        r = np.hypot(s.xs - 6.5, s.ys - 6.5)
        s.put(r < 6.5, 3 + np.sqrt(np.clip(42 - r * r, 0, None)), "teal", 0.1)
        s.put((np.abs(s.xs - 6.5) < 1) | (np.abs(s.ys - 6.5) < 1) & (r < 6.5), 9, "net", 0.05)
        s.a = np.where(r < 6.5, s.a, 0)
        s.put(np.hypot(s.xs - 9, s.ys - 3.5) < 1.5, 9, "lime", 0.3)
    thing("pond_buoy", 13, 13, buoy, 56)

    def basket(s):  # A keep-net with cork round its rim.
        s.put((np.abs(s.xs - 18) < 16 - s.ys * 0.25) & (s.ys >= 4) & ((s.xs + s.ys) % 5 < 1.2), 3, "net", 0.05)
        s.put((np.abs(s.xs - 18) < 16 - s.ys * 0.25) & (s.ys >= 4) & ((s.xs - s.ys) % 5 < 1.2), 3, "net", -0.05)
        for x in range(1, 36, 7):
            s.put(np.hypot((s.xs - x - 3) / 3.4, (s.ys - 3) / 2.8) < 1, 6, "brick", 0.12)
    thing("pond_basket", 36, 24, basket, 57)

    def plank(s):
        s.box(0, 0, 14, 5, 4, "plank", 0.08)
        s.box(0, 0, 1, 5, 2, "plank", -0.2)
        s.box(13, 0, 14, 5, 2, "plank", -0.2)
        s.box(0, 4, 14, 5, 2, "plank", -0.18)
        s.box(2, 1, 3, 2, 5, "tin", 0.2)
        s.box(11, 1, 12, 2, 5, "tin", 0.2)
    sheet = Image.new("RGBA", (56, 6))
    for k in range(4):
        s = Sheet(32, 8, 60 + k)
        plank(s)
        if k == 3:
            s.a = np.where((s.xs > 8 + s.ys) & (s.ys < 6), 0, s.a)  # Broken off.
        sheet.paste(s.image().crop((0, 0, 14, 6)), (14 * k, 0))
    save(sheet, "pond_planks")

    def end_post(s):
        s.box(3, 0, 10, 46, 5, "plank", 0.0)
        s.box(3, 0, 4, 46, 3, "plank", -0.2)
        s.box(2, 0, 11, 3, 7, "plank", 0.1)
        for y in (8, 26):
            s.box(2, y, 11, y + 3, 7, "net", 0.08)
    thing("pond_bridge_post", 13, 46, end_post, 58, 0.24)

    def gate(s):
        boards(s, 0, 0, 24, 82, 9, "plank", 4, -0.04, False)
        for x in (1, 19):
            s.box(x, 0, x + 4, 82, 7, "tin", 0.0)
        s.box(0, 0, 24, 4, 8, "tin", 0.12)
        rust(s, ["tin"], 59, 0.5, 14)
    thing("pond_gate", 24, 82, gate, 59, 0.2, 10)

    def frame(s):
        for x in (4, 46):
            s.box(x, 6, x + 6, 74, 5, "tin", 0.0)
            s.box(x, 6, x + 1, 74, 3, "tin", -0.2)
        s.box(0, 4, 56, 10, 7, "tin", 0.08)
        tube(s, 28, 10, 28, 50, 1.4, "tin", 0.05, 4)
        s.box(2, 68, 14, 76, 7, "stone", 0.05)
        s.box(42, 68, 54, 76, 7, "stone", 0.05)
        rust(s, ["tin"], 61, 0.5, 14)
    thing("pond_gate_frame", 56, 76, frame, 61, 0.3, 6)

    def wheel(s):
        r = np.hypot(s.xs - 11.5, s.ys - 11.5)
        s.put(np.abs(r - 9.5) < 1.6, 6, "brick", 0.12)
        for k in range(3):
            a = k * math.pi / 3
            tube(s, 11.5 - 9 * math.cos(a), 11.5 - 9 * math.sin(a), 11.5 + 9 * math.cos(a), 11.5 + 9 * math.sin(a), 0.9, "brick", 0.05, 5)
        s.put(r < 3, 8, "tin", 0.2)
    thing("pond_wheel", 23, 23, wheel, 62)

    def inlet(s):
        s.put((s.xs < 20) & (np.abs(s.ys - 9) < 8), 3 + 4 * np.sqrt(np.clip(1 - ((s.ys - 9) / 8) ** 2, 0, 1)), "tin", 0.0)
        s.box(16, 0, 22, 18, 8, "tin", 0.08)
        s.put(np.hypot((s.xs - 21) / 0.4, s.ys - 9) < 6, 1, "gloom", -0.2)
        rust(s, ["tin"], 63, 0.5, 12)
    thing("pond_inlet", 24, 18, inlet, 63, 0.3)


# --------------------------------------------------------------------------- the room behind the culvert

def room():
    """Dry for the first time in thirty years. Somebody kept the things in here that nobody was supposed to weigh."""
    w, h = 200, 50

    def make(s):
        s.box(0, 0, w, h, 0, "gloom", 0.05, 0.4)
        for y in range(9, h, 10):
            s.box(0, y, w, y + 1, -1, "gloom", -0.2)
        ring = 0.5 + 0.5 * np.sin(s.xs * 0.05)
        s.s -= (np.abs(s.xs - w / 2) > 52) * 0.12 + ring * 0.03
        tide = (s.ys > 33 + noise(w, h, 24, 9, 3, 3) * 6)
        s.put(tide, 0.6, "moss", -0.16)
        s.box(56, 19, 98, 22, 5, "plank", -0.02)  # A shelf with dried fish on a line above it.
        for x, y, ww, mat in ((59, 10, 7, "tin"), (68, 12, 6, "brick"), (76, 8, 8, "tin"), (87, 13, 9, "lime")):
            s.box(x, y, x + ww, 19, 5, mat, -0.12)
        tube(s, 104, 4, 148, 5, 0.6, "net", 0.1, 4)
        for k, x in enumerate((109, 117, 126, 134, 142)):
            s.put((np.hypot((s.xs - x) / 2.6, (s.ys - 12) / 6.0) < 1), 5, "net", 0.02 - 0.04 * (k % 2))
            s.put((np.abs(s.xs - x) < (s.ys - 16) * 0.8) & (s.ys > 15) & (s.ys < 20), 5, "net", -0.05)
        s.box(112, 34, 146, 38, 6, "plank", 0.05)  # A crate for a table, a stool, a lamp.
        s.box(115, 38, 143, h, 4, "plank", -0.1)
        s.box(76, 38, 92, 41, 6, "plank", 0.0)
        s.box(78, 41, 80, h, 4, "plank", -0.1)
        s.box(88, 41, 90, h, 4, "plank", -0.1)
        s.box(132, 24, 139, 34, 5, "tin", 0.0)
        s.box(133, 26, 138, 32, 3, "ochre", 0.3)
        s.box(134, 21, 137, 24, 5, "tin", 0.1)
    thing("pond_room", w, h, make, 71, 0.0, 16)


# --------------------------------------------------------------------------- behind everything

def rows():
    """The other basins, row behind row, out to where you can't tell water from sky."""
    w, h = 1280, 96
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    r = random.Random(81)
    for n, (y, tone, edge, water) in enumerate(((44, "#6a7f72", "#a39a78", "#b59a6c"), (58, "#4a6965", "#8a8f70", "#8f8f74"), (76, "#305058", "#6c7f6c", "#5f7a72"))):
        step = (150, 210, 290)[n]
        x = -r.randint(0, step)
        while x < w:
            ww = step + r.randint(-26, 30)
            d.rectangle([x, y, x + ww - 9, h], fill=rgb(water) + (255,))
            for _ in range(int(ww / 8)):  # Light lying on the water.
                q = x + r.randint(4, max(5, ww - 34))
                yy = y + r.randint(3, h - y)
                d.line([(q, yy), (q + r.randint(5, 22), yy)], fill=rgb(("#e3bd78", "#c4ac74", "#8f9a80")[n]) + (255,))
            d.rectangle([x + ww - 9, y - 2, x + ww, h], fill=rgb(tone) + (255,))
            d.line([(x + ww - 9, y - 3), (x + ww, y - 3)], fill=rgb(edge) + (255,))
            if r.random() < 0.6:  # Poles for the feeding rail.
                px = x + ww - 5
                top = y - r.randint(16, 26) - n * 6
                d.line([(px, y), (px, top)], fill=rgb(tone) + (255,), width=1 + n // 2)
                d.line([(px - step * 0.55, top + 1), (px + 4, top + 1)], fill=rgb(tone) + (255,))
            for _ in range(int((9 if r.random() < 0.55 else 2) * (1 + n * 0.5))):  # Reeds have taken this one.
                q = x + r.gauss(ww * 0.4, ww * 0.2)
                tall = r.randint(5, 13) + n * 7
                d.line([(q, y + 3), (q + r.randint(-3, 4), y - tall)], fill=rgb(tone) + (255,))
            x += ww
        d.rectangle([0, y, w, y], fill=rgb(edge) + (255,))
    a = np.array(img)
    a[:, :, 3] = np.where(a[:, :, 3] > 0, 255, 0)
    img = haze(Image.fromarray(a), 34, 100, "#24464c", 0.62)
    save(img, "pond_rows")


def fore():
    """Dark reeds close to the camera. Low ones, because here you have to see the water."""
    img = Image.new("RGBA", (1280, 150))
    d = ImageDraw.Draw(img)
    r = random.Random(78)
    ink = (8, 21, 28, 255)
    for cx in (60, 420, 760, 1120):
        for _ in range(17):
            x = r.gauss(cx, 30)
            h, lean = r.randint(18, 62), r.randint(-20, 24)
            pts = [(x + lean * (i / 9) ** 2, 150 - h * i / 9) for i in range(10)]
            for i in range(9):
                d.line([pts[i], pts[i + 1]], fill=ink, width=3 if i < 4 else 2)
            if r.random() < 0.3:
                tx, ty = pts[-1]
                d.rounded_rectangle([tx - 3, ty - 2, tx + 3, ty + 13], 3, fill=ink)
    save(img, "pond_fore")


# --------------------------------------------------------------------------- the photograph

SEPIA = ["#2b2019", "#463527", "#654e38", "#876c4d", "#a98c66", "#c9ad83", "#e2cba0", "#f0e0bd"]


def photo():
    """The first catch after the new dam. Five people, one carp, and behind them the thing that will end all this."""
    w, h = 220, 150
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    v = 0.86 - ys / h * 0.12 + (noise(w, h, 60, 18, 5, 4) - 0.5) * 0.14  # Sky.
    water = ys > 78
    v = np.where(water, 0.6 + (noise(w, h, 40, 3, 6, 3) - 0.5) * 0.34 - (ys - 78) * 0.002, v)
    v = np.where(water & (ys > 104 + np.sin(xs * 0.05) * 1.5), 0.4 + (noise(w, h, 9, 6, 8, 3) - 0.5) * 0.3, v)  # The dam they stand on.
    tone = Image.fromarray((np.clip(v, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(tone)

    def g(x):
        return int(x * 255)
    # Far away, two chimneys with scaffolding round them. The second one isn't half as high yet.
    d.rectangle([150, 66, 206, 79], fill=g(0.6))
    d.rectangle([158, 60, 172, 79], fill=g(0.57))
    for x, top, ww in ((180, 20, 7), (196, 46, 7)):
        d.rectangle([x, top, x + ww, 79], fill=g(0.58))
        d.rectangle([x, top, x + 1, 79], fill=g(0.52))
        for y in range(top - 4, top + 26, 6):
            d.line([(x - 4, y), (x + ww + 4, y)], fill=g(0.5))
        for q in (x - 4, x + ww + 4):
            d.line([(q, top - 7), (q, top + 24)], fill=g(0.5))
    d.line([(166, 60), (166, 24)], fill=g(0.5))  # A crane.
    d.line([(150, 28), (190, 24)], fill=g(0.5))
    d.line([(154, 28), (154, 46)], fill=g(0.54))
    for x in range(8, 146, 34):  # Basins, brand new.
        d.line([(x, 84), (x + 26, 84)], fill=g(0.74))
        d.line([(x + 26, 84), (x + 32, 96)], fill=g(0.48))

    def person(x, foot, tall, coat, skin=0.8, cap=None, arms=None, skirt=False, lean=0.0):
        head = foot - tall
        k = tall / 58.0
        d.rectangle([x - 5 * k, foot - 24 * k, x - 1, foot], fill=g(coat - 0.12))
        d.rectangle([x + 1, foot - 24 * k, x + 5 * k, foot], fill=g(coat - 0.16))
        d.rectangle([x - 7 * k, foot - 2, x - 1, foot], fill=g(0.12))
        d.rectangle([x + 1, foot - 2, x + 7 * k, foot], fill=g(0.12))
        if skirt:
            d.polygon([(x - 6 * k, foot - 30 * k), (x + 6 * k, foot - 30 * k), (x + 9 * k, foot - 9 * k), (x - 9 * k, foot - 9 * k)], fill=g(coat))
        d.polygon([(x - 7 * k + lean, head + 13 * k), (x + 7 * k + lean, head + 13 * k), (x + 7 * k, foot - 22 * k), (x - 7 * k, foot - 22 * k)], fill=g(coat))
        d.polygon([(x + 3 * k + lean, head + 13 * k), (x + 7 * k + lean, head + 13 * k), (x + 7 * k, foot - 22 * k), (x + 4 * k, foot - 22 * k)], fill=g(min(1, coat + 0.12)))
        d.ellipse([x - 4.4 * k + lean, head + 1, x + 4.4 * k + lean, head + 12 * k], fill=g(skin))
        d.ellipse([x - 4.4 * k + lean, head + 1, x + 0.5 * k + lean, head + 12 * k], fill=g(skin - 0.16))
        if cap is not None:
            d.pieslice([x - 5.4 * k + lean, head - 2 * k, x + 5.4 * k + lean, head + 9 * k], 180, 360, fill=g(cap))
            d.line([(x + lean, head + 3.5 * k), (x + 7.5 * k + lean, head + 4 * k)], fill=g(cap - 0.05))
        else:
            d.pieslice([x - 5 * k + lean, head - 1, x + 5 * k + lean, head + 11 * k], 170, 350, fill=g(0.22))
        for px in (-1.7 * k, 1.9 * k):
            d.point((x + px + lean, head + 7 * k), fill=g(0.16))
        d.line([(x - 1.4 * k + lean, head + 9.4 * k), (x + 1.8 * k + lean, head + 9.2 * k)], fill=g(0.34))
        for hx, hy in arms or ():
            sx = x + (6.5 * k if hx > x else -6.5 * k) + lean
            d.line([(sx, head + 16 * k), ((sx + hx) / 2, max(head + 26 * k, hy - 2)), (hx, hy)], fill=g(coat - 0.05), width=4)
            d.ellipse([hx - 2, hy - 2, hx + 2, hy + 2], fill=g(skin))
    # Three carry it, one points at it, and the smallest has to be held back.
    person(36, 132, 62, 0.3, cap=0.18, arms=((52, 100),))
    person(150, 133, 60, 0.36, cap=0.24, arms=((134, 101),))
    person(92, 128, 57, 0.62, cap=None, arms=((80, 98), (104, 98)), skirt=True)
    # The carp. It is as long as a man.
    cx, cy = 92, 104
    a = np.array(tone).astype(float)
    u, q = (xs - cx) / 48.0, (ys - cy - 3 * ((xs - cx) / 48.0) ** 2)
    fat = 12.5 * np.sqrt(np.clip(1 - np.abs(u) ** 2.2, 0, 1)) * (1 - 0.16 * u)
    body = (np.abs(u) < 1) & (np.abs(q) < fat)
    scales = ((np.floor(ys / 4) % 2 * 3 + xs) % 6 < 1.4) | (ys % 4 < 1)
    a = np.where(body, 255 * (0.62 - q / 13 * 0.24 - scales * (np.abs(u + 0.05) < 0.7) * 0.13), a)
    tail = (xs > cx + 43) & (xs < cx + 62) & (np.abs(q) < (xs - cx - 40) * 0.62) & (np.abs(q) > (xs - cx - 54) * 0.7)
    a = np.where(tail, 255 * (0.42 + ((xs + ys) % 3 < 1) * 0.1), a)
    fin = (np.abs(xs - cx - 4) < 16) & (q < -fat + 1) & (q > -fat - 7 + np.abs(xs - cx) * 0.25)
    a = np.where(fin, 255 * (0.36 + ((xs) % 3 < 1) * 0.1), a)
    a = np.where(np.hypot(xs - cx + 38, ys - cy + 1) < 2.4, 255 * 0.9, a)
    a = np.where(np.hypot(xs - cx + 38, ys - cy + 1) < 1.2, 25, a)
    a = np.where((np.abs(xs - cx + 46) < 3) & (np.abs(ys - cy - 5) < 0.8), 40, a)
    a = np.where(body & (np.abs(np.hypot(xs - cx + 26, (ys - cy) * 0.8) - 7) < 0.8) & (xs > cx - 26), 255 * 0.34, a)
    tone = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(tone)
    for x, y in ((52, 100), (134, 101), (80, 96), (104, 96)):  # Hands on top of it.
        d.ellipse([x - 2, y - 2, x + 3, y + 2], fill=g(0.84))
    person(178, 134, 56, 0.5, cap=0.72, arms=((160, 96),), lean=-1)
    person(20, 138, 36, 0.7, arms=((29, 112), (8, 112)))
    v = np.array(tone).astype(float) / 255
    # Thirty years in a tin: fingerprints, a fold, a stain, and a corner gone.
    v = v * 0.78 + 0.17 + (noise(w, h, 3, 3, 9, 2) - 0.5) * 0.09
    edge = np.minimum(np.minimum(xs, w - 1 - xs), np.minimum(ys, h - 1 - ys))
    v += np.clip((14 - edge) / 14, 0, 1) * 0.16
    v += (np.abs(xs - 118 - np.sin(ys * 0.2) * 0.7) < 0.7) * 0.2 - (np.abs(xs - 119.5 - np.sin(ys * 0.2) * 0.7) < 0.7) * 0.12
    ring = np.abs(np.hypot(xs - 196, ys - 122) - 21)
    v -= np.clip(2.4 - ring, 0, 1) * 0.1
    img = np.zeros((h, w, 4), np.uint8)
    img[..., :3] = ramp(v, SEPIA, 0.8)
    img[..., 3] = 255
    border = edge < 4
    img[border, :3] = rgb("#efe4c8")
    img[(edge >= 4) & (edge < 5), :3] = rgb("#b79d74")
    gone = (xs + ys * 0.8 + np.sin(xs * 0.8) * 2) < 15
    img[gone, 3] = 0
    save(Image.fromarray(img), "note_catch")


STEPS = {"hut": hut, "boat": boat, "shed": shed, "tower": tower, "pump": pump, "bits": bits, "room": room, "rows": rows, "fore": fore, "photo": photo}

if __name__ == "__main__":
    for step in sys.argv[1:] or STEPS:
        STEPS[step]()
    print("Drew the fish ponds")

"""Makes the pixel art for the pump house, and the siren that stands on its roof.

Run from the project folder:  python3 tools/make_siren_art.py
Needs Pillow and numpy. It paints with the light of the city's furniture (the Sheet class in make_city_art.py),
but in the colours of the swamp: brick, wet iron, old green paint and brass.
"""
import math

import numpy as np
from PIL import Image, ImageDraw

import make_city_art as city
from make_art import noise, rgb, save

for _name, _tones in {
    "brick": ["#15120f", "#251c17", "#3a2a20", "#54402e", "#725840", "#977853", "#c09d6c"],
    "mortar": ["#141513", "#22241f", "#35372e", "#4c4d3f", "#676652", "#8a8567", "#b3a982"],
    "iron": ["#0b1519", "#142328", "#20353a", "#304b4e", "#476664", "#69877f", "#9bb3a0"],
    "paint": ["#0f1c1b", "#192d2a", "#26413b", "#37574d", "#4d7163", "#6c8d7a", "#97af95"],
    "brass": ["#211810", "#3c2d19", "#604824", "#876631", "#b08a43", "#d3af60", "#f0db94"],
    "earth": ["#181210", "#2a201b", "#40322a", "#5b483a", "#7b644e", "#a08568", "#c8ad88"],
    "blue": ["#10181f", "#1a2731", "#273946", "#38505e", "#4f6b77", "#718b91", "#a0b2ae"],
    "reed": ["#12201d", "#1f332a", "#324b37", "#4c6645", "#728354", "#a29d63", "#d3c07a"],
}.items():
    city.ID[_name] = len(city.ID)
    city.PAL[_name] = _tones
    city.TABLE = np.append(city.TABLE, np.array([[rgb(c) for c in _tones]], dtype=np.uint8), 0)
Sheet, ID = city.Sheet, city.ID

W, H = 1300, 336  # The inside of the pump house. The floor is its lower edge.
WINDOW = (262, 94, 498, 206)  # Where it is open, on the picture.


def out(s, name, base=0.44, strength=0.17):
    img = s.image(base, strength)
    save(img, name)
    return img


def round_(s, x, y, r, z, mat, shade=0.0, bulge=1.0):
    d = np.hypot(s.xs - x, s.ys - y)
    s.put(d <= r, z + np.sqrt(np.clip(r * r - d * d, 0, None)) * bulge, mat, shade)


def upright(s, x0, y0, x1, y1, z, mat, shade=0.0):
    """A standing pipe or cylinder: bright where it is round towards you."""
    mid, half = (x0 + x1) / 2, (x1 - x0) / 2
    f = np.clip((s.xs + 0.5 - mid) / half, -1, 1)
    s.put((s.xs >= x0) & (s.xs < x1) & (s.ys >= y0) & (s.ys < y1), z, mat, shade - 0.2 * np.abs(f - 0.3) ** 1.4 + 0.1 * (np.abs(f - 0.34) < 0.12))


def lying(s, x0, y0, x1, y1, z, mat, shade=0.0):
    mid, half = (y0 + y1) / 2, (y1 - y0) / 2
    f = np.clip((s.ys + 0.5 - mid) / half, -1, 1)
    s.put((s.xs >= x0) & (s.xs < x1) & (s.ys >= y0) & (s.ys < y1), z, mat, shade - 0.18 * (f + 0.35) + 0.1 * (np.abs(f + 0.5) < 0.16))


def flange(s, x0, y0, x1, y1, z, mat, bolts, shade=0.0):
    s.box(x0, y0, x1, y1, z, mat, shade)
    wide = x1 - x0 > y1 - y0
    for k in range(bolts):
        q = (k + 0.5) / bolts
        x, y = (x0 + (x1 - x0) * q, (y0 + y1) / 2) if wide else ((x0 + x1) / 2, y0 + (y1 - y0) * q)
        s.put(np.hypot(s.xs + 0.5 - x, s.ys + 0.5 - y) < 1.5, z + 2, mat, shade + 0.12)


# --------------------------------------------------------------------------- the building

def wall():
    s = Sheet(W, H, 12)
    up = H - s.ys
    row = (s.ys // 6).astype(int)
    joint = (s.ys % 6 < 1) | ((s.xs + (row % 2) * 7) % 14 < 1)
    tone = noise(W, H, 3, 2, 3, 2)[:H, :W] - 0.5
    s.put(s.ys >= 0, np.where(joint, 0.0, 1.3), "brick", -0.16 + tone * 0.22, 0.5)
    s.put(joint, 0.0, "mortar", -0.2, 0.3)
    low = up < 86 + (noise(W, 32, 60, 9, 5, 3)[0, :W] - 0.5)[None, :] * 3  # Green oil paint, as high as a man's shoulder.
    s.put(low, 1.6, "paint", -0.14, 0.4)
    s.put((up < 90) & (up >= 86), 2.4, "brass", -0.3)
    peel = noise(W, H, 46, 30, 9, 4)[:H, :W] + np.clip((60 - up) / 60, 0, 1) * 0.12
    bare = low & (peel > 0.66)
    s.put(bare & joint, 0.0, "mortar", -0.2)
    s.put(bare & ~joint, 1.1, "brick", -0.18 + tone * 0.2, 0.5)
    s.box(0, H - 9, W, H, 3, "mortar", -0.2)
    # Iron beams under the roof, and what holds them.
    s.box(0, 0, W, 12, 6, "iron", -0.22)
    s.box(0, 9, W, 12, 7, "iron", -0.05)
    for x in range(118, W, 232):
        s.box(x, 0, x + 12, H - 9, 3.4, "mortar", -0.2, 0.5)
        s.box(x + 1, 12, x + 11, H - 9, 3.8, "brick", -0.2, 0.5)
        s.put((s.xs >= x) & (s.xs < x + 12) & (s.ys % 6 < 1) & (s.ys > 12), 3.2, "mortar", -0.22)
        s.box(x - 5, 12, x + 17, 20, 6, "iron", -0.12)
        for k in range(5):
            s.box(x - 5 - k * 3, 12, x - 2 - k * 3, 20 - k * 2, 5, "iron", -0.14)
            s.box(x + 14 + k * 3, 12, x + 17 + k * 3, 20 - k * 2, 5, "iron", -0.14)
    # Two mains that run the whole length and come down into every pump.
    lying(s, 0, 24, W, 40, 8, "iron", 0.0)
    lying(s, 540, 46, W, 54, 7, "brass", -0.16)
    for x in (60, 300, 520, 742, 930, 1164):
        flange(s, x, 21, x + 7, 43, 12, "iron", 3, 0.04)
    for x in (600, 720, 890, 1100):
        s.box(x, 44, x + 4, 56, 10, "brass", 0.0)
    for x0, x1, y1 in ((604, 618, 150), (1046, 1060, 170)):
        upright(s, x0, 38, x1, y1, 8, "iron", 0.02)
        flange(s, x0 - 3, 58, x1 + 3, 64, 12, "iron", 3, 0.05)
        flange(s, x0 - 3, y1 - 8, x1 + 3, y1, 12, "iron", 3, 0.02)
    upright(s, 1116, 52, 1124, H - 9, 6, "brass", -0.1)  # The steam goes this way.
    for y in (96, 180, 262):
        flange(s, 1113, y, 1127, y + 5, 9, "brass", 2, 0.05)
    # The window: a stone frame with a deep sill. The hole itself is cut out below.
    x0, y0, x1, y1 = WINDOW
    s.box(x0 - 9, y0 - 12, x1 + 9, y1 + 5, 4, "mortar", 0.02, 0.5)
    for k in range(17):  # A flat arch of standing bricks.
        x = x0 - 9 + k * (x1 - x0 + 18) / 17
        s.box(x, y0 - 12, x + 1, y0, 2, "mortar", -0.3)
        s.box(x + 1, y0 - 12, x + (x1 - x0 + 18) / 17, y0, 5, "brick", -0.02 + 0.06 * (k % 3), 0.5)
    s.box(x0 - 16, y1 + 5, x1 + 16, y1 + 12, 9, "mortar", 0.12, 0.4)
    s.box(x0 - 14, y1 + 12, x1 + 14, y1 + 15, 4, "mortar", -0.2)
    # The way out: two iron doors on a rail, and one that no longer shuts.
    s.box(26, H - 112, 108, H - 106, 8, "iron", 0.02)
    for x in (34, 96):
        s.box(x, H - 116, x + 4, H - 102, 10, "iron", 0.08)
    s.box(30, H - 104, 104, H - 9, 0.5, "iron", -0.34)
    for x0, x1 in ((30, 62), (72, 104)):
        s.box(x0, H - 104, x1, H - 9, 5, "paint", -0.02)
        for q in range(x0 + 5, x1 - 2, 8):
            s.box(q, H - 101, q + 1, H - 12, 3, "paint", -0.18)
        for y in (H - 100, H - 58, H - 18):
            s.box(x0 + 1, y, x1 - 1, y + 4, 7, "paint", 0.04)
    s.box(57, H - 62, 60, H - 48, 9, "brass", 0.05)
    s.box(74, H - 62, 77, H - 48, 9, "brass", 0.05)
    s.dark(62, H - 104, 72, H - 9, -0.5)
    # A board with keys. One hook is empty.
    s.box(536, 166, 582, 194, 4, "earth", -0.06)
    s.box(538, 168, 580, 192, 3, "earth", -0.18)
    for k in range(6):
        x, y = 543 + (k % 3) * 13, 171 + (k // 3) * 11
        s.box(x, y, x + 2, y + 2, 5, "brass", 0.1)
        if k != 4:
            s.box(x, y + 2, x + 1, y + 7, 4, "brass", -0.02)
            s.box(x, y + 6, x + 3, y + 8, 4, "brass", -0.02)
    # A calendar. Somebody crossed out the days, and then nobody did.
    s.box(212, 168, 240, 206, 4, "china", -0.02, 0.2)
    s.box(212, 168, 240, 178, 5, "blue", 0.02)
    s.box(225, 165, 227, 168, 5, "brass", 0.1)
    for k in range(20):
        x, y = 215 + (k % 5) * 5, 181 + (k // 5) * 6
        s.box(x, y, x + 3, y + 1, 3.4, "earth", -0.1)
        if k < 11:
            for q in range(3):
                s.box(x + q, y - 1 + q, x + q + 1, y + q, 4, "earth", -0.24)
    # A row of hooks for coats, and a shelf for hard hats over it.
    s.box(112, 194, 206, 199, 6, "earth", 0.0)
    for k in range(5):
        x = 120 + k * 19
        s.box(x, 197, x + 2, 203, 8, "brass", 0.0)
        s.box(x, 202, x + 4, 204, 8, "brass", 0.05)
    s.box(108, 172, 210, 176, 9, "earth", 0.08)
    for x in (116, 200):
        s.box(x, 176, x + 3, 186, 6, "earth", -0.12)
    for x, mat in ((124, "brass"), (151, "brass"), (180, "china")):
        round_(s, x + 8, 172, 8.5, 6, mat, -0.02, 0.5)
        s.box(x - 2, 170, x + 18, 172, 12, mat, 0.04)
    s.box(108, 172, 210, 176, 9, "earth", 0.08)
    s.dark(108, 176, 210, 180, 0.12)
    # Numbers over the pumps, as tall as a duckling is long.
    img_marks = Image.new("L", (W, H))
    d = ImageDraw.Draw(img_marks)
    for x, n in ((562, 1), (716, 2), (966, 3)):
        digit(d, x, 74, n)
    marks = (np.array(img_marks) > 0) & (noise(W, H, 6, 6, 12, 3)[:H, :W] > 0.27)
    s.put(marks, 1.7, "china", -0.06, 0.6)
    s.streaks(300, 0.09, 110)
    s.streaks(60, 0.14, 190)
    s.s -= np.clip((46 - up) / 46, 0, 1) * 0.09 + np.clip((60 - s.ys) / 60, 0, 1) * 0.07
    grow = noise(W, H, 40, 30, 28, 4)[:H, :W] + np.clip((54 - up) / 54, 0, 1) * 0.22
    s.grow((grow > 0.83) & (s.z < 5))
    s.a[y0:y1, x0:x1] = 0
    s.a[H - 104:H - 9, 62:72] = 0  # The evening comes in through the gap.
    out(s, "pump_wall", 0.5, 0.11)


def digit(d, x, y, n):
    for a in {1: [(8, 0, 13, 30), (3, 4, 8, 8), (3, 26, 18, 30)], 2: [(2, 0, 16, 5), (12, 5, 17, 14), (2, 13, 16, 18), (2, 18, 7, 28), (2, 25, 17, 30)],
              3: [(2, 0, 16, 5), (12, 5, 17, 27), (5, 13, 13, 17), (2, 25, 16, 30)]}[n]:
        d.rectangle((x + a[0], y + a[1], x + a[2] - 1, y + a[3] - 1), fill=255)


def ground():
    s = Sheet(256, 18, 14)
    s.put(s.ys >= 1, 2.4, "mortar", -0.02, 0.5)
    s.box(0, 1, 256, 3, 4, "mortar", 0.1)
    s.put((s.ys >= 6), 1.4, "mortar", -0.16, 0.5)
    for x in (40, 118, 196):
        s.box(x, 1, x + 1, 9, 0, "mortar", -0.3)
    for x in (70, 160, 230):  # Puddles of oil that never dried.
        s.box(x, 1, x + 20, 2, 2, "iron", -0.2)
    s.moss(0.24, 6)
    out(s, "pump_floor")


# --------------------------------------------------------------------------- the machines

def body(name, seed, rust, wide=150):
    """One pump: a cylinder on a cast foot, with its big round belly to one side."""
    s = Sheet(wide, 150, seed)
    s.a[:] = 0
    s.box(4, 134, wide - 4, 150, 4, "iron", -0.16)  # The foot.
    s.box(4, 134, wide - 4, 137, 8, "iron", 0.02)
    for x in range(12, wide - 8, 21):
        s.put(np.hypot(s.xs - x, s.ys - 142) < 2.4, 8, "iron", 0.08)
    lying(s, 0, 104, wide, 120, 5, "iron", -0.06)  # The main goes through all of them.
    for x in (0, wide - 7):
        flange(s, x, 100, x + 7, 124, 11, "iron", 4, 0.02)
    round_(s, 100, 96, 41, 4, "paint", -0.02, 0.42)  # The belly.
    d = np.hypot(s.xs - 100, s.ys - 96)
    s.put((d < 41) & (d > 36), 12, "iron", 0.0)
    for k in range(12):
        a = k * math.tau / 12
        s.put(np.hypot(s.xs - 100 - math.cos(a) * 38.5, s.ys - 96 - math.sin(a) * 38.5) < 1.6, 16, "iron", 0.12)
    s.put(d < 15, 22, "iron", -0.04)
    s.put((d < 15) & (d > 12), 26, "iron", 0.08)
    s.put(d < 5, 28, "brass", 0.06)
    upright(s, 12, 52, 62, 136, 8, "paint", 0.0)  # The cylinder.
    for y in (52, 92, 126):
        flange(s, 8, y, 66, y + 7, 14, "iron", 7, 0.04)
    s.box(20, 68, 40, 80, 10, "brass", -0.04)  # The maker's plate.
    s.box(22, 70, 38, 78, 9, "brass", -0.18)
    for y in (72, 75):
        s.box(24, y, 36 - (y % 5), y + 1, 10, "brass", 0.02)
    s.box(66, 60, 86, 66, 9, "iron", 0.02)
    upright(s, 70, 36, 82, 62, 9, "iron", 0.0)
    r = noise(max(wide, 32), 150, 20, 26, seed + 4, 4)[:150, :wide]
    s.m = np.where((r + s.ys / 150 * 0.12 > 0.86 - rust * 0.3) & (s.a > 0), ID["rust"], s.m)
    s.streaks(60, 0.1, 50)
    s.moss(0.16 + rust * 0.3, seed)
    out(s, name, 0.45, 0.13)


def parts():
    s = Sheet(44, 14, 31)  # What the pistons carry: an iron table, worn bright in the middle.
    s.box(0, 0, 44, 6, 5, "iron", 0.06)
    s.box(6, 0, 38, 2, 6, "iron", 0.2)
    s.box(3, 6, 41, 11, 3, "iron", -0.14)
    s.box(16, 6, 28, 14, 7, "brass", -0.02)
    for x in (6, 37):
        s.put(np.hypot(s.xs - x, s.ys - 8) < 1.8, 7, "iron", 0.1)
    out(s, "pump_table")
    s = Sheet(150, 62, 32)  # The desk.
    s.box(0, 0, 150, 5, 8, "earth", 0.1)
    s.box(4, 5, 146, 12, 5, "earth", -0.1)
    s.box(6, 12, 46, 60, 5, "paint", -0.04)
    s.box(104, 12, 144, 60, 5, "paint", -0.04)
    for x in (10, 108):
        for y in (15, 30, 45):
            s.box(x, y, x + 32, y + 13, 6.5, "paint", 0.0)
            s.box(x + 12, y + 5, x + 20, y + 7, 9, "brass", 0.02)
    s.box(108, 30, 140, 43, 9, "paint", 0.06)  # One drawer was left open.
    s.box(108, 27, 140, 30, 3, "china", 0.0)
    s.box(46, 12, 104, 40, 0.5, "earth", -0.4)
    s.a = np.where((s.xs > 46) & (s.xs < 104) & (s.ys > 14), 0, s.a)
    s.streaks(24, 0.1, 30)
    out(s, "pump_desk")
    s = Sheet(116, 34, 33)  # The board on top of it: dials, lamps and switches.
    s.put((s.ys > 4 + (116 - s.xs) * 0.0) & (s.xs > 1) & (s.xs < 115), 4, "paint", 0.0)
    s.box(0, 2, 116, 6, 8, "iron", 0.08)
    s.box(0, 30, 116, 34, 7, "iron", -0.1)
    for x in (16, 40, 64):
        round_(s, x, 17, 9.5, 6, "iron", 0.0, 0.3)
        s.put(np.hypot(s.xs - x, s.ys - 17) < 7, 4, "china", 0.02, 0.1)
    for k in range(4):
        x = 82 + k * 8
        s.box(x, 11, x + 4, 14, 6, "brass" if k == 1 else "iron", 0.05)
        s.box(x, 20, x + 4, 27, 3, "iron", -0.26)
        s.box(x + 1, 19 + (k % 2) * 4, x + 3, 23 + (k % 2) * 4, 8, "china", 0.0)
    out(s, "pump_board")
    s = Sheet(34, 30, 34)  # A stool with a worn cushion.
    s.box(1, 0, 33, 7, 6, "earth", 0.06)
    s.box(3, 0, 31, 2, 7, "brick", 0.14)
    for x in (4, 26):
        s.box(x, 7, x + 4, 30, 4, "iron", 0.0)
    s.box(4, 19, 30, 22, 3, "iron", -0.1)
    out(s, "pump_stool")
    s = Sheet(104, 118, 35)  # The tool cupboard. It is as big as a house, and nobody closed its doors.
    s.box(12, 0, 92, 118, 2, "earth", -0.3)
    s.box(12, 0, 92, 5, 7, "paint", 0.06)
    for x in (12, 88):
        s.box(x, 0, x + 4, 118, 6, "paint", 0.0)
    s.box(0, 4, 12, 114, 8, "paint", 0.02)
    s.box(92, 4, 104, 114, 8, "paint", -0.04)
    s.box(2, 8, 10, 108, 7, "paint", -0.1)
    s.box(94, 8, 102, 108, 7, "paint", -0.16)
    s.box(16, 44, 88, 48, 7, "earth", 0.04)
    s.dark(16, 48, 88, 60, 0.12)
    # Every tool hangs on its own painted shape. Two shapes are empty.
    for x, kind in ((22, "spanner"), (34, "gone"), (46, "hammer"), (62, "saw"), (78, "gone")):
        shade = -0.36 if kind == "gone" else 0.04
        mat = "china" if kind == "gone" else "iron"
        z = 2.2 if kind == "gone" else 6
        s.box(x, 12, x + 3, 38, z, mat if kind != "hammer" else "earth", shade)
        if kind in ("spanner", "gone"):
            s.put((np.hypot(s.xs - x - 1, s.ys - 12) < 5) & ~((np.abs(s.xs - x - 1) < 2) & (s.ys < 12)), z, mat, shade)
        elif kind == "hammer":
            s.box(x - 5, 10, x + 8, 16, 7, "iron", 0.06)
        else:
            s.put((s.xs >= x) & (s.xs < x + 9) & (s.ys > 14) & (s.ys < 40) & (s.xs - x < 9 - (s.ys - 14) * 0.2), 5, "iron", 0.1)
    for x, w, h, mat in ((18, 14, 18, "brass"), (34, 10, 12, "blue"), (66, 18, 14, "rust")):
        s.box(x, 44 - 0, x + w, 44, 0, mat)
        s.box(x, 62 - h - 14, x + w, 48 - 0 - 4, 5, mat, -0.02)
    s.streaks(30, 0.1, 50)
    s.moss(0.2, 8)
    out(s, "pump_cupboard")
    s = Sheet(28, 28, 36)  # A valve wheel.
    d = np.hypot(s.xs - 13.5, s.ys - 13.5)
    s.a[:] = 0
    s.put((d < 13.5) & (d > 9.6), 5 - np.abs(d - 11.6), "brass", 0.0)
    a = np.arctan2(s.ys - 13.5, s.xs - 13.5)
    for k in range(5):
        off = np.abs(np.angle(np.exp(1j * (a - k * math.tau / 5 - 0.3)))) * d
        s.put((off < 1.5) & (d < 10), 4, "brass", -0.08)
    s.put(d < 4, 7 - d * 0.4, "iron", 0.06)
    out(s, "pump_wheel")


def coats():
    """Seen from below, every coat is a tower. Long rows of cloth that the game can bend."""
    for i, (mat, w, h, hood) in enumerate((("brass", 34, 76, True), ("blue", 32, 68, False), ("earth", 36, 82, False))):
        s = Sheet(max(w, 32), h, 40 + i)
        s.a[:] = 0
        mid = w / 2 - 0.5
        wide = 6 + np.clip((s.ys - 2) / 12, 0, 1) ** 0.7 * (w / 2 - 8) + s.ys / h * 2.0
        fold = np.sin((s.xs - mid) * 0.62 + s.ys * 0.016) * 1.5 + np.sin((s.xs - mid) * 0.23 + 1) * 1.8
        s.put((np.abs(s.xs - mid) < wide) & (s.ys < h - 2 + np.sin(s.xs * 0.7) * 1.2), 3 + fold, mat, -0.02, 0.4)
        for side in (-1, 1):  # Sleeves.
            x = mid + side * (wide - 3)
            s.put((np.abs(s.xs - x) < 3.6) & (s.ys > 9) & (s.ys < h * 0.72), 5 + np.cos((s.xs - x) * 0.7) * 1.4, mat, -0.04 + 0.03 * side, 0.4)
        s.put((np.abs(s.xs - mid) < 1) & (s.ys > 8) & (s.ys < h - 6), 2, mat, -0.26)
        if hood:
            s.put(np.hypot((s.xs - mid) * 1.1, s.ys - 7) < 8, 6, mat, 0.04)
            s.put(np.hypot((s.xs - mid) * 1.3, s.ys - 8) < 5, 2, mat, -0.3)
        for y in range(16, h - 14, 12):
            s.box(mid + 2, y, mid + 4, y + 2, 6, "china" if i == 1 else "iron", 0.05)
        s.box(mid - 9, h * 0.6, mid - 2, h * 0.6 + 2, 6, mat, 0.08)
        s.dark(0, h - 8, w, h, 0.08)
        out(s, "pump_coat_%d" % i, 0.46, 0.14)


# --------------------------------------------------------------------------- outside

def ponds(name, low):
    """What you see from the window: three ponds behind each other, dams with posts, and a sluice. The water is left
    half open, so the real sky colours it."""
    w, h = 460, 120
    img = Image.new("RGBA", (w, h))
    px = img.load()
    r = np.random.default_rng(6)
    n = noise(w, 128, 60, 7, 4, 3)
    bands = [(34, 44, "#4f6d62", "#6d8570"), (56, 72, "#36554f", "#58705a"), (88, 112, "#1f3b3a", "#3c5648")]
    for y in range(h):
        for x in range(w):
            for a, b, dam, lit in bands:
                sink = (b - a) * 0.34 if low else 0.0
                wave = math.sin(x * 0.021 + a) * 1.6 + (n[y % 128, x] - 0.5) * 2
                if a + wave - 5 <= y < a + wave:  # The dam behind the water.
                    px[x, y] = rgb(lit if y < a + wave - 4 else dam) + (255,)
                elif a + wave <= y < a + wave + sink:  # Mud that has been under water for thirty years.
                    px[x, y] = rgb("#2a2c25" if (x * 7 + y * 3) % 11 else "#4d4a38") + (255,)
                elif a + wave + sink <= y < b + 5:
                    k = (y - a) / (b - a)
                    glint = n[(y * 5) % 128, x] > 0.72 + 0.1 * k
                    px[x, y] = rgb("#e8c882" if glint else "#35565a") + (int((150 if glint else 96) + 90 * k),)
    d = ImageDraw.Draw(img)
    base = "#152c2f"
    d.rectangle([0, 112, w, h], fill=rgb(base) + (255,))
    for x in range(-4, w, 3):  # Reeds in front, thick and dark.
        tall = int(r.integers(8, 30) * (0.6 + 0.4 * math.sin(x * 0.03 + 1) ** 2))
        lean = int(r.integers(-3, 4))
        c = rgb(["#152c2f", "#1d3a38", "#2b4a40"][r.integers(0, 3)]) + (255,)
        d.line([(x, 116), (x + lean, 116 - tall)], fill=c)
        if r.random() < 0.22:
            d.rectangle([x + lean - 1, 116 - tall - 1, x + lean, 120 - tall], fill=c)
    for x, y, t in ((70, 33, 9), (150, 33, 9), (232, 33, 9), (310, 33, 9), (390, 33, 9), (40, 55, 14), (130, 55, 14), (330, 55, 14), (424, 55, 14)):
        d.rectangle([x, y - t, x + 1, y + 2], fill=rgb("#24423f") + (255,))
    # The sluice, with its own little wheel.
    d.rectangle([206, 36, 210, 62], fill=rgb("#1c3435") + (255,))
    d.rectangle([232, 36, 236, 62], fill=rgb("#1c3435") + (255,))
    d.rectangle([202, 34, 240, 37], fill=rgb("#2c4a48") + (255,))
    d.rectangle([211, 40 if low else 48, 231, 50 if low else 60], fill=rgb("#4a4a3a") + (255,))
    d.ellipse([215, 24, 227, 34], outline=rgb("#8c6a32") + (255,))
    d.line([(221, 26), (221, 36)], fill=rgb("#8c6a32") + (255,))
    y = 106 if low else 98  # A boat that somebody tied up well.
    d.polygon([(338, y), (384, y - 1), (378, y + 8), (346, y + 8)], fill=rgb("#142529") + (255,))
    d.line([(338, y), (384, y - 1)], fill=rgb("#5d7064") + (255,))
    d.line([(384, y - 1), (398, 84)], fill=rgb("#24423f") + (255,))
    d.rectangle([397, 78, 399, 104], fill=rgb("#1c3435") + (255,))
    save(img, name)


def horn():
    """The siren itself: a drum with slots under a little roof, on a post."""
    s = Sheet(44, 46, 61)
    s.a[:] = 0
    upright(s, 18, 26, 25, 46, 3, "iron", 0.0)
    s.box(12, 40, 31, 46, 5, "iron", 0.0)
    upright(s, 8, 10, 36, 27, 5, "paint", 0.02)
    slot = (s.xs >= 9) & (s.xs < 35) & (s.ys >= 13) & (s.ys < 24) & ((s.xs % 5) < 3)
    s.put(slot, 1, "iron", -0.34)
    s.box(6, 8, 38, 11, 9, "iron", 0.1)
    s.box(6, 25, 38, 28, 8, "iron", 0.02)
    s.put((np.abs(s.xs - 21.5) < 4 + (s.ys - 1) * 1.6) & (s.ys >= 1) & (s.ys < 8), 8, "brass", -0.02)
    s.streaks(12, 0.12, 14)
    out(s, "siren_horn")


if __name__ == "__main__":
    wall()
    ground()
    body("pump_one", 21, 0.35)
    body("pump_two", 22, 0.05)
    body("pump_three", 23, 0.6)
    parts()
    coats()
    ponds("pump_ponds", False)
    ponds("pump_ponds_low", True)
    horn()
    print("Drew the pump house")

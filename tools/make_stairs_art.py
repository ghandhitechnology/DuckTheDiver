"""Makes the pixel art for the stairwell of Empty Windows, a block of flats cut open like a doll's house.

Run from the project folder:  python3 tools/make_stairs_art.py
Needs Pillow and numpy.

The whole block is one painting, so no two walls have to look the same. The plan below says where every
floor, wall and flight of steps is. tools/rooms/stairwell.py builds the solid parts from the same plan.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

from make_art import OUT, bayer, branch, noise, rgb, save
from make_city_art import ID, Sheet, leaves, leg, thing

# --------------------------------------------------------------------------- the plan, in world pixels
FLOOR = [300, 110, -80, -270, -460, -650]  # The last one is the roof.
SLAB = 14
DOORWAY = 112
CHUTE = (12, 46)
LEFT = (60, 350)
HALL = (362, 632)
SHAFT = (638, 738)
RIGHT = (750, 1046)
LAUNDRY = 190  # The small room on the ground floor ends here.
LANDING = 436  # Every landing reaches from the left flats to here.
HALF = 566  # And every half landing from here to the lift.
STEP = (13, 9.5)
STEPS = 10

# Every slab: floor, from, to. Holes are where the plan has nothing.
SLABS = [(1, 60, LANDING), (1, 738, 1046), (2, 60, LANDING), (2, 738, 1046), (3, 150, LANDING), (3, 738, 1046),
         (4, 60, LANDING), (4, 738, 896), (4, 984, 1046)]
# Walls: left edge, wide, top, bottom.
WALLS = [
    (46, 14, -650, -494), (46, 14, -460, 264), (0, 12, -650, 300),  # The outer wall, with the laundry chute on its outside.
    (190, 12, 124, 264),
    (350, 12, 124, 164), (350, 12, -66, -2), (350, 12, -256, -192), (350, 12, -446, -382), (350, 12, -636, -572),
    (738, 12, 124, 188), (738, 12, -66, -2), (738, 12, -256, -140), (738, 12, -446, -382), (738, 12, -636, -572),
    (1046, 14, -650, 300),
]
# What is left of the iron cage around the lift: top and bottom.
CAGE = [(29, 128), (-240, -80), (-351, -300)]
HALVES = [205, 15, -365]  # Half landings that still hang there.
# Flights: foot, which way they climb, steps that are gone.
FLIGHTS = [((LANDING, 300), 1, ()), ((HALF, 205), -1, (5, 6, 7)), ((LANDING, 110), 1, tuple(range(3, 11))), ((HALF, 15), -1, (4, 5, 6)),
           ((LANDING, -80), 1, tuple(range(2, 11))), ((HALF, -175), -1, tuple(range(1, 8))), ((LANDING, -270), 1, (5, 6, 7)),
           ((HALF, -365), -1, tuple(range(1, 8)))]

OX, OY, W, H = -20, -700, 1120, 1070  # Where the painting starts, and its size.


def treads(flight):
    """The steps of a flight that are still there: left edge, height."""
    (x, y), way, gone = flight
    for i in range(1, STEPS + 1):
        if i not in gone:
            yield x + (i - 1) * STEP[0] * way - (STEP[0] if way < 0 else 0), y - i * STEP[1]


# --------------------------------------------------------------------------- a sheet as big as a house

class Section(Sheet):
    """Everything here is in world pixels, and every brush only touches the part it paints."""

    def __init__(self, seed=1):
        super().__init__(W, H, seed)
        self.dusk = np.zeros((H, W))  # How much evening has got in.
        self.warm = np.zeros((H, W))
        self.panes = []
        self.keep = None  # Set this, and whatever is painted next stays out of the dark.

    def on(self, x0, y0, x1, y1):
        x0, y0 = max(0, int(x0 - OX)), max(0, int(y0 - OY))
        x1, y1 = min(W, int(x1 - OX)), min(H, int(y1 - OY))
        cut = (slice(y0, max(y0, y1)), slice(x0, max(x0, x1)))
        return cut, self.xs[cut] + OX, self.ys[cut] + OY

    def paint(self, box, where, z, mat, shade=0.0, grain=0.3):
        """where, z and shade are numbers or functions of x and y."""
        cut, x, y = self.on(*box)
        m = where(x, y) if callable(where) else np.ones(x.shape, bool)
        zz = z(x, y) if callable(z) else z
        ss = shade(x, y) if callable(shade) else shade
        self.z[cut] = np.where(m, zz, self.z[cut])
        self.m[cut] = np.where(m, ID[mat], self.m[cut])
        self.s[cut] = np.where(m, ss + self.n[cut] * grain, self.s[cut])
        self.a[cut] = np.where(m, 1.0, self.a[cut])
        if self.keep is not None:
            self.dusk[cut] = np.where(m, np.minimum(self.dusk[cut], self.keep), self.dusk[cut])

    def box(self, x0, y0, x1, y1, z, mat, shade=0.0, grain=0.3):
        self.paint((x0, y0, x1, y1), None, z, mat, shade, grain)

    def cut(self, x0, y0, x1, y1):
        c, _, _ = self.on(x0, y0, x1, y1)
        self.a[c] = 0

    def shade(self, box, by):
        c, x, y = self.on(*box)
        self.s[c] += by(x, y) if callable(by) else by

    def evening(self, box, by):
        c, x, y = self.on(*box)
        self.dusk[c] += by(x, y) if callable(by) else by

    def lamplight(self, box, by):
        c, x, y = self.on(*box)
        self.warm[c] = np.maximum(self.warm[c], by(x, y) if callable(by) else by)

    def pipe(self, pts, r, mat, shade=0.0, z=4.0):
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            dx, dy = bx - ax, by - ay
            ll = max(1e-6, dx * dx + dy * dy)

            def far(x, y):
                u = np.clip(((x - ax) * dx + (y - ay) * dy) / ll, 0, 1)
                return np.hypot(x - ax - u * dx, y - ay - u * dy)
            self.paint((min(ax, bx) - r - 1, min(ay, by) - r - 1, max(ax, bx) + r + 2, max(ay, by) + r + 2),
                       lambda x, y: far(x, y) <= r, lambda x, y: z + np.sqrt(np.maximum(0, r * r - far(x, y) ** 2)), mat, shade, 0.2)

    def wire(self, x0, y0, x1, y1, sag, mat="metal", shade=-0.3, seed=0):
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1) * 1.5)
        for i in range(n + 1):
            u = i / n
            x, y = x0 + (x1 - x0) * u, y0 + (y1 - y0) * u + sag * 4 * u * (1 - u)
            self.box(x, y, x + 1, y + 1, 3, mat, shade, 0)

    def crack(self, x, y, long, seed, down=1.3):
        r = random.Random(seed)
        a = down
        for _ in range(long):
            a += r.uniform(-0.5, 0.5) + (down - a) * 0.1
            x, y = x + math.cos(a), y + math.sin(a)
            self.shade((x, y, x + 1 + (r.random() < 0.3), y + 1), -0.28)

    def picture_ghost(self, x, y, w, h):
        """A picture hung here for so long that the paper behind it is still bright."""
        self.shade((x, y, x + w, y + h), 0.13)
        self.shade((x, y - 1, x + w, y), -0.1)
        self.box(x + w // 2, y - 5, x + w // 2 + 1, y - 3, 3, "metal", 0.1)

    def finished(self):
        img = self.image(0.42, 0.13)
        a = np.array(img).astype(float)
        steps = bayer(H, W)
        for amount, color, most in ((self.dusk, (12, 15, 34), 0.86), (self.warm, (255, 178, 92), 0.7)):
            k = np.floor(np.clip(amount, 0, most)[..., None] * 14 + steps[..., None]) / 14
            a[..., :3] = a[..., :3] * (1 - k) + np.array(color) * k
        for x0, y0, x1, y1, color in self.panes:
            c, x, y = self.on(x0, y0, x1, y1)
            empty = a[c][..., 3] == 0
            a[c] = np.where(empty[..., None], np.array(color), a[c])
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


# --------------------------------------------------------------------------- walls of every room

def paper(s, x0, k, x1, kind, seed):
    """Wallpaper for one room, thirty years old."""
    top, low = FLOOR[k + 1] + SLAB, FLOOR[k]
    box = (x0, top, x1, low)
    r = random.Random(seed)
    if kind == "kitchen":
        s.paint(box, None, 1, "green", -0.02)
        s.paint((x0, low - 92, x1, low), None, lambda x, y: np.where(((y - low) % 12 == 0) | ((x - x0) % 12 == 0), 0, 1.4), "china", -0.24)
        chess = lambda x, y: (((x - x0) // 12 + (y - low) // 12) % 7 == 0)
        s.paint((x0, low - 92, x1, low), lambda x, y: chess(x, y) & ((y - low) % 12 != 0) & ((x - x0) % 12 != 0), 1.4, "teal", -0.1)
        s.box(x0, low - 96, x1, low - 92, 2.8, "teal", 0.04)
    elif kind == "stripes":
        s.paint(box, None, 1, "ochre", lambda x, y: -0.09 + np.where((x - x0) % 18 < 8, 0.07, -0.04) + ((np.abs((x - x0) % 18 - 4) + np.abs((y - top) % 24 - 12)) < 3) * 0.13)
    elif kind == "flowers":
        def bloom(x, y):
            v = np.full(x.shape, -0.06)
            for fx, fy in ((9, 9), (31, 25)):
                q = np.hypot((x - x0 - fx) % 44 - 22, (y - top - fy) % 32 - 16)
                v += (q < 4.2) * 0.13 - (q < 1.6) * 0.2
                v += ((np.abs((x - x0 - fx) % 44 - 22) < 1) & (np.abs((y - top - fy) % 32 - 23) < 4)) * -0.12
            return v
        s.paint(box, None, 1, "rose", bloom)
    elif kind == "stars":
        s.paint(box, None, 1, "glass", 0.1)
        for _ in range(int((x1 - x0) * (low - top) / 620)):
            x, y = r.randint(x0 + 4, x1 - 5), r.randint(top + 26, low - 70)
            s.box(x, y, x + 1, y + 3, 1, "ochre", 0.1), s.box(x - 1, y + 1, x + 2, y + 2, 1, "ochre", 0.1)
        s.box(x0, low - 62, x1, low, 1.2, "teal", -0.12)
        s.box(x0, low - 78, x1, low - 62, 1.6, "china", -0.1)
        s.box(x0, low - 79, x1, low - 77, 2.4, "teal", 0.05), s.box(x0, low - 63, x1, low - 61, 2.4, "teal", 0.05)
        for x in range(x0 + 7, x1 - 12, 22):  # A row of ducks, all walking the same way. Brown ones.
            for i, row in enumerate(("..XX....", ".XXX....", "OXXX...X", "..XXXXXX", "..XXXXX.", "...XXX..", "...X.X..")):
                for j, c in enumerate(row):
                    if c != ".":
                        s.box(x + j, low - 74 + i, x + j + 1, low - 73 + i, 2, "ochre" if c == "O" else "wood", 0.16 if c == "O" else 0.08, 0.1)
    elif kind == "leaves":
        s.paint(box, None, 1, "green", lambda x, y: -0.05 + 0.1 * (np.abs(np.sin((x - x0) * 0.16 + np.sin(y * 0.12) * 1.4)) < 0.24) + 0.08 * (np.sin((x - x0) * 0.32 + y * 0.3) > 0.86))
    elif kind == "check":
        s.paint(box, None, 1, "teal", lambda x, y: -0.08 + 0.06 * ((x - x0) % 20 < 10) - 0.05 * ((y - top) % 20 < 10) + 0.12 * (((x - x0) % 20 == 0) | ((y - top) % 20 == 0)))
    elif kind == "bath":
        s.paint(box, None, lambda x, y: np.where(((y - low) % 11 == 0) | ((x - x0 + ((y - low) // 11 % 2) * 6) % 12 == 0), 0, 1.5), "china", -0.12)
        s.box(x0, low - 88, x1, low - 77, 1.8, "teal", 0.0)
        s.paint((x0, low - 176, x1, low - 88), lambda x, y: noise_at(x, y, 40, 5) > 0.7, 0.4, "grey", -0.2)
    elif kind == "plaster":
        s.paint(box, None, 1, "grey", -0.1)
        s.box(x0, low - 60, x1, low, 1.3, "green", -0.18)
        s.box(x0, low - 62, x1, low - 60, 1.6, "china", -0.3)
    s.box(x0, low - 9, x1, low, 2.8, "wood", -0.02)  # Skirting board, and a rail for the pictures.
    s.box(x0, top + 14, x1, top + 17, 2.4, "wood", -0.06)
    for _ in range((x1 - x0) // 9):  # Damp runs down.
        x, y, ln = r.randint(x0, x1 - 2), r.randint(top, low - 60), r.randint(20, 110)
        s.shade((x, y, x + r.choice([1, 1, 2, 3]), min(low, y + ln)), lambda px, py: -0.1 * (1 - (py - y) / ln))
    # Paper that has come off, plaster under it, and bricks under that.
    s.paint(box, lambda x, y: noise_at(x, y, 46, seed) > 0.69, 0.3, "grey", -0.12, 0.5)
    bricks(s, box, lambda x, y: noise_at(x, y, 46, seed) > 0.79)
    # Dusk collects in the corners, under the ceiling and by the floor.
    s.evening(box, lambda x, y: 0.26 + 0.16 * np.clip(1 - np.minimum(x - x0, x1 - x) / 46, 0, 1) + 0.24 * np.clip(1 - (y - top) / 60, 0, 1) + 0.08 * np.clip((y - low + 50) / 50, 0, 1))


_fields = {}


def noise_at(x, y, cell, seed):
    if (cell, seed) not in _fields:
        _fields[cell, seed] = noise(W, H, cell, cell * 0.8, seed, 4)
    return _fields[cell, seed][(y - OY).astype(int), (x - OX).astype(int)]


def bricks(s, box, where, mat="rose", shade=-0.2):
    def height(x, y):
        row = np.floor(y / 7)
        return np.where((y % 7 == 6) | ((x + (row % 2) * 7) % 14 == 13), -0.8, 0.2)
    s.paint(box, where, height, mat, shade, 0.5)


def window(s, x, y, w=84, h=88, broken=0):
    """Nothing is painted in the glass, so the real sky shows through."""
    s.box(x - 7, y - 7, x + w + 7, y + h + 6, 3.4, "china", -0.2)
    s.box(x - 11, y + h + 4, x + w + 11, y + h + 10, 5.5, "china", 0.0)
    s.shade((x - 9, y + h + 10, x + w + 9, y + h + 15), -0.2)
    s.cut(x, y, x + w, y + h)
    s.box(x + w // 2 - 2, y, x + w // 2 + 2, y + h, 3, "china", -0.24)
    s.box(x, y + h // 3, x + w, y + h // 3 + 3, 3, "china", -0.24)
    for i, (px, py, pw, ph) in enumerate(((x, y, w // 2 - 2, h // 3), (x + w // 2 + 2, y, w // 2 - 2, h // 3),
                                          (x, y + h // 3 + 3, w // 2 - 2, h - h // 3 - 3), (x + w // 2 + 2, y + h // 3 + 3, w // 2 - 2, h - h // 3 - 3))):
        if broken >> i & 1:  # Only the teeth are left.
            for cx, cy, dx, dy in ((px, py + ph, 13, -20), (px + pw, py + ph, -18, -13), (px + pw, py, -10, 15), (px, py, 9, 12)):
                s.paint((min(cx, cx + dx), min(cy, cy + dy), max(cx, cx + dx), max(cy, cy + dy)),
                        lambda x_, y_: np.abs(x_ - cx) / abs(dx) + np.abs(y_ - cy) / abs(dy) < 1, 1, "glass", 0.34, 0.1)
        else:
            s.panes.append((px, py, px + pw, py + ph, (96, 126, 148, 74)))
            for k in range(3):
                s.panes.append((px + 5 + k, py + 4, px + 6 + k, py + ph - 8 - k * 5, (188, 206, 206, 90)))


def light_from(s, x, y, w, h, lean, low, amount=0.3):
    """Evening light through a window lands on the floor and the lower wall."""
    def patch(px, py):
        u = (py - y - 20) / max(1, low - y - 20)
        left = x + lean * np.clip(u, 0, 1)
        return np.where((px > left) & (px < left + w) & (u > 0.35), amount * np.clip(u, 0, 1), 0)
    c, px, py = s.on(x - 200, y, x + w + 200, low)
    s.dusk[c] = np.maximum(0.05, s.dusk[c] - patch(px, py))


# --------------------------------------------------------------------------- the stairwell

def on_flight(flight, x):
    """Height of the line of a flight at x."""
    (fx, fy), way, _ = flight
    return fy - np.clip((x - fx) * way / STEP[0], 0, STEPS) * STEP[1]


def hall(s):
    x0, x1 = HALL[0], SHAFT[0]
    s.paint((202, FLOOR[1] + SLAB, x1, 300), None, 1, "grey", -0.12)
    s.paint((x0, FLOOR[5] + SLAB, x1, FLOOR[1] + SLAB), None, 1, "grey", -0.1)
    # The old oil paint follows the stairs up, with a line along its top.
    for k in range(5):
        spans = [((LANDING, x1), FLIGHTS[2 * k])] if 2 * k < len(FLIGHTS) else []
        for (a, b), flight in spans:
            s.paint((a, FLOOR[k + 1], b, FLOOR[k]), lambda x, y: (y > on_flight(flight, x) - 58) & (y < on_flight(flight, x) + 1), 1.4, "green", -0.12)
            s.paint((a, FLOOR[k + 1], b, FLOOR[k]), lambda x, y: np.abs(y - on_flight(flight, x) + 58) < 1.5, 2.2, "china", -0.16)
        low = FLOOR[k]
        s.box(x0 if k else 202, low - 58, LANDING, low, 1.4, "green", -0.12)
        s.box(x0 if k else 202, low - 60, LANDING, low - 57, 2.2, "china", -0.16)
        if k == 0:
            s.box(LANDING, low - 40, x1, low, 1.4, "green", -0.16)
    s.paint((202, FLOOR[5] + SLAB, x1, 300), lambda x, y: noise_at(x, y, 60, 31) > 0.68, 0.3, "grey", -0.2, 0.5)
    bricks(s, (202, FLOOR[5] + SLAB, x1, 300), lambda x, y: noise_at(x, y, 60, 31) > 0.76, "rose", -0.26)
    r = random.Random(77)
    for _ in range(46):
        x, y, ln = r.randint(204, x1 - 3), r.randint(FLOOR[5] + 20, 200), r.randint(30, 170)
        if x > x0 or y > 130:
            s.shade((x, y, x + r.choice([1, 2, 3]), min(299, y + ln)), lambda px, py: -0.09 * (1 - (py - y) / ln))
    # Where steps used to be, the wall still remembers them.
    for flight in FLIGHTS:
        (fx, fy), way, gone = flight
        for i in gone:
            a = fx + (i - 1) * STEP[0] * way - (STEP[0] if way < 0 else 0)
            y = fy - i * STEP[1]
            bricks(s, (a, y, a + STEP[0], y + 15), None, "grey", -0.26)
            if i % 3 == 0:
                s.pipe([(a + 5, y + 9), (a + 5 + 7 * way, y + 11 + i % 2 * 3)], 0.8, "rust", -0.05, 2)
    bricks(s, (HALF, -175, x1, -161), None, "grey", -0.26)
    # Bricks and bent iron where a landing broke off.
    for x in range(HALF + 4, x1 - 4, 11):
        s.pipe([(x, -168), (x + r.randint(-4, 4), -158 + r.randint(0, 9))], 0.8, "rust", 0.05, 3)


def back_door(s, cx, low, mat, shade=-0.04, tall=106, wide=50, dog=False):
    x0, x1, top = cx - wide // 2, cx + wide // 2, low - tall
    s.evening((x0 - 6, top - 8, x1 + 6, low), -0.22)
    s.box(x0 - 6, top - 6, x1 + 6, low, 3.4, "wood", 0.0)
    s.box(x0 - 6, top - 8, x1 + 6, top - 5, 5, "wood", 0.1)
    s.box(x0, top, x1, low, 1.5, mat, shade)
    for px, py, pw, ph in ((6, 8, wide - 12, 26), (6, 40, wide // 2 - 9, 22), (wide // 2 + 3, 40, wide // 2 - 9, 22), (6, 70, wide - 12, 28)):
        s.box(x0 + px, top + py, x0 + px + pw, top + py + ph, 0.4, mat, shade - 0.08)
        s.box(x0 + px + 2, top + py + 2, x0 + px + pw - 2, top + py + ph - 2, 1.3, mat, shade)
    s.box(x1 - 7, top + 60, x1 - 3, top + 63, 4, "ochre", 0.16)
    s.box(x1 - 6, top + 60, x1 - 4, top + 69, 3.2, "ochre", 0.0)
    s.box(cx - 5, top + 30, cx + 5, top + 34, 3, "ochre", 0.04)  # A name plate nobody has to read.
    s.shade((cx - 5, top + 32, cx + 4, top + 33), -0.3)
    s.box(x0 - 2, low - 3, x1 + 2, low, 3, "wood", -0.1)
    if dog:  # He always wanted to be the first one in. And her umbrella isn't in its stand.
        for x, y, ln in ((8, 30, 13), (12, 32, 15), (16, 31, 12), (24, 24, 11), (28, 26, 13), (32, 25, 10)):
            for i in range(ln):
                s.shade((x0 + x + i * 0.2, low - y + i, x0 + x + i * 0.2 + 1, low - y + i + 1), 0.24)
        s.box(x0 - 12, low - 22, x0 - 3, low, 4, "teal", 0.06), s.box(x0 - 13, low - 23, x0 - 2, low - 20, 5, "ochre", 0.1)
        s.box(x0 - 11, low - 24, x0 - 4, low - 23, 1, "metal", -0.3)


def street_door(s, cx):
    """Two heavy leaves with the evening behind the glass over them. The bolt is drawn by its script."""
    x0, x1, low = cx - 34, cx + 34, 300
    s.box(x0 - 8, low - 146, x1 + 8, low, 3.6, "china", -0.26)
    s.box(x0 - 11, low - 150, x1 + 11, low - 144, 6, "china", -0.1)
    s.cut(x0, low - 140, x1, low - 114)
    for k in range(5):
        a = math.pi * (k + 1) / 6
        s.pipe([(cx, low - 114), (cx + math.cos(a) * 44, low - 114 - math.sin(a) * 30)], 0.8, "metal", -0.1, 3)
    s.panes.append((x0, low - 140, x1, low - 114, (228, 170, 132, 120)))
    s.box(x0, low - 114, x1, low - 109, 5, "wood", 0.06)
    for a, b in ((x0, cx - 1), (cx + 1, x1)):
        s.box(a, low - 109, b, low, 2, "wood", -0.16)
        for y0, y1 in ((-102, -66), (-58, -36), (-28, -8)):
            s.box(a + 5, low + y0, b - 5, low + y1, 0.6, "wood", -0.26)
            s.box(a + 7, low + y0 + 2, b - 7, low + y1 - 2, 1.8, "wood", -0.14)
    s.box(cx - 1, low - 109, cx + 1, low, 0, "wood", -0.42)
    s.box(cx + 4, low - 62, cx + 7, low - 50, 5, "ochre", 0.12)
    s.box(cx - 12, low - 50, cx - 4, low - 46, 3, "ochre", 0.0)
    for y in (low - 96, low - 20):
        s.box(x0 - 1, y, x0 + 5, y + 7, 4, "metal", -0.05), s.box(x1 - 5, y, x1 + 1, y + 7, 4, "metal", -0.05)
    c, x, y = s.on(x0 - 40, low - 146, x1 + 40, low)
    s.dusk[c] = np.maximum(0.1, s.dusk[c] - 0.2 * np.clip(1 - np.abs(x - cx) / 76, 0, 1))


def steps(s, flight):
    """A flight in section: treads worn hollow in the middle, and what is left of the banister."""
    way = flight[1]
    there = list(treads(flight))
    for x, y in there:
        s.box(x, y + 3, x + STEP[0], y + 15, 3.4, "grey", 0.06)
        s.paint((x, y + 12, x + STEP[0], y + 22), lambda px, py: py < y + 14 + ((px - x) if way < 0 else (STEP[0] - px + x)) * 0.55 + s.n[0, 0], 2.6, "grey", -0.1)
        s.box(x - (1 if way > 0 else 0), y, x + STEP[0] + (1 if way < 0 else 0), y + 3, 5.4, "china", 0.12)
        s.box(x + (0 if way > 0 else STEP[0] - 1), y + 3, x + (1 if way > 0 else STEP[0]), y + 10, 2, "grey", -0.34)
    for x, y in there:  # Iron banisters, bent where the flight broke off.
        lone = not any(abs(a - x - 13) < 1 for a, _ in there) or not any(abs(a - x + 13) < 1 for a, _ in there)
        lean = (4 if way * (x - HALF) > -40 else -4) if lone else 0
        s.pipe([(x + 6, y), (x + 6 + lean, y - 27)], 0.6, "metal", 0.02, 2)
    if there:
        for (ax, ay), (bx, by) in zip(there, there[1:]):
            if abs(ax - bx) < 14:
                s.pipe([(ax + 6, ay - 28), (bx + 6, by - 28)], 1.4, "wood", 0.06, 4)


def slab(s, k, x0, x1, seed):
    """A floor cut through: boards, the beams they rest on, and rubble between them."""
    y = FLOOR[k]
    r = random.Random(seed)
    s.box(x0, y + 5, x1, y + SLAB, 2.6, "grey", -0.2)
    for x in range(x0 + 6, x1 - 8, 26):  # The sawn ends of beams.
        s.box(x, y + 5, x + 9, y + SLAB, 4, "wood", -0.02)
        s.paint((x, y + 5, x + 9, y + SLAB), lambda px, py: np.abs(np.hypot(px - x - 4, py - y - 10) - 2.6) < 0.7, 3.6, "wood", -0.2)
    s.box(x0, y, x1, y + 4, 5, "wood", 0.12)
    s.box(x0, y + 4, x1, y + 5, 1, "wood", -0.36)
    for x in range(x0 + 11, x1, 31):
        s.box(x, y, x + 1, y + 4, 2, "wood", -0.24)
    s.box(x0, y + SLAB - 1, x1, y + SLAB, 1, "grey", -0.4)
    s.shade((x0, y + SLAB, x1, y + SLAB + 9), lambda px, py: -0.2 * (1 - (py - y - SLAB) / 9))
    for e, way in ((x0, -1), (x1, 1)):
        if e in (60, 738, 1046):
            continue
        for i in range(6):  # Boards, laths and wire stick out of the broken end.
            ln = r.uniform(3, 14)
            s.pipe([(e - way * 2, y + 2 + i * 2), (e + way * ln, y + 2 + i * 2 + ln * r.uniform(0, 0.4))], 1.1 if i < 3 else 0.6, "wood" if i < 3 else "rust", 0.05 - i * 0.03, 4)


def frames(s):
    """The far side of every doorway, further back than the wall it goes through."""
    for x, floors, mat in ((350, (1, 2, 3, 4), "wood"), (738, (0, 1, 2, 3, 4), "metal")):
        for k in floors:
            top, low = FLOOR[k + 1] + SLAB, FLOOR[k]
            s.box(x, top, x + 12, low, 0.8, "wood" if mat == "wood" else "road", -0.04)
            s.evening((x, top, x + 12, low), 0.4 if mat == "wood" else 0.5)
            s.keep = 0.24
            s.box(x, low - DOORWAY, x + 2, low, 2.4, mat, 0.08), s.box(x + 10, low - DOORWAY, x + 12, low, 2.4, mat, 0.08)
            s.box(x, low - DOORWAY, x + 12, low - DOORWAY + 3, 3, mat, 0.12)
            s.keep = None


def rug(s):
    """It slid half way through the hole after the television, and changed its mind."""
    y = FLOOR[3]
    s.box(152, y - 2, 232, y + 1, 6, "rust", 0.06), s.box(168, y - 2, 172, y + 1, 6.4, "ochre", 0.1)
    hang = lambda px, py: np.abs(px - 154 - np.sin((py - y) * 0.12) * 2) < 7
    s.paint((140, y - 1, 170, y + 34), hang, 6, "rust", lambda px, py: 0.02 + 0.1 * (np.sin(px * 1.1) > 0.3))
    for q in (8, 22):
        s.paint((140, y + q, 170, y + q + 3), hang, 6.4, "ochre", 0.08)
    s.paint((140, y + 34, 170, y + 38), lambda px, py: hang(px, py) & (px % 3 < 2), 5, "ochre", 0.1)


def plaster_wall(s, x, w, top, low, seed):
    s.box(x, top, x + w, low, 4.4, "grey", 0.02)
    bricks(s, (x, top, x + w, low), lambda px, py: noise_at(px, py, 26, seed) > 0.5, "rose", -0.02)
    s.box(x, top, x + 1, low, 3, "china", -0.2)
    s.box(x + w - 2, top, x + w, low, 5.2, "china", -0.12)


def shaft(s):
    x0, x1 = SHAFT
    bricks(s, (x0, FLOOR[5] + SLAB, x1, 300), None, "road", 0.0)
    s.paint((x0, FLOOR[5] + SLAB, x1, 300), lambda x, y: noise_at(x, y, 50, 12) > 0.6, 0.6, "road", -0.14, 0.5)
    for x in (x0 + 8, x1 - 12):  # Rails the cabin used to run on.
        s.box(x, FLOOR[5] + SLAB, x + 4, 300, 4, "metal", -0.1)
        for y in range(FLOOR[5] + 40, 300, 48):
            s.box(x - 3, y, x + 7, y + 4, 5, "metal", -0.14)
    for k in (1, 2, 3, 4):  # The landing behind the lift.
        y = FLOOR[k]
        s.box(x0, y, x1, y + 6, 2.4, "grey", -0.16)
        s.box(x0 + 22, y - 74, x1 - 22, y, 0.2, "road", -0.3)
        s.box(x0 + 20, y - 76, x1 - 20, y - 73, 2.4, "metal", -0.16)
        for x in range(x0 + 26, x1 - 22, 8):
            s.box(x, y - 72, x + 2, y, 1.6, "metal", -0.22)
    s.evening((x0, FLOOR[5], x1, 300), lambda x, y: 0.62 - 0.36 * np.clip((-330 - y) / 300, 0, 1) - 0.1 * np.clip((y - 200) / 100, 0, 1))
    s.lamplight((x0, 180, x1, 300), lambda x, y: 0.42 * np.clip((y - 170) / 130, 0, 1) ** 2 * (1 - np.abs(x - 688) / 90))


def cage(s):
    """Iron lattice around the lift. What still stands is solid."""
    x0, x1 = HALL[1], SHAFT[0]
    for top, low in CAGE:
        s.box(x0, top, x1, low, 4, "metal", 0.0)
        for y in range(top, low):
            u = (y - top) % 12
            for q in (u * 0.5, 6 - u * 0.5):
                s.box(x0 + int(q) % 6, y, x0 + int(q) % 6 + 1, y + 1, 1, "metal", -0.35, 0)
        for y in (top, low - 4):
            s.box(x0 - 2, y, x1 + 2, y + 4, 6, "metal", 0.1)
    for y, way in ((128, 1), (-80, 1), (-240, -1), (-300, 1), (29, -1)):  # Torn rods.
        for i in range(3):
            s.pipe([(x0 + i * 2.4, y), (x0 + i * 2.4 + way * (4 - i * 4), y + (9 + i * 4) * way)], 0.6, "metal", 0.12, 4)


def pipes(s):
    """Water and gas for five floors. One valve is big enough to stand on."""
    for x, mat, r_ in ((372, "rust", 2.4), (379, "metal", 1.8)):
        s.pipe([(x, FLOOR[5] + 16), (x, 298)], r_, mat, -0.06, 3)
        for y in range(FLOOR[5] + 60, 290, 95):
            s.box(x - 4, y, x + 5, y + 4, 6, "metal", 0.0)
    s.pipe([(379, 60), (486, 60)], 3.0, "metal", 0.06, 3), s.pipe([(486, 60), (520, 60)], 3.0, "rust", 0.08, 3)
    s.pipe([(520, 60), (520, 22), (632, 22)], 3.0, "metal", -0.02, 2)
    for x in (400, 450, 476, 524):
        s.box(x, 55, x + 5, 66, 7, "metal", 0.04)


# --------------------------------------------------------------------------- the block

def block():
    s = Section(5)
    rooms()(s)
    img = s.finished()
    jungle(img)
    save(img, "stairs_block")
    return img


def rooms():
    def go(s):
        paper(s, 60, 0, LAUNDRY, "plaster", 41)
        paper(s, *(60, 1, 350), "flowers", 42)
        paper(s, *(60, 2, 350), "kitchen", 43)
        paper(s, *(60, 3, 350), "stripes", 44)
        paper(s, *(60, 4, 350), "bath", 45)
        paper(s, *(750, 0, 1046), "plaster", 46)
        paper(s, *(750, 1, 1046), "check", 47)
        paper(s, *(750, 2, 1046), "stars", 48)
        paper(s, *(750, 3, 1046), "leaves", 49)
        paper(s, *(750, 4, 1046), "flowers", 50)
        for x, y, w in ((60, FLOOR[3], 90), (890, FLOOR[4], 100)):  # Behind the holes in the floors.
            bricks(s, (x, y, x + w, y + SLAB), None, "rose", -0.24)
            s.evening((x, y, x + w, y + SLAB), 0.42)
        hall(s)
        shaft(s)
        # The stairwell is dark below and catches the evening from the skylight above.
        s.evening((202, FLOOR[5], SHAFT[0], 300), lambda x, y: np.where((x > HALL[0]) | (y > 124), 0.5 - 0.38 * np.clip((60 - y) / 640, 0, 1) ** 1.2, 0))
        for x, y, b, low, lean in ((236, 1, 2, 110, 60), (196, 2, 0, -80, -30), (84, 3, 4, -270, 40), (880, 0, 0, 300, 40), (830, 1, 8, 110, 50),
                                   (892, 2, 0, -80, -46), (794, 3, 1, -270, 50), (180, 4, 0, -460, -40)):
            window(s, x, FLOOR[y + 1] + SLAB + 36, broken=b)
            light_from(s, x, FLOOR[y + 1] + SLAB + 36, 84, 88, lean, low)
        for cx, k, mat in ((400, 1, "rose"), (400, 2, "teal"), (400, 3, "green"), (400, 4, "rust")):
            back_door(s, cx, FLOOR[k], mat, dog=k == 4)
        street_door(s, 286)
        small_things(s)
        s.keep = 0.16
        pipes(s)
        for f in FLIGHTS:
            steps(s, f)
        for y in HALVES:
            s.box(HALF, y, HALL[1], y + 3, 5.4, "china", 0.12)
            s.box(HALF, y + 3, HALL[1], y + SLAB, 3.6, "grey", 0.04)
            s.box(HALF, y + SLAB - 1, HALL[1], y + SLAB, 1, "grey", -0.4)
        for i, (k, a, b) in enumerate(SLABS):
            slab(s, k, a, b, 60 + i)
        rug(s)
        s.keep = None
        frames(s)
        for k in range(1, 5):  # The floors go on underneath them.
            slab(s, k, 738, 754, 70 + k)
        s.box(46, FLOOR[4] - 34, 60, FLOOR[4], 0.4, "metal", -0.2), s.box(46, 264, 60, 300, 0.4, "metal", -0.2)
        s.keep = 0.16
        for i, (x, w, top, low) in enumerate(WALLS):
            if x > 0:
                plaster_wall(s, x, w, top, low, 80 + i)
        cage(s)
        roof(s)
        opening(s)
        s.keep = None
        chute(s)
        cellar(s)
        s.moss_all()
    return go


def small_things(s):
    """What hangs on the walls, and what used to."""
    for x, y, w, h in ((96, 1, 30, 40), (142, 1, 44, 32), (194, 1, 24, 30), (770, 1, 40, 30), (800, 4, 34, 44), (978, 0, 40, 30), (310, 3, 24, 30)):
        s.picture_ghost(x, FLOOR[y + 1] + SLAB + 40, w, h)
    y = FLOOR[3] + SLAB  # The kitchen's calendar. Nobody has turned the page.
    s.box(306, y + 44, 330, y + 76, 3, "china", 0.06), s.box(306, y + 44, 330, y + 54, 3.6, "rust", 0.1)
    for i in range(20):
        s.box(309 + (i % 5) * 4, y + 57 + (i // 5) * 4, 311 + (i % 5) * 4, y + 59 + (i // 5) * 4, 3, "metal", -0.06)
    s.box(306, y + 86, 340, y + 88, 4, "wood", 0.06)
    for x, ln in ((310, 13), (317, 18), (325, 11), (333, 16)):  # Ladles.
        s.box(x, y + 88, x + 1, y + 88 + ln, 4, "metal", 0.16)
        s.paint((x - 3, y + 86 + ln, x + 5, y + 94 + ln), lambda px, py: np.hypot(px - x, py - y - 89 - ln) < 3, 5, "metal", 0.1)
    for k in (1, 2, 3):  # Meters in the hall, and the wires that hang out of them.
        y = FLOOR[k] - 176
        s.box(444, y, 466, y + 24, 3, "metal", 0.02), s.box(446, y + 2, 464, y + 22, 3.6, "wood", 0.02)
        s.box(449, y + 5, 461, y + 12, 2, "glass", 0.2)
        s.wire(455, y, 452, FLOOR[k + 1] + SLAB, 0, "metal", -0.1), s.wire(460, y + 24, 500 + k * 9, y + 14, 22, "metal", -0.05)
    for a, b, y, sag in ((362, 632, FLOOR[4] + 24, 26), (436, 632, FLOOR[2] + 30, 20), (440, 632, 140, 24)):
        s.wire(a, y, b, y + 8, sag, "metal", -0.16)
    y = -190  # The washing line runs over a wheel beside the open window.
    s.pipe([(1060, y), (1072, y)], 1.4, "metal", 0.1), s.pipe([(1072, y), (1072, y + 1)], 4.0, "rust", 0.1)
    s.wire(1072, y + 4, 1100, y + 9, 2, "china", 0.0), s.wire(1072, y - 4, 1100, y - 1, 2, "china", 0.0)


def cellar(s):
    """The ground is cut open too. The boiler down there has been warm for thirty years, and nobody asks why."""
    s.box(-20, 300, 1100, 370, 1, "road", -0.16, 0.6)
    bricks(s, (46, 314, 1060, 370), lambda x, y: noise_at(x, y, 60, 55) > 0.36, "road", -0.04)
    s.evening((-20, 306, 1100, 370), lambda x, y: 0.3 + 0.3 * np.clip((y - 306) / 60, 0, 1))
    for x0, x1 in ((236, 420), (604, 772), (850, 1000)):
        mid, half = (x0 + x1) / 2, (x1 - x0) / 2
        arch = lambda x, y, m=mid, h=half: y > 340 - 20 * np.sqrt(np.clip(1 - ((x - m) / h) ** 2, 0, 1))
        s.paint((x0 - 5, 314, x1 + 5, 370), lambda x, y: y > 335 - 21 * np.sqrt(np.clip(1 - ((x - mid) / (half + 5)) ** 2, 0, 1)), 3, "grey", -0.1)
        s.paint((x0, 318, x1, 370), arch, 0, "road", -0.3)
        s.evening((x0, 318, x1, 370), 0.3)
    s.keep = 0.1
    s.pipe([(688, 372), (688, 310)], 11, "rust", 0.02, 4), s.box(674, 332, 702, 337, 16, "metal", 0.05)
    s.box(652, 350, 724, 370, 6, "rust", 0.05), s.box(650, 348, 726, 352, 8, "metal", 0.05)
    s.box(676, 356, 700, 368, 2, "metal", -0.3)
    s.pipe([(604, 346), (660, 346)], 3, "metal", 0.0), s.pipe([(716, 344), (772, 344)], 3, "metal", 0.0)
    s.keep = 0.3
    r = random.Random(9)
    for x0, x1 in ((252, 404), (866, 984)):  # Jam nobody ate, on long cellar shelves.
        s.box(x0, 356, x1, 360, 5, "wood", 0.06)
        for x in range(x0 + 10, x1, 46):
            s.box(x, 360, x + 4, 370, 3, "wood", -0.06)
        x = x0 + 4
        while x < x1 - 10:
            w, h = r.choice([6, 7, 9]), r.choice([8, 10, 12])
            if r.random() < 0.7:
                s.box(x, 356 - h, x + w, 356, 4, r.choice(["rust", "ochre", "rose", "glass", "moss"]), 0.06)
                s.box(x, 355 - h, x + w, 358 - h, 5, "china", -0.04)
                s.box(x + 1, 359 - h, x + 2, 355, 4, "china", 0.0)
            x += w + r.choice([1, 2, 6])
    s.keep = None
    c, x, y = s.on(600, 300, 776, 370)
    s.warm[c] = np.maximum(s.warm[c], 0.5 * np.clip(1 - np.hypot((x - 688) / 86, (y - 362) / 52), 0, 1))
    s.lamplight((678, 358, 698, 367), 0.7)
    s.keep = 0.2
    for a, b, mat in ((60, 190, "china"), (190, 638, "china"), (738, 1046, "grey")):  # Floor tiles.
        s.box(a, 300, b, 304, 5, mat, 0.05)
        for x in range(a, b, 13):
            s.box(x, 300, x + 1, 304, 3, mat, -0.2)
            if (x // 13) % 2 and mat == "china":
                s.box(x + 1, 300, x + 13, 304, 5, "teal", 0.05)
        s.box(a, 304, b, 312, 3, "grey", -0.1)
    s.box(638, 300, 738, 312, 3, "metal", -0.1)
    s.box(46, 300, 60, 330, 4, "grey", 0.0), s.box(1046, 300, 1060, 330, 4, "grey", 0.0), s.box(0, 300, 46, 306, 4, "metal", 0.0)
    s.keep = None


def roof(s):
    y = FLOOR[5]
    s.box(46, y, 1060, y + SLAB, 3, "grey", -0.1)
    s.box(42, y - 4, 1064, y + 3, 5, "china", -0.12)
    a, b = 452, 584  # The skylight: iron and dusty glass, one pane gone.
    s.cut(a, y - 4, b, y + SLAB)
    s.panes.append((a, y - 2, b, y + SLAB, (238, 190, 150, 150)))
    for x in range(a, b + 1, 22):
        s.box(x - 1, y - 6, x + 2, y + SLAB, 5, "metal", 0.02)
    s.box(a - 3, y - 6, b + 4, y - 2, 6, "metal", 0.1), s.box(a - 3, y + SLAB - 3, b + 4, y + SLAB, 5, "metal", -0.06)
    r = random.Random(3)
    for x in (120, 238, 690, 1010):
        tall = r.randint(18, 34)
        s.pipe([(x, y - 4), (x, y - 4 - tall)], 0.9, "metal", -0.1, 3)
        for i in range(4):
            s.box(x - 11 + i * 2, y - tall + i * 5, x + 12 - i * 2, y - tall + 1 + i * 5, 3, "metal", -0.1)


def chute(s):
    """A tin laundry chute down the outside of the house, open towards you like everything else."""
    x0, x1 = CHUTE
    s.box(x0, -500, x1, 300, 0.4, "metal", -0.2)
    s.box(x0 - 6, -506, x1, -498, 5, "metal", 0.1)
    s.box(x0 - 5, -500, x0, 300, 5, "metal", 0.0)
    for y in range(-440, 300, 62):
        s.box(x0 - 7, y, x1, y + 3, 6 if y % 124 else 5, "metal", 0.02)
        s.box(x0, y, x1, y + 3, 1.4, "metal", -0.12)
    s.evening((x0, -500, x1, 300), 0.4)


def opening(s):
    """The window the washing line comes in through. Somebody left it open."""
    x, y = RIGHT[1], -120
    s.cut(x, y - 78, x + 14, y)
    s.box(x - 4, y - 84, x + 14, y - 78, 5, "china", -0.1)
    s.box(x - 26, y, x + 22, y + 5, 6, "china", 0.04)
    s.box(x - 24, y + 5, x + 20, y + 7, 3, "china", -0.3)
    s.box(x - 5, y - 78, x - 1, y, 4, "china", -0.14)


def moss_all(s):
    f = noise(W, H, 12, 9, 14, 4)
    edge = (s.a > 0) & ((np.roll(s.a, 1, 0) == 0) | (s.z - np.roll(s.z, 1, 0) > 1.7))
    up = np.zeros_like(s.z)
    for k in range(9):
        up = np.maximum(up, np.roll(edge, k, 0) * (1 - k / 9))
    s.grow((f + up * 0.32 > 0.78) & (noise(W, H, 130, 90, 15, 3) > 0.42))


Section.moss_all = moss_all

# --------------------------------------------------------------------------- what people left in the rooms

LADDER = [(48, 84, 112), (34, 70, 74), (20, 56, 38), (6, 42, 8)]  # Boards on the fallen bookcase: from, to, height.


def things():
    def table(s):  # Laid for dinner. The plates are loose, so they are drawn by the game.
        for x in (14, 121):
            leg(s, x, 12, 60, 6)
        s.box(4, 3, 136, 9, 4, "wood", 0.1)
        s.box(12, 9, 128, 15, 2, "wood", -0.16)
        cloth = (s.xs > 18) & (s.xs < 122) & (s.ys > 1) & (s.ys < 25 + np.abs((s.xs % 26) - 13) * 0.7)
        s.put(cloth, 5 + np.sin(s.xs * 0.5) * 0.7, "ochre", 0.04 - (s.ys - 3) * 0.006)
        s.s += cloth * (((s.xs // 7) % 2) * 0.05 + ((s.ys // 7) % 2) * 0.05)
        s.s += cloth * (np.abs(s.ys - 22 - np.abs((s.xs % 26) - 13) * 0.7) < 1.2) * 0.2
    thing("stairs_table", 140, 60, table, 2, 0.2)

    def shelf(s):  # One bracket has let go.
        tilt = s.xs * 0.03
        s.put((s.ys > 15 + tilt) & (s.ys < 20 + tilt), 4, "wood", 0.1)
        for x in (8, 50):
            s.put((s.xs > x) & (s.xs < x + 3) & (s.ys >= 20) & (s.ys < 31 - abs(x - 8) * 0.1), 3, "metal", 0.05)
        for x, w, h, mat in ((3, 9, 12, "china"), (13, 8, 10, "china"), (22, 7, 8, "ochre"), (49, 10, 13, "teal")):
            s.box(x, 16 - h, x + w, 17 + x * 0.03, 5, mat, 0.0)
            s.box(x - 1 + 1, 15 - h, x + w, 18 - h, 6, "wood", 0.05)
            s.box(x + 2, 21 - h, x + w - 2, 24 - h, 5, "rust", 0.0)
        for x, r in ((30, 6), (43, 5)):  # Pans under it.
            s.box(x, 20, x + 1, 24, 3, "metal", 0.1)
            s.put(np.hypot(s.xs - x, s.ys - 27) < r, 5 - np.hypot(s.xs - x, s.ys - 27) * 0.3, "rust" if r == 6 else "metal", 0.04)
    thing("stairs_shelf", 62, 34, shelf, 3, 0.1)

    def tv(s):  # It came through the ceiling with the floor under it.
        a = -0.17
        cx, cy = 34, 34
        u = (s.xs - cx) * math.cos(a) + (s.ys - cy) * math.sin(a)
        v = -(s.xs - cx) * math.sin(a) + (s.ys - cy) * math.cos(a)
        s.put((np.abs(u) < 30) & (np.abs(v) < 19), 5, "wood", 0.0)
        s.put((np.abs(u) < 30) & (np.abs(v + 18) < 1.6), 6, "wood", 0.14)
        s.put(np.abs(u + 7) ** 3 / 19 ** 3 + np.abs(v) ** 3 / 14 ** 3 < 1, 3 - np.hypot(u + 7, v) * 0.1, "glass", 0.06)
        crack = (np.abs(np.sin(np.arctan2(v - 3, u + 2) * 3.5)) < 0.12) & (np.hypot(u + 2, v - 3) < 12)
        s.put(crack & (np.abs(u + 7) < 17), 0, "glass", 0.4)
        for q in (-8, 2):
            s.put(np.hypot(u - 21, v - q) < 3, 7, "metal", 0.1)
        for k in range(5):
            s.put((np.abs(u - 21) < 4) & (np.abs(v - 9 - k * 1.8) < 0.5), 3, "metal", -0.2)
        s.put((np.abs(u + 20 - (v + 27) * 0.4) < 0.7) & (v > -30) & (v < -18), 5, "metal", 0.1)
    thing("stairs_tv", 68, 56, tv, 8, 0.24)

    def piano(s):
        s.box(4, 6, 108, 78, 3, "wood", -0.1)
        s.box(2, 4, 110, 9, 6, "wood", 0.08)
        s.box(10, 13, 102, 36, 1.4, "wood", -0.2)
        for x in (14, 60):
            s.box(x, 15, x + 38, 34, 2.4, "wood", -0.1)
        s.box(38, 12, 74, 33, 5, "china", -0.02)  # The music is still open.
        s.box(55, 12, 57, 33, 3, "china", -0.2)
        for y in range(16, 31, 4):
            s.box(41, y, 54, y + 1, 4, "metal", -0.1), s.box(59, y, 71, y + 1, 4, "metal", -0.1)
        s.box(0, 38, 112, 42, 4, "wood", -0.05)
        s.box(0, 42, 112, 49, 7, "wood", 0.04)
        s.box(0, 38, 6, 49, 8, "wood", 0.06), s.box(106, 38, 112, 49, 8, "wood", 0.06)
        for x in (4, 100):
            s.box(x, 49, x + 8, 80, 5, "wood", -0.06)
        s.box(14, 52, 98, 72, 2, "wood", -0.2)
        for x in (50, 60):
            s.box(x, 74, x + 6, 76, 6, "ochre", 0.1)
        for x in (22, 88):  # Candle holders.
            s.box(x, 28, x + 2, 36, 5, "ochre", 0.1), s.box(x - 3, 27, x + 5, 28, 6, "ochre", 0.1), s.box(x - 1, 20, x + 3, 27, 6, "china", 0.06)
    thing("stairs_piano", 112, 80, piano, 9, 0.22, 6)

    def tub(s):
        s.put((s.ys > 10) & (s.ys < 40) & (np.abs(s.xs - 59) < 54 - np.clip(s.ys - 20, 0, 30) ** 1.5 * 0.13), 4 - np.abs(s.xs - 59) * 0.012, "china", 0.0)
        s.box(1, 8, 117, 13, 6, "china", 0.1)
        for x in (18, 92):
            s.put((np.abs(s.xs - x - 4) < 5) & (s.ys >= 36) & (s.ys < 46 - np.abs(s.xs - x - 4) * 0.6), 5, "ochre", -0.02)
        s.box(101, 0, 103, 10, 5, "metal", 0.12), s.box(94, 0, 103, 2, 5, "metal", 0.12), s.box(94, 0, 96, 5, 5, "metal", 0.1)
        s.put((np.abs(s.xs - 92) < 4) & (s.ys > 12) & (s.ys < 33), 3, "rust", -0.02)  # It dripped for years.
        s.box(20, 5, 34, 9, 6, "teal", 0.05)
    thing("stairs_tub", 118, 46, tub, 21, 0.22, 10)

    def basin(s):
        s.box(8, 2, 40, 42, 4, "wood", 0.0)
        s.box(11, 5, 37, 39, 2, "glass", 0.12)
        s.put((np.abs(s.xs - s.ys * 0.6 - 8) < 3) & (s.xs > 10) & (s.xs < 37) & (s.ys > 4) & (s.ys < 39), 2, "glass", 0.3)
        s.crack = None
        s.put((s.ys > 57) & (s.ys < 72) & (np.abs(s.xs - 24) < 22 - (s.ys - 57) * 0.9), 5, "china", 0.0)
        s.box(1, 56, 47, 60, 6, "china", 0.1)
        s.box(19, 71, 29, 104, 4, "china", -0.1)
        s.box(22, 50, 26, 56, 5, "metal", 0.1)
        s.box(34, 48, 40, 56, 5, "glass", 0.24), s.box(36, 42, 37, 50, 6, "teal", 0.1), s.box(38, 43, 39, 50, 6, "ochre", 0.1)  # Two toothbrushes.
    thing("stairs_basin", 48, 104, basin, 22, 0.14, 8)

    def toilet(s):
        s.box(1, 4, 18, 32, 4, "china", 0.0), s.box(0, 2, 19, 7, 6, "china", 0.08)
        s.put((s.xs > 8) & (s.xs < 40) & (s.ys > 34) & (s.ys < 50) & (s.xs < 41 - (s.ys - 34) * 0.7), 5, "china", 0.0)
        s.box(8, 30, 41, 35, 6, "wood", 0.08)
        s.box(12, 48, 28, 62, 4, "china", -0.1)
        s.box(2, 32, 12, 40, 3, "china", -0.12)
    thing("stairs_toilet", 42, 62, toilet, 23, 0.2, 5)

    def bed(s):  # A child's bed. The blanket is folded back, ready for tonight.
        for x, tall in ((2, 4), (128, 18)):
            s.box(x, tall, x + 4, 70, 5, "metal", 0.08)
            s.put(np.hypot(s.xs - x - 2, s.ys - tall - 1) < 3.4, 6, "ochre", 0.1)
        s.box(4, 12, 6, 44, 3, "metal", 0.0)
        for y in (16, 28):
            s.box(3, y, 10, y + 2, 4, "metal", 0.05)
        s.box(6, 46, 130, 53, 4, "metal", -0.04)
        s.put((s.xs > 7) & (s.xs < 128) & (s.ys > 29 + np.sin(s.xs * 0.09)) & (s.ys < 47), 5, "china", -0.06)
        blanket = (s.xs > 48) & (s.xs < 128) & (s.ys > 27 + np.sin(s.xs * 0.13) * 1.4) & (s.ys < 56 + np.sin(s.xs * 0.4) * 2)
        s.put(blanket, 6 + np.sin(s.xs * 0.25 + s.ys * 0.1), "teal", 0.05)
        s.s += blanket * ((((s.xs - 48) // 10 + (s.ys - 26) // 10) % 2) * 0.12 - 0.02)
        s.put((s.xs > 46) & (s.xs < 58) & (s.ys > 26) & (s.ys < 46), 7, "china", 0.05)
        s.put(np.hypot((s.xs - 25) / 17, (s.ys - 26) / 6.5) < 1, 8 - np.hypot((s.xs - 25) / 17, (s.ys - 26) / 6.5) * 3, "china", 0.08)
    thing("stairs_bed", 136, 70, bed, 24, 0.3)

    def dollhouse(s):  # The same house, small. Its front has come off too.
        s.put((s.ys < 22) & (np.abs(s.xs - 33) < 6 + s.ys * 1.3), 5, "rust", 0.0)
        s.put((s.ys < 22) & (np.abs(s.xs - 33) < 6 + s.ys * 1.3) & (s.ys % 5 < 1), 3, "rust", -0.2)
        s.box(4, 21, 62, 84, 4, "china", -0.02)
        rooms_ = [(7, 25, 26, 42, "rose"), (40, 25, 59, 42, "glass"), (7, 45, 26, 62, "ochre"), (40, 45, 59, 62, "green"), (7, 65, 26, 81, "teal"), (40, 65, 59, 81, "rose")]
        for x0, y0, x1, y1, mat in rooms_:
            s.box(x0, y0, x1, y1, 0.5, mat, 0.04)
        s.box(28, 25, 38, 81, 0.3, "wood", -0.2)
        for i in range(12):
            s.box(28 + (i % 6) * 1.6, 78 - i * 4, 31 + (i % 6) * 1.6, 79 - i * 4, 3, "wood", 0.14)
        for x, y, w, h, mat in ((9, 38, 9, 4, "wood"), (45, 38, 10, 4, "teal"), (10, 57, 12, 5, "teal"), (43, 55, 3, 7, "china"), (49, 58, 8, 4, "wood"), (9, 75, 6, 6, "wood"), (46, 77, 9, 4, "ochre")):
            s.box(x, y, x + w, y + h, 3, mat, 0.08)
        s.box(40, 25, 59, 42, 0.5, "ochre", 0.3)  # One room is bright.
        s.box(52, 34, 57, 42, 3, "rust", -0.05)
        s.box(1, 83, 65, 86, 6, "wood", 0.05)
    thing("stairs_dollhouse", 66, 86, dollhouse, 25, 0.06)

    def chest(s):
        s.box(2, 8, 54, 32, 4, "rust", 0.02)
        s.box(0, 5, 56, 10, 6, "rust", 0.12)
        for x in (10, 42):
            s.box(x, 5, x + 4, 32, 5, "ochre", 0.0)
        s.box(24, 14, 32, 20, 6, "ochre", 0.1)
        s.put(np.hypot(s.xs - 20, s.ys - 3) < 4, 6, "ochre", 0.05)  # A bear's ear.
        s.box(34, 1, 46, 6, 5, "china", 0.0)
    thing("stairs_chest", 56, 32, chest, 26, 0.12)

    def bookcase(s):  # It fell against the wall and stayed there. Its shelves are a ladder now.
        a = 0.36
        ca, sa = math.cos(a), math.sin(a)
        u = (s.xs - 52) * ca - (s.ys - 76) * sa  # Across the shelves, and down along the sides.
        v = (s.xs - 52) * sa + (s.ys - 76) * ca
        u, v = (s.xs - 52) * ca + (s.ys - 76) * -sa, (s.xs - 52) * sa + (s.ys - 76) * ca
        body = (np.abs(u) < 21) & (np.abs(v) < 76)
        s.put(body, 0.5, "wood", -0.26)
        r = random.Random(6)
        for k in range(4):
            y0 = -74 + k * 37
            q = -17
            while q < 14:
                w, h = r.uniform(4, 7), r.uniform(17, 29)
                if r.random() < 0.66:
                    s.put((u >= q) & (u < q + w) & (v > y0 + 36 - h) & (v < y0 + 36), 2.4, r.choice(["rose", "teal", "ochre", "green"]), r.uniform(-0.08, 0.08))
                    s.put((u >= q + 1) & (u < q + w - 1) & (np.abs(v - y0 - 40 + h) < 1.4), 3.4, "ochre", 0.06)
                q += w
        s.put(body & (np.abs(u) > 18), 5, "wood", 0.02)
        for k in range(5):
            s.put((np.abs(u) < 21) & (np.abs(v - (-74 + k * 37)) < 2.2), 5.5, "wood", 0.1)
        for x0, x1, y in LADDER:
            s.box(x0, y, x1, y + 5, 7, "wood", 0.16)
        for x, y, w, h, mat in ((2, 145, 16, 5, "rose"), (6, 140, 14, 5, "teal"), (26, 144, 13, 6, "ochre"), (84, 143, 15, 7, "green")):
            s.box(x, y, x + w, y + h, 5, mat, 0.05), s.box(x + 1, y + 1, x + w - 2, y + 2, 5, "china", 0.0)
    thing("stairs_bookcase", 100, 150, bookcase, 27, 0.24)

    def bike(s):
        for cx in (22, 80):
            q = np.hypot(s.xs - cx, s.ys - 41)
            s.put(np.abs(q - 19) < 1.5, 4, "metal", -0.06)
            s.put(np.abs(q - 17) < 0.7, 3, "metal", 0.12)
            ang = np.arctan2(s.ys - 41, s.xs - cx)
            s.put((q < 17) & (np.abs(np.sin(ang * 5)) < 0.05 + 0.6 / np.maximum(q, 1)), 2, "metal", 0.0)
        for (ax, ay), (bx, by) in (((22, 41), (38, 18)), ((38, 18), (70, 17)), ((70, 17), (80, 41)), ((38, 18), (50, 42)), ((50, 42), (70, 20)), ((22, 41), (50, 42)), ((36, 10), (39, 20)), ((70, 17), (66, 5))):
            dx, dy = bx - ax, by - ay
            t = np.clip(((s.xs - ax) * dx + (s.ys - ay) * dy) / (dx * dx + dy * dy), 0, 1)
            s.put(np.hypot(s.xs - ax - t * dx, s.ys - ay - t * dy) < 1.4, 5, "teal", 0.05)
        s.box(29, 8, 43, 11, 6, "wood", 0.05), s.box(60, 3, 70, 5, 6, "metal", 0.1)
        s.box(74, 6, 94, 20, 5, "ochre", -0.06)  # A basket.
        for x in range(76, 94, 3):
            s.box(x, 7, x + 1, 19, 3, "ochre", -0.24)
    thing("stairs_bike", 104, 62, bike, 28, 0.2)

    def bench(s):
        for x in (8, 104):
            leg(s, x, 24, 62, 8)
        s.box(0, 20, 120, 27, 6, "wood", 0.08)
        s.box(14, 44, 106, 48, 3, "wood", -0.05)
        s.box(20, 30, 58, 44, 4, "metal", -0.06), s.box(24, 26, 54, 31, 5, "metal", 0.05)
        s.box(64, 36, 78, 44, 4, "rust", 0.04), s.box(82, 32, 92, 44, 4, "teal", 0.0)
        s.box(80, 8, 94, 20, 5, "metal", 0.0), s.box(76, 12, 98, 15, 6, "metal", 0.1)  # A vice.
        s.box(16, 14, 40, 20, 4, "rust", 0.0), s.box(26, 9, 30, 14, 4, "rust", 0.08)
        s.box(50, 16, 60, 20, 5, "ochre", 0.06)
    thing("stairs_bench", 120, 62, bench, 29, 0.18)

    def machine(s):
        s.box(1, 2, 53, 62, 4, "china", -0.04)
        s.box(0, 0, 54, 5, 6, "china", 0.08)
        s.box(4, 7, 50, 15, 3, "metal", 0.02)
        for x in (10, 18, 44):
            s.put(np.hypot(s.xs - x, s.ys - 11) < 2.6, 6, "china", 0.1)
        q = np.hypot(s.xs - 27, s.ys - 37)
        s.put(q < 17, 6, "metal", 0.08), s.put(q < 13, 1, "glass", -0.06)
        s.put((q < 13) & (s.ys > 38 + np.sin(s.xs * 0.6) * 2), 2, "rose", 0.02)
        s.put((q < 11) & (np.abs(s.xs + s.ys - 56) < 2), 2, "glass", 0.3)
    thing("stairs_machine", 54, 62, machine, 30, 0.18, 8)

    def linen(s):  # Soft enough to fall into from the fourth floor.
        for cx, cy, rx, ry, mat in ((20, 24, 22, 13, "china"), (66, 25, 24, 12, "china"), (44, 19, 26, 15, "teal"), (30, 26, 16, 9, "ochre"), (58, 24, 14, 9, "rose")):
            q = np.hypot((s.xs - cx) / rx, (s.ys - cy) / ry)
            s.put((q < 1 + np.sin(s.xs * 0.5 + cy) * 0.05) & (s.ys < 30), 6 - q * 3 + np.sin(s.xs * 0.4 + s.ys * 0.3) * 0.5, mat, -0.02)
    thing("stairs_linen", 92, 30, linen, 31)

    def pram(s):
        s.put((np.hypot((s.xs - 32) / 26, (s.ys - 20) / 20) < 1) & (s.ys > 20), 4, "teal", 0.02)
        s.put((np.hypot((s.xs - 18) / 17, (s.ys - 21) / 20) < 1) & (s.ys <= 22), 5 - np.abs(np.sin(np.arctan2(s.ys - 21, s.xs - 18) * 4)) * 1.4, "teal", -0.06)
        s.box(4, 20, 58, 23, 6, "china", -0.02)
        for (ax, ay), (bx, by) in (((56, 22), (66, 8)), ((18, 40), (46, 52)), ((46, 40), (18, 52))):
            dx, dy = bx - ax, by - ay
            t = np.clip(((s.xs - ax) * dx + (s.ys - ay) * dy) / (dx * dx + dy * dy), 0, 1)
            s.put(np.hypot(s.xs - ax - t * dx, s.ys - ay - t * dy) < 1.1, 4, "metal", 0.08)
        for cx in (16, 48):
            q = np.hypot(s.xs - cx, s.ys - 52)
            s.put(np.abs(q - 8) < 1.5, 5, "metal", 0.0), s.put(q < 2, 6, "metal", 0.1)
            s.put((q < 7) & ((np.abs(s.xs - cx) < 0.6) | (np.abs(s.ys - 52) < 0.6)), 3, "metal", 0.04)
    thing("stairs_pram", 68, 62, pram, 32, 0.2)

    def pots(s):
        for x, w, h in ((2, 22, 18), (27, 16, 13), (48, 28, 22)):
            s.put((s.ys > 34 - h) & (np.abs(s.xs - x - w / 2) < w / 2 - (s.ys - 34 + h) * 0.16), 4 - np.abs(s.xs - x - w / 2) * 0.12, "rust", 0.06)
            s.box(x - 1, 34 - h, x + w + 1, 38 - h, 6, "rust", 0.14)
            s.box(x + 2, 33 - h, x + w - 2, 34 - h, 3, "wood", -0.2)
        r = random.Random(4)
        for x, y in ((12, 16), (35, 21), (60, 12)):
            for _ in range(11):
                a, ln = r.uniform(-2.7, -0.4), r.randint(6, 13)
                for i in range(ln):
                    q = a + (i / ln) * 0.9 * (1 if math.cos(a) > 0 else -1)
                    px, py = x + math.cos(a) * i, y + math.sin(q) * i
                    s.box(px, py, px + 2, py + 1.5, 6, "moss", 0.05 + i * 0.012)
    thing("stairs_pots", 78, 34, pots, 34)

    def milk(s):  # Two bottles, a newspaper, and nobody at home until Thursday.
        for x in (2, 9):
            s.box(x, 3, x + 5, 16, 5, "china", 0.08), s.box(x + 1, 0, x + 4, 4, 5, "china", 0.02), s.box(x, 9, x + 5, 16, 4, "glass", 0.14)
        s.box(16, 11, 32, 16, 5, "china", -0.05), s.box(17, 12, 27, 13, 5, "metal", -0.1), s.box(17, 14, 29, 15, 5, "metal", -0.02)
    thing("stairs_milk", 32, 16, milk, 35)

    def bowl(s):  # Still full of rain.
        s.put((s.ys > 1) & (np.abs(s.xs - 11) < 11 - np.abs(s.ys - 9) * 0.4) & (s.ys < 9), 5, "ochre", 0.04)
        s.box(2, 0, 20, 2, 6, "ochre", 0.14), s.box(4, 1, 18, 2, 4, "glass", 0.2)
        s.box(8, 4, 14, 6, 6, "china", 0.0)
    thing("stairs_bowl", 22, 9, bowl, 36)

    def hatch(s):  # A tin flap in the bathroom wall, propped up for good. Somebody's sheet never went down.
        s.box(0, 0, 20, 5, 6, "metal", 0.1), s.box(16, 0, 20, 12, 6, "metal", 0.06)
        flap = np.abs(s.ys - 8 + (s.xs - 18) * 0.32) < 2.2
        s.put(flap & (s.xs > 17) & (s.xs < 46), 7, "metal", 0.16)
        s.put((np.abs(s.xs - 38 - (s.ys - 4) * -0.62) < 0.9) & (s.ys > 2) & (s.ys < 34), 5, "metal", 0.06)
        sheet = (s.xs > 2) & (s.xs < 25 + np.sin(s.ys * 0.5) * 1.5 + np.clip(s.ys - 34, 0, 9) * 1.2) & (s.ys > 31 + np.abs(s.xs - 14) * 0.24)
        s.put(sheet, 5 + np.sin(s.xs * 0.7 + s.ys * 0.2), "china", 0.06)
    thing("stairs_hatch", 48, 44, hatch, 37)

    def cabin(s):
        s.box(3, 5, 89, 116, 3, "wood", -0.08)
        s.box(0, 4, 92, 11, 7, "metal", 0.06)
        s.box(1, 110, 91, 118, 6, "metal", 0.0)
        s.box(2, 11, 8, 110, 5, "metal", -0.02), s.box(84, 11, 90, 110, 5, "metal", -0.02)
        s.box(12, 16, 80, 106, 0.4, "wood", -0.3)  # The inside, with a mirror.
        s.box(24, 26, 68, 66, 2, "glass", 0.04), s.box(22, 24, 70, 27, 3.4, "ochre", 0.02), s.box(22, 65, 70, 68, 3.4, "ochre", -0.02)
        s.put((np.abs(s.xs - s.ys * 0.5 - 24) < 3) & (s.xs > 24) & (s.xs < 68) & (s.ys > 27) & (s.ys < 65), 2, "glass", 0.24)
        s.box(12, 78, 80, 81, 2, "ochre", -0.1)
        for y in range(16, 106):  # Its gate, half closed.
            for q in (0, 9, 18, 27, 36):
                u = (y - 16) % 18
                x = 12 + q + (u if u < 9 else 18 - u) * 0.9
                s.box(x, y, x + 1, y + 1, 5, "metal", 0.16, 0)
        s.box(50, 16, 53, 106, 6, "metal", 0.1)
        s.box(40, 0, 52, 5, 7, "metal", 0.1)
    thing("stairs_cabin", 92, 118, cabin, 38, 0.0, 26)
    s = np.array(Image.open(os.path.join(OUT, "stairs_cabin.png")))  # Moss, but only on its roof.
    f = noise(92, 118, 9, 9, 8, 3)
    for y in range(12):
        for x in range(92):
            if s[y, x, 3] and f[y, x] > 0.42 + y * 0.03:
                s[y, x, :3] = rgb(["#90a468", "#688453", "#486641"][min(2, y // 4)])
    save(Image.fromarray(s), "stairs_cabin")

    def rose_shade(s):
        s.box(13, 0, 17, 4, 4, "metal", 0)
        s.put((s.ys >= 3) & (s.ys < 19) & (np.abs(s.xs - 15) < 5 + (s.ys - 3) * 0.6), 5 - np.abs(s.xs - 15) * 0.2, "rose", 0.05)
        s.put((s.ys >= 17) & (s.ys < 21) & (np.abs(s.xs - 15) < 14) & (s.xs % 3 < 2), 4, "ochre", 0.05)
    thing("stairs_shade_rose", 30, 22, rose_shade, 17)

    def tin_shade(s):
        s.box(13, 0, 17, 5, 4, "metal", 0)
        s.put((s.ys >= 4) & (s.ys < 13) & (np.abs(s.xs - 15) < 4 + (s.ys - 4) * 1.2), 5 - np.abs(s.xs - 15) * 0.18, "teal", 0.05)
        s.put(np.hypot(s.xs - 15, s.ys - 14) < 3, 5, "china", 0.02)
    thing("stairs_shade_tin", 30, 18, tin_shade, 18)

    def bulb(s):
        s.box(3, 0, 7, 6, 5, "metal", -0.04)
        s.put(np.hypot(s.xs - 5, s.ys - 9) < 4, 5 - np.hypot(s.xs - 4, s.ys - 8), "china", 0.06)
    thing("stairs_shade_bulb", 10, 14, bulb, 19)

    img = Image.new("RGBA", (56, 9))
    d = ImageDraw.Draw(img)
    for i, (body, wing) in enumerate((("#c4ced0", "#91a1aa"), ("#d5b875", "#927038"), ("#b2cbc4", "#5b8890"), ("#d2bfab", "#957f7c"))):  # Folded birds.
        x = i * 14
        d.polygon([(x + 1, 5), (x + 7, 7), (x + 13, 3), (x + 8, 4)], fill=rgb(body) + (255,))
        d.polygon([(x + 5, 5), (x + 7, 0), (x + 9, 4)], fill=rgb(wing) + (255,))
        d.point([(x + 13, 3)], fill=rgb("#d5b875") + (255,))
    save(img, "stairs_mobile")

    def crockery(s):
        def cell(i):
            return i * 26 + 13
        x = cell(0)
        s.put((np.abs(s.xs - x) < 11 - (s.ys - 14) * 1.6) & (s.ys > 14), 6, "china", 0.08), s.box(x - 11, 14, x + 11, 15, 7, "china", 0.16)
        s.put((np.hypot((s.xs - x) / 6, (s.ys - 14) / 3) < 1) & (s.ys < 14), 5, "moss", 0.05)
        x = cell(1)
        s.box(x - 4, 9, x + 3, 18, 6, "teal", 0.1), s.box(x - 4, 9, x + 3, 10, 7, "china", 0.1), s.box(x + 3, 11, x + 6, 12, 6, "teal", 0.06), s.box(x + 5, 11, x + 6, 15, 6, "teal", 0.0), s.box(x + 3, 14, x + 6, 15, 6, "teal", 0.06)
        x = cell(2)
        s.put((s.ys > 5) & (np.abs(s.xs - x) < 11 - np.clip(s.ys - 15, 0, 9)), 6 - np.abs(s.xs - x) * 0.2, "metal", 0.04), s.box(x - 12, 5, x + 12, 7, 7, "metal", 0.12)
        s.box(x - 2, 2, x + 2, 5, 6, "wood", 0.05), s.box(x - 13, 8, x - 10, 10, 5, "wood", 0), s.box(x + 10, 8, x + 13, 10, 5, "wood", 0)
        x = cell(3)
        s.put((s.ys > 5) & (s.ys < 18) & (np.abs(s.xs - x) < 3.4), 4, "glass", 0.34), s.box(x - 3, 12, x + 3, 17, 4, "rose", -0.02)
        x = cell(4)
        s.put((s.ys > 11) & (np.hypot((s.xs - x) / 9, (s.ys - 18) / 7) < 1), 6, "ochre", -0.04)
        for q in (-4, 0, 4):
            s.box(x + q, 12, x + q + 1, 15, 4, "ochre", -0.24)
    thing("stairs_crockery", 130, 18, crockery, 39)


GREENS = ["#1c2a24", "#26382f", "#33483a", "#43603f", "#567348", "#6f8b52", "#94a85e"]


def big_leaf(d, x, y, size, turn, tone):
    """A split leaf on a stalk. tone 0 is deep in the shade, 3 is in the light."""
    c, s = math.cos(turn), math.sin(turn)

    def at(px, py):
        return x + (px * c - py * s) * size, y + (px * s + py * c) * size * 0.8
    edge = [(0, 0), (0.18, -0.36), (0.5, -0.5), (0.62, -0.3), (0.78, -0.42), (0.86, -0.18), (1.12, -0.16), (1.2, 0.02),
            (1.02, 0.12), (0.92, 0.3), (0.72, 0.2), (0.66, 0.46), (0.42, 0.28), (0.3, 0.46), (0.12, 0.3)]
    d.polygon([at(*p) for p in edge], fill=rgb(GREENS[tone]) + (255,))
    d.polygon([at(*p) for p in edge[:8]] + [at(0.6, 0)], fill=rgb(GREENS[tone + 1]) + (255,))
    d.line([at(0, 0), at(1.1, 0)], fill=rgb(GREENS[tone + 2]) + (255,))
    for q in (0.3, 0.55, 0.8):
        d.line([at(q, 0), at(q + 0.12, -0.3)], fill=rgb(GREENS[tone + 2]) + (255,))


def vine(d, x, y, long, turn, r, wall=None):
    """Climbs, hesitates, and puts out a leaf wherever it stops."""
    a = turn
    for i in range(long):
        a += r.uniform(-0.3, 0.3) + (turn - a) * 0.08
        x, y = x + math.cos(a), y + math.sin(a)
        if wall and not (wall[0] < x < wall[2] and wall[1] < y < wall[3]):
            return
        d.point([(x, y), (x + 1, y)], fill=rgb(GREENS[1]) + (255,))
        if r.random() < 0.26:
            q, w = r.choice([-4, 1]), r.randint(2, 4)
            d.ellipse([x + q, y - 1, x + q + w, y + 1 + w // 3], fill=rgb(r.choice(GREENS[2:6])) + (255,))


def jungle(img):
    """The flat somebody asked to have watered. The plants looked after themselves."""
    grown = Image.new("RGBA", img.size)
    d = ImageDraw.Draw(grown)
    r = random.Random(21)

    def p(x, y):
        return x - OX, y - OY
    low = (*p(752, FLOOR[4] + 16), *p(1044, FLOOR[3] - 1))
    high = (*p(752, FLOOR[5] + 16), *p(1044, FLOOR[4] - 1))
    for _ in range(26):
        vine(d, *p(r.randint(756, 1040), FLOOR[3] - 4), r.randint(50, 170), -math.pi / 2 + r.uniform(-0.3, 0.3), r, low)
    for _ in range(20):
        vine(d, *p(r.randint(870, 1040), FLOOR[4] - 4), r.randint(40, 150), -math.pi / 2 + r.uniform(-0.4, 0.4), r, high)
    for _ in range(20):
        vine(d, *p(r.randint(756, 1040), FLOOR[4] + 18), r.randint(14, 60), math.pi / 2, r, low)
    for x, y, n, wide in ((1012, FLOOR[4] + 26, 16, 34), (780, FLOOR[4] + 22, 9, 26), (1020, FLOOR[3] - 24, 10, 22), (1020, FLOOR[5] + 40, 12, 28), (900, FLOOR[4] - 12, 7, 26), (1000, FLOOR[4] - 14, 9, 30)):
        for i in range(n):
            big_leaf(d, *p(x + r.uniform(-wide, wide), y + r.uniform(-14, 14)), r.uniform(13, 24), r.uniform(0, math.tau), min(3, i * 4 // n))
    a = np.array(grown).astype(float)
    a[..., :3] = a[..., :3] * 0.72 + np.array((12, 15, 34)) * 0.28
    img.alpha_composite(Image.fromarray(a.astype(np.uint8)))


def plant():
    """It was a pot plant, once. Then it needed more room, and went upstairs."""
    w, h = 320, 400
    r = random.Random(5)
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)

    def way(pts, n):
        for i in range(n):
            u = i / (n - 1) * (len(pts) - 1)
            k = min(int(u), len(pts) - 2)
            f = u - k
            a, b, c, e = pts[max(0, k - 1)], pts[k], pts[k + 1], pts[min(len(pts) - 1, k + 2)]
            yield tuple(0.5 * (2 * b[q] + (c[q] - a[q]) * f + (2 * a[q] - 5 * b[q] + 4 * c[q] - e[q]) * f * f + (3 * b[q] - a[q] - 3 * c[q] + e[q]) * f ** 3) for q in (0, 1)), i / (n - 1)

    def stem(pts, wide, thin):
        spots = list(way(pts, 420))
        for off, tone, part in ((0, 0, 1.0), (0.5, 1, 0.78), (1.4, 2, 0.5), (2.4, 4, 0.2)):  # Light down its right side.
            for (x, y), u in spots:
                q = (wide + (thin - wide) * u) * part
                d.ellipse([x - q + off * wide * 0.16, y - q, x + q + off * wide * 0.16, y + q], fill=rgb(GREENS[tone]) + (255,))
        for (x, y), u in spots[::23]:  # Scars where old leaves fell off.
            q = wide + (thin - wide) * u
            d.arc([x - q, y - q * 0.5, x + q, y + q * 0.5], 10, 170, fill=rgb(GREENS[0]) + (255,))
    trunk = [(150, 376), (170, 322), (212, 262), (198, 196), (222, 130), (206, 60), (214, -6)]
    left = [(140, 376), (108, 332), (120, 280), (168, 236), (204, 208)]
    right = [(158, 376), (240, 338), (264, 290), (244, 246), (206, 218)]
    side = [[(200, 184), (160, 152), (116, 158)], [(216, 124), (256, 96), (292, 108)]]
    back = [(x + r.uniform(-34, 34), y + r.uniform(-14, 14)) for pts in (trunk, left, right) for (x, y), u in list(way(pts, 13))[1:]]
    for x, y in back:
        big_leaf(d, x, y, r.uniform(20, 34), r.uniform(0, math.tau), r.randint(0, 1))
    for pts in (left, right):
        stem(pts, 5, 3)
    for pts in side:
        stem(pts, 4, 2)
    stem(trunk, 9, 6)
    for pts, n in ((trunk, 15), (left, 9), (right, 9), (side[0], 6), (side[1], 6)):
        for (x, y), u in list(way(pts, n))[1:]:
            big_leaf(d, x, y, r.uniform(15, 27), r.choice([r.uniform(-0.6, 0.7), math.pi + r.uniform(-0.7, 0.6)]), r.randint(0, 2))
    for x in range(120, 300, 14):  # And the ceiling is all leaves.
        big_leaf(d, x, r.uniform(2, 30), r.uniform(18, 30), r.uniform(0.2, 2.9), r.randint(0, 3))
    pot = Sheet(w, h, 40)  # The pot burst years ago.
    pot.put((pot.ys > 366) & (np.abs(pot.xs - 148) < 34 - (pot.ys - 366) * 0.24), 5 - np.abs(pot.xs - 148) * 0.05, "rust", 0.05)
    pot.put((pot.ys > 362) & (pot.ys < 370) & (np.abs(pot.xs - 148) < 37), 6, "rust", 0.14)
    pot.a = np.where(np.abs(pot.xs - 154 - np.sin(pot.ys * 0.6) * 3) < np.clip((pot.ys - 372) * 0.3, 0, 6), 0, pot.a)
    top = pot.image()
    img.alpha_composite(top)
    save(img, "stairs_plant")
    img = Image.new("RGBA", (190, 74))
    d = ImageDraw.Draw(img)
    for tone in (0, 1, 2, 3):  # It fills the hole in the roof completely.
        for x in range(24 + tone * 5, 168 - tone * 5, 10):
            big_leaf(d, x, 40 - tone * 6 - 14 * math.sin((x - 20) / 150 * math.pi) + r.uniform(-8, 8), r.uniform(17, 28), r.uniform(0, math.tau), tone)
    save(img, "stairs_crown")

    w, h = 66, 34  # One leaf, seen from a little above its edge.
    s = 4
    big = Image.new("L", (w * s, h * s))
    q = ImageDraw.Draw(big)
    q.polygon([(x * s, y * s) for x, y in ((8, 17), (18, 14), (34, 14), (50, 15), (63, 21), (58, 24), (54, 21), (52, 28), (46, 31), (45, 23), (40, 32), (33, 33), (34, 23), (27, 31), (20, 29), (22, 21), (14, 24))], fill=255)
    mask = np.array(big.resize((w, h), Image.BOX)) > 120
    ys, xs = np.mgrid[0:h, 0:w]
    vein = (np.abs(ys - 18 - (xs - 10) * 0.05) < 0.8) | (np.abs(((xs - ys * 0.9) % 11) - 2) < 0.7)
    v = 0.62 - (ys - 14) * 0.028 + vein * 0.16 + (noise(w, h, 9, 7, 6, 3) - 0.5) * 0.3
    from make_art import ramp
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = ramp(np.clip(v, 0, 1), ["#2c4030", "#43603f", "#5f7f48", "#86a058", "#b3bf76", "#d3d88e"], 0.7)
    out[..., 3] = mask * 255
    rim = mask & ~np.roll(mask, 1, 0)
    out[rim, :3] = rgb("#e4e7a4")
    img = Image.fromarray(out)
    d = ImageDraw.Draw(img)
    d.line([(0, 22), (5, 18), (12, 17)], fill=rgb("#5f7f48") + (255,), width=2)
    save(img, "stairs_leaf")


# --------------------------------------------------------------------------- what is left of the front

def front():
    """The front wall came down thirty years ago. Its edges are still there, like the frame of a picture."""
    s = Section(9)
    s.a[:] = 0
    r = random.Random(12)
    rough = noise(W, H, 34, 30, 90, 4)

    def edge(box, depth):
        def where(x, y):
            by, bx = np.floor(y / 7), np.floor((x + (np.floor(y / 7) % 2) * 7) / 14)
            n = rough[np.clip((by * 7 + 3 - OY).astype(int), 0, H - 1), np.clip((bx * 14 + 7 - OX).astype(int), 0, W - 1)]
            return depth(x, y) < (n - 0.3) * 2.2
        bricks(s, box, where, "rose", 0.0)
        s.paint(box, lambda x, y: where(x, y) & (depth(x, y) < (noise_at(x, y, 30, 91) - 0.42) * 2.0), 2, "rose", 0.06, 0.4)
    top, low = FLOOR[5], 300
    # Two upper corners, the top edge, and a strip down each side that never covers a way through.
    edge((46, top + 2, 200, top + 90), lambda x, y: (x - 46) / 110 + (y - top) / 74)
    edge((900, top + 2, 1060, top + 90), lambda x, y: (1060 - x) / 120 + (y - top) / 80)
    edge((200, top + 2, 900, top + 34), lambda x, y: (y - top) / 26 + 0.1)
    edge((1034, top + 90, 1060, -210), lambda x, y: (1060 - x) / 26)
    edge((1034, -70, 1060, 300), lambda x, y: (1060 - x) / 26)
    edge((46, top + 90, 72, 300), lambda x, y: (x - 46) / 26)
    s.a[(s.ys + OY > -500) & (s.xs + OX < 47)] = 0
    s.box(42, top - 4, 1064, top + 3, 5, "china", -0.1)
    s.cut(449, top - 8, 588, top + 40)
    moss_all(s)
    img = s.image(0.44, 0.15)
    d = ImageDraw.Draw(img)
    ivy = ["#2f4234", "#36483d", "#4a5c44", "#5f6d48", "#77784a", "#8b8f5a"]
    spots = [(x, FLOOR[k] + SLAB - 2, r.randint(12, 34)) for k in (1, 2, 3, 4) for x in ([75, 84, 96] if k != 3 else [156, 164, 172]) + [326, 338, 426, 432, 742, 748, 1016, 1030]]
    spots += [(x, top + 12, r.randint(16, 46)) for x in list(range(60, 180, 9)) + list(range(930, 1050, 8)) + [330, 344, 420, 640, 700, 728, 760]]
    spots += [(890, FLOOR[4] + 12, 40), (882, FLOOR[4] + 12, 30), (990, FLOOR[4] + 12, 36), (998, FLOOR[4] + 12, 24)]
    for x, y, ln in spots:
        for i in range(ln):
            px, py = x - OX + math.sin(i * 0.3 + x) * 1.8, y - OY + i
            d.point([(px, py)], fill=rgb(ivy[0]) + (255,))
            if r.random() < 0.62:
                q = px + r.choice([-3, 1])
                d.rectangle([q, py, q + 2, py + 1], fill=rgb(r.choice(ivy[1:])) + (255,))
    save(img, "stairs_front")


# --------------------------------------------------------------------------- the drawing on the fridge

class Crayon:
    """Wax crayons on rough paper. Every line is drawn twice, because that is how you do it when you are seven."""

    def __init__(self, w, h, seed):
        self.w, self.h = w, h
        self.r = random.Random(seed)
        self.img = np.zeros((h, w, 3)) + np.array(rgb("#efe5c8"))
        grain = noise(w, h, 3, 3, seed, 2) * 0.6 + np.random.default_rng(seed).random((h, w)) * 0.4
        self.grain = (grain - grain.min()) / (grain.max() - grain.min())
        self.img -= (self.grain[..., None] - 0.5) * 9
        self.ys, self.xs = np.mgrid[0:h, 0:w].astype(float)

    def line(self, pts, color, wide=2.2, press=0.8, wobble=0.7):
        col = np.array(rgb(color), float)
        pts = [(x + self.r.uniform(-wobble, wobble), y + self.r.uniform(-wobble, wobble)) for x, y in pts]
        cover = np.zeros((self.h, self.w))
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            x0, x1 = int(max(0, min(ax, bx) - wide - 2)), int(min(self.w, max(ax, bx) + wide + 3))
            y0, y1 = int(max(0, min(ay, by) - wide - 2)), int(min(self.h, max(ay, by) + wide + 3))
            if x0 >= x1 or y0 >= y1:
                continue
            x, y = self.xs[y0:y1, x0:x1], self.ys[y0:y1, x0:x1]
            dx, dy = bx - ax, by - ay
            u = np.clip(((x - ax) * dx + (y - ay) * dy) / max(1e-6, dx * dx + dy * dy), 0, 1)
            q = np.hypot(x - ax - u * dx, y - ay - u * dy)
            cover[y0:y1, x0:x1] = np.maximum(cover[y0:y1, x0:x1], np.clip((wide * 0.5 + 0.5 - q), 0, 1))
        on = cover * np.where(self.grain < press, 1.0, 0.22)
        self.img = self.img * (1 - on[..., None]) + (col + (self.grain[..., None] - 0.5) * -26) * on[..., None]

    def curve(self, pts, color, wide=2.2, press=0.8, wobble=0.5, closed=False):
        """A smooth line through the points."""
        p = [pts[-1]] + pts + pts[:2] if closed else [pts[0]] + pts + [pts[-1]]
        out = []
        for a, b, c, e in zip(p, p[1:], p[2:], p[3:]):
            for i in range(7):
                t = i / 7
                out.append(tuple(0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - e[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + e[k]) * t ** 3) for k in (0, 1)))
        out.append(p[-2] if not closed else out[0])
        self.line(out, color, wide, press, wobble * 0.5)

    def fill(self, inside, color, gap=2.6, angle=-0.5, wide=2.4, press=0.7):
        """Scribbled in, back and forth, not quite up to the edge and sometimes over it."""
        ca, sa = math.cos(angle), math.sin(angle)
        v = -self.w
        flip = False
        while v < self.w * 1.4:
            hits = []
            for q in np.arange(-self.h, self.w + self.h, 1.5):
                x, y = q * ca - v * sa, q * sa + v * ca
                if 0 <= x < self.w and 0 <= y < self.h and inside(x, y):
                    hits.append(q)
            if hits:
                a, b = hits[0] - self.r.uniform(-1, 1.4), hits[-1] + self.r.uniform(-1, 1.4)
                if flip:
                    a, b = b, a
                m = (a + b) / 2
                self.line([(q * ca - (v + k) * sa, q * sa + (v + k) * ca) for q, k in ((a, 0), (m, self.r.uniform(-0.8, 0.8)), (b, 0))], color, wide, press, 0.4)
                flip = not flip
            v += gap * self.r.uniform(0.8, 1.2)

    def image(self):
        return Image.fromarray(np.clip(self.img, 0, 255).astype(np.uint8)).convert("RGBA")


def oval(cx, cy, rx, ry, turn=0.0):
    c, s = math.cos(turn), math.sin(turn)
    return lambda x, y: (((x - cx) * c + (y - cy) * s) / rx) ** 2 + ((-(x - cx) * s + (y - cy) * c) / ry) ** 2 < 1


def ring(cx, cy, rx, ry, n=12, start=0.0):
    return [(cx + math.cos(start + math.tau * i / n) * rx, cy + math.sin(start + math.tau * i / n) * ry) for i in range(n)]


def poly(pts):
    def inside(x, y):
        hit = False
        for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
            if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
                hit = not hit
        return hit
    return inside


def drawing():
    """The pond on a Sunday, by somebody who was seven. Every duck in it is brown."""
    c = Crayon(220, 150, 3)
    blue, sky, brown, dark, orange = "#4d86b8", "#8fb8d2", "#8a5a34", "#5b3820", "#e08a3a"
    red, gold, green, ink = "#d43c34", "#e2a83c", "#5f9a48", "#3a3438"
    # Sky along the top edge, because that is where the sky is.
    for y, x1 in ((4, 168), (8, 172), (12, 160)):
        c.curve([(3 + i * (x1 - 3) / 7, y + c.r.uniform(-1.6, 1.6)) for i in range(8)], sky, 4.4, 0.46)
        c.curve([(3 + i * (x1 - 9) / 7, y + 2 + c.r.uniform(-1.6, 1.6)) for i in range(8)], sky, 2.6, 0.5)
    # The sun, with a face.
    c.fill(oval(196, 24, 15, 15), "#f2c33a", 2.3, 0.6, 2.8, 0.85)
    c.curve(ring(196, 24, 15, 15), "#e8a52c", 2.2, 0.9, 0.8, True)
    for i in range(11):
        a = math.tau * i / 11 + 0.2
        r0, r1 = 19, 27 + (i % 2) * 4
        c.line([(196 + math.cos(a) * r0, 24 + math.sin(a) * r0), (196 + math.cos(a) * r1, 24 + math.sin(a) * r1)], "#f2c33a", 2.4, 0.9)
    c.line([(191, 21), (191, 22)], ink, 2.2), c.line([(201, 21), (201, 22)], ink, 2.2)
    c.curve([(189, 28), (196, 32), (203, 27)], ink, 1.6)
    # Grass, in one long row of strokes.
    c.fill(poly([(0, 92), (60, 88), (130, 91), (220, 86), (220, 101), (0, 103)]), "#8fbf62", 2.6, 0.06, 3.0, 0.66)
    for x in range(2, 220, 5):
        y = 92 + c.r.uniform(-2, 3)
        c.line([(x, y), (x + c.r.uniform(-2, 3), y - c.r.uniform(6, 11))], green, 1.8, 0.85)
    # The pond.
    pond = [(6, 124), (22, 107), (66, 101), (122, 104), (150, 112), (156, 126), (138, 141), (84, 146), (30, 142)]
    c.fill(poly(pond), "#6fa4cc", 2.5, 0.08, 3.0, 0.72)
    c.curve(pond, blue, 2.6, 0.9, 0.8, True)
    for x, y in ((26, 134), (74, 139), (118, 134), (134, 118), (20, 119)):
        c.curve([(x, y), (x + 4, y - 2), (x + 8, y), (x + 12, y - 2), (x + 16, y)], blue, 1.6, 0.9)

    def bird(x, y, k, way=1, color=brown):
        c.fill(oval(x, y, 11 * k, 6.4 * k, -0.08 * way), color, 1.9, -0.4, 2.4, 0.92)
        c.curve(ring(x, y, 11 * k, 6.4 * k, 10), dark, 1.6, 0.92, 0.5, True)
        c.curve([(x - way * 10 * k, y - 1 * k), (x - way * 15 * k, y - 7 * k), (x - way * 9 * k, y - 5 * k)], dark, 1.8, 0.95)  # The tail.
        hx, hy = x + way * 10 * k, y - 9 * k
        c.line([(x + way * 7 * k, y - 4 * k), (hx, hy)], color, 4.6 * k, 0.95)
        c.fill(oval(hx, hy, 4.8 * k, 4.6 * k), color, 1.6, 0.3, 2.2, 0.95)
        c.curve(ring(hx, hy, 4.8 * k, 4.6 * k, 8), dark, 1.4, 0.92, 0.4, True)
        c.line([(hx + way * 4 * k, hy), (hx + way * 10 * k, hy + 1.2)], orange, 2.6 * max(k, 0.8), 0.98)
        c.line([(hx + way * 1.2, hy - 1.2), (hx + way * 1.2, hy - 0.6)], "#1e1a1c", 1.7, 1.0)
        if k > 0.7:
            c.curve([(x - way * 5 * k, y - 2 * k), (x, y + 2.4 * k), (x + way * 4 * k, y - 2 * k)], dark, 1.5, 0.92)
    bird(52, 119, 1.12), bird(104, 114, 1.0, -1)
    for i in range(5):  # Her ducklings, all in a row, and one that is late.
        bird(32 - i * 1.0 + i * 15 + (10 if i == 4 else 0), 133 + (i % 2) * 2, 0.5)
    bird(126, 128, 0.52, -1)
    for x in (184, 194):  # One has come out to see the dog, with a little one behind.
        c.line([(x, 124), (x - 1, 133), (x - 5, 133)], orange, 1.9, 0.95, 0.4)
    bird(189, 119, 1.05, -1)
    c.line([(211, 131), (210, 135)], orange, 1.4, 0.95, 0.2), bird(211, 128, 0.52, -1)
    c.fill(poly([(162, 136), (218, 135), (218, 141), (164, 142)]), "#8fbf62", 2.4, 0.06, 2.6, 0.62)
    # The girl. Her umbrella is the reddest thing on the paper.
    c.fill(poly([(118, 88), (127, 62), (136, 62), (146, 88)]), "#6f8fd0", 2.0, 0.9, 2.4, 0.85)
    c.curve([(118, 88), (127, 62), (136, 62), (146, 88), (118, 88)], "#46619c", 1.8, 0.9, 0.5)
    c.line([(127, 88), (126, 98)], ink, 2.0), c.line([(137, 88), (138, 98)], ink, 2.0)
    c.line([(126, 98), (121, 99)], ink, 2.4), c.line([(138, 98), (143, 99)], ink, 2.4)
    c.fill(oval(131, 52, 8.5, 8.8), "#f3cfa6", 1.8, 0.4, 2.2, 0.9)
    c.curve(ring(131, 52, 8.6, 8.8, 10), "#a8623c", 1.6, 0.9, 0.5, True)
    for x in (122, 140):  # Two plaits.
        way = -1 if x < 131 else 1
        c.curve([(131 + way * 5, 44), (x, 50), (x + way * 3, 60), (x + way * 1, 66)], "#7a4a2a", 3.0, 0.92)
        c.line([(x + way * 1, 67), (x + way * 3, 69)], red, 2.2, 0.95)
    c.curve([(123, 47), (131, 42), (139, 47)], "#7a4a2a", 3.2, 0.92)
    c.line([(128, 51), (128, 52)], ink, 1.8), c.line([(135, 51), (135, 52)], ink, 1.8)
    c.curve([(126, 56), (131, 59), (136, 56)], red, 1.6, 0.95)
    c.line([(126, 68), (112, 60)], "#f3cfa6", 2.6, 0.95), c.line([(126, 69), (112, 61)], "#a8623c", 1.0, 0.9)
    c.line([(137, 68), (152, 74)], "#f3cfa6", 2.6, 0.95), c.line([(137, 69), (152, 75)], "#a8623c", 1.0, 0.9)
    c.line([(111, 66), (109, 26)], ink, 1.8, 0.95)
    c.curve([(111, 66), (113, 70), (117, 68)], ink, 1.8, 0.95)
    dome = [(78, 38), (84, 24), (96, 15), (109, 12), (122, 15), (134, 23), (141, 36), (131, 33), (120, 37), (109, 33), (99, 38), (88, 34)]
    c.fill(poly(dome), red, 1.7, 0.7, 2.6, 0.96)
    c.fill(poly(dome), red, 2.4, -0.6, 2.2, 0.8)
    c.line(dome + dome[:1], "#9c2424", 1.8, 0.95, 0.4)
    for x in (99, 120):
        c.curve([(109, 13), (x + (-3 if x < 109 else 3), 23), (x, 36)], "#9c2424", 1.4, 0.9)
    c.line([(109, 12), (109, 7)], ink, 2.0)
    # The dog. He is as big as she is, and that is not a mistake.
    c.fill(oval(178, 78, 21, 11), gold, 1.9, -0.5, 2.6, 0.92)
    for x in (163, 170, 187, 194):
        c.line([(x, 86), (x + c.r.uniform(-1, 1), 99)], gold, 4.0, 0.95), c.line([(x - 2, 88), (x - 2, 99)], "#a8701e", 1.2, 0.9)
    c.curve(ring(178, 78, 21, 11, 12), "#a8701e", 1.8, 0.92, 0.7, True)
    c.curve([(198, 74), (207, 66), (205, 56), (211, 50)], gold, 5.0, 0.92), c.curve([(200, 71), (209, 63), (208, 54), (212, 49)], "#a8701e", 1.4, 0.9)
    c.fill(oval(158, 63, 11.5, 10), gold, 1.7, 0.4, 2.6, 0.95)
    c.fill(oval(149, 67, 6.5, 5), "#f0c878", 1.6, 0.2, 2.2, 0.95)
    c.curve(ring(158, 63, 11.5, 10, 11), "#a8701e", 1.8, 0.92, 0.5, True)
    c.fill(oval(166, 64, 4.4, 9, -0.2), "#b87a22", 1.6, 1.2, 2.2, 0.95)
    c.line([(143, 65), (145, 65)], "#1e1a1c", 3.4, 1.0)
    c.line([(154, 60), (154, 61)], "#1e1a1c", 2.2, 1.0)
    c.curve([(146, 71), (151, 73), (156, 70)], "#7a4a1a", 1.6, 0.92)
    c.line([(150, 73), (150, 77)], "#e0706c", 3.2, 0.95)
    c.curve([(153, 73), (160, 76), (168, 73)], red, 2.4, 0.95)
    for x, y in ((181, 74), (174, 81), (189, 80)):
        c.curve([(x, y), (x + 3, y + 2), (x + 6, y)], "#a8701e", 1.4, 0.85)
    # Her father, in his work cap. He waves.
    c.fill(poly([(24, 66), (43, 66), (45, 92), (22, 92)]), "#5a7a86", 1.9, 0.9, 2.5, 0.86)
    c.line([(24, 66), (43, 66), (45, 92), (22, 92), (24, 66)], "#38505c", 1.8, 0.92, 0.5)
    c.line([(28, 66), (29, 75), (38, 75), (39, 66)], "#38505c", 1.5, 0.9)
    c.line([(28, 92), (27, 102)], "#38505c", 4.0, 0.95), c.line([(39, 92), (40, 102)], "#38505c", 4.0, 0.95)
    c.line([(26, 103), (20, 103)], ink, 2.8), c.line([(41, 103), (47, 103)], ink, 2.8)
    c.fill(oval(33, 54, 9, 9.4), "#f3cfa6", 1.8, 0.4, 2.2, 0.9)
    c.curve(ring(33, 54, 9, 9.4, 10), "#a8623c", 1.6, 0.9, 0.5, True)
    c.fill(poly([(23, 48), (25, 39), (34, 36), (42, 40), (43, 48)]), "#38505c", 1.6, 0.3, 2.4, 0.95)
    c.line([(40, 48), (51, 49)], "#38505c", 3.0, 0.95)
    c.line([(29, 53), (29, 54)], ink, 1.8), c.line([(37, 53), (37, 54)], ink, 1.8)
    c.curve([(28, 58), (33, 61), (38, 57)], ink, 1.5)
    c.line([(43, 69), (56, 58), (60, 44)], "#5a7a86", 4.0, 0.92, 0.4), c.line([(44, 71), (58, 60), (62, 45)], "#38505c", 1.2, 0.9)
    c.fill(oval(61, 40, 4, 4), "#f3cfa6", 1.6, 0.4, 2.0, 0.95), c.curve(ring(61, 40, 4, 4.2, 7), "#a8623c", 1.3, 0.9, 0.4, True)
    for x, y in ((68, 36), (71, 43), (54, 33)):  # That is how you draw waving.
        c.curve([(x, y), (x + 2, y + 3), (x + 1, y + 7)], ink, 1.2, 0.8)
    c.line([(24, 69), (13, 80), (15, 87)], "#5a7a86", 4.0, 0.92, 0.4), c.line([(22, 69), (11, 80), (13, 87)], "#38505c", 1.2, 0.9)
    for x, y, col in ((68, 91, red), (99, 90, "#e8b030"), (207, 95, "#b06ab0"), (9, 98, "#e8b030")):  # Flowers wherever there is room.
        c.line([(x, y + 7), (x, y)], green, 1.6, 0.9)
        c.curve(ring(x, y - 2, 2.6, 2.6, 6), col, 2.6, 0.95, 0.3, True)
    img = c.image()
    d = ImageDraw.Draw(img)  # Folded once, and one corner is gone.
    for y in range(150):
        r, g, b, _ = img.getpixel((110, y))
        img.putpixel((110, y), (int(r * 0.9), int(g * 0.9), int(b * 0.88), 255))
        r, g, b, _ = img.getpixel((111, y))
        img.putpixel((111, y), (min(255, r + 8), min(255, g + 8), min(255, b + 6), 255))
    save(img, "note_ducks")
    small = img.convert("RGB").resize((34, 23), Image.LANCZOS)
    a = np.array(small).astype(float)
    a = np.clip((a - 128) * 1.25 + 124, 0, 255) * np.array([0.86, 0.84, 0.88])
    save(Image.fromarray(a.astype(np.uint8)).convert("RGBA"), "note_ducks_small")


if __name__ == "__main__":
    for step in (block, front, things, plant, drawing):
        step()
    print("Wrote the stairwell's art to", os.path.normpath(OUT))

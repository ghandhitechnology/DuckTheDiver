"""Makes the pixel art for the drowned village and the watchtower, the two places of The Quiet Mud with a view.

Run from the project folder:  python3 tools/make_village_art.py [names]
Needs Pillow and numpy. Everything is seen from duckling height, so houses are huge.

The plan of the village is at the top, because the painting and the solid parts have to agree.
tools/rooms/drowned_village.py and tools/rooms/watchtower.py build from it.
"""
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

from make_art import bayer, branch, noise, rgb, save
from make_city_art import Sheet

# --------------------------------------------------------------------------- the plan of the village
W = 312  # The height of the water. Heights below are counted up from it.
MARGIN = 40  # A painting of a house reaches this far past its walls,
ABOVE = 50  # this far above its ridge,
BELOW = 100  # and this far down into the water.

# x: left wall. w: width. eaves: height of the attic floor. rise: from there to the ridge. over: how far the roof sticks out.
# attic: you can go in. loose: shingles that slide off, holes: gaps in the roof, both from x to x, seen from the left wall.
HOUSES = {
    "blue": dict(x=560, w=250, eaves=56, rise=88, over=16, paint="blue", seed=11, loose=[(28, 74), (152, 198)], holes=[], attic=False, chimney=(104, 34)),
    "green": dict(x=940, w=320, eaves=60, rise=112, over=16, paint="green", seed=23, loose=[], holes=[(24, 64), (262, 298)], attic=True, gives_way=(118, 204)),
    "four": dict(x=2640, w=300, eaves=62, rise=118, over=16, paint="ochre", seed=37, loose=[(44, 90)], holes=[(226, 266)], attic=True),
    "last": dict(x=3100, w=240, eaves=58, rise=84, over=16, paint="blue", seed=41, loose=[(34, 80)], holes=[(176, 212)], attic=True),
}


def roof_h(h, x):
    """How high the roof of a house is, x pixels from its left wall."""
    half = h["w"] / 2
    return h["eaves"] + h["rise"] * (1 - abs(x - half) / half)


# The bell tower of the church fell over into the water. You walk up its side, from a to b, both seen in the world.
TOWER = ((1436, -6), (1720, 150))
CHURCH = dict(x=1720, w=120, top=150)
SUNK = dict(x=2960, w=110, ridge=26)  # A house of which only the roof is left.


# --------------------------------------------------------------------------- paint
# Seven tones each. They start in teal shadow and end in the golden light of the evening.
PAINTS = {
    "blue": ["#0d1e27", "#143240", "#1e4757", "#2f6270", "#4d8289", "#83a99a", "#e4d6a0"],
    "green": ["#0f1f1f", "#18322c", "#26493a", "#3b664a", "#61855a", "#98a76a", "#e8d592"],
    "ochre": ["#181d1f", "#2c2f2a", "#4a4732", "#70653e", "#97834b", "#c4a55e", "#f2d892"],
    "wood": ["#11191d", "#1d2628", "#323631", "#50493a", "#776446", "#a98855", "#ebc880"],
    "log": ["#0f181d", "#192529", "#283533", "#3f473b", "#605c44", "#907c51", "#e2c07a"],
    "shingle": ["#101f27", "#19303a", "#274449", "#3d5a59", "#5f776b", "#949b77", "#ecce88"],
    "white": ["#1d2f37", "#31474c", "#4e6463", "#76877c", "#a4aa8f", "#d2c89e", "#fdebb8"],
    "iron": ["#0c161d", "#17272e", "#273a42", "#3f5458", "#5f7273", "#8d978a", "#e3cd98"],
    "rust": ["#161719", "#291f20", "#442c27", "#69402f", "#935b3a", "#bf844e", "#efc27a"],
    "moss": ["#10211e", "#1a3326", "#2b492f", "#456338", "#6b7d42", "#a29755", "#e0c26c"],
    "glass": ["#0b1a24", "#132c37", "#24474e", "#4d6a66", "#97895f", "#e3b268", "#fde3a4"],
    "straw": ["#1f2322", "#3a3728", "#5f522f", "#8b7039", "#b98f47", "#deb761", "#fde4a0"],
    "bone": ["#2e3d40", "#4b5b58", "#71796d", "#9a9a80", "#c2ba95", "#e1d4a8", "#fcefc6"],
    "cloth": ["#16252d", "#26393f", "#415353", "#667265", "#93937a", "#c4b88f", "#f3dfac"],
    "dark": ["#070f14", "#0a151b", "#0f1d24", "#15272e", "#1d3339", "#294347", "#3b5753"],
    "stone": ["#10202a", "#1a313a", "#2a454b", "#42605f", "#657d73", "#979f7f", "#e6cc8f"],
    "brick": ["#17191c", "#2a2526", "#46332d", "#694a38", "#8e6545", "#b98d58", "#ebc584"],
}
NAMES = list(PAINTS)
TABLE = np.array([[rgb(c) for c in PAINTS[n]] for n in NAMES], dtype=np.uint8)
ID = {n: i for i, n in enumerate(NAMES)}


class Paint(Sheet):
    """The city's way of painting with heights and materials, in the colours of the swamp."""

    def put(self, where, z, mat, shade=0.0, grain=0.3):
        self.z = np.where(where, z, self.z)
        self.m = np.where(where, ID[mat], self.m)
        self.s = np.where(where, shade + self.n * grain, self.s)
        self.a = np.where(where, 1.0, self.a)

    def grow(self, where):
        where = where & (self.a > 0)
        self.m = np.where(where, ID["moss"], self.m)
        self.z = self.z + where * 0.8

    def line(self, x0, y0, x1, y1, half, z, mat, shade=0.0, half2=None, grain=0.2, round_=3.0):
        """A beam, a rope, a sleeve: a thick line that can get thinner."""
        half2 = half if half2 is None else half2
        dx, dy = x1 - x0, y1 - y0
        u = np.clip(((self.xs - x0) * dx + (self.ys - y0) * dy) / max(1e-6, dx * dx + dy * dy), 0, 1)
        q = np.hypot(self.xs - x0 - u * dx, self.ys - y0 - u * dy)
        h = half + (half2 - half) * u
        self.put(q < h, z + np.sqrt(np.clip(1 - (q / h) ** 2, 0, 1)) * round_, mat, shade, grain)

    def oval(self, cx, cy, rx, ry, z, mat, shade=0.0, dome=3.0, grain=0.2):
        q = ((self.xs - cx) / rx) ** 2 + ((self.ys - cy) / ry) ** 2
        self.put(q < 1, z + np.sqrt(np.clip(1 - q, 0, 1)) * dome, mat, shade, grain)

    def image(self, base=0.4, strength=0.15, rim=0.0, rim_right=0.6):
        """rim: how strongly the low sun burns on edges against the sky."""
        up = self.z - np.roll(self.z, 1, 0)
        right = self.z - np.roll(self.z, -1, 1)
        up[0] = 0
        v = base + up * strength + right * strength * 0.5 + self.s
        if rim:
            on = self.a > 0
            above = np.roll(on, 1, 0)
            above[0] = False
            beside = np.roll(on, -1, 1)
            beside[:, -1] = False
            v = np.where(on & ~above, np.maximum(v + rim * 0.4, rim), v)
            v = np.where(on & above & ~beside, np.maximum(v + rim * rim_right * 0.4, rim * rim_right), v)
        v = np.clip(v, 0, 1) * 6
        i = np.clip(np.floor(v + (bayer(self.h, self.w) - 0.5) * 0.5 + 0.5), 0, 6).astype(int)
        out = np.zeros((self.h, self.w, 4), np.uint8)
        out[..., :3] = TABLE[self.m, i]
        out[..., 3] = (self.a > 0) * 255
        return Image.fromarray(out)


def pack(img, name, colors=0):
    """Saves a picture as small as it gets. colors=0 leaves it as it is."""
    a = np.array(img)
    a[a[..., 3] == 0] = 0
    img = Image.fromarray(a)
    if colors:
        img = img.quantize(colors, method=Image.Quantize.FASTOCTREE)
    from make_art import OUT
    import os
    img.save(os.path.join(OUT, name + ".png"), optimize=True)


# --------------------------------------------------------------------------- houses
def boards(s, where, size, mat, seed, z=1.0, upright=False, shade=0.0, vary=0.1, peel=0.0, under="wood"):
    """Planks nailed on, one tone different from each other, with dark joints. peel: how much paint has come off."""
    r = np.random.default_rng(seed)
    at, along = (s.xs, s.ys) if upright else (s.ys, s.xs)
    k = np.floor(at / size).astype(int)
    tone = r.uniform(-vary, vary, 400)[k % 400]
    joint = at % size < 1
    s.put(where, z + np.where(joint, -1.2, 0) + (at % size) / size * 0.5, mat, 0.0, 0.3)
    s.s += where * tone + where * shade
    if peel:
        f = noise(max(s.w, 32), max(s.h, 32), 34, 9 if not upright else 34, seed + 5, 4)[:s.h, :s.w]
        off = where & (f + tone * 0.5 > 1 - peel)
        s.m = np.where(off, ID[under], s.m)
        s.z = np.where(off, s.z - 0.5, s.z)
        s.s = np.where(off, tone * 1.3 - 0.03 + shade + s.n * 0.5, s.s)
    grain = (np.sin(along * 0.23 + k * 2.7 + np.sin(along * 0.05 + k) * 3) > 0.93) & where
    s.s -= grain * 0.07


def frame(s, cx, top, w, h, r, kind="half", shutters=None):
    """A window with carved boards around it, the pride of every house. cx: its middle, w and h: the glass."""
    x0, x1, y1 = cx - w / 2, cx + w / 2, top + h
    if shutters:
        for side in (-1, 1):
            a = x0 - 25 if side < 0 else x1 + 7
            s.box(a, top - 2, a + 18, y1 + 2, 3.4, shutters, -0.05)
            for q in (top + 4, top + h * 0.52):
                s.box(a + 3, q, a + 15, q + h * 0.4, 2.4, shutters, -0.13)
            s.put((np.abs(s.xs - a - 9) + np.abs(s.ys - top - h * 0.22)) < 4, 0, "dark", 0.0)  # A diamond sawn out of each.
    s.box(x0 - 7, top - 5, x1 + 7, y1 + 5, 4, "white", -0.02)
    q = np.abs(s.xs - cx) / (w / 2 + 11)  # The board above it, sawn into waves.
    crown = (q < 1) & (s.ys < top - 3) & (s.ys > top - 17 + q * q * 8 + np.abs(np.sin((s.xs - cx) * 0.36)) * 2.6)
    s.put(crown, 5, "white", 0.06)
    s.put((np.abs(s.xs - cx) + np.abs(s.ys - top + 9) * 1.3) < 5, 3.4, "white", -0.2)
    for side in (-1, 1):
        s.put(np.hypot(s.xs - cx - side * (w * 0.32), s.ys - top + 8) < 2.2, 3.4, "white", -0.2)
        for k in range(int(h // 9)):  # Small teeth down both sides.
            s.box(cx + side * (w / 2 + 6) - 1, top + k * 9, cx + side * (w / 2 + 6) + 1, top + k * 9 + 5, 5, "white", 0.08)
    s.box(x0 - 11, top - 5, x1 + 11, top - 2, 6, "white", 0.1)
    s.box(x0 - 10, y1 + 3, x1 + 10, y1 + 8, 6, "white", 0.04)
    pane = (s.xs >= x0) & (s.xs < x1) & (s.ys >= top) & (s.ys < y1)
    s.put(pane, 0, "glass", -0.16, 0.2)
    refl = ((s.xs - x0) + (s.ys - top) * 0.6) % 66
    s.s += pane * ((refl < 13) * 0.24 + (np.abs(refl - 20) < 2) * 0.16 + (1 - (s.ys - top) / h) * 0.12)
    if kind in ("half", "lace"):  # A net curtain that nobody took down.
        net = pane & (s.ys < top + h * 0.62 + np.abs(np.sin(s.xs * 0.5)) * 3)
        s.put(net, 0.5 + np.sin(s.xs * 0.9) * 0.4, "cloth", -0.12)
        s.s -= net * (((s.xs + s.ys) % 4 < 1) * 0.12 + ((s.xs - s.ys) % 4 < 1) * 0.1)
    if kind == "broken":
        a = np.arctan2(s.ys - top - h * 0.4, s.xs - cx)
        jag = 10 + 6 * np.abs(((a * 3.1) % 2) - 1) + 3 * np.sin(a * 7)
        s.put(pane & (np.hypot(s.xs - cx, s.ys - top - h * 0.4) < jag), -1.5, "dark", -0.1)
    if kind == "boards":
        for k in range(4):
            y = top + 4 + k * h / 4
            s.put((np.abs(s.ys - y - (s.xs - x0) * r.uniform(-0.08, 0.08)) < 4) & (s.xs > x0 - 8) & (s.xs < x1 + 8), 7 + k % 2, "wood", r.uniform(-0.12, 0.04))
        return
    s.box(cx - 1, top, cx + 1, y1, 2.4, "white", -0.06)
    s.box(x0, top + h * 0.33, x1, top + h * 0.33 + 2, 2.4, "white", -0.06)


def tide(s, y, seed):
    """What thirty years of water leave on a wall: a pale line, weeds, and everything darker below."""
    f = noise(max(s.w, 32), max(s.h, 32), 16, 40, seed, 3)[:s.h, :s.w]
    line_ = (np.abs(s.ys - y + 9 + (f - 0.5) * 6) < 1) & (s.a > 0)
    s.s += line_ * 0.13
    wet = (s.ys > y - 7 + (f - 0.5) * 12) & (s.a > 0)
    s.s -= wet * 0.09
    s.grow((s.ys > y - 3 + (f - 0.62) * 26) & (s.ys < y + 4 + f * 34) & (s.a > 0))
    s.s -= np.clip((s.ys - y) / 100, 0, 1) * 0.16 * (s.a > 0)


def size_of(h):
    return h["w"] + MARGIN * 2, ABOVE + h["rise"] + h["eaves"] + BELOW


def house_sheet(h, seed=0):
    s = Paint(*size_of(h), h["seed"] + seed)
    s.sea = ABOVE + h["rise"] + h["eaves"]  # Where the water is in this painting.
    s.floor = s.sea - h["eaves"]
    s.x0, s.x1 = MARGIN, MARGIN + h["w"]
    s.cx = MARGIN + h["w"] / 2
    s.line_ = s.floor - h["rise"] * (1 - np.abs(s.xs - s.cx) / (h["w"] / 2))  # The top of the roof.
    s.slope = h["rise"] / (h["w"] / 2)
    return s


def facade(h):
    """The gable that looks at you: carved, painted, and up to its windows in the water."""
    s = house_sheet(h)
    r = random.Random(h["seed"])
    paint = h["paint"]
    other = {"blue": "white", "green": "ochre", "ochre": "blue"}[paint]
    wall = (s.xs >= s.x0) & (s.xs < s.x1) & (s.ys >= s.floor)
    boards(s, wall, 9, paint, h["seed"], 1, shade=-0.03, peel=0.4)
    gable = (s.xs >= s.x0) & (s.xs < s.x1) & (s.ys < s.floor) & (s.ys > s.line_ + 4)
    boards(s, gable, 11, paint, h["seed"] + 1, 1, True, 0.02, 0.07, 0.36)
    # The sunray that carpenters here put into every gable.
    a = np.arctan2(s.floor - 8 - s.ys, s.xs - s.cx)
    q = np.hypot(s.xs - s.cx, (s.ys - s.floor + 8))
    rays = gable & (q > h["rise"] * 0.62) & (q < h["rise"] * 0.62 + 200) & (np.sin(a * 26) > 0.25) & (s.ys > s.line_ + 20)
    s.put(rays, 1.8, other, -0.1)
    # The board between wall and gable, with teeth.
    s.box(s.x0 - 3, s.floor - 6, s.x1 + 3, s.floor + 4, 4, "white", 0.0)
    s.put((s.xs >= s.x0 - 2) & (s.xs < s.x1 + 2) & (s.ys >= s.floor + 4) & (s.ys < s.floor + 8 - np.abs((s.xs % 8) - 4)), 3.4, "white", -0.04)
    for x in np.arange(s.x0 + 8, s.x1 - 4, 14):
        s.put((np.abs(s.xs - x) + np.abs(s.ys - s.floor + 1)) < 3, 2.5, "white", -0.22)
    s.dark(s.x0, s.floor + 8, s.x1, s.floor + 13, 0.14)
    for x in (s.x0 - 2, s.x1 - 8):  # Corner boards.
        s.box(x, s.floor + 4, x + 10, s.sea + BELOW, 3.4, "white", -0.05)
        for y in np.arange(s.floor + 14, s.sea + BELOW, 16):
            s.put((np.abs(s.xs - x - 5) + np.abs(s.ys - y) * 0.6) < 3.4, 2.4, "white", -0.2)
    n = 3 if h["w"] >= 240 else 2
    kinds = h.get("windows", ["half", "broken", "half", "boards"])
    for i in range(n):
        cx = s.x0 + h["w"] * (i + 0.5) / n + h.get("shift", 0)
        frame(s, cx, s.floor + 24, 36, 78, r, kinds[i], other if other != "white" else "ochre")
    frame(s, s.cx, s.floor - h["rise"] * 0.46, 28, 34, r, h.get("top", "half"))
    s.streaks(70, 0.08, 40)
    tide(s, s.sea, h["seed"] + 3)
    return s


def verge(s, h, a, b, where=None):
    """The roof between two places: shingles on top, a carved board under them."""
    v = s.ys - s.line_
    in_ = (s.xs >= s.x0 + a) & (s.xs < s.x0 + b)
    if where is not None:
        in_ = in_ & where
    side = np.where(s.xs < s.cx, 1, -1)
    # Every shingle lies a little on top of the next one down the slope.
    run = np.where(side > 0, s.xs - s.x0, s.x1 - s.xs)
    r = np.random.default_rng(h["seed"] + 9)
    k = np.floor(run / 9).astype(int)
    lift = (run % 9) / 9 * 2.2 + r.uniform(-0.7, 0.7, 200)[k % 200]
    tone = r.uniform(-0.12, 0.1, 200)[(k * 3) % 200]
    s.put(in_ & (v >= 7) & (v < 18 + 1.6 * np.sin(run * 0.52)), 3, "white", -0.07)  # The carved board, sawn into waves,
    s.put(in_ & (np.hypot((run % 12) - 6, v - 12.5) < 1.7), 1.5, "dark", -0.1)  # with a row of holes.
    s.put(in_ & (v >= 1.4 - lift * 0.6) & (v < 8), 5 + lift, "shingle", 0.0, 0.4)
    s.s += (in_ & (v < 8)) * tone
    s.s -= (in_ & (v >= 4) & (v < 5)) * 0.14
    s.s -= (in_ & (v >= 8) & (v < 9)) * 0.16


def bare(s, h, a, b):
    """Where shingles have come off you see the boards they were nailed to."""
    v = s.ys - s.line_
    in_ = (s.xs >= s.x0 + a) & (s.xs < s.x0 + b)
    s.put(in_ & (v >= 7) & (v < 18), 3, "white", -0.16)
    s.put(in_ & (v >= 2) & (v < 7), 3, "wood", -0.12)
    s.s -= (in_ & (v >= 2) & (v < 7) & (s.xs % 13 < 2)) * 0.22


def roof(h):
    s = house_sheet(h, 1)
    over, w = h["over"], h["w"]
    cuts = sorted([(a, b, "hole") for a, b in h["holes"]] + [(a, b, "loose") for a, b in h["loose"]])
    at = -over
    for a, b, kind in cuts + [(w + over, 0, "")]:
        verge(s, h, at, a)
        if kind == "loose":
            bare(s, h, a, b)
        if kind == "hole":  # Broken boards stick out on both sides.
            v = s.ys - s.line_
            for e, way in ((a, 1), (b, -1)):
                for j in range(4):
                    ln = s.r.uniform(3, 11)
                    s.put((np.abs(v - 3 - j * 3.4) < 1.5) & ((s.xs - s.x0 - e) * way >= -1) & ((s.xs - s.x0 - e) * way < ln), 3, "wood", s.r.uniform(-0.16, 0.05))
        at = b
    # Two crossed boards on the ridge, cut like the heads of horses. Once every house had them.
    for way in (-1, 1):
        s.line(s.cx - way * 5, s.floor - h["rise"] + 6, s.cx + way * 9, s.floor - h["rise"] - 13, 2.6, 7, "wood", 0.02, 1.9)
        s.line(s.cx + way * 9, s.floor - h["rise"] - 13, s.cx + way * 15, s.floor - h["rise"] - 11, 2.2, 7, "wood", 0.05, 1.2)
        s.line(s.cx + way * 9, s.floor - h["rise"] - 14, s.cx + way * 8, s.floor - h["rise"] - 18, 1.2, 7, "wood", 0.1, 0.7)
    if h.get("chimney"):
        x, tall = h["chimney"]
        chimney(s, s.x0 + x, s.sea - roof_h(h, x) + 14, tall + 14)
    s.moss(0.62, h["seed"] + 4)
    return s


def chimney(s, cx, low, tall):
    top = low - tall
    row = (s.ys // 5).astype(int)
    joint = (s.ys % 5 == 4) | ((s.xs + (row % 2) * 5) % 10 == 9)
    inside = (np.abs(s.xs - cx) < 12) & (s.ys >= top) & (s.ys < low) & (s.ys < s.line_ + 14)
    s.put(inside, 6 + np.where(joint, -0.8, 0) - np.abs(s.xs - cx) * 0.05, "brick", -0.04, 0.5)
    s.box(cx - 15, top - 1, cx + 15, top + 5, 8, "brick", 0.06)
    s.box(cx - 8, top - 1, cx + 8, top + 1, 2, "dark", -0.1)


def inside(h):
    """Behind the gable: an attic under the rafters, and the drowned room below it."""
    s = house_sheet(h, 2)
    under = s.line_ + 12
    attic = (s.xs >= s.x0) & (s.xs < s.x1) & (s.ys < s.floor) & (s.ys > under - 6)
    boards(s, attic, 12, "wood", h["seed"] + 21, 0.4, True, -0.13, 0.05)
    slit = attic & (s.xs % 12 < 1) & (noise(s.w, s.h, 9, 50, h["seed"], 2) > 0.52)  # The sun comes in between the boards.
    s.s += slit * 0.55
    s.m = np.where(slit, ID["glass"], s.m)
    room = (s.xs >= s.x0) & (s.xs < s.x1) & (s.ys >= s.floor)
    boards(s, room, 14, "log", h["seed"] + 22, 0.6, False, -0.14, 0.05)
    s.z += room * np.sin((s.ys % 14) / 14 * np.pi) * 1.2
    return s


def rafters(s, h):
    under = s.line_ + 12
    in_ = (s.xs >= s.x0) & (s.xs < s.x1) & (s.ys < s.floor)
    s.put(in_ & (s.ys > under - 8) & (s.ys < under + 3), 3, "wood", -0.08)
    y = s.floor - h["rise"] * 0.7
    s.put(in_ & (np.abs(s.ys - y) < 4) & (s.ys > under), 3.6, "wood", -0.04)  # The collar beam.
    s.box(s.x0, s.floor, s.x1, s.floor + 4, 4, "wood", 0.1)
    s.box(s.x0, s.floor + 4, s.x1, s.floor + 6, 1, "dark", 0.0)
    s.box(s.x0, s.floor + 6, s.x1, s.floor + 13, 2.4, "wood", -0.12)
    for x in np.arange(s.x0 + 14, s.x1, 34):
        s.box(x, s.floor + 6, x + 9, s.floor + 17, 3.6, "wood", -0.08)
    s.box(s.x0, s.floor, s.x0 + 12, s.sea + BELOW, 3, "log", -0.06)
    s.box(s.x1 - 12, s.floor, s.x1, s.sea + BELOW, 3, "log", -0.02)
    s.a = np.where((s.ys < s.line_ + 3) & (s.ys < s.floor), 0, s.a)
    for y in np.arange(s.floor + 6, s.sea + BELOW, 14):  # Ends of logs.
        for cx in (s.x0 + 6, s.x1 - 6):
            s.oval(cx, y + 7, 6, 6.5, 4, "log", 0.02, 1.5)
            s.oval(cx, y + 7, 2.4, 2.6, 5, "log", -0.12, 0.5)


def view(s, x0, x1, up, low):
    """A window in the back wall. Nothing is painted in it, so you see the real evening. Heights from the attic floor."""
    y0, y1 = s.floor - up, s.floor - low
    s.box(x0 - 5, y0 - 5, x1 + 5, y1 + 5, 3, "white", 0.02)
    s.box(x0 - 8, y1 + 3, x1 + 8, y1 + 7, 5, "white", 0.1)
    s.cut(x0, y0, x1, y1)
    s.box((x0 + x1) // 2 - 1, y0, (x0 + x1) // 2 + 1, y1, 3, "white", 0.0)
    s.box(x0, y0 + (y1 - y0) * 0.36, x1, y0 + (y1 - y0) * 0.36 + 2, 3, "white", 0.0)


def door_inside(s, x, barred):
    """A front door, seen from the room it belongs to."""
    y0 = s.sea - 52
    s.box(x - 6, y0 - 6, x + 58, s.sea + BELOW, 2.4, "white", -0.12)
    s.box(x, y0, x + 52, s.sea + BELOW, 1.4, "blue", -0.1)
    for q in range(0, 52, 13):
        s.box(x + q, y0, x + q + 1, s.sea + BELOW, 0.6, "blue", -0.25)
    s.oval(x + 45, s.sea - 1, 2, 2, 5, "iron", 0.2, 1)
    if barred:  # Locked from inside, and a plank across it that somebody made for the purpose.
        s.box(x - 9, s.sea - 26, x + 61, s.sea - 16, 6, "wood", 0.12)
        for q in (x - 6, x + 51):
            s.box(q, s.sea - 30, q + 7, s.sea - 12, 7, "iron", 0.12)
        s.box(x + 34, s.sea - 40, x + 52, s.sea - 36, 6, "iron", 0.16)
        s.box(x + 48, s.sea - 43, x + 56, s.sea - 33, 7, "iron", 0.1)


def stove(s, x, top):
    """The big stove that every house was built around. People slept on it."""
    y = s.sea - top
    row = ((s.ys - y) // 6).astype(int)
    joint = ((s.ys - y) % 6 < 1) | ((s.xs + (row % 2) * 6) % 12 < 1)
    on = (s.xs >= x) & (s.xs < x + 66) & (s.ys >= y)
    s.put(on, 4 + np.where(joint, -0.6, 0), "white", -0.12, 0.4)
    off = on & (noise(s.w, s.h, 20, 14, 71, 3) > 0.56)
    s.m = np.where(off, ID["brick"], s.m)
    s.box(x - 3, y, x + 69, y + 5, 6, "white", 0.08)
    s.put((np.abs(s.xs - x - 33) < 15) & (s.ys > y + 16 + (np.abs(s.xs - x - 33) / 15) ** 2 * 8), 1, "dark", 0.0)


def green_rooms(s, h):
    f = s.floor
    s.box(s.x0 + 70, f - 24, s.x0 + 112, f, 4, "wood", 0.02)  # A trunk, and nets that were to be mended.
    for y in (f - 24, f - 15, f - 3):
        s.box(s.x0 + 70, y, s.x0 + 112, y + 2, 5, "iron", 0.02)
    s.box(s.x0 + 88, f - 18, s.x0 + 94, f - 12, 6, "iron", 0.15)
    for k in range(9):
        x = s.x0 + 212 + k * 5
        s.line(x, f - 58 + k * 1.6 + abs(k - 4) * 2, x + math.sin(k) * 5, f - 6, 0.7, 4, "straw", -0.1)
    for y in range(0, 52, 6):
        s.line(s.x0 + 211, f - 50 + y, s.x0 + 254, f - 42 + y * 0.9 + (y % 4), 0.7, 4, "straw", -0.12)
    for x, y in ((220, 26), (236, 14), (250, 30)):
        s.oval(s.x0 + x, f - y, 3.5, 4, 5, "rust", 0.05)
    for k in range(6):  # Fish that have been drying for thirty years.
        s.line(s.x0 + 122 + k * 9, f - 62, s.x0 + 122 + k * 9, f - 50, 2, 3, "bone", -0.18, 0.8)
    s.line(s.x0 + 112, f - 63, s.x0 + 176, f - 63, 0.8, 4, "straw", 0.0)
    stove(s, s.x0 + 26, 30)
    door_inside(s, s.x0 + 214, False)
    s.box(s.x0 + 116, s.sea - 40, s.x0 + 176, s.sea - 36, 5, "wood", 0.06)  # A shelf with jars.
    for k in range(6):
        s.box(s.x0 + 119 + k * 9, s.sea - 48 + (k % 3), s.x0 + 125 + k * 9, s.sea - 40, 6, "glass", 0.06 - (k % 2) * 0.12)
    s.box(s.x1 - 12, s.sea - 38, s.x1, s.sea + 42, 0, "dark", -0.2)


def her_rooms(s, h):
    """When the water came she carried everything that mattered one floor up. Mostly the chickens."""
    f = s.floor
    view(s, s.x0 + 72, s.x0 + 122, 52, 10)
    net = (s.xs > s.x0 + 70) & (s.xs < s.x0 + 126) & (s.ys > f - 58) & (s.ys < f - 44 + np.abs(((s.xs - s.x0 - 70) % 14) - 7) * 0.8)
    s.put(net & ((s.xs + s.ys) % 3 > 0), 5, "white", -0.02)  # A strip of lace over the window.
    s.box(s.x0 + 34, f - 18, s.x0 + 62, f, 3, "wood", -0.04)  # A laying box with straw in it.
    s.box(s.x0 + 36, f - 14, s.x0 + 60, f - 5, 1, "dark", 0.0)
    for k in range(16):
        x = s.x0 + 36 + (k * 7) % 24
        s.line(x, f - 6, x + math.sin(k * 2.1) * 6, f - 12 - k % 3, 0.7, 5, "straw", 0.05)
    q = s.x0 + 217
    s.box(q, f - 30, q + 28, f, 4, "wood", 0.0)  # A chest of drawers that serves as a table,
    for y in (f - 20, f - 10):
        s.box(q + 2, y, q + 26, y + 1, 2, "wood", -0.2)
        s.oval(q + 14, y + 5, 1.4, 1.4, 6, "straw", 0.1, 0.6)
    s.box(q - 2, f - 32, q + 30, f - 29, 6, "white", 0.05)
    s.put((s.xs > q - 1) & (s.xs < q + 29) & (s.ys >= f - 29) & (s.ys < f - 26 + np.abs((s.xs % 6) - 3)), 6, "white", -0.02)
    s.oval(q + 4, f - 38, 5, 6, 7, "straw", 0.06)  # with the samovar,
    s.box(q + 1, f - 34, q + 8, f - 32, 7, "straw", 0.0)
    s.box(q + 2, f - 47, q + 6, f - 43, 7, "straw", 0.1)
    s.line(q + 9, f - 37, q + 12, f - 36, 0.9, 8, "straw", 0.1)
    s.box(q + 13, f - 36, q + 18, f - 32, 7, "white", 0.1)  # one cup,
    s.box(s.x0 + 184, f - 74, s.x0 + 200, f - 54, 5, "straw", -0.02)  # and the picture that hung in the good corner.
    s.box(s.x0 + 186, f - 72, s.x0 + 198, f - 56, 4, "wood", -0.05)
    s.oval(s.x0 + 192, f - 66, 3.4, 4, 5, "straw", 0.12, 1)
    s.oval(s.x0 + 192, f - 65.4, 1.8, 2.4, 6, "bone", 0.0, 1)
    s.box(s.x0 + 189, f - 62, s.x0 + 196, f - 56, 5, "blue", 0.02)
    s.put((s.xs > s.x0 + 180) & (s.xs < s.x0 + 204) & (s.ys > f - 78 + ((s.xs - s.x0 - 192) / 12) ** 2 * 3) & (s.ys < f - 74 + ((s.xs - s.x0 - 192) / 12) ** 4 * 16), 6, "white", 0.06)
    s.box(s.x0 + 182, f - 53, s.x0 + 202, f - 51, 6, "wood", 0.08)
    door_inside(s, s.x0 + 122, True)
    stove(s, s.x0 + 26, 34)
    s.box(s.x0 + 200, s.sea - 38, s.x0 + 262, s.sea - 34, 5, "wood", 0.04)  # Plates in a rack. She took none of them down.
    for k in range(6):
        s.oval(s.x0 + 207 + k * 9.6, s.sea - 43, 4.6, 5, 6, "white", 0.04, 1.4)


def last_rooms(s, h):
    f = s.floor
    r = random.Random(5)
    for k in range(120):  # Hay, for a goat that went along on a lead.
        x = s.x0 + 26 + r.gauss(46, 18)
        y = f - max(0, 13 - abs(x - s.x0 - 72) * 0.28) * r.random()
        a = r.uniform(-0.9, 0.9)
        s.line(x, y, x + math.cos(a) * 9, y + math.sin(a) * 4 - 1, 0.7, 4, "straw", r.uniform(-0.12, 0.12))
    s.line(s.x0 + 60, f - 40, s.x0 + 164, f - 44, 0.8, 4, "straw", 0.0)
    quilt = (s.xs > s.x0 + 112) & (s.xs < s.x0 + 150) & (s.ys > f - 43) & (s.ys < f - 6 + np.sin(s.xs * 0.4) * 2)
    s.put(quilt, 5 + np.sin(s.xs * 0.34) * 1.4, "cloth", 0.0)  # A quilt over a rope makes a tent.
    patch = (s.xs // 8 + s.ys // 8) % 4
    for k, m in enumerate(("blue", "ochre", "green")):
        s.m = np.where(quilt & (patch == k), ID[m], s.m)
    for k in range(3):  # Paper boats.
        x = s.x0 + 158 + k * 12
        s.put((s.ys > f - 4) & (s.ys < f) & (np.abs(s.xs - x) < 2 + (f - s.ys)), 6, "bone", 0.05)
        s.put((np.abs(s.xs - x) < (s.ys - f + 9) * 0.6) & (s.ys >= f - 9) & (s.ys < f - 4), 6, "bone", 0.12)
    view(s, s.x0 + 80, s.x0 + 108, 45, 19)
    door_inside(s, s.x0 + 90, False)


def plant_view(w, h_):
    """The plant in the evening, small, behind the glass."""
    from make_art import ramp
    ys, xs = np.mgrid[0:h_, 0:w].astype(float)
    img = Image.fromarray(ramp(np.clip(0.12 + ys / h_ * 0.95 + np.exp(-np.hypot(xs - 41, ys - 31) / 9) * 0.5, 0, 1), ["#2b5d66", "#5a837c", "#b0a47c", "#edb872", "#fde2a6"], 0.9)).convert("RGBA")
    d = ImageDraw.Draw(img)
    c, lit, dark = rgb("#3a5e63") + (255,), rgb("#6d8b80") + (255,), rgb("#2b4d53") + (255,)
    for x, top, half in ((9, 15, 5), (19, 19, 4)):
        d.polygon([(x - half, top), (x + half, top), (x + half * 0.8, top + 7), (x + half * 1.4, h_), (x - half * 1.4, h_), (x - half * 0.8, top + 7)], fill=c)
        d.line([(x + half - 1, top + 1), (x + half * 0.8 - 1, top + 8), (x + half * 1.3, h_)], fill=lit)
    for x, top in ((26, 4), (30, 9)):
        d.rectangle([x, top, x + 1, h_], fill=c)
        for k in range(top, top + 9, 4):
            d.rectangle([x, k, x + 1, k + 1], fill=rgb("#a8584a") + (255,))
        for k in range(9):  # It still smokes.
            q = k / 9
            d.ellipse([x - k * 3 - 2 - q * 2, top - 3 - k * 0.7 - q * 2, x - k * 3 + 1 + q * 2, top - k * 0.7 + q], fill=rgb("#6b8881") + (255,))
    d.rectangle([0, 33, w, h_], fill=c)
    for x in range(1, w, 5):
        d.rectangle([x, 31 - (x * 7) % 4, x + 3, 36], fill=dark if x % 3 else c)
        if x % 4 == 1:
            img.putpixel((x + 1, 35), rgb("#ffd98a") + (255,))
    d.rectangle([0, 38, w, h_], fill=rgb("#8f8468") + (255,))
    return img


def loose_piece(name, i):
    """The name of a loose patch of shingles, and where its picture goes, seen from its middle on the roof."""
    h = HOUSES[name]
    a, b = h["loose"][i]
    return "vl_loose_%s_%d" % (name, i), (-(b - a) // 2, -round((b - a) / 2 * h["rise"] / (h["w"] / 2)) - 4)


def houses():
    for name, h in HOUSES.items():
        for i, (a, b) in enumerate(h["loose"]):
            s = house_sheet(h, 1)
            verge(s, h, a, b)
            s.a = np.where(s.ys - s.line_ > 8, 0, s.a)
            s.moss(0.7, 3 + i)
            fall = round((b - a) * s.slope)
            y0 = int(s.floor - h["eaves"] * 0 - (roof_h(h, max(a, b) if a < h["w"] / 2 else a) - h["eaves"])) - 4
            pack(s.image(0.4, 0.13, rim=0.95).crop((int(s.x0) + a, y0, int(s.x0) + b, y0 + fall + 16)), "vl_loose_%s_%d" % (name, i))
        f = facade(h)
        pack(f.image(0.36, 0.13), "vl_%s_front" % name)
        pack(roof(h).image(0.38, 0.13, rim=0.92), "vl_%s_roof" % name)
        if h["attic"]:
            s = inside(h)
            {"green": green_rooms, "four": her_rooms, "last": last_rooms}[name](s, h)
            rafters(s, h)
            img = s.image(0.36, 0.13)
            if name == "four":  # What she looks at.
                x, y = int(s.x0) + 72, int(s.floor) - 52
                pane = plant_view(50, 42)
                pane.alpha_composite(img.crop((x, y, x + 50, y + 42)))
                img.paste(pane, (x, y))
            pack(img, "vl_%s_in" % name)


# --------------------------------------------------------------------------- on the water
def boat_shape(s, y0, long, deep_):
    """Where the side of a boat is: high at both ends, round below."""
    q = (s.xs - s.w / 2) / (long / 2)
    top = y0 - 7 * np.clip(np.abs(q) - 0.25, 0, 1) ** 1.6
    low = y0 + deep_ * np.clip(1 - np.abs(q) ** 4.5, 0, 1)
    return top, low, np.abs(q) < 1


def boats():
    for name, mat in (("boat", "blue"), ("boat_red", "ochre")):
        far = Paint(92, 40, 5)
        top, low, on = boat_shape(far, 16, 82, 8)
        far.put(on & (far.ys > top - 2) & (far.ys < low), 1, "wood", -0.2)
        for x in (26, 46, 66):  # Ribs and thwarts.
            far.box(x - 1, 9, x + 1, 24, 2.4, "wood", -0.05)
        far.put(on & (far.ys > top - 3) & (far.ys < top), 4, mat, 0.12)
        for x in (24, 58):
            far.box(x, 15, x + 11, 18, 5, "wood", 0.1)
        pack(far.image(0.4, 0.14, rim=0.8), "vl_%s_far" % name)
        near = Paint(92, 40, 6)
        top, low, on = boat_shape(near, 18, 84, 16)
        side = on & (near.ys > top) & (near.ys < low)
        near.put(side, 4 - (near.ys - top) * 0.05, mat, 0.0, 0.4)
        near.s -= side * (((near.ys - top) % 5 < 1) * 0.16 + np.clip((near.ys - 20) / 20, 0, 1) * 0.2)
        f = noise(92, 40, 14, 5, 8, 3)
        near.m = np.where(side & (f > 0.6), ID["wood"], near.m)
        near.put(on & (near.ys > top - 1) & (near.ys < top + 2), 7, "wood", 0.14)
        near.put(np.hypot(near.xs - 9, near.ys - 15) < 1.8, 8, "iron", 0.2)
        near.grow(side & (near.ys > 27) & (f > 0.4))
        pack(near.image(0.4, 0.14, rim=0.95), "vl_%s_near" % name)
    load = Paint(92, 60, 7)  # Everything that was to come along, under a blanket and tied down.
    load.box(16, 22, 42, 46, 4, "wood", 0.0)
    for y in (22, 30, 38):
        load.box(16, y, 42, y + 1, 2, "wood", -0.2)
    load.box(17, 12, 39, 22, 5, "rust", 0.02)  # A suitcase with a strap.
    load.box(26, 12, 28, 22, 6, "straw", 0.0)
    load.box(25, 9, 31, 12, 5, "iron", 0.1)
    quilt = (load.xs > 40) & (load.xs < 76) & (load.ys > 21 + ((load.xs - 58) / 18) ** 2 * 7) & (load.ys < 46)
    load.put(quilt, 6 + np.sin(load.xs * 0.35 + load.ys * 0.1) * 1.3, "cloth", 0.05)
    patch = ((load.xs // 7 + load.ys // 7) % 3)
    load.m = np.where(quilt & (patch == 0), ID["blue"], load.m)
    load.m = np.where(quilt & (patch == 1), ID["ochre"], load.m)
    load.line(38, 24, 78, 40, 0.8, 9, "straw", 0.1)
    load.line(42, 40, 74, 22, 0.8, 9, "straw", 0.1)
    load.oval(66, 15, 7, 7.5, 6, "iron", 0.12)  # A lamp and a kettle.
    load.box(64, 5, 68, 9, 6, "iron", 0.1)
    load.box(52, 10, 58, 22, 6, "glass", 0.1)
    load.box(51, 8, 59, 10, 7, "iron", 0.1)
    load.box(51, 20, 59, 23, 7, "iron", 0.1)
    for k in range(4):  # The good plates.
        load.box(20 + k, 8 - k * 2, 36 - k, 10 - k * 2, 7, "white", 0.1)
    pack(load.image(0.42, 0.14, rim=0.8), "vl_load")


def jetty(name, w, tall, seed, posts):
    """Planks on poles. tall: from the planks down into the water."""
    s = Paint(w + 12, tall + 30, seed)
    r = random.Random(seed)
    for x in posts:
        up = r.choice([0, 6, 16])
        s.box(x + 3, 30 - up, x + 10, tall + 30, 2, "log", -0.12)
        s.s -= ((s.xs >= x + 3) & (s.xs < x + 10)) * np.clip((s.ys - 30) / 60, 0, 1) * 0.3
        s.box(x + 2, 30 - up, x + 11, 33 - up, 3, "log", 0.1)
    s.box(6, 36, w + 6, 40, 2, "wood", -0.22)
    x = 6
    while x < w + 6:
        wide = r.randint(7, 10)
        if r.random() > 0.05:
            q = r.choice([0, 0, 0, 1])
            s.box(x, 30 + q, min(x + wide - 1, w + 6), 36 + q, 4 + r.uniform(-0.5, 0.8), "wood", r.uniform(-0.1, 0.1))
        x += wide
    s.moss(0.4, seed)
    pack(s.image(0.4, 0.14, rim=0.95), "vl_" + name)


def piers():
    jetty("jetty", 132, 60, 31, (6, 44, 84, 120))
    jetty("pier", 76, 60, 32, (4, 34, 62))


def turned_boat():
    """A boat somebody turned over on trestles, to paint it in spring."""
    s = Paint(110, 66, 41)
    for x in (22, 82):
        s.line(x - 7, 66, x, 24, 2.2, 2, "wood", -0.08)
        s.line(x + 7, 66, x, 24, 2.2, 2, "wood", -0.02)
        s.box(x - 6, 46, x + 6, 49, 3, "wood", -0.05)
    q = (s.xs - 55) / 53
    top = 6 + 17 * np.abs(q) ** 2.6
    low = 26 + 5 * np.clip(np.abs(q) - 0.5, 0, 1)
    hull = (np.abs(q) < 1) & (s.ys > top) & (s.ys < low)
    s.put(hull, 7 - (s.ys - top) * 0.12, "blue", 0.02, 0.4)
    s.s -= hull * (((s.ys - top) % 6 < 1) * 0.16)
    f = noise(110, 66, 20, 6, 9, 3)
    s.m = np.where(hull & (f > 0.56), ID["wood"], s.m)
    s.put((np.abs(q) < 0.98) & (s.ys > top - 2) & (s.ys < top + 1.5), 9, "wood", 0.1)
    s.moss(0.7, 6)
    s.box(46, 58, 60, 66, 3, "iron", 0.0)  # A pot of paint, dried up, with the brush still in it.
    s.box(45, 57, 61, 59, 4, "blue", 0.2)
    s.line(54, 57, 60, 47, 1.1, 5, "wood", 0.1)
    pack(s.image(0.4, 0.14, rim=0.95), "vl_turned_boat")


def shore_things():
    s = Paint(56, 48, 51)  # Firewood for a winter that somebody spent somewhere else.
    r = random.Random(4)
    for row in range(4):
        for k in range(6):
            x, y = 8 + k * 8 + (row % 2) * 3, 40 - row * 7.4
            if x < 50:
                s.oval(x, y, 4.2, 4, 2, "wood", r.uniform(-0.1, 0.12), 1.5)
                s.oval(x, y, 1.6, 1.6, 3, "log", -0.1, 0.5)
    s.box(3, 8, 6, 48, 4, "log", -0.05)
    s.box(50, 8, 53, 48, 4, "log", 0.0)
    s.box(0, 6, 56, 11, 6, "shingle", 0.05)
    s.s -= (s.a > 0) * np.clip((s.ys - 34) / 14, 0, 1) * 0.12
    s.moss(0.6, 3)
    pack(s.image(0.4, 0.15, rim=0.95), "vl_firewood")
    s = Paint(40, 32, 52)  # A barrel and a crate for fish.
    s.box(18, 12, 40, 32, 3, "wood", -0.02)
    for y in (12, 18, 25):
        s.box(18, y, 40, y + 1, 1, "wood", -0.2)
    s.box(20, 10, 38, 12, 4, "wood", 0.1)
    s.put((np.abs(s.xs - 10) < 10 - np.abs(s.ys - 17) * 0.12) & (s.ys > 3), 6 - np.abs(s.xs - 10) * 0.12, "log", 0.02)
    for y in (6, 14, 22):
        s.box(1, y, 19, y + 2, 7, "rust", 0.0)
    s.box(1, 2, 19, 4, 7, "log", 0.1)
    s.moss(0.3, 3)
    pack(s.image(0.4, 0.15, rim=0.9), "vl_barrel")
    s = Paint(26, 190, 53)  # A pole that carried light into every house.
    s.line(13, 190, 12, 6, 3, 2, "log", -0.04, 2.2)
    s.box(2, 14, 24, 17, 5, "log", 0.04)
    for x in (4, 20):
        s.box(x, 9, x + 3, 14, 6, "white", 0.1)
    pack(s.image(0.38, 0.14, rim=0.9), "vl_wire_pole")
    s = Paint(24, 96, 54)  # A pole for the washing.
    s.line(12, 96, 12, 4, 2.4, 2, "log", -0.02, 2)
    s.box(1, 4, 23, 8, 5, "log", 0.08)
    s.line(4, 8, 12, 20, 1.2, 3, "log", -0.02)
    s.line(20, 8, 12, 20, 1.2, 3, "log", -0.02)
    s.moss(0.4, 3)
    pack(s.image(0.4, 0.14, rim=0.95), "vl_wash_pole")
    s = Paint(40, 30, 55)  # The weathercock.
    body = (((s.xs - 19) / 9) ** 2 + ((s.ys - 16) / 6.4) ** 2 < 1)
    s.put(body, 3, "iron", 0.02)
    s.line(25, 14, 29, 6, 3.4, 3, "iron", 0.04, 2.4)
    for k in range(3):
        s.oval(27 + k * 2.4, 3.6 - (k == 1), 1.6, 2, 3, "rust", 0.14, 0.4)
    s.put((np.abs(s.ys - 6.5) < 1.6 - (s.xs - 31) * 0.45) & (s.xs >= 31) & (s.xs < 35), 3, "straw", 0.0)
    s.oval(30, 9.6, 1.4, 2, 4, "rust", 0.1, 0.4)
    s.cut(29, 5, 30, 6)
    for k in range(5):  # Tail feathers.
        s.line(12, 15, 3 + k * 1.7, 4 + k * 0.4 + abs(k - 1) * 0.8, 1.7, 2.6 + k * 0.2, "iron", -0.03 + k * 0.03, 1.2)
    s.box(17, 21, 20, 30, 2, "iron", 0.0)
    pack(s.image(0.4, 0.14, rim=0.95), "vl_cock")


def well():
    s = Paint(60, 56, 61)
    in_ = (s.xs > 6) & (s.xs < 54) & (s.ys > 14)
    boards(s, in_, 11, "log", 61, 2, shade=0.0)
    s.z += in_ * (np.sin((s.ys - 14) % 11 / 11 * np.pi) * 1.6)
    for x in (4, 50):
        for y in range(14, 56, 11):
            s.oval(x + 3, y + 5.5, 5, 5.4, 5, "log", 0.06, 1.4)
    s.box(2, 10, 34, 14, 7, "wood", 0.1)  # Half of its lid.
    s.moss(0.6, 7, 1.0)
    pack(s.image(0.4, 0.15, rim=0.95), "vl_well")
    s = Paint(30, 126, 62)
    s.line(15, 126, 15, 20, 5, 2, "log", -0.02, 3.6)
    s.line(15, 34, 6, 2, 3, 3, "log", 0.02, 2.2)
    s.line(15, 34, 24, 2, 3, 3, "log", 0.06, 2.2)
    s.moss(0.4, 5, 1.0)
    pack(s.image(0.4, 0.15, rim=0.95), "vl_crane_post")
    s = Paint(200, 22, 63)  # The long arm. Its thick end is weighed down with stones.
    s.line(6, 11, 194, 9, 4.6, 2, "log", 0.02, 2.4)
    for x, r_ in ((10, 6), (20, 7.4), (31, 5.6)):
        s.oval(x, 12, r_, r_, 5, "stone", 0.0, 3)
    s.line(5, 6, 34, 17, 1, 9, "straw", 0.06)
    s.line(5, 17, 34, 6, 1, 9, "straw", 0.06)
    s.moss(0.3, 5)
    pack(s.image(0.42, 0.15, rim=0.9), "vl_crane_arm")
    s = Paint(20, 24, 64)
    s.put((np.abs(s.xs - 10) < 8 - (s.ys - 8) * 0.14) & (s.ys > 8), 4 - np.abs(s.xs - 10) * 0.1, "wood", 0.0)
    for y in (11, 18):
        s.box(2, y, 18, y + 2, 5, "iron", 0.1)
    for k in range(9):
        a = math.pi * k / 8
        s.oval(10 + math.cos(a) * 7.4, 9 - math.sin(a) * 8, 0.9, 0.9, 5, "iron", 0.1, 0.4)
    pack(s.image(0.42, 0.15, rim=0.9), "vl_bucket")


# --------------------------------------------------------------------------- the church
def tower():
    """It lies in the water with its onion under. Painted along its own axis: u runs from the top of the tower to its foot, v across."""
    (ax, ah), (bx, bh) = TOWER
    x0, y0 = ax - 110, W - bh - 40
    s = Paint(bx - x0 + 8, W + BELOW - y0, 71)
    s.sea = W - y0
    px, py = ax - x0, W - ah - y0
    long = math.hypot(bx - ax, bh - ah)
    cx, sx = (bx - ax) / long, (bh - ah) / long
    u = (s.xs - px) * cx - (s.ys - py) * sx  # 0 at a, growing uphill.
    v = (s.xs - px) * sx + (s.ys - py) * cx  # 0 on the side you walk on, growing down.
    V = 66
    r = np.random.default_rng(5)
    shaft = (u > 74) & (v > 0) & (v < V) & (u < long + 60)
    k = np.floor(v / 11).astype(int)
    tone = r.uniform(-0.1, 0.1, 40)
    s.put(shaft, 2 + np.sin(v / V * np.pi) * 4 + np.where(v % 11 < 1, -1.2, 0), "white", -0.16, 0.4)
    s.s += shaft * tone[k % 40]
    f = noise(s.w, s.h, 30, 12, 9, 4)
    peel = shaft & (f > 0.52)
    s.m = np.where(peel, ID["log"], s.m)
    s.s -= peel * 0.03
    s.s -= shaft * np.clip(v / V - 0.35, 0, 1) * 0.3
    s.s -= (shaft & (np.abs((u + 9) % 46) < 1)) * 0.12
    for a in (0, 1):  # Two windows that look at the sky and at the bottom of the water now.
        cu = 150 + a * 92
        win = (np.abs(u - cu) < 17 - np.clip(20 - v, 0, 20) ** 2 * 0.02) & (v > 14) & (v < 52)
        s.put((np.abs(u - cu) < 21) & (v > 10) & (v < 56), 7, "blue", 0.02)
        s.put(win, 1, "dark", 0.05)
        for q in range(4):
            s.put(win & (np.abs(u - cu + 12 - q * 8) < 1.6), 4, "blue", 0.05)
    bell = (u > 14) & (u <= 78) & (v > -6) & (v < V + 6)  # The open part where the bell hung.
    s.put(bell, 1, "dark", 0.1)
    for q in (18, 44, 70):
        s.put(bell & (np.abs(u - q) < 4), 6, "white", -0.08)
    s.put(bell & (v < 2), 7, "white", 0.02)
    s.put(bell & (v > V - 2), 6, "white", -0.2)
    s.put(bell & (u > 40) & (v > 26) & (v < 32), 5, "log", 0.0)
    for q in (10, 78):  # Cornices.
        s.put((np.abs(u - q) < 5) & (v > -5 if q == 10 else v > -2) & (v < V + 9), 8, "blue", 0.04)
    eight = (u > -16) & (u <= 8)
    half = V / 2 + (u - 8) * 0.8
    s.put(eight & (np.abs(v - V / 2) < half), 5, "shingle", 0.0)
    w = -16 - u  # The onion.
    fat = 14 + 16 * np.sin(np.clip(w / 34, 0, 1) * np.pi * 0.92) ** 0.8 - np.clip(w - 22, 0, 40) * 0.5
    onion = (w >= 0) & (w < 52) & (np.abs(v - V / 2) < np.maximum(1.2, fat))
    s.put(onion, 6 + np.cos((v - V / 2) / 32 * 1.4) * 5, "blue", 0.05, 0.3)
    s.s += onion * (((np.abs((w + np.abs(v - V / 2) * 0.5) % 9) < 1.2)) * -0.12)
    s.put((w >= 52) & (w < 84) & (np.abs(v - V / 2) < 1.4), 6, "straw", 0.1)
    s.put((np.abs(w - 70) < 1.4) & (np.abs(v - V / 2) < 9), 6, "straw", 0.1)
    s.put((np.abs(w - 62 - (v - V / 2) * 0.4) < 1.2) & (np.abs(v - V / 2) < 6), 6, "straw", 0.05)
    s.s -= (s.a > 0) * (v > 0) * np.clip((V - v) < 8, 0, 1) * 0.06
    torn = (u > long - 6 + noise(s.w, s.h, 9, 7, 3, 2) * 50) & (s.xs > px + long * cx - 60)
    s.a = np.where(torn, 0, s.a)
    s.moss(0.72, 8)
    tide(s, s.sea, 6)
    pack(s.image(0.4, 0.13, rim=0.92, rim_right=0.3), "vl_tower")
    print("tower at", x0, y0, s.w, s.h)


def church():
    c = CHURCH
    top = c["top"] + 46
    s = Paint(c["w"] + 60, top + BELOW, 73)
    x0, x1 = 20, 20 + c["w"]
    sea, y0 = top, 46
    wall = (s.xs >= x0) & (s.xs < x1) & (s.ys >= y0)
    boards(s, wall, 12, "white", 73, 1.5, shade=-0.15, peel=0.42, under="log")
    s.z += wall * np.sin((s.ys % 12) / 12 * np.pi) * 0.8
    for x in (x0, x1 - 9):
        s.box(x, y0, x + 9, sea + BELOW, 4, "blue", -0.05)
        for y in np.arange(y0 + 12, sea + BELOW, 18):
            s.put((np.abs(s.xs - x - 4.5) + np.abs(s.ys - y) * 0.6) < 3.4, 3, "white", -0.1)
    s.box(x0 - 4, y0, x1 + 4, y0 + 5, 6, "wood", 0.08)
    s.box(x0 - 2, y0 + 5, x1 + 2, y0 + 12, 4, "blue", 0.0)
    s.put(wall & (s.ys >= y0 + 12) & (s.ys < y0 + 18 - np.abs((s.xs % 10) - 5)), 3.4, "white", 0.0)
    for cx in (x0 + 38, x0 + 84):  # Tall windows with round heads.
        y = y0 + 44
        q = np.hypot(s.xs - cx, np.minimum(0, s.ys - y))
        s.put((q < 17) & (s.ys < y + 74), 5, "blue", 0.05)
        pane = (q < 12) & (s.ys < y + 70)
        s.put(pane, 0, "glass", -0.12)
        refl = ((s.xs - cx) + (s.ys - y) * 0.6) % 60
        s.s += pane * ((refl < 12) * 0.26 + (np.abs(refl - 20) < 2) * 0.16)
        s.put(pane & (np.abs(s.xs - cx) < 1), 3, "white", -0.05)
        for q_ in range(0, 70, 16):
            s.put(pane & (np.abs(s.ys - y - q_) < 1), 3, "white", -0.05)
    for x, up in ((x0 + 1, 40), (x0 + 22, 22), (x0 + 47, 10), (x1 - 18, 28)):  # What is left standing of the tower.
        s.line(x + 4, y0 + 2, x + 4 + (up - 24) * 0.12, y0 - up, 3, 3, "log", 0.0, 2)
    s.line(x0 + 2, y0 - 16, x0 + 30, y0 - 10, 2, 4, "log", 0.0, 1.5)
    # A shelf of a window, and a little roof over the side door.
    s.box(x1, W * 0 + sea - 112, x1 + 32, sea - 107, 6, "white", 0.06)
    for k in (4, 24):
        s.line(x1, sea - 92, x1 + k, sea - 107, 1.4, 4, "blue", 0.0)
    s.streaks(50, 0.08, 70)
    s.moss(0.6, 9)
    tide(s, sea, 8)
    pack(s.image(0.38, 0.13, rim=0.9), "vl_church")
    p = Paint(66, 80, 74)  # The little roof over its side door.
    slope = 6 + (p.xs / 62) * 9
    p.put((p.xs < 62) & (p.ys > slope - 1) & (p.ys < slope + 6), 6, "shingle", 0.05)
    p.s -= ((p.xs % 9 < 1) & (p.a > 0)) * 0.12
    p.put((p.xs < 60) & (p.ys >= slope + 6) & (p.ys < slope + 11 + np.sin(p.xs * 0.6) * 1.5), 4, "blue", 0.05)
    p.box(52, 18, 57, 80, 3, "blue", -0.05)
    p.line(0, 40, 50, 20, 1.6, 3, "blue", -0.05)
    p.moss(0.6, 2)
    pack(p.image(0.4, 0.14, rim=0.92), "vl_porch")


def bells():
    s = Paint(30, 80, 81)  # A bell on a post, to call the boats home.
    s.box(12, 8, 17, 80, 3, "log", -0.02)
    s.line(14, 10, 26, 10, 2, 4, "log", 0.06)
    s.line(16, 22, 24, 11, 1.4, 3, "log", 0.0)
    s.line(4, 8, 27, 3, 2, 6, "shingle", 0.08)
    s.moss(0.4, 5, 1.0)
    pack(s.image(0.42, 0.14, rim=0.95), "vl_bell_post")
    for name, w, h_, seed in (("vl_bell", 13, 13, 82), ("vl_great_bell", 46, 48, 83)):
        s = Paint(w, h_, seed)
        q = s.ys / h_
        half = w * (0.24 + 0.1 * np.sin(np.clip(q * 1.3, 0, 1) * np.pi * 0.5) + 0.17 * np.clip(q - 0.5, 0, 1) ** 2 * 4 * 0.9)
        on = (np.abs(s.xs - w / 2 + 0.5) < half) & (q > 0.1) & (q < 0.93)
        s.put(on, 3 + np.cos((s.xs - w / 2) / w * 3) * 3, "straw", 0.0)
        s.s -= (on & ((np.abs(q - 0.7) < 0.03) | (np.abs(q - 0.32) < 0.02))) * 0.2
        s.box(w / 2 - 2, 0, w / 2 + 1, h_ * 0.14, 3, "straw", -0.1)
        s.oval(w / 2 - 0.5, h_ * 0.94, max(1.2, w * 0.07), max(1.2, w * 0.07), 4, "iron", 0.0, 1)
        if w > 20:
            s.moss(0.5, 3, 1.0)
        pack(s.image(0.46, 0.16), name)


def hut():
    """A fisherman's hut on legs, with a net that was to be let down in the evening."""
    s = Paint(130, 220, 91)
    sea = 220 - BELOW  # Heights: the floor is at 36, the roof at 92.
    for x in (26, 58, 94):
        s.line(x, sea + BELOW, x + 2, sea - 34, 3, 2, "log", -0.1, 2.6)
    s.line(28, sea + 20, 94, sea - 28, 1.6, 2, "log", -0.12)
    s.line(94, sea + 20, 28, sea - 28, 1.6, 2, "log", -0.08)
    back = (s.xs > 32) & (s.xs < 92) & (s.ys > sea - 88) & (s.ys < sea - 36)
    boards(s, back, 8, "wood", 91, 1, True, -0.16, 0.08)
    s.cut(54, sea - 74, 74, sea - 58)
    for r_ in ((52, sea - 76, 76, sea - 74), (52, sea - 58, 76, sea - 55), (52, sea - 76, 54, sea - 55), (74, sea - 76, 76, sea - 55)):
        s.box(*r_, 3, "blue", 0.05)
    s.box(20, sea - 36, 106, sea - 31, 5, "wood", 0.06)
    s.box(20, sea - 31, 106, sea - 28, 3, "wood", -0.2)
    s.line(28, sea - 36, 28, sea - 88, 2, 4, "log", 0.02)
    s.line(98, sea - 36, 98, sea - 84, 2, 4, "log", 0.04)
    q = sea - 98 + np.abs(s.xs - 62) * 0.22
    r = np.random.default_rng(3)
    on = (np.abs(s.xs - 62) < 50) & (s.ys > q) & (s.ys < q + 8)
    s.put(on, 6 + (np.abs(s.xs - 62) % 9) / 9 * 2, "shingle", 0.02, 0.5)
    s.s -= (on & (s.ys > q + 4) & (s.ys < q + 5)) * 0.15
    s.put((np.abs(s.xs - 62) < 48) & (s.ys >= q + 8) & (s.ys < q + 11), 4, "blue", -0.02)
    for x, y in ((38, 80), (44, 74), (81, 78), (86, 70)):  # Floats, hung up in order of size.
        s.line(x, sea - 86, x, sea - y + 6, 0.7, 4, "straw", 0.0)
        s.oval(x, sea - y + 9, 3.4, 4, 5, "rust" if x < 60 else "blue", 0.12)
    s.moss(0.62, 9)
    pack(s.image(0.4, 0.14, rim=0.95), "vl_hut")


def sunk():
    """Only the roof is left, seen from its long side."""
    c = SUNK
    w = c["w"]
    s = Paint(w + 40, 120, 95)
    sea = 50
    top = sea - c["ridge"]
    lean = (s.ys - top) * 0.32
    on = (s.xs > 20 - lean) & (s.xs < 20 + w + lean) & (s.ys >= top) & (s.ys < 120)
    r = np.random.default_rng(8)
    row = ((s.ys - top) // 7).astype(int)
    k = ((s.xs + (row % 2) * 5) // 9).astype(int)
    s.put(on, 3 + ((s.ys - top) % 7) / 7 * 1.8 - ((s.xs + (row % 2) * 5) % 9 < 1) * 1.2, "shingle", 0.0, 0.4)
    s.s += on * r.uniform(-0.12, 0.1, (60, 80))[row % 60, k % 80]
    f = noise(s.w, s.h, 24, 14, 4, 3)
    gone = on & (f > 0.68) & (s.ys > top + 6)
    s.put(gone, 1, "wood", -0.2)
    s.s -= gone * ((s.ys % 7 < 2) * 0.16)
    s.box(17, top - 2, 23 + w, top + 3, 6, "wood", 0.08)
    s.moss(0.75, 5, 0.6)
    tide(s, sea, 5)
    pack(s.image(0.42, 0.14, rim=0.95), "vl_sunk")
    s = Paint(40, 70, 96)
    s.line_ = np.zeros_like(s.xs) + 100
    chimney(s, 20, 70, 62)
    s.moss(0.5, 5)
    pack(s.image(0.4, 0.14, rim=0.95), "vl_chimney")


# --------------------------------------------------------------------------- Number 4
def her():
    """She said that somebody has to feed the chickens. She sits where she can see who is coming."""
    s = Paint(96, 104, 101)
    fl = 100
    # The rocking chair.
    for d, sh in ((3, -0.18), (0, 0.02)):
        q = np.hypot(s.xs - 48 - d, s.ys + 32)
        s.put((np.abs(q - 130) < 2) & (np.abs(s.xs - 48) < 40) & (s.ys > 80), 4 - d, "wood", sh)
        s.line(28 + d, 64, 24 + d, 95, 1.8, 4 - d, "wood", sh)
        s.line(64 + d, 62, 68 + d, 95, 1.8, 4 - d, "wood", sh)
        s.line(64 + d, 66, 78 + d, 14, 2.0, 4 - d, "wood", sh)
        s.line(28 + d, 65, 66 + d, 63, 2.6, 5 - d, "wood", sh)
    for k in range(4):
        s.line(68 + k * 3, 52 - k * 11, 74 + k * 2.6, 52 - k * 11, 1.4, 3, "wood", 0.02)
    s.line(74, 12, 84, 14, 2.6, 6, "wood", 0.08)
    s.oval(76, 10, 2.6, 2.6, 6, "wood", 0.12)
    # Her skirt and her felt boots.
    s.line(60, 56, 34, 61, 9.5, 8, "blue", -0.12, 9)
    s.line(33, 60, 28, 88, 9, 8, "blue", -0.1, 10.5)
    for k in range(5):
        s.line(26 + k * 4, 62, 21 + k * 4.4, 94, 0.8, 11, "blue", -0.24)
    s.put((s.ys > 90) & (s.ys < 93) & (s.xs > 18) & (s.xs < 40), 12, "ochre", -0.05)
    for x in (18, 27):
        s.line(x + 6, 94, x, 96, 3.6, 9, "cloth", -0.12, 3.4)
        s.oval(x - 1, 96, 5, 3.6, 10, "cloth", -0.08)
    # Her body, her apron and the shawl she made herself. She was always cold up here.
    s.line(62, 54, 59, 38, 11, 9, "cloth", -0.1, 9)
    s.put((s.xs > 28) & (s.xs < 54) & (s.ys > 52 + (54 - s.xs) * 0.12) & (s.ys < 74 + (s.xs - 28) * 0.1) & (s.xs + s.ys * 0.1 < 60), 13, "white", -0.08)
    s.line(58, 37, 64, 56, 12, 11, "ochre", 0.0, 11)
    s.line(56, 36, 48, 48, 9.5, 12, "ochre", 0.03, 7)
    for k in range(10):
        x = 43 + k * 3.2
        y = 52 + min(k, 4) * 3.2 - max(0, k - 6) * 0.6
        s.line(x, y, x - 0.6, y + 6, 0.7, 13, "ochre", 0.12)
    for k in range(6):
        s.s -= (np.abs((s.xs - 50) * 0.5 + (s.ys - 34) - k * 6) < 0.8) * (s.m == ID["ochre"]) * 0.13
    # An arm, small bones, and the knitting.
    s.line(49, 51, 41, 54, 4.4, 15, "cloth", 0.04, 3.2)
    for k in range(4):
        s.line(38.5, 53 + k * 1.2, 33 - k * 0.3, 53.6 + k * 1.7, 0.8, 18, "bone", 0.06)
    s.put((s.xs > 24) & (s.xs < 37) & (s.ys > 56 + np.sin(s.xs * 0.5)) & (s.ys < 76 + np.sin(s.xs * 0.8) * 1.6), 16, "white", 0.02)
    for y in (60, 65, 70):  # A child's scarf, half done.
        s.m = np.where((s.xs > 24) & (s.xs < 37) & (np.abs(s.ys - y) < 1.4) & (s.m == ID["white"]) & (s.z > 14), ID["blue"], s.m)
    s.s -= ((s.xs > 24) & (s.xs < 37) & (s.ys > 57) & (s.ys < 77) & ((s.xs + s.ys) % 3 < 1)) * 0.1
    s.line(22, 52, 42, 58, 0.8, 19, "iron", 0.3)
    s.line(24, 60, 42, 51, 0.8, 19, "iron", 0.3)
    # Her head has sunk forward a little, as if she had dropped a stitch. The scarf is tied under the chin.
    s.oval(47, 24, 6.4, 7.6, 12, "bone", -0.2)
    s.oval(44.6, 28.4, 3.6, 3.4, 12, "bone", -0.2)
    s.put(np.hypot((s.xs - 43.4) / 1.7, (s.ys - 23.6) / 1.3) < 1, 11, "bone", -0.42)
    q = ((s.xs - 52) / 10.6) ** 2 + ((s.ys - 20.5) / 11.5) ** 2
    fold = (s.xs > 50 + (s.ys - 26) * 0.5) & (s.xs < 63 + np.clip(s.ys - 24, 0, 9) * 0.35 - np.clip(s.ys - 33, 0, 9) * 1.6) & (s.ys >= 20) & (s.ys < 41)
    s.put(fold, 17 - (s.ys - 24) * 0.12, "white", -0.04)  # Its corner lies on her back.
    s.s -= (np.abs(s.ys - 30 - (s.xs - 56) * 0.5) < 0.8) * fold * 0.14
    s.s -= (np.abs(s.ys - 25 - (s.xs - 54) * 0.7) < 0.8) * fold * 0.12
    hair = (q < 1) & (s.xs > 46.4 - (s.ys - 17) * 0.34 + np.clip(s.ys - 24, 0, 20) * 0.7)
    s.put(hair, 16 + np.sqrt(np.clip(1 - q, 0, 1)) * 5, "white", 0.0)
    for x, y in ((50, 13), (56, 16), (52, 21), (59, 22), (56, 28), (60, 33), (46, 16)):
        s.m = np.where(np.hypot(s.xs - x, s.ys - y) < 1.2, ID["blue"], s.m)
    s.line(52, 31, 46, 34, 1.7, 18, "white", 0.0, 1.4)
    s.line(46, 34, 42, 38, 1.5, 18, "white", 0.06, 0.8)
    s.line(46.5, 34, 47, 40, 1.5, 18, "white", 0.0, 0.8)
    s.a = np.where(s.ys > fl, 0, s.a)
    pack(s.image(0.42, 0.15, rim=0.7, rim_right=0.4), "vl_her")
    s = Paint(40, 14, 102)
    r = random.Random(9)
    for k in range(26):  # Feathers, swept together.
        x = 20 + r.gauss(0, 6)
        y = 13 - max(0, 7 - abs(x - 20) * 0.6) * r.random()
        a = r.uniform(-0.7, 0.7)
        s.line(x - 4 * math.cos(a), y - 3 * math.sin(a), x + 4 * math.cos(a), y + 3 * math.sin(a), 1.2, 3 + k * 0.1, r.choice(["bone", "cloth", "wood", "bone"]), r.uniform(-0.1, 0.1), 0.5)
    pack(s.image(0.46, 0.15), "vl_feathers")
    s = Paint(34, 14, 103)  # A tin bowl. She filled it every morning.
    s.put((np.abs(s.xs - 17) < 13 - (s.ys - 5) * 0.5) & (s.ys > 5) & (s.ys < 13), 4, "iron", 0.02)
    s.box(3, 4, 31, 6, 6, "iron", 0.16)
    pack(s.image(0.44, 0.15, rim=0.7), "vl_bowl")


def loose_things():
    s = Paint(110, 34, 111)  # The table of the drowned room, upside down.
    for x in (14, 90):
        s.box(x, 0, x + 6, 16, 2, "wood", -0.04)
    s.box(0, 14, 110, 20, 4, "wood", 0.06)
    s.box(6, 20, 104, 25, 2, "wood", -0.14)
    s.moss(0.5, 3)
    pack(s.image(0.4, 0.15, rim=0.7), "vl_table")
    s = Paint(28, 22, 116)  # Crates for eels, with holes in them.
    s.box(0, 0, 28, 22, 3, "wood", 0.0)
    for y in (0, 7, 14):
        s.box(0, y, 28, y + 1, 4, "wood", 0.14)
        s.box(0, y + 6, 28, y + 7, 1, "dark", 0.0)
    for x in (1, 24):
        s.box(x, 0, x + 3, 22, 5, "wood", 0.04)
    s.moss(0.3, 6)
    pack(s.image(0.42, 0.15, rim=0.7), "vl_crate")
    s = Paint(40, 52, 112)
    s.box(6, 26, 34, 31, 5, "wood", 0.04)
    for x in (6, 29):
        s.box(x, 0 if x == 6 else 26, x + 4, 52, 4, "wood", 0.0)
    for y in (4, 13):
        s.box(8, y, 12, y + 5, 3, "wood", 0.04)
    s.box(6, 2, 12, 24, 3, "blue", 0.0)
    pack(s.image(0.42, 0.15, rim=0.7), "vl_chair")
    s = Paint(90, 14, 113)  # The part of the attic floor that gives way, in planks.
    r = random.Random(3)
    s.box(0, 0, 90, 4, 4, "wood", 0.08)
    s.box(0, 4, 90, 6, 1, "dark", 0)
    s.box(0, 6, 90, 13, 2.4, "wood", -0.14)
    for x in (22, 47, 66):
        for k in range(7):
            s.line(x + r.uniform(-3, 3), k * 2, x + r.uniform(-3, 3), k * 2 + 3, 0.9, 0.5, "dark", 0.0)
    pack(s.image(0.4, 0.15), "vl_floor")
    s = Paint(36, 44, 114)  # The wasps built it out of old newspapers.
    q = np.hypot((s.xs - 18) / 14, (s.ys - 21) / 20)
    on = q < 1 + np.sin(s.ys * 0.9) * 0.03
    s.put(on, 3 + np.sqrt(np.clip(1 - q * q, 0, 1)) * 5, "cloth", -0.02, 0.4)
    s.s += on * np.where(((s.ys + np.sin(s.xs * 0.4) * 2) % 6) < 1.4, -0.16, 0.03)
    s.m = np.where(on & (noise(36, 44, 12, 6, 4, 2)[:44, :36] > 0.56), ID["straw"], s.m)
    s.oval(18, 36, 4, 3, 1, "dark", -0.1, 0)
    s.box(12, 0, 25, 4, 3, "cloth", -0.1)
    pack(s.image(0.42, 0.15, rim=0.7), "vl_wasp_nest")
    s = Paint(64, 46, 115)  # Bindweed, over a hole that nobody should find.
    r = random.Random(12)
    for k in range(15):
        x = 4 + k * 4
        y = 0.0
        for j in range(r.randint(4, 9)):
            x2, y2 = x + r.uniform(-2.5, 2.5), y + 5
            s.line(x, y, x2, y2, 0.7, 2, "moss", -0.04)
            if r.random() < 0.75:
                s.oval(x2 + r.choice([-2, 2]), y2, 2.4, 1.7, 4, "moss", r.uniform(-0.05, 0.2), 1)
            x, y = x2, y2
    pack(s.image(0.42, 0.15), "vl_bindweed")


# --------------------------------------------------------------------------- far away
def edge(img, color, amount):
    """The sun stands behind all this and burns on every edge."""
    a = np.array(img).astype(float)
    on = a[..., 3] > 0
    lit = on & (~np.roll(on, 1, 0) | ~np.roll(on, -1, 1))
    a[lit, :3] = a[lit, :3] * (1 - amount) + np.array(rgb(color)) * amount
    return Image.fromarray(a.astype(np.uint8))


def misty(img, start, end, color, most):
    a = np.array(img).astype(float)
    h_, w = a.shape[:2]
    k = np.clip((np.arange(h_)[:, None] - start) / (end - start), 0, 1) ** 1.2 * most
    k = np.floor(k * 14 + bayer(h_, w) * 0.9) / 14
    a[..., :3] = a[..., :3] * (1 - k[..., None]) + np.array(rgb(color)) * k[..., None]
    return Image.fromarray(a.astype(np.uint8))


FAR_BASE = 290


def far_village():
    """The rest of the village, on the other side of what used to be the street."""
    w, h_ = 1920, 420
    base = FAR_BASE
    img = Image.new("RGBA", (w, h_))
    d = ImageDraw.Draw(img)
    r = random.Random(8)
    C, D, G = rgb("#2b4d53") + (255,), rgb("#1f3d45") + (255,), rgb("#e9bd74") + (255,)

    def cottage(x, wide, eaves, rise, lean=0, win=2):
        mid_ = x + wide / 2
        d.polygon([(x, base + 2), (x + lean, base - eaves), (x + wide + lean, base - eaves), (x + wide, base + 2)], fill=C)
        d.polygon([(x - 6 + lean, base - eaves + 2), (mid_ + lean, base - eaves - rise), (x + wide + 6 + lean, base - eaves + 2)], fill=C)
        d.line([(mid_ + lean, base - eaves - rise + 1), (mid_ + lean - 4, base - eaves - rise - 5)], fill=C)
        d.line([(mid_ + lean, base - eaves - rise + 1), (mid_ + lean + 4, base - eaves - rise - 5)], fill=C)
        for i in range(win):
            q = x + lean + wide * (i + 0.5) / win - 4
            d.rectangle([q, base - eaves + 8, q + 7, base - 2], fill=D)
            if r.random() < 0.4:
                d.line([(q + 1, base - eaves + 9), (q + 5, base - eaves + 9)], fill=G)
        d.rectangle([mid_ + lean - 3, base - eaves - rise * 0.55, mid_ + lean + 3, base - eaves - rise * 0.55 + 8], fill=D)

    def barn(x, wide, eaves, rise):
        d.polygon([(x, base + 2), (x, base - eaves), (x + 10, base - eaves - rise), (x + wide - 10, base - eaves - rise + 3), (x + wide, base - eaves), (x + wide, base + 2)], fill=C)
        for q in range(x + 14, x + wide - 10, 13):
            if r.random() < 0.6:
                d.rectangle([q, base - eaves - rise + 5, q + 6, base - eaves - rise + 11], fill=D)

    def pole(x, tall, lean):
        d.line([(x, base), (x + lean, base - tall)], fill=C, width=2)
        d.line([(x + lean - 7, base - tall + 5), (x + lean + 7, base - tall + 4)], fill=C)

    def sweep(x, up):
        d.line([(x, base), (x, base - 52)], fill=C, width=3)
        d.line([(x - 24, base - 52 + up * 0.45), (x + 46, base - 54 - up)], fill=C, width=2)
        d.line([(x + 46, base - 54 - up), (x + 46, base - 20 - up)], fill=C)

    def hay(x, s_):
        d.ellipse([x, base - s_ * 2, x + s_ * 1.7, base + s_ * 0.6], fill=C)
        d.rectangle([x, base - s_ * 0.7, x + s_ * 1.7, base], fill=C)
        d.line([(x + s_ * 0.85, base - s_ * 2 - 8), (x + s_ * 0.85, base - s_)], fill=C)

    # A chapel that is still standing, with three onions.
    x = 1130
    d.rectangle([x, base - 62, x + 74, base + 2], fill=C)
    d.polygon([(x - 5, base - 60), (x + 37, base - 84), (x + 79, base - 60)], fill=C)
    for q, tall, s_ in ((x + 37, 104, 11), (x + 12, 78, 7), (x + 62, 78, 7)):
        d.rectangle([q - s_ * 0.55, base - tall, q + s_ * 0.55, base - 58], fill=C)
        d.ellipse([q - s_, base - tall - s_ * 1.5, q + s_, base - tall + s_ * 0.5], fill=C)
        d.polygon([(q - s_ * 0.6, base - tall - s_ * 1.1), (q, base - tall - s_ * 2.7), (q + s_ * 0.6, base - tall - s_ * 1.1)], fill=C)
        d.line([(q, base - tall - s_ * 2.6), (q, base - tall - s_ * 3.6)], fill=C)
        d.line([(q - 3, base - tall - s_ * 3.2), (q + 3, base - tall - s_ * 3.2)], fill=C)
    for q in (x + 14, x + 36, x + 56):
        d.rectangle([q, base - 44, q + 5, base - 20], fill=D)
    for a in ((40, 84, 30, 40, 3, 3), (150, 60, 22, 30, -4, 2), (330, 96, 34, 46, 2, 3), (520, 64, 20, 34, 5, 2), (700, 88, 28, 42, -3, 3), (860, 58, 16, 30, 0, 2),
              (1262, 90, 30, 44, 3, 3), (1420, 70, 18, 36, -5, 2), (1620, 92, 32, 44, 2, 3), (1790, 62, 22, 32, 4, 2)):
        cottage(*a)
    barn(232, 78, 14, 24), barn(960, 104, 18, 30), barn(1510, 84, 10, 22)
    sweep(478, 22), sweep(1380, 14), hay(642, 22), hay(810, 17), hay(1735, 20)
    for x in range(20, 1920, 118):
        pole(x + r.randint(-12, 12), r.randint(64, 86), r.randint(-9, 9))
    for x, s_ in ((292, 26), (610, 30), (1076, 34), (1352, 24), (1572, 30), (1880, 28)):
        branch(d, x, base + 2, -math.pi / 2 + r.uniform(-0.14, 0.14), s_, 6, "#2b4d53", r, 7)
    for _ in range(520):
        x = r.gauss(r.choice([10, 140, 300, 460, 620, 800, 930, 1090, 1240, 1400, 1590, 1720, 1900]), 30) % w
        tall = r.randint(7, 26)
        lean = r.randint(-6, 7)
        d.line([(x, base + 2), (x + lean * 0.4, base - tall * 0.5), (x + lean, base - tall)], fill=C)
        if r.random() < 0.2:
            d.rectangle([x + lean - 1, base - tall, x + lean, base - tall + 4], fill=C)
    img = edge(img, "#d9b06c", 0.5)
    img = misty(img, base - 88, base + 8, "#d8a56a", 0.74)
    a = np.array(img)
    a[base:] = 0
    # Everything upside down in the water, shorter and broken into rows.
    ys, xs = np.mgrid[0:h_ - base, 0:w]
    n = noise(w, h_ - base, 60, 7, 3, 3)
    v = np.clip(ys / 100, 0, 1)
    v_ = v + (n - 0.5) * 0.4
    pal = np.array([rgb(c) for c in ("#f0c27c", "#e0ab6a", "#c08f5f", "#92795a", "#5d6a5c", "#385257", "#24424b")], float)
    idx = np.clip(np.floor(np.clip(v_ * 1.25, 0, 1) * 6 + bayer(h_ - base, w) * 0.9), 0, 6).astype(int)
    sea = pal[idx]
    src = np.clip(base - 1 - (ys * 1.5).astype(int), 0, h_ - 1)
    sx = (xs + np.round((n - 0.5) * (3 + ys * 0.3)).astype(int)) % w
    mirror = a[src, sx].astype(float)
    k = (mirror[..., 3:4] > 0) * 0.62
    sea = sea * (1 - k) + mirror[..., :3] * np.array([0.8, 0.82, 0.8]) * k
    a[base:, :, :3] = np.clip(sea, 0, 255)
    a[base:, :, 3] = 255
    a[base, :, :3] = rgb("#fbdc9c")
    pack(Image.fromarray(a.astype(np.uint8)), "bg_village", 48)


def fore():
    """What stands closest to you: fewer reeds than in the rest of the swamp, so the water stays free, and the
    poles that nets were hung on."""
    from make_art import reed
    w, h_ = 1280, 150
    img = Image.new("RGBA", (w, h_))
    d = ImageDraw.Draw(img)
    r = random.Random(71)
    ink = (8, 21, 28, 255)
    for cx, many in ((96, 13), (640, 9), (1130, 15)):
        for _ in range(many):
            x = r.gauss(cx, 22)
            tall, lean = r.randint(34, 104), r.randint(-26, 32)
            pts = [(x + lean * (i / 9) ** 2, h_ - tall * i / 9) for i in range(10)]
            for i in range(9):
                d.line([pts[i], pts[i + 1]], fill=ink, width=3 if i < 5 else 2)
            if r.random() < 0.34:
                tx, ty = pts[-1]
                d.rounded_rectangle([tx - 3, ty - 2, tx + 3, ty + 15], 3, fill=ink)
    for x, up, lean in ((356, 92, -5), (452, 78, 6)):  # Two poles with a net between them.
        d.line([(x, h_), (x + lean, h_ - up)], fill=ink, width=5)
    for k in range(13):
        f = k / 12
        x = 352 + f * 105
        y = h_ - 86 + f * 12 + math.sin(f * math.pi) * 22
        d.line([(x, y), (x + 5, h_)], fill=ink)
        if k < 12:
            for q in range(0, 80, 9):
                f2 = (k + 1) / 12
                y2 = h_ - 86 + f2 * 12 + math.sin(f2 * math.pi) * 22
                if y + q < h_:
                    d.line([(x, y + q), (352 + f2 * 105, y2 + q)], fill=ink, width=2 if q == 0 else 1)
    pack(img, "vl_fore")


if __name__ == "__main__":
    steps = [far_village, fore, her, loose_things, houses, boats, piers, turned_boat, shore_things, well, tower, church, bells, hut, sunk]
    for step in steps:
        if len(sys.argv) < 2 or step.__name__ in sys.argv[1:]:
            step()
            print("made", step.__name__)

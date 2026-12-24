"""Paints the last stop: the buses, the shelter, and everything that was left there.

Run from the project folder:  python3 tools/make_dog_art.py
Needs Pillow and numpy.

The Good Boy himself is not painted. He is a few plain shapes, drawn live in scripts/stop_dog_body.gd.
"""
import math
import random

import numpy as np
from PIL import Image, ImageDraw

from make_art import bayer, noise, rgb, save
from make_city_art import ID, thing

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
    for k in range(3):
        bus(k)
    stop()
    print("Wrote the last stop")

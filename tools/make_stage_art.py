"""Paints what BossStage and Fx need: clouds that can be lit, and one sheet with every effect.

Run from the project folder:  python3 tools/make_stage_art.py
Needs Pillow, numpy and scipy.

A cloud picture holds no colours. Red and green say which way the surface faces, blue how thick the
cloud is there. shaders/stage_clouds.gdshader lights it, so the same cloud can burn in the evening sun
and turn white for an instant when lightning strikes behind it.
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.spatial import cKDTree

from make_art import bayer, noise, rgb

OUT = os.path.join(os.path.dirname(__file__), "..", "art")
W = 1280


def save(a, name):
    Image.fromarray(a.astype(np.uint8)).save(os.path.join(OUT, name + ".png"))


# --------------------------------------------------------------------------- clouds
def pile(balls, w, h):
    """Balls of vapour seen from the front. The nearest one wins, so every bulge keeps its own edge.
    It wraps around sideways."""
    near = np.full((h, w), -1e9)
    nx, ny = np.zeros((h, w)), np.zeros((h, w))
    ys = np.arange(h)[:, None]
    for x, y, z, r in balls:
        x0, x1 = int(x - r) - 1, int(x + r) + 2
        y0, y1 = max(0, int(y - r) - 1), min(h, int(y + r) + 2)
        if y1 <= y0:
            continue
        xs = np.arange(x0, x1)
        dx, dy = (xs - x)[None, :] / r, (ys[y0:y1] - y) / r
        d2 = dx * dx + dy * dy
        on = d2 < 1.0
        up = np.where(on, z + r * np.sqrt(np.clip(1 - d2, 0, 1)), -1e9)
        cols = xs % w
        old = near[y0:y1][:, cols]
        win = up > old
        for grid, value in ((near, up), (nx, np.broadcast_to(dx, d2.shape)), (ny, np.broadcast_to(dy, d2.shape))):
            part = grid[y0:y1][:, cols]
            part[win] = value[win]
            grid[y0:y1, cols] = part
    return near, nx, ny


def billow(w, h, sizes, seed):
    """Bulges on bulges on bulges, like a cauliflower. Repeats sideways."""
    r = np.random.default_rng(seed)
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    bend = 7.0
    xs += (noise(w, h, 60, 40, seed + 1, 3) - 0.5) * bend * 4
    ys += (noise(w, h, 60, 40, seed + 2, 3) - 0.5) * bend * 4
    out = np.zeros((h, w))
    for size, amp in sizes:
        nx, ny = max(1, round(w / size)), int(h / size) + 5
        gx, gy = np.meshgrid(np.arange(nx), np.arange(-2, ny - 2))
        px = ((gx + r.uniform(0.05, 0.95, gx.shape)) * w / nx).ravel()
        py = ((gy + r.uniform(0.05, 0.95, gy.shape)) * size).ravel()
        tree = cKDTree(np.concatenate([np.stack([px + k * w, py], 1) for k in (-1, 0, 1)]))
        far = tree.query(np.stack([xs.ravel(), ys.ravel()], 1))[0].reshape(h, w) / size
        out += amp * np.sqrt(np.clip(1.0 - (far / 0.95) ** 2, 0, 1))  # Round bulges with sharp creases between them.
    return out


def cloud(body, w, h, name, sizes, soft=26.0, seed=1, round_off=5.0):
    """body is how far inside the cloud every pixel is, before the bulges are added."""
    deep = body + billow(w, h, sizes, seed) - sum(a for _, a in sizes) * 0.72
    mask = deep > 0
    mask = ndimage.binary_opening(np.concatenate([mask] * 3, 1), iterations=1)[:, w:2 * w]
    top = np.sqrt(np.clip(deep, 0, None) + 0.2) * round_off
    top = ndimage.gaussian_filter(top, 0.7, mode=("nearest", "wrap"))
    nx = -(np.roll(top, -1, 1) - np.roll(top, 1, 1)) * 0.5
    ny = -np.gradient(top, axis=0)
    long = np.sqrt(nx * nx + ny * ny + 0.55)
    wide = np.concatenate([mask] * 3, 1)
    thick = np.clip(ndimage.distance_transform_edt(wide)[:, w:2 * w] / soft, 0, 1)
    a = np.zeros((h, w, 4))
    a[..., 0] = (nx / long * 0.5 + 0.5) * 255
    a[..., 1] = (ny / long * 0.5 + 0.5) * 255
    a[..., 2] = thick * 255
    a[..., 3] = mask * 255
    save(a, name)


def around(xs, x):
    """Sideways distance on a picture that repeats."""
    return (xs - x + W / 2) % W - W / 2


def towers():
    """A wall of thunderheads on the horizon. Each is a column that boils over into an anvil."""
    h = 240
    ys, xs = np.mgrid[0:h, 0:W].astype(float)
    body = 30.0 - (h - ys) * 0.42 + (noise(W, h, 150, 400, 3, 2) - 0.5) * 60  # The bank they all stand in.
    for cx, tall, wide in ((90, 150, 50), (262, 92, 40), (420, 190, 62), (602, 120, 44), (776, 214, 74), (946, 112, 40), (1092, 172, 58), (1214, 100, 36)):
        up = np.clip((h - ys) / tall, 0, 1.3)
        lean = -up * up * wide * 0.4  # The high wind leans them over.
        half = wide * (1.12 - 0.3 * np.clip(up / 0.6, 0, 1) + 0.12 * np.sin(up * 11.0 + cx) + 0.62 * np.clip((up - 0.7) / 0.3, 0, 1) ** 1.3)
        side = half - np.abs(around(xs, cx + lean))
        roof = (tall - (h - ys)) * 0.9
        body = np.maximum(body, np.minimum(side, roof) * 0.62)
    body = ndimage.gaussian_filter(body, 5.0, mode=("nearest", "wrap"))
    cloud(body, W, h, "stage_towers", ((62, 24), (28, 14), (12, 4)), 30.0, 3)


def ceiling():
    """The underside of the storm: heavy sacks hanging from a dark roof."""
    h = 170
    ys, xs = np.mgrid[0:h, 0:W].astype(float)
    low = 74 + (noise(W, 1, 230, 1, 4, 3)[0] - 0.5) * 120
    body = (low - ys) * 0.55
    cloud(body, W, h, "stage_ceiling", ((80, 30), (38, 17), (15, 5)), 26.0, 11)


def scud():
    """Torn scraps that race along under the roof."""
    h = 120
    ys, xs = np.mgrid[0:h, 0:W].astype(float)
    body = np.full((h, W), -99.0)
    for cx, cy, long, tall in ((70, 66, 96, 15), (250, 34, 60, 10), (400, 82, 120, 17), (600, 46, 84, 12), (770, 88, 62, 11), (900, 36, 116, 16), (1070, 72, 78, 13), (1210, 50, 70, 11)):
        d = 1.0 - np.sqrt((around(xs, cx) / long) ** 2 + ((ys - cy + around(xs, cx) * 0.05) / tall) ** 2)
        body = np.maximum(body, d * tall)
    body += (noise(W, h, 40, 9, 31, 4) - 0.5) * 20
    cloud(body, W, h, "stage_scud", ((30, 7), (13, 5), (6, 3)), 11.0, 17, 4.0)


# --------------------------------------------------------------------------- the effects
# One 512 x 1024 sheet, so everything Fx draws is a single picture and a single draw call. scripts/fx.gd
# knows where each thing is. Greys are multiplied by a colour in the game: white stays the lightest.
SHEET = np.zeros((1024, 512, 4))


def put(a, x, y):
    h, w = a.shape[:2]
    SHEET[y:y + h, x:x + w] = a


def grey(value, mask, tones=(0.42, 0.6, 0.8, 1.0), dither=0.8):
    """Turns light from 0 to 1 into a few greys with dithering between them."""
    h, w = value.shape
    v = np.clip(value, 0, 1) * (len(tones) - 1)
    i = np.clip(np.floor(v + (bayer(h, w) - 0.5) * dither + 0.5).astype(int), 0, len(tones) - 1)
    a = np.zeros((h, w, 4))
    a[..., :3] = (np.array(tones)[i] * 255)[..., None]
    a[..., 3] = mask * 255
    return a


def shape(n, draw, over=6):
    """A mask drawn six times too big and shrunk, so thin points stay sharp."""
    big = Image.new("L", (n * over, n * over))
    draw(ImageDraw.Draw(big), over)
    return np.array(big.resize((n, n), Image.BOX)) / 255.0


def smoke():
    """Three puffs that swell, hollow out and fall apart. 8 frames of 32 px in rows 0, 1 and 2."""
    for kind in range(3):
        r = np.random.default_rng(40 + kind)
        lumps = [(r.normal(0, 0.42), r.normal(0, 0.34), r.uniform(-0.3, 0.3), r.uniform(0.3, 0.62)) for _ in range(11)]
        holes = noise(32, 32, 9, 9, 60 + kind, 3)
        for f in range(8):
            grow = [0.42, 0.66, 0.84, 0.95, 1.0, 1.0, 0.98, 0.94][f]
            gone = [0, 0, 0.0, 0.22, 0.36, 0.48, 0.58, 0.68][f]
            balls = [(16 + x * 13 * grow, 17 + y * 13 * grow - f * 0.3, z * 13, max(1.0, s * 12.5 * grow * (1.0 - 0.05 * f))) for x, y, z, s in lumps]
            near, nx, ny = pile([(x + 32, y, z, s) for x, y, z, s in balls], 96, 32)
            near, nx, ny = near[:, 32:64], nx[:, 32:64], ny[:, 32:64]
            mask = near > -1e8
            deep = ndimage.distance_transform_edt(np.pad(mask, 1))[1:-1, 1:-1]
            mask = mask & (holes + np.clip(deep / 9.0, 0, 0.35) > gone)
            light = 0.5 - ny * 0.5 + nx * 0.22
            put(grey(light, mask, (0.34, 0.52, 0.76, 1.0)), f * 32, kind * 32)


def dust():
    """The same, small: 3 puffs with 8 frames of 16 px, side by side."""
    for kind in range(3):
        r = np.random.default_rng(90 + kind)
        lumps = [(r.normal(0, 0.4), r.normal(0, 0.3), r.uniform(-0.3, 0.3), r.uniform(0.3, 0.6)) for _ in range(6)]
        for f in range(8):
            grow = [0.5, 0.8, 1.0, 1.0, 0.95, 0.85, 0.7, 0.5][f]
            near, nx, ny = pile([(8 + 32 + x * 6.4 * grow, 8.5 + y * 6.4 * grow - f * 0.25, z * 6, max(0.7, s * 6.2 * grow)) for x, y, z, s in lumps], 96, 16)
            near, nx, ny = near[:, 32:48], nx[:, 32:48], ny[:, 32:48]
            put(grey(0.55 - ny * 0.5 + nx * 0.2, near > -1e8, (0.5, 0.74, 1.0), 0.5), (kind * 8 + f) * 16, 352)


JETS = (((-0.3, 0.46, 3.0), (-0.14, 0.78, 4.6), (0.02, 1.0, 5.6), (0.15, 0.66, 4.2), (0.31, 0.4, 2.8)),
        ((-0.24, 0.62, 3.6), (-0.07, 1.0, 5.4), (0.1, 0.84, 4.6), (0.27, 0.54, 3.4), (0.4, 0.3, 2.4)))


def columns():
    """Water thrown up in a column, 48 x 96 px, 8 frames in two rows. A lower one uses only the top."""
    for kind in range(2):
        r = np.random.default_rng(120 + kind)
        rough = noise(96, 96, 7, 26, 130 + kind, 3)[:, :48]
        drops = [(r.uniform(-1, 1), r.uniform(0.3, 1.12), r.uniform(0, 6)) for _ in range(34)]
        for f in range(8):
            t = (f + 0.7) / 8.0
            top = [40, 72, 90, 95, 92, 80, 58, 32][f]
            a = np.zeros((96, 48, 4))
            for y in range(96):
                up = 95 - y
                g = up / top
                if g > 1.0:
                    continue
                for x in range(48):
                    best = 0.0
                    for jet, (lean, tall, wide) in enumerate(JETS[kind]):
                        q = up / (top * tall)
                        if q > 1.0:
                            continue
                        # Every jet bends outwards and ends in a heavy drop.
                        mid = 24 + lean * up * (0.35 + 0.95 * q) * (0.7 + 0.7 * t)
                        half = (wide * (1.0 - 0.8 * q ** 0.7) + (1.3 if q > 0.86 else 0.0)) * (0.66 + 0.8 * rough[(y + f * 7) % 96, x]) * (1.0 if t < 0.6 else 1.35 - t * 0.6)
                        off = (x - mid) / max(0.6, half)
                        if abs(off) < 1.0:
                            torn = rough[(y * 2 + f * 13) % 96, (x * 3) % 48]
                            if torn < (t - 0.42) * 1.15 * (0.5 + q):  # It breaks up into drops as it falls.
                                continue
                            best = max(best, 0.34 + 0.36 * off + 0.5 * (torn - 0.5) + 0.42 * q ** 2)
                    if best > 0.0:
                        tone = [0.42, 0.62, 0.84, 1.0][int(np.clip(best * 3 + (bayer(4, 4)[y % 4, x % 4] - 0.5) * 0.7 + 0.3, 0, 3))]
                        a[y, x] = (tone * 255,) * 3 + (255,)
            for side, h, late in drops:
                x = int(24 + side * (4 + 19 * t))
                y = int(95 - top * h + max(0.0, t - 0.4) ** 2 * 90)
                if 0 <= x < 48 and 0 <= y < 95 and late / 6 < t + 0.3:
                    a[y:y + 2, x] = 255
            put(a, f * 48, 512 + kind * 96)


def crown():
    """Water struck by something: a crown that opens and falls back. 8 frames of 32 px, row 3."""
    for f in range(8):
        t = (f + 0.6) / 8.0
        a = np.zeros((32, 32, 4))
        for k in range(9):
            side = (k - 4) / 4.0
            x = 16 + side * (3 + 11 * t)
            top = math.sin(math.pi * min(1.0, t * 1.12)) * (17 - 9 * abs(side)) * (0.8 + 0.2 * ((k * 7) % 3))
            for y in range(int(top)):
                g = y / max(1.0, top)
                px, py = int(round(x + side * y * 0.32)), 31 - y
                if 0 <= px < 32 and (t < 0.55 or (y + k) % 3):
                    tone = 1.0 if g > 0.62 else (0.8 if (k + y) % 2 else 0.6)
                    a[py, px] = (tone * 255,) * 3 + (255,)
                    if g < 0.4 and t < 0.6 and px + 1 < 32:
                        a[py, px + 1] = (0.6 * 255,) * 3 + (255,)
        put(a, f * 32, 96)


def spikes(n, points, seed, thin, inner):
    """An uneven star: long and short points around a small heart."""
    r = np.random.default_rng(seed)
    turn = r.uniform(0, 2 * math.pi)
    arms = [(turn + 2 * math.pi * (i + r.uniform(-0.28, 0.28)) / points, r.uniform(0.42, 1.0) if i % 2 else r.uniform(0.75, 1.0)) for i in range(points)]

    def draw(d, s, size=1.0, arms=arms):
        c = n * s / 2
        for a, l in arms:
            e = (c + math.cos(a) * l * c * size * 0.98, c + math.sin(a) * l * c * size * 0.98)
            w = thin * s * size
            d.polygon([(c - math.sin(a) * w, c + math.cos(a) * w), e, (c + math.sin(a) * w, c - math.cos(a) * w)], fill=255)
        d.ellipse([c - inner * s * size, c - inner * s * size, c + inner * s * size, c + inner * s * size], fill=255)
    return draw


def flashes():
    """The flash of a blow, 64 px: two shapes with 4 frames each, white inside and grey at the rim."""
    for kind, (points, thin, inner) in enumerate(((9, 3.4, 9), (6, 2.6, 5))):
        for f in range(4):
            size = [0.72, 1.0, 1.0, 0.96][f]
            hollow = [0.0, 0.0, 0.5, 0.82][f]
            big = spikes(64, points, 5 + kind, thin, inner)
            m = shape(64, lambda d, s: big(d, s, size)) > 0.4
            core = shape(64, lambda d, s: big(d, s, size * 0.62)) > 0.4
            gone = shape(64, lambda d, s: big(d, s, size * hollow)) > 0.4 if hollow else np.zeros((64, 64), bool)
            a = np.zeros((64, 64, 4))
            a[m, :3] = 0.72 * 255
            a[core, :3] = 255
            a[..., 3] = (m & ~gone) * 255
            put(a, kind * 256 + f * 64, 128)


def ink():
    """Splashes of something dark, 64 px: thrown to the right, 2 shapes with 4 frames. Lit on top."""
    for kind in range(2):
        r = np.random.default_rng(70 + kind)
        blobs = []
        for i in range(26):
            a = r.normal(0, 0.62)
            far = abs(r.normal(0, 0.55)) + 0.12
            blobs.append((a, far, r.uniform(1.2, 6.4) * max(0.25, 1.15 - far)))
        for f in range(4):
            go = [0.5, 0.85, 1.0, 1.06][f]
            thin = [1.0, 1.0, 0.8, 0.48][f]

            def draw(d, s):
                c = (14 * s, 32 * s)
                for a, far, rad in blobs:
                    e = (c[0] + math.cos(a) * far * 46 * go * s, c[1] + math.sin(a) * far * 46 * go * s + f * f * far * 0.7 * s)
                    q = rad * thin * s
                    d.ellipse([e[0] - q, e[1] - q, e[0] + q, e[1] + q], fill=255)
                    if f < 3:  # A thread still ties it to the wound.
                        w = max(1, int(q * 0.55))
                        k = 0.25 * f
                        d.line([(c[0] + (e[0] - c[0]) * k, c[1] + (e[1] - c[1]) * k), e], fill=255, width=w)
            m = shape(64, draw) > 0.42
            top = m & ~np.roll(m, 1, axis=0)
            a = np.zeros((64, 64, 4))
            a[m, :3] = 0.5 * 255
            a[top, :3] = 255
            a[..., 3] = m * 255
            put(a, kind * 256 + f * 64, 192)


def stars():
    """The star of a perfect parry, 64 px, 4 frames, and a small glint, 32 px, 4 frames below it."""
    for f in range(4):
        size, w = [0.7, 1.0, 1.0, 0.92][f], [5.0, 4.0, 2.4, 1.1][f]

        def draw(d, s, k=1.0):
            c = 32 * s
            for i in range(8):
                a = i * math.pi / 4
                l = (31 if i % 2 == 0 else 15) * size * s * k
                q = w * s * (1.0 if i % 2 == 0 else 0.7) * k
                d.polygon([(c - math.sin(a) * q, c + math.cos(a) * q), (c + math.cos(a) * l, c + math.sin(a) * l), (c + math.sin(a) * q, c - math.cos(a) * q)], fill=255)
        m, core = shape(64, draw) > 0.3, shape(64, lambda d, s: draw(d, s, 0.6)) > 0.3
        a = np.zeros((64, 64, 4))
        a[m, :3] = 0.76 * 255
        a[core, :3] = 255
        a[..., 3] = m * 255
        put(a, f * 64, 256)
        a = np.zeros((32, 32, 4))
        l = [5, 13, 11, 5][f]
        for k in range(-l, l + 1):
            for x, y in ((16 + k, 16), (16, 16 + k)):
                a[y, x] = (255, 255, 255, 255) if abs(k) < l * 0.6 else (190, 190, 190, 255)
        q = [1, 2, 1, 0][f]
        a[16 - q:17 + q, 16 - q:17 + q] = 255
        put(a, 256 + f * 32, 256)


def turning(name_y, n, draw, frames=8, tones=None):
    """A small loose thing seen from 8 sides."""
    for f in range(frames):
        a = np.zeros((n, n, 4))
        draw(a, f * math.pi / frames, n)
        put(a, f * n, name_y)


def feathers():
    def feather(a, turn, n):
        c, s = math.cos(turn), math.sin(turn)
        for y in range(n):
            for x in range(n):
                u, v = (x - 7.5) * c + (y - 7.5) * s, -(x - 7.5) * s + (y - 7.5) * c
                v += u * u * 0.03
                wide = 2.5 * math.sin(math.pi * min(1.0, max(0.0, (u + 6.8) / 13.2)) ** 0.8) if -6.8 < u < 6.4 else 0
                if u < -4.4:
                    wide = 0.55 if u > -7.6 else 0
                if abs(v) < wide:
                    a[y, x] = ((1.0 if v < -0.55 else (0.55 if abs(v) <= 0.55 else 0.78)) * 255,) * 3 + (255,)
    turning(320, 16, feather)

    def leaf(a, turn, n):
        c, s = math.cos(turn), math.sin(turn)
        for y in range(n):
            for x in range(n):
                u, v = (x - 3.5) * c + (y - 3.5) * s, -(x - 3.5) * s + (y - 3.5) * c
                if abs(v) < 1.7 * math.sqrt(max(0.0, 1 - (u / 3.9) ** 2)):
                    a[y, x] = ((1.0 if v < 0 else 0.62) * 255,) * 3 + (255,)
    turning(336, 8, leaf)

    def chip(a, turn, n):
        r = np.random.default_rng(3)
        for y in range(n):
            for x in range(n):
                q = math.atan2(y - 3.5, x - 3.5) - turn * 2
                if math.hypot(x - 3.5, y - 3.5) < 2.5 + 0.9 * math.sin(q * 3) + 0.5 * math.sin(q * 5 + 1):
                    a[y, x] = ((1.0 if y < 3 else (0.7 if y < 5 else 0.45)) * 255,) * 3 + (255,)
    turning(344, 8, chip)


def light():
    """A soft round light in dithered rings, 96 px, and one white corner for plain shapes."""
    n = 96
    ys, xs = np.mgrid[0:n, 0:n] - (n - 1) / 2
    v = np.clip(1 - np.hypot(xs, ys) / (n / 2), 0, 1) ** 1.6
    a = np.full((n, n, 4), 255.0)
    a[..., 3] = np.floor(v * 9 + bayer(n, n) * 0.95) / 9 * 255
    put(np.clip(a, 0, 255), 0, 384)
    SHEET[504:512, 504:512] = 255


# --------------------------------------------------------------------------- the girl
def girl():
    """The Good Boy remembers her as a shape and nothing more. 10 frames of 48 x 84 px, feet at y 82.

    0 a hand on his head   1 stay   2-5 walking away   6 kneeling, closing his collar   7 waving in the door
    8 holding her umbrella over somebody   9 the same from the front
    """
    n, w, h = 10, 48, 84
    k = 6
    out = Image.new("L", (w * n * k, h * k))
    d = ImageDraw.Draw(out)

    def at(f, x, y):
        return ((f * w + x) * k, y * k)

    def limb(f, pts, wide):
        q = [at(f, x, y) for x, y in pts]
        d.line(q, fill=255, width=int(wide * k), joint="curve")
        for x, y in q:
            r = wide * k / 2
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)

    def blob(f, x, y, rx, ry):
        a, b = at(f, x - rx, y - ry), at(f, x + rx, y + ry)
        d.ellipse([a[0], a[1], b[0], b[1]], fill=255)

    def head(f, x, y, front=False, look=0.0):
        blob(f, x, y, 6.0, 6.4)
        blob(f, x - (0 if front else 1.6), y + 0.8, 6.8, 6.6)  # Hair to her chin, and a fringe.
        if not front:
            limb(f, [(x + 4.8, y + 1.2 + look), (x + 5.9, y + 1.8 + look)], 1.5)  # A small nose.
        for side in ((-6.2, 6.2) if front else (-6.6,)):  # Plaits, tied at the end.
            limb(f, [(x + side, y + 4), (x + side * 1.12, y + 8.5)], 2.6)
            limb(f, [(x + side * 1.12, y + 10.5), (x + side * 1.16, y + 12.5)], 1.8)

    def coat(f, x, top, foot, lean=0.0, wide=8.6):
        d.polygon([at(f, x - 4.6 + lean, top), at(f, x + 4.6 + lean, top), at(f, x + wide, foot), at(f, x - wide, foot)], fill=255)
        blob(f, x + lean, top + 1.5, 4.8, 3.0)

    def legs(f, x, hip, a, b):
        for foot in (a, b):
            limb(f, [(x + (foot[0] - x) * 0.25, hip), foot], 2.8)
            limb(f, [(foot[0], foot[1] - 4), (foot[0], foot[1] - 0.6), (foot[0] + 2.4, foot[1] - 0.6)], 3.4)  # Boots.

    def bag(f, x, y):
        blob(f, x, y, 4.0, 6.4)

    def canopy(f, x, y, r):
        d.pieslice([*at(f, x - r, y - r * 0.72), *at(f, x + r, y + r * 0.72)], 180, 360, fill=255)
        for i in range(4):  # Points between the ribs.
            a = x - r + r * 0.5 * i
            d.pieslice([*at(f, a, y - 3.2), *at(f, a + r * 0.5, y + 2.4)], 180, 360, fill=0)
        limb(f, [(x, y - r * 0.72 - 3), (x, y - r * 0.72)], 1.2)

    head(0, 20, 40, look=1.0); coat(0, 20, 48, 68); legs(0, 20, 66, (17, 82), (23, 82)); bag(0, 12, 55); limb(0, [(22, 51), (30, 57), (38, 56)], 3.0)
    head(1, 18, 39); coat(1, 18, 47, 67); legs(1, 18, 65, (15, 82), (21, 82)); bag(1, 10, 54); limb(1, [(20, 50), (28, 50), (35, 47)], 3.0); limb(1, [(35, 47), (36, 42.5)], 3.4)
    for i in range(4):
        a = [7, 2.5, -6, -2][i]
        up = [0, 3.5, 0, 3.5][i]
        y = [0, -1, 0, -1][i]
        f = 2 + i
        head(f, 24, 39 + y, look=0.6); coat(f, 24, 47 + y, 67 + y, 0.8); bag(f, 16.5, 54 + y)
        legs(f, 24, 65 + y, (24 + a, 82 - (up if a > 0 and i == 1 else 0)), (24 - a, 82 - (up if i == 3 else 0)))
        limb(f, [(25, 50 + y), (25 - a * 0.7, 60 + y)], 2.8)
    head(6, 20, 50, look=1.4); coat(6, 17, 58, 77, 1.6, 9.5); limb(6, [(10, 76), (16, 81), (22, 81)], 4.4); limb(6, [(20, 74), (26, 74), (27, 81)], 3.6)
    limb(6, [(20, 61), (28, 65), (35, 62)], 3.0); limb(6, [(19, 62), (27, 68), (35, 65)], 3.0)
    head(7, 24, 39, True); coat(7, 24, 47, 67); legs(7, 24, 65, (21, 82), (26, 82)); limb(7, [(28, 50), (34, 45), (36, 36)], 3.0); blob(7, 36, 34, 2.3, 2.6); limb(7, [(20, 50), (17, 60)], 2.8)
    canopy(8, 28, 24, 18); limb(8, [(27, 11), (23, 57)], 1.4); head(8, 17, 39, look=1.2); coat(8, 17, 47, 67); legs(8, 17, 65, (14, 82), (20, 82)); limb(8, [(18, 50), (24, 54)], 3.0)
    canopy(9, 24, 26, 18); limb(9, [(28, 13), (28, 56)], 1.4); head(9, 23, 41, True); coat(9, 23, 49, 68); legs(9, 23, 66, (20, 82), (26, 82)); limb(9, [(26, 52), (28, 56)], 3.0); limb(9, [(19, 52), (17, 61)], 2.8)
    m = np.array(out.resize((w * n, h), Image.BOX)) > 118
    a = np.zeros((h, w * n, 4))
    a[..., :3] = 255
    a[..., 3] = m * 255
    save(a, "stage_girl")


if __name__ == "__main__":
    girl()
    for step in (towers, ceiling, scud, smoke, dust, columns, crown, flashes, ink, stars, feathers, light):
        step()
    save(SHEET, "fx_sheet")
    print("painted")

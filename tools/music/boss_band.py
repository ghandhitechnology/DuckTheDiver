"""The orchestra for the boss fights: a small sampler on top of orchestra.py.

    from boss_band import *
    s = Piece("heron_1", bpm=126, beats=4, bars=44)
    s.harmony(0, "Dm:4 Bb:3 C:1 Ebmaj7:4 A7:4")               # what the check compares every note with
    vl = s.part("violins")                                      # see BAND
    vl.sing(0, "A4:1 D5:2 E5:1 | F5:2.5 E5:.5 C5:1", (.4, .7))  # one bow after another, getting louder
    vl.short(16, "A4:.5 D5:.5", .6)                             # off the string
    vl.hold(20, "D4 F4 A4", 4, (.3, .6, .3))                    # together, swelling and fading
    s.save()

orchestra.py plays a sound set from start to end, so every note begins the same slow way. Here each
note is cut out of a long recorded tone instead, at another place every time. It gets its own bow
stroke or breath, it gets brighter and not only louder, and a section is several recordings that are
a little apart in time, pitch and place. That is most of the difference between a keyboard and an
orchestra.

Loudness is written from 0 to 1: .25 pp  .35 p  .45 mp  .55 mf  .7 f  .85 ff  1 fff. Two numbers go from
one to the other, more numbers are points along the way.

Needs what orchestra.py needs, and also fluid-soundfont-gm (apt). The first run records all tones, which
takes a few minutes and 1.3 GB in the folder BAND_CACHE; after that a loop takes about a minute.
    python3 tools/music/boss_heron.py heron_1      one piece, or all of them without a name
    python3 tools/music/boss_check.py heron_1      reads the score and lists what is wrong with it
Save a loop before the beginning or turn that leads into it.
"""
import hashlib
import itertools
import os
import re
import struct
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from scipy.signal import butter, lfilter, sosfilt, sosfiltfilt

import orchestra
from orchestra import NAMES, OUT, SOUNDS, SR, _var, hall, loudness, pitch

FLUID = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
CACHE = os.environ.get("BAND_CACHE", os.path.join(tempfile.gettempdir(), "last_migration_band"))
LONG = 4.6  # Seconds kept of every recorded tone.
RANGE_DB = 21.0  # From silence-ish to fff.


# --------------------------------------------------------------------------- recorded tones

def _record(font, bank, program, keys, vel, seconds, gap):
    """Every key once, one after another, as one mono recording."""
    channel = 9 if bank == 128 else 0
    data = bytearray(b"\x00\xff\x51\x03" + (500000).to_bytes(3, "big"))
    if channel == 0:
        data += bytes([0, 0xB0, 0, bank])
    data += bytes([0, 0xC0 | channel, program])
    wait = 0
    for k in keys:
        data += _var(wait) + bytes([0x90 | channel, k, vel])
        data += _var(int(seconds * 960)) + bytes([0x80 | channel, k, 0])
        wait = int(gap * 960)
    data += _var(960) + b"\xff\x2f\x00"
    midi = b"MThd" + struct.pack(">IHHH", 6, 0, 1, 480) + b"MTrk" + struct.pack(">I", len(data)) + bytes(data)
    return orchestra._render(midi).mean(1).astype(np.float32) if font == SOUNDS else _render_with(font, midi)


def _render_with(font, midi):
    was = orchestra.SOUNDS
    orchestra.SOUNDS = font
    try:
        return orchestra._render(midi).mean(1).astype(np.float32)
    finally:
        orchestra.SOUNDS = was


class Source:
    """One set of recordings, for example the first violins."""

    def __init__(self, bank, program, font=SOUNDS, near=0, cents=0.0, pan=0.0, late=0.0, gain=1.0, dyn=None, vel=108, struck=False):
        self.bank, self.program, self.font, self.near, self.cents = bank, program, font, near, cents
        self.pan, self.late, self.gain, self.dyn, self.vel, self.struck = pan, late, gain, dyn, vel, struck
        self.tape = None

    def load(self, low, high):
        self.low, self.high = max(0, low - 2), min(127, high + 2)
        seconds, gap = LONG, (1.9 if self.struck else 0.5)
        self.step = seconds + gap
        name = "%s_%d_%d_%d_%d_%d_%s.npy" % (os.path.basename(self.font)[:5], self.bank, self.program, self.low, self.high, self.vel, seconds)
        path = os.path.join(CACHE, name)
        if not os.path.exists(path):
            os.makedirs(CACHE, exist_ok=True)
            y = _record(self.font, self.bank, self.program, range(self.low, self.high + 1), self.vel, seconds, gap)
            np.save(path + ".tmp.npy", (y / max(1e-9, np.abs(y).max()) * 32000).astype(np.int16))
            os.replace(path + ".tmp.npy", path)
        self.tape = np.load(path, mmap_mode="r")

    def tone(self, key):
        """The recording of one key, in tune, always equally loud."""
        k = int(np.clip(key + self.near, self.low, self.high))
        at = int((k - self.low) * self.step * SR)
        x = np.array(self.tape[at:at + int((LONG + (1.7 if self.struck else 0.0)) * SR)], dtype=np.float64)
        want = 440.0 * 2 ** ((k - 69) / 12)
        off = _out_of_tune(x, want) if not self.struck else 0.0
        ratio = 2 ** ((key - k) / 12 + (self.cents - off) / 1200)
        if abs(ratio - 1) > 1e-5:
            x = np.interp(np.arange(0, len(x) - 1, ratio), np.arange(len(x)), x)
        seg = x[:int(0.45 * SR)] if self.struck else x[int(0.4 * SR):int(3.6 * SR)]
        z = sosfilt(butter(1, 45, "high", fs=SR, output="sos"), seg)
        z = z + 0.6 * sosfilt(butter(1, 1700, "high", fs=SR, output="sos"), z)
        return x * 0.1 / max(np.sqrt((z ** 2).mean()), 1e-7)


def _out_of_tune(x, f0):
    """In cents, from its first few overtones."""
    seg = x[int(0.6 * SR):int(3.4 * SR)]
    if len(seg) < SR:
        return 0.0
    n = 2 ** 18
    P = np.abs(np.fft.rfft(seg * np.hanning(len(seg)), n)) ** 2
    total = weight = 0.0
    for k in range(1, 6):
        a, b = (int(f0 * k * 2 ** (c / 1200) * n / SR) for c in (-45, 45))
        if b >= len(P) or b <= a + 1:
            continue
        w = P[a:b].sum()
        f = (P[a:b] * np.arange(a, b)).sum() / max(w, 1e-20) * SR / n
        total += w * 1200 * np.log2(f / (f0 * k))
        weight += w
    c = total / weight if weight else 0.0
    return c if abs(c) < 40 else 0.0


# --------------------------------------------------------------------------- the players

def _section(bank, program, fluid=None, near=1, wide=0.22):
    """Many players: the recording itself, its neighbour one key up, and another orchestra's."""
    out = [Source(bank, program, pan=-wide, gain=1.0), Source(bank, program, near=near, cents=5, pan=wide, late=0.012, gain=0.8)]
    if fluid is not None:
        out.append(Source(0, fluid, FLUID, cents=-5, late=0.007, gain=0.75))
    return out

# kind: how a note begins and ends. low, high: what the instrument can really play.
# split: where its bright half begins, in Hz. dark: how much of it is missing when it plays softly, in dB.
# drive: brass that starts to blare. eq: (Hz, dB, width) and so on. deep: how far back in the hall.
BAND = {
    "violins": dict(src=lambda: _section(20, 48, 48), kind="bow", low=55, high=100, split=1500, dark=13, level=0, pan=-0.45, deep=0.32, eq=[(320, -2, 1.0), (3200, 2, 0.8)]),
    "violins2": dict(src=lambda: _section(25, 48, 48), kind="bow", low=55, high=96, split=1400, dark=13, level=-0.5, pan=-0.15, deep=0.36, eq=[(320, -2, 1.0), (2800, 3, 0.8)]),
    "violas": dict(src=lambda: _section(30, 48, 48), kind="bow", low=48, high=88, split=1100, dark=12, level=-0.5, pan=0.2, deep=0.36, eq=[(280, -2, 1.0), (2300, 3, 0.8)]),
    "celli": dict(src=lambda: _section(40, 48, 48), kind="bow", low=36, high=79, split=800, dark=12, level=0.5, pan=0.42, deep=0.32, eq=[(230, -1.5, 1.0), (1900, 3.5, 0.8)]),
    "basses": dict(src=lambda: [Source(50, 48, pan=-0.1), Source(50, 48, near=1, cents=4, pan=0.1, late=0.01, gain=0.7)], kind="bow", low=24, high=58, split=500, dark=10, level=0.5, pan=0.3, deep=0.25, eq=[(1100, 4, 0.8)]),
    "violins_trem": dict(src=lambda: [Source(20, 44, pan=-0.2), Source(25, 44, pan=0.3, cents=4, late=0.01, gain=0.8)], kind="trem", low=55, high=100, split=1500, dark=11, level=-1, pan=-0.35, deep=0.4),
    "violas_trem": dict(src=lambda: [Source(30, 44, pan=-0.2), Source(30, 44, near=1, cents=4, pan=0.3, late=0.01, gain=0.8)], kind="trem", low=48, high=88, split=1100, dark=11, level=-1, pan=0.15, deep=0.4),
    "celli_trem": dict(src=lambda: [Source(40, 44, pan=-0.2), Source(40, 44, near=1, cents=4, pan=0.2, late=0.01, gain=0.8)], kind="trem", low=36, high=79, split=800, dark=11, level=-1, pan=0.4, deep=0.38),
    "basses_trem": dict(src=lambda: [Source(50, 44)], kind="trem", low=24, high=58, split=500, dark=10, level=-1, pan=0.3, deep=0.32),
    "violins_pizz": dict(src=lambda: [Source(20, 45, struck=True, pan=-0.2), Source(25, 45, struck=True, pan=0.2, late=0.008)], kind="pluck", low=55, high=93, split=900, dark=10, level=-1, pan=-0.35, deep=0.4),
    "violas_pizz": dict(src=lambda: [Source(30, 45, struck=True, pan=-0.2), Source(30, 45, near=1, struck=True, pan=0.2, late=0.008)], kind="pluck", low=48, high=84, split=800, dark=10, level=-1, pan=0.15, deep=0.38),
    "celli_pizz": dict(src=lambda: [Source(40, 45, struck=True, pan=-0.2), Source(40, 45, near=1, struck=True, pan=0.2, late=0.008)], kind="pluck", low=36, high=72, split=500, dark=9, level=0, pan=0.4, deep=0.32),
    "basses_pizz": dict(src=lambda: [Source(50, 45, struck=True)], kind="pluck", low=24, high=55, split=300, dark=8, level=1, pan=0.25, deep=0.25),
    "violin": dict(src=lambda: [Source(8, 40, gain=0.8), Source(0, 40, gain=0.6, late=0.004)], kind="solo", low=55, high=100, split=1600, dark=12, level=-4, pan=-0.22, deep=0.34, eq=[(3400, -2, 1.0)]),
    "cello": dict(src=lambda: [Source(0, 42)], kind="solo", low=36, high=81, split=900, dark=12, level=-3, pan=0.18, deep=0.3, eq=[(1800, 2, 0.8)]),
    "horns": dict(src=lambda: [Source(0, 60, pan=-0.2), Source(0, 60, FLUID, near=1, cents=4, pan=0.2, late=0.01, gain=0.8), Source(0, 60, near=-1, cents=-4, late=0.016, gain=0.7)], kind="brass", low=40, high=77, split=700, dark=16, level=1, pan=-0.3, deep=0.5, drive=2.2, eq=[(1700, 4, 0.7)]),
    "horn": dict(src=lambda: [Source(0, 60)], kind="brass", low=40, high=77, split=700, dark=14, level=-3, pan=-0.2, deep=0.5, drive=1.2),
    "trumpets": dict(src=lambda: [Source(0, 56, pan=-0.15), Source(0, 56, FLUID, near=1, cents=4, pan=0.15, late=0.009, gain=0.8)], kind="brass", low=54, high=84, split=1300, dark=14, level=-1, pan=0.2, deep=0.42, drive=1.6),
    "trombones": dict(src=lambda: [Source(0, 57, pan=-0.15), Source(0, 57, FLUID, near=1, cents=5, pan=0.15, late=0.01, gain=0.8)], kind="brass", low=38, high=72, split=700, dark=15, level=0, pan=0.35, deep=0.42, drive=2.2),
    "tuba": dict(src=lambda: [Source(0, 58)], kind="brass", low=24, high=60, split=350, dark=10, level=-1, pan=0.3, deep=0.38, drive=1.8, eq=[(900, 4, 0.8)]),
    "women": dict(src=lambda: [Source(0, 52, pan=-0.3, dyn=(0.2, 0.6)), Source(0, 52, FLUID, near=1, cents=6, pan=0.3, late=0.02, gain=0.85, dyn=(0.2, 0.6)), Source(0, 53, pan=0.0, cents=-3, late=0.01, gain=0.9, dyn=(1.0, 0.3))], kind="voice", low=55, high=84, split=1200, dark=10, level=0, pan=-0.1, deep=0.62, eq=[(700, 1.5, 0.8), (2900, 7, 0.7)]),
    "men": dict(src=lambda: [Source(0, 52, pan=-0.3, dyn=(0.2, 0.6)), Source(0, 52, FLUID, near=-1, cents=5, pan=0.3, late=0.02, gain=0.85, dyn=(0.2, 0.6)), Source(0, 53, pan=0.0, cents=-3, late=0.01, gain=0.7, dyn=(1.0, 0.3))], kind="voice", low=38, high=69, split=900, dark=10, level=0, pan=0.1, deep=0.62, eq=[(250, -2, 1.0), (2600, 6, 0.7)]),
    "flute": dict(src=lambda: [Source(0, 73)], kind="wind", low=60, high=96, split=1800, dark=9, level=-5, pan=-0.12, deep=0.42),
    "flutes": dict(src=lambda: [Source(0, 73, pan=-0.1), Source(0, 73, FLUID, near=1, cents=4, pan=0.15, late=0.01)], kind="wind", low=60, high=98, split=1800, dark=9, level=-4, pan=-0.12, deep=0.42),
    "piccolo": dict(src=lambda: [Source(0, 72)], kind="wind", low=74, high=108, split=3000, dark=8, level=-8, pan=-0.05, deep=0.42),
    "oboe": dict(src=lambda: [Source(0, 68)], kind="wind", low=58, high=89, split=1500, dark=9, level=-6, pan=0.08, deep=0.4),
    "english_horn": dict(src=lambda: [Source(0, 69)], kind="wind", low=52, high=81, split=1200, dark=9, level=-5, pan=0.1, deep=0.4),
    "clarinet": dict(src=lambda: [Source(0, 71)], kind="wind", low=50, high=91, split=1200, dark=11, level=-5, pan=-0.05, deep=0.4),
    "clarinets": dict(src=lambda: [Source(0, 71, pan=-0.1), Source(0, 71, FLUID, near=1, cents=4, pan=0.1, late=0.01)], kind="wind", low=50, high=91, split=1200, dark=11, level=-4, pan=-0.05, deep=0.4),
    "bassoons": dict(src=lambda: [Source(0, 70, pan=-0.1), Source(0, 70, FLUID, near=1, cents=4, pan=0.1, late=0.012)], kind="wind", low=34, high=72, split=600, dark=9, level=-4, pan=0.15, deep=0.38),
    "organ": dict(src=lambda: [Source(0, 19, pan=-0.3), Source(8, 19, pan=0.3, cents=3)], kind="organ", low=24, high=96, split=700, dark=8, level=-3, pan=0.0, deep=0.6),
    "accordion": dict(src=lambda: [Source(0, 21, pan=-0.1), Source(8, 21, pan=0.1)], kind="wind", low=48, high=88, split=1200, dark=6, level=-6, pan=0.1, deep=0.3),
    "piano": dict(src=lambda: [Source(0, 0, struck=True, vel=112, dyn=(0.0, 1.0)), Source(0, 0, struck=True, vel=60, dyn=(1.0, 0.2))], kind="key", low=21, high=108, split=1100, dark=9, level=-1, pan=-0.1, deep=0.35),
    "harp": dict(src=lambda: [Source(0, 46, struck=True)], kind="key", low=24, high=100, split=1000, dark=8, level=-2, pan=-0.5, deep=0.42, eq=[(2600, 3, 0.8)]),
    "celesta": dict(src=lambda: [Source(0, 8, struck=True)], kind="key", low=60, high=108, split=2000, dark=6, level=-7, pan=0.25, deep=0.5),
    "glockenspiel": dict(src=lambda: [Source(0, 9, struck=True)], kind="key", low=72, high=108, split=3000, dark=6, level=-9, pan=0.3, deep=0.5),
    "music_box": dict(src=lambda: [Source(0, 10, struck=True)], kind="key", low=60, high=100, split=2500, dark=6, level=-8, pan=0.0, deep=0.4),
    "bells": dict(src=lambda: [Source(0, 14, struck=True)], kind="key", low=48, high=84, split=1500, dark=6, level=-3, pan=0.35, deep=0.55),
    "timpani": dict(src=lambda: [Source(0, 47, struck=True)], kind="drum", low=36, high=58, split=280, dark=10, level=0, pan=0.05, deep=0.42, eq=[(420, 4, 0.8), (90, -2, 1.0)]),
    "taiko": dict(src=lambda: [Source(0, 116, struck=True), Source(0, 116, near=3, struck=True, late=0.006, gain=0.6)], kind="drum", low=28, high=55, split=160, dark=8, level=4, pan=0.0, deep=0.42, eq=[(36, -6, 1.0), (110, 4, 0.8), (300, 5, 0.7), (1500, 6, 0.7)]),
    "kit": dict(src=lambda: [Source(128, 48, struck=True)], kind="drum", low=35, high=60, split=1500, dark=9, level=1, pan=0.0, deep=0.45),
}
BASSDRUM, SNARE, CRASH, CRASH2, TAMTAM = 36, 38, 59, 57, 0

# How notes begin and end, in seconds: attack, release, where in the recording to start, an accent in dB
# and how long it lasts, how fast a short note dies away.
WAYS = {
    "bow": {
        "sing": dict(a=0.055, r=0.10, at=(0.30, 0.75)), "first": dict(a=0.06, r=0.10, at=(0.12, 0.3)),
        "short": dict(a=0.006, r=0.05, at=(0.35, 2.4), accent=5, fast=0.035, die=0.10, bite=0.55),
        "strong": dict(a=0.014, r=0.08, at=(0.3, 1.2), accent=4, fast=0.09, bite=0.4),
        "hold": dict(a=0.16, r=0.30, at=(0.15, 0.8)),
    },
    "trem": {"hold": dict(a=0.09, r=0.18, at=(0.2, 1.0)), "strong": dict(a=0.015, r=0.12, at=(0.2, 1.0), accent=4, fast=0.1)},
    "solo": {
        "sing": dict(a=0.075, r=0.13, at=(0.28, 0.42)), "first": dict(a=0.05, r=0.13, at=(0.06, 0.12)), "hold": dict(a=0.12, r=0.3, at=(0.1, 0.3)),
        "short": dict(a=0.008, r=0.06, at=(0.3, 1.5), accent=3, fast=0.05, die=0.14, bite=0.3), "strong": dict(a=0.02, r=0.1, at=(0.2, 0.4), accent=3, fast=0.1),
    },
    "brass": {
        "sing": dict(a=0.035, r=0.09, at=(0.07, 0.12)), "first": dict(a=0.004, r=0.09, at=(0.0, 0.0)), "hold": dict(a=0.12, r=0.25, at=(0.05, 0.2)),
        "short": dict(a=0.004, r=0.06, at=(0.0, 0.015), accent=3, fast=0.05, die=0.20), "strong": dict(a=0.004, r=0.09, at=(0.0, 0.0), accent=4, fast=0.09),
    },
    "voice": {"sing": dict(a=0.11, r=0.20, at=(0.25, 0.6)), "first": dict(a=0.10, r=0.22, at=(0.08, 0.2)), "hold": dict(a=0.24, r=0.45, at=(0.15, 0.6)), "strong": dict(a=0.05, r=0.2, at=(0.2, 0.4), accent=3, fast=0.12)},
    "wind": {"sing": dict(a=0.035, r=0.07, at=(0.08, 0.16)), "first": dict(a=0.004, r=0.08, at=(0.0, 0.0)), "hold": dict(a=0.1, r=0.2, at=(0.05, 0.3)), "short": dict(a=0.004, r=0.05, at=(0.0, 0.01), die=0.2), "strong": dict(a=0.004, r=0.08, at=(0.0, 0.0), accent=3, fast=0.08)},
    "organ": {"hold": dict(a=0.05, r=0.15, at=(0.1, 0.4))},
    "pluck": {"hold": dict(a=0.001, r=0.25, at=(0, 0))},
    "key": {"hold": dict(a=0.001, r=0.28, at=(0, 0))},
    "drum": {"hold": dict(a=0.001, r=0.5, at=(0, 0))},
}


def _curve(dyn, n):
    """Loudness over the length of something, as n points."""
    if isinstance(dyn, (int, float)):
        return np.full(n, float(dyn))
    if isinstance(dyn[0], (int, float)):
        return np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(dyn)), dyn)
    x, y = zip(*dyn)
    return np.interp(np.linspace(0, 1, n), np.array(x, float), np.array(y, float))


def words(text):
    """(names, beats, accent) for every word of a line. Beats may be fractions: C5:1/3."""
    out = []
    for word in text.replace("|", " ").split():
        what, _, beats = word.partition(":")
        hard = beats.endswith("!")
        beats = beats.rstrip("!") or "1"
        a, _, b = beats.partition("/")
        out.append((what, float(a) / float(b or 1), hard))
    return out


class Player:
    def __init__(self, piece, name, instrument, level, pan, stem, role):
        self.piece, self.name, self.stem, self.role = piece, name, stem, role
        self.b = BAND[instrument]
        self.kind = self.b["kind"]
        self.level = self.b["level"] + level
        self.pan = self.b["pan"] if pan is None else pan
        self.notes = []  # (beat, beats, key, loudness curve, way, seconds late)
        self.rng = np.random.default_rng(sum(map(ord, name)) + 11)
        self.sources = None

    # ----------------------------------------------------------------- writing

    def note(self, at, name, beats, dyn=0.6, way="hold", late=0.0):
        key = pitch(name)
        ways = WAYS[self.kind]
        self.notes.append((at, beats, key, dyn, way if way in ways else "hold", late))
        self.piece.log.append((self.name, self.role, at, beats, key, self.kind, way))
        return self

    def sing(self, at, text, dyn=0.6, shift=0, way="sing", shape=0.05, breathe=True):
        """A melody in long bows or breaths. Every note swells a little; after a rest it starts afresh."""
        ws = words(text)
        total = sum(w[1] for w in ws)
        fine = _curve(dyn, 400)
        now, fresh = 0.0, True
        for what, beats, hard in ws:
            if what == "_":
                fresh = True
            else:
                a, b = (float(np.interp((now + x) / total, np.linspace(0, 1, 400), fine)) for x in (0, beats))
                h = 0.12 if hard else 0.0
                bulge = shape * min(1.0, beats * 60 / self.piece.bpm / 0.7)
                d = (a + h, (a + b) / 2 + bulge + h * 0.4, b - bulge * 0.6)
                w = way if way != "sing" else ("strong" if hard else "first" if fresh and breathe else "sing")
                for n in what.split("+"):
                    self.note(at + now, pitch(n) + shift, beats, d, w)
                fresh = False
            now += beats
        return at + now

    def short(self, at, text, dyn=0.6, shift=0, push=0.12, length=1.0, way="short"):
        """Off the string, or tongued. Accents (!) are pushed."""
        ws = words(text)
        total = sum(w[1] for w in ws)
        fine = _curve(dyn, 400)
        now = 0.0
        for what, beats, hard in ws:
            if what != "_":
                d = float(np.interp(now / total, np.linspace(0, 1, 400), fine)) + (push if hard else 0.0) + self.rng.normal(0, 0.012)
                for n in what.split("+"):
                    self.note(at + now, pitch(n) + shift, beats * length, d, way)
            now += beats
        return at + now

    def hold(self, at, names, beats, dyn=0.5, way="hold", roll=0.0):
        for i, n in enumerate(names.split() if isinstance(names, str) else names):
            self.note(at + i * roll, n, beats - i * roll, dyn, way)
        return self

    def lines(self, at, voices, dyn=0.5, way="hold", over=0.0):
        """What lead() returns: several voices, each a list of (key, beats). Repeated notes are tied."""
        total = sum(b for _, b in voices[0])
        fine = _curve(dyn, 800)
        for v in voices:
            now = 0.0
            i = 0
            while i < len(v):
                key, beats = v[i]
                while i + 1 < len(v) and v[i + 1][0] == key and way in ("hold", "sing"):
                    i += 1
                    beats += v[i][1]
                if key is not None:
                    seg = np.interp(np.linspace(now, now + beats, 12) / total, np.linspace(0, 1, 800), fine)
                    self.note(at + now, key, beats + over, tuple(seg), way)
                now += beats
                i += 1
        return at + total

    def roll(self, at, name, beats, dyn=(0.3, 0.8), every=0.072):
        """Many small strokes that get louder: timpani, snare, bass drum."""
        sec = self.piece.time(at + beats) - self.piece.time(at)
        n = max(3, int(sec / every))
        curve = _curve(dyn, n + 1)
        for i in range(n):
            x = i / n
            self.notes.append((at + beats * x, beats / n * 2.5, pitch(name), float(curve[i]) - (0.05 if i % 2 else 0.0), "hold", self.rng.normal(0, 0.006)))
        self.piece.log.append((self.name, self.role, at, beats, pitch(name), self.kind, "roll"))
        return self

    def run(self, at, keys, beats, dyn=(0.4, 0.8), way="short"):
        """A fast scale. Players never land on exactly the same grid."""
        keys = [pitch(k) for k in (keys.split() if isinstance(keys, str) else keys)]
        c = _curve(dyn, len(keys))
        for i, k in enumerate(keys):
            self.note(at + beats * i / len(keys), k, beats / len(keys), float(c[i]), way)
        return self

    # ----------------------------------------------------------------- playing

    def render(self, size):
        """This part alone, dry, as (samples, 2)."""
        out = np.zeros((size, 2), np.float32)
        b = self.b
        if self.sources is None:
            keys = [n[2] for n in self.notes]
            self.sources = b["src"]()
            for s in self.sources:
                s.load(b["low"], b["high"])
        total = np.sqrt(sum(s.gain ** 2 for s in self.sources if not s.dyn or s.dyn[0] < 1.0))
        low = butter(2, b["split"], "low", fs=SR, output="sos")
        ready = {}
        for at, beats, key, dyn, way, late in sorted(self.notes, key=lambda n: n[2]):
            w = WAYS[self.kind][way]
            t0 = self.piece.time(at) + self.piece.lead + late
            seconds = max(0.03, self.piece.time(at + beats) + self.piece.lead + late - t0)
            for si, s in enumerate(self.sources):
                if (si, key) not in ready:
                    if len(ready) > 40:
                        ready.clear()
                    x = s.tone(key)
                    l = sosfiltfilt(low, x)
                    ready[(si, key)] = (l.astype(np.float32), (x - l).astype(np.float32))
                self._play(out, ready[(si, key)], s, w, t0, seconds, dyn, s.gain / total)
        for f, db, width in b.get("eq", []):
            out = _bell(out, f, db, width)
        return out * 10 ** (self.level / 20)

    def _play(self, out, tone, s, w, t0, seconds, dyn, gain):
        rng = self.rng
        start = t0 + s.late + rng.normal(0, 0.005) - w["a"] * 0.35
        struck = s.struck
        hold = seconds if not w.get("die") else min(seconds, w["die"] * 4)
        n = int((hold + w["r"]) * SR)
        from_ = 0 if struck else int(rng.uniform(*w["at"]) * SR)
        lo, hi = (_cut(x, from_, n, struck) for x in tone)
        n = len(lo)
        x = np.arange(n) / SR
        pts = 24 if isinstance(dyn, tuple) else 2
        d = np.interp(x, np.linspace(0, seconds, pts), _curve(dyn, pts)) if pts > 2 else np.full(n, float(dyn))
        gl = RANGE_DB * (d - 1)
        gh = gl + self.b["dark"] * (d - 0.85)
        if w.get("accent"):
            k = np.exp(-x / w["fast"])
            gl = gl + (w["accent"] * k - 1.0)
            gh = gh + (w["accent"] * 1.6 * k - 1.0)
        env = np.sin(np.clip(x / w["a"], 0, 1) * np.pi / 2) ** 2
        if w.get("die"):
            env = env * np.exp(-np.maximum(0, x - 0.03) / (w["die"] * (0.8 + 0.5 * float(d[0]))))
        off = np.clip((x - hold) / w["r"], 0, 1)
        env = env * (np.cos(off * np.pi / 2) ** 2)
        y = lo * 10 ** (gl / 20) + hi * 10 ** (gh / 20)
        if w.get("bite"):  # The hair of the bow catching the string.
            m = min(n, int(0.03 * SR))
            noise = np.diff(rng.normal(0, 1, m + 2), 2) * 0.02 * w["bite"]
            noise = lfilter([0.35], [1, -0.65], noise) * np.exp(-np.arange(m) / (0.006 * SR))
            y[:m] += noise * 10 ** ((RANGE_DB * 1.2 * (float(d[0]) - 1)) / 20)
        if self.b.get("drive"):
            e = self.b["drive"]
            y = np.tanh(y * e) / e * (1 + 0.10 * e)
        if s.dyn:  # Soft and loud singers are different singers.
            y = y * np.interp(d, (0.3, 0.75), s.dyn)
        y = y * env * gain
        i = int(start * SR)
        if i < 0:
            y, i = y[-i:], 0
        n = min(len(y), len(out) - i)
        if n <= 0:
            return
        angle = (np.clip(self.pan + s.pan, -1, 1) * 0.8 + 1) * np.pi / 4
        out[i:i + n, 0] += (y[:n] * np.cos(angle) * np.sqrt(2)).astype(np.float32)
        out[i:i + n, 1] += (y[:n] * np.sin(angle) * np.sqrt(2)).astype(np.float32)


def _cut(x, a, n, struck):
    if struck or a + n <= len(x):
        return x[a:a + n]
    # Longer than the recording: go back into its middle, without a step.
    lo, hi, f = int(1.0 * SR), int((LONG - 0.15) * SR), int(0.35 * SR)
    hi = min(hi, len(x))
    out = [x[a:hi].copy()]
    ramp = np.linspace(0, np.pi / 2, f, dtype=np.float32)
    have = hi - a
    while have < n:
        nxt = x[lo:hi].copy()
        nxt[:f] *= np.sin(ramp)
        last = out[-1]
        last[-f:] = last[-f:] * np.cos(ramp) + nxt[:f]
        out.append(nxt[f:])
        have += hi - lo - f
    return np.concatenate(out)[:n]


def _bell(y, f, db, width):
    a = 10 ** (db / 40)
    w = 2 * np.pi * f / SR
    al = np.sin(w) / 2 * width
    b_, a_ = np.array([1 + al * a, -2 * np.cos(w), 1 - al * a]), np.array([1 + al / a, -2 * np.cos(w), 1 - al / a])
    return lfilter(b_ / a_[0], a_ / a_[0], y, axis=0).astype(np.float32)


# --------------------------------------------------------------------------- harmony

QUALITY = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "dim": (0, 3, 6), "dim7": (0, 3, 6, 9), "m7b5": (0, 3, 6, 10),
           "sus4": (0, 5, 7), "7sus4": (0, 5, 7, 10), "sus2": (0, 2, 7), "6": (0, 4, 7, 9), "m6": (0, 3, 7, 9), "add9": (0, 2, 4, 7), "madd9": (0, 2, 3, 7), "7b9": (0, 1, 4, 7, 10), "9": (0, 2, 4, 7, 10),
           "maj9": (0, 2, 4, 7, 11), "m9": (0, 2, 3, 7, 10), "5": (0, 7), "aug": (0, 4, 8), "mmaj7": (0, 3, 7, 11), "maj7#11": (0, 4, 6, 7, 11)}


def chord(name):
    """(notes of the chord from its root up, the bass) as 0 to 11."""
    top, _, bass = name.partition("/")
    m = re.fullmatch(r"([A-G][#b]*)(.*)", top)
    tone = lambda n: (NAMES[n[0]] + n.count("#") - n.count("b", 1)) % 12
    root = tone(m[1])
    notes = [(root + q) % 12 for q in QUALITY[m[2]]]
    return notes, (tone(bass) if bass else root)


def progression(text):
    return [(w, b) for w, b, _ in words(text)]


def lead(text, ranges, against=(), start=None, top=None, spread=12):
    """Real voice leading for a row of chords. ranges: (low, high) for every voice from the bottom up.
    against: lines of (key, beats) that already exist (melody, bass), so no fifths or octaves run along with them.
    top: the highest voice, if it is already written, as a line. Returns the voices as lines of (key, beats)."""
    chords = progression(text)
    ranges = [tuple(pitch(x) for x in r) for r in ranges]
    now, options = 0.0, []
    outer = []
    for line in list(against):
        t, marks = 0.0, []
        for k, b in line:
            marks.append((t, t + b, k))
            t += b
        outer.append(marks)
    above = None
    if top:
        t, above = 0.0, []
        for k, b in top:
            above.append((t, t + b, k))
            t += b
    fixed = []
    for name, beats in chords:
        pcs, _ = chord(name)
        need = set(pcs) if len(pcs) <= 3 else set(pcs) - {pcs[2] if len(pcs) == 4 and pcs[2] - pcs[0] in (7, -5) else pcs[0]}
        cand = [[k for k in range(lo, hi + 1) if k % 12 in pcs] for lo, hi in ranges]
        if above:
            k = next((k for a, b, k in above if a <= now + 1e-6 < b), None)
            if k is not None:
                cand[-1] = [k]
        rows = []
        for v in itertools.product(*cand):
            if any(b <= a or b - a > spread for a, b in zip(v, v[1:])):
                continue
            got = {k % 12 for k in v}
            miss = len(need - got) if len(v) >= len(need) else 0
            rows.append((v, miss * 6 + 0.02 * abs(np.mean(v) - np.mean([np.mean(r) for r in ranges]))))
        if not rows:
            raise ValueError("no way to play " + name)
        options.append((np.array([r[0] for r in rows]), np.array([r[1] for r in rows])))
        fixed.append([next((k for a, b, k in m if a <= now + 1e-6 < b), None) for m in outer])
        now += beats
    cost, back = [], []
    v0, c0 = options[0]
    first = c0.copy()
    if start is not None:
        first = first + np.abs(v0 - np.array([pitch(x) for x in start])).sum(1)
    cost.append(first)
    for i in range(1, len(options)):
        (pv, _), (v, own) = options[i - 1], options[i]
        move = v[None, :, :] - pv[:, None, :]
        c = np.abs(move).sum(2) + (np.maximum(0, np.abs(move) - 4) * 1.5).sum(2)
        n = v.shape[1]
        everyone = [(pv[:, None, a], v[None, :, a]) for a in range(n)] + [(np.full((1, 1), p), np.full((1, 1), q)) for p, q in zip(fixed[i - 1], fixed[i]) if p is not None and q is not None]
        for a in range(len(everyone)):
            for b in range(a + 1, len(everyone)):
                (pa, qa), (pb, qb) = everyone[a], everyone[b]
                was, is_ = np.abs(pb - pa) % 12, np.abs(qb - qa) % 12
                c = c + 9.0 * ((was == is_) & ((is_ == 7) | (is_ == 0)) & (qa != pa) & (qb != pb))
        c = c + cost[-1][:, None] + own[None, :]
        back.append(c.argmin(0))
        cost.append(c.min(0))
    j = int(cost[-1].argmin())
    path = [j]
    for b in reversed(back):
        j = int(b[j])
        path.append(j)
    path.reverse()
    chosen = [options[i][0][p] for i, p in enumerate(path)]
    return [[(int(chosen[i][v]), chords[i][1]) for i in range(len(chords))] for v in range(len(ranges))]


def as_line(text, shift=0):
    return [(None if w == "_" else pitch(w.split("+")[-1]) + shift, b) for w, b, _ in words(text)]


def scale(low, high, notes):
    """Every key from low to high whose name is in notes ("D E F G A Bb C"), or down if low is above high."""
    pcs = {pitch(n + "4") % 12 for n in notes.split()}
    a, b = pitch(low), pitch(high)
    return [k for k in (range(a, b + 1) if a <= b else range(a, b - 1, -1)) if k % 12 in pcs]


# --------------------------------------------------------------------------- made here

def deep_hit(seconds=1.6, top=74, bottom=36, bend=0.09):
    """The weight under a very big drum. Felt more than heard."""
    x = np.arange(int(seconds * SR)) / SR
    f = bottom + (top - bottom) * np.exp(-x / bend)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-x / (seconds * 0.28)) * np.clip(x / 0.004, 0, 1)


_cymbals = {}

def cymbal(key=CRASH, seconds=3.0, rate=1.0, dark=None):
    """A crash. Played slower it is a tam-tam."""
    if key not in _cymbals:
        s = Source(128, 48, struck=True, vel=118)
        s.load(35, 60)
        at = int((key - s.low) * s.step * SR)
        _cymbals[key] = np.array(s.tape[at:at + int(4.6 * SR)], float)
    x = _cymbals[key]
    y = np.interp(np.arange(0, len(x) - 1, rate), np.arange(len(x)), x)[:int(seconds * SR)]
    if dark:
        y = sosfilt(butter(1, dark, "low", fs=SR, output="sos"), y)
    y = y / np.abs(y).max()
    y[-SR // 20:] *= np.linspace(1, 0, SR // 20)
    return y


def cymbal_roll(seconds, a=0.05, b=0.7, ring=1.6, seed=3):
    """Soft sticks on a hanging cymbal, from nothing to a wave that breaks."""
    rng = np.random.default_rng(seed)
    x = cymbal(CRASH, 3.2, 0.92)[int(0.05 * SR):]
    out = np.zeros(int((seconds + ring + 3.4) * SR))
    t = 0.0
    while t < seconds:
        g = a * (b / a) ** (t / seconds)
        hit = x * g * rng.uniform(0.8, 1.0)
        soft = sosfilt(butter(1, 900 + 9000 * (t / seconds) ** 1.5, "low", fs=SR, output="sos"), hit)
        soft[:300] *= np.linspace(0, 1, 300)
        i = int(t * SR)
        out[i:i + len(soft)] += soft * 0.35
        t += rng.uniform(0.045, 0.07)
    end = int(seconds * SR)
    out[end:] *= np.exp(-np.arange(len(out) - end) / (ring * 0.35 * SR))
    return out


# --------------------------------------------------------------------------- the piece

class Piece:
    def __init__(self, name, bpm, beats, bars=0, tempo=None):
        """tempo: (beat, bpm) points for a beginning or an ending that slows down or speeds up."""
        self.name, self.bpm, self.beats, self.bars = name, float(bpm), beats, bars
        self.players, self.sounds, self.log, self.chords = {}, [], [], []
        self.lead = 0.6
        self.sections = []
        self.fader = []  # (bar, dB): the hand of the sound engineer. Quiet music still has to be heard over a fight.
        self.map = None
        if tempo:
            x = np.linspace(0, tempo[-1][0] + 64, 8000)
            speed = np.interp(x, [p[0] for p in tempo], [p[1] for p in tempo])
            self.map = (x, np.concatenate([[0], np.cumsum((60 / speed[1:] + 60 / speed[:-1]) / 2 * np.diff(x))]))

    def time(self, beat):
        if self.map is None or beat < 0:
            return beat * 60.0 / (self.bpm if self.map is None else 60.0 / ((self.map[1][1]) / self.map[0][1]))
        return float(np.interp(beat, *self.map))

    def bar(self, n):
        """The beat where bar n begins, counted from 1."""
        return (n - 1) * self.beats

    def part(self, instrument, name=None, level=0.0, pan=None, stem="base", role="inner"):
        """stem "more" is the second file, which fades in when the fight gets hot. role is for the check:
        melody, counter, bass, inner, colour."""
        name = name or instrument
        if name not in self.players:
            self.players[name] = Player(self, name, instrument, level, pan, stem, role)
        return self.players[name]

    def sound(self, beat, samples, db=0.0, pan=0.0, deep=0.35, stem="base", name="sounds"):
        self.sounds.append((beat, samples, db, pan, deep, stem, name))

    def crash(self, beat, db=-15.0, seconds=3.2, key=CRASH, stem="base"):
        self.sound(beat, cymbal(key, seconds), db, 0.15, 0.4, stem, "cymbals")

    def swish(self, beat, beats, db=-17.0, stem="base", ring=0.9):
        """A cymbal roll that breaks exactly on beat + beats."""
        sec = self.time(beat + beats) - self.time(beat)
        self.sound(beat, cymbal_roll(sec, 0.03, 0.8, ring), db, -0.1, 0.4, stem, "cymbals")

    def boom(self, beat, db=-14.0, stem="base", seconds=1.8):
        self.sound(beat, deep_hit(seconds), db, 0.0, 0.15, stem, "deep")

    def tamtam(self, beat, db=-15.0, stem="base", seconds=4.5):
        self.sound(beat, cymbal(CRASH2, seconds, 0.42, 2600), db, 0.1, 0.5, stem, "cymbals")

    def harmony(self, at, text):
        for name, beats in progression(text):
            self.chords.append((at, at + beats, name))
            at += beats
        return at

    def section(self, name, first, last):
        self.sections.append((name, first, last))

    # ----------------------------------------------------------------- playing

    def play(self, stems=("base",), tail=5.0, only=None, report=False, bright=5600):
        end = max([self.time(n[0] + n[1]) for p in self.players.values() for n in p.notes] + [self.time(x[0]) + len(x[1]) / SR for x in self.sounds])
        size = int((end + self.lead + tail) * SR)
        out = {s: np.zeros((size, 2)) for s in stems}
        near = {s: np.zeros((size, 2)) for s in stems}
        far = {s: np.zeros((size, 2)) for s in stems}
        ps = [p for p in self.players.values() if p.notes and p.stem in stems and (not only or p.name in only)]
        rows = []

        def one(p):
            return p, p.render(size)
        with ThreadPoolExecutor(2) as pool:
            for p, y in pool.map(one, ps):
                deep = p.b["deep"]
                out[p.stem] += y * (1 - 0.5 * deep)
                (far if p.kind in ("voice", "brass", "drum", "organ") else near)[p.stem] += y * deep
                if report:
                    rows.append((p.name, self.loud_in_sections(y)))
                del y
        blows = {}
        for beat, x, db, pan, deep, stem, name in self.sounds:
            if stem not in stems or (only and name not in only):
                continue
            i = max(0, int((self.time(beat) + self.lead) * SR))
            angle = (pan + 1) * np.pi / 4
            y = np.outer(x, (np.cos(angle), np.sin(angle))) * np.sqrt(2) * 10 ** (db / 20)
            n = min(len(y), size - i)
            out[stem][i:i + n] += y[:n] * (1 - 0.5 * deep)
            far[stem][i:i + n] += y[:n] * deep
            if report:
                blows.setdefault(name, np.zeros((size, 2), np.float32))[i:i + n] += y[:n]
        rows += [(name, self.loud_in_sections(y)) for name, y in blows.items()]
        for s in stems:
            out[s] += hall(near[s], 2.3, bright)[:size] * 0.9 + hall(far[s], 3.6, bright * 0.8)[:size] * 1.1
        if report:
            self.balance(rows)
        if self.fader:
            x = np.interp(np.arange(0, size, 441), [(self.time(self.bar(b)) + self.lead) * SR for b, _ in self.fader], [d for _, d in self.fader])
            gain = 10 ** (np.interp(np.arange(size), np.arange(0, size, 441), x) / 20)[:, None]
            for s in stems:
                out[s] *= gain
        return out

    def loud_in_sections(self, y):
        row = []
        for _, a, b in self.sections or [("all", 1, self.bars or 1)]:
            p = y[int((self.time(self.bar(a)) + self.lead) * SR):int((self.time(self.bar(b + 1)) + self.lead) * SR)]
            row.append(loudness(p) if len(p) > SR and np.abs(p).max() > 1e-4 else -99)
        return row

    def balance(self, rows):
        """How loud every part is in every section, so a buried melody shows."""
        sec = self.sections or [("all", 1, self.bars or 1)]
        print("%-16s" % self.name + "".join("%9s" % s[0][:8] for s in sec))
        top = [10 * np.log10(sum(10 ** (r[1][i] / 10) for r in rows)) for i in range(len(sec))]
        for name, row in rows:
            print("%-16s" % name + "".join("%9s" % ("" if v < -90 else "%.0f" % (v - top[i])) for i, v in enumerate(row)))
        print("%-16s" % "together" + "".join("%9.1f" % v for v in top))

    def save(self, loop=True, loud=-17.0, end=None, quality=2.4, more=None, report=True, air=5.0, joint=None, into=None):
        """Loops go from beat 0 to the end of the last bar. Everything else plays once and rings out, or
        stops at beat `end`. more is the quality of the second file; both are mastered together, so they
        fit when the game mixes them. joint: the beat where the next piece starts, under the ringing. into: the
        name of that piece (save it first). Its first half second is mixed in, and scripts/music.gd fades over
        to the real one while both play the same notes."""
        stems = ("base", "more") if more is not None else ("base",)
        both = self.play(stems, report=report)
        a = int(self.lead * SR)
        for s in stems:
            y = both[s]
            if loop:
                n = int(round(self.time(self.bars * self.beats) * SR))
                z = y[a:a + n].copy()
                rest = y[a + n:]
                while len(rest):  # What still rings after the end belongs on top of the beginning,
                    z[:min(n, len(rest))] += rest[:n]
                    rest = rest[n:]
                z[-a:] += y[:a]  # and what starts early belongs at the end.
                both[s] = z
            else:
                z = y[max(0, a - int(0.03 * SR)):]
                if joint is not None or end is None:
                    quiet = np.abs(z).max(1) > np.abs(z).max() * 10 ** (-56 / 20)
                    z = z[:min(len(z), np.nonzero(quiet)[0][-1] + SR // 10)]
                if end is not None:
                    z = z[:int(self.time(end) * SR)]
                z = z.copy()
                z[-SR // 2:] *= np.linspace(1, 0, SR // 2)[:, None] ** 1.5
                z[:200] *= np.linspace(0, 1, 200)[:, None]
                both[s] = z
        n = len(both["base"])
        wrap = min(n, 4 * SR) if loop else 0
        for s in stems:
            y = both[s]
            if loop:
                y = np.concatenate([y[-wrap:], y, y[:min(n, SR)]])
            y = y + (10 ** (air / 20) - 1) * sosfilt(butter(1, 4200, "high", fs=SR, output="sos"), y, axis=0)
            y = sosfilt(butter(2, 30, "high", fs=SR, output="sos"), y, axis=0)
            # A hall full of players is warm: more body below the melody, less of the crowd around C5.
            both[s] = _bell(_bell(y, 190, 4.0, 1.5), 500, -3.0, 0.9)
        done = _master([both[s] for s in stems], loud)
        if into:
            done[0] = _join(done[0], self.time(joint) + 0.03, into)
        os.makedirs(OUT, exist_ok=True)
        for s, y in zip(stems, done):
            if loop:
                y = y[wrap:][:n]
            name = self.name + ("" if s == "base" else "_more")
            path = os.path.join(OUT, name + ".ogg")
            q = quality if s == "base" else more
            run = subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), path + ".tmp.ogg"], input=y.astype("<f4").tobytes(), capture_output=True)
            if run.returncode:
                raise RuntimeError(run.stderr.decode())
            os.replace(path + ".tmp.ogg", path)
            j = "" if joint is None else ', "joint": %.4f' % (self.time(joint) + 0.03)
            print('"%s": {"bpm": %g, "beats": %d, "loop": %s%s},  # %.1f s, %.0f KB, loudest %.1f dB' % (name, self.bpm, self.beats, "true" if loop else "false", j, len(y) / SR, os.path.getsize(path) / 1000, 20 * np.log10(np.abs(y).max())))


SHARED = (0.2, 0.5)  # The same numbers as in scripts/music.gd.

def _join(y, at, into):
    path = os.path.join(OUT, into + ".ogg")
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-t", "1", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    z = np.frombuffer(raw, "<f4").reshape(-1, 2)[:int(SHARED[1] * SR)]
    x = np.arange(len(z)) / SR
    i = int(round(at * SR))
    y = np.pad(y, ((0, max(0, i + len(z) - len(y))), (0, 0)))
    y[i:i + len(z)] += z * np.clip((SHARED[1] - x) / (SHARED[1] - SHARED[0]), 0, 1)[:, None]
    return _limit([y])[0]


def _master(ys, loud):
    """One limiter for all files that play together. The first one alone has the wanted loudness."""
    for _ in range(3):
        g = 10 ** ((loud - loudness(ys[0])) / 20)
        ys = _limit([y * g for y in ys])
    return [np.clip(y, -0.94, 0.94) for y in ys]


def _limit(ys):
    for which in ((0,), range(len(ys))):  # The first file alone may not clip, and neither may all together.
        peak = np.abs(sum(ys[i] for i in which)).max(1)
        k = 64  # In blocks: quick, and exact enough.
        m = np.append(peak, np.zeros(-len(peak) % k)).reshape(-1, k).max(1)
        need = np.minimum(1.0, 0.82 / np.maximum(m, 1e-9))
        ahead = np.minimum(need, np.append(need[1:], 1.0))
        ahead = np.minimum(ahead, np.append(ahead[2:], [1.0, 1.0]))
        gain, now, back = np.empty(len(ahead)), 1.0, 1 - np.exp(-k / (SR * 0.16))
        for i, v in enumerate(ahead):
            now = min(v, now + (1 - now) * back)
            gain[i] = now
        full = np.interp(np.arange(len(peak)), np.arange(len(gain)) * k + k / 2, gain)[:, None]
        ys = [y * full for y in ys]
    return ys

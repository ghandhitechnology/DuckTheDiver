"""The players for the world's music: what the scores called world_*.py share.

    from world_kit import *
    s = World(bpm=72, beats=3)
    v = s.part("viola", "viola", pan=0.2)       # see SOUNDS
    v.sing(0, "A3:3 | D4:2 E4:1 | F4:3")        # one long bow: notes run into each other
    v.dyn("0:pp 6:mp 9:ppp")                    # how loud, as in a printed score, from beat to beat
    s.check(chords)                             # lists clashes, notes nobody can play, and gaps
    s.save("quiet_mud", 120, loud=-20)

It stands on orchestra.py (the hall, the mastering) and adds what slow music needs:
- every bowed or blown note has its own beginning, end and tuning, so lines run together
- `dyn` changes the colour as well as the loudness: quiet strings are dark, loud ones bright
- sections are two or more recordings on top of each other, so they sound wide
- a second, much bigger hall for things that are far away
"""
import hashlib
import os
import struct
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from scipy.ndimage import uniform_filter1d
from scipy.signal import butter, sosfilt

from orchestra import OUT, SR, hall, loudness, master, pitch

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

MS = "/usr/share/sounds/sf3/MuseScore_General_Full.sf3"
FR = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
CLOCK = 60 / 0.62  # The radio's tempo: 48 beats are 29.76 s, once round the waltz.
CACHE = os.environ.get("WORLD_CACHE", "")  # A folder for finished takes, so that a second try is quick.

# Layers: font, bank, program, dB, cents. Then: attack and release in seconds, lowest and highest note,
# and how dark it gets when it is quiet (Hz, 0 for things that are struck).
SOUNDS = {
    "violins": ([(MS, 20, 49, 0, -3), (FR, 0, 49, -3, 4)], 0.22, 0.30, 55, 100, 1500),
    "violins2": ([(MS, 25, 49, 0, 3), (FR, 0, 48, -3, -5)], 0.22, 0.30, 55, 93, 1300),
    "violas": ([(MS, 30, 49, 0, 0), (FR, 0, 49, -4, 5)], 0.24, 0.32, 48, 88, 1100),
    "cellos": ([(MS, 40, 49, 0, -2), (FR, 0, 49, -4, 5)], 0.22, 0.34, 36, 76, 800),
    "basses": ([(MS, 50, 49, 0, 0), (MS, 0, 43, -7, 3)], 0.20, 0.36, 28, 60, 500),
    "tremolo": ([(MS, 20, 44, 0, 0), (MS, 30, 44, -3, 4)], 0.20, 0.30, 48, 96, 1300),
    "low_tremolo": ([(MS, 40, 44, 0, 0), (MS, 50, 44, -4, 0)], 0.25, 0.35, 28, 69, 600),
    "violin": ([(MS, 0, 40, 0, 0), (MS, 20, 49, -13, 4)], 0.16, 0.20, 55, 96, 1500),
    "viola": ([(MS, 0, 41, 0, 0), (MS, 30, 49, -13, 4)], 0.16, 0.22, 48, 84, 1100),
    "cello": ([(MS, 0, 42, 0, 0), (MS, 40, 49, -13, 4)], 0.14, 0.24, 36, 72, 800),
    "horns": ([(MS, 0, 60, 0, -3), (FR, 0, 60, -2, 5), (MS, 0, 57, -11, 0)], 0.10, 0.26, 41, 77, 600),
    "horn": ([(MS, 0, 60, 0, 0), (FR, 0, 60, -5, 3)], 0.10, 0.28, 41, 77, 600),
    "muted_trumpets": ([(MS, 0, 59, 0, -4), (FR, 0, 59, -2, 5)], 0.10, 0.24, 52, 84, 900),
    "trombones": ([(MS, 0, 57, 0, 0)], 0.10, 0.24, 40, 70, 600),
    "oboe": ([(MS, 0, 68, 0, 0)], 0.07, 0.14, 58, 91, 2200),
    "english_horn": ([(FR, 0, 69, 0, 0), (MS, 0, 69, -4, 3)], 0.08, 0.16, 52, 81, 1600),
    "clarinet": ([(MS, 0, 71, 0, 0)], 0.04, 0.10, 50, 91, 1600),
    "flute": ([(MS, 0, 73, 0, 0)], 0.06, 0.14, 60, 96, 2200),
    "bassoon": ([(MS, 0, 70, 0, 0)], 0.05, 0.14, 34, 72, 900),
    "aahs": ([(MS, 0, 52, 0, -6), (FR, 0, 52, -1, 7)], 0.40, 0.55, 43, 81, 1100),
    "oohs": ([(MS, 0, 53, 0, -5), (FR, 0, 53, -1, 6)], 0.45, 0.60, 43, 81, 800),
    "glass": ([(FR, 0, 92, 0, 0)], 0.60, 0.80, 48, 96, 1200),
    "piano": ([(MS, 8, 0, 0, 0)], 0, 0, 21, 108, 0),
    "bright_piano": ([(MS, 0, 0, 0, 0)], 0, 0, 21, 108, 0),
    "harp": ([(MS, 0, 46, 0, 0)], 0, 0, 24, 103, 0),
    "music_box": ([(FR, 0, 10, 0, 0), (MS, 0, 10, -5, 3)], 0, 0, 60, 98, 0),
    "celesta": ([(MS, 0, 8, 0, 0)], 0, 0, 60, 108, 0),
    "glockenspiel": ([(MS, 0, 9, 0, 0)], 0, 0, 72, 108, 0),
    "vibraphone": ([(MS, 0, 11, 0, 0)], 0, 0, 53, 89, 0),
    "bells": ([(MS, 8, 14, 0, 0), (MS, 0, 14, -4, 0)], 0, 0, 48, 84, 0),
    "pizz_high": ([(MS, 20, 45, 0, 0), (MS, 30, 45, -3, 4)], 0, 0, 48, 93, 0),
    "pizz_low": ([(MS, 40, 45, 0, 0), (MS, 50, 45, -5, 0)], 0, 0, 28, 69, 0),
    "timpani": ([(MS, 0, 47, 0, 0)], 0, 0, 38, 60, 0),
    "bass_drum": ([(MS, 8, 116, 0, 0)], 0, 0, 24, 60, 0),
}
# dB for the marks of a printed score.
MARKS = {"n": -60, "pppp": -32, "ppp": -25, "pp": -19, "p": -14, "mp": -10, "mf": -6, "f": -3, "ff": 0}

try:  # How far each recorded note is from being in tune, and from being as loud as its neighbours.
    from world_tuning import TUNING
except ImportError:
    TUNING = {}


def layer_id(layer):
    return "%s %d %d" % ("MS" if layer[0] == MS else "FR", layer[1], layer[2])


def notes(text):
    """"A4:.5 E5:2 _:1 C4+E4:3" as (start, [notes], beats, accent), and how many beats it is long."""
    at, out = 0.0, []
    for word in text.replace("|", " ").split():
        what, _, beats = word.partition(":")
        accent = beats.count("!") - beats.count("?")  # ! louder, ? softer
        beats = float(beats.rstrip("!?") or 1)
        if what != "_":
            out.append((at, [pitch(n) for n in what.split("+")], beats, accent))
        at += beats
    return out, at


def _var(n):
    out = [n & 0x7F]
    n >>= 7
    while n:
        out.append((n & 0x7F) | 0x80)
        n >>= 7
    return bytes(reversed(out))


class Player:
    """One player or section. All times are in beats, except attack and release."""

    def __init__(self, score, name, sound, gain, pan, near, far, low, high, width, loose, attack, release):
        layers, a, r, self.lowest, self.highest, self.dark = SOUNDS[sound]
        self.score, self.name, self.sound, self.layers = score, name, sound, layers
        self.gain, self.pan, self.near, self.far, self.low, self.high, self.width, self.loose = gain, pan, near, far, low, high, width, loose
        self.attack, self.release = a if attack is None else attack, r if release is None else release
        self.struck = SOUNDS[sound][1] == 0
        self.played = []  # (beat, beats, key, vel, attack, release, scoop)
        self.curve = []
        self.rng = np.random.default_rng(sum(ord(c) * (i + 3) for i, c in enumerate(name)))

    def note(self, at, name, beats, vel=70, attack=None, release=None, scoop=0.0):
        """scoop: cents it slides up from (or down from) in the first moment."""
        late = float(np.clip(self.rng.normal(0, self.loose), -2 * self.loose, 2 * self.loose)) / self.score.beat
        self.played.append((max(0.0, at + late), beats, pitch(name), float(np.clip(vel + self.rng.normal(0, 2.5), 5, 125)),
                            self.attack if attack is None else attack, self.release if release is None else release, scoop))
        return self

    def line(self, at, text, vel=70, touch=1.0, shift=0, roll=0.0):
        """Notes and chords one after another. touch below 1 plays them shorter. roll spreads a chord upwards."""
        got, long = notes(text)
        for start, keys, beats, accent in got:
            for i, k in enumerate(keys):
                self.note(at + start + i * roll, k + shift, max(0.1, beats * touch - i * roll), vel + accent * 14)
        return at + long

    def sing(self, at, text, vel=70, shift=0, over=0.05, first=1.6, last=2.0):
        """A melody in one breath: each note runs `over` seconds into the next, the first one starts
        slowly (attack x first) and the last one fades slowly (release x last)."""
        got, long = notes(text)
        for i, (start, keys, beats, accent) in enumerate(got):
            alone = i == 0 or got[i - 1][0] + got[i - 1][2] < start - 0.01
            end = i == len(got) - 1 or got[i + 1][0] > start + beats + 0.01
            step = 0 if alone else keys[0] - got[i - 1][1][0]
            again = not end and got[i + 1][1] == keys  # The same note twice needs a little air in between.
            for k in keys:
                self.note(at + start, k + shift, beats + (0 if end else -0.15 if again else over) / self.score.beat, vel + accent * 10,
                          self.attack * (first if alone else 1.0), self.release * last if end else min(0.14, self.release) if again else self.release,
                          -np.sign(step) * min(45, 9 * abs(step)) if not self.struck else 0.0)
        return at + long

    def slide(self, at, start, end, beats, vel=70, when=0.3, over=0.45):
        """One long note that slides from one pitch to another, the way a dog sings."""
        a, b = pitch(start), pitch(end)
        self.note(at, b, beats, vel, self.attack * 2, self.release * 3)
        self.played[-1] = self.played[-1][:6] + ((a - b, when, over),)
        return self

    def arp(self, at, text, step=0.5, vel=60, ring=3.0, shape=8):
        """Broken chords: "A2 E3 A3 C4 | ..." one note every `step` beats, each ringing for `ring` beats, but
        not into the next group, which is the next chord. The first of a group is a bit louder."""
        for group in text.split("|"):
            end = at + len(group.split()) * step
            for i, n in enumerate(group.split()):
                if n != "_":
                    self.note(at, n, min(ring, end - at + 0.15), vel + (shape if i == 0 else -shape * 0.4 * (i % 2)))
                at += step
        return at

    def roll(self, start, end, name, a=30, b=90, every=0.075):
        """A drum roll, from soft to loud."""
        n = max(2, int((end - start) * self.score.beat / every))
        for i in range(n):
            u = i / n
            self.note(start + (end - start) * u, name, 1.0, a + (b - a) * u ** 1.4 + (6 if i % 2 else 0))
        return self

    def dyn(self, text, shift=0.0):
        """"0:pp 12:mf 24:n": loudness at these beats, sliding in between. shift adds dB to all of it."""
        for word in text.replace("|", " ").split():
            at, mark = word.split(":")
            self.curve.append((float(at), MARKS[mark] + shift if mark in MARKS else float(mark)))
        return self

    # ------------------------------------------------------------------- playing

    def _midi(self, layer, seconds):
        """Every bowed note gets a channel of its own, for its beginning, end and tuning."""
        table = TUNING.get(layer_id(layer), {})
        rng = np.random.default_rng(len(self.name) * 77 + layer[2] * 3 + (0 if layer[0] == MS else 5))
        events, free = [], [0.0] * 16
        free[9] = 1e9
        for at, beats, key, vel, a, r, scoop in sorted(self.played, key=lambda e: e[:3]):
            start, end = seconds(at), seconds(at + beats)
            cents, level = table.get(key, (0, 0))
            if self.struck:
                ch = 0 if self.sound in ("piano", "bright_piano", "harp") else free.index(min(free))
                free[ch] = start
                v = int(np.clip(vel * 10 ** (-level * 0.6 / 40), 1, 127))
                events += [(start, 2, (0x90 | ch, key, v)), (end, 0, (0x80 | ch, key, 0))]
                if ch or self.sound not in ("piano", "bright_piano", "harp"):
                    events.append((start, 1, _bend(ch, layer[4] - cents)))
                continue
            ch = free.index(min(free))
            r = min(r, 1.4)
            free[ch] = end + r + 0.35
            start = max(0.0, start - min(0.15, 0.45 * a))  # A bow needs a moment to speak, so good players start early.
            top = 10 ** (np.clip(-level * 0.8, -9, 5) / 20) * 0.56  # leaves room to lift the weak notes
            t = np.arange(0, end - start + r + 0.02, 0.012)
            up = np.clip(t / max(a, 0.01), 0, 1)
            shape = (0.06 + 0.94 * (0.5 - 0.5 * np.cos(np.pi * up)) ** 0.8) * (0.93 + 0.07 * np.sin(np.pi * np.clip(t / max(end - start, 0.1), 0, 1)))
            down = np.clip((t - (end - start)) / r, 0, 1)
            shape *= (0.5 + 0.5 * np.cos(np.pi * down))
            drift = 2.5 * np.sin(2 * np.pi * rng.uniform(0.13, 0.4) * t + rng.uniform(0, 6)) + rng.normal(0, 2)
            if isinstance(scoop, tuple):
                far, when, over = scoop
                u = np.clip((t / (end - start) - when) / over, 0, 1)
                bend = 100 * far * (0.5 + 0.5 * np.cos(np.pi * u))
            else:
                bend = scoop * np.exp(-t / 0.055)
            bend = bend + drift + layer[4] - cents
            before = -1
            for x, g, c in zip(t, shape, bend):
                cc = int(np.clip(round(127 * np.sqrt(max(0.0, g * top))), 0, 127))
                if cc != before:
                    events.append((start + x, 1, (0xB0 | ch, 11, cc)))
                    before = cc
                events.append((start + x, 1, _bend(ch, c)))
            events += [(start, 2, (0x90 | ch, key, int(vel))), (end + r, 0, (0x80 | ch, key, 0))]
        data = bytearray(b"\x00\xff\x51\x03" + (500000).to_bytes(3, "big"))
        for ch in range(16):
            if ch != 9:
                data += bytes([0, 0xB0 | ch, 0, layer[1], 0, 0xC0 | ch, layer[2]])
                for cc, v in ((101, 0), (100, 0), (6, 12), (38, 0)):  # Slides may go an octave.
                    data += bytes([0, 0xB0 | ch, cc, v])
        now = 0
        for sec, _, what in sorted(events, key=lambda e: (e[0], e[1])):
            tick = max(now, int(round(sec * 960)))
            data += _var(tick - now) + bytes(what)
            now = tick
        data += _var(2400) + b"\xff\x2f\x00"
        return b"MThd" + struct.pack(">IHHH", 6, 0, 1, 480) + b"MTrk" + struct.pack(">I", len(data)) + bytes(data)

    def render(self, seconds, size):
        """All layers of this player, dry, as (samples, 2)."""
        out = np.zeros((size, 2), np.float32)
        for i, layer in enumerate(self.layers):
            y = take(self._midi(layer, seconds), layer[0]) * 10 ** ((layer[3] - TUNING.get("levels", {}).get(layer_id(layer), 0)) / 20) / (1 if self.struck else 0.56)
            late = int(SR * 0.011 * i)  # The second row of chairs sits a little further back.
            y = y[:size - late]
            if i % 2:
                y = y[:, ::-1]
            out[late:late + len(y)] += y
        if self.low:
            out = sosfilt(butter(2, self.low, "high", fs=SR, output="sos"), out, axis=0)
        if self.high:
            out = sosfilt(butter(2, self.high, "low", fs=SR, output="sos"), out, axis=0)
        if self.curve:
            pts = sorted(self.curve)
            x = np.array([seconds(b) for b, _ in pts])
            db = np.interp(np.arange(0, size + 256, 256) / SR, x, [d for _, d in pts])
            db = uniform_filter1d(db, 41, mode="nearest")  # No corners.
            db = np.interp(np.arange(size), np.arange(0, size + 256, 256), db)
            if self.dark:
                bright = (0.10 + 0.90 * np.clip((db + 30) / 27, 0, 1) ** 1.3)[:, None]
                low = sosfilt(butter(1, self.dark, "low", fs=SR, output="sos"), out, axis=0)
                rest = out - low
                mid = sosfilt(butter(1, self.dark * 2.6, "low", fs=SR, output="sos"), rest, axis=0)
                out = low + mid * bright ** 0.5 + (rest - mid) * bright
            out *= 10 ** (db / 20)[:, None]
        mid = out.mean(1, keepdims=True)
        side = (out - mid) * self.width
        angle = (self.pan + 1) * np.pi / 4
        return ((mid + side) * np.array([[np.cos(angle), np.sin(angle)]]) * np.sqrt(2) * 10 ** (self.gain / 20)).astype(np.float32)


def _bend(ch, cents):
    v = int(np.clip(round(8192 + cents / 1200 * 8192), 0, 16383))
    return (0xE0 | ch, v & 127, v >> 7)


def take(midi, font):
    """What FluidSynth makes of it, without any echo."""
    path = os.path.join(CACHE, hashlib.md5(midi + font.encode()).hexdigest() + ".npy") if CACHE else ""
    if path and os.path.exists(path):
        return np.load(path).astype(float)
    with tempfile.TemporaryDirectory() as d:
        song, raw = os.path.join(d, "a.mid"), os.path.join(d, "a.raw")
        with open(song, "wb") as f:
            f.write(midi)
        subprocess.run(["fluidsynth", "-ni", "-q", "-R", "0", "-C", "0", "-o", "synth.dynamic-sample-loading=1", "-o", "synth.polyphony=512", "-g", "0.6", "-r", str(SR),
                        "-T", "raw", "-O", "float", "-F", raw, font, song], check=True, capture_output=True)
        y = np.fromfile(raw, "<f4").reshape(-1, 2)
    if path:
        os.makedirs(CACHE, exist_ok=True)
        np.save(path, y)
    return y.astype(float)


class World:
    def __init__(self, bpm, beats=3, breathe=0.0, phrase=0):
        """breathe: seconds the players lean back in the middle of a phrase of `phrase` beats, and catch up at its end."""
        self.bpm, self.beats, self.beat = float(bpm), beats, 60.0 / bpm
        self.breathe, self.phrase = breathe, phrase
        self.paces = []
        self.parts = {}
        self.extra = []

    def pace(self, beat, bpm):
        """From this beat on it goes at another tempo."""
        self.paces.append((beat, 60.0 / bpm))
        return self

    def seconds(self, beat):
        if self.paces:
            sec, at, long = 0.0, 0.0, self.beat
            for start, new in self.paces:
                if beat <= start:
                    break
                sec, at, long = sec + (start - at) * long, start, new
            return sec + (beat - at) * long
        lean = self.breathe * np.sin(np.pi * (beat / self.phrase)) ** 2 if self.phrase else 0.0
        return beat * self.beat + float(lean)

    def bar(self, n, beat=1):
        """The beat at which bar n begins, counted from 1."""
        return (n - 1) * self.beats + beat - 1

    def part(self, name, sound, gain=0.0, pan=0.0, near=0.35, far=0.0, low=0, high=0, width=0.6, loose=0.012, attack=None, release=None):
        """near and far: how much of them comes back from the hall, and from the far end of the valley."""
        p = Player(self, name, sound, gain, pan, near, far, low, high, width, loose, attack, release)
        self.parts[name] = p
        return p

    def sound(self, beat, samples, gain=0.0, near=0.3, far=0.0, name="sound"):
        self.extra.append((beat, np.asarray(samples, float) * 10 ** (gain / 20), near, far, name))

    def play(self, beats, only=None, room=3.0, valley=6.0, bright=4600, report=False):
        """Everybody together, and 10 seconds for the last echo."""
        size = int(self.seconds(beats) * SR) + 10 * SR
        out, near, far = np.zeros((size, 2)), np.zeros((size, 2)), np.zeros((size, 2))
        playing = [p for n, p in self.parts.items() if p.played and not (only and n not in only)]
        with ThreadPoolExecutor(2) as pool:
            jobs = [pool.submit(p.render, self.seconds, size) for p in playing]
            for i, p in enumerate(playing):
                y = jobs[i].result()
                jobs[i] = None
                if report:
                    print("  %-14s %6.1f LUFS, loudest second %5.1f" % (p.name, loudness(y), _loudest(y)))
                out += y * _dry(p.near, p.far)
                near += y * p.near
                far += y * p.far
        for beat, y, n, f, name in self.extra:
            if only and name not in only:
                continue
            y = np.stack([y, y], 1) if y.ndim == 1 else y
            at = int(self.seconds(beat) * SR)
            y = y[:size - at]
            if report:
                print("  %-14s %6.1f LUFS" % (name, loudness(y)))
            out[at:at + len(y)] += y * _dry(n, f)
            near[at:at + len(y)] += y * n
            far[at:at + len(y)] += y * f
        wet = hall(near, room, bright)[:size] + np.roll(hall(far, valley, 2400)[:size], int(SR * 0.07), 0)
        return out + wet

    def save(self, name, beats, loud=-20.0, loop=True, quality=3, air=2.5, fade=0.0, **how):
        """beats: how long it is. What still rings after the end is laid over the beginning, so a loop has no seam."""
        y = self.play(beats, **how)
        n = int(round(self.seconds(beats) * SR))
        if loop:
            tail = y[n:]
            y = y[:n].copy()
            y[:min(n, len(tail))] += tail[:n]
            y = np.concatenate([y[-4 * SR:], y, y[:SR]])
        else:
            y = y[:n + int(fade * SR)]
            y[-int(max(fade, 0.3) * SR):] *= (0.5 + 0.5 * np.cos(np.linspace(0, np.pi, int(max(fade, 0.3) * SR))))[:, None]
        y = y + (10 ** (air / 20) - 1) * sosfilt(butter(1, 3200, "high", fs=SR, output="sos"), y, axis=0)
        y = sosfilt(butter(2, 13500, "low", fs=SR, output="sos"), y, axis=0)
        y = master(y, loud)
        if loop:
            y = y[4 * SR:][:n]
        path = os.path.join(os.environ.get("WORLD_OUT", OUT), name + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), path],
                       input=y.astype("<f4").tobytes(), check=True)
        print('"%s": {"bpm": %g, "beats": %d, "loop": %s},  # %.2f s, %.0f KB, loudest %.1f dB' % (name, self.bpm, self.beats, "true" if loop else "false",
              len(y) / SR, os.path.getsize(path) / 1000, 20 * np.log10(np.abs(y).max())))
        return y

    # ------------------------------------------------------------------- checking

    def check(self, chords, beats, others=(), quiet=False):
        """Goes through the score and prints what an ear would trip over. chords: one name per bar, or "Dm/G" for
        half a bar each. others: (beat, beats, key, name) of notes that sound in the world at the same time."""
        bad = 0
        sounding = [(a, a + b, k, p.name) for p in self.parts.values() if p.sound not in ("bass_drum",) for a, b, k, *_ in p.played] + [(a, a + b, k, n) for a, b, k, n in others]
        for p in self.parts.values():
            for a, b, k, *_ in p.played:
                if not p.lowest <= k <= p.highest:
                    print("  out of range: %s plays %s at beat %.1f" % (p.name, name_of(k), a))
                    bad += 1
        # Half steps between two notes that are held together for longer than half a beat, one line for each bar and
        # pair. "ninth" is the harsh way round (the upper note a half step above), "seventh" the soft one.
        found = {}
        sounding.sort()
        for i, (a, b, k, n) in enumerate(sounding):
            for c, d, q, m in sounding[i + 1:]:
                if c >= b:
                    break
                together = min(b, d) - max(a, c)
                if (k - q) % 12 in (1, 11) and together > 0.55 and not (n.startswith(("radio", "howl")) and m.startswith(("radio", "howl"))):
                    lower, upper = sorted(((k, n), (q, m)))
                    harsh = (upper[0] - lower[0]) % 12 == 1
                    bar = int((max(a, c) + 0.05) // self.beats)
                    entry = found.setdefault((bar, harsh, lower[0] % 12, upper[0] % 12), [max(a, c) - bar * self.beats + 1, 0.0, set()])
                    entry[1] = max(entry[1], together)
                    entry[2].add("%s %s with %s %s" % (lower[1], name_of(lower[0]), upper[1], name_of(upper[0])))
        for (bar, harsh, *_), (beat, together, who) in sorted(found.items()):
            if harsh or not quiet:
                print("  %s: bar %d beat %.1f (%s), %.1f beats: %s" % ("NINTH" if harsh else "seventh", bar + 1, beat, chords[bar % len(chords)], together, "; ".join(sorted(who)[:4])))
        # Long notes that do not belong to the chord.
        for a, b, k, n in sounding:
            for bar in range(int(a // self.beats), int(np.ceil(min(b, beats) / self.beats))):
                halves = chords[bar % len(chords)].split("/")
                for h, chord in enumerate(halves):
                    left, right = (bar + h / len(halves)) * self.beats, (bar + (h + 1) / len(halves)) * self.beats
                    long = min(b, right) - max(a, left)
                    if long > 1.3 and (k % 12) not in chord_notes(chord) and not quiet:
                        print("  not in the chord: bar %d (%s) %s %s, %.1f beats" % (bar + 1, chord, n, name_of(k), long))
        times = sorted({a for p in self.parts.values() for a, *_ in p.played} | {0.0, float(beats)})
        for a, b in zip(times, times[1:]):
            if (b - a) * self.beat > 5.5:
                print("  nothing starts for %.1f s after bar %d" % ((b - a) * self.beat, a // self.beats + 1))
        return bad


def _dry(near, far):
    """What is far away is heard mostly as echo."""
    return max(0.06, 1 - 0.45 * near - 0.8 * far)


def _loudest(y):
    k = SR
    return max(loudness(y[i:i + k]) for i in range(0, len(y) - k, k))


NAMES = "C C# D Eb E F F# G G# A Bb B".split()
KINDS = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "m9": (0, 2, 3, 7, 10), "add9": (0, 2, 4, 7), "madd9": (0, 2, 3, 7),
         "sus": (0, 5, 7), "sus2": (0, 2, 7), "9": (0, 2, 4, 7, 10), "9sus": (0, 2, 5, 7, 10), "7sus": (0, 5, 7, 10), "maj9": (0, 2, 4, 7, 11), "lyd": (0, 2, 4, 6, 7, 11), "5": (0, 7), "dim": (0, 3, 6, 9),
         "m11": (0, 2, 3, 5, 7, 10), "6": (0, 4, 7, 9), "m6": (0, 3, 7, 9), "6add9": (0, 2, 4, 7, 9)}


def name_of(key):
    return NAMES[key % 12] + str(key // 12 - 1)


def chord_notes(name):
    root = name[:2] if name[1:2] in ("#", "b") else name[:1]
    r = NAMES.index({"Ab": "G#", "Db": "C#", "Gb": "F#", "D#": "Eb", "A#": "Bb"}.get(root, root))
    return {(r + k) % 12 for k in KINDS[name[len(root):]]}


# --------------------------------------------------------------------------- the city's song

def waltz(rounds):
    """What the radio and the howl do, as notes for `check`."""
    from make_city_audio import CHORDS, HOWL, LINE, RADIO
    out = []
    for r in range(rounds):
        for bar, beat, long, half in RADIO:
            out.append((r * 48 + (bar - 1) * 3 + beat, long * 0.94, 69 + half, "radio"))
        for bar, beat, long, a, b in HOWL:
            at = r * 48 + (bar - 1) * 3 + beat
            out += [(at, long * 0.3, 69 + a, "howl"), (at + long * 0.42, long * 0.45, 69 + b, "howl")]
        for i, name in enumerate(LINE):
            for half in CHORDS[name]:
                out.append((r * 48 + i * 3 + 1, 1.9, 57 + half, "radio chord"))
    return out


WALTZ = "Am E7 Am Am Dm Am E7 E7 Am E7 Am Fmaj7 Dm E7 Am Am".split()


# --------------------------------------------------------------------------- sounds no instrument makes

def cymbal(seconds, peak=0.8, seed=1, dark=5200):
    """A big cymbal played with soft sticks: comes out of nothing, opens, and is gone."""
    rng = np.random.default_rng(seed)
    n = int(SR * (seconds + 3.5))
    x = np.arange(n) / SR
    out = np.zeros((n, 2))
    top = seconds * peak
    shape = np.where(x < top, np.clip(x / top, 0, 1) ** 2.6, np.exp(-(x - top) / 1.1))
    for side in range(2):
        noise = rng.normal(0, 1, n)
        y = np.zeros(n)
        for f, w, when in ((420, 0.25, 0.0), (1100, 0.4, 0.15), (2600, 0.55, 0.35), (dark, 0.5, 0.55)):
            sos = butter(2, [f * 0.72, f * 1.4], "band", fs=SR, output="sos")
            y += sosfilt(sos, noise) * w * np.clip((x / top - when) / (1.05 - when), 0, 1) ** 1.5
        for k in range(26):  # The metal in it.
            f = 330 * 1.137 ** k * rng.uniform(0.98, 1.02)
            if f < 7000:
                y += 0.012 * np.sin(2 * np.pi * f * x + rng.uniform(0, 6)) * (0.6 + 0.4 * np.sin(2 * np.pi * rng.uniform(0.7, 3) * x))
        out[:, side] = y * shape
    return out / np.abs(out).max() * 0.5


def boom(seconds=5.0, freq=43.0):
    """A very big, very soft drum a long way off."""
    x = np.arange(int(SR * seconds)) / SR
    f = freq * (1 + 0.5 * np.exp(-x * 9))
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.clip(x / 0.02, 0, 1) * np.exp(-x / 0.8)
    y += 0.5 * np.sin(2 * np.pi * np.cumsum(f * 2.02) / SR) * np.clip(x / 0.02, 0, 1) * np.exp(-x / 0.4)
    return y * 0.5


def tap(key, seed=0, wood=0.5):
    """The wood of a bow dropped on a string: a dry knock with a short note in it."""
    rng = np.random.default_rng(seed)
    x = np.arange(int(SR * 0.35)) / SR
    f0 = 440 * 2 ** ((key - 69) / 12)
    y = sum(np.sin(2 * np.pi * f0 * k * x * (1 + 0.0004 * k * k)) * np.exp(-x * (22 + 9 * k)) / k for k in range(1, 8))
    knock = sosfilt(butter(2, [500, 2100], "band", fs=SR, output="sos"), rng.normal(0, 1, len(x))) * np.exp(-x * 160)
    return (y * 0.35 + knock * wood * 1.4) * np.clip(x / 0.0012, 0, 1)


def breath(seconds, low=350, high=1500, seed=0):
    """Many people breathing in, and then not breathing out: it grows and stops."""
    rng = np.random.default_rng(seed)
    n = int(SR * (seconds + 0.12))
    x = np.arange(n) / SR
    shape = np.clip(x / seconds, 0, 1) ** 2.2 * np.clip((seconds + 0.12 - x) / 0.12, 0, 1)
    y = np.stack([sosfilt(butter(2, [low, high], "band", fs=SR, output="sos"), rng.normal(0, 1, n)) for _ in range(2)], 1)
    return y * shape[:, None] * 0.5


def bowed_metal(key, seconds, seed=0, rough=0.35):
    """A sheet of iron stroked with a bow: a clear note with a cloud of others that do not quite fit, breathing."""
    rng = np.random.default_rng(seed)
    n = int(SR * seconds)
    x = np.arange(n) / SR
    f0 = 440 * 2 ** ((key - 69) / 12)
    out = np.zeros((n, 2))
    whole = np.sin(np.pi * np.clip(x / seconds, 0, 1)) ** 1.6
    for i, (ratio, loud) in enumerate(((1, 1), (2.0, 0.45), (2.756, 0.32), (4.07, 0.22), (5.404, 0.20), (6.71, 0.12), (8.933, 0.09))):
        late = 0.05 * i
        u = np.clip((x / seconds - late) / (1 - 2 * late), 0, 1)
        shape = np.sin(np.pi * u) ** (1.4 + 0.5 * i) * (0.75 + 0.25 * np.sin(2 * np.pi * rng.uniform(0.15, 0.6) * x + rng.uniform(0, 6)))
        slip = np.cumsum(sosfilt(butter(1, 7, "low", fs=SR, output="sos"), rng.normal(0, 1, n))) / SR  # The bow does not hold still.
        for side in range(2):
            f = f0 * ratio * (1 + rng.uniform(-0.0016, 0.0016))
            out[:, side] += loud * shape * np.sin(2 * np.pi * f * x + slip * 9 + rng.uniform(0, 6))
    breath = sosfilt(butter(2, [f0 * 1.8, f0 * 5], "band", fs=SR, output="sos"), rng.normal(0, 1, (n, 2)), axis=0)
    out += breath * (whole * rough)[:, None]
    return out * whole[:, None] ** 0.4 / 3.0


# --------------------------------------------------------------------------- measuring the recordings

def measure():
    """Writes world_tuning.py: plays every note of every layer once and listens how loud and how much in tune it is.
    Only needed after a change in SOUNDS:  python3 tools/music/world_kit.py measure"""
    layers = {}
    for sound, (list_, attack, _, low, high, _) in SOUNDS.items():
        for layer in list_:
            i = layer_id(layer)
            _, a, b, _ = layers.get(i, (None, 200, 0, 0))
            layers[i] = (layer, min(low, a), max(high, b), attack)
    levels, rows = {}, []
    for i, (layer, low, high, attack) in layers.items():
        data, now = bytearray(b"\x00\xff\x51\x03" + (500000).to_bytes(3, "big") + bytes([0, 0xB0, 0, layer[1], 0, 0xC0, layer[2]])), 0
        for n, key in enumerate(range(low, high + 1)):
            for sec, what in ((n * 2.0, (0x90, key, 75)), (n * 2.0 + 1.6, (0x80, key, 0))):
                data += _var(int(sec * 960) - now) + bytes(what)
                now = int(sec * 960)
        data += _var(2000) + b"\xff\x2f\x00"
        y = take(b"MThd" + struct.pack(">IHHH", 6, 0, 1, 480) + b"MTrk" + struct.pack(">I", len(data)) + bytes(data), layer[0])
        got = {}
        for n, key in enumerate(range(low, high + 1)):
            part = y[int((n * 2 + (0.45 if attack else 0)) * SR):int((n * 2 + 1.6) * SR)]
            if attack:
                loud = loudness(part) if np.abs(part).max() > 1e-5 else -99.0
            else:
                loud = 20 * np.log10(np.sqrt((part[:SR // 2] ** 2).mean()) + 1e-9)
            f0, cents, weight = 440 * 2 ** ((key - 69) / 12), 0.0, 0.0
            power = np.abs(np.fft.rfft(part.mean(1) * np.hanning(len(part)), 1 << 19)) ** 2
            f = np.fft.rfftfreq(1 << 19, 1 / SR)
            for h in (1, 2, 3):
                near = (f > f0 * h * 0.965) & (f < f0 * h * 1.036)
                w = np.where(power[near] > power[near].max() * 0.1, power[near], 0)
                if w.sum() > 0:
                    cents += w.max() * 1200 * np.log2((f[near] * w).sum() / w.sum() / f0 / h)
                    weight += w.max()
            in_tune = weight == 0 or (not attack and layer[2] not in (8, 9, 10, 11, 45))  # Pianos and drums can't be measured this way.
            got[key] = (0 if in_tune else int(round(np.clip(cents / weight, -45, 45))), loud)
        middle = float(np.median([v for _, v in got.values()]))
        levels[i] = middle + 20
        rows.append('    "%s": {%s},\n' % (i, ", ".join("%d: (%d, %.1f)" % (k, c, v - middle) for k, (c, v) in got.items())))
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "world_tuning.py"), "w") as file:
        file.write('"""Measured by world_kit.measure(), not written: for every recorded note that world_kit.py uses, how many cents it is\nout of tune and how many dB louder than its neighbours. "levels" is how loud each instrument is on its own."""\nTUNING = {\n')
        file.write('    "levels": {%s},\n' % ", ".join('"%s": %.1f' % x for x in levels.items()) + "".join(rows) + "}\n")


if __name__ == "__main__" and "measure" in sys.argv:
    measure()

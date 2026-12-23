"""An orchestra for the game's music. Scores are Python files next to this one.

    from orchestra import *
    s = Score(bpm=96, beats=3)                      # 3 beats in a bar
    low = s.part("cellos", "cello", pan=0.3)        # see INSTRUMENTS
    low.line(0, "A2:3 E2:3 | F2:3 E2:3", vel=70)    # from beat 0: note:beats, _ is a rest, | is only for reading
    low.chord(12, "A2 E3 C4", 3, vel=60)
    low.swell(0, 12, 40, 110)                       # louder from beat 0 to beat 12
    s.save("heron_1", loop=(0, 96), loud=-15)       # writes music/heron_1.ogg, a loop from beat 0 to beat 96

It plays real recorded instruments (the free MuseScore General sounds, MIT licence) through
FluidSynth, puts the players in one hall, and masters the result.
Needs: fluidsynth, musescore-general-soundfont, ffmpeg (apt), numpy and scipy (pip).
"""
import os
import re
import struct
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from scipy.ndimage import maximum_filter1d
from scipy.signal import butter, fftconvolve, sosfilt

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "music")
SOUNDS = "/usr/share/sounds/sf3/MuseScore_General_Full.sf3"
SR = 44100
TICKS = 480

# name: (bank, program). `fluidsynth` can list all of them with the shell command "inst 1".
INSTRUMENTS = {
    "violins": (0, 48), "strings": (0, 48), "slow_strings": (0, 49), "tremolo": (0, 44), "pizzicato": (0, 45), "harp": (0, 46),
    "violin": (0, 40), "viola": (0, 41), "cello": (0, 42), "bass": (0, 43),
    "horns": (0, 60), "brass": (0, 61), "trumpet": (0, 56), "trombone": (0, 57), "tuba": (0, 58),
    "flute": (0, 73), "oboe": (0, 68), "english_horn": (0, 69), "clarinet": (0, 71), "bassoon": (0, 70), "piccolo": (0, 72),
    "choir": (0, 52), "voices": (0, 53), "organ": (0, 19), "accordion": (0, 21), "piano": (0, 0), "music_box": (0, 10),
    "celesta": (0, 8), "glockenspiel": (0, 9), "vibraphone": (0, 11), "bells": (0, 14), "timpani": (0, 47), "taiko": (0, 116),
    "drums": (128, 48),  # Orchestra kit: bass drum C2 (36), snare D2 (38), crash cymbals C#3 (49), A3 (57), tam-tam and others.
    "reverse_cymbal": (0, 119),
}
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def pitch(name):
    """A4 is 69. Sharps are #, flats are b."""
    if isinstance(name, (int, float)):
        return int(name)
    m = re.fullmatch(r"([A-G])([#b]*)(-?\d)", name)
    return NAMES[m[1]] + m[2].count("#") - m[2].count("b") + 12 * (int(m[3]) + 1)


class Part:
    """One player or section."""

    def __init__(self, score, name, instrument, gain, pan, hall, low, high, loose):
        self.score, self.name, self.instrument = score, name, instrument
        self.gain, self.pan, self.hall, self.low, self.high, self.loose = gain, pan, hall, low, high, loose
        self.events = []  # (beat, order, kind, a, b)
        self.rng = np.random.default_rng(abs(hash(name)) % 1000 if False else sum(map(ord, name)))

    def note(self, at, name, beats, vel=80):
        """Real players are never exactly together, so `loose` moves notes by a few milliseconds."""
        late = abs(self.rng.normal(0, self.loose)) * self.score.bpm / 60.0
        v = int(np.clip(vel + self.rng.normal(0, 3), 1, 127))
        self.events.append((at + late, 1, "on", pitch(name), v))
        self.events.append((at + max(0.05, beats) + late * 0.5, 0, "off", pitch(name), 0))
        return self

    def chord(self, at, names, beats, vel=80, roll=0.0):
        for i, n in enumerate(names.split() if isinstance(names, str) else names):
            self.note(at + i * roll, n, beats - i * roll, vel)
        return self

    def line(self, at, text, vel=80, touch=1.0, shift=0):
        """Notes one after another. touch below 1 plays them shorter, shift moves them by half steps.
        C4+E4:2 plays both at once. C4:1! is an accent."""
        for word in text.replace("|", " ").split():
            what, _, beats = word.partition(":")
            hard = beats.endswith("!")
            beats = float(beats.rstrip("!") or 1)
            if what != "_":
                for n in what.split("+"):
                    self.note(at, pitch(n) + shift, beats * touch, min(127, vel + (18 if hard else 0)))
            at += beats
        return at

    def swell(self, start, end, a, b):
        """Expression from a to b, 0 to 127. Bows and breath, not just volume."""
        steps = max(2, int((end - start) * 4))
        for i in range(steps + 1):
            self.events.append((start + (end - start) * i / steps, 2, "cc", 11, int(np.clip(a + (b - a) * i / steps, 0, 127))))
        return self

    def midi(self):
        bank, program = INSTRUMENTS[self.instrument]
        channel = 9 if bank == 128 else 0
        data = bytearray()
        us = int(60e6 / self.score.bpm)
        data += b"\x00\xff\x51\x03" + us.to_bytes(3, "big")
        data += bytes([0, 0xC0 | channel, program])
        now = 0
        for beat, _, kind, a, b in sorted(self.events, key=lambda e: (e[0], e[1])):
            tick = int(round((beat + self.score.lead) * TICKS))
            data += _var(tick - now)
            now = tick
            data += bytes([{"on": 0x90, "off": 0x80, "cc": 0xB0}[kind] | channel, a, b])
        data += _var(TICKS * 2) + b"\xff\x2f\x00"
        return b"MThd" + struct.pack(">IHHH", 6, 0, 1, TICKS) + b"MTrk" + struct.pack(">I", len(data)) + bytes(data)


def _var(n):
    out = [n & 0x7F]
    n >>= 7
    while n:
        out.append((n & 0x7F) | 0x80)
        n >>= 7
    return bytes(reversed(out))


class Score:
    def __init__(self, bpm, beats=4):
        self.bpm, self.beats = float(bpm), beats
        self.parts = {}
        self.extra = []  # (beat, sound): your own numpy sounds, mono or stereo
        self.lead = 0.0

    def part(self, name, instrument, gain=0.0, pan=0.0, hall=0.35, low=0, high=0, loose=0.007):
        """gain in dB, pan from -1 to 1, hall is how far back they sit (0 to 1). low and high cut
        everything below or above that many Hz."""
        self.parts[name] = Part(self, name, instrument, gain, pan, hall, low, high, loose)
        return self.parts[name]

    def sound(self, beat, samples, gain=0.0):
        self.extra.append((beat, np.asarray(samples, float) * 10 ** (gain / 20)))

    def seconds(self, beats):
        return beats * 60.0 / self.bpm

    # ----------------------------------------------------------------------- playing

    def play(self, only=None, tail=5.0, room=2.6, bright=5200):
        """All parts together, as an array of (samples, 2)."""
        dry, wet = [], []
        size = 0
        playing = [p for name, p in self.parts.items() if p.events and not (only and name not in only)]
        with ThreadPoolExecutor(2) as pool:
            rendered = list(pool.map(lambda p: _render(p.midi()), playing))
        for p, y in zip(playing, rendered):
            y *= 10 ** (p.gain / 20)
            if p.low:
                y = sosfilt(butter(2, p.low, "high", fs=SR, output="sos"), y, axis=0)
            if p.high:
                y = sosfilt(butter(2, p.high, "low", fs=SR, output="sos"), y, axis=0)
            angle = (p.pan + 1) * np.pi / 4
            mid = y.mean(1, keepdims=True)
            y = (y * 0.45 + mid * 0.55) * np.array([[np.cos(angle), np.sin(angle)]]) * np.sqrt(2)
            dry.append(y * (1 - 0.45 * p.hall))
            wet.append(y * p.hall)
            size = max(size, len(y))
        for beat, y in self.extra:
            y = np.stack([y, y], 1) if y.ndim == 1 else y
            at = int(self.seconds(beat + self.lead) * SR)
            y = np.pad(y, ((at, 0), (0, 0)))
            dry.append(y)
            wet.append(y * 0.3)
            size = max(size, len(y))
        size += int(tail * SR)
        add = lambda list_: sum(np.pad(y, ((0, size - len(y)), (0, 0))) for y in list_)
        return add(dry) + hall(add(wet), room, bright)[:size]

    def save(self, name, loop=None, loud=-16.0, end=None, only=None, quality=4, room=2.6, bright=5200, air=5.0):
        """loop=(from, to) in beats: whatever is before `from` is played once, then from..to repeats
        without a seam. Without loop the music plays once, until beat `end` or until it has faded.
        loud is the loudness in LUFS, air how many dB brighter the top is. Prints the line for scripts/music.gd."""
        y = self.play(only, room=room, bright=bright)
        if loop:
            a, b = (int(round(self.seconds(x) * SR)) for x in loop)
            tail = y[b:]  # What still rings after the end belongs on top of the start of the loop.
            y = y[:b].copy()
            n = min(len(tail), b - a)
            if a < SR // 10:
                y[a:a + n] += tail[:n]
            else:  # There is a beginning that is heard once, so the second time round has to match: play the loop twice.
                raise ValueError("Write the beginning as a score of its own (save it without loop) and the loop from beat 0.")
        elif end is not None:
            y = y[:int(self.seconds(end) * SR)]
            y[-SR // 4:] *= np.linspace(1, 0, SR // 4)[:, None]
        else:
            quiet = np.abs(y).max(1) > 10 ** (-58 / 20)
            y = y[:min(len(y), np.nonzero(quiet)[0][-1] + SR // 10)]
            y[-SR // 2:] *= np.linspace(1, 0, SR // 2)[:, None]
        n = len(y)
        if loop:  # Mastered as if it had been going round for a while, so the seam can't be heard.
            y = np.concatenate([y[-min(n, 4 * SR):], y, y[:min(n, SR)]])
        y = y + (10 ** (air / 20) - 1) * sosfilt(butter(1, 3200, "high", fs=SR, output="sos"), y, axis=0)
        y = master(y, loud)
        if loop:
            y = y[min(n, 4 * SR):][:n]
        os.makedirs(OUT, exist_ok=True)
        path = os.path.join(OUT, name + ".ogg")
        run = subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), path],
                             input=y.astype("<f4").tobytes(), capture_output=True)
        if run.returncode:
            raise RuntimeError(run.stderr.decode())
        print('"%s": {"bpm": %g, "beats": %d, "loop": %s},  # %.1f s, %.0f KB, loudest %.1f dB' % (name, self.bpm, self.beats, "true" if loop else "false",
              len(y) / SR, os.path.getsize(path) / 1000, 20 * np.log10(np.abs(y).max())))
        return y


def _render(midi):
    with tempfile.TemporaryDirectory() as d:
        song, raw = os.path.join(d, "a.mid"), os.path.join(d, "a.raw")
        open(song, "wb").write(midi)
        subprocess.run(["fluidsynth", "-ni", "-q", "-R", "0", "-C", "0", "-o", "synth.dynamic-sample-loading=1", "-g", "0.6", "-r", str(SR), "-T", "raw", "-O", "float", "-F", raw, SOUNDS, song],
                       check=True, capture_output=True)
        return np.fromfile(raw, "<f4").reshape(-1, 2).astype(float)


# --------------------------------------------------------------------------- the hall, and mastering

_halls = {}

def hall(y, seconds=2.6, bright=5200):
    """A big concert hall: a few early echoes, then a long soft tail that gets darker."""
    key = (seconds, bright)
    if key not in _halls:
        rng = np.random.default_rng(5)
        n = int(SR * seconds * 1.4)
        x = np.arange(n) / SR
        out = []
        both = rng.normal(0, 1, n)
        for side in range(2):  # Two ears hear mostly the same hall, so it also works on one speaker.
            z = rng.normal(0, 1, n) * 0.75 + both * 0.65
            deep = sosfilt(butter(1, bright * 0.35, "low", fs=SR, output="sos"), z)
            high = sosfilt(butter(2, bright, "low", fs=SR, output="sos"), z)
            r = high * np.exp(-x * 6.9 / (seconds * 0.55)) + deep * 1.6 * np.exp(-x * 6.9 / seconds)
            r *= np.clip(x / 0.03, 0, 1)
            for k in range(9):
                i = int(SR * (0.011 + 0.009 * k + rng.uniform(0, 0.007)))
                r[i] += rng.choice([-1, 1]) * 9 * 0.8 ** k
            r = sosfilt(butter(1, 110, "high", fs=SR, output="sos"), r)
            out.append(r / np.sqrt((r ** 2).sum()))
        _halls[key] = out
    n = len(y) + len(_halls[key][0]) - 1
    return np.stack([fftconvolve(y[:, i], _halls[key][i])[:n] for i in range(2)], 1) * 1.25


def loudness(y):
    """Roughly LUFS: how loud it seems, not how high its peaks are."""
    z = sosfilt(butter(2, 90, "high", fs=SR, output="sos"), y, axis=0)
    z = z + 0.58 * sosfilt(butter(1, 1700, "high", fs=SR, output="sos"), z, axis=0)
    step = int(SR * 0.4)
    p = np.array([(z[i:i + step] ** 2).mean(0).sum() for i in range(0, max(1, len(z) - step), step // 2)])
    p = p[p > 10 ** ((-70 + 0.69) / 10)]
    if len(p) == 0:
        return -99.0
    p = p[p > p.mean() * 0.1]
    return -0.69 + 10 * np.log10(p.mean())


def master(y, loud=-16.0):
    """Takes out the rumble, evens out the peaks a little, and brings it to one loudness. Never clips."""
    y = sosfilt(butter(2, 32, "high", fs=SR, output="sos"), y, axis=0)
    for _ in range(3):
        y = y * 10 ** ((loud - loudness(y)) / 20)
        # A limiter with a soft knee that looks a few milliseconds ahead.
        peak = np.abs(y).max(1)
        w = int(SR * 0.004)
        ahead = maximum_filter1d(np.pad(peak, (0, w)), w + 1, origin=-((w + 1) // 2))[:len(peak)]
        need = np.minimum(1.0, 0.84 / np.maximum(ahead, 1e-9))
        k = np.exp(-1 / (SR * 0.09))
        g = np.empty(len(need))
        now = 1.0
        block = 32
        for i in range(0, len(need), block):  # Fast down, slow back up.
            m = need[i:i + block].min()
            now = m if m < now else 1 - (1 - now) * k ** block if 1 - (1 - now) * k ** block < m else m
            g[i:i + block] = now
        smooth = np.convolve(np.pad(g, (w // 2, w // 2), mode="edge"), np.ones(w // 2 * 2 + 1) / (w // 2 * 2 + 1), "valid")[:len(g)]
        y = y * np.minimum(smooth, 1.0)[:, None]
    return np.clip(y, -0.95, 0.95)


if __name__ == "__main__":  # Every score again.
    import glob
    import runpy
    import sys
    sys.path.insert(0, HERE)
    for f in sorted(glob.glob(os.path.join(HERE, "*.py"))):
        if os.path.basename(f) != "orchestra.py":
            runpy.run_path(f, run_name="__main__")

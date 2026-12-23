"""Makes the sounds of a boss fight's stage: thunder, rain, storm wind and the entrance.

Run from the project folder:  python3 tools/make_stage_audio.py
Needs numpy.
"""
import numpy as np

from make_audio import SR, band, env, save, t, tone

rng = np.random.default_rng(77)


def filt(y, lo, hi, steep=4):
    f = np.fft.rfftfreq(len(y), 1 / SR)
    return np.fft.irfft(np.fft.rfft(y) / (1 + (lo / np.maximum(f, 0.5)) ** steep) / (1 + (f / hi) ** steep), len(y))


def noise(n):
    return rng.standard_normal(n)


def slow(n, points, low, high):
    """A line that wanders between two values and ends where it began."""
    p = rng.uniform(low, high, points)
    p = np.append(p, p[0])
    x = np.linspace(0, points, n, endpoint=False)
    i = x.astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    return p[i] * (1 - f) + p[i + 1] * f


def loop(y, fade=1.0):
    """Lays the end over the beginning, so it can repeat without a seam."""
    k = int(SR * fade)
    a = np.sin(np.linspace(0, np.pi / 2, k))
    out = y[:-k].copy()
    out[:k] = y[:k] * a + y[-k:] * a[::-1]
    return out


def save_loop(name, y, peak):
    import os
    import wave
    y = y / np.abs(y).max() * peak
    with wave.open(os.path.join(os.path.dirname(__file__), "..", "audio", name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((y * 32767).astype(np.int16).tobytes())


def rolls(sec, starts, low, high):
    """Thunder is one crack that arrives many times, from ever further away."""
    n = int(SR * sec)
    y = np.zeros(n)
    x = np.arange(n) / SR
    for at, loud, long in starts:
        i = int(at * SR)
        k = x[: n - i]
        shape = np.minimum(1, k / (0.03 + at * 0.05)) * np.exp(-k / long)
        y[i:] += noise(n - i) * shape * loud
    y = filt(y, low, high, 3)
    return y * (1 + 0.5 * slow(n, 14, -1, 1))


def main():
    y = rolls(3.6, ((0, 1.0, 0.18), (0.12, 0.8, 0.5), (0.5, 0.9, 0.7), (1.1, 0.6, 0.8), (1.9, 0.35, 0.8)), 34, 210)
    x = t(3.6)
    crack = filt(noise(len(x)), 700, 7000) * (env(x, 0.0005, 0.03) + 0.7 * env(np.maximum(0, x - 0.06), 0.001, 0.05) * (x > 0.06) + 0.4 * env(np.maximum(0, x - 0.15), 0.001, 0.09) * (x > 0.15))
    sub = tone(x, 74, 31, 0.3) * env(x, 0.004, 0.6)
    save("thunder_near", np.tanh((y / np.abs(y).max() * 1.1 + crack / np.abs(crack).max() * 0.8 + sub * 0.7) * 1.4), 0.86)
    y = rolls(4.6, ((0.0, 0.5, 0.9), (0.5, 1.0, 0.9), (1.2, 0.8, 1.0), (2.1, 0.5, 1.1)), 45, 230)
    save("thunder_far", y, 0.62)

    n = int(SR * 7)
    body = filt(noise(n), 900, 6500, 2) * 0.55 + filt(noise(n), 180, 900, 3) * 0.5
    drops = np.zeros(n)
    for _ in range(1500):  # Single drops on leaves, water and tin.
        i = int(rng.integers(0, n - 900))
        k = np.arange(800) / SR
        f = rng.choice([620, 900, 1300, 1900, 2600]) * rng.uniform(0.9, 1.1)
        drops[i:i + 800] += np.sin(2 * np.pi * f * k * (1 + 4 * k)) * np.exp(-k / rng.uniform(0.002, 0.006)) * rng.uniform(0.1, 0.7) ** 2
    y = (body / np.abs(body).max() * 0.9 + drops / np.abs(drops).max() * 0.45) * slow(n, 7, 0.8, 1.0)
    save_loop("stage_rain", loop(y), 0.5)

    n = int(SR * 9)
    y = np.zeros(n)
    f = np.fft.rfftfreq(n, 1 / SR)
    raw = np.fft.rfft(noise(n))
    for mid, wide, loud in ((170, 0.25, 1.0), (310, 0.1, 0.75), (470, 0.06, 0.55), (820, 0.05, 0.25)):  # Three pipes and a whistle.
        part = np.fft.irfft(raw * np.exp(-(np.log(np.maximum(f, 1) / mid) / wide) ** 2), n)
        y += part / np.abs(part).max() * loud * slow(n, 8, 0.05, 1.0) ** 1.4
    y += filt(noise(n), 40, 150, 3) * 0.9 * slow(n, 6, 0.4, 1.0)
    save_loop("stage_wind", loop(y, 1.5), 0.6)

    x = t(1.5)  # A wall of air going past.
    y = filt(noise(len(x)), 120, 1100, 2) * np.sin(np.pi * np.clip(x / 1.4, 0, 1) ** 0.7) ** 2
    y += filt(noise(len(x)), 1500, 6000, 2) * np.sin(np.pi * np.clip((x - 0.2) / 1.0, 0, 1)) ** 4 * 0.35
    save("stage_gust", y, 0.6)

    x = t(3.4)  # The light goes: a breath drawn backwards, and something very low that wakes.
    swell = (x / 3.4) ** 2.2 * np.clip((3.4 - x) / 0.12, 0, 1)
    y = filt(noise(len(x)), 120, 1300, 2) * swell * 0.9
    for f0, a in ((36.7, 0.6), (55.0, 0.6), (73.4, 0.7), (110.0, 0.55), (116.6, 0.3), (146.8, 0.4), (220.4, 0.22)):  # D and A, with one note that does not belong.
        y += np.sin(2 * np.pi * f0 * x + 0.4 * np.sin(x * 5)) * a * np.minimum(1, x / 0.8) * (0.4 + 0.8 * swell)
    save("stage_dark", np.tanh(y * 0.8), 0.7)

    x = t(0.5)  # A lamp dies far away: a click, a small hum that stops, a tick of cooling glass.
    y = band(x, 1200, 5000) * env(x, 0.0005, 0.006) + tone(x, 100, 82, 0.1) * env(x, 0.002, 0.06) * 0.8
    y += np.sin(2 * np.pi * 3150 * x) * env(np.maximum(0, x - 0.17), 0.001, 0.03) * (x > 0.17) * 0.14
    save("lamp_out", y, 0.5)

    x = t(1.5)  # Huge wings unfold.
    y = filt(noise(len(x)), 70, 520, 3) * np.sin(np.pi * np.clip(x / 1.4, 0, 1)) ** 1.5
    for i in range(16):
        k = np.maximum(0, x - 0.18 - i * 0.055)
        y += filt(noise(len(x)), 700, 3200) * env(k, 0.004, 0.018) * (x > 0.18 + i * 0.055) * 0.22
    save("stage_wings", y, 0.6)

    x = t(0.9)  # The picture is cut: steel drawn, then a long thin ring.
    y = filt(noise(len(x)), 2400, 11000, 3) * env(x, 0.002, 0.05) * 1.1
    for f0, a, d in ((2093, 0.5, 0.2), (3136, 0.35, 0.16), (4699, 0.2, 0.1), (1047, 0.3, 0.24)):
        y += tone(x, f0 * 1.05, f0, 0.02) * env(x, 0.001, d) * a
    save("cut_screen", y, 0.62)
    x = t(0.7)  # And falls back together: a rush that ends in a thump.
    y = filt(noise(len(x)), 200, 2600, 2) * np.clip(x / 0.42, 0, 1) ** 2.4 * (x < 0.42) + tone(np.maximum(0, x - 0.42), 120, 40, 0.05) * env(np.maximum(0, x - 0.42), 0.002, 0.09) * (x > 0.42) * 1.6
    save("cut_back", y, 0.66)


def memories():
    """Three times a few notes of the family's waltz, on a music box that is nearly run down."""
    from make_city_audio import BEAT, RADIO
    lines = [[n for n in RADIO if n[0] in bars] for bars in ((1, 2), (5, 6), (13, 14))]
    for k, line in enumerate(lines):
        y = np.zeros(int(SR * 5.2))
        first, at = line[0][0], 0.05
        for i, (bar, beat, long, half) in enumerate(line):
            slow_down = 1.0 + 0.09 * i  # The spring is almost out.
            x = t(2.2)
            f = 440.0 * 2 ** ((half + 12) / 12)
            note = sum(np.sin(2 * np.pi * f * m * x) * a * np.exp(-x / d) for m, a, d in ((1, 1, 0.55), (2.76, 0.28, 0.16), (5.4, 0.12, 0.07), (0.5, 0.2, 0.7)))
            note *= np.minimum(1, x / 0.002) * (0.95 ** i)
            j = int(at * SR)
            note = note[:len(y) - j]
            y[j:j + len(note)] += note
            at += long * BEAT * 0.62 * slow_down
            if at > 3.4:
                break
        for late, much in ((0.071, 0.3), (0.113, 0.24), (0.187, 0.18), (0.29, 0.1)):  # An empty room.
            j = int(late * SR)
            y[j:] += y[:-j] * much
        save("stage_memory_%d" % (k + 1), y, 0.42)


if __name__ == "__main__":
    memories()
    main()
    print("written")

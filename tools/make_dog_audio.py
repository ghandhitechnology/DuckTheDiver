"""Makes the sounds for The Good Boy and the last stop.

Run from the project folder:  python3 tools/make_dog_audio.py
Needs numpy.
"""
import numpy as np

from make_pipe_audio import SR, band, env, place, save, space, sweep, t, wrap

RNG = np.random.default_rng(12)


def throat(x, pitch, mouths, rough=0.0, dull=1.0):
    """A voice: a buzzing throat, shaped by a mouth. mouths are (centre, width, loudness)."""
    pitch = np.broadcast_to(np.asarray(pitch, float), x.shape)
    if rough:
        pitch = pitch * (1 + rough * band(len(x), 18, 70, RNG))
    turn = 2 * np.pi * np.cumsum(pitch) / SR
    y = np.zeros(len(x))
    for k in range(1, 26):
        f = pitch * k
        loud = sum(a * np.exp(-((f - c) / w) ** 2) for c, w, a in mouths) + 0.05
        y += np.sin(turn * k + k * 0.7) * loud * (f < 9000) / k ** (0.5 * dull)
    return y


def hump(x, long, rise=0.12, fall=0.4):
    u = np.clip(x / long, 0, 1)
    return np.clip(u / rise, 0, 1) * np.clip((1 - u) / fall, 0, 1) ** 1.2


def dog():
    # One deep, hoarse woof. He is very old and very big.
    x = t(0.5)
    f = 150 + 130 * np.exp(-((x - 0.05) / 0.05) ** 2) - 60 * np.clip((x - 0.1) / 0.2, 0, 1)
    y = throat(x, f, ((420, 200, 1.0), (900, 260, 0.6), (2100, 500, 0.12)), 0.07) * np.clip(x / 0.012, 0, 1) * np.exp(-np.maximum(0, x - 0.09) / 0.06)
    y += band(len(x), 300, 2400, RNG) * env(x, 0.01, 0.05) * 0.9
    save("dog_bark", y, 0.75)
    # A small sound for something that size: through the nose, up and then down.
    x = t(0.85)
    u = x / 0.85
    f = 620 + 330 * np.sin(np.pi * np.clip(u * 1.3, 0, 1)) - 260 * np.clip((u - 0.55) / 0.45, 0, 1) + 14 * np.sin(2 * np.pi * 7 * x)
    save("dog_whine", (sweep(x, f) + 0.34 * sweep(x, f * 2) + 0.12 * sweep(x, f * 3) + band(len(x), 700, 2600, RNG) * 0.12) * hump(x, 0.84, 0.16, 0.5), 0.5)
    # A yelp, cut short.
    x = t(0.34)
    f = 520 + 520 * np.exp(-((x - 0.05) / 0.045) ** 2) - 700 * np.clip(x - 0.1, 0, 1)
    save("dog_yelp", (throat(x, f, ((900, 420, 1.0), (1900, 600, 0.35)), 0.03) + band(len(x), 800, 3000, RNG) * 0.2) * env(x, 0.012, 0.075), 0.55)
    # The howl up close: it starts low, breaks upwards and hangs there.
    x = t(2.3)
    u = x / 2.3
    f = 205 + 205 * np.clip((u - 0.06) / 0.2, 0, 1) ** 0.7 - 34 * np.clip((u - 0.5) / 0.5, 0, 1) - 120 * np.clip((u - 0.88) / 0.12, 0, 1)
    f = f * (1 + 0.012 * np.sin(2 * np.pi * 5.2 * x) * np.clip((u - 0.25) / 0.3, 0, 1))
    y = throat(x, f, ((430, 190, 1.0), (820, 240, 0.4), (1700, 500, 0.06)), 0.006, 1.6) + band(len(x), 380, 1400, RNG) * 0.16
    y = y / np.abs(y).max() * hump(x, 2.28, 0.1, 0.3) ** 0.8
    wet = space(y, 1.8, 1500, 31)
    save("dog_howl", np.pad(y, (0, len(wet) - len(y))) + wet * 0.5, 0.72)
    # Breath: a sigh that empties him, and quick sniffs at the ground.
    x = t(1.5)
    save("dog_sigh", band(len(x), 160, 1300, RNG) * hump(x, 1.48, 0.14, 0.75) ** 1.4 + throat(x, 104 - 24 * x, ((320, 160, 0.4),), 0.05) * hump(x, 1.1, 0.2, 0.7) * 0.05, 0.42)
    y = np.zeros(int(SR * 0.72))
    for k, at in enumerate((0.0, 0.15, 0.29, 0.47)):
        s = t(0.12)
        place(y, band(len(s), 900, 3800, RNG) * hump(s, 0.11, 0.3, 0.5) * (0.6 + 0.13 * k), at)
    save("dog_sniff", y, 0.42)
    # Wet hair and big soft ears going round.
    x = t(1.0)
    flap = (0.5 + 0.5 * np.sin(2 * np.pi * (13.5 - 2 * x) * x)) ** 3
    save("dog_shake", (band(len(x), 160, 1400, RNG) * flap + band(len(x), 1800, 7000, RNG) * (0.25 + 0.75 * flap) * 0.3) * hump(x, 0.99, 0.1, 0.35), 0.6)
    # A heavy paw, with claws on it.
    x = t(0.2)
    y = sweep(x, 92 - 200 * x) * env(x, 0.004, 0.036) + band(len(x), 80, 500, RNG) * env(x, 0.003, 0.02) * 0.6
    for k in range(4):
        c = t(0.02)
        place(y, band(len(c), 2200, 7000, RNG) * env(c, 0.0006, 0.003) * 0.2, 0.004 + k * 0.006)
    save("dog_step", y, 0.55)
    # All of him coming down at once.
    x = t(0.9)
    save("dog_fall", sweep(x, 74 - 34 * x) * env(x, 0.006, 0.16) * 1.2 + band(len(x), 40, 420, RNG) * env(x, 0.004, 0.09) + band(len(x), 500, 3600, RNG) * env(np.maximum(0, x - 0.03), 0.03, 0.12) * 0.22, 0.85)
    # His tail on the road.
    x = t(0.22)
    save("dog_thump", sweep(x, 118 - 180 * x) * env(x, 0.004, 0.04) + band(len(x), 200, 1600, RNG) * env(x, 0.004, 0.025) * 0.35, 0.5)


def collar():
    x = t(0.6)  # Iron that has rusted shut, hit hard.
    y = sum(np.sin(2 * np.pi * f * x + f) * env(x, 0.0006, d) * a for f, d, a in ((910, 0.12, 1), (1487, 0.09, 0.8), (2310, 0.06, 0.55), (3890, 0.03, 0.35), (455, 0.07, 0.5)))
    save("stop_clink", y + band(len(x), 2000, 9000, RNG) * env(x, 0.0004, 0.01) * 0.9, 0.62)
    x = t(1.3)  # Thirty years giving way.
    y = band(len(x), 500, 6000, RNG) * env(x, 0.0005, 0.03) * 1.2 + sweep(x, 130 - 60 * x) * env(x, 0.002, 0.13)
    for k, at in enumerate((0.0, 0.045, 0.21, 0.38, 0.5, 0.58)):
        s = t(0.4)
        place(y, sum(np.sin(2 * np.pi * f * (1 + 0.05 * k) * s) * env(s, 0.0006, d) for f, d in ((1240, 0.1), (2070, 0.07), (3310, 0.04))) * 0.4 * 0.8 ** k, at)
    save("stop_snap", y, 0.8)
    x = t(1.1)  # Old leather being pulled out of its groove.
    grit = (band(len(x), 14, 50, RNG) > 0.1) * band(len(x), 500, 2600, RNG)
    save("stop_strain", (grit * 0.8 + sweep(x, 210 + 130 * x + 20 * np.sin(x * 31)) * 0.22) * hump(x, 1.09, 0.15, 0.3), 0.5)


def things():
    x = t(0.45)  # A tyre landing.
    save("stop_tyre", sweep(x, 150 - 150 * x + 26 * np.sin(2 * np.pi * 13 * x)) * env(x, 0.004, 0.075) + band(len(x), 120, 900, RNG) * env(x, 0.002, 0.03) * 0.6, 0.6)
    x = t(0.4)  # Claws and stones.
    y = band(len(x), 300, 2600, RNG) * env(x, 0.01, 0.06) * 0.7
    for at in RNG.uniform(0.02, 0.26, 9):
        c = t(0.05)
        place(y, band(len(c), 900, 5200, RNG) * env(c, 0.0008, 0.008) * RNG.uniform(0.4, 1.0), at)
    save("stop_dig", y, 0.55)
    # A dead engine turning over: it catches, coughs, and gives up.
    x = t(1.9)
    turns = 9 + 5 * np.clip(x / 0.5, 0, 1) - 6 * np.clip((x - 1.1) / 0.8, 0, 1)
    beat = np.abs(np.sin(np.pi * np.cumsum(turns) / SR)) ** 6
    y = beat * (sweep(x, 58 + 16 * beat) * 1.2 + band(len(x), 50, 700, RNG) * 0.9)
    y += band(len(x), 1200, 3600, RNG) * beat * 0.16 + np.sin(2 * np.pi * 430 * x + 3 * np.sin(2 * np.pi * 7 * x)) * 0.05 * hump(x, 0.7)
    save("stop_engine", y * hump(x, 1.88, 0.04, 0.35), 0.7)
    x = t(0.9)  # Current finding its way into old lamps.
    on = (band(len(x), 6, 22, RNG) > -0.05) * np.clip(x / 0.05, 0, 1)
    save("stop_lamp", (np.sign(np.sin(2 * np.pi * 100 * x)) * 0.35 + band(len(x), 3000, 11000, RNG) * 0.5) * on * hump(x, 0.88, 0.02, 0.4), 0.4)


def loops():
    sec = 9
    n = int(SR * sec)
    x = np.arange(n) / SR
    turn = 2 * np.pi * x / sec
    y = band(n, 900, 7000, RNG) * (0.5 + 0.1 * np.sin(turn * 2)) + band(n, 140, 900, RNG) * 0.4
    drops = np.zeros(n + SR)
    for at in RNG.uniform(0, sec, 420):
        c = t(0.06)
        f = RNG.uniform(900, 2600)
        place(drops, np.sin(2 * np.pi * (f + 9000 * c) * c) * env(c, 0.001, 0.008) * RNG.uniform(0.1, 0.6), at)
    save("stop_rain", y + wrap(drops, sec) * 0.8, 0.5, fade=False)
    # The same rain on stretched cloth, right above your head.
    drops = np.zeros(int(SR * 5) + SR)
    for at in RNG.uniform(0, 5, 330):
        c = t(0.07)
        f = RNG.uniform(190, 420)
        place(drops, (sweep(c, f - 900 * c) * env(c, 0.0015, 0.014) + band(len(c), 800, 4200, RNG) * env(c, 0.0008, 0.005) * 0.5) * RNG.uniform(0.15, 1.0), at)
    save("stop_patter", wrap(drops, 5) + band(int(SR * 5), 300, 1600, RNG) * 0.05, 0.5, fade=False)


if __name__ == "__main__":
    dog()
    collar()
    things()
    loops()
    print("Wrote the dog's sounds")

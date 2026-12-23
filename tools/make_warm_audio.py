"""Makes the sounds for the hatching, the greenhouse and the reeds.

Run from the project folder:  python3 tools/make_warm_audio.py
Needs numpy.
"""
import numpy as np

from make_pipe_audio import SR, band, env, save, sweep, t, wrap

RNG = np.random.default_rng(42)


def late(x, at):
    return np.maximum(0, x - at)


def after(x, at):
    return (x >= at).astype(float)


def bell(x, parts, decay):
    """Something small that rings: (pitch, loudness) pairs. Higher parts die sooner."""
    low = parts[0][0]
    return sum(np.sin(2 * np.pi * f * x + f) * a * np.exp(-x / (decay * (low / f) ** 0.7)) for f, a in parts) * np.clip(x / 0.0007, 0, 1)


def grains(sec, count, low, high, long, seed, shape=lambda u: 1.0):
    """Many tiny clicks and scrapes: straw, shell, dry leaves."""
    r = np.random.default_rng(seed)
    y = np.zeros(int(SR * sec))
    for _ in range(count):
        u = r.random()
        at, n = int(u * len(y) * 0.9), int(SR * long * r.uniform(0.3, 1.4))
        n = min(n, len(y) - at)
        if n < 24:
            continue
        x = np.arange(n) / SR
        f = r.uniform(low, high)
        y[at:at + n] += (np.sin(2 * np.pi * f * x + r.random() * 6) * 0.5 + r.standard_normal(n) * 0.5) * env(x, 0.0004, long * 0.3) * r.uniform(0.15, 1.0) ** 2 * shape(u)
    return y


def loop(sec, seed):
    n = SR * sec
    return n, np.arange(n) / SR, np.random.default_rng(seed)


# --------------------------------------------------------------------------- the first minute

def lamp():
    """An old heat lamp: the mains, a loose tin hood that hums along, and a contact that spits."""
    n, x, r = loop(4, 1)
    y = sum(np.sin(2 * np.pi * f * x + f) * a for f, a in ((100, 0.9), (200, 0.7), (300, 0.42), (400, 0.2), (500, 0.24), (700, 0.12), (1100, 0.05)))
    y *= 0.82 + 0.1 * np.sin(2 * np.pi * x * 0.75) + 0.08 * np.sin(2 * np.pi * x * 6.25)
    y += band(n, 1800, 5200, r) * (0.5 + 0.5 * np.sin(2 * np.pi * 100 * x)) * 0.07
    for _ in range(26):
        i, k = r.integers(0, n - 700), r.integers(60, 500)
        y[i:i + k] += r.standard_normal(k) * np.exp(-np.arange(k) / (k * 0.2)) * r.uniform(0.1, 0.45)
    save("warm_lamp", y, 0.4, fade=False)


def rain():
    """Rain on a glass roof, some way off."""
    n, x, r = loop(8, 2)
    y = band(n, 300, 2600, r) * 0.5 + band(n, 90, 420, r) * 0.35 * (0.7 + 0.3 * np.sin(2 * np.pi * x / 8))
    long = np.zeros(n + SR)
    for _ in range(620):  # Single drops on panes, each pane with its own pitch.
        i, k = r.integers(0, n), 900
        q = np.arange(k) / SR
        f = r.choice([1450, 1720, 1980, 2310, 2640]) * r.uniform(0.98, 1.02)
        long[i:i + k] += np.sin(2 * np.pi * f * q) * np.exp(-q / 0.006) * r.uniform(0.05, 0.6) ** 1.6
    save("warm_rain", y * 0.5 + wrap(long, 8) * 0.9, 0.42, fade=False)


def hatching():
    x = t(0.22)  # A drop on stretched cloth.
    save("warm_tick", sweep(x, 190 + 260 * np.exp(-x * 60)) * env(x, 0.001, 0.028) + band(len(x), 900, 5200, RNG) * env(x, 0.0006, 0.008) * 0.6
         + sweep(x, 1150) * env(x, 0.001, 0.014) * 0.2, 0.55)
    x = t(0.16)
    save("warm_flicker", np.sign(np.sin(2 * np.pi * 100 * x)) * env(x, 0.001, 0.03) * 0.4 + band(len(x), 2200, 9000, RNG) * env(x, 0.0005, 0.014)
         + bell(x, ((3100, 0.3), (4700, 0.2)), 0.05), 0.5)

    x = t(2.6)  # A last wave of power runs through thirty years of wires, and everything along them wakes up.
    u = np.clip(x / 1.5, 0, 1)
    f = 50 + 58 * u ** 2.2
    hum = sum(sweep(x, f * k) * a for k, a in ((1, 1), (2, 0.8), (3, 0.5), (4, 0.36), (6, 0.24), (9, 0.12), (13, 0.06)))
    y = np.tanh(hum * (0.4 + 1.8 * u ** 2)) * u ** 1.6 * np.exp(-late(x, 1.5) / 0.32)
    y += band(len(x), 60, 260, RNG) * u ** 2 * np.exp(-late(x, 1.5) / 0.4) * 0.5
    r = np.random.default_rng(8)
    for k in range(22):  # Relays, one after the other, coming closer.
        at = 0.25 + 1.2 * (k / 22) ** 0.8
        q = late(x, at)
        y += after(x, at) * (np.sin(2 * np.pi * r.uniform(900, 2600) * q) + r.standard_normal(len(x)) * 0.7) * np.exp(-q / 0.006) * (0.12 + 0.4 * k / 22)
    save("warm_surge", y, 0.72)

    x = t(2.4)  # The filament catches: a soft thump, a warm chord out of the hood, a ting of hot glass.
    y = sweep(x, 74 + 70 * np.exp(-x * 26)) * env(x, 0.003, 0.2) * 1.1
    for f, a in ((220, 0.5), (293.66, 0.4), (440, 0.32), (587.33, 0.2), (880, 0.1)):
        y += np.sin(2 * np.pi * f * x + 0.8 * np.sin(2 * np.pi * 3.1 * x)) * a * np.clip(x / 0.18, 0, 1) * np.exp(-x / 0.62)
    y += bell(late(x, 0.06), ((2490, 0.24), (3720, 0.16), (5230, 0.1)), 0.5) * after(x, 0.06)
    save("warm_flare", y, 0.72)

    x = t(0.5)  # A heart the size of a pea.
    y = sweep(x, 58 + 46 * np.exp(-x * 40)) * env(x, 0.006, 0.05) + 0.7 * sweep(late(x, 0.16), 52 + 38 * np.exp(-late(x, 0.16) * 40)) * env(late(x, 0.16), 0.006, 0.045) * after(x, 0.16)
    save("warm_heart", y, 0.8)

    x = t(0.42)  # An egg rolls over in straw.
    y = grains(0.42, 60, 900, 4200, 0.03, 3, lambda u: np.sin(np.pi * min(1, u * 1.2)) ** 0.6) * 0.5
    y += bell(x, ((760, 0.8), (1180, 0.4)), 0.035) + 0.6 * bell(late(x, 0.11), ((690, 0.7), (1090, 0.4)), 0.03) * after(x, 0.11)
    save("warm_rock", y, 0.55)

    x = t(0.3)  # Shell.
    y = grains(0.3, 26, 1800, 6200, 0.012, 5, lambda u: (1 - u) ** 2) * 1.2
    y += bell(x, ((1530, 0.7), (2380, 0.5), (3710, 0.3)), 0.022) + band(len(x), 1800, 9000, RNG) * env(x, 0.0004, 0.006)
    save("warm_crack", y, 0.62)

    x = t(2.0)  # Out. The shell bursts, and there is so much air.
    y = grains(2.0, 120, 1500, 6800, 0.016, 7, lambda u: np.exp(-u * 11)) * 1.5
    y += band(len(x), 160, 1500, RNG) * env(x, 0.002, 0.08) * 1.2 + sweep(x, 90 + 160 * np.exp(-x * 30)) * env(x, 0.002, 0.1) * 0.9
    for k, half in enumerate((0, 5, 7, 12)):  # The first notes of the flock's song, all at once.
        f = 880 * 2 ** (half / 12)
        y += np.sin(2 * np.pi * f * x) * env(late(x, 0.05 + 0.035 * k), 0.012, 0.5 - 0.07 * k) * after(x, 0.05 + 0.035 * k) * 0.24
    save("warm_burst", y, 0.75)

    def peep(sec, notes, breath=0.05):
        """A duckling's voice: a thin whistle that jumps up and slides down, with a little air in it."""
        x = t(sec)
        y = np.zeros(len(x))
        for at, long, a, b, loud in notes:
            q, u = late(x, at), np.clip(late(x, at) / long, 0, 1)
            f = a + (b - a) * np.sin(np.pi * np.clip(u * 1.15, 0, 1)) + 34 * np.sin(2 * np.pi * 31 * q)
            shape = np.sin(np.pi * u) ** 0.6 * ((x >= at) & (x < at + long))
            y += (sweep(x, f) + 0.34 * sweep(x, f * 2) + 0.12 * sweep(x, f * 3)) * shape * loud
            y += band(len(x), 2500, 7000, RNG) * shape * breath * loud
        return y
    save("warm_peep", peep(0.34, ((0.0, 0.1, 2300, 3350, 0.8), (0.14, 0.13, 2500, 3700, 1.0))), 0.5)

    x = t(0.4)  # Face first into straw.
    y = sweep(x, 70 + 170 * np.exp(-x * 34)) * env(x, 0.002, 0.05) + band(len(x), 200, 1600, RNG) * env(x, 0.001, 0.03) * 0.6
    save("warm_plop", y + grains(0.4, 50, 1200, 4600, 0.025, 9, lambda u: (1 - u) ** 1.5) * 0.6, 0.66)

    x = t(1.0)  # Shaking off the water: wet down slaps from side to side.
    y = np.zeros(len(x))
    for k in range(17):
        q = late(x, 0.04 + k * 0.05)
        y += band(len(x), 380 + 40 * (k % 2), 3000, RNG) * env(q, 0.006, 0.014) * after(x, 0.04 + k * 0.05) * np.sin(np.pi * (k + 1) / 18) ** 0.6
    save("warm_shake", y + band(len(x), 3000, 9000, RNG) * np.sin(np.pi * np.clip(x / 0.95, 0, 1)) ** 2 * 0.25, 0.55)
    x = t(0.6)  # And everything stands on end.
    y = sweep(x, 260 + 420 * np.clip(x / 0.08, 0, 1)) * env(x, 0.006, 0.05) * 0.7 + band(len(x), 500, 4200, RNG) * env(x, 0.012, 0.09)
    save("warm_poof", y, 0.6)

    x = t(0.9)  # A cane gives way in its pot.
    f = 330 + 120 * np.sin(np.pi * np.clip(x / 0.7, 0, 1)) + 30 * np.sin(2 * np.pi * 9 * x)
    y = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR * 0.22)) * sweep(x, f * 3) * np.sin(np.pi * np.clip(x / 0.75, 0, 1)) ** 1.5 * 0.5
    save("warm_stick", y + grains(0.9, 40, 500, 2400, 0.02, 11, lambda u: np.sin(np.pi * u)) * 0.5, 0.42)

    x = t(0.7)  # A whole umbrella comes down on you.
    y = band(len(x), 90, 900, RNG) * env(x, 0.012, 0.09) + band(len(x), 700, 4000, RNG) * env(x, 0.03, 0.08) * 0.35 + sweep(x, 64 + 90 * np.exp(-x * 24)) * env(x, 0.004, 0.08)
    y += bell(late(x, 0.05), ((1340, 0.12), (2210, 0.08)), 0.09) * after(x, 0.05)  # Eight thin ribs.
    save("warm_fwump", y, 0.75)


def greenhouse():
    x = t(0.6)
    save("warm_nest", grains(0.6, 130, 700, 3600, 0.035, 13, lambda u: np.sin(np.pi * min(1, u * 1.1)) ** 0.8) + band(len(x), 150, 700, RNG) * env(x, 0.05, 0.12) * 0.35, 0.5)
    x = t(0.5)  # A flower pot.
    save("warm_pot", bell(x, ((620, 1.0), (1410, 0.6), (2380, 0.35), (3300, 0.2)), 0.07) + band(len(x), 1200, 6000, RNG) * env(x, 0.0006, 0.008) * 0.5, 0.55)
    x = t(1.1)  # And what is left of it.
    save("warm_smash", grains(1.1, 90, 900, 4200, 0.04, 15, lambda u: np.exp(-u * 5)) * 1.3 + band(len(x), 400, 3800, RNG) * env(x, 0.001, 0.05), 0.68)
    x = t(1.7)  # A watering can empties itself.
    gurgle = np.zeros(len(x))
    r = np.random.default_rng(16)
    for k in range(38):
        q = late(x, 0.06 + k * 0.036 + r.uniform(0, 0.02))
        gurgle += sweep(q, 380 + 300 * r.random() + 900 * np.clip(q / 0.05, 0, 1)) * env(q, 0.004, 0.018) * (q > 0) * r.uniform(0.3, 1)
    y = gurgle * 0.6 + band(len(x), 900, 5200, RNG) * np.sin(np.pi * np.clip(x / 1.6, 0, 1)) ** 0.7 * 0.6
    save("warm_pour", y, 0.5)
    x = t(0.8)  # A pane that sits loose in its putty.
    save("warm_glass", bell(x, ((2210, 0.7), (3560, 0.5), (5120, 0.35), (6900, 0.2)), 0.16) + 0.5 * bell(late(x, 0.09), ((2350, 0.6), (3720, 0.4)), 0.1) * after(x, 0.09), 0.4)
    x = t(1.6)  # Something opens that has waited for a drop of water.
    y = sum(np.sin(2 * np.pi * 440 * 2 ** (h / 12) * x) * env(late(x, 0.1 * k), 0.03, 0.4) * after(x, 0.1 * k) * 0.5 for k, h in enumerate((12, 17, 19, 24)))
    save("warm_flower", y + band(len(x), 2000, 8000, RNG) * np.sin(np.pi * np.clip(x / 0.9, 0, 1)) ** 2 * 0.06, 0.42)


# --------------------------------------------------------------------------- the reeds

def marsh():
    x = t(0.55)  # A cattail bursts: a dry pop, and a long breath of down.
    save("reeds_puff", sweep(x, 120 + 190 * np.exp(-x * 60)) * env(x, 0.001, 0.02) + band(len(x), 300, 2200, RNG) * env(x, 0.001, 0.018)
         + band(len(x), 1500, 7000, RNG) * env(x, 0.03, 0.12) * 0.34, 0.6)
    x = t(0.8)  # Running through dead reeds.
    save("reeds_rustle", grains(0.8, 220, 1500, 6500, 0.02, 21, lambda u: np.sin(np.pi * u) ** 0.8) + band(len(x), 1400, 6400, RNG) * np.sin(np.pi * np.clip(x / 0.75, 0, 1)) ** 2 * 0.3, 0.5)
    x = t(0.4)  # A plank on two nails.
    save("reeds_plank", bell(x, ((196, 1.0), (437, 0.55), (811, 0.3), (1290, 0.14)), 0.06) + band(len(x), 300, 2400, RNG) * env(x, 0.0008, 0.012) * 0.7, 0.62)
    x = t(0.9)  # An empty boat: wood over water.
    y = bell(x, ((132, 1.0), (281, 0.6), (466, 0.35), (890, 0.15)), 0.13) + band(len(x), 250, 1200, RNG) * env(late(x, 0.1), 0.05, 0.12) * 0.35
    save("reeds_boat", y, 0.6)
    x = t(0.9)  # Wings like cellophane.
    y = band(len(x), 1800, 6400, RNG) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 34 * x))) * np.sin(np.pi * np.clip(x / 0.85, 0, 1)) ** 1.3
    save("reeds_wings", y, 0.34)
    x = t(0.9)  # A post that turns in its hole, with somebody's old coat on it.
    f = 250 + 90 * np.sin(np.pi * np.clip(x / 0.7, 0, 1))
    y = sum(sweep(x, f * k) * a for k, a in ((1, 1), (2.03, 0.6), (3.1, 0.4), (4.3, 0.2))) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR / 7)))
    save("reeds_creak", y * np.sin(np.pi * np.clip(x / 0.75, 0, 1)) ** 1.3, 0.42)
    x = t(2.2)  # A buoy with a small bell inside.
    y = bell(x, ((587.33, 1.0), (1174.7, 0.5), (1620, 0.34), (2840, 0.2), (4100, 0.1)), 0.55) + sweep(x, 90 + 120 * np.exp(-x * 40)) * env(x, 0.002, 0.06) * 0.8
    save("reeds_buoy", y, 0.6)
    x = t(0.5)  # Something small goes under.
    save("reeds_plip", sweep(x, 520 + 1100 * np.clip(x / 0.06, 0, 1)) * env(x, 0.003, 0.028) + band(len(x), 700, 3600, RNG) * env(x, 0.004, 0.03) * 0.4, 0.45)


if __name__ == "__main__":
    lamp()
    rain()
    hatching()
    greenhouse()
    marsh()
    print("Wrote the sounds of the first two rooms")

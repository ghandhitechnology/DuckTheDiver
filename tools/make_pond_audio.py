"""Makes the sounds of the spitfish, of the animals living their own lives, and of the fish ponds.

Run from the project folder:  python3 tools/make_pond_audio.py
Needs numpy. Every one of them is small. They should make you look, and never make you jump.
"""
import numpy as np

from make_pipe_audio import SR, band, env, save, sweep, t

RNG = np.random.default_rng(47)


def bubble(x, at, low, high, long, loud=1.0):
    """One bubble: a short whistle that climbs."""
    k = np.clip((x - at) / long, 0, 1)
    on = (x >= at) & (x < at + long * 1.6)
    return sweep(x, low + (high - low) * k ** 1.6) * np.sin(np.pi * np.clip((x - at) / (long * 1.6), 0, 1)) ** 0.7 * on * loud


def ticks(x, places, freqs, decay, seed=1):
    """Small hard things knocking together."""
    y = np.zeros(len(x))
    for i, at in enumerate(places):
        n = int(at * SR)
        k = x[:len(x) - n]
        f = freqs[i % len(freqs)]
        y[n:] += (np.sin(2 * np.pi * f * k) + 0.5 * np.sin(2 * np.pi * f * 2.76 * k + i)) * env(k, 0.0005, decay) * (0.7 + 0.3 * np.sin(i * 7.7))
    return y


def spitfish():
    x = t(0.6)  # Cheeks filling up. It climbs, so you can hear when it will stop.
    f = 120 + 210 * np.clip(x / 0.5, 0, 1) ** 1.5
    y = sweep(x, f) * (0.6 + 0.4 * np.sin(2 * np.pi * (9 + 22 * x) * x)) * np.clip(x / 0.08, 0, 1) * np.clip((0.6 - x) / 0.08, 0, 1)
    for i in range(7):
        y += bubble(x, 0.03 + i * 0.07, 260 + i * 40, 420 + i * 70, 0.035, 0.35)
    save("spit_swell", y, 0.5)

    x = t(0.42)  # The jet: a plosive, then hard water.
    y = band(len(x), 900, 6500, RNG) * env(x, 0.003, 0.1) + band(len(x), 250, 900, RNG) * env(x, 0.002, 0.05) * 0.7
    y += sweep(x, 640 * np.exp(-x * 9) + 150) * env(x, 0.001, 0.045) * 0.9
    save("spit_jet", y, 0.62)

    x = t(0.55)  # Water on a tight cloth: many small drums at once.
    rng = np.random.default_rng(3)
    y = band(len(x), 700, 3200, RNG) * env(x, 0.004, 0.09) * 0.4
    for at in np.sort(rng.exponential(0.11, 46)):
        if at < 0.5:
            n = int(at * SR)
            k = x[:len(x) - n]
            f = rng.uniform(170, 330)
            y[n:] += np.sin(2 * np.pi * (f * k + 26 * (1 - np.exp(-k * 60)) / 60 * 9)) * env(k, 0.001, rng.uniform(0.012, 0.03)) * rng.uniform(0.3, 1) * np.exp(-at * 2.2)
    save("spit_drum", y, 0.6)

    x = t(0.24)  # Wet fish on dry concrete.
    y = band(len(x), 300, 2600, RNG) * env(x, 0.001, 0.022) + sweep(x, 210 * np.exp(-x * 16) + 80) * env(x, 0.001, 0.035)
    y += band(len(x), 2200, 7000, RNG) * env(np.maximum(0, x - 0.03), 0.004, 0.03) * 0.3
    save("spit_flop", y, 0.6)

    x = t(0.5)  # "Oh." The saddest sound a fish can make.
    f = 330 - 120 * np.clip(x / 0.42, 0, 1) + 14 * np.sin(2 * np.pi * 13 * x)
    voice = sum(sweep(x, f * k) * a for k, a in ((1, 1), (2, 0.55), (3, 0.42), (4, 0.16), (5, 0.1)))
    y = voice * np.clip(x / 0.03, 0, 1) * np.clip((0.46 - x) / 0.2, 0, 1) * (0.8 + 0.2 * np.sin(2 * np.pi * 27 * x))
    y += band(len(x), 500, 1800, RNG) * env(x, 0.02, 0.09) * 0.35
    save("spit_gasp", y, 0.5)

    x = t(0.42)  # Under it goes.
    y = bubble(x, 0.0, 170, 420, 0.07) + bubble(x, 0.1, 260, 620, 0.045, 0.55) + bubble(x, 0.19, 330, 840, 0.035, 0.35) + bubble(x, 0.27, 420, 1000, 0.025, 0.2)
    save("spit_dive", y + band(len(x), 400, 1800, RNG) * env(x, 0.006, 0.05) * 0.3, 0.5)

    x = t(0.3)  # Swallowed.
    y = bubble(x, 0.02, 130, 460, 0.05) + sweep(x, 190 * np.exp(-np.maximum(0, x - 0.1) * 14) + 60) * env(np.maximum(0, x - 0.1), 0.004, 0.05) * (x > 0.1)
    save("spit_gulp", y, 0.6)


def crab():
    x = t(0.16)  # One claw, shut.
    y = ticks(x, (0.0, 0.021), (1500, 2300), 0.012) + band(len(x), 1800, 6000, RNG) * env(x, 0.0005, 0.008) * 0.8
    save("crab_snip", y, 0.55)
    x = t(0.3)
    save("crab_tap", ticks(x, (0.0, 0.09, 0.15), (980, 1130, 900), 0.014), 0.42)
    x = t(0.36)  # Table manners.
    rng = np.random.default_rng(8)
    y = np.zeros(len(x))
    for at in rng.uniform(0, 0.26, 15):
        n = int(at * SR)
        k = x[:len(x) - n]
        y[n:] += band(len(k), rng.uniform(700, 1500), rng.uniform(2500, 5200), rng) * env(k, 0.0008, rng.uniform(0.004, 0.014)) * rng.uniform(0.3, 1)
    save("crab_munch", y, 0.45)
    x = t(0.9)  # Somebody trembling inside a tin.
    places = np.cumsum(np.random.default_rng(5).uniform(0.028, 0.05, 20))
    y = ticks(x, places[places < 0.8], (640, 1710, 690, 1630), 0.03) * np.sin(np.pi * np.clip(x / 0.88, 0, 1))
    save("crab_rattle", y, 0.42)


def buzz(x, f, bite=0.6):
    saw = sum(np.sin(2 * np.pi * np.cumsum(np.broadcast_to(f, x.shape)) / SR * k) / k for k in range(1, 14))
    return saw * (1 - bite + bite * np.sin(2 * np.pi * 31 * x) ** 2)


def wasp():
    x = t(0.7)  # Busy with itself.
    f = 172 + 9 * np.sin(2 * np.pi * 3.1 * x) + 16 * np.sin(np.pi * x / 0.7)
    save("wasp_hum", buzz(x, f, 0.4) * np.sin(np.pi * np.clip(x / 0.7, 0, 1)) ** 1.3, 0.36)
    x = t(0.46)
    f = 210 + 210 * np.clip(x / 0.4, 0, 1) ** 1.4
    save("wasp_angry", buzz(x, f) * np.clip(x / 0.04, 0, 1) * np.clip((0.46 - x) / 0.06, 0, 1), 0.46)
    x = t(0.14)
    save("wasp_sting", sweep(x, 2600 * np.exp(-x * 30) + 500) * env(x, 0.0008, 0.02) + band(len(x), 2500, 8000, RNG) * env(x, 0.0005, 0.01) * 0.6, 0.45)
    x = t(0.3)
    save("wasp_munch", ticks(x, np.arange(0, 0.24, 0.031), (2100, 1850, 2350), 0.007) * np.clip((0.3 - x) / 0.2, 0, 1), 0.3)
    x = t(0.8)  # Wet wings. They start, and don't.
    gate = np.clip(np.sin(2 * np.pi * (3.4 + 2.2 * x) * x) * 4, 0, 1)
    save("wasp_wet", (buzz(x, 128 + 44 * np.sin(2 * np.pi * 5 * x), 0.8) * gate + band(len(x), 500, 2600, RNG) * gate * 0.5) * np.clip((0.8 - x) / 0.2, 0, 1), 0.42)


def ponds():
    x = t(1.15)  # A sluice gate drops: the pin, the chain, and the gate on its sill.
    places = np.cumsum(np.linspace(0.036, 0.021, 26)) + 0.05
    y = ticks(x, (0.0,), (1240,), 0.05) * 1.4 + ticks(x, places[places < 0.74], (1900, 2350, 1720), 0.016) * 0.55
    k = np.maximum(0, x - 0.78)
    y += (sweep(x, 92 * np.exp(-k * 5) + 44) * env(k, 0.002, 0.16) + band(len(x), 120, 900, RNG) * env(k, 0.002, 0.08)) * (x > 0.78) * 1.5
    save("pond_gate", y, 0.72)

    x = t(0.7)  # A board that takes your weight.
    f = 210 + 90 * np.sin(np.pi * np.clip(x / 0.5, 0, 1)) + 20 * np.sin(2 * np.pi * 21 * x)
    y = sum(sweep(x, f * k) * a for k, a in ((1, 1), (2.03, 0.5), (3.1, 0.3))) * (0.4 + 0.6 * (np.sin(np.cumsum(f) * 2 * np.pi / SR / 6) > 0.1)) * np.sin(np.pi * np.clip(x / 0.6, 0, 1)) ** 1.6
    save("pond_plank", y + band(len(x), 400, 1600, RNG) * env(x, 0.02, 0.1) * 0.16, 0.36)

    sec = 3  # Water that has somewhere to go. Everything turns a whole number of times, so it has no seam.
    n = SR * sec
    x = np.arange(n) / SR
    turn = 2 * np.pi * x / sec
    y = band(n, 90, 520, RNG) * (0.75 + 0.25 * np.sin(turn * 7)) + band(n, 700, 3800, RNG) * (0.5 + 0.2 * np.sin(turn * 4 + 1) + 0.15 * np.sin(turn * 11)) * 0.6
    save("pond_rush", y, 0.6, fade=False)
    y = band(n, 900, 3400, RNG) * 0.5 + band(n, 300, 800, RNG) * 0.35  # A thin stream from a pipe.
    for i in range(24):
        at = i * sec / 24
        y += bubble(x, at + 0.02 * np.sin(i * 5), 380 + 60 * (i % 5), 760 + 90 * (i % 7), 0.03, 0.3) * (x < sec - 0.08)
    save("pond_pour", y, 0.3, fade=False)
    # An iron wheel with one flat side, on a rail.
    y = band(n, 120, 700, RNG) * 0.5
    for i in range(12):
        k = np.maximum(0, x - i * sec / 12)
        on = (x >= i * sec / 12) & (x < (i + 1) * sec / 12)
        y += (np.sin(2 * np.pi * 430 * k) * env(k, 0.001, 0.03) + np.sin(2 * np.pi * 1130 * k) * env(k, 0.001, 0.015) * 0.4) * on * (1.0 if i % 2 else 0.7)
    y += sum(np.sin(2 * np.pi * round(f * sec) / sec * x) * a for f, a in ((610, 0.05), (927, 0.04))) * (0.5 + 0.5 * np.sin(turn * 4))
    save("pond_cart", y, 0.42, fade=False)


if __name__ == "__main__":
    spitfish()
    crab()
    wasp()
    ponds()
    print("Wrote the sounds of the ponds")

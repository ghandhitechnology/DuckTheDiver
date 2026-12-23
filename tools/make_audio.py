"""Makes all placeholder sounds for the test room.

Run from the project folder:  python3 tools/make_audio.py
Needs numpy. Every file it writes can be replaced by a recorded sound with the same name.
"""
import os
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")
rng = np.random.default_rng(1)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def env(x, attack, decay):
    return np.minimum(1, x / max(attack, 1e-5)) * np.exp(-x / decay)


def tone(x, f0, f1=None, bend=0.05):
    f = f0 if f1 is None else f1 + (f0 - f1) * np.exp(-x / bend)
    return np.sin(2 * np.pi * np.cumsum(f * np.ones_like(x)) / SR)


def band(x, lo, hi):
    """Noise between two frequencies."""
    n = rng.standard_normal(len(x))
    f = np.fft.rfft(n)
    q = np.fft.rfftfreq(len(x), 1 / SR)
    f *= 1 / (1 + (lo / np.maximum(q, 1)) ** 4) * 1 / (1 + (q / hi) ** 4)
    n = np.fft.irfft(f, len(x))
    return n / (np.abs(n).max() + 1e-9)


def save(name, x, peak=0.8):
    x = x / (np.abs(x).max() + 1e-9) * peak
    fade = min(len(x), 400)
    x[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


def main():
    os.makedirs(OUT, exist_ok=True)
    x = t(0.34)  # Canopy snapping open: a cloth thump with a small spring ring.
    save("bloom", tone(x, 210, 72, 0.035) * env(x, 0.002, 0.075) * 1.2
         + band(x, 250, 2600) * env(x, 0.004, 0.05) * 0.8
         + tone(x, 1240) * env(x, 0.001, 0.06) * 0.1)
    x = t(0.6)
    save("bloom_big", tone(x, 190, 42, 0.07) * env(x, 0.002, 0.17) * 1.4
         + band(x, 120, 1800) * env(x, 0.004, 0.13))
    x = t(0.13)
    save("close", band(x, 900, 5200) * env(x, 0.002, 0.018)
         + tone(x, 520, 190, 0.02) * env(x, 0.001, 0.025) * 0.7)
    x = t(0.16)
    save("swing", band(x, 700, 3600) * np.sin(np.pi * np.clip(x / 0.13, 0, 1)) ** 2)
    x = t(0.2)
    save("hit", band(x, 200, 3000) * env(x, 0.001, 0.028) + tone(x, 250, 80, 0.03) * env(x, 0.001, 0.05))
    x = t(0.4)
    save("hit_big", band(x, 90, 2200) * env(x, 0.001, 0.07) + tone(x, 170, 45, 0.05) * env(x, 0.001, 0.13) * 1.5)
    x = t(0.24)
    save("block", tone(x, 320, 135, 0.03) * env(x, 0.001, 0.055)
         + band(x, 400, 2400) * env(x, 0.001, 0.03) * 0.7 + tone(x, 890) * env(x, 0.001, 0.045) * 0.25)
    x = t(0.95)  # The parry should ring out over everything else.
    save("parry", sum(tone(x, f) * env(x, 0.001, d) * a for f, d, a in
                      ((1318, 0.26, 1), (1976, 0.19, 0.6), (2637, 0.12, 0.4), (3951, 0.06, 0.25)))
         + band(x, 2000, 9000) * env(x, 0.001, 0.012) + tone(x, 180, 60, 0.03) * env(x, 0.001, 0.06))
    x = t(0.5)
    save("invert", band(x, 300, 4200) * env(x, 0.002, 0.05)
         + tone(x, 330, 760, 0.12) * env(x, 0.004, 0.13) * 0.55)
    x = t(0.17)
    save("jump", tone(x, 330, 600, 0.05) * env(x, 0.004, 0.045) * 0.5 + band(x, 500, 2000) * env(x, 0.004, 0.025) * 0.3, 0.45)
    x = t(0.12)
    save("land", band(x, 80, 700) * env(x, 0.001, 0.03), 0.55)
    x = t(0.2)
    save("dash", band(x, 500, 5200) * env(x, 0.012, 0.055), 0.6)
    x = t(0.3)  # A small, unhappy quack.
    wob = np.sign(tone(x, 640, 430, 0.09)) * 0.4 + tone(x, 640, 430, 0.09)
    save("hurt", wob * env(x, 0.004, 0.075) * (1 + 0.5 * tone(x, 46)))
    x = t(0.2)
    save("eat", (tone(x, 620, 960, 0.05) * env(x, 0.003, 0.05)), 0.5)
    x = t(0.7)
    save("heal", (tone(x, 523) * env(x, 0.02, 0.18) + tone(x, 784) * env(np.maximum(0, x - 0.09), 0.02, 0.2)
                  + tone(x, 1046) * env(np.maximum(0, x - 0.18), 0.02, 0.2)), 0.45)
    x = t(0.09)
    save("tell", tone(x, 1720, 2300, 0.03) * env(x, 0.002, 0.03), 0.42)
    x = t(0.24)
    save("peck", band(x, 500, 6000) * env(x, 0.008, 0.03) + tone(x, 145, 62, 0.03) * env(np.maximum(0, x - 0.02), 0.001, 0.05))
    x = t(0.62)  # Herons really do sound this rough.
    rough = np.sign(np.sin(2 * np.pi * np.cumsum(72 + 30 * np.sin(x * 9)) / SR))
    save("screech", (tone(x, 720, 470, 0.2) + 0.6 * tone(x, 1130, 760, 0.2) + band(x, 700, 3400) * 0.8)
         * (0.55 + 0.45 * rough) * env(x, 0.02, 0.22))
    x = t(0.3)
    save("flap", band(x, 90, 900) * np.sin(np.pi * np.clip(x / 0.22, 0, 1)) ** 2, 0.7)
    x = t(0.45)
    save("splash", band(x, 600, 5200) * env(x, 0.004, 0.09) + band(x, 150, 900) * env(x, 0.002, 0.05), 0.55)
    x = t(0.05)
    save("step", band(x, 200, 1600) * env(x, 0.001, 0.012), 0.2)
    x = t(6.0)  # Wind that loops without a click.
    a = band(x, 120, 620) * (0.6 + 0.4 * np.sin(2 * np.pi * x / 6.0)) + band(x, 500, 1500) * 0.16
    with wave.open(os.path.join(OUT, "wind.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((a / np.abs(a).max() * 0.5 * 32767).astype(np.int16).tobytes())
    # A swing through air: noise whose pitch rises and falls again.
    x = t(0.17)
    bow = np.sin(np.pi * np.clip(x / 0.15, 0, 1))
    save("cut", (band(x, 900, 3000) * bow ** 3 + band(x, 2600, 7600) * bow ** 7 * 0.9), 0.7)
    x = t(0.36)
    save("wheel", band(x, 600, 3400) * (np.sin(2 * np.pi * np.clip(x / 0.34, 0, 1)) ** 2) * (1.0 - 0.5 * x / 0.36), 0.7)
    x = t(0.55)
    save("slip", band(x, 1200, 7000) * np.exp(-((x - 0.09) / 0.05) ** 2) + 0.35 * tone(x, 1180, 1760, 0.12) * env(x, 0.05, 0.13)
         + 0.2 * tone(x, 2360) * env(np.maximum(0, x - 0.05), 0.02, 0.12), 0.7)
    # Newer sounds stay at the end, so the older ones come out the same every time.
    x = t(1.1)  # A blow so heavy you feel it.
    save("boom", tone(x, 96, 30, 0.1) * env(x, 0.002, 0.34) * 1.5 + band(x, 50, 420) * env(x, 0.003, 0.2)
         + band(x, 400, 2600) * env(x, 0.001, 0.035) * 0.6, 0.9)
    x = t(0.3)  # An empty tin can.
    save("clank", (tone(x, 1130) * env(x, 0.001, 0.06) + 0.7 * tone(x, 1790) * env(x, 0.001, 0.045)
                   + 0.5 * tone(x, 2710) * env(x, 0.001, 0.03) + band(x, 900, 5000) * env(x, 0.001, 0.014)), 0.5)
    x = t(0.3)
    save("pop", tone(x, 240, 720, 0.05) * env(x, 0.002, 0.05) + band(x, 300, 4200) * env(x, 0.001, 0.04)
         + tone(x, 150, 50, 0.04) * env(x, 0.001, 0.08), 0.7)
    x = t(0.45)  # A wasp going past.
    save("buzz", np.sign(tone(x, 250, 170, 0.2)) * np.sin(np.pi * np.clip(x / 0.43, 0, 1)) ** 2 * 0.5
         + band(x, 300, 2400) * np.sin(np.pi * np.clip(x / 0.43, 0, 1)) ** 2 * 0.3, 0.4)
    print("Wrote", len([f for f in os.listdir(OUT) if f.endswith(".wav")]), "sounds")


if __name__ == "__main__":
    main()

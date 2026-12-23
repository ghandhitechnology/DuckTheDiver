"""Black Rain: the plant flushes its waste. The siren has sounded, and what falls out of the clouds burns.

A loop of 16 bars of 4 at 72, the tempo of quiet_mud: this is the same swamp with a hand over its mouth. The low D
stays. Over it everything creeps upwards by half steps, D D Eb E F G, and falls back, Gb F E, and is never let out.

    bar 1      a low blow, and all of it is there at once, so it can come in quickly
    bars 1-8   heart (the duckling's pit-pat, but this one is much bigger), wood on strings, tremolo.
               Muted trumpets repeat the siren's own two notes, E up to C, bending like the siren does.
               The choir breathes in through bar 8, and does not breathe out.
    bars 9-14  far away the flock's song, wrong: A Eb E F Eb Cb Db instead of A D E F E C D. Even the open D has gone flat.
    bars 15-16 the choir breathes in again, higher. The last beat is empty. Then the blow of bar 1.

Harmony over the low D, two bars each:  Dm | Bb | Eb | Edim | Dm | Gm, Ebm | Bbm over D flat | A7 over C sharp
Nothing here is above about 3 kHz. That belongs to the rain.
"""
from world_kit import *

s = World(72, 4)
b = s.bar
CHORDS = "Dm Dm Bb Bb Ebmaj7 Ebmaj7 Edim Edim Dm Dm Gm Ebm Bbm Bbm C#dim C#dim".split()

# ------------------------------------------------------------------ the heart
heart = s.part("heart", "timpani", gain=-3, pan=0.0, near=0.35, high=420, loose=0.004)
for i in range(32):
    push = 0.6 + 0.4 * np.sin(np.pi * min(1, i / 27)) if i < 30 else 0.5
    n = "D2" if i < 24 else "F2" if i < 28 else "E2"
    heart.note(i * 2, n, 1.2, 62 * push + (18 if i == 0 else 0))
    if i < 31:
        heart.note(i * 2 + 0.38, n, 1.0, 46 * push)
    s.sound(i * 2, boom(1.6, 41) * (1.0 if i else 1.8) * push, gain=-14, near=0.2, name="chest")

# ------------------------------------------------------------------ strings that shake
low = s.part("low tremolo", "low_tremolo", gain=4, pan=0.25, near=0.42, high=2600)
low.sing(0, "D2:16 | D2:16 | D2:16 | Db2:8 | Db2:7", 60)
low.sing(0, "A2:8 | Bb2:24 | A2:8 | Bb2:23", 56)
low.sing(0, "F3:16 | G3:16 | F3:8 | G3:4 | Gb3:4 | F3:8 | G3:7", 54)
low.dyn("0:mf 1.5:p 16:p 30:mf 32:p 48:mf 55:mf 58:p 62.6:f 63.4:n 63.9:n")
creep = s.part("tremolo", "tremolo", gain=2, pan=-0.25, near=0.45, high=3000)
creep.sing(0, "D4:16 | Eb4:8 | E4:7.8 _:.2 | F4:8 | G4:4 | Gb4:4 | F4:8 | E4:7", 56)
creep.dyn("0:p 1.5:pp 16:p 30:mf 32:pp 48:mf 55:mf 58:p 62.6:f 63.4:n 63.9:n")
blow = s.part("low strings", "cellos", gain=2, pan=0.3, near=0.4, high=2200)
deep = s.part("basses", "basses", gain=5, pan=0.25, near=0.35)
for p, n in ((blow, "D2+A2"), (deep, "D2")):
    p.line(0, n + ":3", 90)
    p.line(b(5), ("D2+Bb2" if p is blow else "D2") + ":4", 70)
    p.line(b(9), n + ":3", 80)
    p.line(b(13), ("Db2+F2" if p is blow else "Db2") + ":7", 74)
    p.dyn("0:f 0.6:f 2:p 3.6:n 15.5:n 17:mp 20:n 31.8:n 32:mf 33.5:p 35.5:n 47.5:n 50:mp 54:mf 57:n")

# ------------------------------------------------------------------ wood
rng = np.random.default_rng(41)
STEPS = ("x..x..x...x..x..", "x..x..x...x.x...", "..x..x..x..x..x.", "x..x.xx...x..x.x")
KEYS = ((50, 57, 53), (50, 57, 53), (50, 58, 53), (50, 58, 53), (51, 58, 55), (51, 58, 55), (52, 58, 55), (52, 58, 55), (50, 57, 53), (50, 57, 53), (50, 58, 55), (51, 58, 54), (49, 58, 53), (49, 58, 53), (49, 58, 52), (49, 58, 52))
for bar in range(16):
    for i, c in enumerate(STEPS[bar % 4]):
        if c == "x" and not (bar == 15 and i > 7) and not (bar == 7 and i > 11):
            strong = (0.5 + 0.5 * np.sin(np.pi * bar / 15)) * (1.0 if i % 4 == 0 else 0.62) * rng.uniform(0.75, 1.0)
            y = tap(KEYS[bar][i % 3], int(rng.integers(1 << 30))) * strong
            side = rng.uniform(0.2, 0.7) * (1 if i % 2 else -1)
            s.sound(bar * 4 + i / 4 + rng.normal(0, 0.012), np.stack([y * (1 - max(0, side)), y * (1 + min(0, side))], 1), gain=-6, near=0.5, name="wood")

# ------------------------------------------------------------------ the siren, remembered by brass
mute = s.part("muted trumpets", "muted_trumpets", gain=11, pan=0.35, near=0.35, far=0.40, high=2600)
for bar, first, last in ((2, "E4", "C5"), (4, "C5", "E4"), (6, "Eb4", "C5"), (8, "E4", "Db5"), (10, "E4", "C5"), (12, "Eb4", "Bb4"), (14, "F4", "Db5")):
    mute.slide(b(bar), first, last, 3.2, 62, 0.22, 0.4)
    mute.dyn("%g:pp %g:mp %g:mp %g:n" % (b(bar), b(bar) + 1.2, b(bar) + 2.2, b(bar) + 4))
bones = s.part("muted trombones", "trombones", gain=6, pan=-0.35, near=0.5, high=900)
bones.sing(b(7), "E3+Bb3:7.6", 50)
bones.sing(b(13), "F3+Bb3:7.8", 54)
bones.sing(b(15), "E3+Bb3:6.8", 54)
bones.dyn("23.5:n 27:pp 31.4:mp 32:n 47.6:n 51:p 56:p 62.6:mf 63.2:n")

# ------------------------------------------------------------------ people holding their breath
choir = s.part("choir", "oohs", gain=5, pan=0.0, near=0.5, far=0.25, high=2400, width=1.2)
for voice in ("Bb3:7.5", "D4:7.5", "G4:7.5"):
    choir.sing(b(3), voice, 54, last=0.4)
for voice in ("Bb3:7.6", "E4:7.6", "G4:7.6"):
    choir.sing(b(7), voice, 58, last=0.3)
for voice in ("Bb3:4 | Bb3:3.6", "D4:4 | Eb4:3.6", "G4:4 | Gb4:3.6"):
    choir.sing(b(11), voice, 58, last=0.4)
choir.dyn("8:n 12:pp 15.4:p 15.6:n 23.8:n 28:p 31.6:mf 31.8:n 39.5:n 43:p 47.4:mp 47.7:n 56:n")
cry = s.part("voices", "aahs", gain=0, pan=0.0, near=0.5, far=0.25, high=2600, width=1.2)
for voice in ("G3:6.8", "Bb3:6.8", "E4:6.8", "G4:6.8", "C#5:6.8"):
    cry.sing(b(15), voice, 60, last=0.3)
cry.dyn("56:n 59:p 62.6:f 62.9:n")
for at, long in ((28.4, 2.7), (59.6, 3.2)):
    s.sound(at, breath(long * 0.8333, seed=int(at)), gain=-9, near=0.4, name="breath")

# ------------------------------------------------------------------ the flock's song, wrong
WRONG = "A3:4 | Eb4:2.7 E4:1.3 | F4:4 | Eb4:2.7 Cb4:1.3 | Db4:6.5"
far = s.part("horn", "horn", gain=5, pan=-0.4, near=0.08, far=0.85, high=2200)
far.sing(b(9), WRONG, 62)
far.dyn("31.5:p 36:mp 42:mf 48:mp 55:n")
glass = s.part("glass", "glass", gain=5, pan=0.4, near=0.1, far=0.8, high=2600)
glass.sing(b(9) + 0.3, WRONG, 50, shift=12)
glass.dyn("31.5:pp 40:p 48:p 56:n")

if __name__ == "__main__":
    if "check" in sys.argv:
        s.check(CHORDS, 64)
    else:
        s.save("black_rain", 64, quality=2.2, loud=-20, air=0.0, report="mix" in sys.argv)

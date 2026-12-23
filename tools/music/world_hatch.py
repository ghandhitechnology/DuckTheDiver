"""Hatch: the first music of the game. A heat lamp flares up one last time, and an egg that has slept for thirty years breaks.

It is played once, and other things are timed to it:

    0.0 s   The lamp. One high A, the note that every melody of this game begins with.
    1.5 s   A heart inside the egg: two short beats, pit-pat. Later they are the duckling's two steps.
    9.0 s   The shell breaks. F major, small and bright.
    10.5 s  It walks for the first time: pit-pat, hop: A A | F E | D ... and it lands on its nose.
    14.0 s  Plop. Nobody plays.
    15.0 s  Pit-pat, more carefully, and the second hop, a step higher: A A | G F | E.
    18.0 s  It looks up. The flock's song, A | D E | F | E C | D, horn and strings, wide.
    28.0 s  The open D. It stays, over G and then over D and A, which is how quiet_mud begins.
    30.5 s  quiet_mud starts underneath ("leave": 3.5), exactly on a bar. 34.0 s  The end. Its first
            harp drop falls a moment later, into the quiet.

Harmony:  A only | Dm | Bbmaj7 | C9sus || F | Bbmaj7 | Gm | (nothing) | C | F | Bb | Dm7 | Am7 | Gm9 | D A E
80 beats a minute as long as the duck is busy, 72 (as quiet_mud) from 18 s on.
"""
from world_kit import *

s = World(80, 3).pace(24, 72)
CHORDS = "Dm Dm Bbmaj7 C9sus F Bblyd Gm C Fmaj7 Bblyd Dm7 Am7 Gm9 Dmadd9 Dmadd9".split()

# ------------------------------------------------------------------ warmth
lamp = s.part("lamp", "violins", gain=7, pan=-0.2, near=0.6, high=8000, attack=0.7)
lamp.line(0, "A5:12.1", 50)
lamp.dyn("0:ppp 1:ppp 3:pp 6:ppp 9:pp 11.8:mp 12.3:n")
glow = s.part("glow", "glass", gain=0, pan=0.25, near=0.6, high=5000)
glow.line(1, "A4:11 ", 50)
glow.line(5, "D5:7", 44)
glow.dyn("1:n 4:ppp 9:p 11.8:mp 12.3:n")
heart = s.part("heart", "timpani", gain=-8, pan=0.0, near=0.4, high=700)
under = s.part("heart string", "pizz_low", gain=-9, pan=0.05, near=0.4, high=900)
for at, loud in ((2, 30), (5, 34), (8, 42), (9.5, 46), (10.5, 52), (11.25, 58)):
    for k, when in enumerate((0, 0.42)):
        heart.note(at + when, "A3", 0.6, loud - 8 * k)
        under.note(at + when, "A3", 0.8, loud + 4 - 8 * k)
shiver = s.part("tremble", "tremolo", gain=2, pan=0.15, near=0.5, high=5000)
shiver.sing(3, "A3:3 | F4:3 | G4:3", 50)
shiver.sing(3, "D4:3 | D4:3 | D4:3", 50)
shiver.dyn("2.8:n 5:ppp 8:pp 10.5:p 11.9:mp 12.3:n")
grow = s.part("strings", "violins2", gain=3, pan=-0.05, near=0.5)
grow.sing(6, "D5:3 | F5:1.5 G5:1.5", 56)
grow.dyn("6:n 8:pp 10:p 11.9:mf 12.2:n")
ground = s.part("cellos", "cellos", gain=2, pan=0.35, near=0.45)
ground.sing(3, "D3:3 | Bb2:3 | C3:3", 60)
cracks = s.part("celesta", "celesta", gain=-7, pan=0.2, near=0.5, far=0.10)
for at, n, loud in ((4.0, "E6", 34), (6.6, "A5", 36), (7.9, "F6", 40), (9.0, "D6", 42), (9.9, "G6", 44), (10.6, "C6", 46), (11.0, "D6", 50), (11.35, "F6", 54), (11.65, "G6", 58)):
    cracks.note(at, n, 2, loud)

# ------------------------------------------------------------------ the shell breaks
harp = s.part("harp", "harp", gain=-2, pan=-0.35, near=0.5, loose=0.004)
for i, n in enumerate("C4 D4 F4 G4 A4 C5 D5 F5 G5 A5 C6 D6 F6 G6".split()):
    harp.note(10.6 + i * 0.1, n, 1.0, 22 + i * 2.4)
harp.line(12, "F2+C3+F3+A3+C4+F4+A4+C5+F5:3", 74, roll=0.025)
shine = s.part("glockenspiel", "glockenspiel", gain=-9, pan=0.3, near=0.55, far=0.10)
shine.line(12, "A6:.5 F6:.5 C7:.5 A6:.5", 62)
cracks.line(12, "F6+A6+C7:1 A5:.25 C6:.25 F6:.25 A6:.25", 62)
tall = s.part("violins", "violins", gain=7, pan=-0.35, near=0.5)
tall.line(12, "A5+C6+F6:2.2", 80)
wide = s.part("violas", "violas", gain=5, pan=0.12, near=0.45)
wide.line(12, "F4+A4+C5:2.4", 76)
for p in (tall, wide):
    p.dyn("11.9:f 12.3:f 13.2:mp 14.2:n")
ground.line(12, "F2+C3:2.2", 76)
ground.dyn("2.9:n 5:pp 8:p 11.7:mp 12:f 12.4:f 14.2:n")
horns = s.part("horns", "horns", gain=2, pan=-0.3, near=0.5, far=0.10)
horns.line(12, "F3+C4+A4:2", 72)
choir = s.part("choir", "aahs", gain=5, pan=0.0, near=0.6, far=0.15, width=1.0)
choir.line(12, "A4+C5+F5:2", 66)
heart.note(12, "F2", 2, 66)
s.sound(6, cymbal(4.5, 1.0, 31, 6500), gain=-15, near=0.45, name="cymbal")

# ------------------------------------------------------------------ the first steps, and the first fall
duck = s.part("oboe", "oboe", gain=7, pan=0.0, near=0.38, far=0.04, high=7000, loose=0.02)
duck.sing(14, "A4:.6 A4:.4 | F5:2 E5:1 | D5:.3", 66)
duck.sing(20, "A4:.65 A4:.35 | G5:2 F5:1 | E5:4", 60)
duck.dyn("13.8:mp 15.2:mf 18:mf 19.5:p 20:pp 21:mp 23:mf 25:p 28:n")
low = s.part("plucked", "pizz_low", gain=1, pan=0.25, near=0.38)
high = s.part("plucked high", "pizz_high", gain=0, pan=-0.2, near=0.38, loose=0.02)
low.line(15, "Bb2:1 _:1 F3:1", 58)
high.line(15, "_:1 D4+F4:.6 _:.75 D4:.5", 50)
high.line(18.16, "A4:.1 F4:.1 D4:.1 Bb3:.1 G3:.1", 58)
low.line(18.667, "G2:1", 104)
tail = s.part("bassoon", "bassoon", gain=5, pan=0.1, near=0.35)
tail.note(18.667, "G2", 0.35, 60, scoop=140)
low.line(21, "C3:1 _:1 G3:1", 56)
high.line(21, "_:1 E4+G4:.6 _:.5 E4:.5", 48)
halo = s.part("halo", "violins2", gain=8, pan=-0.1, near=0.55)
halo.line(15, "D5+A5:3.1", 44)
halo.line(21, "C5+G5:3", 50)
halo.dyn("14.8:n 16:pp 17.6:p 18.1:pp 18.5:n 21:n 22:pp 24:mp 24.3:n")

# ------------------------------------------------------------------ and then the world
song = "A3:3 | D4:2 E4:1 | F4:3 | E4:2 C4:1 | D4:7.5"
horn = s.part("horn", "horn", gain=5.5, pan=-0.25, near=0.45, far=0.18)
horn.sing(24, song, 74)
horn.dyn("23.5:p 24.8:mp 28:mp 31:f 33:mf 35:mp 37:mp 39:p 41.4:pp 42.6:ppp")
horns.dyn("11.9:mf 12.4:mf 14.2:n")
v1 = s.part("first violins", "violins", gain=7, pan=-0.35, near=0.48)
v1.sing(24, song, 80, shift=24)
v1.dyn("23.5:pp 25:p 27:mp 30:mf 31.5:f 33:mf 35:mp 37:mp 39:p 41.4:pp 42.6:ppp")
v2 = s.part("second violins", "violins2", gain=5, pan=-0.1, near=0.48)
v2.sing(24, song, 78, shift=12)
v2.dyn("23.5:pp 25:p 27:mp 30:mf 31.5:f 33:mf 35:mp 37:mp 39:p 41.4:pp 42.6:ppp")
va = s.part("low violas", "violas", gain=2, pan=0.12, near=0.45)
va.sing(23, "C4:1 | E4:3 | D4:3 | F4:3 | G4:3 | F4:3 | E4:4.4", 72)
va.sing(24, "C4:3 | Bb3:3 | A3:3 | C4:3 | Bb3:3 | A3:4.4", 72)
va.dyn("22.8:n 24:p 27:mp 31:mf 35:mp 38:mp 39:p 41.4:pp 42.6:ppp")
vc = s.part("low cellos", "cellos", gain=2, pan=0.38, near=0.42)
vc.sing(24, "F2:3 | Bb2:3 | D3:3 | A2:3 | G2:3 | D3:4.4", 76)
vc.sing(24, "C3:3 | F3:3 | A2:3 | E3:3 | D3:3 | A2:4.4", 70)
vc.dyn("23.5:pp 25:p 27:mp 31:mf 35:mp 38:mp 39:p 41.4:pp 42.6:ppp")
cb = s.part("basses", "basses", gain=4, pan=0.3, near=0.4)
cb.sing(24, "F1:3 | Bb1:3 | D2:3 | A1:3 | G1:3 | D2:4.4", 74)
cb.dyn("23.5:pp 25:p 27:mp 31:f 35:mp 38:mp 39:p 41.4:pp 42.6:ppp")
harp.arp(24, "F2 C3 F3 A3 C4 E4 | Bb2 F3 A3 D4 A4 D4 | D3 A3 C4 F4 A4 F4 | A2 E3 G3 C4 E4 G4 | G2 D3 Bb3 D4 F4 G4", vel=58)
harp.line(39, "D3+A3+E4:3", 40, roll=0.18)
for voice in ("C5:3 | D5:3 | C5:3 | C5:3 | Bb4:3 | A4:3", "A4:3 | Bb4:3 | A4:3 | G4:3 | G4:3 | E4:3", "E4:3 | D4:3 | F4:3 | E4:3 | F4:3 | D4:3"):
    choir.sing(24, voice, 62)
choir.dyn("11.9:mf 12.4:mf 14.4:n 24:n 27:pp 31:p 34:p 38:ppp 41.5:n")
s.sound(26, cymbal(s.seconds(30) - s.seconds(26), 1.0, 33), gain=-19, near=0.45, name="cymbal")

if __name__ == "__main__":
    if "check" in sys.argv:
        s.check(CHORDS, 42.6)
        print("burst at %.3f s, fall at %.3f s, song at %.3f s, open D at %.3f s" % tuple(s.seconds(x) for x in (12, 18.667, 24, 36)))
    else:
        s.save("hatch", 41.16, quality=2.5, loud=-18.5, loop=False, fade=1.7, report="mix" in sys.argv)

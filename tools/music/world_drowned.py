"""Drowned: the village of the fishermen, up to its roofs in golden water. A bell under the surface, and one
old woman who stayed.

The song is one that people here might have sung, in D minor like quiet_mud, but in the old way, with C and
not C sharp. Four lines of four bars, and it fits in nine notes:

    a   A . G | F .e D | E . C | D . .        (half steps above D:  7 5 | 3 2 0 | 2 -2 | 0)
    b   D F A | C'. A | G .f G | A . .        (0 3 7 | 10 7 | 5 3 5 | 7)
    c   A . C'| D'. C'| Bb A G | A . .        (7 10 | 12 10 | 8 7 5 | 7)
    a   A . G | F .e D | E . C | D . .

Its last three notes are E C D: the end of the flock's song. The village and the ducks have lived next to each other for
a long time, and nobody knows any more who had it from whom.

    1-4    Water: a harp that rocks like a boat, and the bell.
    5-20   One viola sings all four lines, almost alone.      Dm Bb Am7 Dm | Dm F Gm7 Am7 | F Bb Gm Am7 | Dm Bb C Dm
    21-24  The duckling is here too: its first two hops, small, between the roofs.     Bbmaj7 Gm9 C9sus C
    25-32  The viola again. Low voices hum. Everything under it goes down: D Bb A G, and then Bb A C C.
    33-40  Line c, and everybody is there: choir, violins an octave higher, and the horns with the flock's song that
           they began in bar 29. As wide as the water.        F Bb Gm9 Am7 | Dm9 Bb C Dm
    41-44  Water. The bell.
"""
import re

from world_kit import *

s = World(80, 3, breathe=0.18, phrase=12)
b = s.bar
CHORDS = ("Dm9 Dm9 Dm9 Dm9 Dm Bblyd Am7 Dm9 Dm F Gm7 Am7 F Bbadd9 Gm9 Am7 Dm Bblyd C Dm9 Bblyd Gm9 C9sus C "
          "Dm9 Bblyd Am7 Gm9 Bbmaj7 F C7 C9sus Fmaj7 Bbadd9 Gm9 Am7 Dm9 Bblyd C Dm9 Dm9 Dm9 Dm9 Dm9").split()
A, B, C = "A4:2 G4:1 | F4:1.5 E4:.5 D4:1 | E4:2 C4:1 | D4:%s", "D4:1 F4:1 A4:1 | C5:2 A4:1 | G4:1.5 F4:.5 G4:1 | A4:%s", "A4:2 C5:1 | D5:2 C5:1 | Bb4:1 A4:1 G4:1 | A4:%s"

# ------------------------------------------------------------------ water
harp = s.part("harp", "harp", gain=-4, pan=-0.35, near=0.5, far=0.05, loose=0.016)
WAVE = ("D3 A3 E4 A4 E4 A3 | D3 A3 E4 _ _ _ | D3 A3 E4 A4 E4 A3 | D3 A3 _ _ _ _ |"
        "D3 A3 D4 F4 D4 A3 | Bb2 F3 D4 F4 D4 F3 | A2 E3 C4 E4 C4 E3 | D3 A3 E4 _ _ _ | D3 A3 D4 F4 D4 A3 | F2 C3 A3 C4 A3 C3 | G2 D3 Bb3 D4 Bb3 D3 | A2 E3 G3 _ _ _ |"
        "F2 C3 A3 C4 A3 C3 | Bb2 F3 C4 D4 C4 F3 | G2 D3 Bb3 D4 Bb3 D3 | A2 E3 G3 C4 _ _ | D3 A3 D4 F4 D4 A3 | Bb2 F3 D4 F4 D4 F3 | C3 G3 C4 E4 C4 G3 | D3 A3 E4 _ _ _ |"
        "Bb2 F3 A3 D4 A3 F3 | G2 D3 Bb3 D4 _ _ | C3 G3 Bb3 D4 Bb3 G3 | C3 G3 C4 E4 _ _ |"
        "D3 A3 D4 F4 D4 A3 | Bb2 F3 D4 F4 D4 F3 | A2 E3 C4 E4 C4 E3 | G2 D3 Bb3 D4 F4 D4 | Bb2 F3 A3 D4 F4 D4 | A2 F3 A3 C4 F4 C4 | C3 G3 C4 E4 G4 E4 | C3 G3 Bb3 D4 F4 G4 |"
        "F2 C3 A3 C4 E4 A4 | Bb2 F3 C4 D4 F4 Bb4 | G2 D3 Bb3 D4 F4 D4 | A2 E3 G3 C4 E4 C4 | D3 A3 D4 F4 A4 F4 | Bb2 F3 Bb3 D4 F4 D4 | C3 G3 C4 E4 C4 G3 | D3 A3 E4 _ _ _ |"
        "D3 A3 E4 A4 E4 A3 | D3 A3 E4 _ _ _ | D3 A3 E4 A4 _ _ | D3 A3 _ _ _ _")
harp.arp(0, WAVE, vel=50)
harp.dyn("0:-2 12:-3 60:-3 72:-2 88:0 97:4 108:2 117:-3 132:-3")
bell = s.part("bell under water", "bells", gain=-3, pan=0.3, near=0.15, far=0.75, high=950)
for bar, n, loud in ((1, "D4", 60), (3, "A3", 40), (8, "A3", 44), (16, "A3", 48), (21, "D4", 52), (28, "D4", 48), (33, "C4", 66), (37, "D4", 60), (41, "D4", 58), (43, "A3", 40)):
    bell.note(b(bar), n, 5.5, loud)
shine = s.part("light on the water", "glass", gain=4, pan=-0.2, near=0.5, far=0.2, high=4200)
shine.sing(0, "A5:12", 46)
shine.sing(b(20), "E5:3 | A5:3 | F5:3 | D5:3 | E5:3", 46)
shine.sing(b(40), "E5:3 | A5:12", 46)
shine.dyn("0:pp 5:p 11:pp 15:n 57:n 63:pp 70:pp 75:n 117:n 123:p 132:pp 136:n")

# ------------------------------------------------------------------ the old song
alone = s.part("solo viola", "viola", gain=5, pan=0.08, near=0.42, far=0.05)
alone.sing(b(5), A % "2.6 _:.4", 66)
alone.sing(b(9), B % "2.6 _:.4", 70)
alone.sing(b(13), C % "2.6 _:.4", 76)
alone.sing(b(17), A % "3.4", 64)
alone.dyn("11.8:p 13:mp 16:mf 21:mp 23:p 24:mp 28:f 32:mf 35:p 36:mf 40:ff 43:mf 47:p 48:mp 51:mf 56:mp 61:n")
alone.sing(b(25), A % "2.7 _:.3", 68)
alone.sing(b(29), B % "3 | A4:2.5", 76)
alone.dyn("71.6:p 73:mp 76:mf 81:mp 84:mp 88:f 93:f 97:mf 100:n")
old = s.part("solo cello", "cello", gain=5, pan=0.2, near=0.42, far=0.05)
old.sing(b(37), A % "4", 66, shift=-12)
old.dyn("107.5:n 109:mp 113:mf 117:mp 122:n")

# ------------------------------------------------------------------ the duckling, small
duck = s.part("oboe", "oboe", gain=7, pan=-0.3, near=0.30, far=0.35, high=5500)
duck.sing(b(20, 3), "A4:.5 A4:.5 | F5:2 E5:1 | D5:2 A4:.5 A4:.5 | G5:2 F5:1 | E5:3", 58)
duck.dyn("58.8:p 61:mp 65:p 67:mp 70:p 72:n")
box = s.part("celesta", "celesta", gain=-5, pan=0.3, near=0.4, far=0.25)
box.line(b(24, 3), "A5:.5 A5:.5", 40)

# ------------------------------------------------------------------ strings and voices
oohs = s.part("low voices", "oohs", gain=4, pan=0.0, near=0.55, far=0.15, high=3000, width=1.1)
for voice in ("A3:3 | A3:3 | G3:3 | Bb3:3 | A3:3 | C4:3 | Bb3:3 | D4:2.8", "F3:3 | F3:3 | E3:3 | F3:3 | F3:3 | F3:3 | G3:3 | G3:2.8"):
    oohs.sing(b(25), voice, 58)
oohs.dyn("72:n 77:p 84:p 90:mp 95:mf 97.5:n")
va = s.part("violas", "violas", gain=2, pan=0.12, near=0.45)
va.sing(b(13), "F3:3 | F3:3 | G3:3 | G3:3 | A3:3 | F3:3 | G3:3 | A3:3 | F3:3 | G3:3 | G3:3 | G3:3 | F3:3 | F3:3 | E3:3 | F3:3 | F3:3 | F3:3 | E3:3 | G3:3 | A3:3 | Bb3:3 | Bb3:3 | G3:3 | A3:3 | F3:3 | G3:3 | F3:4", 62)
va.sing(b(21), "D4:3 | D4:3 | F4:3 | E4:3 | A3:3 | A3:3 | G3:3 | Bb3:3 | D4:3 | C4:3 | Bb3:3 | D4:3 | C4:3 | D4:3 | D4:3 | C4:3 | D4:3 | D4:3 | C4:3 | A3:4", 62)
va.dyn("36:n 41:pp 47:ppp 60:pp 66:p 72:pp 84:p 92:mp 96:mf 100:f 107:mf 113:mp 118:pp 122.5:n")
vc = s.part("cellos", "cellos", gain=2, pan=0.36, near=0.42)
vc.sing(b(13), "F2:3 | Bb2:3 | G2:3 | A2:3 | D3:3 | Bb2:3 | C3:3 | D3:3 | Bb2:3 | G2:3 | C3:6 | D3:3 | Bb2:3 | A2:3 | G2:3 | Bb2:3 | A2:3 | C3:6 | F2:3 | Bb2:3 | G2:3 | A2:3 | D3:3 | Bb2:3 | C3:3 | D3:5", 66)
vc.dyn("36:n 41:pp 47:ppp 60:pp 66:p 72:pp 84:p 92:mp 96:mf 100:f 107:mf 113:mp 118:pp 123.5:n")
cb = s.part("basses", "basses", gain=3, pan=0.3, near=0.4)
cb.sing(b(1), "D2:12", 50)
cb.sing(b(21), "Bb1:3 | G1:3 | C2:6 | D2:3 | Bb1:3 | A1:3 | G1:3 | Bb1:3 | A1:3 | C2:6 | F1:3 | Bb1:3 | G1:3 | A1:3 | D2:3 | Bb1:3 | C2:3 | D2:15", 68)
cb.dyn("0:pp 5:p 10:pp 13:n 60:n 63:pp 72:p 84:p 92:mp 96:mf 100:f 107:mf 113:mp 118:p 126:pp 133:pp 136:n")
v2 = s.part("violins2", "violins2", gain=3, pan=-0.1, near=0.48)
v2.sing(b(21), "F4:3 | F4:3 | D4:3 | G4:3", 50)
v2.sing(b(29), B % "3 |" + C % "3 |" + A % "3", 80)
v2.dyn("60:n 65:pp 71:pppp 72:n 84:n 88:p 93:mp 96:mf 99:f 103:f 108:mf 113:mp 119:n")
v1 = s.part("violins", "violins", gain=4, pan=-0.35, near=0.48)
v1.sing(b(31), "D5:3 | F5:1.5 G5:1.5 |" + re.sub(r"\d(?=:)", lambda m: str(int(m[0]) + 1), C % "3 |" + A % "3"), 84)
v1.dyn("90:n 94:mp 96:mf 99:f 103:ff 107:mf 113:mp 119:n")
horns = s.part("horns", "horns", gain=4, pan=-0.3, near=0.45, far=0.2)
horns.sing(b(29), "A3:3 | D4:3 | E4:3 | F4:3 | E4:3 | C4:3 | D4:10", 72)
horns.dyn("84:pp 90:p 96:mf 101:f 107:mf 112:p 118:n")
choir = s.part("choir", "aahs", gain=1, pan=0.0, near=0.55, far=0.2, width=1.1)
for voice in (C % "3 |" + A % "3", "E4:3 | F4:3 | D4:3 | E4:3 | D4:3 | D4:3 | C4:3 | A3:3", "C4:3 | D4:3 | Bb3:3 | C4:3 | A3:3 | Bb3:3 | G3:3 | F3:3", "A3:3 | Bb3:3 | G3:3 | G3:3 | F3:3 | F3:3 | E3:3 | D3:3"):
    choir.sing(b(33), voice, 74)
choir.dyn("95:p 97:mf 100:f 103:f 107:mp 113:p 119:n")
drum = s.part("timpani", "timpani", gain=-9, pan=0.1, near=0.6)
drum.roll(b(32), b(33), "C3", 12, 62).note(b(33), "F2", 3, 70)
s.sound(b(30), cymbal(s.seconds(b(33)) - s.seconds(b(30)), 1.0, 44), gain=-16, near=0.45, name="cymbal")
s.sound(b(33), boom(5, 43.65), gain=-12, near=0.3, name="boom")

if __name__ == "__main__":
    if "check" in sys.argv:
        s.check(CHORDS, 132)
    else:
        s.save("drowned", 132, quality=2.3, loud=-20, report="mix" in sys.argv)

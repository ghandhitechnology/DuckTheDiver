"""Quiet Mud: the drowned swamp around the dead power plant. The first place in the game.

Here the duckling gets its own theme. It takes two small steps, pit-pat, and hops: a sixth, a seventh,
an octave high, always from the same place, each hop one step higher than the last, and lands a little
further than it started. It fits in one octave and anybody can hum it. In half steps above the note it
starts from (A here):

    0 0 | 8 . 7 | 5 . 0 0 | 10 . 8 | 7 . 0 0 | 12 . 10 | 8 5 7 | 3
    A A | F   E | D   A A | G    F | E   A A | A'   G  | F D E | C

It grows with the duck: when it is alone it stops at the octave. With the orchestra it dares a fourth
hop, a tenth high. The theme and the flock's song (A D E F E C D, one note to a bar) fit on top of each
other, so in the big moment they are both there at once: the horns are the flock, the violins are the
duck, and they do not hear each other. The flock's song stops on its open D, as always.

D minor that would rather be F major, 3/4, slow. 40 bars.

    1-4    Water. A low D and A, harp drops, one long note on a viola.
    5-12   The theme on an oboe, almost alone:        Dm  Dm/C  Gm/Bb  Am7 | F  Bb  F/C  C
    13-20  The horn, far away, has the flock's song. Strings begin underneath. The oboe tries one hop.
           F/A  Bb  Dm  C/E | Gm  Gm/C  Dm/A  A7sus
    21-30  Everything opens: violins with all four hops, horns, choir.
           Bbmaj7  Gm9  C  Fmaj7 | Am7  Dm7  Bbadd9  Gm9 | C9sus  F/C
    31-40  It closes over again. One cello remembers the first hop. Water.
"""
from world_kit import *

s = World(72, 3, breathe=0.16, phrase=12)
b = s.bar
CHORDS = ("Dm9 Dm9 Dm9 Dm9 Dm9 Dm7 Gm9 Am7 Fmaj9 Bblyd C9sus C6add9 F Bblyd Dm7 C6 Gm9 C9sus Dm9 A7sus "
          "Bblyd Gm9 C Fmaj9 Am7 Dm9 Bbadd9 Gm9 C9sus F Bbmaj9 Bbmaj9 Dm9 Dm9 Gm9 Gm9 Dm9 Dm9 Dm9 Dm9").split()

# ------------------------------------------------------------------ the water
basses = s.part("basses", "basses", gain=1, pan=0.3)
basses.sing(b(1), "D2:12", 52)
basses.sing(b(5), "D2:3 | C2:3 | Bb1:3 | A1:3 | F2:3 | Bb1:3 | C2:6", 54)
basses.sing(b(13), "A1:3 | Bb1:3 | D2:3 | E2:3 | G1:3 | C2:3 | A1:5.6", 62)
basses.sing(b(21), "Bb1:3 | G1:3 | C2:3 | F1:3 | A1:3 | D2:3 | Bb1:3 | G1:3 | C2:3 | C2:3", 82)
basses.sing(b(31), "Bb1:6 | D2:6 | G1:6 | D2:9", 56)
basses.dyn("0:n 6:mp 12:pp 15:p 30:pp 36:pp 45:p 54:p 57:mp 60:mp 72:f 81:f 84:mf 90:p 96:pp 108:pp 114:ppp 119.6:n")
harp = s.part("harp", "harp", gain=-1, pan=-0.4, near=0.55, loose=0.02)
harp.line(b(1), "D3+A3+E4:3 | _:1.5 A4:1.5 | _:3 | D3+A3:1 E4:2", 50, roll=0.2)
harp.line(b(5), "D3:1 A3:2 | _:3 | Bb2:1 G3:1 D4:1 | _:1.5 E4:1.5 | F3:1 C4:1 A4:1 | _:3 | C3:1 G3:1 F4:1 | _:1 E4:1 G4:1", 46, touch=2)
harp.line(b(13), "A2:1 F3:1 C4:1 | _:3 | D3:1 A3:1 D4:1 | _:3 | G2:1 D3:1 Bb3:1 | _:1.5 D4:1.5 | A2:1 F3:1 D4:1 | E3:1 G3:1 D4:1", 50, touch=2)
harp.arp(b(21), "Bb2 F3 A3 D4 F4 D4 | G2 D3 Bb3 D4 F4 D4 | C3 G3 C4 E4 G4 E4 | F2 C3 A3 C4 A3 C4 | A2 E3 G3 C4 E4 C4 | D3 A3 C4 F4 A4 F4 | Bb2 F3 C4 D4 F4 Bb4 | G2 D3 Bb3 D4 F4 A4 | C3 G3 Bb3 D4 F4 D4 | C3 F3 A3 C4 F4 C4", vel=66)
harp.line(b(31), "Bb2+F3+D4+A4:6 | _:1 D4:1 A3:1 | D3+A3:3 | G2+D3+Bb3:3 | _:1.5 D5:1.5 | D3+A3+E4:3 | _:2 A4:1 | _:3 | _:1 E4:2", 46, roll=0.2)
harp.dyn("0:-3 58:-4 62:-5 84:-4 90:-4 96:-5")
piano = s.part("piano", "piano", gain=-4, pan=-0.05, near=0.55)
piano.line(b(3), "_:2 A5:1 | E5:3", 34)
piano.line(b(21), "Bb1+Bb2:3 | G1+G2:3 | C2+C3:3 | F1+F2:3 | A1+A2:3 | D2+D3:3 | Bb1+Bb2:3! | G1+G2:3 | C2+C3:3 | C2+C3:3?", 62)
piano.line(b(35), "_:2 F5:1 | D5:3 | _:3 | _:3 | _:1 A5:2", 32)

# ------------------------------------------------------------------ the duckling
duck = s.part("oboe", "oboe", gain=5, pan=-0.08, near=0.45, far=0.05, high=6500)
duck.sing(b(4, 3), "A4:.5 A4:.5 | F5:2 E5:1 | D5:2 A4:.5 A4:.5 | G5:2 F5:1 | E5:2 A4:.5 A4:.5 | A5:2 G5:1 | F5:1 D5:1 E5:1 | C5:4.5", 66)
duck.sing(b(18, 3), "A4:.5 A4:.5 | F5:2 E5:1 | D5:2.6", 62)
duck.dyn("10:p 12:mp 16:p 18:mf 22:p 24:f 27:mf 30:mp 34:n 52:n 53:p 54:mp 58:p 59.8:n")
echo = s.part("celesta", "celesta", gain=-7, pan=0.25, near=0.5, far=0.15)
echo.line(b(12), "_:1 C6:1 A5:1 | _:3", 40)
echo.line(b(21), "D6:3 | _:3 | G6:3 | _:3 | C6:3 | _:3 | F6:3", 40)

# ------------------------------------------------------------------ the flock, passing
horn = s.part("horn", "horn", gain=5, pan=-0.35, near=0.35, far=0.40)
horn.sing(b(13), "A3:3 | D4:2 E4:1 | F4:3 | E4:2 C4:1 | D4:5", 58)
horn.dyn("36:pp 39:p 43:mp 48:p 53:n")
horns = s.part("horns", "horns", gain=2.5, pan=-0.3, near=0.5, far=0.15)
horns.sing(b(21), "A3:3 | D4:3 | E4:3 | F4:3 | E4:3 | C4:3 | D4:9 | C4:2.6", 74)
horns.dyn("60:p 66:mp 72:mf 78:f 84:mf 87:p 89.6:n")

# ------------------------------------------------------------------ strings
violas = s.part("violas", "violas", gain=-1, pan=0.12, near=0.42)
violas.sing(b(2), "A3:8", 50)
violas.sing(b(8), "C4:3 | C4:3 | D4:3 | D4:3 | C4:3", 50)
violas.sing(b(8), "G3:3 | A3:3 | F3:3 | G3:6", 50)
violas.sing(b(13), "C4:3 | D4:3 | D4:3 | C4:3 | Bb3:3 | D4:3 | D4:6", 62)
violas.sing(b(13), "F3:3 | F3:3 | A3:3 | G3:3 | G3:3 | G3:3 | F3:3 | G3:3", 62)
violas.sing(b(21), "F4:3 | F4:2 D4:1 | C4:3 | C4:3 | C4:3 | F4:3 | F4:3 | D4:3 | D4:3 | F4:3", 76)
violas.sing(b(21), "D4:3 | Bb3:3 | G3:3 | A3:3 | G3:3 | A3:3 | C4:3 | Bb3:3 | Bb3:3 | A3:3", 76)
violas.sing(b(31), "D4:6 | E4:3 | D4:3 | D4:6 | A3:7", 52)
violas.sing(b(31), "A3:6 | A3:6 | G3:6", 52)
violas.dyn("3:n 7:mp 12:pppp 21:pppp 24:p 30:mp 35:p 39:p 48:p 54:mp 60:mp 72:f 81:f 86:mf 90:p 96:pp 108:pp 112:pp 116:n")
cellos = s.part("cellos", "cellos", gain=-0.5, pan=0.38, near=0.4)
cellos.sing(b(9), "F2:3 | Bb2:3 | C3:6", 50)
cellos.sing(b(13), "A2:3 | Bb2:3 | D3:3 | E3:3 | G2:3 | C3:3 | A2:2 G2:1 | A2:3", 64)
cellos.sing(b(21), "Bb2:3 | G2:3 | C3:3 | F2:2 G2:1 | A2:3 | D3:3 | Bb2:3 | G2:3 | C3:3 | C3:3", 80)
cellos.dyn("24:n 30:p 35:pp 39:p 48:p 54:mp 60:mp 72:f 81:f 86:mf 89.8:n")
v1 = s.part("violins", "violins", gain=3, pan=-0.35, near=0.45)
v1.sing(b(20, 3), "A4:.5 A4:.5 | F5:2 E5:1 | D5:2 A4:.5 A4:.5 | G5:2 F5:1 | E5:2 A4:.5! A4:.5! | A5:2 G5:1 | F5:2 A4:.5! A4:.5! | C6:2! Bb5:1 | A5:2 G5:1 | F5:1 D5:1 E5:1 | C5:3", 80)
v1.dyn("58:p 60:mp 64:mp 66:mf 70:mf 72:f 76:mf 78:ff 81:f 84:mf 87:mp 90:n")
v2 = s.part("violins2", "violins2", gain=1, pan=-0.12, near=0.45)
v2.sing(b(15), "F4:3 | G4:3 | F4:3 | F4:3 | F4:3 | E4:3", 58)
v2.sing(b(21), "D5:3 | G4:3 | E5:2 D5:1 | C5:3 | E5:3 | D5:2 A4:.5! A4:.5! | F5:3 | D5:3 | Bb4:3 | A4:3", 76)
v2.dyn("42:n 48:pp 57:p 60:mp 66:mf 72:mf 78:f 82:f 86:mp 90:n")
air = s.part("high violins", "violins", gain=4, pan=-0.3, near=0.55, high=7000)
air.sing(b(31), "A5:9 | A5:3 | D5+G5:6 | A5:8", 46)
air.dyn("88:n 93:pp 102:pp 105:pp 110:ppp 116:n")
choir = s.part("choir", "aahs", gain=-6, pan=0, near=0.55, far=0.15, width=1.0)
for voice in ("C5:3 | C5:3 | F5:3 | D5:3 | D5:3 | C5:2.8", "G4:3 | A4:3 | C5:3 | Bb4:3 | Bb4:3 | A4:2.8", "E4:3 | F4:3 | F4:3 | F4:3 | F4:3 | F4:2.8", "C4:3 | D4:3 | D4:3 | D4:3 | D4:3 | C4:2.8"):
    choir.sing(b(25), voice, 70)
choir.dyn("72:pp 75:mp 78:f 81:mf 84:mp 87:p 89.8:n")
oohs = s.part("low voices", "oohs", gain=-2, pan=0.05, near=0.55, far=0.15, width=1.0)
oohs.line(b(21), "D4+F4:3 | Bb3+D4:3 | G3+C4+E4:3 | A3+C4:3", 60, touch=1.04)
oohs.dyn("60:n 64:p 70:p 73:n")
alone = s.part("cello", "cello", gain=6, pan=0.2, near=0.45, far=0.08)
alone.sing(b(32, 3), "A2:.5 A2:.5 | F3:2 E3:1 | D3:3 | _:2 A2:.5 A2:.5 | G3:2 F3:1 | D3:5", 60)
alone.dyn("95:p 97:mf 101:p 104:p 106:mp 112:n")

drum = s.part("timpani", "timpani", gain=-9, pan=0.1, near=0.6)
drum.roll(b(26, 2.5), b(27), "Bb2", 12, 66).note(b(27), "Bb2", 3, 76)
s.sound(b(23), cymbal(s.beat * 12 / 0.8, 0.8, 7), gain=-15, near=0.4, name="cymbal")
s.sound(b(27), boom(5, 46.2), gain=-10, near=0.3, name="boom")

if __name__ == "__main__":
    if "check" in sys.argv:
        s.check(CHORDS, 120)
    else:
        s.save("quiet_mud", 120, quality=2.5, loud=-20, report="mix" in sys.argv)

"""Title: dusk over the swamp. The flock passes overhead with one place empty, and a small white duck looks up.

The flock's song is A D E F E C D and always stops on that open D. In 3/4 it breathes like slow wings:

    A . . | D . E | F . . | E . C | D . . | . . .

    1-8    One piano, nothing else.      Dm  Bb  F/A  C  Gm  Bb
    8-12   The duck (an oboe) answers with its own two steps and a hop, twice, over strings that are
           hardly there.                 Bb  Gm9  C  Am7
    13-16  Something is coming: the strings climb C D F G over Dm7 Bb Gm9 C9sus, and the A they climb to is
           the first note of the song.
    17-22  The whole orchestra. The same tune that was in D minor now stands in F major, like the horizon
           opening:                      F  Bb  Dm7  C  Gm9  Bb
    23-26  Again, and higher, with D flat under the top note: Dm9  Bb  Dbmaj7  C. But where the last D
           should come there is nothing. That is the empty place in the flock. What stays is a B flat and
           an F with the note in the middle missing.
    28-32  Very softly the duck hops: F, E, and D. The missing note was its own.
"""
from world_kit import *

s = World(76, 3, breathe=0.14, phrase=12)
b = s.bar
CHORDS = "Dm Bblyd F C Gm Bbmaj9 Bbmaj9 Bbmaj9 Bblyd Gm9 C Am7 Dm7 Bbmaj7 Gm9 C9sus F Bblyd Dm7 C Gm9 Bbmaj9 Dm9 Bblyd Dbmaj7 C Bb5 Bb5 Bblyd Gm9 Dm9 Dm9".split()

# ------------------------------------------------------------------ one piano
piano = s.part("piano", "piano", gain=2, pan=-0.05, near=0.5, far=0.10)
piano.line(b(1), "A4:3 | D5:2 E5:1 | F5:3! | E5:2 C5:1 | D5:7", 62)
piano.line(b(1), "D3+A3:3 | Bb2:1 F3:2 | A2:1 F3:1 C4:1 | C3:1 G3:2 | G2:1 D3:1 Bb3:1 | Bb2:1 F3:1 A3:1 | _:3 | D3:3", 44)
piano.line(b(9), "_:3 | _:3 | _:3 | _:3 | D2+D3:3 | Bb1+Bb2:3 | G1+G2:3 | C2+C3:3", 46)
piano.line(b(17), "F1+F2:3! | Bb1+Bb2:3 | D2+D3:3 | C2+C3:3 | G1+G2:3 | Bb1+Bb2:3 | D2+D3:3! | Bb1+Bb2:3 | Db2+Db3:3! | C2+C3:2.6", 78)
piano.line(b(31), "D3+A3:5", 28)

# ------------------------------------------------------------------ the duck
duck = s.part("oboe", "oboe", gain=6, pan=0.1, near=0.45, far=0.06, high=6500)
duck.sing(b(8, 3), "A4:.5 A4:.5 | F5:2 E5:1 | D5:2 A4:.5 A4:.5 | G5:2 F5:1 | E5:4", 64)
duck.sing(b(28, 3), "A4:.5 A4:.5 | F5:2 E5:1 | D5:5.5", 56)
duck.dyn("22:p 25:mp 28:p 30:p 32:mf 36:p 39.6:n 82:n 82.8:p 85:mp 87:p 90:pp 95.6:n")
box = s.part("music box", "music_box", gain=-6, pan=0.22, near=0.5, far=0.15)
box.line(b(28, 3), "A5:.5 A5:.5 | F6:2 E6:1 | D6:4", 40)

# ------------------------------------------------------------------ the song, whole orchestra
song = "A5:3 | D6:2 E6:1 | F6:3 | E6:2 C6:1 | D6:5.4 _:.6 | A5:3! | D6:2 E6:1! | F6:3! | E6:2 C6:.86"
v1 = s.part("violins", "violins", gain=4, pan=-0.35, near=0.45)
v1.sing(b(13), "C5:3 | D5:3 | F5:3 | G5:3", 66)
v1.sing(b(17), song, 86)
v2 = s.part("violins2", "violins2", gain=2, pan=-0.12, near=0.45)
v2.sing(b(9), "D5:3 | G4:3 | C5:3 | C5:3 | A4:3 | A4:3 | Bb4:3 | D5:3", 58)
v2.sing(b(17), song, 84, shift=-12)
v1.dyn("36:ppp 40:p 45:mp 48:f 54:ff 60:mf 65:mp 66:f 72:ff 77.6:ff 78:mf")
v2.dyn("22:n 27:p 34:pp 36:p 42:p 45:mp 48:f 54:ff 60:mf 65:mp 66:f 72:ff 77.6:ff 78:mf")
air = s.part("high violins", "violins", gain=5, pan=-0.3, near=0.6, high=7000)
air.sing(b(5), "D6:6 | A5:6 | A5:3 | A5:3 | G5:3 | G5:3", 44)
air.dyn("12:n 18:ppp 24:pp 30:pp 34:ppp 36:n")

horns = s.part("horns", "horns", gain=2, pan=-0.3, near=0.5, far=0.15)
horns.sing(b(15), "D4:3 | C4:3", 56)
horns.sing(b(17), "A3:3 | D4:3 | F4:3 | E4:2 C4:1 | D4:2 F4:1 | A4:3 | D5:3 | Bb4:3 | Ab4:3 | G4:2.86", 84)
horns.dyn("42:pp 47:mp 48:f 54:f 60:mf 63:mf 66:f 72:ff 77.6:ff 78:mf")
bones = s.part("trombones", "trombones", gain=3, pan=0.25, near=0.5, high=2800)
bones.sing(b(17), "F3:3 | F3:3 | F3:3 | E3:3 | D3:3 | F3:3 | F3:3 | F3:3 | F3:3 | E3:2.86", 60)
bones.sing(b(17), "C3:3 | D3:3 | A2:3 | G2:3 | Bb2:3 | D3:3 | A2:3 | D3:3 | Ab2:3 | G2:2.86", 60)
bones.dyn("48:mp 60:p 66:mf 77.6:f 78:mp")
choir = s.part("choir", "aahs", gain=-5, pan=0, near=0.55, far=0.18, width=1.0)
for voice in ("C5:3 | D5:3 | C5:3 | C5:3 | D5:3 | D5:3 | F5:3 | D5:3 | F5:3 | E5:2.8", "A4:3 | Bb4:3 | A4:3 | G4:3 | Bb4:3 | A4:3 | D5:3 | Bb4:3 | C5:3 | C5:2.8",
              "F4:3 | F4:3 | F4:3 | E4:3 | G4:3 | F4:3 | A4:3 | F4:3 | Ab4:3 | G4:2.8", "C4:3 | D4:3 | C4:3 | C4:3 | D4:3 | D4:3 | F4:3 | D4:3 | Ab3:3 | E4:2.8"):
    choir.sing(b(17), voice, 74)
choir.dyn("48:mf 54:f 60:mp 66:mf 72:ff 77.6:ff 78:mf")

violas = s.part("violas", "violas", gain=0, pan=0.12, near=0.42)
violas.sing(b(9), "F4:3 | D4:3 | E4:3 | E4:3 | F4:3 | F4:3 | D4:3 | F4:3 | F4:3 | F4:3 | F4:3 | G4:3 | Bb4:3 | A4:3 | F4:3 | F4:3 | F4:3 | E4:2.86", 66)
violas.sing(b(9), "A3:3 | Bb3:3 | G3:3 | G3:3 | A3:3 | D4:3 | Bb3:3 | D4:3 | C4:3 | D4:3 | C4:3 | C4:3 | D4:3 | D4:3 | A3:3 | D4:3 | C4:3 | C4:2.86", 66)
violas.dyn("23:n 27:p 36:pp 42:p 48:f 60:mf 66:f 77.6:f 78:mp")
cellos = s.part("cellos", "cellos", gain=1, pan=0.38, near=0.4)
cellos.sing(b(9), "Bb2:3 | G2:3 | C3:3 | A2:3 | D3:3 | Bb2:3 | G2:3 | C3:3 | F2:3 | Bb2:3 | D3:3 | C3:3 | G2:3 | Bb2:3 | D3:3 | Bb2:3 | Db3:3 | C3:2.86", 70)
cellos.dyn("23:n 27:p 36:p 42:mp 48:f 60:mf 66:f 77.6:ff 78:mp")
basses = s.part("basses", "basses", gain=1, pan=0.3)
basses.sing(b(13), "D2:3 | Bb1:3 | G1:3 | C2:3 | F1:3 | Bb1:3 | D2:3 | C2:3 | G1:3 | Bb1:3 | D2:3 | Bb1:3 | Db2:3 | C2:2.86", 76)
basses.dyn("36:ppp 42:mp 48:f 60:mf 66:f 77.6:ff 78:mp")
left = s.part("what stays", "violas", gain=6, pan=0.2, near=0.5)  # B flat and F, and no D.
left.line(b(27), "Bb3+F4:6 | F4:3 | F4:2", 44)
left.line(b(27), "_:6 | Bb3:3 | A3:4", 44)
left.dyn("77.5:ppp 82:pp 90:ppp 94:n")

harp = s.part("harp", "harp", gain=-6, pan=-0.45, near=0.5, loose=0.016)
harp.line(b(9), "Bb2+F3+D4:3 | G2+D3+Bb3:3 | C3+G3+E4:3 | A2+G3+C4:3", 48, roll=0.14)
harp.arp(b(13), "D3 F3 A3 C4 F4 C4 | Bb2 F3 A3 D4 F4 D4 | G2 D3 Bb3 D4 F4 D4 | C3 G3 Bb3 D4 F4 G4", vel=60)
harp.arp(b(17), "F2 C3 F3 A3 C4 F4 A4 F4 C4 A3 F3 C3 | Bb2 D3 F3 Bb3 D4 F4 Bb4 F4 D4 Bb3 F3 D3 | D3 F3 A3 C4 F4 A4 C5 A4 F4 C4 A3 F3 | C3 E3 G3 C4 E4 G4 C5 G4 E4 C4 G3 E3 |"
                "G2 D3 G3 Bb3 D4 G4 Bb4 G4 D4 Bb3 G3 D3 | Bb2 D3 F3 A3 D4 F4 A4 F4 D4 A3 F3 D3 | D3 F3 A3 D4 F4 A4 D5 A4 F4 D4 A3 F3 | Bb2 D3 F3 Bb3 D4 F4 Bb4 F4 D4 Bb3 F3 D3 |"
                "Db3 F3 Ab3 C4 F4 Ab4 C5 Ab4 F4 C4 Ab3 F3 | C3 E3 G3 C4 E4 G4 C5 G4 E4 C4 _ _", step=0.25, vel=70)
harp.dyn("24:2 34:2 48:0 78:0 80:-6")

drum = s.part("timpani", "timpani", gain=-9, pan=0.1, near=0.6)
drum.roll(b(15, 2), b(17), "C3", 10, 78).note(b(17), "F2", 3, 90)
drum.roll(b(24, 2), b(25), "Bb2", 20, 78).note(b(25), "Db3", 3, 88)
bell = s.part("bell", "bells", gain=-9, pan=0.4, near=0.1, far=0.8, high=3200)  # The plant's old shift bell, across the water.
bell.note(b(17), "F3", 6, 66).note(b(23), "F3", 6, 60).note(b(25), "F3", 3, 74)
s.sound(b(12, 2), cymbal(s.beat * 14 / 0.9, 0.9, 11), gain=-13, near=0.4, name="cymbal")
s.sound(b(22, 1), cymbal(s.beat * 9 / 0.9, 0.9, 12), gain=-13, near=0.4, name="cymbal")
s.sound(b(17), boom(5, 43.65), gain=-9, near=0.3, name="boom")
s.sound(b(25), boom(5, 34.6 * 1.26), gain=-9, near=0.3, name="boom")

if __name__ == "__main__":
    if "check" in sys.argv:
        s.check(CHORDS, 96)
    else:
        s.save("title", 96, loud=-18.5, valley=7.0, report="mix" in sys.argv)

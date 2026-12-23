"""After the Rain: the city when the dog has gone home. The radio is quiet and nobody howls any more.

For the first time the waltz is whole. The radio always left a hole in bars 4, 8, 12 and 15, and he always
answered from the other end of the city. Now they sit in the same room.

    E . C | B C D | C . A | (E A .) | D . F | E D C | B . E | (B G# .) |
    E . C | B C D | C . E | (A C .) | D C B | A G# B | (E . . | A . .)

    1-16   A piano plays what the radio played, slowly, in the old harmony (Am E7 Am ...). A cello, very close,
           plays what he sang, with his slides.
    17-32  Strings play both in one line. The harmony has let go of its E7 and leans to C major:
           C  G/B  Am7  Fmaj7 | Dm7  C/E  Em7  E7 | Am  G/B  C  F | Dm7  E7  Fmaj7  A(sus4)
           The horns carry the flock's song under it, one note to a bar. Its open D is still there in bar 32,
           and for once it is allowed to sink, to C sharp.
    33-40  A major. The duckling's theme in major, on the oboe: three hops, and it stays up there.
"""
from world_kit import *

s = World(84, 3, breathe=0.20, phrase=12)
b = s.bar
CHORDS = ("Am E7 Am Am Dm Am E7 E7 Am E7 Am7 Fmaj7 Dm E7 Am Am C Gadd9 Am7 Fmaj7 Dm7 Cadd9 Em7 E7 Am Gadd9 C F Dm7 E7 Fmaj7 Asus A A F#m7 Dmaj7 E9sus E9sus A Aadd9").split()

piano = s.part("piano", "piano", gain=-5, pan=-0.08, near=0.42, far=0.05)
piano.line(b(1), "E5:2 C5:1 | B4:1 C5:1 D5:1 | C5:2 A4:1 | _:3 | D5:2 F5:1 | E5:1 D5:1 C5:1 | B4:2 E4:1 | _:3 |"
                 "E5:2 C5:1 | B4:1 C5:1 D5:1 | C5:2 E5:1 | _:3 | D5:1 C5:1 B4:1 | A4:1 G#4:1 B4:1 | _:6", 66)
piano.line(b(1), "A2:1 E3:1 C4:1 | G#2:1 E3:1 D4:1 | A2:1 E3:1 C4:1 | A2:1 C3:1 E3:1 | D3:1 A3:1 F4:1 | C3:1 A3:1 E4:1 | B2:1 G#3:1 D4:1 | E2:1 B2:1 D3:1 |"
                 "A2:1 E3:1 C4:1 | G#2:1 E3:1 D4:1 | G2:1 E3:1 C4:1 | F2:1 C3:1 A3:1 | D3:1 A3:1 F4:1 | E3:1 B3:1 D4:1 | A2:1 E3:1 C4:1 | A2:1 E3:2", 40, touch=1.5)
piano.line(b(17), "C3:1 G3:1 E4:1 | B2:1 G3:1 D4:1 | A2:1 G3:1 C4:1 | F2:1 C3:1 A3:1 | D3:1 A3:1 F4:1 | E3:1 G3:1 C4:1 | G2:1 E3:1 B3:1 | G#2:1 E3:1 B3:1 |"
                  "A2:1 E3:1 C4:1 | B2:1 G3:1 D4:1 | C3:1 G3:1 E4:1 | F2:1 C3:1 A3:1 | D3:1 A3:1 F4:1 | E3:1 B3:1 D4:1 | F2:1 C3:1 A3:1 | A2:1 E3:2", 50, touch=1.5)
piano.line(b(33), "A2:1 E3:1 C#4:1 | A2:1 E3:1 C#4:1 | F#2:1 C#3:1 A3:1 | D3:1 A3:1 F#4:1 | E2:1 B2:1 F#3:1 | E3:1 A3:1 B3:1 | A2+E3:1 C#4:1 E4:1 | B4:3", 42, touch=1.6)

# ------------------------------------------------------------------ the dog
dog = s.part("cello", "cello", gain=5, pan=0.2, near=0.42, far=0.05)
dog.slide(b(4), "E3", "A3", 3.6, 66, 0.12, 0.30)
dog.slide(b(8), "B3", "G#3", 3.4, 66, 0.16, 0.28)
dog.slide(b(12), "A3", "C4", 3.5, 70, 0.16, 0.28)
dog.slide(b(15), "E4", "A3", 6.0, 70, 0.16, 0.24)
dog.dyn("8.5:n 10:mp 12:mp 13.4:pp 20.5:pp 22:mp 24:mp 25.3:pp 32.5:pp 34:mf 36:mp 37.3:pp 41.6:p 43.5:mf 46:p 48:n 96:n")
dog.sing(b(33), "A2:9 | D3:3 | E3:6 | A2:5", 56)
dog.dyn("99:p 108:mp 114:p 119:n")

# ------------------------------------------------------------------ both in one line
line = ("E5:2 C5:1 | B4:1 C5:1 D5:1 | C5:2 A4:1 | E4:1 A4:2 | D5:2 F5:1 | E5:1 D5:1 C5:1 | B4:2 E4:1 | B4:1 G#4:2 |", "E5:2 C5:1 | B4:1 C5:1 D5:1 | C5:2 E5:1! | A4:1 C5:2! | D5:1 C5:1 B4:1 | A4:1 G#4:1 B4:1 | E5:3 | A4:5")
v1 = s.part("violins", "violins", gain=4, pan=-0.35, near=0.45)
v1.sing(b(17), line[0], 68)
v1.sing(b(25), line[1], 80, shift=12)
v1.dyn("46:pp 49:p 54:mp 59:p 63:mp 69:mp 72:mp 78:mf 81:f 84:mf 87:mp 91:mf 94:p 98.5:n")
v2 = s.part("violins2", "violins2", gain=0.5, pan=-0.12, near=0.45)
v2.sing(b(9), "C5:3 | B4:3 | C5:3 | C5:3 | A4:3 | B4:3 | C5:5", 48)
v2.sing(b(17), "G4:3 | G4:3 | G4:2 E4:1 | C4:3 | A4:3 | G4:3 | G4:3 | E4:3", 58)
v2.sing(b(25), line[1], 76)
v2.dyn("24:n 30:p 36:pp 40:ppp 44:n 48:pp 54:p 59:pp 63:p 69:p 72:mp 81:f 84:mf 87:mp 91:mf 94:p 98.5:n")
violas = s.part("violas", "violas", gain=1, pan=0.12, near=0.42)
violas.sing(b(9), "E4:3 | D4:3 | E4:3 | E4:3 | F4:3 | D4:3 | E4:5", 48)
violas.sing(b(17), "E4:3 | D4:3 | C4:3 | A3:3 | F4:3 | E4:3 | E4:3 | D4:3 | E4:3 | D4:3 | E4:3 | F4:3 | F4:3 | D4:3 | C4:3 | E4:9", 62)
violas.sing(b(17), "C4:3 | B3:3 | E3:3 | F3:3 | C4:3 | C4:3 | B3:3 | G#3:3 | C4:3 | B3:3 | C4:3 | C4:3 | A3:3 | A3:1 G#3:2 | A3:6 | C#4:6", 62)
violas.sing(b(35), "E4:3 | F#4:3 | F#4:3 | D4:3 | C#4:5", 52)
violas.sing(b(35), "C#4:3 | A3:3 | A3:6 | A3:5", 52)
violas.dyn("24:n 30:p 36:pp 40:ppp 44:n 48:pp 54:p 60:p 72:mp 81:f 87:mp 94:p 100:p 108:p 114:pp 119:n")
cellos = s.part("cellos", "cellos", gain=0, pan=0.38, near=0.4)
cellos.sing(b(17), "C3:3 | B2:3 | A2:3 | F2:3 | D3:3 | E3:3 | G2:3 | G#2:3 | A2:3 | B2:3 | C3:3 | F2:3 | D3:3 | E3:3 | F2:3 | A2:8", 66)
cellos.dyn("48:pp 54:p 72:mp 81:f 87:mp 94:p 103:n")
basses = s.part("basses", "basses", gain=1, pan=0.3)
basses.sing(b(17), "C2:3 | B1:3 | A1:3 | F1:3 | D2:3 | E2:3 | G1:3 | G#1:3 | A1:3 | B1:3 | C2:3 | F1:3 | D2:3 | E2:3 | F1:3 | A1:9 | F#1:3 | D2:3 | E1:6 | A1:5", 66)
basses.dyn("48:ppp 54:p 72:mp 81:f 87:mp 94:p 114:pp 119:n")
horns = s.part("horns", "horns", gain=2, pan=-0.3, near=0.45, far=0.15)
horns.sing(b(17), "A3:3 | D4:3 | E4:6 | F4:3 | E4:2 C4:1 | D4:5.5 _:.5 | A3:3 | D4:3 | E4:3 | F4:6 | E4:3 | C4:3 | D4:3 C#4:4", 66)
horns.dyn("48:pp 54:p 60:p 64:mp 70:p 72:p 78:mf 81:f 87:mp 93:mp 98:p 101:n")
harp = s.part("harp", "harp", gain=-8, pan=-0.45, near=0.5, loose=0.016)
harp.arp(b(25), "A2 E3 A3 C4 E4 A4 | B2 G3 B3 D4 G4 D4 | C3 G3 C4 E4 G4 C5 | F2 C3 A3 C4 F4 A4 | D3 A3 C4 F4 A4 F4 | E3 B3 D4 E4 B4 E4 | F2 C3 F3 A3 C4 E4 | A2 E3 A3 D4 E4 A4", vel=60)
harp.line(b(33), "A2+E3+C#4+A4:3 | _:6 | D3+A3+F#4:3 | _:3 | E3+A3+D4:3 | A2+E3+C#4+B4:3", 46, roll=0.16)
choir = s.part("choir", "oohs", gain=1, pan=0, near=0.5, far=0.18, width=1.0)
for voice in ("C5:3 | B4:3 | C5:3 | C5:3 | A4:3 | B4:3 | C5:3 | A4:3", "E4:3 | G4:3 | G4:3 | A4:3 | F4:3 | E4:3 | A4:3 | E4:3", "C4:3 | D4:3 | E4:3 | F4:3 | D4:3 | D4:3 | C4:3 | D4:3"):
    choir.sing(b(25), voice, 64)
choir.dyn("72:n 78:p 81:mf 86:p 94:pp 98:n")

# ------------------------------------------------------------------ the duckling, in major
duck = s.part("oboe", "oboe", gain=4, pan=0.05, near=0.45, far=0.06, high=6500)
duck.sing(b(33, 3), "E4:.5 E4:.5 | C#5:2 B4:1 | A4:2 E4:.5 E4:.5 | D5:2 C#5:1 | B4:2 E4:.5 E4:.5 | E5:2 D5:1 | C#5:4.6", 62)
duck.dyn("97:p 100:mp 103:p 106:mp 109:p 111:mf 114:mp 119.4:n")

if __name__ == "__main__":
    if "check" in sys.argv:
        s.check(CHORDS, 120)
    else:
        s.save("after_rain", 120, quality=2.5, loud=-20, report="mix" in sys.argv)

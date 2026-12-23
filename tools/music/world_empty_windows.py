"""Empty Windows: the streets of the city. The orchestra that the lonely radio never had.

Three rounds of the radio's waltz (3 x 16 bars), on the same clock, so that the orchestra, the radio in
the flat and the dog at the bus stop are one piece, played in three places.

The secret of the piece: the flock's song (A D E F E C D), one note to a bar, fits exactly on the
family's waltz, and stops on its open D while the waltz stands on E7, asking.

    bars        1      2      3      4      5      6      7      8     (then 9-16)
    waltz       Am     E7     Am     Am     Dm     Am     E7     E7  |  Am  E7  Am    F    Dm  E7  Am  Am
    radio       E  C   B C D  C  A   -      D  F   E D C  B  E   -   |  E C BCD C E   -    DCB AG#B -   -
    howl        -      -      -      E>A    -      -      -      B>G#|  -   -   -     A>C  -   -   E>A ...
    flock       A      D      E      E      F      E  C   D      D   |  A   D   E     F    F   E   C   D
    duckling              E E | C  B   A           E E |  D C    B            E E |  E D  C A B  B    A

The duckling's own theme (see world_quiet_mud.py): two small steps, then a hop, a sixth, a seventh, an
octave high. It lands in the holes where the radio is silent, together with the howl.

Round 1  Nothing for half a minute. Then one high string note, a bass you feel more than hear, a harp.
Round 2  Wide, soft strings, low and high, with an empty place in the middle where the radio is. A single
         viola tries the hops, low down.
Round 3  The bass goes down step by step, A G# G F. The horns and cellos sing the flock's song through it,
         the violins hop, the choir comes in, a church bell moves in the wind. Everything opens on the F of bar 44, where the howl reaches
         its C. Four bars later there is nothing left but the radio and the wind.
"""
from world_kit import *

s = World(CLOCK, 3)
b = s.bar

# ------------------------------------------------------------------ the bottom
basses = s.part("basses", "basses", gain=0, pan=0.3, near=0.35)
low = s.part("low cellos", "cellos", gain=-3, pan=0.35, near=0.35)
basses.sing(b(9), "A1:3 | G#1:3 | A1:3 | F1:3 | D2:3 | E1:3 | A1:5", 55)
basses.sing(b(17), "A1:3 | G#1:3 | A1:3 | C2:3 | D2:3 | C2:3 | B1:3 | E1:3", 60)
basses.sing(b(25), "C2:3 | B1:3 | A1:2 G1:1 | F1:3 | D2:3 | E1:3 | A1:6", 62)
low.sing(b(17), "A2:3 | G#2:3 | A2:3 | C3:3 | D3:3 | C3:3 | B2:3 | E2:3", 60)
low.sing(b(25), "C3:3 | B2:3 | A2:2 G2:1 | F2:3 | D3:3 | E2:3 | A2:5", 62)
for p, octave in ((basses, -12), (low, 0)):
    p.sing(b(33), "A2:3 | B2:3 | C3:3 | A2:3 | D3:3 | C3:3 | B2:3 | G#2:3", 72, shift=octave)
    p.sing(b(41), "A2:3 | G#2:3 | G2:3 | F2:3 | D3:2 D2:1 | E2:3 | A2:5" if octave == 0 else "A2:3 | G#2:3 | G2:3 | F2:3 | D3:3 | E2:3 | A2:5", 84, shift=octave)
basses.dyn("0:n 24:n 33:p 45:pp 48:pp 57:mp 69:mf 72:mp 81:mf 90:p 95:ppp 96:p 108:mp 120:mf 129:f 134:f 138:mf 141:p 143.6:n")
low.dyn("48:pp 57:mp 60:mp 69:mf 72:mp 81:mf 90:p 95:ppp 96:p 108:mp 120:mf 129:f 134:f 138:mf 141:p 143.6:n")

# ------------------------------------------------------------------ violas: the chord, and the note that hangs over
violas = s.part("violas", "violas", gain=-2, pan=0.15, near=0.4)
violas.sing(b(17), "C4:3 | D4:3 | C4:3 | E4:3 | F4:3 | E4:3 | D4:6", 58)
violas.sing(b(17), "E3:9 | A3:9 | G#3:6", 58)
violas.sing(b(25), "E4:3 | E4:2 D4:1 | C4:6 | D4:3 | D4:3 | C4:4", 58)
violas.sing(b(25), "A3:3 | G#3:3 | E3:3 | A3:6 | A3:1 G#3:2 | E3:4", 58)
violas.sing(b(33), "C4:3 | D4:3 | C4:3 | E4:3 | F4:3 | E4:3 | D4:3 | D4:3", 70)
violas.sing(b(33), "E3:3 | G#3:3 | A3:6 | A3:6 | G#3:6", 70)
violas.sing(b(41), "E4:3 | E4:2 D4:1 | E4:3 | C4:3 | D4:3 | D4:3 | C4:5", 80)
violas.sing(b(41), "A3:3 | B3:3 | C4:3 | A3:6 | A3:1 G#3:2 | A3:5", 80)
violas.dyn("48:n 52:p 58:mp 69:mf 73:mp 81:mf 88:p 94:n 96:pp 104:p 114:mp 120:mf 129:f 135:f 139:mp 143.4:n")

# ------------------------------------------------------------------ the sky over the roofs
high = s.part("high violins", "violins", gain=3, pan=-0.35, near=0.5, high=7500)
second = s.part("second violins", "violins2", gain=4, pan=-0.12, near=0.5, high=7500)
high.sing(b(9), "E6:12 | D6:3 | B5:3 | A5:5", 45)
high.sing(b(17), "E6:9 | E6:1 D6:1 C6:1 | D6:3 | C6:3 | B5:3 | B5:2 D6:1", 58)
high.sing(b(25), "C6:3 | B5:2 D6:1 | C6:3 | C6:2 D6:1 | D6:3 | B5:3 | A5:5", 60)
second.sing(b(17), "C6:3 | B5:3 | C6:3 | A5:3 | A5:3 | A5:3 | G#5:6", 56)
second.sing(b(25), "A5:3 | G#5:3 | A5:9 | A5:1 G#5:2 | E5:4", 58)
high.dyn("24:n 30:pp 40:p 46:n 48:n 57:p 60:p 63:pp 69:p 72:pp 82:mp 88:pp 94:n 101:n", 3)
second.dyn("48:n 57:ppp 60:pp 69:p 72:pp 82:p 88:pp 94:n 96:n", 3)

# ------------------------------------------------------------------ one viola, alone in the street
alone = s.part("solo viola", "viola", gain=3, pan=0.12, near=0.45, far=0.06)
alone.sing(b(19, 3), "E3:.5 E3:.5 | C4:2 B3:1 | A3:3", 62)
alone.sing(b(23, 3), "E3:.5 E3:.5 | D4:2 C4:1 | B3:1 A3:2", 66)
alone.sing(b(27, 3), "E3:.5 E3:.5 | E4:2 D4:1 | C4:1 A3:1 B3:1 | B3:3 | A3:4", 70)
alone.dyn("54:p 57:mf 62:p 66:p 69:mf 73:p 78:mp 81:f 85:mf 90:p 95:n")

# ------------------------------------------------------------------ the third time round
horns = s.part("horns", "horns", gain=2.5, pan=-0.3, near=0.5, far=0.10)
song = "A3:3 | D4:3 | E4:6 | F4:3 | E4:2 C4:1 | D4:5.5 _:.5 | A3:3 | D4:3 | E4:3 | F4:6 | E4:3 | C4:3 | D4:2.6"
horns.sing(b(33), song, 66)
horns.dyn("96:p 102:mp 110:mf 114:mp 119:p 120:mp 126:mf 129:f 135:f 139:mp 143.4:n")
sing = s.part("cellos", "cellos", gain=0, pan=0.4, near=0.4)
sing.sing(b(33), song, 74)
sing.dyn("96:p 102:mp 110:mf 114:mp 119:p 120:mp 126:mf 129:f 135:f 139:mp 143.4:n")

violins = s.part("violins", "violins", gain=4.5, pan=-0.35, near=0.45)
violins.sing(b(35, 3), "E5:.5 E5:.5 | C6:2 B5:1 | A5:5", 74)
violins.sing(b(39, 3), "E5:.5 E5:.5 | D6:2 C6:1 | B5:2 A5:1 | G#5:3 | A5:2 E5:.5! E5:.5! | E6:2 D6:1 | C6:1 A5:1 B5:1 | B5:3 | A5:5", 82)
violins.dyn("104:pp 108:mp 113:p 116:p 120:mp 124:p 128:mf 129:f 132:f 135:mf 138:mp 141:p 143.6:n")
violins2 = s.part("violins two", "violins2", gain=2, pan=-0.1, near=0.45)
violins2.sing(b(33), "A4:3 | G#4:3 | A4:3 | E5:2 D5:1 | D5:3 | E5:3 | D5:3 | B5:2 G#5:1 | E5:3 | D5:3 | C5:2 E4:.5! E4:.5! | E5:2 D5:1 | C5:1 A4:1 B4:1 | D5:3 | C5:5", 74)
violins2.dyn("96:ppp 104:pp 109:mp 113:p 120:mp 124:p 128:mf 129:f 132:f 135:mf 138:mp 141:p 143.6:n")

# The people who lived here.
choir = s.part("choir", "aahs", gain=-5.5, pan=0.0, near=0.55, far=0.12, width=1.0)
oohs = s.part("low voices", "oohs", gain=-1, pan=0.05, near=0.55, far=0.12, width=1.0)
oohs.line(b(37), "A3+D4+F4:3 | A3+C4+E4:3 | G#3+B3+D4:3 | G#3+D4:3", 60, touch=1.04)
oohs.dyn("108:n 112:p 116:p 120:pp 122:n")
for voice in ("A4:3 | B4:3 | C5:3 | A4:1 C5:2 | A4:3 | A4:1 G#4:2 | A4:4.5", "E4:3 | E4:3 | E4:3 | F4:3 | F4:3 | E4:3 | E4:4.5",
              "C4:3 | B3:3 | C4:3 | C4:3 | D4:3 | B3:3 | C4:4.5", "A3:3 | G#3:3 | A3:3 | A3:3 | A3:3 | A3:1 G#3:2 | A3:4.5"):
    choir.sing(b(41), voice, 72)
choir.dyn("120:pp 126:mp 129:f 134:f 138:mp 141:p 143:n")
bones = s.part("trombones", "trombones", gain=0, pan=0.25, near=0.5, high=2600)
bones.sing(b(43), "E3:3 | F3:3 | F3:3 | E3:3 | E3:3", 48)
bones.sing(b(43), "C3:3 | C3:3 | D3:3 | B2:3 | A2:3", 48)
bones.dyn("126:pp 129:f 134:mf 138:p 141:n")

# The waltz in broken chords underneath, so that it never stands still.
harp = s.part("harp", "harp", gain=-4, pan=-0.45, near=0.5, loose=0.016)
harp.line(b(9), "A2:3 | _:3 | E4:3 | F3+C4+A4:3 | _:6 | A2+E3+B3:3", 46, roll=0.16)
harp.line(b(17), "A2+E3+C4:3 | _:3 | A3:1 E4:1 A4:1 | _:3 | D3+A3+F4:3 | _:3 | E3+B3+G#4:3 | _:3", 50, roll=0.12)
harp.line(b(25), "C3+A3+E4:3 | _:3 | A3:1 C4:1 E4:1 | F3+C4+A4+E5:3 | _:3 | E3+B3:3 | A2+E3+C4:3", 54, roll=0.12)
flow = ("A2 E3 A3 C4 E4 C4 | B2 G#3 D4 E4 G#4 E4 | C3 A3 E4 A4 E4 C4 | A2 E3 C4 E4 A4 E4 | D3 A3 D4 F4 A4 F4 | C3 A3 C4 E4 A4 E4 | B2 G#3 D4 E4 G#4 E4 | G#2 E3 G#3 D4 E4 D4",
        "A2 E3 C4 E4 A4 E4 | G#2 E3 B3 D4 G#4 D4 | G2 E3 C4 E4 A4 E4 | F2 C3 A3 C4 F4 A4 | D3 A3 D4 F4 A4 D5 | E3 B3 D4 G#4 B4 G#4 | A2 E3 A3 C4 E4 _ | _ _ _ _ _ _")
harp.arp(b(33), flow[0], vel=54)
harp.arp(b(41), flow[1], vel=68)
harp.dyn("0:-5 46:-5 48:-4 95:-5 96:-9 120:-6 129:-3 138:-6 144:-8")
piano = s.part("piano", "piano", gain=-6, pan=-0.05, near=0.5)
piano.line(b(33), "A1+A2:3 | B1+B2:3 | C2+C3:3 | A1+A2:3 | D2+D3:3 | C2+C3:3 | B1+B2:3 | G#1+G#2:3", 44)
piano.line(b(41), "A1+A2:3 | G#1+G#2:3 | G1+G2:3 | F1+F2:3! | D2+D3:3 | E1+E2:3 | A1+A2:3?", 60)

drum = s.part("timpani", "timpani", gain=-8, pan=0.1, near=0.6)
drum.roll(b(43), b(44), "A2", 14, 74).note(b(44), "F2", 3, 84)
drum.note(b(46), "E2", 3, 44)
bell = s.part("church bell", "bells", gain=-9, pan=0.4, near=0.1, far=0.8, high=3000)  # Nobody rings it. It moves in the wind.
bell.note(b(41), "E3", 9, 60).note(b(44), "A3", 6, 76).note(b(47), "E3", 6, 44)
s.sound(b(41), cymbal(s.beat * 9 / 0.8 * 1.0, 0.8, 3), gain=-15, near=0.4, name="cymbal")
s.sound(b(44), boom(5, 43.65), gain=-9, near=0.3, name="boom")

if __name__ == "__main__":
    if "check" in sys.argv:
        s.check(WALTZ, 144, waltz(3))
    else:
        s.save("empty_windows", 144, loud=-19.5, report="mix" in sys.argv)

"""Empty Inside: the stairwell, the flats, the dark supermarket. Homes left in the middle of dinner.

In time with the radio (3 rounds of its 16 bars) and on its chords, like all the city's pieces.

A music box that belonged to the daughter. It only plays where the radio is silent, one short falling
phrase each time, each a step higher than the one before:

    bar 4  C B A E  |  bar 8  D C B E  |  bar 12  E D C A  |  bars 15-16  E D C B ...

and there it stops, one note before the end. It has been stopping there for thirty years.

    Round 1  The music box, a harp string now and then. Nearly nothing.
    Round 2  One cello has a long melody of its own, below the radio, up to the F of bar 12 and down again.
    Round 3  Two small steps on the celesta (the duckling, on the stairs) and the music box answers it. The
             cello has gone down to the flock's song, one note to a bar. High strings, like light under a door.
"""
from world_kit import *

s = World(CLOCK, 3)
b = s.bar

box = s.part("music box", "music_box", gain=-7, pan=0.18, near=0.5, far=0.10, loose=0.02)
falling = ("C6:1 B5:.5 A5:.5 E5:1", "D6:1 C6:.5 B5:.5 E5:1", "E6:1 D6:.5 C6:.5 A5:1", "E6:.5 D6:.5 C6:1 B5:1.5")
for r, loud in ((0, 58), (1, 46), (2, 62)):
    for i, bar in enumerate((4, 8, 12, 15)):
        if r != 1 or i > 1:
            box.line(b(r * 16 + bar, 1 if i < 3 else 2), falling[i], loud, touch=1.4)
            if r == 2:  # A second comb in the box, an octave lower, a little late.
                box.line(b(r * 16 + bar, 1 if i < 3 else 2) + 0.03, falling[i], loud - 16, touch=1.2, shift=-12)

harp = s.part("harp", "harp", gain=-4, pan=-0.35, near=0.5, far=0.06, loose=0.018)
harp.line(b(1), "A2:3 | _:1.5 E4:1.5 | _:3 | A2+E3:3 | _:2 A3:1 | _:3 | _:1 E3:1 B3:1 | E2:3 | A2+E3:3 | _:3 | _:1.5 C4:1.5 | F2+C3:3 | _:3 | _:1.5 G#3:1.5 | A2:3 | _:3", 48, roll=0.12)
harp.line(b(17), "A2+E3+C4:3 | G#2+E3+D4:3 | A2+E3:1.5 A3:.5 C4:.5 E4:.5 | _:3 | D3+A3+F4:3 | C3+A3:1.5 E4:.5 A4:1 | B2+G#3+D4:3 | E2+B2:3", 50, roll=0.12)
harp.line(b(25), "A2+E3+C4:3 | G#2+E3+D4:3 | G2+E3:1.5 A3:.5 C4:.5 E4:.5 | F2+C3+A3:3 | D3+A3:1.5 D4:.5 F4:.5 A4:.5 | E3+B3+D4:3 | A2+E3+A3:3 | _:3", 52, roll=0.12)
harp.arp(b(33), "A2 E3 A3 C4 E4 C4 | B2 G#3 D4 E4 D4 G#3 | C3 A3 C4 E4 A4 E4 | A2 E3 C4 E4 _ _ | D3 A3 D4 F4 A4 F4 | C3 A3 C4 E4 A4 E4 | B2 G#3 D4 E4 D4 G#3 | G#2 E3 G#3 D4 _ _ |"
                "A2 E3 A3 C4 E4 C4 | G#2 E3 B3 D4 G#4 D4 | G2 E3 A3 C4 E4 A4 | F2 C3 A3 C4 E4 A4 | D3 A3 D4 F4 A4 F4 | E3 B3 D4 E4 B4 _ | A2 E3 A3 _ _ _ | _ _ _ _ _ _", vel=50)
harp.dyn("0:0 95:0 96:-7 114:-4 130:1 138:-3 144:-6")

steps = s.part("celesta", "celesta", gain=-4, pan=-0.1, near=0.45, far=0.08)
for bar in (3, 7, 11):
    steps.line(b(32 + bar, 3), "E5:.5 E5:.5", 54, touch=1.2)
steps.line(b(46, 3), "E5:.5 E5:.5", 46, touch=1.2)
steps.line(b(17), "_:3 | _:3 | _:3 | E5:3 | _:3 | _:3 | _:3 | D5+G#5:3", 40)

cello = s.part("cello", "cello", gain=6, pan=0.25, near=0.42, far=0.05)
cello.sing(b(17), "A3:2 E3:1 | G#3:2 B3:1 | C4:2 B3:1 | A3:3 | F3:2 A3:1 | C4:2 A3:1 | B3:3.5 _:.5 E3:1 G#3:1", 64)
cello.sing(b(25), "A3:2 C4:1 | D4:2 B3:1 | C4:2 E4:1 | F4:2 E4:1 | D4:2 A3:1 | B3:2 G#3:1 | A3:5", 72)
cello.sing(b(33), "A2:3 | D3:3 | E3:6 | F3:3 | E3:2 C3:1 | D3:5.4 _:.6 | A2:3 | D3:3 | E3:3 | F3:6 | E3:3 | C3:3 | D3:2.5", 66)
cello.dyn("47:p 50:mp 54:mf 59:p 62:mp 66:mf 70:p 73:mp 78:mf 82:f 86:mf 90:p 95:n 96:p 104:mp 108:mf 118:p 121:mp 129:mf 135:mf 140:p 143.5:n")

high = s.part("high violins", "violins", gain=8, pan=-0.3, near=0.55, high=7000)
low = s.part("violins2", "violins2", gain=6, pan=-0.05, near=0.55, high=7000)
high.sing(b(26), "B5:3 | C6:3 | C6:3 | A5:3 | B5:3 | A5:4", 46)
high.sing(b(37), "A5:3 | A5:3 | G#5:3 | B5:3 | C6:3 | B5:3 | C6:3 | E6:3 | D6:3 | B5:3 | A5:4", 54)
low.sing(b(33), "C5:3 | B4:3 | C5:3 | C5:3 | F5:3 | E5:3 | D5:3 | D5:3 | E5:3 | D5:3 | E5:3 | A5:3 | A5:3 | A5:1 G#5:2 | E5:4", 52)
high.dyn("75:n 82:pp 87:ppp 93:n 108:n 114:pp 122:pp 130:mp 134:mp 139:pp 143:n")
low.dyn("96:n 106:pp 114:p 120:pp 130:mp 134:mp 139:pp 143:n")
violas = s.part("violas", "violas", gain=5, pan=0.12, near=0.45)
violas.sing(b(37), "A3:3 | A3:3 | G#3:3 | G#3:3 | A3:3 | G#3:3 | G3:3 | A3:3 | A3:3 | A3:1 G#3:2 | E3:4", 54)
violas.sing(b(37), "F4:3 | E4:3 | D4:3 | D4:3 | C4:3 | D4:3 | C4:3 | C4:3 | D4:3 | D4:3 | C4:4", 54)
violas.dyn("108:n 114:pp 122:pp 130:mp 134:mp 139:pp 143:n")
basses = s.part("basses", "basses", gain=5, pan=0.3)
basses.sing(b(41), "A1:3 | G#1:3 | G1:3 | F1:3 | D2:3 | E2:3 | A1:4", 60)
basses.dyn("120:n 126:p 130:mp 134:mp 139:pp 143:n")

if __name__ == "__main__":
    if "check" in sys.argv:
        s.check(WALTZ, 144, waltz(3))
    else:
        s.save("empty_inside", 144, quality=2.5, loud=-21, report="mix" in sys.argv)

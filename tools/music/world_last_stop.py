"""Last Stop: the bus stop before the fight. He sits there, and howls where the radio stops.

In time with the radio: 2 rounds of its 16 bars. There is so little music here that you stop walking to
hear whether there is any.

A tremolo far below, on E, that sinks nowhere: only up to F for a moment and back. He howls (that is the real howl, in the
world). When he is done, one cello says the same words back to him, an octave lower and slower, with
the same slide, and each time the chord underneath has moved on, so the same words mean something else.

    he       bar 4  E>A         bar 8  B>G#          bar 12  A>C          bars 15-16  E>A
    cello           bars 5-6  E>A        bars 9-10  B>G#        bars 13-14  A>B        silence

The second round: the flock's song, a horn, from the other side of the valley. And now the cello does not
wait until he is done. It howls with him. In bar 28, on the F, the strings are suddenly there, and gone again.
"""
from world_kit import *

s = World(CLOCK, 3)
b = s.bar

deep = s.part("low tremolo", "low_tremolo", gain=8, pan=0.15, near=0.5)
deep.sing(b(1), "E2:12 | F2:3 | E2:18 | F2:6 | E2:3", 52)
deep.sing(b(15), "A1:6", 52)
deep.sing(b(17), "A2:3 | G#2:3 | A2:6 | D3:3 | C3:3 | B2:3 | G#2:3 | A2:3 | G#2:3 | G2:3 | F2:3 | D2:3 | E2:3 | A1:5", 58)
deep.dyn("0:n 5:pp 9:ppp 14:pp 21:pppp 26:pp 33:ppp 38:p 42:n 43:ppp 47:n 48:ppp 57:p 60:ppp 69:p 72:pp 81:mf 84:mp 90:pp 94:n")
basses = s.part("basses", "basses", gain=4, pan=0.3)
basses.sing(b(2), "E1:9 | F1:3 | E1:9 | _:9 | F1:6 | E1:3", 50)
basses.sing(b(20), "A1:3 | D2:3 | C2:3 | B1:3 | G#1:3 | A1:3 | G#1:3 | G1:3 | F1:3 | D2:3 | E1:3 | A1:5", 60)
basses.dyn("3:n 9:pp 15:n 21:pp 24:ppp 32:pp 39:n 57:n 60:pp 72:p 81:mf 84:mp 90:pp 94.6:n")

cello = s.part("cello", "cello", gain=5, pan=0.12, near=0.42, far=0.08)
cello.slide(b(5), "E3", "A3", 5.6, 66, 0.12, 0.26)
cello.slide(b(9), "B3", "G#3", 5.4, 66, 0.40, 0.18)
cello.slide(b(13), "A3", "B3", 5.2, 68, 0.42, 0.16)
cello.slide(b(20), "E3", "A3", 4.2, 72, 0.13, 0.28)
cello.slide(b(24), "B3", "G#3", 3.3, 72, 0.16, 0.30)
cello.slide(b(28), "A3", "C4", 3.0, 80, 0.16, 0.30)
cello.sing(b(29), "D4:2 A3:1 | B3:3", 74, first=1)
cello.slide(b(31), "E4", "A3", 5.4, 74, 0.16, 0.24)
cello.dyn("12:pp 14:mp 17.8:pp 24:pp 26:mp 29.6:pp 36:pp 38.6:mf 41.6:pp 57:p 59:mf 61.4:pp 69:p 71:mf 72.4:pp 81:p 83:f 87:mf 89.6:p 91:mf 95.4:n")

harp = s.part("harp", "harp", gain=-2, pan=-0.35, near=0.5, far=0.10)
harp.line(b(1), "A2:3 | _:36 | _:2 E4:1 | A2:3", 44)
harp.line(b(17), "A2+E3:3 | _:24 | _:3 | _:3 | F2+C3+A3:3 | _:6 | A2+E3:3", 46, roll=0.16)

horn = s.part("horn", "horn", gain=6, pan=-0.45, near=0.10, far=0.75)
horn.sing(b(17), "A3:3 | D4:3 | E4:5 _:1 | F4:3 | E4:2 C4:1 | D4:5.4 _:.6 | A3:3 | D4:3 | E4:3 | F4:5.6 _:.4 | _:3 | C4:3 | D4:2.6", 60)
horn.dyn("48:pp 53:p 56:mp 60:p 62:mp 71:pp 73:p 81:mf 86:p 90:p 95.6:n")

violins = s.part("violins", "violins", gain=5, pan=-0.35, near=0.55, high=7500)
violins.sing(b(25), "E5:3 | E5:3 | E5:3 | C6:3 | A5:3 | A5:1 G#5:2 | A5:4", 60)
violins2 = s.part("violins2", "violins2", gain=4, pan=-0.1, near=0.55, high=7500)
violins2.sing(b(25), "C5:3 | B4:3 | C5:3 | A5:3 | F5:3 | D5:3 | E5:4", 60)
violas = s.part("violas", "violas", gain=4, pan=0.12, near=0.5)
violas.sing(b(25), "A3:3 | G#3:3 | A3:3 | C4:3 | A3:3 | A3:1 G#3:2 | E3:4", 60)
violas.sing(b(25), "E4:3 | D4:3 | E4:3 | A3:3 | D4:3 | D4:3 | C4:4", 60)
for p in (violins, violins2, violas):
    p.dyn("72:n 78:pp 81:mp 82:mf 84:p 88:pp 94:n")

if __name__ == "__main__":
    if "check" in sys.argv:
        s.check(WALTZ, 96, waltz(2))
    else:
        s.save("last_stop", 96, loud=-21.5, quality=2, report="mix" in sys.argv)

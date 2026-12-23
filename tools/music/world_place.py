"""A place's name appears for the first time. Six seconds, once.

It has to fit over any music that is already playing, so it only uses A, B, D and E: at home in A minor
(the city), D minor (the swamp) and over the pipe's E. The strings breathe in, a harp opens upwards, and one horn,
far off, has the first two notes of the flock's song, A and D.
"""
from world_kit import *

s = World(60, 3)
low = s.part("strings", "cellos", gain=4, pan=0.2, near=0.5)
low.line(0, "A2+E3:3.6", 62)
low.dyn("0:n 1.5:mf 2.2:mf 4.6:n")
deep = s.part("basses", "basses", gain=5, pan=0.2, near=0.4)
deep.line(0, "A1:3.4", 62)
deep.dyn("0:n 1.5:mf 2.2:mp 4.4:n")
high = s.part("violins", "violins", gain=7, pan=-0.3, near=0.55, high=7500)
high.line(0.4, "E5+A5:3.6", 56)
high.dyn("0.3:n 1.7:mp 2.4:p 4.8:n")
harp = s.part("harp", "harp", gain=-4, pan=-0.2, near=0.5, far=0.10)
for i, n in enumerate("A2 E3 A3 B3 E4 A4 B4 E5".split()):
    harp.note(1.35 + i * 0.105, n, 3.5, 58 + i * 2)
horn = s.part("horn", "horn", gain=8, pan=0.1, near=0.25, far=0.55)
horn.sing(1.6, "A3:1.1 D4:2.4", 66)
horn.dyn("1.5:mp 2.7:mf 3.4:mf 5:n")
s.sound(0, cymbal(1.9, 0.8, 21), gain=-14, near=0.4, name="cymbal")
s.sound(1.5, boom(4, 55), gain=-14, near=0.3, name="boom")

if __name__ == "__main__":
    if "check" in sys.argv:
        s.check(["A"], 6, quiet=True)
    else:
        s.save("place", 4.6, loud=-19, loop=False, fade=1.8, report="mix" in sys.argv)

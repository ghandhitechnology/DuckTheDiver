"""High Lines: the washing lines between the roofs, and the playground. The same waltz, at play.

In time with the radio: 2 rounds of its 16 bars, on its chords. Plucked strings skip where the band on the
radio stamps: low on one, then two quick ones and a late one, like a rope that is being turned.

    beats   1 . 2 . 3 .
    low     x
    high        x x   x

Where the radio is silent, a clarinet and a glockenspiel throw the duckling's hop into the air: two steps, up,
and running down. In the first round nobody answers. In the second, voices do, from very far away, always one
bar late. The last time it calls there is no answer again, and the rope stops turning.
"""
from world_kit import *

s = World(CLOCK, 3)
b = s.bar

low = s.part("low plucked", "pizz_low", gain=-5, pan=0.3, near=0.4)
high = s.part("plucked", "pizz_high", gain=-7, pan=-0.2, near=0.42, loose=0.014)
BASS = "A2 G#2 A2 C3 D3 C3 B2 E2 A2 G#2 G2 F2 D3 E3 A2 _".split()
TOP = ("C4+E4 E4+A4 C4+E4 | B3+E4 D4+G#4 B3+E4 | C4+E4 E4+A4 C4+E4 | C4+A4 E4+A4 _ | D4+F4 F4+A4 D4+F4 | C4+E4 E4+A4 C4+E4 | B3+D4 D4+G#4 B3+D4 | B3+D4 D4+G#4 _ |"
       "C4+E4 E4+A4 C4+E4 | B3+E4 D4+G#4 B3+E4 | C4+E4 E4+A4 C4+E4 | C4+F4 F4+A4 _ | D4+F4 F4+A4 D4+F4 | B3+E4 D4+G#4 B3+E4 | C4+E4 _ _ | _ _ _")
for r, loud in ((0, 58), (1, 66)):
    for i, n in enumerate(BASS):
        if n != "_":
            low.note(r * 48 + i * 3, n, 1.4, loud + (8 if i % 4 == 0 else 0))
    for i, group in enumerate(TOP.split("|")):
        if r == 0 and i in (0, 1, 8):  # The rope has to get going first, and one child trips.
            continue
        for when, n in zip((1.0, 1.5, 2.5), group.split()):
            if n != "_":
                for k in n.split("+"):
                    high.note(r * 48 + i * 3 + when, k, 0.7, loud - (14 if when == 1.5 else 8))
low.line(b(15), "A2:.5 C3:.5 E3:.5 A3:1.5", 50)
high.line(b(15, 3), "C4:.5 E4:.5 | A4:1", 44)
low.line(b(31, 1), "A2:1.5", 44)

high.dyn("0:0 47:0 48:-3 66:-1 83:2 90:-3")
low.dyn("0:0 47:0 48:-3 66:-1 83:2 90:-3")

# ------------------------------------------------------------------ the call
HOPS = ((3, "E4:.5 E4:.5 | C5:1 B4:.5 A4:.5 E4:.7", 0), (7, "E4:.5 E4:.5 | D5:1 C5:.5 B4:.5 E4:.7", 0), (11, "E4:.5 E4:.5! | E5:1! D5:.5 C5:.5 A4:.7", 0), (14, "E4:.5 E4:.5 | A4:1 C5:.5 B4:.5 E4:1", 0))
clarinet = s.part("clarinet", "clarinet", gain=9, pan=-0.12, near=0.42, far=0.05, high=6500)
bell = s.part("glockenspiel", "glockenspiel", gain=-5, pan=0.25, near=0.5, far=0.10)
for r in (0, 1):
    for bar, tune, _ in HOPS:
        clarinet.line(b(r * 16 + bar, 3), tune, 60 + 6 * r, touch=0.86)
        bell.line(b(r * 16 + bar, 3), tune, 42 + 6 * r, shift=24)
# The swing, up and down, all through the second round.
clarinet.sing(b(17), "A3:.5 C4:.5 E4:.5 A4:.5 E4:.5 C4:.5 | G#3:.5 B3:.5 E4:.5 G#4:.5 E4:.5 B3:.5 | A3:.5 C4:.5 E4:.5 A4:.5", 48, over=0.04)
clarinet.sing(b(21), "F3:.5 A3:.5 D4:.5 F4:.5 D4:.5 A3:.5 | E3:.5 A3:.5 C4:.5 E4:.5 C4:.5 A3:.5 | E3:.5 G#3:.5 B3:.5 D4:.5", 48, over=0.04)
clarinet.sing(b(25), "A3:.5 C4:.5 E4:.5 A4:.5 E4:.5 C4:.5 | G#3:.5 B3:.5 E4:.5 G#4:.5 E4:.5 B3:.5 | A3:.5 C4:.5 E4:.5 A4:.5", 50, over=0.04)
clarinet.sing(b(29), "F3:.5 A3:.5 D4:.5 F4:.5 D4:.5 A3:.5 | E3:.5 G#3:.5 B3:.5 D4:.5", 48, over=0.04)
clarinet.dyn("0:-7 47:-7 48:-13 55.8:-13 56.1:-5 59.7:-6 60:-13 67.8:-13 68.1:-5 71.7:-6 72:-12 79.8:-11 80.1:-4 83.7:-5 84:-13 88.8:-14 89.1:-8 93:-11")

# ------------------------------------------------------------------ the answer
far = s.part("voices", "oohs", gain=-5, pan=0.45, near=0.10, far=0.85, width=1.0)
for bar, tune in ((21, "A4:1 F4:1 D4:1"), (25, "C5:1 A4:1 E4:1"), (29, "D5:1 A4:1 F4:1.4")):
    far.sing(b(bar), tune, 62, first=1.0)

strings = s.part("violins2", "violins2", gain=6, pan=-0.1, near=0.5, high=7000)
strings.sing(b(9), "A4:3 | G#4:3 | A4:3 | A4:3 | A4:3 | G#4:3 | A4:4", 48)
strings.sing(b(17), "C5:3 | B4:3 | C5:3 | A4:3 | A4:3 | A4:3 | G#4:3 | G#4:3 | A4:3 | B4:3 | C5:3 | C5:3 | A4:3 | G#4:3 | A4:4", 54)
strings.dyn("24:n 32:ppp 40:pp 46:n 48:ppp 57:pp 63:p 69:pp 78:p 83:mp 88:p 94:n")
violas = s.part("violas", "violas", gain=5, pan=0.12, near=0.45)
violas.sing(b(17), "E4:3 | D4:3 | E4:3 | E4:3 | F4:3 | E4:3 | D4:3 | D4:3 | E4:3 | D4:3 | E4:3 | F4:3 | F4:3 | D4:3 | C4:4", 54)
violas.dyn("48:n 57:pp 63:p 69:pp 78:p 83:mp 88:p 94:n")
cello = s.part("cello", "cello", gain=6, pan=0.25, near=0.45, far=0.05)
cello.sing(b(25), "A2:3 | D3:3 | E3:3 | F3:6 | E3:3 | C3:3 | D3:2", 58)
cello.dyn("72:n 76:p 83:mp 88:p 94.4:n")

if __name__ == "__main__":
    if "check" in sys.argv:
        s.check(WALTZ, 96, waltz(2))
    else:
        s.save("high_lines", 96, loud=-21, report="mix" in sys.argv)

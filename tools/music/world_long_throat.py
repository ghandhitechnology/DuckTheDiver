"""The Long Throat: the waste pipe under the world. Not a tune. Something very large, breathing.

It lies over audio/pipe_drone.wav, whose deepest note is 41.25 Hz. That is a low E (not an A), with B, F#, G
and D above it, so everything here stands on E and moves in the drone's own time: 6 turns of 16 seconds.

The whole flock's song is in it, but it takes the whole 96 seconds, one note every quarter of a minute,
from the far end of the pipe, at the pitch of the notes the grates give you. Nobody will notice that they
are a song. Under each note the voices breathe in a chord that has room for it:

    seconds    0        16       32       46         58       70       83
    note       A        D        E        F          E        C        D
    chord      E B F#   E B D    E A C    E F A C    E B G    E G C    E B D A

At 46, on the F, half a step above the pipe's own note, it comes closest. Then it draws away again.
"""
from world_kit import *

s = World(60, 4)
CHORDS = "Em Em Em Em Em7 Em7 Em7 Em7 Am Am Am Fmaj7 Fmaj7 Fmaj7 Em Em Em C C C Em7 Em7 Em7 Em7".split()

# ------------------------------------------------------------------ the pipe breathes
men = s.part("low voices", "oohs", gain=6, pan=-0.15, near=0.35, far=0.45, high=1800, width=1.2)
women = s.part("voices", "aahs", gain=5, pan=0.2, near=0.25, far=0.55, high=2400, width=1.2)
for at, chord, long in ((3, "E3 F#3 B3", 9), (18, "D3 E3 B3", 10), (32, "E3 A3 C4", 10), (45, "E3 F3 A3 C4", 11), (59, "E3 G3 B3", 9), (71, "E3 G3 C4", 9), (84, "D3 E3 A3", 9)):
    for i, n in enumerate(chord.split()):
        men.note(at + i * 0.5, n, long - i * 0.7, 56, attack=2.4 + i * 0.4, release=1.4)
    men.dyn("%g:pppp %g:p %g:mp %g:n" % (at, at + long * 0.35, at + long * 0.55, at + long + 1.2))
for at, chord, long in ((22, "F#4 A4 B4", 7), (48, "E4 F4 A4 C5", 9), (63, "D4 E4 G4", 7), (87, "E4 F#4 A4", 6)):
    for i, n in enumerate(chord.split()):
        women.note(at + i * 0.6, n, long - i * 0.8, 50, attack=2.6, release=1.4)
    women.dyn("%g:n %g:%s %g:%s %g:n" % (at, at + long * 0.4, "mp" if at == 48 else "p", at + long * 0.6, "mp" if at == 48 else "p", at + long + 1))

# ------------------------------------------------------------------ strings on the floor of it
basses = s.part("basses", "basses", gain=8, pan=0.2, near=0.5)
for at, n, long in ((0.5, "E2", 14), (16, "E2", 14.5), (32, "E2", 13), (46, "E2", 11), (58, "E2", 11), (70, "E2", 12), (83, "E2", 18)):
    basses.note(at, n, long, 54, attack=3.0, release=1.4)
cellos = s.part("cellos", "cellos", gain=7, pan=0.35, near=0.5)
for at, n, long in ((8, "B2", 12), (21, "D3", 10), (33, "C3", 12), (46.5, "F3", 10), (47, "A2", 9.5), (59, "B2", 10), (71, "G2", 11), (84, "B2", 16)):
    cellos.note(at, n, long, 54, attack=3.0, release=1.4)
for p in (basses, cellos):
    p.dyn("0:n 7:pp 15:pppp 24:pp 31:pppp 40:p 45:pp 51:mf 56:pp 58:ppp 65:pp 70:pppp 76:pp 83:pppp 89:pp 95:ppp 102:n")
shiver = s.part("tremolo", "low_tremolo", gain=5, pan=-0.3, near=0.4, far=0.3)
shiver.sing(40, "E3:16", 50)
shiver.sing(43, "C4:3 | C4:10", 50)
shiver.dyn("40:n 47:pp 51:p 57:n")

# ------------------------------------------------------------------ iron
for i, (at, key, long, gain, pan) in enumerate(((6, 76, 13, -27, -0.5), (15, 71, 14, -24, 0.4), (29, 78, 12, -29, -0.3), (39, 64, 16, -21, 0.3), (44, 77, 12, -26, -0.45), (55, 71, 13, -25, 0.45), (66, 79, 12, -30, -0.4), (77, 74, 13, -26, 0.35), (86, 71, 9.5, -27, -0.2))):
    y = bowed_metal(key, long, seed=i + 2)
    s.sound(at, y * np.array([[1 - max(0, pan), 1 + min(0, pan)]]), gain=gain + 11, near=0.35, far=0.6, name="iron")
s.sound(46, boom(6, 41.25), gain=-14, near=0.4, far=0.4, name="boom")

# ------------------------------------------------------------------ and very far away, the song
far = s.part("piano far away", "piano", gain=-11, pan=0.0, near=0.05, far=0.95, low=180, high=3200)
glass = s.part("glass", "vibraphone", gain=0, pan=0.0, near=0.05, far=0.95, high=3000)
for at, n in ((5, "A4"), (17, "D5"), (31, "E5"), (46.5, "F5"), (58, "E5"), (70.5, "C5"), (83, "D5")):
    far.note(at, n, 7, 60)
    glass.note(at + 0.02, n, 6, 44)

if __name__ == "__main__":
    if "check" in sys.argv:
        s.check(CHORDS, 96)
    else:
        s.save("long_throat", 96, loud=-23, quality=1, valley=8.0, air=0.0, report="mix" in sys.argv)

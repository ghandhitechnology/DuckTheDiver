"""THE HERON. Patient, tall, cold and very fast. It hunts what is left behind.

Everything here is made of the flock's song, A D E F E C D, turned into a threat:
  * the machine that never stops in the low strings IS the song, as eight quick notes (A D E F E C D D),
    with its accents on A, F and D, three plus three plus two;
  * the theme is the song in long notes, and where the song would stop on its open D, the harmony
    pushes E flat under it: the way out turns out to be shut. Then the song tries again, a step
    higher, reaches its highest note and is pulled down over a bass that climbs in half steps;
  * the blows are the same notes squeezed into one bar.

THEME, eight bars:   A D- E | F--. E C | D---- | D. C# | A F- G | A--. G E | F- E C# | D----
Chords:              Dm   C | Bb     C | Ebmaj7| A7    | Dm/F   | D9/F#    | Gm7 A7  | Dm
The tune climbs a fourth, then one step at a time, and its peak is the A in bar 6.

heron_1, 126 bpm, 4/4, 44 bars, D minor
   1-4   It stands. Machine in the cellos, one high cold note, a blow that comes too early.
   5-12  Theme, violins low and thin with a clarinet; a lonely horn answers in the held bar.
  13-20  Theme in the horns. Violins run around it in sixteenths. Trombones underneath.
  21-28  It breathes: F sharp minor, far away (the A stays and everything around it changes). Solo violin and
         harp turn the theme upside down. Elegant. One blow in the middle of it. Comes home over Gm, Dm/A, A7.
  29-36  The hunt: the squeezed theme chases itself through the strings, bar by bar, over a bass that
         climbs D Eb E F F# G G# A.
  37-44  Everything: theme in three octaves, horns against it, choir for the first time. It breaks off into
         a fall through all the strings, back to the machine alone.
heron_2, 168 bpm, 12/8 (its small notes are exactly the sixteenths of heron_1), 56 bars, F minor
   1-8   The storm. Gusts in the violins, galloping basses, the trombones have the theme's head.
   9-16  Theme in the horns, men's voices.
  17-24  Up again to A flat minor: theme in violins and trumpets, horns against it, full choir.
  25-32  The eye of the storm. C sharp minor. The song itself, slow, a flute and a few voices. It never
         gets past its fifth note. G sharp becomes A flat becomes G: the floor gives way.
  33-40  Over a C that does not move, the squeezed theme piles up, and the violins climb.
  41-48  Theme, everybody.
  49-56  And further: its head climbs D flat, E flat, F minor, A flat. The highest note of the fight. It ends
         on a question, C7, and the storm goes round again.
"""
import re
import sys

from boss_band import *

THEME = "A4:1 D5:2 E5:1 | F5:2.5 E5:.5 C5:1 | D5:4 | D5:1.5 C#5:1.5 _:1 | A4:1 F5:2 G5:1 | A5:2.5 G5:.5 E5:1 | F5:2 E5:1 C#5:1 | D5:4"
CHORDS = "Dm:3 C:1 Bb:3 C:1 Ebmaj7:4 A7sus4:1.5 A7:2.5 Dm/F:4 D9/F#:4 Gm7:2 A7:2 Dm:4"
# Moves when the theme rests, and rests when it moves.
AGAINST = "A4:2 F4:1 E4:1 | D4:2 F4:1 E4:1 | _:1 G4:.5 F4:.5 Eb4:1 Bb4:1 | A4:1.5 G4:.5 E4:1 C#4:1 | D4:2 A3:1 D4:1 | F#4:1 E4:.5 D4:.5 C4:2 | Bb3:1 D4:1 G4:1 E4:1 | F4:1 E4:.5 D4:.5 A4:2"
BASS = "D2:3 C2:1 | Bb1:3 C2:1 | Eb2:4 | A1:4 | F2:4 | F#2:4 | G2:2 A2:2 | D2:4"
FLATS = "C Db D Eb E F Gb G Ab A Bb B".split()


def up(text, n):
    """The same chords, n half steps higher."""
    def one(m):
        k = (NAMES[m[1][0]] + m[1].count("#") - m[1].count("b") + n) % 12
        return FLATS[k]
    return re.sub(r"(?<![a-z0-9])([A-G][#b]?)", one, text)


def scale_on(name):
    """The scale that belongs to a chord, as 7 tones from its root."""
    notes, _ = chord(name)
    minor = (notes[0] + 3) % 12 in notes
    seventh = (notes[0] + 10) % 12 in notes
    if "maj7" in name:
        steps = (0, 2, 4, 6, 7, 9, 11)
    elif minor:
        steps = (0, 2, 3, 5, 7, 8 if "6" not in name else 9, 10)
    elif "sus" in name:
        steps = (0, 2, 5, 5, 7, 8, 10)
    elif seventh:
        steps = (0, 1, 4, 5, 7, 8, 10) if "9" not in name or "b9" in name else (0, 2, 4, 5, 7, 9, 10)
    else:
        steps = (0, 2, 4, 6, 7, 9, 11) if False else (0, 2, 4, 5, 7, 9, 10)
    return [(notes[0] + s) % 12 for s in steps]


def figure(name, near, steps):
    """Steps of the chord's scale, counted from its root nearest to a key."""
    sc = scale_on(name)
    root = min((k for k in range(near - 7, near + 8) if k % 12 == sc[0]), key=lambda k: abs(k - near))
    out = []
    for s in steps:
        o, i = divmod(s, 7)
        out.append(root + 12 * o + (sc[i] - sc[0]) % 12)
    return out


# The song as a machine: fifth below, root, second, third, second, seventh below, root, root.
MACHINE = (-3, 0, 1, 2, 1, -1, 0, 0)
HEAD = (-3, 0, 1, 2, 1, -1, 0)


def machine(p, at, chords, dyn, near=50, both=False):
    """chords: a text of chords. Changes in the middle of a bar are followed."""
    marks, t = [], 0.0
    for c, b in progression(chords):
        marks.append((t, t + b, c))
        t += b
    curve = lambda x: float(np.interp(x / t, np.linspace(0, 1, 100), boss_curve(dyn)))
    for i in range(int(t * 2)):
        x = i / 2
        c = next(c for a, e, c in marks if a <= x < e)
        k = figure(c, near, [MACHINE[i % 8]])[0]
        a = 0.13 if i % 8 in (0, 3, 6) else 0.0
        p.note(at + x, k, 0.5, curve(x) + a, "short")
        if both:
            p.note(at + x, k + 12, 0.5, curve(x) + a - 0.08, "short")


def boss_curve(dyn):
    from boss_band import _curve
    return _curve(dyn, 100)


def three(p, at, bars, keys, dyn, long=0.5, beats=4):
    """Three plus three plus two. keys: a chord for every bar, and after | another one for its last beat."""
    for i in range(bars):
        k = keys[i % len(keys)]
        d = float(np.interp(i / max(1, bars - 1), np.linspace(0, 1, 100), boss_curve(dyn)))
        for x, a in ((0, 0.06), (1.5, -0.04), (3, 0.0)):
            for n in k.split("|")[-1 if x == 3 else 0].split():
                p.note(at + i * beats + x, n, long, d + a, "short")


def chase(p, at, root, minor, dyn, unit=0.5, low=False, home=None):
    """The theme squeezed into one bar: short long short, long short short, and home."""
    sc = (0, 2, 3, 5, 7, 8, 10) if minor else (0, 2, 4, 5, 7, 9, 10)
    if minor == "dark":
        sc = (0, 1, 4, 5, 7, 8, 10)
    t = 0.0
    keys = [pitch(root) + 12 * (s // 7) + sc[s % 7] for s in HEAD]
    if home is not None:  # The harmony has moved on by the time it arrives.
        keys[-1] += home
    for k, b, a in zip(keys, (1, 2, 1, 2, 1, 1, 3), (0.0, 0.1, 0.0, 0.1, 0.0, 0.0, 0.08)):
        p.note(at + t * unit, k, b * unit * 0.96, float(dyn) + a, "strong")
        if low:
            p.note(at + t * unit, k - 12, b * unit * 0.96, float(dyn) + a, "strong")
        t += b


# --------------------------------------------------------------------------- heron_start

def heron_start():
    s = Piece("heron_start", 126, 4, 2)
    s.harmony(0, "Dm:4 A7:4 Dm:4")
    # The cry: everything high, falling, and the ground shakes.
    s.boom(0, -13); s.tamtam(0, -19); s.crash(0, -19)
    s.part("kit").note(0, BASSDRUM, 1, 0.95).note(8, BASSDRUM, 1, 0.95)
    s.part("flutes", role="colour").run(0, "D6 F6 A6 Bb6", .4, (.7, .95), "first").sing(.4, "Bb6:1.1 A6:.5 F6:1", (.95, .8, .5))
    s.part("violins_trem", role="colour").hold(0.1, "A5 D6", 3.4, (.95, .7, .35), "strong")
    s.part("violins").run(0, "D5 F5 A5 D6 F6", .5, (.7, .95)).sing(.5, "A6:1.5 F6:1 D6:1", (.95, .75, .4))
    s.part("violins2").run(0, "A4 D5 F5 A5 D6", .5, (.7, .95)).sing(.5, "D6:2 A5:1.5", (.9, .4))
    low = s.part("basses", role="bass")
    low.hold(0, "D1 D2", 3.8, (.95, .6, .5), "strong")
    s.part("celli").hold(0, "D2 A2", 3.8, (.95, .6, .5), "strong")
    s.part("trombones").hold(0, "D3 A3", 2.6, (.95, .6, .35), "strong")
    s.part("tuba").hold(0, "D2", 2.6, (.95, .55), "strong")
    s.part("piano").hold(0, "D1 D2 A2", 4, .85)
    s.part("timpani", role="bass").note(0, "D2", 2, .95).roll(4, "A2", 4, (.35, .95))
    # Its name: the squeezed theme.
    for n, low8, d in (("horns", 0, .85), ("trombones", -12, .8), ("violas", 0, .85), ("celli", -12, .85), ("bassoons", -12, .8)):
        s.part(n, role="melody" if n == "horns" else "inner").sing(4, "A3:.5 D4:1 E4:.5 F4:1 E4:.5 C#4:.5", (d - .2, d + .08), low8, "strong")
    low.sing(4, "A1:4", (.5, .95))
    s.part("violins_trem").sing(4, "A4:2 Bb4:1 C#5:1", (.4, .9), way="hold")
    s.swish(4.5, 3.5, -20)
    s.part("kit").roll(5, SNARE, 3, (.2, .72))
    # The first bar of the loop starts here, under this blow.
    for n, keys in (("horns", "D4 A3"), ("trombones", "D3 A2"), ("violas", "D4 F4"), ("celli", "D2 A2"), ("violins2", "A4 D5"), ("violins", "D5 A5")):
        s.part(n).hold(8, keys, .9, (.95, .6), "strong")
    low.hold(8, "D1 D2", 1.5, (.95, .4), "strong")
    s.part("piano").hold(8, "D1 D2", 3, .9)
    s.part("timpani").note(8, "D2", 2, .95)
    s.boom(8, -13); s.crash(8, -20); s.tamtam(8, -22)
    return s


# --------------------------------------------------------------------------- heron_1

def heron_1():
    s = Piece("heron_1", 126, 4, 44)
    B = s.bar
    for name, a, b in (("stands", 1, 4), ("theme", 5, 12), ("horns", 13, 20), ("breath", 21, 28), ("hunt", 29, 36), ("all", 37, 44)):
        s.section(name, a, b)
    s.fader = [(1, 6), (12.5, 6), (13, 1), (20, 1), (21.2, 7), (28, 6.5), (33, 2), (36, 0), (43.8, 0), (44.6, 3), (45, 6)]
    vl, v2, va, vc, cb = (s.part(n) for n in ("violins", "violins2", "violas", "celli", "basses"))
    vl.role, cb.role = "melody", "bass"
    pizz = s.part("basses_pizz", role="bass")
    trem = s.part("violins_trem", role="colour")
    hn = s.part("horns", role="counter")
    solo = s.part("horn", role="counter")
    tb, tu = s.part("trombones"), s.part("tuba", role="bass")
    tp = s.part("trumpets", role="melody", level=-1)
    ti, kit = s.part("timpani", role="bass"), s.part("kit")
    cl, fg, fl = s.part("clarinets", role="melody"), s.part("bassoons"), s.part("flutes", role="melody")

    # 1-4 it stands
    stand = "Dm:8 Ebmaj7/D:4 A7:4"
    s.harmony(B(1), stand)
    machine(vc, B(1), "Dm:8 Ebmaj7:4 A7:4", (.55, .5, .55))
    pizz.short(B(1), "D2:1.5 D2:1.5 D2:1 "*3 + "A1:1.5 A1:1.5 A1:1", .6)
    cb.hold(B(1), "D2", 12, (.45, .35, .45)).hold(B(4), "A1", 4, (.45, .55))
    trem.sing(B(1), "A5:8 Bb5:4 A5:4", (.35, .5, .4), way="hold")
    ti.note(B(1), "D2", 2, .55).note(B(3), "D2", 2, .5)
    for n, k in (("bassoons", "A2 G3"), ("horns", "C#4 G4"), ("violas_pizz", "C#4 G4 Bb4"), ("celli_pizz", "A2 E3")):
        s.part(n).hold(B(4) + 2.5, k, .4, .74, "short")
    kit.note(B(4) + 2.5, BASSDRUM, 1, .6)

    # 5-12 theme, thin and cold
    s.harmony(B(5), CHORDS)
    vl.sing(B(5), THEME, (.62, .74, .66, .8, .66))
    cl.sing(B(5), THEME, (.5, .62, .55, .66, .5))
    machine(vc, B(5), CHORDS, (.52, .6, .55))
    pizz.short(B(5), "D2:1.5 D2:1.5 C2:1 | Bb1:1.5 Bb1:1.5 C2:1 | Eb2:1.5 Eb2:1.5 Eb2:1 | A1:1.5 A1:1.5 A1:1 | F2:1.5 F2:1.5 F2:1 | F#2:1.5 F#2:1.5 F#2:1 | G2:1.5 G2:.5 A2:2 | D2:1.5 D2:1.5 D2:1", .62)
    inner = lead(CHORDS, [("D3", "D4"), ("A3", "A4")], against=[as_line(THEME), as_line(BASS)])
    va.lines(B(5), inner, (.4, .5, .45, .55, .4))
    solo.sing(B(7), "_:1 G3:1 Bb3:1 D4:1 | D4:1 E4:.5 G4:1 E4:1.5", (.6, .75, .6))
    solo.sing(B(12), "_:1 F4:1 E4:1 A3:1", (.6, .7, .6))
    ti.note(B(5), "D2", 2, .55).note(B(9), "F2", 2, .5).note(B(12), "D2", 2, .5)
    ti.roll(B(12), "A2", 4, (.3, .62))

    # 13-20 the horns take it, the violins run
    s.harmony(B(13), CHORDS)
    hn.role = "melody"
    hn.sing(B(13), THEME, (.76, .86, .78, .92, .82), -12)
    fg.sing(B(13), THEME, .68, -12)
    run = (0, 1, 2, 1, 0, -3, 0, 2, 4, 2, 1, 0, 1, -1, 0, -3)
    t = B(13)
    for c, b in progression(CHORDS):
        for i in range(int(b * 4)):
            j = int((t - B(13)) * 4) + i
            k = figure(c, 74, [run[j % 16]])[0]
            d = .52 + (.13 if j % 16 in (0, 6, 12) else 0) + .05 * np.sin(j / 128 * np.pi)
            vl.note(t + i / 4, k, .25, d, "short")
            if j % 2 == 0:
                v2.note(t + i / 4, k - 12 if k - 12 >= 55 else k, .5, d + .02, "short")
        t += b
    machine(vc, B(13), CHORDS, (.66, .72))
    three(va, B(13), 8, ["D4 F4|E4 G4", "D4 F4|E4 G4", "Eb4 G4", "D4 G4|E4 G4", "D4 F4|D4 A4", "D4 F#4", "D4 G4|E4 G4", "D4 F4"], .62)
    cb.sing(B(13), BASS, (.68, .78))
    pads = lead(CHORDS, [("D3", "C4"), ("G3", "F4")], against=[as_line(THEME, -12), as_line(BASS)])
    tb.lines(B(13), pads, (.5, .56, .5, .66, .5))
    tu.sing(B(13), BASS, (.55, .6, .55, .7, .55))
    for i, k in enumerate("D2 Bb2 Eb2 A2 F2 F#2 G2 D2".split()):
        ti.note(B(13 + i), k, 1.5, .72).note(B(13 + i) + 3, k if i != 6 else "A2", 1, .58)
    kit.note(B(13), BASSDRUM, 2, .8).note(B(17), BASSDRUM, 2, .75).note(B(20), BASSDRUM, 2, .7)
    s.swish(B(16), 4, -27); s.crash(B(13), -25)
    vl.sing(B(20), "_:1 A5:3", (.62, .5))  # The A that stays.

    # 21-28 far away
    far = "F#m:4 Dmaj7#11:4 Bm7:4 C#7sus4:2 C#7:2 Dmaj7:4 Gm/Bb:4 Dm/A:4 A7:4"
    s.harmony(B(21), far)
    vl.sing(B(21), "A5:4", (.48, .3))
    so = s.part("violin", role="melody", level=7.5)
    turned = "C#6:3 B5:.5 A5:.5 | G#5:1.5 A5:1.5 F#5:1 | A5:3 G#5:.5 F#5:.5 | G#5:1 F#5:1 E#5:1 C#5:1 | C#6:1 D6:2 C#6:1 | Bb5:2.5 A5:.5 G5:1 | A5:2 G5:1 F5:1 | E5:3 _:1"
    turned = turned.replace("E#5", "F5")
    so.sing(B(21), turned, (.62, .72, .6, .74, .55))
    harp = s.part("harp", role="inner")
    t = B(21)
    for c, b in progression(far):
        notes = figure_chord(c, 54, int(b * 2))
        for i, k in enumerate(notes):
            harp.note(t + i / 2, k, min(2, b - i / 2), .55 + (.08 if i == 0 else 0) - .03 * (i % 2))
        t += b
    low = lead(far, [("F#3", "F#4"), ("C4", "A4")], against=[as_line(turned)])
    va.lines(B(21), low, (.42, .5, .42, .52, .45))
    trem.lines(B(21), lead(far, [("A4", "E5")], against=[as_line(turned)] + low), (.3, .38, .3))
    pizz.short(B(21), "F#2:1.5 F#2:1.5 F#2:1 | D2:1.5 D2:1.5 D2:1 | B1:1.5 B1:1.5 B1:1 | C#2:1.5 C#2:2.5 | D2:1.5 D2:1.5 D2:1 | Bb1:1.5 Bb1:1.5 Bb1:1 | A1:1.5 A1:1.5 A1:1 | A1:1.5 A1:1.5 A1:1", .5)
    ce = s.part("celesta", role="colour")
    ce.sing(B(22) + 2, "C#6:.5 A5:.5 F#6:1", .55, way="hold"); ce.sing(B(25) + 2, "F#6:.5 D6:.5 A6:1", .55, way="hold"); ce.sing(B(26) + 2, "D6:.5 Bb5:.5 G6:1", .5, way="hold")
    # The blow that comes out of nowhere.
    for n, k in (("celli_pizz", "C#3 G#3"), ("bassoons", "C#3 B3"), ("violas_pizz", "F4 B4"), ("horns", "F4 B4"), ("basses", "C#2")):
        s.part(n).hold(B(24) + 3, k, .4, .72, "short")
    kit.note(B(24) + 3, BASSDRUM, 1, .66)
    cb.hold(B(25), "D2", 4, (.4, .5)).hold(B(26), "Bb1", 4, (.45, .5)).hold(B(27), "A1", 8, (.45, .62))
    ti.roll(B(28), "A2", 4, (.25, .6))
    vc.short(B(28), "_:2 A2:.5! C#3:.5 E3:.5 G3:.5", (.5, .62))

    # 29-36 the hunt
    hunt = "Dm:8 Ebmaj7:4 A7/E:4 Dm/F:4 D7/F#:4 Gm:4 G#dim7:2 A7:2"
    s.harmony(B(29), hunt)
    machine(vc, B(29), "Dm:8 Ebmaj7:4 A7:4 Dm:4 D7:4 Gm:4", (.55, .8))
    vc.run(B(36), figure("G#dim7", 56, (0, 2, 4, 2)) + figure("A7", 57, (0, 2, 4, 7)), 4, (.78, .88))
    rise = "D2:8 | Eb2:4 | E2:4 | F2:4 | F#2:4 | G2:4 | G#2:2 A2:2"
    cb.sing(B(29), rise, (.5, .92))
    chase(va, B(29), "D4", True, .62)
    chase(v2, B(30), "D5", True, .66); chase(va, B(30), "D4", True, .55)
    chase(vl, B(31), "Eb5", False, .7, home=1); va.hold(B(31), "G4 Bb4", 4, (.5, .6)); v2.hold(B(31) + 2, "D5", 2, (.55, .62))
    chase(v2, B(32), "A4", "dark", .72); chase(va, B(32), "A4", "dark", .66); vl.hold(B(32), "G5", 4, (.6, .74))
    chase(vl, B(33), "D5", True, .78); chase(hn, B(33), "D4", True, .74); v2.hold(B(33), "A4 D5", 4, (.62, .72))
    chase(v2, B(34), "D5", False, .8); chase(hn, B(34), "D4", False, .78); chase(vl, B(34), "D6", False, .74)
    chase(vl, B(35), "G5", True, .86, home=1); chase(v2, B(35), "G5", True, .8, home=1); chase(hn, B(35), "G4", True, .84, home=1); chase(tp, B(35), "G4", True, .74, home=1)
    up1 = scale("G#4", "A6", "A Bb C# D E F G G#")[-17:-1]
    vl.run(B(36), up1, 4, (.78, .97)); v2.run(B(36), [k - 12 for k in up1], 4, (.75, .95))
    hn.sing(B(36), "B3+F4:2 C#4+G4:2", (.8, .95), way="strong")
    tp.sing(B(36), "D5:1 F5:1 E5:1 G5:1", (.75, .92), way="strong")
    chairs = lead(hunt, [("A2", "A3"), ("F3", "F4")], against=[as_line(rise)])
    tb.lines(B(29), chairs, (.3, .35, .45, .62, .92))
    tu.sing(B(33), "F2:4 | F#2:4 | G2:4 | G#2:2 A2:2", (.5, .9))
    va.lines(B(33), lead("Dm/F:4 D7/F#:4 Gm:4 G#dim7:2 A7:2", [("D4", "F4"), ("A4", "D5")]), (.6, .85), "strong")
    fg.lines(B(29), lead(hunt, [("D3", "D4")], against=[as_line(rise)]), (.45, .8))
    for i, k in enumerate("D2 D2 Eb2 E2 F2 F#2 G2".split()):
        three(ti, B(29 + i), 1, [k], .5 + i * .05)
    ti.roll(B(36), "A2", 4, (.55, .97))
    kit.roll(B(35), SNARE, 8, (.18, .8))
    for i in range(4):
        kit.note(B(33 + i), BASSDRUM, 1, .6 + i * .07)
    s.swish(B(35), 8, -17)

    # 37-44 everything
    s.harmony(B(37), CHORDS)
    vl.sing(B(37), THEME, (.95, .97, .92, 1.0, .95), 12)
    fl.sing(B(37), THEME, .95, 12)
    v2.sing(B(37), THEME, (.95, .97, .9, 1.0, .93))
    tp.sing(B(37), THEME, (.8, .86, .8, .92, .84))
    hn.role = "counter"
    hn.sing(B(37), AGAINST, (.8, .84, .92, .84, .92))
    machine(vc, B(37), CHORDS, .84)
    machine(va, B(37), CHORDS, .78, 62)
    fg.sing(B(37), BASS, .8, 12)
    cb.sing(B(37), BASS, .93)
    tu.sing(B(37), BASS, (.8, .78, .9))
    tb.lines(B(37), lead(CHORDS, [("A2", "A3"), ("D3", "D4"), ("G3", "G4")], against=[as_line(THEME), as_line(BASS, 12)]), (.8, .74, .72, .82, .86, .8), "strong")
    voices = lead(CHORDS, [("D3", "C4"), ("A3", "F4"), ("D4", "C5"), ("A4", "F5")], against=[as_line(THEME), as_line(BASS, 12)])
    s.part("men").lines(B(37), voices[:2], (.8, .85, .8, .92, .85))
    s.part("women").lines(B(37), voices[2:], (.85, .9, .85, .97, .9))
    for i, k in enumerate("D2 Bb2 Eb2 A2 F2 F#2 G2 D2".split()):
        three(ti, B(37 + i), 1, [k], .84, .8)
        kit.note(B(37 + i), BASSDRUM, 1, .92).note(B(37 + i) + 3, BASSDRUM, 1, .66)
        kit.short(B(37 + i), "_:1 D2:.25 D2:.25 D2:.5 _:1 D2:.5 D2:.25 D2:.25", .5)
    s.crash(B(37), -17); s.crash(B(41), -18, key=CRASH2); s.boom(B(37), -15); s.boom(B(41), -17); s.crash(B(44), -20); s.boom(B(44), -15)
    s.swish(B(40), 4, -22)
    hotter(s, far, hunt)
    return s


def hotter(s, far, hunt):
    """The second file of heron_1, for when the fight gets hot: drums that ride on the machine, and voices."""
    B = s.bar
    tk, sn = s.part("taiko", "taiko +", stem="more", level=1), s.part("kit", "snare +", stem="more", level=-2, pan=-0.2)
    men, women = s.part("men", "men +", stem="more", level=1), s.part("women", "women +", stem="more", level=1)
    tp = s.part("trumpets", "trumpets +", stem="more", level=-1)

    def ride(first, last, a, b, busy=True):
        for bar in range(first, last + 1):
            d = a + (b - a) * (bar - first) / max(1, last - first)
            for x, e in ((0, .08), (1.5, -.02), (3, .04)):
                tk.note(B(bar) + x, "E2", 1, d + e)
            if busy:
                for x in (.5, 1, 2, 2.5, 3.5, 3.75) if bar % 4 else (.5, 1, 2, 2.5, 3.25, 3.5, 3.75):
                    tk.note(B(bar) + x, "C3", .4, d - .24)
                for i in range(16):
                    if i not in (0, 6, 12):
                        sn.note(B(bar) + i / 4, SNARE, .2, d - .42 + (.1 if i in (4, 10, 14) else 0))
    ride(1, 4, .55, .6, False); ride(5, 12, .6, .66); ride(13, 20, .72, .76); ride(21, 28, .42, .46, False); ride(29, 36, .58, .88); ride(37, 43, .88, .9)
    tk.note(B(44), "E2", 2, .95).note(B(44) + 1.5, "E2", 1, .8).note(B(44) + 3, "E2", 1, .7)
    stand = "D3+A3:8 D3+Bb3:4 C#3+A3:4"
    men.sing(B(1), stand, (.4, .55), way="hold")
    low = lead(CHORDS, [("C3", "D4"), ("G3", "F4")], against=[as_line(THEME), as_line(BASS, 12)])
    t = B(5)
    for v in low:  # They hammer the machine's accents.
        x = 0.0
        for k, b in v:
            for q in (0, 1.5, 3, 4, 5.5, 7):
                if x % 8 <= q < x % 8 + b:
                    men.note(B(5) + x - x % 8 + q, k, 1.2, .62, "strong")
            x += b
    women.lines(B(5), lead(CHORDS, [("G4", "E5")], against=[as_line(THEME), as_line(BASS, 12)]), (.4, .55, .45))
    choir = lead(CHORDS, [("C3", "C4"), ("G3", "F4"), ("D4", "C5"), ("A4", "F5")], against=[as_line(THEME, -12), as_line(BASS, 12)])
    men.lines(B(13), choir[:2], (.7, .8, .7), "strong"); women.lines(B(13), choir[2:], (.68, .82, .7))
    for bar, k in enumerate(("D5 F5", "D5 F5", "D5 G5", "C#5 G5", "D5 F5", "C5 F#5", "D5 G5", "A4 D5")):
        tp.hold(B(13 + bar) + (2.5 if bar != 6 else 1), k, .5, .72, "short")
    women.lines(B(21), lead(far, [("C#4", "B4"), ("F#4", "E5")]), (.45, .5, .45, .55)); men.lines(B(21), lead(far, [("F#3", "F#4")]), (.4, .5))
    men.lines(B(29), lead(hunt, [("D3", "D4"), ("A3", "F4")]), (.5, .9), "strong"); women.lines(B(31), [v[1:] for v in lead(hunt, [("D4", "D5"), ("A4", "A5")])], (.5, .97), "strong")
    women.sing(B(37), THEME, (.95, .97, .92, 1.0, .95))


def figure_chord(name, low, n):
    """A harp going up and down through a chord."""
    pcs, bass = chord(name)
    keys = [k for k in range(low - 6, low + 34) if k % 12 in pcs]
    first = min((k for k in range(low - 12, low + 6) if k % 12 == bass), key=lambda k: abs(k - low + 4))
    keys = [first] + [k for k in keys if k > first + 4]
    wave = [0, 1, 2, 3, 4, 3, 2, 1] if n >= 8 else [0, 1, 2, 3]
    return [keys[w] for w in (wave * 4)[:n]]


# --------------------------------------------------------------------------- heron_turn

def heron_turn():
    s = Piece("heron_turn", 168, 4, 3)
    s.harmony(0, "Gb/C:8 C7b9:4 Fm:4")
    # It throws its wings up and screams.
    s.boom(0, -11, seconds=2.4); s.tamtam(0, -15); s.crash(0, -16)
    s.part("kit").note(0, BASSDRUM, 2, 1.0).note(8, BASSDRUM, 1, .85).note(10, BASSDRUM, 1, .85).note(11, BASSDRUM, 1, .88)
    fl = s.part("flutes", role="colour")
    fl.run(0, scale("Gb5", "Db7", "Gb Ab Bb Db F"), 1, (.7, 1.0), "first"); fl.sing(1, "Db7:3 Bb6:1 Gb6:2", (1.0, .5))
    pc = s.part("piccolo", role="colour", level=-2)
    pc.run(0.2, scale("Gb6", "Db7", "Gb Ab Bb Db F"), .8, (.7, .95), "first"); pc.sing(1, "Db7:3", (.95, .4))
    vl, v2 = s.part("violins", role="colour"), s.part("violins2", role="colour")
    vl.run(0, scale("Bb4", "Gb6", "Gb Ab Bb C Db Eb F"), 1, (.7, 1.0)); vl.sing(1, "Gb6:3 F6:1 Db6:1 Bb5:1", (1.0, .55), way="strong")
    v2.run(0, scale("Gb4", "Db6", "Gb Ab Bb C Db Eb F"), 1, (.7, 1.0)); v2.sing(1, "Db6:3 C6:1 Bb5:1 Gb5:1", (1.0, .55), way="strong")
    s.part("violins_trem", role="colour").hold(1, "Bb5 Db6 Gb6", 6, (1.0, .7, .45), "strong")
    s.part("women").hold(0, "Gb4 Bb4 Db5 Gb5", 7, (.95, .8, .4), "strong")
    s.part("men").hold(0, "C3 Gb3 Bb3", 7, (.95, .8, .5), "strong")
    s.part("horns").sing(0, "Bb3+Db4:1 Db4+Gb4:1 Gb4+Bb4:4 _:2", (.8, 1.0, .8, .45), way="strong")
    s.part("trombones").hold(0, "C3 Gb3 Db4", 6.5, (1.0, .7, .5), "strong")
    s.part("tuba", role="bass").hold(0, "C2", 7, (1.0, .7, .5), "strong")
    s.part("basses", role="bass").hold(0, "C1 C2", 12, (1.0, .6, .5, .95), "strong")
    s.part("celli").hold(0, "C2 Gb2", 6, (1.0, .7, .4), "strong")
    s.part("piano").hold(0, "C1 C2 Gb2", 6, .9)
    s.part("timpani", role="bass").roll(0, "C2", 7.5, (.95, .4, .5)).roll(8, "C2", 4, (.5, 1.0))
    # Three blows, and up.
    for n, k in (("horns", "E4 Bb4"), ("trombones", "Bb2 E3 Db4"), ("trumpets", "G4 Db5"), ("violas", "E4 Bb4"), ("celli", "C3 G3")):
        for x in (8, 10, 11):
            s.part(n).hold(x, k, .8, .84 + .03 * (x - 8), "strong")
    up1 = scale("C4", "E6", "C Db E F G Ab Bb")
    vl.run(8, up1[-16:], 4, (.7, 1.0)); v2.run(8, up1[:16], 4, (.7, 1.0))
    s.part("violas").run(8, up1[:12], 4, (.6, .9))
    s.part("kit").roll(8, SNARE, 4, (.35, .88))
    s.swish(7, 5, -16)
    return s


# --------------------------------------------------------------------------- heron_2

def gallop(p, at, keys, dyn, octave=None):
    """Long short long short. keys: (name, beats)."""
    total = sum(b for _, b in keys)
    t = 0.0
    c = boss_curve(dyn)
    for k, beats in keys:
        for i in range(int(beats)):
            d = float(np.interp(t / total, np.linspace(0, 1, 100), c)) + (.07 if i % 4 == 0 else .02 if i % 2 == 0 else 0)
            for q in (pitch(k),) + ((pitch(k) + octave,) if octave else ()):
                q += 12 if q < p.b["low"] else 0
                p.note(at + t, q, 2 / 3, d, "short")
                p.note(at + t + 2 / 3, q, 1 / 3, d - .12, "short")
            t += 1


def gusts(p, at, chords, near, dyn, shape, every=1 / 3, shift=0):
    """Triplets that blow up and down through every chord."""
    t = 0.0
    prog = progression(chords)
    total = sum(b for _, b in prog)
    c = boss_curve(dyn)
    j = shift
    for name, beats in prog:
        for i in range(int(round(beats / every))):
            x = t + i * every
            d = float(np.interp(x / total, np.linspace(0, 1, 100), c)) + (.08 if j % 3 == 0 else 0)
            p.note(at + x, figure(name, near, [shape[j % len(shape)]])[0], every, d, "short")
            j += 1
        t += beats


def heron_2():
    s = Piece("heron_2", 168, 4, 56)
    B = s.bar
    for name, a, b in (("storm", 1, 8), ("horns", 9, 16), ("higher", 17, 24), ("eye", 25, 32), ("rising", 33, 40), ("all", 41, 48), ("further", 49, 56)):
        s.section(name, a, b)
    s.fader = [(1, 3), (8, 1.5), (16, 0.5), (24.7, 0), (25.2, 5), (32, 5), (36, 1.5), (40, 0), (56.5, 0), (57, 3)]
    vl, v2, va, vc, cb = (s.part(n) for n in ("violins", "violins2", "violas", "celli", "basses"))
    cb.role = "bass"
    hn, tp, tb, tu = s.part("horns", role="counter"), s.part("trumpets", level=0), s.part("trombones"), s.part("tuba", role="bass")
    fl, pc, fg = s.part("flutes"), s.part("piccolo"), s.part("bassoons")
    women, men = s.part("women"), s.part("men")
    ti, kit, tk = s.part("timpani", role="bass"), s.part("kit"), s.part("taiko")
    F = up(CHORDS, 3)
    wave = (0, 2, 4, 7, 4, 2, 0, 2, 4, 6, 4, 2)
    wave2 = (4, 2, 0, -3, 0, 2, 4, 2, 0, -1, 0, 2)

    def drums(bar, bars, d, fill=True):
        for i in range(bars):
            a = B(bar + i)
            tk.note(a, "E2", 1, d + .08).note(a + 2, "E2", 1, d)
            for x in (2 / 3, 1, 5 / 3, 8 / 3, 3, 11 / 3):
                tk.note(a + x, "B2" if x in (1, 3) else "E2", .4, d - .2 + (.06 if x in (1, 3) else 0))
            if i % 2 == 0:
                kit.note(a, BASSDRUM, 2, d + .1)
            if fill and i % 4 == 3:
                for j in range(6):
                    kit.note(a + 2 + j / 3, SNARE, .3, d - .28 + j * .05)

    # 1-8 the storm
    storm = "Fm:8 Dbmaj7:4 Gbmaj7:4 Fm:4 Fm/Ab:4 Bbm7:4 C7:4"
    s.harmony(B(1), storm)
    for i, (a, b) in enumerate(((1, "Fm:8"), (3, "Dbmaj7:4 Gbmaj7:4"), (5, "Fm:8"), (7, "Bbm7:4 C7:4"))):
        gusts(vl, B(a), b, 77, (.55, .85, .6), wave)
        gusts(v2, B(a), b, 65, (.55, .85, .6), wave2)
        gusts(va, B(a), b, 65, (.5, .78, .55), wave2, shift=6)
        fl.run(B(a) + 2, scale("C5", "C6", "F G Ab Bb C Db Eb") if i != 3 else scale("Bb4", "Bb5", "Bb C Db E F G Ab"), 2, (.45, .85)); fl.run(B(a) + 4, reversed(scale("F5", "F6", "F G Ab Bb C Db Eb")), 2, (.85, .45))
    low1 = [("F2", 8), ("Db2", 4), ("Gb2", 4), ("F2", 4), ("Ab2", 4), ("Bb2", 4), ("C2", 4)]
    gallop(vc, B(1), low1, (.78, .84), 12); gallop(cb, B(1), [(pitch(k) - (12 if pitch(k) > 40 else 0), b) for k, b in low1], (.82, .88))
    call = "C3:1 F3:2 G3:1 | Ab3:2.5 G3:.5 Eb3:1 | F3:4 | _:1 Bb2:1 Db3:1 F3:1 | C3:1 F3:2 G3:1 | Ab3:3 C4:1 | Db4:2 Bb3:1 F3:1 | G3:2 E3:2"
    tb.role = "melody"
    tb.sing(B(1), call, (.9, .95), way="strong"); tb.sing(B(1), call, .86, 0 - 0, way="strong") if False else None
    tu.sing(B(1), call, (.82, .88), -12, way="strong"); fg.sing(B(1), call, .85)
    hn.sing(B(3), "Ab3+C4:4 | Bb3+Db4:4", (.6, .85)); hn.sing(B(7), "Db4+F4:4 | E4+Bb4:4", (.7, .92))
    drums(1, 8, .76)
    for i, k in enumerate("F2 F2 Db2 Gb2 F2 Ab2 Bb2 C2".split()):
        ti.note(B(1 + i), k, 2, .85).note(B(1 + i) + 2 + 2 / 3, k, .4, .62).note(B(1 + i) + 3, k, 1, .72)
    s.crash(B(1), -17); s.boom(B(1), -14); s.crash(B(5), -22, key=CRASH2); s.swish(B(8), 4, -21)

    # 9-16 the horns
    s.harmony(B(9), F)
    hn.role = "melody"; tb.role = "inner"
    hn.sing(B(9), THEME, (.9, .95, .88, 1.0, .92), -9)
    va.sing(B(9), THEME, .85, -9)
    gusts(vl, B(9), F, 77, (.6, .68, .62, .72, .7), wave)
    gusts(v2, B(9), F, 65, (.56, .64, .6, .7, .66), wave2)
    fl.run(B(12), reversed(scale("C5", "Bb6", "C Db E F G Ab Bb")), 3, (.85, .5))
    low2 = [("F2", 4), ("Db2", 3), ("Eb2", 1), ("Gb2", 4), ("C2", 4), ("Ab2", 4), ("A2", 4), ("Bb2", 2), ("C3", 2), ("F2", 4)]
    gallop(vc, B(9), low2, .76, 12); gallop(cb, B(9), [(pitch(k) - (12 if pitch(k) > 40 else 0), b) for k, b in low2], .82)
    bass2 = "F2:4 | Db2:3 Eb2:1 | Gb2:4 | C2:4 | Ab2:4 | A2:4 | Bb2:2 C3:2 | F2:4"
    tu.sing(B(9), bass2, (.7, .75)); fg.sing(B(9), bass2, .7, 0)
    tb.lines(B(9), lead(F, [("F2", "F3"), ("C3", "C4")], against=[as_line(THEME, -9), as_line(bass2)]), (.6, .68, .6, .72, .62), "strong")
    men.lines(B(9), lead(F, [("F2", "F3"), ("Bb2", "C4"), ("E3", "F4")], against=[as_line(THEME, -9), as_line(bass2)]), (.7, .78, .7, .85, .78))
    drums(9, 8, .7)
    for i, k in enumerate("F2 Db2 Gb2 C2 Ab2 A2 Bb2 F2".split()):
        ti.note(B(9 + i), k, 2, .8).note(B(9 + i) + 3, k, 1, .66)
    s.crash(B(9), -21); s.boom(B(9), -17); s.swish(B(15), 8, -20)

    # 17-24 a minor third higher
    A = up(CHORDS, 6)
    s.harmony(B(17), A)
    vl.role = tp.role = "melody"; hn.role = "counter"
    vl.sing(B(17), THEME, (.95, 1.0, .93, 1.0, .95), 6); fl.sing(B(17), THEME, .95, 6); pc.sing(B(17), THEME, .8, 18)
    v2.sing(B(17), THEME, .93, 6)
    tp.sing(B(17), THEME, (.84, .9, .82, .95, .85), -6)
    hn.sing(B(17), AGAINST, (.82, .87, .93, .87, .93), -6)
    gusts(va, B(17), A, 63, .72, wave2)
    low3 = [("Ab2", 4), ("E2", 3), ("F#2", 1), ("A2", 4), ("Eb2", 4), ("B2", 4), ("C3", 4), ("Db3", 2), ("Eb3", 2), ("Ab2", 4)]
    gallop(vc, B(17), low3, .8, 12); gallop(cb, B(17), [(pitch(k) - (12 if pitch(k) > 40 else 0), b) for k, b in low3], .86)
    bass3 = "Ab2:4 | E2:3 F#2:1 | A2:4 | Eb2:4 | B2:4 | C3:4 | Db3:2 Eb3:2 | Ab2:4"
    tu.sing(B(17), bass3, .78); fg.sing(B(17), bass3, .72)
    tb.lines(B(17), lead(A, [("Ab2", "Ab3"), ("Eb3", "Eb4")], against=[as_line(THEME, 6), as_line(bass3)]), .76, "strong")
    choir = lead(A, [("Eb3", "Eb4"), ("Ab3", "F4"), ("Eb4", "C5"), ("Ab4", "G5")], against=[as_line(THEME, 6), as_line(bass3)])
    men.lines(B(17), choir[:2], (.82, .9, .85, .95, .8)); women.lines(B(17), choir[2:], (.85, .95, .88, 1.0, .82))
    drums(17, 8, .76, True)
    for i, k in enumerate("Ab2 E2 A2 Eb2 B2 C2 Db2 Ab2".split()):
        ti.note(B(17 + i), k, 2, .86).note(B(17 + i) + 3, k, 1, .7)
    s.crash(B(17), -17); s.boom(B(17), -14); s.crash(B(21), -20, key=CRASH2); s.swish(B(20), 4, -23)

    # 25-32 the eye of the storm
    eye = "C#m:6 G#m/B:2 Amaj7:4 F#m7:2 B7:2 C#m/G#:4 Amaj7:4 E/G#:4 C7/G:4"
    s.harmony(B(25), eye)
    s.crash(B(25), -27); s.tamtam(B(25), -26)
    song = "G#4:2 C#5:4 D#5:2 | E5:6 D#5:2 | G#4:2 E5:4 F#5:2 | G#5:4 G5:4"
    solo = s.part("flute", role="melody", level=3)
    solo.sing(B(25), song, (.55, .68, .58, .75, .7))
    s.part("violin", role="melody", level=0).sing(B(29), "G#4:2 E5:4 F#5:2 | G#5:4 G5:4", (.5, .7, .6), 12)
    pads = lead(eye, [("A3", "E4"), ("C#4", "A4")], against=[as_line(song)])
    women.lines(B(25), pads, (.42, .5, .42, .55, .5))
    men.lines(B(25), lead(eye, [("C#3", "C#4")], against=[as_line(song)] + pads), (.4, .48, .4, .55, .5))
    under = "C#2:6 B1:2 | A1:4 | F#1:2 B1:2 | G#1:4 | A1:4 | G#1:4 | G1:4"
    cb.sing(B(25), under, (.55, .5, .55, .6), way="hold")
    s.part("celli_trem").sing(B(25), under, (.45, .42, .45, .55), 12, way="hold")
    harp = s.part("harp")
    t = B(25)
    for c, b in progression(eye):
        keys = figure_chord(c, 56, 8)
        for i in range(int(b * 3)):
            harp.note(t + i / 3, keys[(0, 1, 2, 3, 4, 3, 2, 3, 4, 3, 2, 1)[i % 12]], min(2, b - i / 3), .5 + (.08 if i % 12 == 0 else 0) - .02 * (i % 3))
        t += b
    for i in range(8):
        ti.note(B(25 + i), "C2" if i == 7 else "C#2", 1, .5).note(B(25 + i) + 1 / 3 * 2, "C2" if i == 7 else "C#2", 1, .4)
    s.swish(B(31), 8, -26)

    # 33-40 it gathers
    steps = ["C7", "Db/C", "Gb/C", "G7/C", "Fm/C", "Bbm/C", "D7/C", "C7"]
    rising = " ".join(c + ":4" for c in steps)
    s.harmony(B(33), rising)
    line = "G4:4 | Ab4:4 | Bb4:4 | B4:4 | C5:4 | Db5:4 | D5:4 | E5:4"
    s.part("violins_trem", role="counter").sing(B(33), line, (.5, .95), way="hold")
    s.part("violins_trem").sing(B(37), "C6:4 | Db6:4 | D6:4 | E6:4", (.55, .95), way="hold")
    gallop(cb, B(33), [("C2", 32)], (.55, .95)); gallop(vc, B(33), [("C2", 32)], (.52, .9), 12)
    roots = (("C4", "dark"), ("Db4", False), ("Gb4", False), ("G4", "dark"), ("F4", True), ("Bb4", True), ("D5", "dark"))
    who = ((va,), (va, v2), (v2,), (v2, vl), (vl, hn), (vl, tp), (vl, tp, hn))
    for i, (r, ps) in enumerate(zip(roots, who)):
        for p in ps:
            k = pitch(r[0]) + {vl: 12, v2: 0, va: 0, hn: 0 if pitch(r[0]) < 67 else -12, tp: 0}[p]
            if p is vl and k > 81:
                k -= 12
            chase(p, B(33 + i), k, r[1], .6 + .045 * i, 1 / 3)
    chords5 = lead(rising, [("G2", "G3"), ("E3", "Eb4")], against=[as_line(line)])
    tb.lines(B(33), chords5, (.35, .5, .95)); tu.hold(B(37), "C2", 16, (.45, .95))
    hn.lines(B(33), lead("C7:4 Db/C:4 Gb/C:4 G7/C:4", [("G3", "Eb4"), ("C4", "Bb4")], against=[as_line(line)]), (.4, .62))
    voices = lead(rising, [("E3", "F4"), ("G3", "Bb4"), ("G4", "E5")], top=as_line(line))
    men.lines(B(33), voices[:1], (.4, .9)); women.lines(B(33), voices[1:], (.4, .95))
    ti.roll(B(33), "C2", 16, (.3, .5), .11).roll(B(37), "C2", 16, (.5, 1.0))
    run8 = scale("C5", "C7", "C Db E F G Ab Bb")
    vl.run(B(40), run8[:14], 4, (.8, 1.0)); v2.run(B(40), [k - 12 for k in run8[:14]], 4, (.8, 1.0)); fl.run(B(40), run8[:14], 4, (.7, .95))
    kit.roll(B(38), SNARE, 12, (.15, .85)); s.swish(B(37), 16, -15, ring=1.2)
    for i in range(8):
        tk.note(B(33 + i), "E2", 1, .55 + .05 * i).note(B(33 + i) + 2, "E2", 1, .45 + .05 * i)
        if i > 3:
            for x in (1, 5 / 3, 3, 11 / 3):
                tk.note(B(33 + i) + x, "B2", .5, .3 + .05 * i)

    # 41-48 theme, everybody
    s.harmony(B(41), F)
    vl.sing(B(41), THEME, (.98, 1.0, .95, 1.0, .98), 3); v2.sing(B(41), THEME, .96, 3)
    fl.sing(B(41), THEME, .97, 15); pc.sing(B(41), THEME, .8, 15)
    tp.sing(B(41), THEME, (.92, .95, .9, 1.0, .92), -9)
    hn.sing(B(41), AGAINST, (.85, .88, .95, .88, .95), 3)
    gusts(va, B(41), F, 65, .8, wave2)
    gallop(vc, B(41), low2, .86, 12); gallop(cb, B(41), [(pitch(k) - (12 if pitch(k) > 40 else 0), b) for k, b in low2], .92)
    tu.sing(B(41), bass2, .88); fg.sing(B(41), bass2, .8)
    tb.lines(B(41), lead(F, [("Ab2", "Ab3"), ("C3", "D4"), ("F3", "F4")], against=[as_line(THEME, 3), as_line(bass2)]), (.85, .8, .8, .9), "strong")
    choir = lead(F, [("C3", "C4"), ("F3", "F4"), ("C4", "Bb4"), ("F4", "F5")], against=[as_line(THEME, 3), as_line(bass2)])
    men.lines(B(41), choir[:2], (.92, .95, .9, 1.0)); women.lines(B(41), choir[2:], (.95, 1.0, .95, 1.0))
    drums(41, 16, .84)
    for i, k in enumerate("F2 Db2 Gb2 C2 Ab2 A2 Bb2 F2 Db2 Eb2 F2 C2 Bb2 Bb2 C2 C2".split()):
        ti.note(B(41 + i), k, 2, .92).note(B(41 + i) + 2 + 2 / 3, k, .4, .68).note(B(41 + i) + 3, k, 1, .78)
        kit.note(B(41 + i), BASSDRUM, 2, .92)
    s.crash(B(41), -14); s.boom(B(41), -12); s.crash(B(45), -17, key=CRASH2); s.swish(B(47), 8, -18)

    # 49-56 and further
    more = "Db:4 Eb:4 Fm:3 Eb:1 Ab/C:3 Eb/Bb:1 Gbmaj7/Bb:4 Bbm7:4 C7sus4:4 C7:4"
    s.harmony(B(49), more)
    climb = "Ab4:1 Db5:2 Eb5:1 | Bb4:1 Eb5:2 F5:1 | C5:1 F5:2 G5:1 | Ab5:3 G5:1 | F5:2.5 Eb5:.5 Db5:1 | F5:1 Db5:1 Bb4:1 Db5:1 | F5:2 G5:2 | E5:2 G5:1 Bb5:1"
    vl.sing(B(49), climb, (.95, 1.0, 1.0, .95, .98), 12); v2.sing(B(49), climb, .97); fl.sing(B(49), climb, .97, 12); pc.sing(B(51), "C7:1 F6:2 G6:1 | Ab6:3 G6:1".replace("C7", "C6"), .85, 12)
    tp.sing(B(49), climb, (.9, .97, 1.0, .9, .96))
    horns = "F4:3 Ab4:1 | G4:3 Bb4:1 | C5:3 Bb4:1 | C5:1 Bb4:.5 Ab4:.5 Eb4:1 Bb3:1 | Db4:1 F4:1 Bb4:2 | Ab4:2 F4:2 | G4:1 F4:1 C5:2 | Bb4:2 E4:1 G4:1"
    hn.sing(B(49), horns, (.92, 1.0, 1.0, .92, 1.0))
    bass4 = "Db2:4 | Eb2:4 | F2:3 Eb2:1 | C2:3 Bb1:1 | Bb1:4 | Bb1:4 | C2:4 | C2:4"
    low4 = [("Db2", 4), ("Eb2", 4), ("F2", 3), ("Eb2", 1), ("C2", 3), ("Bb1", 1), ("Bb2", 4), ("Bb2", 4), ("C2", 4), ("C2", 4)]
    gallop(vc, B(49), low4, .88, 12); gallop(cb, B(49), [(pitch(k) - (12 if pitch(k) > 40 else 0), b) for k, b in low4], .94)
    tu.sing(B(49), bass4, .9); fg.sing(B(49), bass4, .8, 12)
    gusts(va, B(49), more, 65, (.8, .88, .8), wave2)
    choir = lead(more, [("C3", "C4"), ("F3", "F4"), ("Db4", "Bb4"), ("Ab4", "Ab5")], against=[as_line(climb), as_line(bass4)])
    org = s.part("organ", level=-3)  # The hall itself starts to sing.
    org.lines(B(41), lead(F, [("F3", "F4"), ("C4", "Bb4")], against=[as_line(THEME, 3), as_line(bass2)]), (.6, .75)); org.sing(B(41), bass2, (.7, .8), way="hold")
    org.lines(B(49), lead(more, [("F3", "F4"), ("C4", "Bb4")], against=[as_line(climb), as_line(bass4)]), (.75, .9)); org.sing(B(49), bass4, (.8, .9), way="hold")
    tb.lines(B(49), lead(more, [("Ab2", "Ab3"), ("C3", "Db4"), ("F3", "G4")], against=[as_line(climb), as_line(bass4)]), (.88, .95, .85, .95), "strong")
    men.lines(B(49), choir[:2], (.95, 1.0, .92, 1.0)); women.lines(B(49), choir[2:], (.97, 1.0, .95, 1.0))
    s.crash(B(49), -15); s.crash(B(52), -15); s.boom(B(49), -13); s.boom(B(52), -12); s.crash(B(53), -19, key=CRASH2)
    kit.roll(B(55), SNARE, 8, (.25, .8)); s.swish(B(55), 8, -17); ti.roll(B(56), "C2", 4, (.6, .95))
    return s


# --------------------------------------------------------------------------- heron_won

def heron_won():
    """The storm breaks (B flat, C), the light returns (D major), and the song sounds in major for the first time. It
    still stops on its open last note, over a G that leads somewhere else."""
    s = Piece("heron_won", 92, 4, 5, tempo=[(0, 104), (4, 94), (12, 90), (14, 72), (40, 66)])
    har = "Bb:2 C:2 D:4 Bm7:3 Em7/G:1 A/C#:2 Gadd9:8"
    s.harmony(0, har)
    s.section("break", 1, 1); s.section("light", 2, 3); s.section("open", 4, 5)
    s.boom(0, -12, seconds=2.4); s.crash(0, -15, 4.5); s.tamtam(0, -18); s.crash(4, -26, 4.4)
    s.part("kit").note(0, BASSDRUM, 2, .95)
    s.part("timpani", role="bass").note(0, "Bb2", 2, .95).roll(1, "C2", 3, (.5, .7, .3)).note(4, "D2", 3, .5)
    vl, v2, va, vc, cb = (s.part(n) for n in ("violins", "violins2", "violas", "celli", "basses"))
    cb.role = "bass"
    cb.sing(0, "Bb1:2 C2:2 D2:4 B1:3 G1:1 A1:2 G1:5.5", (.95, .8, .55, .55, .35))
    s.part("tuba", role="bass").sing(0, "Bb1:2 C2:2 D2:3", (.9, .8, .3))
    s.part("trombones").sing(0, "Bb2+F3+D4:2 C3+G3+E4:2 D3+A3+F#4:3", (.92, .8, .3), way="strong")
    s.part("horns").sing(0, "D4+F4:2 E4+G4:2 F#4+A4:1.5", (.95, .85, .4), way="strong")
    s.part("women").sing(0, "F4+Bb4+D5:2 G4+C5+E5:2 A4+D5+F#5:4 F#4+B4+D5:3 G4+B4+E5:1 A4+C#5:2 G4+B4:5", (.95, .85, .6, .5, .5, .25), way="hold")
    s.part("men").sing(0, "Bb2+D3:2 C3+E3:2 D3+A3:4 B2+F#3:3 B2+G3:1 C#3+E3:2 G2+D3:5", (.92, .8, .5, .45, .25), way="hold")
    vl.sing(0, "D6:2 E6:2 F#6:4", (.95, .85, .3)); v2.sing(0, "Bb5:2 C6:2 D6:4", (.95, .85, .3))
    up1 = scale("D4", "A6", "D E F# A B")
    s.part("harp", role="colour").run(3, up1, 1.4, (.5, .8), "hold").hold(12, "A2 E3 A3 C#4 E4", 1.9, .6, roll=.08).hold(14, "G2 D3 G3 B3 D4 A4", 6, .6, roll=.12)
    # The song.
    song = "A4:1 D5:2 E5:1 | F#5:3 E5:1 | C#5:2 D5:5.5"
    s.part("horn", role="melody", level=4).sing(4, song, (.62, .78, .7, .72, .4), -12)
    vl.sing(4, "_:1 D5:2 E5:1 | F#5:3 E5:1 | C#5:2 D5:5.5", (.4, .55, .66, .58, .25))
    s.part("flute", role="melody").sing(8, "F#5:3 E5:1 | C#5:2 D5:5", (.5, .62, .4), 12)
    s.part("celesta", role="colour").sing(14.5, "D6:.5 A6:.5 B6:.5 D7:2", .6, way="hold")
    inner = lead("D:4 Bm7:3 Em7/G:1 A/C#:2 Gadd9:5.5", [("D3", "C#4"), ("F#3", "G4"), ("B3", "B4")], against=[as_line(song)])
    vc.lines(4, inner[:1], (.55, .6, .55, .25)); va.lines(4, inner[1:2], (.5, .58, .5, .25)); v2.lines(8, [v[1:] for v in inner[2:]], (.45, .55, .45, .22))
    return s


PIECES = {f.__name__: f for f in (heron_start, heron_1, heron_turn, heron_2, heron_won)}

if __name__ == "__main__":
    only = sys.argv[1:]
    # The loops first: a beginning ends with the first notes of its loop.
    for name, how in (("heron_1", dict(loud=-17.5, quality=2, more=0)), ("heron_2", dict(loud=-16.5, quality=2)), ("heron_start", dict(loop=False, loud=-15.5, joint=8, into="heron_1")),
                      ("heron_turn", dict(loop=False, loud=-14.5, joint=12, into="heron_2")), ("heron_won", dict(loop=False, loud=-18))):
        if not only or name in only:
            PIECES[name]().save(**how)

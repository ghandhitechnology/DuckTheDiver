"""THE GOOD BOY. He was told to stay, thirty years ago, and he did.

His music is the waltz the radio plays, note for note, grown as big as he is. In the four holes of
the waltz, where the radio is silent, he howls: that is always the horns.

WALTZ (16 bars of 3):  E- C | B C D | C- A | howl E>A | D- F | E D C | B- E | howl B>G#
                       E- C | B C D | C- E | howl A>C | D C B | A G# B | howl E>A, two bars

good_boy_1, 96.774 bpm like the radio, 48 bars, A minor
   1-16  Heavy, limping (every second step comes late and has no strength), noble and sad. Cellos and violas
         sing it; one far horn howls. The bass walks down: A G# A G F E. From bar 9 the violins answer.
  17-20  He stops and listens. F minor, almost nothing: clarinet, a heartbeat.
  21-32  It hurts, and it gets dangerous: the head of the waltz climbs through C minor and E flat minor, two
         against three hammering underneath, until everything hangs on an E7.
  33-48  The whole waltz with everybody. Violins in octaves, all horns howl, choir. The bass now goes down in
         half steps, A G# G F# F E, and over the F sharp there is one bar of D major: that is the good dog in it.
         The last howl does not come home (F instead of A minor), and it sinks back into the limp.
good_boy_2, 193.548 bpm, so three old beats are two new bars, 96 bars, A major against A minor
   1-8   The bus! He runs. A major, with an F in it already.
   9-24  The waltz at a gallop. Eight bars in major, then it slips into minor without slowing down.
  25-40  F sharp minor, B minor, up into a blazing C major, and back to the edge.
  41-48  He stands still for a moment. The waltz at its real, slow pace: piano, a far horn. Bass A G# G F#.
  49-80  And while he races on underneath, the waltz sings over him at the radio's own pace: choir, violins and
         trumpets, F G Am D. From bar 65 it is in major, she could be on that bus. In bar 72 the D turns
         into D minor. The last howl is held over F, G and A.
  81-96  A major, trumpets. The same in minor: nobody got out. Down to an E7, and he runs again.
good_boy_won: the collar breaks (F, G, A major), the orchestra goes home, a piano plays the waltz with
  its holes, and a cello fills them. The two halves are together for the first time.
grown: the flock's song with its own notes, but warm: F and B flat instead of D minor. It stops one note early.
"""
import sys

from boss_band import *
from boss_heron import boss_curve, figure, figure_chord

WALTZ = "E5:2 C5:1 | B4:1 C5:1 D5:1 | C5:2 A4:1 | _:3 | D5:2 F5:1 | E5:1 D5:1 C5:1 | B4:2 E4:1 | _:3 | E5:2 C5:1 | B4:1 C5:1 D5:1 | C5:2 E5:1 | _:3 | D5:1 C5:1 B4:1 | A4:1 G#4:1 B4:1 | _:6"
HOWL = "_:9 | E4:.4 A4:2.6 | _:9 | B4:.4 G#4:2.6 | _:9 | A4:.4 C5:2.6 | _:6 | E5:.8 A4:5.2"


def howls(p, at, dyn, shift=0, which=(0, 1, 2, 3), unit=1.0, last=5.0):
    """A dog's voice: it slides up into the note, swells, and falls off."""
    for i, (bar, a, b, long) in enumerate(((4, "E4", "A4", 3.0), (8, "B4", "G#4", 3.0), (12, "A4", "C5", 3.0), (15, "E5", "A4", last))):
        if i in which:
            t = at + (bar - 1) * 3 * unit
            p.note(t, pitch(a) + shift, .45 * unit, (dyn - .08, dyn), "first", 0)
            p.note(t + .4 * unit, pitch(b) + shift, (long - .4) * unit, (dyn, dyn + .08, dyn, dyn - .25), "sing", 0)


def limp(s, at, chords, dyn, low, up, drum=None, piano=None):
    """Heavy left foot, weak and late right foot. The weak bar leaves its second step out."""
    t = 0.0
    prog = progression(chords)
    voices = lead(chords, [("E3", "D4"), ("A3", "G4"), ("E4", "C5")])
    total = sum(b for _, b in prog)
    for i, (c, b) in enumerate(prog):
        d = float(np.interp(t / total, np.linspace(0, 1, 100), boss_curve(dyn)))
        bass = chord(c)[1]
        k = 33 + (bass - 33) % 12
        weak = i % 2 == 1
        for p in low:
            p.note(at + t + (.07 if weak else 0), k - (12 if k > 40 else 0) if p.b["high"] < 60 else k + 12 if p.b["low"] >= 36 else k, 1.4 if weak else 1.8, d - (.12 if weak else 0) + .05, "strong")
        if drum:
            drum.note(at + t + (.07 if weak else 0), BASSDRUM, 1.5, d + (.0 if weak else .14))
        if piano:
            piano.hold(at + t + (.07 if weak else 0), [k - 12, k], 2.2, d - (.1 if weak else -.05))
        for x, e in (((2.10, -.10),) if weak else ((1.0, -.04), (2.06, -.12))):
            for p in up:
                for v in voices:
                    if v[i][0] < p.b["low"]:
                        continue
                    p.note(at + t + x, v[i][0], .6, d + e, "short" if p.kind == "bow" else "hold")
        t += b
    return voices


def ripple(p, at, chords, near, dyn, shape=(0, 2, 4, 7, 4, 2), every=.5, accent=6):
    """Notes that never stop, up and down through the chords."""
    t, j = 0.0, 0
    prog = progression(chords)
    total = sum(b for _, b in prog)
    c = boss_curve(dyn)
    for name, beats in prog:
        for i in range(int(round(beats / every))):
            d = float(np.interp((t + i * every) / total, np.linspace(0, 1, 100), c)) + (.09 if j % accent == 0 else 0)
            p.note(at + t + i * every, figure(name, near, [shape[j % len(shape)]])[0], every, d, "short")
            j += 1
        t += beats


# --------------------------------------------------------------------------- good_boy_start

def good_boy_start():
    s = Piece("good_boy_start", 96.774, 3, 3)
    s.harmony(0, "Am:3 F/A:3 E7:3 Am:3")
    kit, ti, pno = s.part("kit"), s.part("timpani", role="bass"), s.part("piano")
    cb, vc, tu, tb, hn = s.part("basses", role="bass"), s.part("celli"), s.part("tuba", role="bass"), s.part("trombones"), s.part("horns", role="melody")
    s.boom(0, -11, seconds=2.4); s.tamtam(0, -20)
    kit.note(0, BASSDRUM, 2, .95); pno.hold(0, "A0 A1", 4, .9); ti.note(0, "A2", 2, .85)
    cb.hold(0, "A1", 6, (.85, .5, .6, .85), "strong"); s.part("basses_trem").hold(0, "A1", 6, (.5, .4, .75))
    # He lifts his head.
    hn.note(0.3, "E4", .5, (.6, .75), "first").note(.75, "A4", 2.2, (.78, .95, .85, .5), "sing")
    s.part("women").note(.75, "A4", 2.3, (.3, .7, .35))
    # Then he gets up.
    kit.note(3, BASSDRUM, 2, .9); s.boom(3, -14); pno.hold(3, "A0 A1 F2", 3, .85); ti.note(3, "A2", 2, .85)
    tb.hold(3, "A2 F3 C4", 2.8, (.92, .7, .8), "strong"); tu.hold(3, "A1", 2.8, (.92, .7, .8), "strong"); vc.hold(3, "A2 F3", 2.8, (.9, .65, .8), "strong")
    s.part("violas").hold(3, "A3 C4 F4", 2.8, (.85, .6, .8), "strong")
    hn.note(3.3, "A4", .45, (.7, .8), "first").note(3.75, "C5", 2.2, (.85, .98, .8), "sing")
    # Chain, weight, first step.
    tb.hold(6, "B2 G#3 D4", 2.7, (.8, .7, .95), "strong"); tu.hold(6, "E2", 2.8, (.85, .75, .95), "strong"); cb.hold(6, "E1 E2", 2.8, (.85, .7, .95), "strong")
    vc.hold(6, "E2 B2", 2.8, (.8, .7, .95), "strong"); s.part("violas").hold(6, "G#3 D4", 2.8, (.7, .92)); hn.hold(6, "E4 G#4", 2.8, (.6, .9))
    for n, k in (("violins2", "B4 E5"), ("violins_trem", "E5 G#5")):
        s.part(n).hold(6, k, 2.8, (.45, .85))
    ti.roll(6, "E2", 3, (.4, .92)); kit.note(6, BASSDRUM, 1, .75).note(8.1, BASSDRUM, 1, .6); s.swish(6, 3, -22)
    s.boom(9, -12); kit.note(9, BASSDRUM, 2, .92); pno.hold(9, "A0 A1", 3, .85); ti.note(9, "A2", 2, .85); tu.hold(9, "A1", 1.4, (.9, .4), "strong")
    cb.hold(9, "A1", 1.5, (.9, .4), "strong"); tb.hold(9, "A2 E3 C4", 1.2, (.85, .4), "strong"); s.crash(9, -24)
    return s


# --------------------------------------------------------------------------- good_boy_1

PLAIN = "Am:3 E7/G#:3 Am:3 Am/G:3 Dm/F:3 Am/E:3 E:3 E7/D:3 Am/C:3 E7/B:3 Am:3 F:3 Dm7:2 Dm6:1 E7sus4:1 E7:2 Am:6"
DEEP = "Am:3 E7/G#:3 Am/G:3 D/F#:3 Dm/F:3 Am/E:3 E:3 E7/D:3 Am/C:3 E7/B:3 Fmaj7/A:3 F:3 Dm7:2 Dm6:1 E7sus4:1 E7:2 Fmaj7:3 E7sus4:3"
SECOND = "E5:2 C5:1" + WALTZ.split("| E5:2 C5:1")[1]  # Its other half.


def steps(chords):
    """One chord for every bar, for those who only play the steps."""
    return chords.replace("Dm7:2 Dm6:1", "Dm:3").replace("E7sus4:1 E7:2", "E7:3").replace("Am:6", "Am:3 Am:3").replace("E7sus4:2 E7:4", "E7:6")


def good_boy_1():
    s = Piece("good_boy_1", 96.774, 3, 48)
    B = s.bar
    for name, a, b in (("limp", 1, 8), ("answer", 9, 16), ("listens", 17, 20), ("hurts", 21, 28), ("edge", 29, 32), ("all", 33, 40), ("all 2", 41, 48)):
        s.section(name, a, b)
    s.fader = [(1, 3.5), (9, 2.5), (16, 3), (17, 7), (20.5, 6), (24, 2), (29, 0), (46.5, 0), (48.5, 2.5), (49, 3.5)]
    vl, v2, va, vc, cb = (s.part(n) for n in ("violins", "violins2", "violas", "celli", "basses"))
    cb.role = "bass"
    pizz, hp = s.part("basses_pizz", role="bass"), s.part("harp")
    hn, solo, tp, tb, tu = s.part("horns", role="counter"), s.part("horn", role="counter", level=2), s.part("trumpets"), s.part("trombones"), s.part("tuba", role="bass")
    cl, fg, fl, ob = s.part("clarinet"), s.part("bassoons"), s.part("flutes"), s.part("oboe")
    women, men = s.part("women"), s.part("men")
    ti, kit, pno = s.part("timpani", role="bass"), s.part("kit"), s.part("piano")
    trem = s.part("violins_trem", role="colour")

    # 1-16
    s.harmony(B(1), PLAIN)
    vc.role = "melody"
    vc.sing(B(1), WALTZ, (.68, .76, .7, .84, .72), -12)
    va.sing(B(1), WALTZ, (.55, .62, .58, .74, .6), -12); fg.sing(B(1), WALTZ, (.5, .6), -12)
    solo.role = "counter"
    howls(solo, B(1), .72)
    limp(s, B(1), steps(PLAIN), (.5, .6), [cb, pizz], [hp, s.part("violins_pizz", level=-2), s.part("violas_pizz")], kit, pno)
    lam = "A2:3 G#2:3 A2:3 G2:3 F2:3 E2:3 E2:3 D2:3 C2:3 B1:3 A1:3 F2:3 D2:3 E2:3 A1:6"
    tu.sing(B(9), " ".join(lam.split()[8:]), (.35, .5), way="hold")
    trem.lines(B(1), lead(PLAIN, [("A4", "E5"), ("E5", "C6")], against=[as_line(WALTZ, -12)]), (.25, .36, .3, .45, .3))
    answer = "_:1 E5:2 | E5:1 D5:1 B4:1 | C5:3 | C5:1 A4:2 | F5:3 | E5:1 D5:1 B4:1 | C5:3 | E5:3"
    vl.role = "counter"
    vl.sing(B(9), answer, (.5, .66, .72, .55)); ob.sing(B(9), answer, (.45, .6, .62, .45))
    v2.lines(B(9), lead(" ".join(PLAIN.split()[8:]), [("G#3", "E4"), ("C4", "A4")], against=[as_line(SECOND, -12)]), (.4, .55, .45))
    ti.note(B(1), "A2", 2, .5).note(B(5), "F2", 2, .5).note(B(9), "C2", 2, .5).note(B(13), "D2", 2, .55).note(B(14), "E2", 2, .55)
    s.swish(B(13), 3, -30)

    # 17-20 he listens
    hush = "Fm:3 C7/E:3 Fm:3 G7/D:3"
    s.harmony(B(17), hush)
    cl.role = "melody"
    cl.sing(B(17), "C5:2 Ab4:1 | G4:1 Ab4:1 Bb4:1 | Ab4:2 F4:1", (.6, .72, .55))
    s.part("violin", role="melody").sing(B(17), "C5:2 Ab4:1 | G4:1 Ab4:1 Bb4:1 | Ab4:2 F4:1", (.45, .6, .45), 12)
    s.part("cello", role="counter", level=3).note(B(20), "D3", .45, (.5, .6), "first").note(B(20) + .4, "G3", 2.5, (.62, .78, .5), "sing")
    s.part("celli_trem").lines(B(17), lead(hush, [("E3", "C4")]), (.35, .45)); s.part("violas_trem").lines(B(17), lead(hush, [("C4", "Ab4")]), (.3, .42))
    cb.sing(B(17), "F1:3 E1:3 F1:3 D1:3", (.45, .55), way="hold")
    for i in range(4):
        kit.note(B(17 + i), BASSDRUM, 1, .5).note(B(17 + i) + .55, BASSDRUM, 1, .4)

    # 21-32 it hurts
    vc.role = "inner"
    pain = "Cm:3 G7/B:3 Cm:3 Bb7/Ab:3 Ebm:3 Bb7/D:3 Ebm:3 Ebm/Db:3 B:3 B7/A:3 E7sus4:3 E7b9:3"
    s.harmony(B(21), pain)
    vl.role = "melody"
    cry = "G5:2 Eb5:1 | D5:1 Eb5:1 F5:1 | Eb5:2 C5:1 | _:3 | Bb5:2 Gb5:1 | F5:1 Gb5:1 Ab5:1 | Gb5:2 Eb5:1 | _:3 | F#5:1 B5:2 | A5:1 B5:1 D#6:1 | D6:2 B5:1 | G#5:1 B5:1 D6:1"
    vl.sing(B(21), cry, (.62, .74, .86, .97)); v2.sing(B(21), cry, (.6, .7, .82, .92), -12); ob.sing(B(21), cry.split("| Bb5")[0], .66)
    fl.sing(B(25), "Bb5" + cry.split("| Bb5")[1], (.7, .9), 0)
    low = "C2:3 B1:3 C2:3 Ab1:3 Eb2:3 D2:3 Eb2:3 Db2:3 B1:3 A1:3 E2:3 E2:3"
    cb.sing(B(21), low, (.6, .95), way="strong"); tu.sing(B(24), " ".join(low.split()[3:]), (.55, .92), way="strong")
    top = "F#5" + cry.split("| F#5")[1]
    tp.role = "melody"
    tp.sing(B(29), top, (.8, .95), -12); s.part("piccolo", level=2).sing(B(29), top, (.7, .9), 12)
    # Two against three, all the way up.
    v3 = lead(pain, [("C3", "B3"), ("G3", "F4")], against=[as_line(cry), as_line(low)])
    for v in v3:
        t = 0.0
        for k, b in v:
            for x in np.arange(-(t % 2) % 2, b, 2.0):
                d = .56 + .36 * (t + x) / 36
                vc.note(B(21) + t + x, k, 1.1, d, "short"); va.note(B(21) + t + x, k + 12 if k < 55 else k, 1.1, d - .05, "short")
                vc.note(B(21) + t + x + 1, k, .6, d - .16, "short"); va.note(B(21) + t + x + 1, k + 12 if k < 55 else k, .6, d - .18, "short")
            t += b
    for i in range(18):
        d = .5 + .4 * i / 18
        s.part("taiko").note(B(21) + i * 2, "E2", 1, d).note(B(21) + i * 2 + 1.5, "E2", .5, d - .2)
        if i % 3 == 0:
            kit.note(B(21) + i * 2, BASSDRUM, 2, d + .08)
    # The howl becomes a roar.
    for bar, a, b, d in ((24, "F4", "Bb4", .82), (28, "Bb4", "Eb5", .95)):
        for p, o in ((hn, 0), (tb, -12)) + (((tp, 0),) if bar == 28 else ()):
            p.note(B(bar), pitch(a) + o, .45, (d - .1, d), "first").note(B(bar) + .4, pitch(b) + o, 2.5, (d, d + .05, d - .2), "sing")
    tb.lines(B(29), lead("B:3 B7/A:3 E7sus4:3 E7b9:3", [("B2", "A3"), ("F#3", "F4")]), (.75, .95), "strong")
    hn.role = "inner"
    hn.lines(B(29), lead("B:3 B7/A:3 E7sus4:3 E7b9:3", [("B3", "F4"), ("F#4", "D5")]), (.72, .95), "strong")
    men.lines(B(29), lead("B:3 B7/A:3 E7sus4:3 E7b9:3", [("B2", "A3"), ("F#3", "E4")]), (.5, .95)); women.lines(B(29), lead("B:3 B7/A:3 E7sus4:3 E7b9:3", [("B3", "B4"), ("F#4", "D5")]), (.5, .97))
    ti.roll(B(31), "E2", 6, (.35, .98)); kit.roll(B(31), SNARE, 6, (.15, .72)); s.swish(B(30), 9, -18, ring=1.2)

    # 33-48 everybody
    s.harmony(B(33), DEEP)
    vl.sing(B(33), WALTZ, (1.0, 1.0, .98, 1.02, .88), 12); v2.sing(B(33), WALTZ, (.93, .95, .93, 1.0, .8)); fl.sing(B(33), WALTZ, .92, 12); s.part("piccolo", level=2).sing(B(33), WALTZ, .8, 12)
    ob.sing(B(33), WALTZ, .9); s.part("clarinets", role="melody").sing(B(33), WALTZ, .85)
    tp.role = "melody"
    tp.sing(B(41), SECOND, (.86, .95, .85))
    hn.role = "counter"
    howls(hn, B(33), .96); howls(tb, B(33), .9, -12)
    howls(women, B(33), .92); howls(men, B(33), .88, -12)
    deep = "A1:3 G#1:3 G1:3 F#1:3 F1:3 E1:3 E1:3 D1:3 C2:3 B1:3 A1:3 F1:3 D2:3 E2:3 F1:3 E1:3"
    cb.sing(B(33), deep, (.93, .95, .97, .75), way="strong"); cb.sing(B(33), deep, .85, 12, way="strong"); tu.sing(B(33), deep, (.85, .88, .92, .6), 12, way="strong"); fg.sing(B(33), deep, .8, 12)
    # Cellos and violas sing against it.
    under = "C4:1 D4:1 E4:1 | E4:2 B3:1 | E4:1 D4:1 C4:1 | D4:3 | A3:1 D4:1 F4:1 | C4:2 E4:1 | G#3:1 B3:1 E4:1 | E4:1 D4:1 B3:1 | A3:1 C4:1 E4:1 | G#4:2 E4:1 | A4:1 G4:1 E4:1 | F4:3 | F4:2 D4:1 | E4:1 D4:2 | C4:2 A3:1 | B3:3"
    vc.role = "inner"
    vc.sing(B(33), under, (.86, .9, .95, .6)); va.sing(B(33), under, (.8, .85, .9, .55)); fg.sing(B(33), under, .6)
    ripple(va, B(33), DEEP, 64, (.62, .66, .7, .4), (0, 2, 4, 7, 4, 2))
    choir = lead(DEEP, [("A2", "B3"), ("E3", "E4"), ("C4", "A4"), ("G4", "E5")], against=[as_line(WALTZ), as_line(deep, 12)])
    men.lines(B(33), choir[:2], (.85, .9, .9, .95, .5)); women.lines(B(33), choir[2:], (.88, .92, .92, 1.0, .5))
    tb.lines(B(33), lead(DEEP, [("E3", "D4")], against=[as_line(WALTZ), as_line(deep, 12)]), (.75, .8, .85, .45), "strong")
    org = s.part("organ", level=-3)  # From here on the hall itself sings.
    org.lines(B(41), [v[8:] for v in lead(DEEP, [("E3", "E4"), ("C4", "A4")], against=[as_line(WALTZ), as_line(deep, 12)])], (.6, .8, .4)); org.sing(B(41), " ".join(deep.split()[8:]), (.7, .85, .4), 12, way="hold")
    limp(s, B(33), steps(DEEP), (.78, .8, .82, .5), [], [hp, s.part("violas_pizz")], kit, pno)
    for i, k in enumerate("A2 G#2 G2 F#2 F2 E2 E2 D2 C2 B2 A2 F2 D2 E2 F2 E2".split()):
        d = .84 if i < 14 else .6
        ti.note(B(33 + i), k, 2, d).note(B(33 + i) + 2, k, 1, d - .2)
    s.crash(B(33), -16); s.boom(B(33), -13); s.crash(B(37), -23); s.boom(B(36), -18); s.crash(B(41), -18, key=CRASH2); s.boom(B(41), -14); s.crash(B(45), -20)
    s.swish(B(40), 3, -21); s.swish(B(43), 6, -23)
    hotter(s, hush, pain, cry)
    return s


def hotter(s, hush, pain, cry):
    """The second file of good_boy_1: more weight on his feet, a bell somewhere in the empty city, and voices."""
    B = s.bar
    tk, sn = s.part("taiko", "taiko +", stem="more", level=1), s.part("kit", "snare +", stem="more", level=-2, pan=-0.2)
    men, women = s.part("men", "men +", stem="more", level=1), s.part("women", "women +", stem="more", level=1)
    va, bell = s.part("violas", "violas +", stem="more", level=1), s.part("bells", "bells +", stem="more", level=1)

    def feet(first, last, a, b, busy=True):
        for bar in range(first, last + 1):
            d = a + (b - a) * (bar - first) / max(1, last - first)
            weak = (bar - first) % 2
            tk.note(B(bar) + (.07 if weak else 0), "E2", 1.5, d + (-.04 if weak else .08)).note(B(bar) + 2, "E2", 1, d - .1)
            if busy:
                for x in (1, 1.5, 2.5) + ((1.25, 2.25, 2.75) if bar % 4 == 0 else ()):
                    tk.note(B(bar) + x, "C3", .5, d - .24)
                for x in (1, 1.5, 2, 2.5) + ((2.25, 2.75) if weak else ()):
                    sn.note(B(bar) + x, SNARE, .3, d - .36 + (.06 if x == 2 else 0))
    feet(1, 8, .6, .66); feet(9, 16, .68, .74); feet(17, 20, .45, .5, False); feet(33, 46, .88, .92); feet(47, 48, .75, .62, False)
    for i in range(24):  # Two against three.
        d = .55 + .35 * i / 24
        tk.note(B(21) + i * 1.5, "C3" if i % 2 else "E2", .8, d)
        if i > 11:
            sn.note(B(21) + i * 1.5, SNARE, .4, d - .3).note(B(21) + i * 1.5 + .75, SNARE, .4, d - .4)
    ripple(va, B(1), PLAIN, 60, (.42, .55, .5), (0, 2, 4, 2, 4, 2)); ripple(va, B(21), pain, 62, (.55, .85), (0, 2, 4, 7, 4, 2))
    a = lead(PLAIN, [("A2", "B3"), ("E3", "E4"), ("E4", "C5")], against=[as_line(WALTZ, -12)])
    men.lines(B(1), a[:2], (.45, .55, .5, .7, .55)); women.lines(B(9), [v[8:] for v in a[2:]], (.45, .65, .5))
    women.lines(B(17), lead(hush, [("C4", "Ab4"), ("F4", "C5")]), (.42, .5))
    b = lead(pain, [("B2", "Bb3"), ("G3", "F4"), ("D4", "D5"), ("G4", "Ab5")], against=[as_line(cry)])
    men.lines(B(21), b[:2], (.5, .92)); women.lines(B(21), b[2:], (.5, .97))
    women.sing(B(33), WALTZ, (.95, 1.0, .8)); men.sing(B(33), WALTZ, (.85, .92, .7), -12)
    for bar, k in ((1, "E4"), (5, "A3"), (9, "E4"), (13, "D4"), (17, "C4"), (33, "E4"), (37, "A3"), (41, "E4"), (45, "D4"), (47, "A3")):
        bell.note(B(bar), k, 5, .62 if bar < 33 else .8)


# --------------------------------------------------------------------------- good_boy_turn

def good_boy_turn():
    s = Piece("good_boy_turn", 96.774, 3, 3)
    s.harmony(0, "Am:1 A:2 E7sus4:3 E7:3 A:3")
    kit, ti = s.part("kit"), s.part("timpani", role="bass")
    # Everything stops.
    s.boom(0, -12); s.crash(0, -20); s.tamtam(0, -23)
    kit.note(0, BASSDRUM, 2, .95); ti.note(0, "A2", 2, .92)
    for n, k in (("basses", "A1"), ("celli", "A2 E3"), ("trombones", "A2 C4"), ("violas", "E4 C5"), ("horns", "E4 A4"), ("violins2", "C5 E5")):
        s.part(n).hold(0, k, .55, .92, "short")
    # Two lights at the end of the road, two notes from a radio.
    s.part("music_box", role="melody", level=6).sing(1, "E5:1 C#5:1", (.8, .75), way="hold"); s.part("accordion", role="melody", level=1).sing(1, "E5:1 C#5:1.2", (.55, .6))
    s.part("violins_trem").hold(1, "C#6 E6", 2, (.3, .5)).hold(3, "D6 E6", 6, (.4, .85)); s.part("violins").hold(1.2, "A5", 1.8, (.3, .55))
    # Could it be?
    hn = s.part("horns", role="counter")
    hn.note(3, "E4", .45, (.6, .7), "first").note(3.4, "A4", 2.6, (.72, .95), "sing")
    s.part("trumpets").note(4.4, "A4", .4, .65, "first").note(4.8, "D5", 1.2, (.7, .9), "sing")
    s.part("women").sing(3, "A4+D5:3 G#4+E5:3", (.35, .97), way="hold"); s.part("men").sing(3, "E3+B3:3 E3+D4:3", (.35, .92), way="hold")
    s.part("basses", role="bass").hold(3, "E1 E2", 6, (.4, .95)); s.part("celli_trem").hold(3, "E2 B2", 6, (.35, .9))
    s.part("violas").hold(3, "A3 D4", 3, (.4, .75)).hold(6, "G#3 D4 E4", 3, (.7, .92))
    hn.sing(6, "G#4+B4:3", (.8, 1.0)); s.part("trombones").hold(6, "E3 B3", 3, (.6, .97)); s.part("tuba", role="bass").hold(6, "E2", 3, (.6, .95)); s.part("trumpets").sing(6, "B4:1 D5:1 E5:1", (.8, .97), way="strong")
    up1 = scale("E4", "E7", "E F# G# A B C# D")
    s.part("violins").run(6, up1[-21:-3], 3, (.6, 1.0)); s.part("violins2").run(6, up1[-28:-7][:18], 3, (.6, 1.0)); s.part("flutes").run(7.5, up1[-12:-3], 1.5, (.6, .95))
    s.part("harp").run(6, up1[-21:-1], 2.8, (.5, .85), "hold")
    ti.roll(3, "E2", 6, (.3, 1.0)); kit.roll(6, SNARE, 3, (.25, .85)); s.swish(4, 5, -16)
    return s


# --------------------------------------------------------------------------- good_boy_2

def good_boy_2():
    s = Piece("good_boy_2", 193.548, 3, 96)
    B = s.bar
    for name, a, b in (("runs", 1, 8), ("gallop", 9, 24), ("climbs", 25, 40), ("stands", 41, 48), ("sings", 49, 64), ("major", 65, 80), ("trumpets", 81, 88), ("nobody", 89, 96)):
        s.section(name, a, b)
    s.fader = [(1, -0.5), (8, 0), (24, 0.5), (39, -1), (40.9, -1), (41, 4), (47.5, 4), (49, 0), (64, 0), (66, 1), (88, 0.5), (96, -0.5), (97, -0.5)]
    vl, v2, va, vc, cb = (s.part(n) for n in ("violins", "violins2", "violas", "celli", "basses"))
    vl.role, cb.role = "melody", "bass"
    hn, tp, tb, tu = s.part("horns", role="counter"), s.part("trumpets"), s.part("trombones"), s.part("tuba", role="bass")
    fl, pc, ob, fg = s.part("flutes"), s.part("piccolo"), s.part("oboe"), s.part("bassoons")
    women, men = s.part("women"), s.part("men")
    ti, kit, tk = s.part("timpani", role="bass"), s.part("kit"), s.part("taiko")
    hp, gl = s.part("harp"), s.part("glockenspiel")

    def paws(at, chords, d, heavy=True):
        """One big step in every bar, two small ones after it."""
        t = 0.0
        prog = progression(chords)
        total = sum(b for _, b in prog)
        c = boss_curve(d)
        bar = 0
        for name, b in prog:
            k = 33 + (chord(name)[1] - 33) % 12
            for i in range(int(b // 3)):
                x = float(np.interp(t / total, np.linspace(0, 1, 100), c))
                cb.note(at + t, k - 12 if k > 40 else k, 1.6, x + .1, "short"); vc.note(at + t, k + 12 if k < 40 else k, 1.4, x + .08, "short")
                vc.note(at + t + 1.5, k + 12 if k < 40 else k, .5, x - .1, "short"); vc.note(at + t + 2, k + 12 if k < 40 else k, .8, x - .04, "short"); cb.note(at + t + 2, k - 12 if k > 40 else k, .8, x - .06, "short")
                if heavy:
                    tk.note(at + t, "E2", 1, x + .04).note(at + t + 1.5, "B2", .5, x - .22).note(at + t + 2, "E2", .5, x - .12).note(at + t + 2.5, "B2", .5, x - .24)
                    if bar % 2 == 0:
                        kit.note(at + t, BASSDRUM, 2, x + .1)
                    if bar % 4 == 3:
                        kit.note(at + t + 1, SNARE, .4, x - .3).note(at + t + 1.5, SNARE, .4, x - .25).note(at + t + 2, SNARE, .4, x - .2).note(at + t + 2.5, SNARE, .4, x - .15)
                t += 3
                bar += 1

    def pah(ps, at, chords, ranges, d):
        """The rest of the band: two and three."""
        t = 0.0
        vs = lead(chords, ranges)
        for i, (c, b) in enumerate(progression(chords)):
            for j in range(int(b // 3)):
                for p in ps:
                    for v in vs:
                        p.note(at + t + 1, v[i][0], .6, d, "short").note(at + t + 2, v[i][0], .6, d - .06, "short")
                t += 3

    # 1-8 he runs
    runs = "A:6 D/A:3 A:3 F/A:6 E7/G#:3 E7:3"
    s.harmony(B(1), runs)
    ripple(vl, B(1), runs, 81, (.72, .8, .74, .86), (0, 2, 4, 7, 4, 2)); ripple(v2, B(1), runs, 69, (.68, .76, .7, .82), (4, 2, 0, 2, 4, 2)); ripple(va, B(1), runs, 57, (.64, .74), (0, 2, 4, 2, 4, 2))
    paws(B(1), runs, (.74, .82)); pah([s.part("violas_pizz"), hp], B(1), runs, [("A3", "G#4"), ("E4", "D5")], .6)
    hn.sing(B(1), "E4:1 A4:2 | C#5:3 | F#4:1 A4:2 | E4:3 | F4:1 A4:2 | C5:3 | B4:1 G#4:2 | E4:3", (.88, .95, .9), way="strong")
    tb.sing(B(1), "E3+C#4:6 F#3+D4:3 E3+C#4:3 F3+C4:6 E3+D4:3 E3+B3:3", (.6, .7), way="hold")
    s.crash(B(1), -15); s.boom(B(1), -13); s.crash(B(5), -21)
    for i, k in enumerate("A2 A2 A2 A2 F2 F2 E2 E2".split()):
        ti.note(B(1 + i), k, 1, .82).note(B(1 + i) + 2, k, .6, .6)

    # 9-24 the waltz at a gallop
    s.harmony(B(9), "A:3 E/G#:3 A:3 A/E:3 D/F#:3 A/E:3 E:3 E7/D:3 Am/C:3 E/B:3 Am:3 F:3 Dm6:3 E7sus4:1 E7:2 A:3 A/E:3")
    fast = "A:3 E/G#:3 A:3 A/E:3 D/F#:3 A/E:3 E:3 E7/D:3 Am/C:3 E/B:3 Am:3 F:3 Dm6:3 E7:3 A:3 A/E:3"
    bright = WALTZ.replace("C5", "C#5").replace("F5", "F#5").split("| E5:2 C#5:1 | B4:1 C#5:1 D5:1 | C#5:2 E5:1")[0] + "| E5:2 C5:1 | B4:1 C5:1 D5:1 | C5:2 E5:1 | _:3 | D5:1 C5:1 B4:1 | A4:1 G#4:1 B4:1 | C#5:1 E5:1 A5:1 | A5:1 E5:1 C#5:1"
    vl.sing(B(9), bright, (.9, .95, .9, .97), 12); fl.sing(B(9), bright, .9, 12); v2.sing(B(9), bright, (.85, .9)); ob.sing(B(9), bright, .8)
    gl.sing(B(9), bright.split("| E5:2 C5:1")[0], .6, 24, way="hold")
    howls(hn, B(9), .93, which=(0, 1, 2)); howls(tb, B(9), .82, -12, which=(0, 1, 2)); hn.sing(B(23), "E4:1 A4:2 | C#5:3", (.92, .8), way="strong")
    ripple(va, B(9), fast, 62, (.7, .76), (0, 2, 4, 7, 4, 2)); paws(B(9), fast, (.76, .82)); pah([s.part("violas_pizz"), hp], B(9), fast, [("A3", "G#4"), ("E4", "D5")], .62)
    tb.lines(B(9), lead(fast, [("E3", "D4")], against=[as_line(bright)]), (.45, .55), "hold")
    for i, k in enumerate("A2 G#2 A2 E2 F#2 E2 E2 D2 C2 B2 A2 F2 D2 E2 A2 E2".split()):
        ti.note(B(9 + i), k, 1, .8)
    s.crash(B(9), -17); s.crash(B(17), -21, key=CRASH2); s.swish(B(15), 6, -23)

    # 25-40 up, and up
    climb = "F#m:3 C#7/F:3 F#m:3 F#m/E:3 Bm/D:3 F#7/C#:3 Bm:3 Bm/A:3 C/G:3 G7:3 C:3 C7/Bb:3 F/A:3 Dm7:3 E7sus4:3 E7:3"
    s.harmony(B(25), climb)
    tune = "C#5:2 A4:1 | G#4:1 A4:1 B4:1 | A4:2 F#4:1 | _:3 | F#5:2 D5:1 | C#5:1 D5:1 E5:1 | D5:2 B4:1 | _:3 | G5:2 E5:1 | D5:1 E5:1 F5:1 | E5:2 C5:1 | _:3 | A5:2 F5:1 | F5:1 E5:1 D5:1 | A5:1 B5:1 D6:1 | B5:1 G#5:1 E5:1"
    vl.sing(B(25), tune, (.86, .9, .97, 1.0)); v2.sing(B(25), tune, (.85, .9, .95)); fl.sing(B(25), tune, .92, 12); tp.sing(B(33), "G4" + tune.split("| G5")[1].replace("5:", "4:").replace("D6:", "D5:").replace("_:", "_:"), (.8, .92))
    for bar, a, b, d in ((28, "C#4", "F#4", .9), (32, "F#4", "B4", .93), (36, "G4", "C5", .97)):
        for p, o in ((hn, 0), (tb, -12), (women, 0 if bar > 28 else 12)):
            p.note(B(bar), pitch(a) + o, .8, (d - .08, d), "first").note(B(bar) + .8, pitch(b) + o, 2.1, (d, d + .03, d - .2), "sing")
    ripple(va, B(25), climb, 64, (.74, .84), (0, 2, 4, 7, 4, 2)); paws(B(25), climb, (.76, .9)); pah([s.part("violas_pizz"), hp], B(25), climb, [("A3", "G#4"), ("E4", "D5")], .64)
    tu.sing(B(25), "F#2:3 F2:3 F#2:3 E2:3 D2:3 C#2:3 B1:3 A1:3 G2:3 G2:3 C2:3 Bb1:3 A1:3 D2:3 E2:3 E2:3", (.6, .9))
    tb.lines(B(37), lead("F/A:3 Dm7:3 E7sus4:3 E7:3", [("A2", "A3"), ("F3", "E4")]), (.75, .95), "strong"); hn.lines(B(37), lead("F/A:3 Dm7:3 E7sus4:3 E7:3", [("C4", "G4"), ("A4", "D5")]), (.75, .97), "strong")
    s.crash(B(25), -19, key=CRASH2); s.crash(B(33), -16); s.boom(B(33), -14); s.swish(B(31), 6, -22); kit.roll(B(39), SNARE, 6, (.3, .8)); ti.roll(B(39), "E2", 6, (.5, .95))
    s.crash(B(41), -20, 4.4); s.boom(B(41), -15)

    # 41-48 he stands still
    still = "Am:6 E7/G#:6 C/G:3 Am/G:3 F#m7b5:6"
    s.harmony(B(41), still)
    slow = "E5:4 C5:2 | B4:2 C5:2 D5:2 | C5:4 A4:2"
    pno = s.part("piano", role="melody", level=3)
    pno.sing(B(41), slow, (.72, .8, .7), way="hold"); pno.sing(B(41), slow, .55, 12, way="hold")
    s.part("violin", role="melody").sing(B(41), slow, (.45, .62, .5))
    far = s.part("horn", role="counter", level=2)
    far.note(B(47), "E4", .8, (.6, .7), "first").note(B(47) + .8, "A4", 5, (.72, .85, .6), "sing")
    s.part("violins_trem").lines(B(41), lead(still, [("E5", "C6")], against=[as_line(slow)]), (.35, .3, .55)); va.lines(B(41), lead(still, [("C4", "A4")], against=[as_line(slow)]), (.4, .35, .6)); vc.lines(B(41), lead(still, [("E3", "C4")]), (.4, .38, .62))
    cb.sing(B(41), "A1:6 G#1:6 G1:6 F#1:6", (.5, .45, .7), way="hold")
    women.lines(B(41), lead(still, [("A4", "E5")], against=[as_line(slow)]), (.25, .3, .6))
    for i in range(8):
        kit.note(B(41 + i), BASSDRUM, 1, .55).note(B(41 + i) + .8, BASSDRUM, 1, .42)
    ti.roll(B(47), "E2", 6, (.2, .85)); s.swish(B(46), 9, -17, ring=1.2)
    v2.run(B(48), scale("E4", "C6", "F G A Bb C D E")[:12], 3, (.55, .95)); va.run(B(48), scale("E3", "C5", "F G A Bb C D E")[:12], 3, (.5, .9))

    # 49-80 the waltz at its own pace, over him
    sings = "Fmaj7:6 G:6 Am:3 Am/G:3 D/F#:6 G7:3 G7/F:3 C/E:3 Dm7:3 E/G#:3 E:3 E7:3 E7/D:3 "
    major = "A/C#:6 E:3 Dmaj7:3 F#m:3 F#m7/E:3 D:3 Dm:3 Bm7:3 E7:3 E7sus4:2 E7:4 F:6 Gadd9:6"
    s.harmony(B(49), sings + major)
    broad = "E5:4 C5:2 | B4:2 C5:2 D5:2 | C5:4 A4:2 | _:6 | D5:4 F5:2 | E5:2 D5:2 C5:2 | B4:4 E4:2 | _:6 | E5:4 C#5:2 | B4:2 C#5:2 D5:2 | C#5:4 E5:2 | _:6 | D5:2 C#5:2 B4:2 | A4:2 G#4:2 B4:2 | _:12"
    vl.sing(B(49), broad, (.93, .96, .95, 1.0, .97), 12); women.sing(B(49), broad, (.95, .97, 1.0, 1.0)); tp.sing(B(49), broad, (.8, .86, .95, .92)); fl.sing(B(49), broad, .92, 12)
    # The howl, at the radio's pace too. Now he sings with it.
    for bar, a, b, long, d in ((55, "E4", "A4", 5.2, .95), (63, "B4", "G#4", 5.2, .92), (71, "A4", "D5", 5.2, 1.0), (77, "E5", "A4", 11, .98)):
        for p, o in ((hn, 0), (tb, -12), (men, -12), (women, 0)):
            p.note(B(bar), pitch(a) + o, .85, (d - .06, d), "first").note(B(bar) + .8, pitch(b) + o, long, (d, d + .03, d - .02, d - .1), "sing")
    ripple(v2, B(49), sings + major, 69, (.76, .82, .86), (0, 2, 4, 7, 4, 2)); ripple(va, B(49), sings + major, 62, (.74, .8, .84), (4, 2, 0, 2, 4, 2))
    paws(B(49), steps(sings + major), (.8, .86, .9))
    bassline = "F2:6 G2:6 A2:3 G2:3 F#2:6 G2:3 F2:3 E2:3 D2:3 G#2:3 E2:3 E2:3 D2:3 C#2:6 E2:3 D2:3 F#2:3 E2:3 D2:6 B1:3 E2:3 E2:6 F2:6 G2:6"
    tu.sing(B(49), bassline, (.82, .9, .95)); fg.sing(B(49), bassline, .8)
    rest = lead(sings + major, [("A2", "B3"), ("E3", "E4"), ("B3", "A4")], against=[as_line(broad), as_line(bassline)])
    men.lines(B(49), rest[:2], (.85, .9, .95)); women.lines(B(49), rest[2:], (.8, .88, .92)); tb.lines(B(49), rest[1:2], (.7, .78, .85), "strong")
    hn.role = "inner"
    hn.lines(B(49), [rest[2]], (.6, .7, .75))
    org = s.part("organ", level=-3)
    org.lines(B(65), [[(k, b) for k, b in v[len(progression(sings)):]] for v in rest[1:]], (.6, .8, .85)); org.sing(B(65), bassline.split("D2:3 C#2:6")[0][:0] + "C#2:6" + bassline.split("C#2:6")[1], (.7, .85), way="hold")
    t = 0.0
    for c, b in progression(bassline):
        for j in range(int(b // 3)):
            ti.note(B(49) + t, c if pitch(c) >= 36 else pitch(c) + 12, 1.5, .84)
            t += 3
    for bar in (49, 57, 65, 73, 77):
        s.crash(B(bar), -15 if bar in (49, 65) else -19, key=CRASH if bar in (49, 65, 77) else CRASH2); s.boom(B(bar), -13)
    s.swish(B(55), 6, -23); s.swish(B(63), 6, -20); s.swish(B(71), 6, -21); s.swish(B(78), 9, -17)
    hp.run(B(64), scale("A3", "E6", "A B C# D E F# G#")[:18], 2.8, (.5, .8), "hold")
    s.part("bells", role="colour").hold(B(65), "A4", 6, .8).hold(B(69), "A4", 6, .75).hold(B(77), "F4 A4", 6, .8)

    # 81-96 trumpets, and nobody
    end = "A:3 E/G#:3 A:3 A/E:3 Am:3 E/G#:3 Am:3 Am/G:3 F:3 Dm:3 Dm6/F:3 F:3 E7sus4:3 E7:9"
    s.harmony(B(81), end)
    last = "E5:2 C#5:1 | B4:1 C#5:1 D5:1 | C#5:2 A4:1 | _:3 | E5:2 C5:1 | B4:1 C5:1 D5:1 | C5:2 A4:1 | _:3 | A5:2 F5:1 | D5:1 E5:1 F5:1 | B5:2 F5:1 | A5:1 C6:2 | A5:1 B5:2 | G#5:1 B5:2 | D6:3"
    vl.sing(B(81), last, (1.0, .9, .85, .95)); v2.sing(B(81), last, (.95, .85, .82, .92)); fl.sing(B(81), last.split("| A5:2")[0], .92, 12)
    tp.role = "melody"
    tp.sing(B(81), " |".join(last.split("|")[:4]), .97)
    hn.role = "counter"
    for bar, a, b, d in ((84, "E4", "A4", .97), (88, "A4", "C5", .85)):
        for p, o in ((hn, 0), (tb, -12), (women, 0)):
            p.note(B(bar), pitch(a) + o, .8, (d - .08, d), "first").note(B(bar) + .8, pitch(b) + o, 2.1, (d, d + .03, d - .2), "sing")
    ripple(va, B(81), end, 62, (.8, .72, .82), (0, 2, 4, 7, 4, 2)); paws(B(81), end, (.86, .74, .84))
    tu.sing(B(81), "A2:3 G#2:3 A2:3 E2:3 A2:3 G#2:3 A2:3 G2:3 F2:3 D2:3 F2:3 F2:3 E2:12", (.85, .7, .92))
    c4 = lead(end, [("A2", "B3"), ("E3", "E4"), ("C4", "A4")], against=[as_line(last)])
    men.lines(B(81), c4[:2], (.92, .75, .7, .95)); women.lines(B(81), c4[2:], (.92, .75, .72, .97)); tb.lines(B(89), [v[8:] for v in c4[:2]], (.7, .95), "strong"); hn.lines(B(89), [[(k + 0, b) for k, b in v[8:]] for v in c4[2:]], (.7, .95), "strong")
    ripple(vl, B(96), "E7:3", 76, (.85, 1.0), (0, 1, 2, 3, 4, 5)); ripple(v2, B(96), "E7:3", 64, (.85, 1.0), (0, 1, 2, 3, 4, 5))
    s.crash(B(81), -14); s.boom(B(81), -12); s.crash(B(89), -21, key=CRASH2); s.swish(B(93), 12, -17); kit.roll(B(94), SNARE, 9, (.2, .85)); ti.roll(B(93), "E2", 12, (.4, .98))
    return s


# --------------------------------------------------------------------------- good_boy_won

def good_boy_won():
    s = Piece("good_boy_won", 90, 3, 13, tempo=[(0, 104), (6, 92), (12, 86), (24, 84), (30, 78), (33, 62), (60, 56)])
    har = "F:3 G:3 A:6 Am:3 E/G#:3 Am:3 Dm/F:3 Bm7b5/D:3 E7sus4:1 E7:2 A5:9"
    s.harmony(0, har)
    s.section("collar", 1, 2); s.section("proud", 3, 4); s.section("home", 5, 8); s.section("together", 9, 13)
    s.fader = [(1, 0), (4, 1), (5, 7.5), (14, 7.5)]
    kit, ti = s.part("kit"), s.part("timpani", role="bass")
    s.boom(0, -11, seconds=2.4); s.crash(0, -14, 4.5); s.crash(3, -20); s.crash(6, -16, 4.5); s.boom(6, -14); s.tamtam(0, -20)
    kit.note(0, BASSDRUM, 2, 1.0).note(6, BASSDRUM, 2, .85)
    ti.note(0, "F2", 2, .95).note(3, "G2", 2, .85).roll(4, "G2", 2, (.5, .85)).note(6, "A2", 3, .9)
    vl, v2, va, vc, cb = (s.part(n) for n in ("violins", "violins2", "violas", "celli", "basses"))
    cb.role = "bass"
    # Broad, and proud of him.
    vl.sing(0, "A5:2 C6:1 | B5:2 D6:1 | C#6:2 E6:4", (.95, .97, .95, .3)); v2.sing(0, "C5:2 F5:1 | D5:2 G5:1 | E5:2 C#5:4", (.93, .95, .93, .3))
    s.part("trumpets").sing(0, "A4:2 C5:1 | B4:2 D5:1 | C#5:2 E5:2.5", (.85, .9, .5)); s.part("women").sing(0, "F4+A4+C5:3 G4+B4+D5:3 A4+C#5+E5:6", (.9, .95, .8, .2), way="hold")
    s.part("men").sing(0, "F3+C4:3 G3+D4:3 A3+E4:6", (.88, .92, .75, .2), way="hold")
    hn = s.part("horns")
    hn.note(0, "E4", .4, .85, "first").note(.4, "A4", 2.6, (.88, .98, .9), "sing").note(3, "D4", .4, .85, "first").note(3.4, "G4", 2.6, (.88, .95), "sing").sing(6, "E4+A4:5", (.92, .75, .25))
    s.part("trombones").sing(0, "F3+C4:3 G3+D4:3 A3+E4:4", (.88, .9, .3), way="strong"); s.part("tuba", role="bass").sing(0, "F2:3 G2:3 A2:4", (.88, .9, .3), way="strong")
    cb.sing(0, "F1:3 G1:3 A1:6", (.92, .92, .8, .3)); cb.sing(12, "A1:3 G#1:3 A1:3 F1:3 D2:3 E2:3 A1:7", (.35, .38, .36, .4, .15), way="hold")
    vc.sing(0, "F2+C3:3 G2+D3:3 A2+E3:6", (.9, .9, .75, .25)); va.sing(0, "A3+F4:3 B3+G4:3 C#4+A4:6", (.88, .9, .7, .25))
    s.part("harp", role="colour").run(5.2, scale("A3", "A6", "A B C# E F#"), 1.6, (.5, .85), "hold")
    # The orchestra goes home. Somebody left the piano open.
    pno = s.part("piano", role="melody", level=3)
    pno.sing(12, WALTZ.split("| _:3")[0], (.68, .74, .66), way="hold")
    pno.sing(24, "D5:1 C5:1 B4:1 | A4:1 G#4:1 B4:1", (.7, .62), way="hold"); pno.sing(30, "_:.8 A4:6", .55, way="hold")
    left = s.part("piano", name="left hand", level=2)
    for i, (b, c) in enumerate((("A2", "E3 A3 C4"), ("G#2", "E3 B3"), ("A2", "E3 A3 C4"), ("F2", "D3 A3"), ("D2", "F3 B3"), ("E2", "D3 G#3"), ("A1", "E3 A3"))):
        t = 12 + i * 3
        left.note(t, b, 2.8, .52)
        if i < 6:
            left.hold(t + 1, c, .9, .4); left.hold(t + 2.03, c, .9, .36)
        else:
            left.hold(t + 1, c, 5, .4, roll=.1); left.note(t + 3, "E4", 5, .35)
    # And in its holes, softly, he answers.
    ce = s.part("cello", role="counter", level=4)
    ce.note(21, "E4", .5, (.45, .6), "first").note(21.45, "A4", 2.6, (.62, .78, .7, .4), "sing")
    ce.note(30, "E4", .9, (.5, .62), "first").note(30.85, "A3", 5.6, (.62, .7, .55, .2), "sing")
    v2.sing(12, "C4+E4:3 B3+E4:3 C4+E4:3 D4+A4:3 D4+F4:3 D4+E4:3 A3+E4:6", (.22, .3, .28, .34, .1), way="hold")
    return s


# --------------------------------------------------------------------------- grown

def grown():
    s = Piece("grown", 72, 4, 5, tempo=[(0, 70), (4, 74), (12, 72), (13.5, 60), (40, 60)])
    har = "F:4 F/A:1 Bb:2 C/Bb:1 Dm7/A:3 C/G:1 Fmaj7/A:2 F:6"
    s.harmony(0, har)
    s.section("wakes", 1, 1); s.section("song", 2, 3); s.section("breaks", 4, 5)
    vl, v2, va, vc, cb = (s.part(n) for n in ("violins", "violins2", "violas", "celli", "basses"))
    cb.role = "bass"
    s.fader = [(1, 3), (2, 0), (4, 0), (4.4, 6), (6, 6)]
    # Warm straw, morning, and longer legs.
    s.part("harp", role="colour").run(1.6, scale("F3", "F6", "F G A C D"), 2.2, (.35, .7), "hold").hold(4, "A2 F3 C4", 1, .6).hold(5, "Bb2 F3 Bb3 D4", 2, .62, roll=.05).hold(8, "A2 F3 A3 C4 D4", 3, .62, roll=.05)
    va.sing(0, "A3+C4:4", (.25, .62), way="hold"); vc.sing(0, "F2+C3:4", (.25, .6), way="hold"); v2.sing(0, "F4:4", (.2, .6), way="hold"); cb.sing(0, "F1:4 A1:1 Bb1:3 A1:3 G1:1 A1:1.6", (.3, .7, .8, .72))
    s.part("violins_trem").hold(0, "C5 A5", 3.8, (.2, .5))
    song = "A4:1 D5:2 E5:1 | F5:3 E5:1 | C5:1.6"
    vl.role = "melody"
    vl.sing(4, song, (.78, .92, .97, .85), 12); v2.sing(4, song, (.75, .9, .95, .82)); s.part("flute").sing(4, song, .75, 12)
    s.part("horns", role="melody").sing(4, song, (.75, .88, .92, .8), -12); vc.sing(4, song, (.7, .85, .9, .75), -12)
    inner = lead("F/A:1 Bb:2 C/Bb:1 Dm7/A:3 C/G:1 Fmaj7/A:1.6", [("C3", "C4"), ("F3", "F4"), ("Bb3", "A4"), ("F4", "C5")], against=[as_line(song)])
    s.part("men").lines(4, inner[:2], (.6, .8, .85, .7)); s.part("women").lines(4, inner[2:], (.65, .85, .9, .7)); va.lines(4, inner[1:3], (.65, .8, .85, .7)); s.part("trombones").lines(4, inner[:1], (.4, .6, .5))
    s.part("tuba", role="bass").sing(4, "A2:1 Bb2:3 A2:3 G2:1 A2:1.6", (.45, .6, .5))
    s.part("timpani", role="bass").roll(2, "F2", 2, (.15, .5)).note(5, "Bb2", 2, .55).note(8, "A2", 2, .6)
    s.swish(3, 2, -26); s.swish(6, 2, -25); s.part("glockenspiel", role="colour").sing(5, "D7:2 E7:1 | F7:3", .5, way="hold")
    # It nearly had it.
    s.part("celesta", role="melody", level=4).sing(14.4, "F5:1 E5:.9 C5:4", (.62, .5), way="hold")
    s.part("violin").hold(13.6, "C6", 3.4, (.4, .5, .12))
    return s


PIECES = {f.__name__: f for f in (good_boy_start, good_boy_1, good_boy_turn, good_boy_2, good_boy_won, grown)}

if __name__ == "__main__":
    only = sys.argv[1:]
    for name, how in (("good_boy_1", dict(loud=-17.5, quality=2, more=0)), ("good_boy_2", dict(loud=-16.5, quality=2)), ("good_boy_start", dict(loop=False, loud=-16, joint=9, into="good_boy_1")),
                      ("good_boy_turn", dict(loop=False, loud=-15, joint=9, into="good_boy_2")), ("good_boy_won", dict(loop=False, loud=-18.5)), ("grown", dict(loop=False, loud=-18.5))):
        if not only or name in only:
            PIECES[name]().save(**how)

"""boss_check.py heron_1 ...   reads a score of the boss music beat by beat, because nobody here can listen.

It lists half steps and tritones between parts that the chord does not explain, long notes that do not
belong to the chord and don't move on by a step, fifths and octaves that run in parallel between the
outer parts, notes an instrument can't play, silences, and what the melody looks like in numbers.
"""
import re
import sys

import boss_good_boy
import boss_heron
from boss_band import BAND, chord

TONES = "C C# D Eb E F F# G Ab A Bb B".split()
EASY = {"horns": (41, 77), "horn": (41, 76), "trumpets": (55, 84), "trombones": (40, 71), "tuba": (26, 58), "women": (57, 81), "men": (40, 67), "violin": (55, 96), "cello": (36, 76)}


def tone(k):
    return "%s%d" % (TONES[k % 12], k // 12 - 1)


def where(s, beat):
    return "%d.%.2g" % (beat // s.beats + 1, beat % s.beats + 1)


def check(s, most=30):
    print("==== %s: %d notes, %d parts" % (s.name, len(s.log), len(s.players)))
    notes = [n for n in s.log if n[5] != "drum"]
    chord_at = lambda b: next((c for a, e, c in s.chords if a - 1e-6 <= b < e - 1e-6), None)
    last = max(n[2] + n[3] for n in s.log)

    bad = 0
    for name, p in s.players.items():
        inst = next(k for k, v in BAND.items() if v is p.b)
        low, high = EASY.get(inst, (p.b["low"], p.b["high"]))
        out = [(where(s, n[0]), tone(n[2])) for n in p.notes if not low <= n[2] <= high]
        if out:
            bad += 1
            print("  range  %s: %s" % (name, out[:8]))

    # Half steps and tritones that sound together for a while.
    seen = {}
    for i, a in enumerate(notes):
        for b in notes[i + 1:]:
            start, end = max(a[2], b[2]), min(a[2] + a[3], b[2] + b[3])
            sec = (end - start) * 60 / s.bpm
            if sec < 0.16:
                continue
            d = abs(a[4] - b[4])
            if d % 12 not in (1, 11, 6) or (d % 12 == 6 and sec < 0.4):
                continue
            if d > 26:
                continue
            c = chord_at(start)
            pcs = chord(c)[0] if c else []
            bass = [chord(c)[1]] if c else []
            if a[4] % 12 in pcs + bass and b[4] % 12 in pcs + bass:
                continue
            # A quick passing note in a moving part is fine.
            if d % 12 == 6 and "inner" not in (a[1], b[1]):
                continue
            key = (where(s, start), tuple(sorted((tone(a[4]) + " " + a[0], tone(b[4]) + " " + b[0]))))
            seen[key] = max(seen.get(key, 0), sec)
    groups = {}
    for (w, pair), sec in seen.items():
        g = groups.setdefault((w, tuple(sorted(re.sub(r"-?\d.*", "", x) for x in pair))), [0, []])
        g[0] = max(g[0], sec)
        g[1].append("/".join(pair))
    order = lambda x: (-round(x[1][0], 1), float(x[0][0].split(".")[0]))
    for (w, pcs), (sec, pairs) in sorted(groups.items(), key=order)[:most]:
        bar, _, beat = w.partition(".")
        print("  clash  %-8s %.2fs  %-5s in %-8s %s%s" % (w, sec, "-".join(pcs), chord_at((int(bar) - 1) * s.beats + float(beat) - 1 + 1e-3), "; ".join(pairs[:3]), " +%d" % (len(pairs) - 3) if len(pairs) > 3 else ""))
    if len(groups) > most:
        print("  ... and %d more" % (len(groups) - most))

    # Long notes outside the chord.
    by = {}
    for n in notes:
        by.setdefault(n[0], []).append(n)
    for name, ns in by.items():
        ns.sort(key=lambda n: n[2])
        for i, n in enumerate(ns):
            c = chord_at(n[2] + 1e-3)
            if not c or n[3] * 60 / s.bpm < 0.45 or n[4] % 12 in chord(c)[0] + [chord(c)[1]]:
                continue
            nxt = next((m for m in ns[i + 1:] if m[2] >= n[2] + n[3] - 0.01), None)
            if nxt and 0 < abs(nxt[4] - n[4]) <= 2 and (n[1] in ("melody", "counter") or n[3] <= 60 / s.bpm * 2 and i and 0 < abs(ns[i - 1][4] - n[4]) <= 2):
                continue  # It is only passing through.
            print("  strange %-7s %s %s (%.2g beats) in %s, then %s" % (where(s, n[2]), name, tone(n[4]), n[3], c, tone(nxt[4]) if nxt else "-"))
        # A held note that the harmony leaves behind.
        for n in ns:
            if n[3] < 1:
                continue
            for a, e, c in s.chords:
                over = min(e, n[2] + n[3]) - max(a, n[2])
                if a > n[2] + 1e-6 and over * 60 / s.bpm > 0.4 and n[4] % 12 not in chord(c)[0] + [chord(c)[1]]:
                    print("  stays   %-7s %s %s into %s" % (where(s, a), name, tone(n[4]), c))

    # Parallels between melody, counter and bass.
    lines = {}
    for r in ("melody", "counter", "bass"):
        ns = sorted((n for n in notes if n[1] == r), key=lambda n: (n[2], n[4] if r == "bass" else -n[4]))
        row = []
        for n in ns:
            if not row or n[2] > row[-1][0] + 0.02:
                row.append((n[2], n[4], n[2] + n[3]))
        lines[r] = row
    for x, y in (("melody", "bass"), ("melody", "counter"), ("counter", "bass")):
        both = []
        for t, k, e in lines[x]:
            o = next((q for q in reversed(lines[y]) if q[0] <= t + 0.02 and q[2] > t), None)
            if o:
                both.append((t, k, o[1]))
        for (t0, a0, b0), (t1, a1, b1) in zip(both, both[1:]):
            if a0 != a1 and b0 != b1 and (a0 - b0) % 12 == (a1 - b1) % 12 and (a0 - b0) % 12 in (0, 7) and (a1 - a0) * (b1 - b0) > 0:
                print("  parallel %s %s and %s: %s/%s -> %s/%s" % (where(s, t1), x, y, tone(a0), tone(b0), tone(a1), tone(b1)))

    # Silence.
    marks = sorted((n[2], n[2] + n[3]) for n in s.log)
    end = 0.0
    for a, b in marks:
        if a > end + 0.3:
            print("  silence %s to %s (%.2f s)" % (where(s, end), where(s, a), (a - end) * 60 / s.bpm))
        end = max(end, b)

    mel = lines["melody"]
    if mel:
        ks = [m[1] for m in mel]
        steps = [abs(b - a) for a, b in zip(ks, ks[1:])]
        peak = max(ks)
        print("  melody: %d notes, %s to %s, peak at bar %s, %d%% steps, biggest leap %d, notes a second %.1f" % (len(ks), tone(min(ks)), tone(peak), [where(s, m[0]) for m in mel if m[1] == peak][:4], 100 * sum(x <= 2 for x in steps) / max(1, len(steps)), max(steps, default=0), len(ks) / (last * 60 / s.bpm)))


if __name__ == "__main__":
    all_ = {**boss_heron.PIECES, **boss_good_boy.PIECES}
    for name in sys.argv[1:] or all_:
        check(all_[name]())

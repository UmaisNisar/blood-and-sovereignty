"""Ida Kessel (M14 identity pass). Costume as the M13 design note (brown wool dress, black clerk's sleeve protectors,
hair pinned and coming loose, the grey shawl crossed and knotted). Silhouette: arms folded tight across her chest
(guarded; she walks that way too), a bun with a pencil pushed through it (a clerk's habit; it spikes out of the
outline in every view), and one loose lock hanging by her face. Gesture (Narrative Bible §3A): she rubs at the ink worn
into her fingers. Startle: the arms fly open, then a hand clutches the shawl at her throat."""
from idkit import *
sys.path.insert(0, R + "reports/m13/characters")
import chars4 as m13

LEGEND = {**m13.IDA_LEGEND, "p": "Wood 4", "t": "Stone 1"}

FRONT = copy(m13.IDA_FRONT)
paint(FRONT, {
    14: [(8, "OmmmmKKKKKKKSnO")],
    15: [(8, "OkKKKKKKKKKKKKO")],
    16: [(8, "OSKKKKKKKKKkKKO")],
    17: [(8, "OkK"), (20, "KKO")],
    18: [(8, "ODD"), (20, "ddO")], 19: [(8, "ODD"), (20, "ddO")], 20: [(8, "ODD"), (20, "ddO")],
})
put(FRONT, 13, 0, ["....t", "OOOpO", "OhHpO"])          # bun and pencil above the parting
put(FRONT, 10, 5, ["Oh", "Oh", "Oh", "Oh", ".O"])       # the loose lock, outside the face
BACK = copy(m13.IDA_BACK)
paint(BACK, {
    15: [(8, "OkKK"), (19, "KKKO")], 16: [(8, "OkKK"), (19, "KKKO")], 17: [(8, "OkK"), (20, "KKO")],
    18: [(8, "ODD"), (20, "ddO")], 19: [(8, "ODD"), (20, "ddO")], 20: [(8, "ODD"), (20, "ddO")],
})
put(BACK, 13, 0, ["t....", "OpOOO", "OHpHO"])
SIDE_UPPER = copy(m13.IDA_SIDE_UPPER)
put(SIDE_UPPER, 9, 1, ["t", ".p"])               # the pencil out of the bun, behind
put(SIDE_UPPER, 19, 5, ["h", "h", "h", "h"])            # the lock in front of the ear: drawn as a fringe strand
SIDE_UPPER[5][19] = "O"; SIDE_UPPER[6][19] = "S"; SIDE_UPPER[7][19] = "S"; SIDE_UPPER[8][19] = "O"
outline(SIDE_UPPER, (5, 0, 14, 4))
SIDE_ARM = {11: (13, "mmn"), 12: (13, "mmn"), 13: (13, "mmn"), 14: (13, "mmnK"), 15: (13, "kKKKKS"),
            16: (13, "kkKKKs")}


def views():
    def side_dress(g, kind, f):
        for y, (x, s) in SIDE_ARM.items():
            put(g, x, y, [s])
        return outline(g, (12, 13, 21, 17))

    side_legs = m13.skirt_side_legs(SIDE_UPPER, 13)
    legs = front_legs_fn((10, 15), (15, 20), 15, 30, 0)
    for g in (FRONT, BACK):
        outline(g, (0, 0, W - 1, 4))
    return {
        "down": dict(base=FRONT, sink=13, hip=27, legs=legs),
        "up": dict(base=BACK, sink=13, hip=27, legs=legs),
        "right": dict(base=side_legs(0, None), sink=13, hip=27, legs=side_legs, dress=side_dress),
    }


def idle_character(frames):
    """Frames 2-3: front, her eyes slide aside (she keeps watch); side, her fingers drum on her arm."""
    out = []
    for n, g in frames:
        g = copy(g)
        d, f = n.split("_")[1], int(n.split("_")[2])
        if f >= 2 and d == "down":
            for y in range(4, 9):
                row = "".join(g[y][11:20])
                if "SESE" in row:
                    i = row.index("SESE") + 11
                    g[y][i], g[y][i + 1], g[y][i + 2], g[y][i + 3] = "E", "S", "E", "S"
        if f == 2 and d == "right":
            for y in range(13, 18):
                if g[y][18] == "S":
                    g[y][18] = "s"
        out.append((n, g))
    return out


def gesture():
    """Her signature (Narrative Bible §3A): she rubs at the ink worn into her fingers. The folded arms come apart, the
    hands meet low in front (1), the thumb works at the stained fingers, back and forth (2, 3), and the arms fold again
    (4 is the fold closing)."""
    v = views()
    idle = make_sheets(v, LEGEND)[0]
    frames = []

    def unfold_front(g):
        for y in range(14, 21):                      # the M13 front's hanging arms and shawl ends under the fold
            g[y] = m13.IDA_FRONT[y][:]
        return swap(g, {"M": "m"}, (0, 14, W - 1, 20))   # the fold's frame 0 has no Stone 5 there
    seq = [copy(idle[0][1]) for _ in range(5)]
    for k, rows in ((1, ["OkKK.....KKkO", "OSsK.....KsSO"]), (2, ["..OkKSsSsKkO.", "...OOOOOOOO.."]),
                    (3, ["..OkKsSsSKkO.", "...OOOOOOOO.."])):
        g = unfold_front(seq[k])
        if k == 1:
            put(g, 9, 17, rows)
        else:
            erase(g, 8, 20, 9, 20); erase(g, 20, 20, 21, 20)
            put(g, 8, 20, ["ODD"]); put(g, 20, 20, ["ddO"])
            put(g, 9, 17, ["Kk", "Kk"]); put(g, 20, 17, ["kK", "kK"])
            put(g, 8, 19, rows)
    seq[4] = copy(idle[0][1]); put(seq[4], 8, 16, ["OSKKKKKKKKKkKKO"])
    for k, g in enumerate(seq):
        outline(g)
        frames.append((f"gesture_down_{k}", g))
    seq = [copy(idle[4][1]) for _ in range(5)]
    for k in (1, 2, 3):                              # from behind: the elbows drop and draw in as the hands work
        put(seq[k], 8, 15, ["ODD", "ODD"]); put(seq[k], 20, 15, ["ddO", "ddO"])
        put(seq[k], 9, 17 + (k == 2), ["Kk"]); put(seq[k], 20, 17 + (k == 3), ["kK"])
    for k, g in enumerate(seq):
        outline(g)
        frames.append((f"gesture_up_{k}", g))
    seq = [copy(idle[8][1]) for _ in range(5)]
    for k, hands in ((1, "KS"), (2, "Ss"), (3, "sS")):
        g = seq[k]
        erase(g, 17, 15, 19, 16); put(g, 13, 15, ["kKK", "kKK"])
        put(g, 15, 17, ["kKK" + hands[0], ".kK" + hands[1]] if k > 1 else ["kKKS", ".kKs"])
    for k, g in enumerate(seq):
        outline(g)
        frames.append((f"gesture_right_{k}", g))
    return frames


def startle():
    v = views()
    idle = make_sheets(v, LEGEND)[0]
    frames = []
    for r, d in enumerate(ROWS):
        base = idle[r * 4][1]
        seq = [copy(base) for _ in range(3)]
        g = seq[0]
        if d in ("down", "up"):
            put(g, 8, 14, ["ODDDDDDmDnDDdddO"[:15]] if d == "down" else ["ODDDDDDDDDDdddO"])
            put(g, 8, 15, ["ODDDDDmDnDDdddO"] if d == "down" else ["ODDDDDDDDDDdddO"])
            put(g, 5, 11, ["OSkKK", "OsKkK"]); put(g, 21, 11, ["KKkSO", "KkKsO"])
            if d == "down":
                swap(g, {"S": "s"}, (12, 3, 18, 3))
        else:
            erase(g, 17, 15, 19, 16); put(g, 13, 15, ["kKK", "kKK"]); put(g, 16, 10, ["KSO", "KsO", "KO"])
        g = seq[1]
        if d in ("down", "up"):
            put(g, 8, 15, ["OkKK"]); put(g, 19, 15, ["KKKO"])
            put(g, 13, 10, ["SsSs"] if d == "down" else ["mmmm"]); put(g, 13, 11, ["kKKk"] if d == "down" else ["mmmm"])
            put(g, 8, 16, ["ODD"]); put(g, 20, 16, ["ddO"])
            shift(g, 0, 0, W - 1, 9, 0, 1) if d == "down" else None
        else:
            erase(g, 17, 15, 19, 16); put(g, 13, 15, ["kKK"]); put(g, 16, 10, ["Ss", "KK", "KK"])
        for g in seq:
            outline(g)
        frames += [(f"startle_{d}_{i}", g) for i, g in enumerate(seq)]
    return frames


def sheets():
    idle, walk = make_sheets(views(), LEGEND)
    sh = {"idle": (idle_character(idle), 4), "walk": (walk, 6), "gesture": (gesture(), 5), "startle": (startle(), 3)}
    # Pass 2: small and upright. Two skirt rows and a shawl row out (her head 3 px lower than before), nothing hunched.
    return reshape(sh, drop=(26, 25, 13))

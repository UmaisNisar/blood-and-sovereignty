"""Bram Toller (M14 identity pass). Costume as the M13 design note (lighterman's roll-neck jersey, rolled sleeves,
cap held in his hands). Silhouette: top-heavy, an inverted triangle: shoulders and arms 4 px broader than anyone
else's over ordinary hips, the head small and sunk 1 px between them (a big man who would rather not be seen), the
cap wrung in both hands. Side: the back rounded, the head forward and low. Idle: his thumbs turn the cap. Gesture:
he wrings it, twists it, and looks up hopefully. Startle: the shoulders jump to his ears and the cap is pressed to
his chin."""
from idkit import *
sys.path.insert(0, R + "reports/m13/characters")
import chars5 as m13

LEGEND = dict(m13.BRAM_LEGEND)


def _broad(row):
    """A 15-wide torso row (arms 4 + chest 7 + arms 4) to 19 wide: each arm doubled in its middle two columns."""
    s = row
    return s[0] + s[1] * 2 + s[2] * 2 + s[3] + s[4:11] + s[11] + s[12] * 2 + s[13] * 2 + s[14]


def _front(src):
    g = blank()
    for y in range(2, 10):                       # the head, 1 px lower
        g[y + 1] = src[y][:]
    put(g, 7, 11, ["OOOJJJJJjjjjJJJjOOO"[:19]])
    for y in range(12, 21):
        s = "".join(src[y][8:23])
        put(g, 6, y, [_broad(s)])
    for y in range(21, 32):
        g[y] = src[y][:]
    put(g, 12, 10, ["OsSSSsO"])
    g[12][6] = g[12][24] = "."                   # rounded shoulders
    g[12][7] = g[12][23] = "O"
    return outline(g, (4, 9, 27, 12))


FRONT = _front(m13.BRAM_FRONT)
BACK = _front(m13.BRAM_BACK)
put(BACK, 12, 10, ["OsSSSsO"])
SIDE_UPPER = blank()
for _y in range(2, 10):
    for _x in range(W - 1):
        SIDE_UPPER[_y + 1][_x + 1] = m13.BRAM_SIDE_UPPER[_y][_x]
for _y in range(10, 23):
    SIDE_UPPER[_y] = m13.BRAM_SIDE_UPPER[_y][:]
put(SIDE_UPPER, 10, 10, ["OOJJjjjO"])
outline(SIDE_UPPER)
SIDE_ARM = {11: (13, "JJJj"), 12: (13, "JJJj"), 13: (13, "JJJj"), 14: (13, "JJJj"), 15: (13, "LLLj"),
            16: (14, "SSSs"), 17: (15, "SSs"), 18: (16, "SS")}
CAP_SIDE = {17: (17, "OOOO"), 18: (17, "cccCO"), 19: (17, "OCCCO"), 20: (18, "OOO")}


def views():
    def side_dress(g, kind, f):
        swing_arm(g, SIDE_ARM, 0, 11, 18)
        paint(g, {y: [v] for y, v in CAP_SIDE.items()})
        paint(g, {18: [(16, "SS")]})
        return outline(g, (11, 10, 23, 22))

    side_legs = side_legs_fn(SIDE_UPPER, m13.BRAM_SIDE_LEG, 12, 22, {"T": "t", "b": "B"}, clip_top=22)
    legs = front_legs_fn((9, 15), (15, 21), 15, 21, 1)
    return {
        "down": dict(base=FRONT, sink=13, hip=22, legs=legs),
        "up": dict(base=BACK, sink=13, hip=22, legs=legs),
        "right": dict(base=side_legs(0, None), sink=13, hip=22, legs=side_legs, dress=side_dress),
    }


def _cap_front(g, y, kind):
    """The cap between his hands at row y: 'flat' (as drawn), 'turned' (the peak round), 'twisted' (wrung)."""
    rows = {"flat": ["SOOOOOS", "ScccCCS", "sOCCCOs"], "turned": ["SOOOOOS", "SCCccCS", "sOcCCOs"],
            "twisted": ["SsOOOSs", "SScCcSS", "sOOCOOs"]}[kind]
    erase(g, 12, 16, 18, 20)
    put(g, 12, 16, ["JJJJJJJ", "jjjjjjj", "JJJJJJJ", "jjjjjjj", "jjjjjjj"])
    put(g, 12, y, rows)
    return g


def idle_character(frames):
    out = []
    for n, g in frames:
        g = copy(g)
        d, f = n.split("_")[1], int(n.split("_")[2])
        if d == "down" and f in (1, 3):
            _cap_front(g, 17, "turned")
        if d == "right" and f in (1, 3):
            put(g, 17, 18, ["cCcCO"])
        out.append((n, g))
    return out


def gesture():
    v = views()
    idle = make_sheets(v, LEGEND)[0]
    frames = []
    seq = [copy(idle[0][1]) for _ in range(5)]
    _cap_front(seq[1], 15, "flat")
    _cap_front(seq[2], 15, "twisted")
    _cap_front(seq[3], 16, "twisted")
    shift(seq[3], 0, 0, W - 1, 10, 0, -1)                 # he looks up
    put(seq[3], 12, 11, ["OOJJjOO"])
    _cap_front(seq[4], 16, "turned")
    for g in seq:
        outline(g)
    frames += [(f"gesture_down_{k}", g) for k, g in enumerate(seq)]
    seq = [copy(idle[4][1]) for _ in range(5)]
    for k in (1, 2, 3):
        put(seq[k], 5, 13, ["OJJ"]); put(seq[k], 23, 13, ["JJO"])   # elbows working
    shift(seq[3], 0, 0, W - 1, 10, 0, -1)
    put(seq[3], 12, 11, ["OOJJjOO"])
    for g in seq:
        outline(g)
    frames += [(f"gesture_up_{k}", g) for k, g in enumerate(seq)]
    seq = [copy(idle[8][1]) for _ in range(5)]
    for k, rows in ((1, ["OOOO", "cccCO", "OCCCO"]), (2, ["OOO", "cCcO", "OCO"]), (3, ["OOO", "cCcO", "OCO"])):
        g = seq[k]
        erase(g, 17, 16, 22, 20)
        put(g, 15, 16, ["SSs", "SSS"]); put(g, 17, 15, rows)
        if k == 3:
            shift(g, 13, 0, 24, 9, 0, -1)
    put(seq[4], 17, 18, ["cCcCO"])
    for g in seq:
        outline(g)
    frames += [(f"gesture_right_{k}", g) for k, g in enumerate(seq)]
    return frames


def startle():
    v = views()
    idle = make_sheets(v, LEGEND)[0]
    frames = []
    for r, d in enumerate(ROWS):
        seq = [copy(idle[r * 4][1]) for _ in range(3)]
        g = seq[0]
        shift(g, 0, 11, W - 1, 20, 0, -1)                   # shoulders jump up round the head
        if d == "down":
            _cap_front(g, 12, "twisted")
            put(g, 12, 15, ["JJJJJJJ"])
            swap(g, {"E": "W"} if "W" in LEGEND else {}, (12, 5, 18, 7))
        elif d == "up":
            put(g, 5, 11, ["OJJ"]); put(g, 23, 11, ["JJO"])
        else:
            erase(g, 17, 15, 22, 20); put(g, 16, 12, ["SSs", "cCcO", "OCO"])
        g = seq[1]
        if d == "down":
            _cap_front(g, 14, "twisted")
        elif d == "right":
            shift(g, 11, 0, 24, 21, -1, 0)
            erase(g, 16, 15, 22, 20); put(g, 15, 14, ["SSs", "cCcO", "OCO"])
        for g in seq:
            outline(g)
        frames += [(f"startle_{d}_{i}", g) for i, g in enumerate(seq)]
    return frames


def sheets():
    idle, walk = make_sheets(views(), LEGEND)
    sh = {"idle": (idle_character(idle), 4), "walk": (walk, 6), "gesture": (gesture(), 5), "startle": (startle(), 3)}
    # Pass 2: short and broad. Four leg rows out (stubby legs; 25 px tall against the Factor's 32), the arms 1 px
    # broader each side, and the shoulders hunched up round the head (sunk between them).
    sh = reshape(sh, drop=(26, 25, 24, 23), widen=(8, 22, 9, 26))
    for frames, _ in sh.values():
        for n, g in frames:
            if "_right_" in n:
                continue
            x0, y0, x1, y1 = bbox(g)
            head = [y for y in range(y0, y1) if any(g[y][x] in "sS" for x in range(12, 19))]
            chin = max(y for y in head if y < y0 + 10)
            for y, (a, b) in ((chin - 1, (9, 21)), (chin, (8, 22))):
                for x in range(a, b + 1):
                    if g[y][x] == "." or (g[y][x] == "O" and not (11 <= x <= 19)):
                        g[y][x] = "J" if (x < 11 or x > 19) else g[y][x]
            outline(g, (5, y0, 26, chin + 2))
    return sh

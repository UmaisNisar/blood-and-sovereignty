"""Hanne Toller (M14 identity pass). Costume as the M13 design note (navy dress, oilskin apron, fingerless mittens,
net needle). Silhouette: a length of mended net slung over her left shoulder, hanging to the knee in a diamond mesh
(Wood 4 twine and Bone 1 knots on tarred Wood 1), which breaks her outline on one side in every view. Idle: the needle hand works,
pulling twine up and down. Gesture (Narrative Bible §3A): she draws the needle through and pulls the knot tight.
Startle: both hands
come up to her chest, then one presses flat over her heart."""
from idkit import *
sys.path.insert(0, R + "reports/m13/characters")
import chars5 as m13

LEGEND = {**m13.HANNE_LEGEND, "x": "Bone 1", "X": "Wood 1", "Y": "Wood 4"}


def mesh(x, y):
    a, b = (x + y) % 4 == 0, (x - y) % 4 == 0
    return "x" if a and b else ("Y" if a or b else "X")


def net(g, spans):
    """spans: {row: (x0, x1)}; a diamond mesh: Wood 4 twine on tarred Wood 1, Bone 1 at the knots."""
    for y, (x0, x1) in spans.items():
        for x in range(x0, x1 + 1):
            g[y][x] = mesh(x, y)
    return g


FRONT_NET = {11: (19, 21), 12: (19, 22), 13: (19, 23), **{y: (19, 23) for y in range(14, 21)},
             **{y: (20, 23) for y in range(21, 25)}, 25: (21, 22)}
BACK_NET = {11: (9, 11), 12: (8, 11), 13: (7, 11), **{y: (7, 11) for y in range(14, 21)},
            **{y: (7, 10) for y in range(21, 25)}, 25: (8, 9)}
SIDE_NET = {11: (8, 10), 12: (7, 10), **{y: (6, 9) for y in range(13, 22)}, **{y: (6, 8) for y in range(22, 26)},
            26: (7, 7)}

FRONT = copy(m13.HANNE_FRONT)
erase(FRONT, 7, 18, 9, 22)
put(FRONT, 7, 18, ["ON", "OMM", "OSs", "ODD", "ODD"])
net(FRONT, FRONT_NET)
outline(FRONT, (17, 10, 25, 27))
BACK = copy(m13.HANNE_BACK)
net(BACK, BACK_NET)
outline(BACK, (5, 10, 13, 27))
SIDE_UPPER = copy(m13.HANNE_SIDE_UPPER)
shift(SIDE_UPPER, 8, 0, 21, 9, 1, 1)                     # pass 2: the weather hunch, head forward and down
net(SIDE_UPPER, SIDE_NET)
outline(SIDE_UPPER, (4, 10, 12, 28))
SIDE_ARM = m13.HANNE_SIDE_ARM


def views():
    def side_dress(g, kind, f):
        dx = SWING[f] if kind == "walk" else 0
        swing_arm(g, SIDE_ARM, dx, 11, 20)
        x = 15 + dx
        put(g, x, 19, ["N"])
        return outline(g, (12, 17, 19, 22))

    side_legs = m13.skirt_side_legs(SIDE_UPPER, 13)
    legs = front_legs_fn((10, 15), (15, 20), 15, 30, 0)
    return {
        "down": dict(base=FRONT, sink=13, hip=27, legs=legs),
        "up": dict(base=BACK, sink=13, hip=27, legs=legs),
        "right": dict(base=side_legs(0, None), sink=13, hip=27, legs=side_legs, dress=side_dress),
    }


def _front_hand(g, hy, nx=7):
    erase(g, 6, 15, 9, 22)
    put(g, 8, 15, ["OD"] * (hy - 15) + ["OMM", "OSs"])
    put(g, nx, hy - 2, ["N", "N"])
    put(g, 8, hy + 2, ["ODD"] * max(0, 23 - hy - 2))
    return outline(g, (5, 10, 11, 24))


def idle_character(frames):
    """Frames 2-3: the needle hand comes up 2 px, pulling the twine (front and side)."""
    out = []
    for n, g in frames:
        g = copy(g)
        d, f = n.split("_")[1], int(n.split("_")[2])
        if f >= 2 and d == "down":
            _front_hand(g, 17)
        if f >= 2 and d == "right":
            px = [(x, y, g[y][x]) for y in range(18, 22) for x in range(13, 17) if g[y][x] in "MSNs"]
            for x, y, c in px:
                g[y][x] = "D"
            for x, y, c in px:
                g[y - 2][x] = c
            outline(g, (12, 14, 19, 22))
        out.append((n, g))
    return out


def gesture():
    v = views()
    idle = make_sheets(v, LEGEND)[0]
    frames = []
    seq = [copy(idle[0][1]) for _ in range(5)]
    _front_hand(seq[1], 15)
    for k, hy in ((2, 13), (3, 11)):                 # the needle drawn through, then the knot pulled tight
        g = seq[k]
        erase(g, 5, 9, 9, 22)
        put(g, 8, hy - 2, ["OD", "OD"])
        put(g, 7, hy, ["OMM", "OSs"])
        put(g, 7, hy - 3, ["N", "N"])
        put(g, 8, 15, ["ODD"] * 8)
        outline(g, (4, 8, 11, 24))
    _front_hand(seq[4], 17)
    frames += [(f"gesture_down_{k}", g) for k, g in enumerate(seq)]
    seq = [copy(idle[4][1]) for _ in range(5)]
    for k, hy in ((1, 15), (2, 11), (3, 12), (4, 17)):
        g = seq[k]
        erase(g, 21, 15, 23, 22); put(g, 21, 15, ["DO"] * 8)
        put(g, 21, hy, ["DdO", "MMO", "SsO"]); put(g, 23 if k != 3 else 22, hy - 2, ["N", "N"])
        outline(g, (19, 8, 26, 24))
    frames += [(f"gesture_up_{k}", g) for k, g in enumerate(seq)]
    seq = [copy(idle[8][1]) for _ in range(5)]
    for k, (hx, hy, nx) in ((1, (15, 16, 17)), (2, (16, 12, 16)), (3, (16, 12, 18)), (4, (15, 17, 16))):
        g = seq[k]
        for y in range(15, 22):
            for x in range(13, 18):
                if g[y][x] in "MSNsdD" and x >= 13:
                    g[y][x] = "D" if x <= 15 else "."
        put(g, 13, 13, ["DDd", "DDd"])
        put(g, hx - 1, hy - 1, ["Dd"]); put(g, hx, hy, ["MM", "SN"]); put(g, nx, hy - 2, ["N", "N"])
        outline(g, (11, 8, 21, 22))
    frames += [(f"gesture_right_{k}", g) for k, g in enumerate(seq)]
    return frames


def startle():
    v = views()
    idle = make_sheets(v, LEGEND)[0]
    frames = []
    for r, d in enumerate(ROWS):
        seq = [copy(idle[r * 4][1]) for _ in range(3)]
        g = seq[0]
        shift(g, 0, 0, W - 1, 28, 0, -1)
        if d == "down":
            erase(g, 6, 14, 9, 22); put(g, 8, 14, ["ODD"] * 8)
            put(g, 11, 12, ["SsMN"]); put(g, 16, 12, ["MSs"])
        elif d == "up":
            put(g, 21, 14, ["DdO"] * 6); put(g, 20, 10, ["MSsO", "DdO"]); put(g, 23, 8, ["N", "N"])
        else:
            for y in range(14, 22):
                for x in range(13, 18):
                    if g[y][x] in "MSNs":
                        g[y][x] = "D" if x <= 15 else "."
            put(g, 16, 11, ["MSN", "DD"])
        g = seq[1]
        if d == "down":
            erase(g, 6, 14, 9, 22); put(g, 8, 14, ["ODD"] * 8)
            put(g, 13, 13, ["MSs", "SsN"])
            shift(g, 0, 0, W - 1, 9, 0, 1)
            put(g, 13, 10, ["WSW"])
        elif d == "up":
            shift(g, 0, 0, W - 1, 9, 0, 1)
            put(g, 13, 10, ["WWWWW"])
        else:
            put(g, 16, 13, ["MS", "sN"])
        for g in seq:
            outline(g)
        frames += [(f"startle_{d}_{i}", g) for i, g in enumerate(seq)]
    return frames


def sheets():
    idle, walk = make_sheets(views(), LEGEND)
    sh = {"idle": (idle_character(idle), 4), "walk": (walk, 6), "gesture": (gesture(), 5), "startle": (startle(), 3)}
    # Pass 2: sturdy and weather-hunched. A skirt row and an apron row out, the body 1 px broader each side from the
    # shoulders down; in profile the head comes forward and down (SIDE_UPPER).
    return reshape(sh, drop=(25, 14), widen=(10, 20, 11, 29))

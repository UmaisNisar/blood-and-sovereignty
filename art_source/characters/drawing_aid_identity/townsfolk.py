"""The slice's ambient townsfolk and the five captives (M14 identity pass). Each keeps its M13/M14 body and colours
(the captive-man base, the seamstress base, the population recolours) and gains one signature silhouette feature:

- lamplighter: a lighting pole taller than he is, a brass hook at the top. Gesture (Narrative Bible §3A): taps the lamp
  post twice with the pole, like knocking on a door.
- fishwife: a wicker creel on her back, wider than her shoulders. Gesture (§3A): wipes her hands on her apron.
- shift_dockhand_a: a sack slung on his left shoulder. Gesture: hitches it up.
- shift_dockhand_b: a long knitted stocking cap flopping to one side and a pipe. Gesture (§3A): wets a finger and holds
  it up to the wind.
- captive_seamstress: the hooded shawl (unchanged). Gesture: draws it tight under her chin.
- captive_dockhand_a: a grey wool blanket round his shoulders (Q-37: dignity, warmth). Gesture: pulls it closer.
- captive_dockhand_b: bare-headed with a full beard. Gesture: rubs his beard.
- captive_sailor: a flat round sailor's cap with ribbon tails. Gesture: touches the cap.
- captive_older_man: a stoop and a walking stick. Gesture: a hand to the small of his back, straightening.

Every one also gets a startle: a jolt up with the free hand flung out, then the hand to the chest, then settling."""
from idkit import *
sys.path.insert(0, R + "reports/m13/characters")
import chars as m1
import chars4 as m4
import chars5 as m5

POP = {  # population recolours (art_source/characters/population_m14/make_population_maps.py), legend only
    "lamplighter": ("captive_older_man", {"J": "Night 5", "j": "Night 4", "n": "Candle 3", "T": "Night 3", "t": "Night 2"}),
    "fishwife": ("captive_seamstress", {"h": "Candle 2", "m": "Night 6", "n": "Night 5", "T": "Stone 3", "t": "Stone 2",
                                        "b": "Night 4", "B": "Night 3", "S": "Skin start 2", "s": "Skin start 3"}),
    "shift_dockhand_a": ("captive_dockhand_a", {"c": "Night 4", "C": "Night 3", "J": "Stone 3", "j": "Stone 2",
                                                "n": "Candle 3", "T": "Wood 3", "t": "Wood 2", "S": "Skin start 2",
                                                "s": "Skin start 3", "m": "Skin start 3"}),
    "shift_dockhand_b": ("captive_dockhand_b", {"c": "Wood 2", "C": "Wood 1", "J": "Night 5", "j": "Night 4",
                                                "n": "Bone 1", "T": "Stone 3", "t": "Stone 2"}),
}
PROPS = {"p": "Wood 2", "P": "Wood 1", "y": "Candle 3", "k": "Wood 4", "K": "Wood 3", "q": "Stone 4", "Q": "Stone 5",
         "u": "Stone 3", "U": "Stone 2", "x": "Wood 1"}


def legend_of(name):
    src, extra = POP.get(name, (name, {}))
    if src == "captive_seamstress":
        base = dict(m1.CAPTIVE_LEGEND)
    else:
        base = {**m5._CAPM_BASE, **m5.CAPM_VARIANTS[src]}
    assert not set(PROPS) & set(base), name
    return {**base, **extra, **PROPS}


def capm_views(mod_front, mod_back, mod_side, side_extra=None, side_arm=None, swing=True):
    F, B, U = copy(m5.CAPM_FRONT), copy(m5.CAPM_BACK), copy(m5.CAPM_SIDE_UPPER)
    mod_front(F); mod_back(B); mod_side(U)
    side_legs = side_legs_fn(U, m5.CAPM_SIDE_LEG, 12, 22, {"T": "t", "b": "B"}, clip_top=22)

    def side_dress(g, kind, f):
        dx = SWING[f] if kind == "walk" and swing else 0
        swing_arm(g, side_arm or m5.CAPM_SIDE_ARM, dx, 11, 20)
        if side_extra:
            side_extra(g, kind, f, dx)
        return g
    legs = front_legs_fn((9, 15), (15, 21), 15, 21, 1)
    return {"down": dict(base=F, sink=13, hip=22, legs=legs), "up": dict(base=B, sink=13, hip=22, legs=legs),
            "right": dict(base=side_legs(0, None), sink=13, hip=22, legs=side_legs, dress=side_dress)}


def seam_views(mod_front, mod_back, mod_side):
    F, B, U = copy(m1.CAPTIVE_FRONT), copy(m1.CAPTIVE_BACK), copy(m1.CAPTIVE_SIDE_UPPER)
    mod_front(F); mod_back(B); mod_side(U)
    side_legs = m4.skirt_side_legs(U, 13)
    legs = front_legs_fn((10, 15), (15, 20), 15, 30, 0)
    return {"down": dict(base=F, sink=13, hip=27, legs=legs), "up": dict(base=B, sink=13, hip=27, legs=legs),
            "right": dict(base=side_legs(0, None), sink=13, hip=27, legs=side_legs)}


def behind(g, rows):
    """rows: {y: (x0, pattern)}; paints only transparent pixels (a thing carried behind the body)."""
    for y, (x0, s) in rows.items():
        for i, ch in enumerate(s):
            if ch != "." and g[y][x0 + i] == ".":
                g[y][x0 + i] = ch
    return g


def line(g, a, b, ch, thick=1):
    (x0, y0), (x1, y1) = a, b
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(n + 1):
        x = x0 + round((x1 - x0) * i / n)
        y = y0 + round((y1 - y0) * i / n)
        for t in range(thick):
            if 0 <= x + t < W and 0 <= y < W:
                g[y][x + t] = ch
    return g


def arm_to(g, elbow, hand, sleeve, skin, clear=(), fill="J"):
    """A forearm from `elbow` to `hand` (2 px sleeve, 2 px hand); `clear` lists hanging-hand pixels to cover."""
    for x, y in clear:
        g[y][x] = fill
    line(g, elbow, hand, sleeve, 2)
    put(g, hand[0], hand[1], [skin * 2])
    return g


def rise(g, row):
    """The jolt: everything above `row` moves up 1 px; `row` is drawn twice (the body stretches)."""
    for y in range(0, row):
        g[y] = g[y + 1][:]
    return g


# ------------------------------------------------------------------------------------------------ the characters
def lamplighter():
    def pole_front(g, x, top, hand_y):
        line(g, (x, top + 2), (x, 28), "p")
        put(g, x - 1, top, ["yy", "y."])
        put(g, x, hand_y, ["SS"])
        return g

    def f(g):
        erase(g, 8, 20, 9, 20); put(g, 8, 20, ["OJ"])
        pole_front(g, 6, 1, 19)
        outline(g)

    def b(g):
        pole_front(g, 24, 1, 19); g[19][24] = "S"; g[19][25] = "s"
        outline(g)

    def side_extra(g, kind, f, dx):
        x = 17 + dx                                     # carried sloping forward, the hook ahead of his face
        line(g, (x, 20), (x + 5, 3), "p")
        line(g, (x, 20), (x - 1, 29), "p")
        put(g, x + 5, 1, ["yy", "y."])
        put(g, 15 + dx, 20, ["SS"])
        outline(g, (x - 3, 0, x + 8, 31))
    return capm_views(f, b, lambda g: None, side_extra), "a pole", (6, 24, 17)


def fishwife():
    weave = lambda w, y: "".join("k" if (i + y) % 2 else "K" for i in range(w))
    creel_f = {y: (7, weave(17, y)) for y in range(7, 21)}
    creel_s = {y: (4, weave(8, y)) for y in range(7, 21)}

    def f(g):
        behind(g, creel_f); put(g, 7, 6, ["xxxxxxxxxxxxxxxxx"]); outline(g)
        erase(g, 0, 6, 11, 6); erase(g, 19, 6, 31, 6); put(g, 7, 6, ["xxxx"]); put(g, 20, 6, ["xxxx"])
        outline(g)

    def b(g):
        put(g, 8, 6, ["x" * 15]); put(g, 8, 7, [weave(15, y) for y in range(7, 21)])
        put(g, 8, 21, ["x" * 15]); put(g, 10, 7, ["x"] * 14); put(g, 20, 7, ["x"] * 14)
        outline(g)

    def s(g):
        behind(g, creel_s); put(g, 4, 6, ["xxxxxx"]); put(g, 11, 11, ["x", "x", "x"])
        outline(g)
    return seam_views(f, b, s), "a creel", None


def shift_dockhand_a():
    sack = ["..kkk..", ".kkkkK.", "kkkkkKK", "kkkkKKK", "kkkkKKK", ".kkkKK.", "..KKK.."]

    def f(g):
        put(g, 18, 6, sack); erase(g, 20, 20, 21, 20); put(g, 20, 20, ["jJ"]); put(g, 18, 12, ["SS"])
        outline(g)

    def b(g):
        put(g, 7, 6, [r[::-1] for r in sack]); outline(g)

    def s(g):
        behind(g, {y: (8, r) for y, r in zip(range(5, 12), sack)}); outline(g)
    return capm_views(f, b, s), "a sack", None


def shift_dockhand_b():
    def f(g):
        put(g, 13, 0, ["..OOO", ".OcCO", "OccCO"])
        put(g, 17, 1, ["Oc", "cCO"]); put(g, 19, 3, ["CO", "CO"])
        put(g, 17, 8, ["xxP"]); put(g, 19, 7, ["P"])
        put(g, 21, 4, ["q", ".Q"])
        outline(g)

    def b(g):
        put(g, 12, 0, ["..OOO", ".OcCO", "OccCO"]); put(g, 10, 2, ["Oc", "C"]); put(g, 10, 3, ["CO", "CO"])
        outline(g)

    def s(g):
        put(g, 12, 0, ["OOOO", "OccO"]); put(g, 10, 2, ["Ccc", "CC", "C"])
        put(g, 20, 8, ["xP"]); put(g, 21, 7, ["P"]); put(g, 22, 4, ["q", ".Q"])
        outline(g)
    return capm_views(f, b, s), "a pipe", None


def captive_seamstress():
    """Pass 2: a bundle of cloth (a bolt tied with string) under her arm, sticking out past her outline."""
    bundle = ["QQQQu", "QxxQu", "QQQQu", "QxxQu", "uuuuu"]

    def f(g):
        put(g, 21, 15, bundle); outline(g)

    def b(g):
        put(g, 6, 15, [r[::-1] for r in bundle]); outline(g)

    def s(g):
        put(g, 18, 14, bundle); outline(g)
    return seam_views(f, b, s), "the shawl and a bundle of cloth", None


def captive_dockhand_a():
    def f(g):
        for y in range(10, 21):
            for x in range(7, 24):
                if g[y][x] != "." or 8 <= x <= 22:
                    if y == 10 and not 10 <= x <= 20:
                        continue
                    g[y][x] = ("U" if x >= 19 else "u")
        put(g, 12, 10, ["nnnnnnn"]); put(g, 13, 14, ["SuuuS"]); put(g, 14, 11, ["UuU"])
        for y in range(21, 23):
            erase(g, 7, y, 8, y); erase(g, 22, y, 23, y)
        outline(g)

    def b(g):
        for y in range(10, 22):
            for x in range(8 if y > 10 else 10, 23 if y > 10 else 21):
                g[y][x] = ("U" if x >= 19 else "u")
        put(g, 12, 10, ["nnnnnnn"])
        outline(g)

    def s(g):
        for y in range(10, 21):
            for x in range(10, 20):
                if g[y][x] != "." or x <= 19:
                    g[y][x] = ("U" if x >= 19 else "u")
        outline(g)
    arm = {y: (14, "uuU") for y in range(11, 20)}
    arm[20] = (15, "SU")
    return capm_views(f, b, s, side_arm=arm, swing=False), "a blanket", None


def captive_dockhand_b():
    def head_f(g):
        put(g, 11, 2, ["..OOOOO..", ".OSSSSsO.", "OrSSSSSsrO"[:9]])
        # pass 2: a pale spade beard broader than his face, down over his chest
        put(g, 9, 8, ["OQQQEEEEEQQQO", "OQQQQQQQQQQQO", ".OQQQQqQQQQO.", "..OQQQqQQQO..", "...OQQQQQO...",
                      "....OQQQO...."])
        outline(g)

    def head_b(g):
        put(g, 11, 2, ["..OOOOO..", ".OSSSSsO.", "OrSSSSsrO"]); outline(g)

    def head_s(g):
        put(g, 12, 2, [".OOOOO", "OrSSSSO", "OrrSSSsO"])
        put(g, 15, 8, ["OQQQEQ", "OQQqQQQO", "OQQqQQO", ".OQQQO", "..OQO"])   # pass 2: juts forward
        outline(g)
    return capm_views(head_f, head_b, head_s), "a beard", None


def captive_sailor():
    def f(g):
        put(g, 10, 1, ["OOOOOOOOOOO", "OcccccccccO", "OCCCCCCCCCO", ".OOnnnnnOO."])
        outline(g)

    def b(g):
        put(g, 10, 1, ["OOOOOOOOOOO", "OcccccccccO", "OCCCCCCCCCO", ".OOnnnnnOO."])
        put(g, 14, 5, ["CC", "C.C"]); outline(g)

    def s(g):
        put(g, 11, 1, ["OOOOOOOOO", "OccccccccO", "OCCCCCCCCO"]); put(g, 11, 4, ["C", "C", ".C"])
        outline(g)
    return capm_views(f, b, s), "a sailor's cap", None


def captive_older_man():
    def stick(g, x, mirror=False):
        """Pass 2: a 2 px stick held out from the body, its crook curling back to the hand."""
        crook = [".pp.", "p..p", "pP.S", "pP.."]
        put(g, x, 16, [r[::-1] for r in crook] if mirror else crook)
        for y in range(20, 31):
            put(g, x, y, ["Pp" if mirror else "pP"])
        return g

    def f(g):
        shift(g, 0, 0, W - 1, 9, 0, 1); put(g, 12, 10, ["OsSSSsO"])
        erase(g, 9, 20, 10, 20); put(g, 9, 17, ["JJ", "JS", "Jj", "jj"])
        stick(g, 4)
        outline(g)

    def b(g):
        shift(g, 0, 0, W - 1, 9, 0, 1); put(g, 12, 10, ["OsSSSsO"])
        erase(g, 20, 20, 21, 20); put(g, 20, 17, ["JJ", "SJ", "jJ", "jj"])
        stick(g, 23, mirror=True)
        outline(g)

    def s(g):
        shift(g, 12, 0, 22, 9, 1, 1); put(g, 13, 10, ["OOnnnnO"])
        outline(g)

    def side_extra(g, kind, f, dx):
        x = 17 + dx
        # planted well ahead of his feet, so it shows in the profile's outline
        line(g, (x + 1, 19), (x + 5, 30), "p", 2); put(g, x, 17, [".pp", "p.."]); put(g, 15 + dx, 20, ["SSS"])
        outline(g, (x - 3, 15, x + 9, 31))
    return capm_views(f, b, s, side_extra), "a walking stick", None


CHARACTERS = {"lamplighter": lamplighter, "fishwife": fishwife, "shift_dockhand_a": shift_dockhand_a,
              "shift_dockhand_b": shift_dockhand_b, "captive_seamstress": captive_seamstress,
              "captive_dockhand_a": captive_dockhand_a, "captive_dockhand_b": captive_dockhand_b,
              "captive_sailor": captive_sailor, "captive_older_man": captive_older_man}
SEAM = ("fishwife", "captive_seamstress")


# --------------------------------------------------------------------------------- gestures and startles
def _skin(name):
    return "S"


def gesture_of(name, idle):
    """5 frames per row: rest, raising, held, held (varied), lowering."""
    seam = name in SEAM
    out = []
    for r, d in enumerate(ROWS):
        base = idle[r * 4][1]
        seq = [copy(base) for _ in range(5)]
        for k in (1, 2, 3, 4):
            g = seq[k]
            t = {1: 0.5, 2: 1.0, 3: 1.0, 4: 0.5}[k]
            _gesture_pose(name, g, d, k, t, seam)
            outline(g)
        out += [(f"gesture_{d}_{k}", g) for k, g in enumerate(seq)]
    return out


def _lerp(a, b, t):
    return (round(a[0] + (b[0] - a[0]) * t), round(a[1] + (b[1] - a[1]) * t))


# Targets for the free hand per character and row: (elbow, hand at full raise). Front: the character's left hand
# (screen right); back: the same hand (screen left); side: the near hand.
TARGET = {
    "fishwife": {"down": ((18, 15), (16, 20)), "up": ((10, 14), (11, 19)), "right": ((16, 14), (17, 19))},
    "shift_dockhand_a": {"down": ((20, 15), (19, 9)), "up": ((10, 15), (10, 9)), "right": ((15, 15), (15, 10))},
    "shift_dockhand_b": {"down": ((20, 13), (22, 4)), "up": ((10, 13), (8, 4)), "right": ((16, 13), (19, 3))},
    "captive_seamstress": {"down": ((15, 14), (15, 11)), "up": ((10, 14), (12, 10)), "right": ((16, 14), (17, 11))},
    "captive_dockhand_a": {"down": ((19, 15), (16, 11)), "up": ((10, 15), (11, 11)), "right": ((15, 15), (17, 12))},
    "captive_dockhand_b": {"down": ((20, 15), (17, 10)), "up": ((10, 15), (11, 9)), "right": ((16, 15), (19, 10))},
    "captive_sailor": {"down": ((20, 14), (19, 3)), "up": ((10, 14), (10, 3)), "right": ((16, 14), (18, 3))},
    "captive_older_man": {"down": ((20, 16), (21, 18)), "up": ((10, 16), (14, 18)), "right": ((14, 16), (11, 18))},
}
SLEEVE = {"fishwife": "m", "captive_seamstress": "m", "captive_dockhand_a": "u"}
REST = {"down": ((20, 20), (21, 20)), "up": ((9, 20), (10, 20)), "right": ((14, 20), (16, 20))}


def _gesture_pose(name, g, d, k, t, seam):
    if name == "lamplighter":
        lift = {1: 2, 2: 1, 3: 2, 4: 1}[k]              # two taps on the lamp post, like knocking on a door
        x = {"down": 6, "up": 24}.get(d)
        if x is None:
            px = [(xx, y, g[y][xx]) for y in range(0, 22) for xx in range(16, 20) if g[y][xx] in "pyS"]
        else:
            px = [(xx, y, g[y][xx]) for y in range(0, 22) for xx in range(x - 1, x + 2) if g[y][xx] in "pyS"]
        for xx, y, c in px:
            g[y][xx] = "."
        for xx, y, c in px:
            g[y - lift][xx] = c
        hx = x if x is not None else 17
        line(g, (hx, 22 - lift), (hx, 22), "p")
        if d == "down":
            for y in range(4, 9):
                for xx in range(12, 19):
                    if g[y][xx] == "E":
                        g[y][xx], g[y - 1][xx] = "S", "E"
        return
    elbow, hand = TARGET[name][d]
    sleeve = "n" if seam and d == "up" else SLEEVE.get(name, "J")    # the elbow shows against the hood or creel
    fill = "u" if name == "captive_dockhand_a" else ("m" if seam else "J")
    clear = [] if seam or name == "captive_dockhand_a" else list(REST[d])
    h = _lerp((elbow[0], elbow[1] + 4), hand, t)
    if name == "fishwife" and k == 3:
        h = (h[0], h[1] + 2)                           # wiping down the apron
    arm_to(g, elbow, h, sleeve, "n" if seam and d == "up" else "S", clear, fill)
    if name == "shift_dockhand_b" and k in (2, 3):
        put(g, h[0] + (k == 3), h[1] - 1, ["S"])        # the wetted finger held up to the wind
    if name == "shift_dockhand_a" and k in (2, 3) and d != "right":
        rect = (17, 4, 25, 13) if d == "down" else (6, 4, 14, 13)
        shift(g, *rect, 0, -1)


def startle_of(name, idle, hip):
    seam = name in SEAM
    out = []
    for r, d in enumerate(ROWS):
        base = idle[r * 4][1]
        seq = [copy(base) for _ in range(3)]
        g = seq[0]
        rise(g, hip)
        if name in TARGET:
            elbow, hand = TARGET[name][d]
            sleeve = SLEEVE.get(name, "J")
            fill = "u" if name == "captive_dockhand_a" else ("m" if seam else "J")
            clear = [] if seam or name == "captive_dockhand_a" else [(x, y - 1) for x, y in REST[d]]
            out_hand = {"down": (23, 11), "up": (6, 11), "right": (19, 12)}[d]
            arm_to(g, (elbow[0], elbow[1] - 2), out_hand, sleeve, "S", clear, fill)
        g = seq[1]
        shift(g, 0, 0, W - 1, 9, 0, 1)
        if name in TARGET:
            elbow, _ = TARGET[name][d]
            sleeve = SLEEVE.get(name, "J")
            fill = "u" if name == "captive_dockhand_a" else ("m" if seam else "J")
            clear = [] if seam or name == "captive_dockhand_a" else list(REST[d])
            chest = {"down": (16, 13), "up": (11, 13), "right": (17, 13)}[d]
            arm_to(g, elbow, chest, sleeve, "S", clear, fill)
        for gg in seq:
            outline(gg)
        out += [(f"startle_{d}_{i}", gg) for i, gg in enumerate(seq)]
    return out


def sheets_of(name):
    v, sig, _ = CHARACTERS[name]()
    lg = legend_of(name)
    idle, walk = make_sheets(v, lg)
    hip = v["down"]["hip"]
    return lg, sig, {"idle": (idle, 4), "walk": (walk, 6), "gesture": (gesture_of(name, idle), 5),
                     "startle": (startle_of(name, idle, hip), 3)}

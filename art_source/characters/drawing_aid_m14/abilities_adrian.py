"""M14 addendum (plan §4A, E12): Adrian's feeding pose, the Blood Frenzy rim overlay and the Frenzy on/off bursts.
Drawn on Adrian's approved idle/walk frames, which stay unchanged."""
from common import *
import math

LG_ADRIAN, IDLE = frames_of("adrian", "idle")
_, WALK = frames_of("adrian", "walk")
ROWS = ("down", "up", "right")


# ------------------------------------------------------------------------------------------- feeding pose
def feed():
    """The embrace (Q-37: a close embrace, no gore): 0 leaning in, arms reaching around the target; 1 the bite, head
    bowed 1 px further. Rows by facing, as his idle."""
    out = []
    for f in range(2):
        # down (the target is in front of him, toward the viewer): head bowed, hands brought in to the chest
        g = copy(IDLE["idle_down_0"])
        put(g, 8, 21, ["LCc"])                                   # the hands leave his sides: coat where they hung
        put(g, 20, 21, ["cCc"])
        g[21][7], g[21][23] = "O", "O"
        move(g, 9, 2, 22, 10, 0, 1 + f)                           # head bowed into the collar
        g = tidy(g, (8, 1, 23, 13))
        put(g, 12, 7 + f, ["HhHHhHH", ".HHhHH."])                 # bowed: his hair falls over his eyes
        put(g, 10, 15, ["OSsO", "OsO."])                          # his hands at her/his back, in front of the coat
        put(g, 18, 15, ["OsSO", ".OsO"])
        out.append((f"feed_down_{f}", tidy(g, (6, 1, 25, 23))))
    for f in range(2):
        # up (the target beyond him): head bowed forward, elbows out at both sides
        g = copy(IDLE["idle_up_0"])
        put(g, 8, 21, ["LCc"])
        put(g, 20, 21, ["cCc"])
        g[21][7], g[21][23] = "O", "O"
        move(g, 9, 2, 22, 7, 0, 1 + f)
        g = tidy(g, (8, 1, 23, 12))
        put(g, 5, 13, [".OO", "OLC", ".OO"])                       # elbows lifted out to the sides
        put(g, 24, 13, ["OO.", "CcO", "OO."])
        out.append((f"feed_up_{f}", tidy(g, (4, 1, 28, 23))))
    for f in range(2):
        # right: leaning in, head forward and down, the near arm reaching around the target
        g = copy(IDLE["idle_right_0"])
        put(g, 14, 21, ["C", "C"])                                # the hanging hand is gone (the arm is raised)
        move(g, 9, 2, 21, 10, 1 + f, f)                           # head forward (and down on the bite)
        move(g, 8, 11, 21, 13, 1, 0)                              # shoulders lean in
        g = tidy(g, (7, 1, 25, 15))
        put(g, 13, 13, ["CCCCCCLO", "cccccCSO", "OOOOOOsO", "......O."])   # the sleeve forward, his hand round her back
        out.append((f"feed_right_{f}", tidy(g, (8, 10, 24, 18))))
    return out


# ------------------------------------------------------------------------------------------- Frenzy rim overlay
RIM_LEGEND = {"r": "Crimson 4", "p": "Crimson 5", "Q": "Crimson 2", "R": "Crimson 3"}


def rim_of(g, bright, eyes):
    """The 1 px ring just outside the figure, Crimson 4 (bright) or 2 (dim); the edges facing the top-left light one
    step brighter. `eyes`: Adrian's eye pixels glow (front and side rows only)."""
    out = blank()
    lo, hi = ("r", "p") if bright else ("Q", "R")
    for y in range(W):
        for x in range(W):
            if g[y][x] != ".":
                continue
            below = y + 1 < W and g[y + 1][x] != "."
            right = x + 1 < W and g[y][x + 1] != "."
            others = (y > 0 and g[y - 1][x] != ".") or (x > 0 and g[y][x - 1] != ".")
            if below or right:
                out[y][x] = hi                                  # the upper-left side, toward the light
            elif others:
                out[y][x] = lo
    for x, y in eyes:
        out[y][x] = hi
    return out


def eye_pixels(g, row):
    if row == "up":
        return []
    return [(x, y) for y in range(4, 9) for x in range(W) if g[y][x] == "E"]


def frenzy_rim(kind):
    """Overlay sheets the same layout as adrian_<kind>: rows down, up, right bright, then down, up, right dim."""
    src = IDLE if kind == "idle" else WALK
    n = 4 if kind == "idle" else 6
    out = []
    for bright in (True, False):
        for r in ROWS:
            for f in range(n):
                g = src[f"{kind}_{r}_{f}"]
                out.append((f"frenzy_{kind}_{r}{'' if bright else '_dim'}_{f}", rim_of(g, bright, eye_pixels(g, r))))
    return out


# ------------------------------------------------------------------------------------------- Frenzy bursts
BURST_LEGEND = {"p": "Crimson 5", "r": "Crimson 4", "R": "Crimson 3", "Q": "Crimson 2", "q": "Crimson 1",
                "c": "Night 4", "m": "Night 3"}
BW, BH, FX, FY = 48, 32, 24, 28          # cell; Adrian's feet at (24, 28)


def bblank():
    return [["."] * BW for _ in range(BH)]


def ring(g, rx, ry, ch, gap=0, phase=0):
    """An ellipse on the ground around the feet; `gap` leaves every n-th step out (a broken ring)."""
    steps = max(24, int(rx * 6))
    for i in range(steps):
        if gap and (i + phase) % gap == 0:
            continue
        a = 2 * math.pi * i / steps
        x, y = int(math.floor(FX + rx * math.cos(a) + 0.5)), int(math.floor(FY + ry * math.sin(a) + 0.5))
        if 0 <= x < BW and 0 <= y < BH:
            g[y][x] = ch


def dots(g, pts):
    for x, y, ch in pts:
        g[y][x] = ch
    return g


def frenzy_on():
    """Activation: a bright ring snaps out along the ground and a few sparks lift at his sides (never above his
    head, never wider than 21 px: it never covers an enemy). 4 frames."""
    f0 = bblank(); ring(f0, 5, 1.6, "p"); dots(f0, [(17, 22, "r"), (31, 21, "R"), (15, 25, "Q"), (33, 26, "q"), (24, 31, "c"), (21, 31, "m")])
    f1 = bblank(); ring(f1, 10, 3.0, "r"); ring(f1, 6, 1.8, "Q", gap=3)
    dots(f1, [(14, 18, "p"), (34, 17, "r"), (12, 22, "R"), (36, 23, "Q")])
    f2 = bblank(); ring(f2, 15, 3.4, "R", gap=4); dots(f2, [(13, 13, "r"), (35, 12, "R"), (10, 19, "Q"), (38, 18, "q")])
    f3 = bblank(); ring(f3, 19, 3.6, "Q", gap=2, phase=1); dots(f3, [(12, 9, "R"), (36, 8, "Q"), (9, 16, "q"), (39, 15, "m")])
    return [("frenzy_on_0", f0), ("frenzy_on_1", f1), ("frenzy_on_2", f2), ("frenzy_on_3", f3)]


def frenzy_off():
    """Expiry: the red drains out: dim motes settle from his shoulders to the ground and a dark ring closes in."""
    f0 = bblank(); dots(f0, [(15, 10, "R"), (33, 11, "Q"), (13, 16, "q"), (35, 17, "c"), (17, 21, "m"), (31, 22, "r")]); ring(f0, 12, 3.0, "q", gap=3)
    f1 = bblank(); dots(f1, [(16, 15, "Q"), (32, 16, "q"), (14, 21, "c"), (34, 22, "m")]); ring(f1, 9, 2.4, "m", gap=3, phase=1)
    f2 = bblank(); dots(f2, [(17, 21, "q"), (31, 22, "c"), (15, 26, "m")]); ring(f2, 6, 1.8, "m", gap=2)
    f3 = bblank(); dots(f3, [(19, 27, "m"), (29, 29, "c"), (24, 31, "m")])
    return [("frenzy_off_0", f0), ("frenzy_off_1", f1), ("frenzy_off_2", f2), ("frenzy_off_3", f3)]

"""M14 posture sheets for the Sable quay guard (R19, plan E10). Built on the M13 frames and engine, which stay
unchanged. Lantern in his right hand (front: screen left; back: screen right; side: the near hand), the
truncheon in his left (front: screen right; back: screen left; side: the far hand), as in M13."""
from common import *
import chars3
from chars import side_legs_fn, front_legs_fn, recolour
from engine import front_walk_legs

N = "sable_quay_guard"
LG, IDLE = frames_of(N, "idle")
VIEWS, _ = chars3.quay_guard()
LANT_F, LANT_F_DIM = chars3.G_LANTERN_FRONT, chars3.G_LANTERN_FRONT_DIM
LANT_B = chars3.G_LANTERN_BACK
LANT_S, LANT_S_DIM = chars3.G_LANTERN_SIDE, chars3.G_LANTERN_SIDE_DIM
# Held up to look: the lit lens shows two bright rows.
LANT_F_UP = ["..O..", ".OLO.", "OKKKO", "OKYKO", "OKYKO", "OOOOO"]
LANT_S_UP = ["..O..", ".OLO.", "OKKKO", "OKKYO", "OKKYO", "OOOOO"]
LANT_B_UP = ["..O..", ".OLO.", "OKKKO", "OKKyO", "OKKyO", "OOOOO"]


def dimmed(kind, f):
    return (kind == "idle" and f >= 2) or (kind == "walk" and f in (2, 5))


# ------------------------------------------------------------------------------------------- heads
FRONT_TURN_L = {3: (10, "OssssssswwO"), 4: (10, "OSESSSESswO"), 5: (10, "OSSSsSSsswO"), 6: (10, "OSSsssSsswO")}
FRONT_TURN_R = {3: (10, "OwwsssssssO"), 4: (10, "OwSSESSSESO"), 5: (10, "OwSSSSsSSsO"), 6: (10, "OwSSSsssSsO")}
BACK_TURN_L = {3: (10, "OswwwwwwwwO"), 4: (10, "OSswwwwwwwO"), 5: (9, "OSSSwwwwwwwO")}
BACK_TURN_R = {3: (10, "OwwwwwwwwsO"), 4: (10, "OwwwwwwwsSO"), 5: (10, "OwwwwwwwSSSO")}


def head_rows(g, spec, dy):
    for r, (x, s) in spec.items():
        put(g, x, 2 + r + dy, [s])
    return g


def side_look_back(g, dy):
    """The head turned over the shoulder: the side head mirrored about its own centre column."""
    mirror_rect(g, 10, 2 + dy, 20, 9 + dy)
    return tidy(g, (8, 1 + dy, 22, 10 + dy))


def side_glance_front(g, dy):
    """The head turned toward the viewer: the front head, 3/4 to the right, on the side body."""
    head = ["".join(r[9:22]) for r in IDLE["idle_down_0"][2:10]]
    erase(g, 9, 2 + dy, 21, 9 + dy)
    put(g, 9, 2 + dy, head)
    head_rows(g, FRONT_TURN_R, dy)
    return tidy(g, (8, 1 + dy, 22, 10 + dy))


# ------------------------------------------------------------------------------------------- bodies
def front_bare(g, left=False, right=False, lantern=True):
    """Front view with the hanging lantern (screen left) and/or an arm removed below the shoulder."""
    if lantern:
        erase(g, 2, 23, 8, 29)
        erase(g, 6, 22, 6, 22)
        erase(g, 5, 22, 7, 22)
    if left:
        erase(g, 6, 13, 9, 21)
        for y in range(13, 22):
            g[y][9] = "O"
    if right:
        erase(g, 21, 13, 24, 21)
        for y in range(13, 22):
            g[y][21] = "O"
    return tidy(g, (2, 10, 26, 30))


def back_bare(g, left=False, right=False, lantern=True):
    """Back view: the lantern hangs screen right; `left`/`right` are screen sides."""
    if lantern:
        erase(g, 22, 22, 28, 29)
    if left:
        erase(g, 6, 13, 9, 21)
        for y in range(13, 22):
            g[y][9] = "O"
    if right:
        erase(g, 21, 13, 24, 21)
        for y in range(13, 22):
            g[y][21] = "O"
    return tidy(g, (2, 10, 29, 30))


def side_bare(f=0, legs=None):
    """Side view with no arm and no lantern (the M13 engine's base), legs of walk frame f."""
    return (legs or VIEWS["right"]["legs"])(f, None)


def lean(g, head=1, shoulders=0, dy=0):
    """Leans the side figure forward: the head (rows 2-9) by `head` px, the shoulders (rows 10-13) by
    `shoulders` px; `dy` is the frame's vertical offset."""
    if head:
        move(g, 9, 2 + dy, 22, 9 + dy, head, 0)
    if shoulders:
        move(g, 8, 10 + dy, 22, 13 + dy, shoulders, 0)
    return tidy(g, (7, 1 + dy, 25, 15 + dy))


def spread_legs(g, top=23, left=(8, 15), right=(15, 23)):
    """A wider stance: each leg strip 1 px outward (the shared middle column becomes a gap)."""
    lrows = cut(g, left[0], top, left[1] - 1, 31)
    rrows = cut(g, right[0] + 1, top, right[1], 31)
    g[top - 1][left[1]] = g[top - 1][left[1]]
    for y in range(top, 32):
        g[y][left[1]] = "."
    put(g, left[0] - 1, top, lrows)
    put(g, right[0] + 2, top, rrows)
    return tidy(g, (left[0] - 2, top - 1, right[1] + 2, 31))


# ------------------------------------------------------------------------------------------- arm blocks
# Front, his left (screen right): the truncheon raised beside the head, fist at shoulder height.
F_TRUNCHEON_RAISED = ["....OOO",
                      "....OLO",
                      "....OKO",
                      "....OKO",
                      "....OKO",
                      "...OSSO",
                      "...OSsO",
                      "...OVvO",
                      ".vvOVvO",
                      ".VvOVvO",
                      ".VVVVvO",
                      ".OOOOO."]                       # x20..26, rows 3..14
# Front, his left: the wind-up, the truncheon drawn high over the shoulder.
F_TRUNCHEON_WINDUP = ["OOOOOOOOO..",
                      "LKKKKKKSSO.",
                      "OOOOOOOSsO.",
                      "......OVvO.",
                      "......OVvO.",
                      "......OVvO.",
                      ".....vVVvO.",
                      ".....VVvO..",
                      ".....VvO...",
                      ".....OO...."]                   # x16..26, rows 0..9: the shaft laid back over the cap
# Front, his right (screen left): the lantern arm held out to the side at shoulder height (hand at x3).
F_LANTERN_OUT = ["OOOOOOO",
                 "OSUUUUU",
                 "OsVVVVv",
                 "OOOOOOO"]                            # x2..8, rows 10..13; lantern hangs from x3


def mirror_block(rows):
    return [r[::-1] for r in rows]


# Side: the far hand's truncheon held up in front of the chest (alert, run).
# Side: the far hand's truncheon angled up and forward from a fist at the chest (alert, run).
S_TRUNCHEON_UP = {8: (24, "OO"), 9: (23, "OLO"), 10: (22, "OKO."), 11: (21, "OKO"), 12: (20, "SSO"),
                  13: (20, "SsO"), 14: (20, "OO")}


def put_spec(g, spec, dx=0, dy=0):
    for y, (x, row) in spec.items():
        put(g, x + dx, y + dy, [row])
    return g
# Side: the near arm raised straight forward at chest height (the lantern held up ahead).
S_ARM_FORWARD = {10: (19, "OOO"), 11: (12, "VUUUUUUUUSO"), 12: (12, "vVVVVVVVVsO"), 13: (19, "OOOO")}
# Side: the near arm hanging, a little forward (relaxed patrol).
S_ARM_RELAXED = {11: (12, "UVv"), 12: (12, "UVv"), 13: (12, "UVv"), 14: (13, "UVv"), 15: (13, "UVv"),
                 16: (13, "UVv"), 17: (13, "UVv"), 18: (14, "SS")}


def paint_arm(g, arm, dx=0, dy=0, r0=11, r1=18):
    """swing_arm with a vertical offset."""
    shifted = {y + dy: v for y, v in arm.items()}
    return swing_arm(g, shifted, dx, r0 + dy, r1 + dy)


# ------------------------------------------------------------------------------------------- sheets
def look():
    out = []
    for d in ("down", "up", "right"):
        a, b = copy(IDLE[f"idle_{d}_0"]), copy(IDLE[f"idle_{d}_2"])   # frame 2: the idle's breath (sunk 1 px)
        if d == "down":
            f1, f3 = head_rows(copy(a), FRONT_TURN_L, 0), head_rows(copy(b), FRONT_TURN_R, 1)
        elif d == "up":
            f1 = tidy(head_rows(copy(a), BACK_TURN_L, 0), (8, 2, 22, 10))
            f3 = tidy(head_rows(copy(b), BACK_TURN_R, 1), (8, 3, 22, 11))
        else:
            f1, f3 = side_look_back(copy(a), 0), side_glance_front(copy(b), 1)
        out += [(f"look_{d}_0", a), (f"look_{d}_1", f1), (f"look_{d}_2", b), (f"look_{d}_3", f3)]
    return out


def suspicious():
    """Leaning in toward the noise, the lantern raised to see by. Frame 1: lantern 1 px higher."""
    out = []
    for f in range(2):
        g = front_bare(copy(IDLE["idle_down_0"]), left=True)
        move(g, 9, 2, 21, 9, 0, 1)                         # head lowered 1 px: craning toward the noise
        g = tidy(g, (8, 1, 22, 11))
        put(g, 2, 10 - f, F_LANTERN_OUT)
        put(g, 1, 14 - f, LANT_F_UP)
        out.append((f"suspicious_down_{f}", tidy(g, (0, 8, 10, 22))))
    for f in range(2):
        g = back_bare(copy(IDLE["idle_up_0"]), right=True)
        move(g, 9, 2, 21, 9, 0, 1)
        g = tidy(g, (8, 1, 22, 11))
        put(g, 22, 10 - f, mirror_block(F_LANTERN_OUT))
        put(g, 25, 14 - f, LANT_B_UP)
        out.append((f"suspicious_up_{f}", tidy(g, (20, 8, 31, 22))))
    for f in range(2):
        g = side_bare(0)
        g = lean(g, head=1, shoulders=0)
        paint(g, {y - f: [v] for y, v in S_ARM_FORWARD.items()})
        put(g, 20, 13 - f, LANT_S_UP)
        out.append((f"suspicious_right_{f}", tidy(g, (9, 8, 27, 20))))
    return out


def alert():
    """Combat stance: wider feet, truncheon raised, lantern held low and out. Frame 1 sinks 1 px."""
    out = []
    for f in range(2):
        g = front_bare(copy(IDLE["idle_down_0"]), right=True, lantern=False)
        put(g, 20, 3, F_TRUNCHEON_RAISED)
        g = spread_legs(g)
        if f:
            g = sink(g, 23)
        out.append((f"alert_down_{f}", g))
    for f in range(2):
        g = back_bare(copy(IDLE["idle_up_0"]), left=True, lantern=False)
        put(g, 5, 3, mirror_block(F_TRUNCHEON_RAISED))
        g = spread_legs(g)
        if f:
            g = sink(g, 23)
        out.append((f"alert_up_{f}", g))
    for f in range(2):
        g = side_bare(2)                                   # the stride pose: feet apart
        paint_arm(g, chars3.GUARD_SIDE_ARM)
        put(g, 17, 19, LANT_S)
        put_spec(g, S_TRUNCHEON_UP)
        g = tidy(g, (8, 4, 25, 26))
        if f:
            g = sink(g, 23)
        out.append((f"alert_right_{f}", g))
    return out


def wind_up():
    """The wind-up in every row: the truncheon drawn high over the shoulder, body coiled 1 px."""
    react_lg, react = frames_of(N, "react")
    assert react_lg == LG
    g = front_bare(copy(IDLE["idle_down_0"]), right=True, lantern=False)
    put(g, 16, 1, F_TRUNCHEON_WINDUP)
    down = sink(tidy(g, (14, 0, 27, 14)), 14)
    g = back_bare(copy(IDLE["idle_up_0"]), left=True, lantern=False)
    put(g, 5, 1, mirror_block(F_TRUNCHEON_WINDUP))
    up = sink(tidy(g, (4, 0, 17, 14)), 14)
    return [("wind_up_down", down), ("wind_up_up", up), ("wind_up_right", copy(react["wind_up_right"]))]


# ------------------------------------------------------------------------------------------- gaits
# A lantern on a longer bail, hanging low (patrol).
LANT_F_LOW = ["..O..", "..O.."] + LANT_F[1:]
LANT_F_LOW_DIM = ["..O..", "..O.."] + LANT_F_DIM[1:]
LANT_B_LOW = ["..O..", "..O.."] + LANT_B[1:]
LANT_S_LOW = ["..O..", "..O.."] + LANT_S[1:]
LANT_S_LOW_DIM = ["..O..", "..O.."] + LANT_S_DIM[1:]
PATROL_SWAY = [0, -1, -1, 0, 1, 1]          # the lantern's lazy sway, 1 px
RUN_SWING = [0, -2, -3, 0, 2, 3]            # the near arm pumping
RUN_LIFT = {1: ("R", 3), 2: ("L", 2), 4: ("L", 3), 5: ("R", 2)}


def run_front_legs(left, right, shared, top, hip_rows):
    def legs(f, base):
        if f in (0, 3):
            return copy(base)
        side, n = RUN_LIFT[f]
        return front_walk_legs(base, left, right, shared, top, hip_rows, side, n)
    return legs


def _walk(name, rows):
    """rows: {row: callable(f) -> grid}; frames 0..5 per row."""
    return [(f"{name}_{d}_{f}", rows[d](f)) for d in ("down", "up", "right") for f in range(6)]


def patrol():
    """Relaxed patrol: shorter steps, the lantern low on a long bail, swaying. Colours as the walk."""
    front_legs = front_legs_fn((9, 15), (15, 21), 15, 22, 1)
    side_legs = side_legs_fn(chars3.GUARD_SIDE_UPPER, chars3.GUARD_SIDE_LEG, 12, 22, {"T": "t", "b": "B"},
                             clip_top=22, stride=2, pass_skew=-1, pass_lift=1)

    def down(f):
        g = front_legs(f, chars3.GUARD_FRONT)
        dy = 1 if f in (0, 3) else 0
        if dy:
            g = sink(g, 23)
        return put(g, 4 + PATROL_SWAY[f], 22 + dy, LANT_F_LOW_DIM if dimmed("walk", f) else LANT_F_LOW)

    def up(f):
        g = front_legs(f, chars3.GUARD_BACK)
        dy = 1 if f in (0, 3) else 0
        if dy:
            g = sink(g, 23)
        return put(g, 22 - PATROL_SWAY[f], 22 + dy, LANT_B_LOW)

    def right(f):
        g = side_legs(f, None)
        dx = PATROL_SWAY[f]
        paint_arm(g, chars3.GUARD_SIDE_ARM, dx)
        dy = 1 if f in (0, 3) else 0
        if dy:
            g = sink(g, 23)
        # carried forward of the legs as in the walk, but on the long bail: 2 px lower, swaying
        return put(g, 17 + dx, 19 + dy, LANT_S_LOW_DIM if dimmed("walk", f) else LANT_S_LOW)
    return _walk("patrol", {"down": down, "up": up, "right": right})


def run():
    """The alert gait: leaning in, longer strides and higher knees, the truncheon up, the lantern swinging."""
    front_legs = run_front_legs((9, 15), (15, 21), 15, 22, 1)
    side_legs = side_legs_fn(chars3.GUARD_SIDE_UPPER, chars3.GUARD_SIDE_LEG, 12, 22, {"T": "t", "b": "B"},
                             clip_top=22, stride=4, pass_skew=-3, pass_lift=3)
    fbase = front_bare(copy(chars3.GUARD_FRONT), right=True, lantern=False)
    put(fbase, 20, 3, F_TRUNCHEON_RAISED)
    bbase = back_bare(copy(chars3.GUARD_BACK), left=True, lantern=False)
    put(bbase, 5, 3, mirror_block(F_TRUNCHEON_RAISED))

    def down(f):
        g = front_legs(f, fbase)
        dy = 1 if f in (0, 3) else 0
        if dy:
            g = sink(g, 23)
        return put(g, 4 + PATROL_SWAY[f], 21 + dy, LANT_F_DIM if dimmed("walk", f) else LANT_F)

    def up(f):
        g = front_legs(f, bbase)
        dy = 1 if f in (0, 3) else 0
        if dy:
            g = sink(g, 23)
        return put(g, 22 - PATROL_SWAY[f], 21 + dy, LANT_B)

    def right(f):
        g = side_legs(f, None)
        g = lean(g, head=2, shoulders=1)
        dx = RUN_SWING[f]
        paint_arm(g, chars3.GUARD_SIDE_ARM, dx)
        put_spec(g, S_TRUNCHEON_UP, dx=1)
        g = tidy(g, (6, 4, 27, 26))
        dy = 1 if f in (0, 3) else 0
        if dy:
            g = sink(g, 23)
        return put(g, 17 + dx, 19 + dy, LANT_S_DIM if dimmed("walk", f) else LANT_S)       # after the bob
    return _walk("run", {"down": down, "up": up, "right": right})

"""M14 posture sheets for the Sable hold keeper (R19, plan E10). Built on the M13 frames and engine, which stay
unchanged. The cosh is in his right hand (front: screen left; back: screen right; side: the near hand)."""
from common import *
import chars3
from chars import side_legs_fn, front_legs_fn
from guard import head_rows, mirror_block, paint_arm, put_spec, spread_legs, run_front_legs, _walk

N = "sable_hold_keeper"
LG, IDLE = frames_of(N, "idle")
VIEWS, _ = chars3.hold_keeper()
COSH = ["OKO", "OLO", "OKO", "OOO"]                  # hanging below the fist (M13)

# ------------------------------------------------------------------------------------------- heads
FRONT_TURN_L = {3: (10, "OsSSSSSsHHO"), 4: (10, "OSESSSESsHO"), 5: (10, "OSSSsSSssHO"), 6: (10, "OsHHHHHssHO")}
FRONT_TURN_R = {3: (10, "OHHsSSSSSsO"), 4: (10, "OHSSESSSESO"), 5: (10, "OHSSSSsSSsO"), 6: (10, "OHSsHHHHHsO")}
BACK_TURN_L = {3: (10, "OsHHHHHHHHO"), 4: (10, "OSsHHHHHHHO"), 5: (9, "OSSSHHHHHHHO")}
BACK_TURN_R = {3: (10, "OHHHHHHHHsO"), 4: (10, "OHHHHHHHsSO"), 5: (10, "OHHHHHHHSSSO")}


def side_look_back(g, dy):
    mirror_rect(g, 10, 2 + dy, 20, 9 + dy)
    return tidy(g, (8, 1 + dy, 22, 10 + dy))


def side_glance_front(g, dy):
    head = ["".join(r[9:22]) for r in IDLE["idle_down_0"][2:10]]
    erase(g, 9, 2 + dy, 21, 9 + dy)
    put(g, 9, 2 + dy, head)
    head_rows(g, FRONT_TURN_R, dy)
    return tidy(g, (8, 1 + dy, 22, 10 + dy))


# ------------------------------------------------------------------------------------------- bodies
def front_bare(g, left=False, right=False, cosh=True):
    """Front view; `left` removes his cosh arm (screen left) below the shoulder, `right` the other arm."""
    if cosh or left:
        erase(g, 6, 22, 9, 26)
    if left:
        erase(g, 5, 13, 10, 21)
        for y in range(13, 22):
            g[y][10] = "O"
    if right:
        erase(g, 20, 13, 25, 21)
        for y in range(13, 22):
            g[y][20] = "O"
    return tidy(g, (4, 10, 26, 27))


def back_bare(g, left=False, right=False, cosh=True):
    """Back view; the cosh hangs screen right. `left`/`right` are screen sides."""
    if cosh or right:
        erase(g, 21, 22, 24, 26)
    if left:
        erase(g, 5, 13, 10, 21)
        for y in range(13, 22):
            g[y][10] = "O"
    if right:
        erase(g, 20, 13, 25, 21)
        for y in range(13, 22):
            g[y][20] = "O"
    return tidy(g, (4, 10, 26, 27))


def side_bare(f=0, legs=None):
    return (legs or VIEWS["right"]["legs"])(f, None)


def lean(g, head=1, shoulders=0, dy=0):
    if head:
        move(g, 9, 2 + dy, 22, 9 + dy, head, 0)
    if shoulders:
        move(g, 8, 10 + dy, 22, 13 + dy, shoulders, 0)
    return tidy(g, (7, 1 + dy, 25, 15 + dy))


# ------------------------------------------------------------------------------------------- arm blocks
# Front, screen right as drawn (mirror for his right hand, screen left): the cosh raised beside the head.
F_COSH_RAISED = ["....OOO",
                 "....OLO",
                 "....OKO",
                 "....OKO",
                 "...OSSO",
                 "...OSsO",
                 "...OSsO",
                 "..OXSsO",
                 ".WWOSsO",
                 ".WwOSsO",
                 ".WWwwsO",
                 ".OOOOO."]                            # rows 3..14
# Front: the wind-up, the cosh laid back over the head (as the guard's).
F_COSH_WINDUP = ["OOOOOOOOO..",
                 "LKKKKKKSSO.",
                 "OOOOOOOSsO.",
                 "......OSsO.",
                 "......OSsO.",
                 "......OXsO.",
                 ".....WWWwO.",
                 ".....WWwO..",
                 ".....WwO...",
                 ".....OO...."]                        # rows 1..10
# Front, screen left: the cosh readied, the forearm bent out from the elbow, cosh upright (suspicious).
F_COSH_READY = [".OOO.....",
                ".OLO.....",
                ".OKO.....",
                "OOKOO....",
                "OSSsO....",
                "OSssSSSs.",
                ".OOOOOOOO"]                           # x2..10, rows 13..19 (fist x3..5, elbow x7..9)


def front_hand_off(g, mirrored=False):
    """Removes the cosh hand below the elbow (rows 19-26), keeping the upper arm (front: screen left;
    `mirrored`: back view, screen right)."""
    if mirrored:
        erase(g, 20, 19, 25, 26)
        for y in range(19, 22):
            g[y][20] = "O"
    else:
        erase(g, 5, 19, 10, 26)
        for y in range(19, 22):
            g[y][10] = "O"
    return g


# Side: the near arm brought forward, fist at the waist, cosh upright (suspicious).
S_ARM_READY = {11: (11, "WWWW"), 12: (11, "WWWw"), 13: (11, "WWWw"), 14: (11, "WWWw"), 15: (11, "XXXW"),
               16: (11, "SSSSSSSSSs"), 17: (11, "sSSSSSSSSs"), 18: (11, "OOOOOOOOOO")}
S_COSH_UPRIGHT = {11: (19, "OOO"), 12: (19, "OLO"), 13: (19, "OKO"), 14: (19, "OKO"), 15: (19, "OKO"),
                  16: (21, "O"), 17: (21, "O")}
# Side: the near arm held out at chest height, the cosh angled up and forward from the fist (alert, run).
S_ARM_RAISED = {11: (11, "WWWW"), 12: (11, "WWWWW...OO"), 13: (11, "WWXSSSSSSSSO"), 14: (11, "WwXsssssssSO"),
                15: (19, "OOOO")}
S_COSH_RAISED = {8: (24, "OO"), 9: (23, "OLO"), 10: (22, "OKO"), 11: (21, "OKO"), 12: (20, "OKO")}


# ------------------------------------------------------------------------------------------- sheets
def look():
    out = []
    for d in ("down", "up", "right"):
        a, b = copy(IDLE[f"idle_{d}_0"]), copy(IDLE[f"idle_{d}_2"])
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
    """Head craned toward the noise, the cosh readied. Frame 1: the head and the cosh 1 px further."""
    out = []
    for f in range(2):
        g = front_hand_off(copy(IDLE["idle_down_0"]))
        move(g, 9, 2, 21, 9, 0, 1)
        g = tidy(g, (8, 1, 22, 11))
        put(g, 2, 13, F_COSH_READY)
        g = tidy(g, (1, 11, 11, 27))
        out.append((f"suspicious_down_{f}", sink(g, 24) if f else g))
    for f in range(2):
        g = front_hand_off(copy(IDLE["idle_up_0"]), mirrored=True)
        move(g, 9, 2, 21, 9, 0, 1)
        g = tidy(g, (8, 1, 22, 11))
        put(g, 20, 13, mirror_block(F_COSH_READY))
        g = tidy(g, (19, 11, 30, 27))
        out.append((f"suspicious_up_{f}", sink(g, 23) if f else g))
    for f in range(2):
        g = side_bare(0)
        g = lean(g, head=1 + f, shoulders=1)
        paint(g, {y: [v] for y, v in S_ARM_READY.items()})
        put_spec(g, S_COSH_UPRIGHT, dy=-f)
        out.append((f"suspicious_right_{f}", tidy(g, (9, 8, 25, 20))))
    return out


def alert():
    """Combat stance: feet wide, the cosh raised, the other fist up. Frame 1 sinks 1 px."""
    out = []
    for f in range(2):
        g = front_bare(copy(IDLE["idle_down_0"]), left=True)
        put(g, 4, 3, mirror_block(F_COSH_RAISED))
        g = spread_legs(g, top=26)
        if f:
            g = sink(g, 26)
        out.append((f"alert_down_{f}", g))
    for f in range(2):
        g = back_bare(copy(IDLE["idle_up_0"]), right=True)
        put(g, 20, 3, F_COSH_RAISED)
        g = spread_legs(g, top=23)
        if f:
            g = sink(g, 23)
        out.append((f"alert_up_{f}", g))
    for f in range(2):
        g = side_bare(2)
        put_spec(g, S_ARM_RAISED)
        put_spec(g, S_COSH_RAISED)
        g = tidy(g, (8, 6, 26, 22))
        if f:
            g = sink(g, 23)
        out.append((f"alert_right_{f}", g))
    return out


def wind_up():
    react_lg, react = frames_of(N, "react")
    assert react_lg == LG
    g = front_bare(copy(IDLE["idle_down_0"]), left=True)
    put(g, 5, 1, mirror_block(F_COSH_WINDUP))
    down = sink(tidy(g, (4, 0, 17, 14)), 14)
    g = back_bare(copy(IDLE["idle_up_0"]), right=True)
    put(g, 16, 1, F_COSH_WINDUP)
    up = sink(tidy(g, (14, 0, 27, 14)), 14)
    return [("wind_up_down", down), ("wind_up_up", up), ("wind_up_right", copy(react["wind_up_right"]))]


PATROL_SWING = [0, 0, -1, 0, 0, 1]
COSH_SWAY = [0, -1, -1, 0, 1, 1]
RUN_BOB = [0, -1, 0, 0, -1, 0]           # the raised cosh arm pumps 1 px on the passing frames


def _keeper_side_legs(stride, pass_skew, pass_lift):
    base = side_legs_fn(chars3.KEEPER_SIDE_UPPER, chars3.KEEPER_SIDE_LEG, 10, 22, {"b": "B"}, clip_top=22,
                        stride=stride, pass_skew=pass_skew, pass_lift=pass_lift)

    def legs(f, b):
        g = base(f, b)
        paint(g, {22: [(14, "Aaaa")], 23: [(14, "Aaaa")], 24: [(14, "Aaaz")], 25: [(14, "zzzz")],
                  26: [(14, "OOOO")]})
        for y in range(22, 27):
            g[y][18] = "O"
        return g
    return legs


def patrol():
    """Relaxed: shorter steps, the arm barely swinging, the cosh dangling and swaying."""
    front_bare_down = front_bare(copy(chars3.KEEPER_FRONT))
    front_bare_up = back_bare(copy(chars3.KEEPER_BACK))
    fl = front_legs_fn((9, 15), (15, 21), 15, 26, 0)
    bl = front_legs_fn((9, 15), (15, 21), 15, 22, 1)
    sl = _keeper_side_legs(2, -1, 1)

    def down(f):
        g = fl(f, front_bare_down)
        dy = 1 if f in (0, 3) else 0
        if dy:
            g = sink(g, 24)
        return put(g, 7 + COSH_SWAY[f], 22 + dy, COSH)

    def up(f):
        g = bl(f, front_bare_up)
        dy = 1 if f in (0, 3) else 0
        if dy:
            g = sink(g, 23)
        return put(g, 21 - COSH_SWAY[f], 22 + dy, COSH)

    def right(f):
        g = sl(f, None)
        swing_arm(g, chars3.KEEPER_SIDE_ARM, PATROL_SWING[f], 11, 21)
        if f in (0, 3):
            g = sink(g, 23)
        return g
    return _walk("patrol", {"down": down, "up": up, "right": right})


def run():
    """The alert gait: leaning in, long strides, the cosh raised."""
    fl = run_front_legs((9, 15), (15, 21), 15, 26, 0)
    bl = run_front_legs((9, 15), (15, 21), 15, 22, 1)
    sl = _keeper_side_legs(4, -3, 3)
    fbase = front_bare(copy(chars3.KEEPER_FRONT), left=True)
    put(fbase, 4, 3, mirror_block(F_COSH_RAISED))
    bbase = back_bare(copy(chars3.KEEPER_BACK), right=True)
    put(bbase, 20, 3, F_COSH_RAISED)

    def down(f):
        g = fl(f, fbase)
        return sink(g, 24) if f in (0, 3) else g

    def up(f):
        g = bl(f, bbase)
        return sink(g, 23) if f in (0, 3) else g

    def right(f):
        g = sl(f, None)
        g = lean(g, head=2, shoulders=1)
        bob = RUN_BOB[f]
        put_spec(g, S_ARM_RAISED, dx=1, dy=bob)
        put_spec(g, S_COSH_RAISED, dx=1, dy=bob)
        g = tidy(g, (6, 4, 27, 24))
        return sink(g, 23) if f in (0, 3) else g
    return _walk("run", {"down": down, "up": up, "right": right})

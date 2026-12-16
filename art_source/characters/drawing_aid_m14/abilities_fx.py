"""M14 addendum (plan §4A, E12, E13): Predatory Grasp (tendril, claw, bind), Blood Bolt (projectile, impact), the
enemies' interrupted flinch, and the six ability icons. Small sprites are written pixel by pixel; the tendril segment
is a sampled sine so it tiles seamlessly."""
import math
from common import *
import guard
import keeper

FX_LEGEND = {"O": "Night 1", "E": "Night 2", "m": "Night 3", "c": "Night 4", "C": "Night 5", "L": "Night 6",
             "q": "Crimson 1", "Q": "Crimson 2", "R": "Crimson 3", "r": "Crimson 4", "p": "Crimson 5"}
_ = "................"


def g16(rows, h=16):
    rows = rows + [_] * (h - len(rows))
    assert len(rows) == h and all(len(r) == 16 for r in rows), [len(r) for r in rows]
    return [list(r) for r in rows]


# ------------------------------------------------------------------------------------------- Grasp
def tendril():
    """The tiling segment: two intertwined strands, Night 1-3 with Night 5 glints on the crests and a Crimson 1-3
    vein that travels along it. Seamless left to right (period 16 px). 3 frames: the writhe, a loop."""
    out = []
    for f, phase in enumerate((0, 5, 11)):
        g = [["."] * 16 for _ in range(16)]
        for x in range(16):
            t = 2 * math.pi * (x + phase) / 16
            ya = int(math.floor(7.5 + 2.2 * math.sin(t) + 0.5))
            yb = int(math.floor(7.5 - 2.2 * math.sin(t + 0.9) + 0.5))
            front_a = math.cos(t) > 0                      # which strand passes in front, by half-turn
            for y, top, bottom in (((yb, "O", "E") if front_a else (ya, "m", "E")),
                                   ((ya, "m", "E") if front_a else (yb, "O", "E"))):
                g[y][x] = top
                g[y + 1][x] = bottom
            if math.sin(t) > 0.85:
                g[ya][x] = "C"                             # the crest of the near strand catches light
            v = (x + phase) % 8
            if v == 0:
                g[ya + 1][x] = "R"
            elif v in (1, 7):
                g[ya + 1][x] = "Q"
            elif v in (2, 6):
                g[ya + 1][x] = "q"
        out.append((f"grasp_tendril_{f}", g))
    return out


CLAW = [
    ("grasp_claw_0", g16([_, _, _, _,
                          "................",
                          "......cCC.......",
                          "mmEEmEEmCCc.....",
                          "EEqQQRRrrpRc....",
                          "OEEqQQRRrRc.....",
                          ".OOEEmmEEc......",
                          "....OOOO........"])),
    ("grasp_claw_1", g16([_, _,
                          "..........cC....",
                          "........cCc.....",
                          ".......cCm......",
                          ".....cCmE.......",
                          "mmEEmEmE...cCC..",
                          "EEqQQRRrprrRRc..",
                          "OEEqQQRmE.......",
                          ".OOEEmEmc.......",
                          "......Om.c......",
                          "........Omc.....",
                          "..........Oc...."])),
    ("grasp_claw_2", g16([_, _, _, _,
                          "........cCC.....",
                          "......cCmEcC....",
                          "mmEEmEEmE..Cc...",
                          "EEqQQRRrpR..R...",
                          "OEEqQQRmE..Rc...",
                          ".OOEEmEmc.cm....",
                          "......OOmmO....."])),
]


def bind():
    """Coils round a grasped enemy (an overlay on its 32x32 figure, feet on row 31): a waist band and a knee band
    joined by a strand. 0 coiling in from both sides (the vein bright as it grips), 1 closed, 2 tightened 1 px. Thin bands
    with gaps, so the figure stays readable."""
    out = []
    for f in range(3):
        g = blank()
        tight = 1 if f == 2 else 0
        for (cy, rx, ry) in ((17.0, 9.5 - tight, 1.6), (24.5, 6.5 - tight, 1.2)):
            for x in range(W):
                d = (x + 0.5 - 15.5) / rx
                if abs(d) > 1 or (f == 0 and abs(d) < 0.4):     # frame 0: coiling in from both sides
                    continue
                y = int(math.floor(cy + ry * math.sqrt(1 - d * d) + 0.5))
                g[y][x] = "C" if abs(d) > 0.75 else ("m" if x % 3 else "c")
                vein = ("R" if x % 8 == 1 else "Q") if f == 0 else ("Q" if f == 1 else "R")
                g[y + 1][x] = vein if x % 4 == 1 else "E"                      # the vein flares as it grips
                g[y + 2][x] = "O" if g[y + 2][x] == "." else g[y + 2][x]
        # the strand winding from the waist band down round to the knee band
        for i, (x, y) in enumerate(((24, 20), (23, 21), (21, 22), (19, 23))):
            if f > 0:
                g[y][x - tight] = "m"
                g[y + 1][x - tight] = "E"
        out.append((f"grasp_bind_{f}", g))
    return out


# ------------------------------------------------------------------------------------------- Blood Bolt
def bolt():
    """The projectile, pointing right (rotate it to the flight direction; effects may rotate, Art Bible §2):
    a crimson shard with a shimmering Crimson 5 core and a writhing dark tail. Centre at (11, 8). 4 frames, a loop."""
    head = {6: (11, "R"), 7: (10, "RrR"), 8: (9, "RrprR"), 9: (10, "RrR"), 10: (11, "R")}
    cores = [((11, 8), (12, 8)), ((11, 7), (12, 8)), ((11, 8), (11, 9)), ((12, 7), (11, 8))]
    tails = [
        [(8, 8, "Q"), (7, 8, "Q"), (6, 7, "q"), (5, 8, "q"), (4, 9, "E"), (3, 8, "m"), (7, 9, "q")],
        [(8, 8, "Q"), (7, 7, "Q"), (6, 8, "q"), (5, 9, "q"), (4, 8, "E"), (2, 8, "m"), (7, 8, "q")],
        [(8, 8, "Q"), (7, 8, "Q"), (6, 9, "q"), (5, 8, "q"), (4, 7, "E"), (3, 7, "m"), (7, 7, "q")],
        [(8, 8, "Q"), (7, 9, "Q"), (6, 8, "q"), (5, 7, "q"), (4, 8, "E"), (2, 9, "m"), (6, 9, "q")],
    ]
    out = []
    for f in range(4):
        g = [["."] * 16 for _ in range(16)]
        for y, (x, s) in head.items():
            put(g, x, y, [s])
        for x, y in cores[f]:
            g[y][x] = "p"
        for x, y, ch in tails[f]:
            g[y][x] = ch
        out.append((f"blood_bolt_{f}", g))
    return out


IMPACT = [
    ("blood_bolt_impact_0", g16([_, _, _, _, _,
                                 ".....m..........",
                                 "........R.......",
                                 ".......QrqQ.....",
                                 "......RrprR.....",
                                 ".......qrQ......",
                                 "........R....c..",
                                 _])),
    ("blood_bolt_impact_1", g16([_, _, _, _,
                                 "........r.......",
                                 "......Q...Q.....",
                                 _,
                                 ".....R..R..r....",
                                 _,
                                 "......Q...Q.....",
                                 "........R.......",
                                 _])),
    ("blood_bolt_impact_2", g16([_, _, _,
                                 "........Q.......",
                                 ".....c......q...",
                                 _, _,
                                 "...Q.........Q..",
                                 _, _,
                                 "....q......c....",
                                 _,
                                 "........Q.......",
                                 _])),
    ("blood_bolt_impact_3", g16([_, _,
                                 "........m.......",
                                 _, _, _,
                                 "..q.............",
                                 "..............m.",
                                 _, _, _, _, _,
                                 "..........q.....",
                                 _])),
]


# ------------------------------------------------------------------------------------------- interrupted flinch
G_FLUNG_L = {13: (6, "OUVvO"), 14: (5, "OUVvO"), 15: (4, "OUVvO"), 16: (3, "OSsVO"), 17: (3, "OsSO"), 18: (4, "OO")}
G_FLUNG_R = {13: (21, "OvVUO"), 14: (22, "OvVUO"), 15: (23, "OvVUO"), 16: (24, "OVsSO"), 17: (25, "OSsO"), 18: (26, "OO")}
K_FLUNG_L = {13: (6, "OWWwO"), 14: (5, "OXXWO"), 15: (4, "OSSsO"), 16: (3, "OSSsO"), 17: (3, "OsSO"), 18: (4, "OO")}
K_FLUNG_R = {13: (21, "OwWWO"), 14: (22, "OWXXO"), 15: (23, "OsSSO"), 16: (24, "OsSSO"), 17: (25, "OSsO"), 18: (26, "OO")}
G_SIDE_BACK = {12: (8, "OVv"), 13: (7, "OVvO"), 14: (7, "OVvO"), 15: (6, "OSsO"), 16: (6, "OO")}
K_SIDE_BACK = {12: (8, "OWw"), 13: (7, "OXWO"), 14: (6, "OSsO"), 15: (5, "OSsO"), 16: (5, "OO")}


def _spec(g, spec):
    for y, (x, s) in spec.items():
        put(g, x, y, [s])
    return g


def interrupted(who):
    """The hit/interrupted flinch (the Bolt or Grasp breaking a wind-up): 0 the jolt, head snapped aside, arms flung
    wide (side: leaning back, the near arm thrown behind); 1 recovering, head still turned. 2 frames per row."""
    m = guard if who == "guard" else keeper
    idle = m.IDLE
    flung = (G_FLUNG_L, G_FLUNG_R) if who == "guard" else (K_FLUNG_L, K_FLUNG_R)
    out = []
    # down
    g = m.front_bare(copy(idle["idle_down_0"]), left=True, right=True) if who == "guard" else \
        m.front_bare(copy(idle["idle_down_0"]), left=True, right=True)
    _spec(g, flung[0]); _spec(g, flung[1])
    if who == "guard":
        put(g, 2, 18, guard.LANT_F)
    else:
        put(g, 3, 18, keeper.COSH)
    m.head_rows(g, m.FRONT_TURN_L, 0) if hasattr(m, "head_rows") else guard.head_rows(g, m.FRONT_TURN_L, 0)
    out.append(("interrupted_down_0", tidy(g, (0, 10, 31, 26))))
    out.append(("interrupted_down_1", guard.head_rows(copy(idle["idle_down_0"]), m.FRONT_TURN_L, 0)))
    # up (mirror roles: the weapon hand is screen right)
    g = m.back_bare(copy(idle["idle_up_0"]), left=True, right=True)
    _spec(g, flung[0]); _spec(g, flung[1])
    if who == "guard":
        put(g, 25, 18, guard.LANT_B)
    else:
        put(g, 26, 18, keeper.COSH)
    g = tidy(guard.head_rows(g, m.BACK_TURN_L, 0), (0, 2, 31, 26))
    out.append(("interrupted_up_0", g))
    out.append(("interrupted_up_1", tidy(guard.head_rows(copy(idle["idle_up_0"]), m.BACK_TURN_L, 0), (8, 2, 22, 10))))
    # right: leaning back, the near arm thrown behind
    g = m.side_bare(0)
    move(g, 9, 2, 22, 9, -2, 0)
    move(g, 8, 10, 22, 13, -1, 0)
    g = tidy(g, (5, 1, 24, 15))
    _spec(g, G_SIDE_BACK if who == "guard" else K_SIDE_BACK)
    if who == "guard":
        put(g, 5, 16, guard.LANT_S)
    else:
        put(g, 5, 16, keeper.COSH)
    out.append(("interrupted_right_0", tidy(g, (2, 10, 24, 24))))
    g = copy(idle["idle_right_0"])
    move(g, 9, 2, 22, 9, -1, 0)
    out.append(("interrupted_right_1", tidy(g, (7, 1, 23, 11))))
    return out


# ------------------------------------------------------------------------------------------- icons
ICON_LEGEND = {"O": "Night 1", "E": "Night 2", "m": "Night 3", "c": "Night 4", "C": "Night 5", "L": "Night 6",
               "n": "Night 7", "w": "Bone 1", "W": "Bone 2", "X": "Bone 3", "q": "Crimson 1", "Q": "Crimson 2",
               "R": "Crimson 3", "r": "Crimson 4", "p": "Crimson 5", "k": "Stone 1", "s": "Stone 2", "G": "Stone 3",
               "g": "Stone 4"}
ICONS = [
    ("icon_feed", [_, _,
                   "...OOOOOOOOOO...",
                   "..ORRRRRRRRRRO..",
                   "..OQOWXOOXWOQO..",
                   "...OOWXOOXWOO...",
                   "....OWXOOXWO....",
                   ".....OXOOXO.....",
                   ".....OXOOXO.....",
                   "......O..O......",
                   _,
                   ".......OO.......",
                   "......ORpO......",
                   "......OrRO......",
                   ".......OO.......",
                   _]),
    ("icon_veil", [_,
                   "..........OOO...",
                   ".........OLLLO..",
                   ".........OLnLO..",
                   "........OOLLLOO.",
                   "......C.OCLLLCCO",
                   "....C..CCLRrLCCO",
                   "..C..C.CCLrRLCCO",
                   "c...C..CCCLLCCO.",
                   "..c...C.CCC.CCO.",
                   ".....c..c.C.c...",
                   "...c....C....c..",
                   _, _, _, _]),
    ("icon_bolt", [_, _, _,
                   "...........O....",
                   "..........ORO...",
                   ".........ORrRO..",
                   ".qQQQRRROrppRO..",
                   "..qqQQRRORprrRO.",
                   ".........ORrRO..",
                   "..........ORO...",
                   "...........O....",
                   _, _, _, _, _]),
    ("icon_senses", [_, _, _, _,
                     ".....OOOOOO.....",
                     "...OOwWWWWwOO...",
                     "..OwWWORrOWWwO..",
                     ".OWWWORppROWWWO.",
                     "..OwWWORrOWWwO..",
                     "...OOwWWWWwOO...",
                     ".....OOOOOO.....",
                     _, _, _, _, _]),
    ("icon_frenzy", [_,
                     "..........Q..Q..",
                     ".........Rr.Rr.Q",
                     "........Rr.Rr.Rr",
                     ".......Rp.Rp.Rp.",
                     "......Rp.Rp.Rp..",
                     ".....rp.rp.rp...",
                     "....rp.rp.rp....",
                     "...rR.rR.rR.....",
                     "..rR.rR.rR......",
                     ".QR.QR.QR.......",
                     ".Q..Q..Q........",
                     _, _, _, _]),
    ("icon_grasp", [_,
                    "...........n..n.",
                    "..........nC.nC.",
                    "........n.CL.CL.",
                    ".........CLLCL..",
                    "........CLrLL...",
                    ".......CLrpL....",
                    "......CLrpL.....",
                    ".....CLrpL......",
                    "....CLrpL.......",
                    "...CLrpL........",
                    "..CLrpL.........",
                    ".OLRrL..........",
                    ".OOLL...........",
                    _, _]),
]
GREY = {"O": "O", "E": "k", "m": "k", "c": "k", "C": "s", "L": "s", "n": "G", "w": "G", "W": "G", "X": "g",
        "q": "k", "Q": "s", "R": "s", "r": "G", "p": "G", "k": "k", "s": "s", "G": "G", "g": "g"}


def icons():
    """Row 0 the six icons; row 1 the same greyed (Stone/Night: the 'unavailable' look, no blending needed).
    Order: feed, veil, bolt, senses, frenzy, grasp."""
    normal = [(n, g16([r.ljust(16, ".") for r in rows])) for n, rows in ICONS]
    grey = [(n + "_off", [[GREY[c] if c != "." else "." for c in r] for r in g]) for n, g in normal]
    return normal + grey

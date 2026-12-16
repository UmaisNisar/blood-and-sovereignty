"""The Factor, Anselm Wyck (M14 identity pass). Costume as the M13 design note (dove-grey frock coat, charcoal
waistcoat with pewter buttons, half-moon spectacles, brass watch chain, cooled skin). Silhouette: tall and narrow,
sloped shoulders over a frock coat that flares like a bell; hands clasped behind his back (front: no arms hanging,
so a thin column; back: the clasped hands; side: the neck craned forward, peering, the hand behind him). He never
swings his arms. Signature: the spectacles' glint (Bone 3). Gesture (Narrative Bible §3A): he lifts the spectacles and sets them down.
Startle: the hands fly out from behind his back and he rears up."""
from idkit import *

LEGEND = {
    "O": "Night 1", "E": "Night 2", "H": "Wood 1", "h": "Wood 2", "g": "Stone 4",
    "S": "Vampire skin 1", "s": "Vampire skin 2", "z": "Vampire skin 3", "P": "Sable pewter",
    "L": "Stone 5", "C": "Stone 4", "c": "Stone 3", "V": "Sable charcoal", "v": "Stone 2",
    "W": "Bone 2", "w": "Bone 1", "y": "Candle 3", "T": "Stone 2", "t": "Stone 1", "K": "Night 3", "k": "Stone 3",
    "G": "Bone 3",
}
LEGS = {27: "OOTTtOTTtOO", 28: "OTTtOTTtO", 29: "OkKKOkKKO", 30: "OkKKKOkKKKO", 31: "OOOO.OOOO"}
HEAD = {
    1: "OOOOOOO", 2: "OhhHHHHHO", 3: "OgHHHHHgO", 4: "OgSzSzSgO", 5: "OSSESESsO", 6: "OSGPsPPsO",
    7: "OSSSzSssO", 8: "OsSSzzssO", 9: "OsSSSsO",
}
FRONT = build({**HEAD, **{
    10: "OOWwsWWOO",
    11: "OLCWWWWWCcO",
    12: "OLCCVWWWvCccO",
    13: "OLCCVVWVvCccO",
    14: "OLCCVVPVvCccO",
    15: "OLCCVVVVvCccO",
    16: "OLCCVyPVvCccO",
    17: "OLCCVVyyvCccO",
    18: "OLCCVVPVvCccO",
    19: "OLCCLVVVLCccO",
    20: "OLCCCCcCCCccO",
    21: "OLCCCCcCCCccO",
    22: "OLCCCCCcCCCCccO",
    23: "OLCCCCCcCCCCccO",
    24: "OLCCCCCCcCCCCcccO",
    25: "OLCCCCCCcCCCCcccO",
    26: "OcccccccccccccccO",
}, **LEGS})
BACK = build({**{
    1: "OOOOOOO", 2: "OhhHHHHHO", 3: "OgHhHHHgO", 4: "OgHHHHHgO", 5: "OgHHHHHgO", 6: "OsHHHHHsO",
    7: "OSHHHHHsO", 8: "OsSSSSssO", 9: "OsSSSsO",
    10: "OOWWWWWOO",
    11: "OLCCCCCCCcO",
    12: "OLCCCCcCCCccO",
    13: "OLCCCCcCCCccO", 14: "OLCCCCcCCCccO", 15: "OLCCCCcCCCccO", 16: "OLCCCCcCCCccO",
    17: "OLCCCCcCCCccO",
    18: "OLCCCPcPCCccO",
    19: "OLCCSSsSzCccO",
    20: "OLCCwSOswCccO",
    21: "OLCCCCcCCCccO",
    22: "OLCCCCCOCCCCccO",
    23: "OLCCCCCOCCCCccO",
    24: "OLCCCCCCOCCCCcccO",
    25: "OLCCCCCCOCCCCcccO",
    26: "OcccccccOcccccccO",
}, **LEGS})
SIDE_UPPER = build({
    1: (15, "OOOOO"),
    2: (14, "OhhHHHO"),
    3: (14, "OhHHHHHO"),
    4: (14, "OHHgHSSO"),
    5: (14, "OHHzSESO"),
    6: (14, "OHHsSPGSO"),
    7: (14, "OHSSSSsO"),
    8: (14, "OsSSSzsO"),
    9: (14, "OsSSsO"),
    10: (10, "OOcCCWWWO"),
    11: (10, "OcCCCCLWO"),
    12: (10, "OcCCCCLVO"),
    13: (10, "OcCCCCLPO"),
    14: (10, "OcCCCCLVO"),
    15: (10, "OcCCCCLyO"),
    16: (10, "OcCCCCLPO"),
    17: (10, "OcCCCCCLO"),
    18: (10, "OcCCCCCLO"),
    19: (10, "OcCCCCCLO"),
    20: (9, "OccCCCCCCO"),
    21: (9, "OccCCCCCCO"),
    22: (8, "OcccCCCCCCO"),
    23: (7, "OcccCCCCCCCO"),
    24: (7, "OcccCCCCCCCO"),
    25: (7, "OcccCCCCCCCO"),
    26: (7, "OOcccccccccO"),
    27: (10, "OOOOOOOOO"),
})
shift(SIDE_UPPER, 13, 0, 23, 9, 1, 0)                      # pass 2: craned further forward
put(SIDE_UPPER, 13, 9, ["OOs"])
outline(SIDE_UPPER, (11, 0, 25, 11))
SIDE_LEG = ["OTTtO", "OTTtO", "OKKKkO", "OKKKKkO", "OOOOOOO"]
# The near arm: down from the shoulder, the forearm bent back, the hand at the small of his back, just behind it.
SIDE_ARM = {11: (13, "LCc"), 12: (13, "LCc"), 13: (13, "LCc"), 14: (13, "LCc"), 15: (12, "LCCc"),
            16: (11, "LCCc"), 17: (9, "OwwCc"), 18: (8, "OSsw"), 19: (8, "OOO")}


def views():
    side_legs = side_legs_fn(SIDE_UPPER, SIDE_LEG, 11, 27, {"T": "t"}, clip_top=27)

    def side_dress(g, kind, f):
        for y, (x, s) in SIDE_ARM.items():
            put(g, x, y, [s])
        return g

    legs = front_legs_fn((10, 15), (15, 20), 15, 27, 1)
    return {
        "down": dict(base=FRONT, sink=13, hip=27, legs=legs),
        "up": dict(base=BACK, sink=13, hip=27, legs=legs),
        "right": dict(base=side_legs(0, None), sink=13, hip=27, legs=side_legs, dress=side_dress),
    }


def idle_character(frames):
    """Frames 2-3: he peers. Front: the glint crosses to the other lens and the watch chain sways; side: the head
    cranes 1 px further forward; back: the clasped fingers shift."""
    out = []
    for n, g in frames:
        g = copy(g)
        d, f = n.split("_")[1], int(n.split("_")[2])
        if f >= 2:
            if d == "down":
                swap(g, {"G": "P"}, (11, 6, 20, 8))
                for x in range(16, 20):
                    if g[7][x] == "P" and g[7][x + 1] == "P":
                        g[7][x + 1] = "G"
                        break
                swap(g, {"y": "V"}, (12, 14, 19, 19))
                g[18][14] = "y"
                g[18][15] = "y"
            elif d == "right":
                shift(g, 14, 0, 23, 9, 1, 0)
                outline(g, (12, 0, 24, 11))
            elif d == "up":
                swap(g, {"z": "S"}, (12, 19, 20, 21))
        out.append((n, g))
    return out


def _specs_off(g, row, xs):
    for x in xs:
        if g[row][x] in "PG":
            g[row][x] = "S"
    return g


def gesture():
    """His signature (Narrative Bible §3A): he lifts the half-moon spectacles he doesn't need and sets them down on the
    page. Front and side: a hand leaves his back for his face (1), lifts the spectacles off and holds them before his
    chest (2), lays them down low as on a desk (3), puts them back on (4), and the hand goes back behind him (5). Back:
    the elbow comes out and the head bows to the page."""
    v = views()
    frames = []
    base_d = copy(v["down"]["base"])
    seq = [copy(base_d) for _ in range(6)]
    for k in (1, 4):                                                              # the hand at the spectacles
        put(seq[k], 9, 6, ["OSs", "OwC", "OLC", "OLC", "OLC"])
    put(seq[2], 9, 11, ["OLC", "OwSPGPO", ".OOOOO"]); _specs_off(seq[2], 6, range(12, 19))
    put(seq[3], 9, 14, ["OLC", "OwSPGPO", ".OOOOO"]); _specs_off(seq[3], 6, range(12, 19))
    swap(seq[3], {"E": "z"}, (12, 5, 18, 5))                                     # eyes lowered to the page
    for i, g in enumerate(seq):
        outline(g)
        frames.append((f"gesture_down_{i}", g))
    base_u = copy(v["up"]["base"])
    seq = [copy(base_u) for _ in range(6)]
    for k in (1, 2, 3, 4):
        put(seq[k], 9, 12 if k in (1, 4) else 14, ["OC", "OCC", "OCC"])
        put(seq[k], 12, 19, ["CC", "CC"])
    for k in (2, 3):
        shift(seq[k], 11, 1, 19, 9, 0, 1)                                       # head bowed to the page
        put(seq[k], 12, 10, ["WWWWW"])
    for i, g in enumerate(seq):
        outline(g)
        frames.append((f"gesture_up_{i}", g))
    side = make_sheets(v, LEGEND)[0][8][1]
    seq = []
    for k in range(6):
        g = copy(side)
        if k:
            erase(g, 8, 17, 9, 19); put(g, 10, 17, ["Cc"])
        if k in (1, 4):
            put(g, 14, 12, ["LCc"]); put(g, 16, 10, ["Cc", "Cc"]); put(g, 18, 7, ["Sw", "OO"])
        if k in (2, 3):
            _specs_off(g, 6, range(17, 24))
            y = 12 if k == 2 else 15
            put(g, 14, y - 1, ["LCc"]); put(g, 16, y, ["wSPGO", "OOOO"])
        outline(g)
        seq.append(g)
    frames += [(f"gesture_right_{i}", g) for i, g in enumerate(seq)]
    return frames


def startle():
    """0: he rears up 1 px, the hands flung out from behind his back to shoulder height, eyes wide; 1: the hands
    pulled to his chest, head drawn back into the collar; 2: composing himself, the hands going back."""
    v = views()
    frames = []
    for d in ROWS:
        base = copy(v[d]["base"]) if d != "right" else make_sheets(v, LEGEND)[0][8][1]
        seq = [copy(base) for _ in range(3)]
        g = seq[0]
        shift(g, 0, 0, W - 1, 26, 0, -1)
        if d == "down":
            swap(g, {"z": "w"}, (11, 3, 20, 3))
            put(g, 6, 11, ["OSSL", "OwCC", ".OO"]); put(g, 21, 11, ["cSSO", "ccwO", ".OO"])
        elif d == "up":
            put(g, 12, 18, ["CCCcCCc"]); put(g, 12, 19, ["CCPcPCc"])
            put(g, 6, 11, ["OSSL", "OwCC", ".OO"]); put(g, 21, 11, ["cSSO", "cczO", ".OO"])
        else:
            erase(g, 8, 16, 9, 18); put(g, 10, 16, ["Cc"]); put(g, 18, 10, ["OSO", "OwLO"]); put(g, 17, 12, ["Cc"])
            g[3][19] = "w"
        g = seq[1]
        if d == "down":
            shift(g, 0, 0, W - 1, 9, 0, 1)
            put(g, 11, 10, ["OWWWWWWWO"[:9]])
            put(g, 11, 13, ["OwSO", "OOO"]); put(g, 17, 13, ["OSwO", ".OOO"])
            swap(g, {"z": "w"}, (11, 4, 20, 4))
        elif d == "up":
            shift(g, 0, 0, W - 1, 9, 0, 1)
            put(g, 12, 19, ["CCCcCCc", "CCCcCCc"])
            put(g, 9, 13, ["OCC"]); put(g, 19, 13, ["CcO"])
        else:
            shift(g, 13, 0, 24, 9, -1, 0)
            erase(g, 8, 16, 9, 18); put(g, 10, 16, ["Cc"]); put(g, 16, 13, ["OSO", "OwO"])
        for g in seq:
            outline(g)
        frames += [(f"startle_{d}_{i}", g) for i, g in enumerate(seq)]
    return frames


def sheets():
    idle, walk = make_sheets(views(), LEGEND)
    sh = {"idle": (idle_character(idle), 4), "walk": (walk, 6), "gesture": (gesture(), 6), "startle": (startle(), 3)}
    # Pass 2: tall, thin and stooped. Front and back: head, shoulders and chest drawn in 1 px each side (a 7 px head
    # over 11 px of shoulder); the skirt widened in two steps so the hem flares to 21 px. Profile: the head cranes
    # 1 px further (SIDE_UPPER) and the tails flare back.
    return reshape(sh, narrow=(12, 18, 0, 20), widen=[(10, 20, 23, 26), (9, 21, 25, 26)])

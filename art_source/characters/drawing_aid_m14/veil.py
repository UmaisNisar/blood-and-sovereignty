"""M14 Blood Veil frames for Adrian (plan E1): dissolve, reform, and the mist puff. Drawn on Adrian's approved
idle frame 0 per row, which stays unchanged. Deterministic: every 'random' choice is an integer hash of the
pixel position and a fixed seed, so a re-run writes the same maps.

Look (Art Bible §1 'red is a signal', §8.3, Q-37): crimson-black mist, mostly Night 1-3 with Night 4-6 wisps on
its upper edges so it reads on dark floors, and a small Crimson 1-3 core (one Crimson 4 heart pixel). No gore,
no drops, no blood on the ground: a supernatural vapour."""
from common import *

LG_ADRIAN, ADRIAN = frames_of("adrian", "idle")
LEGEND = dict(LG_ADRIAN)
LEGEND.update({"m": "Night 3", "q": "Crimson 1", "Q": "Crimson 2"})
ROWS = ("down", "up", "right")

DARK = set("OEHKT")          # Night 1-2, Wood 1, Stone 1-2
MID = set("chRsB")           # Night 4, Wood 2-3, Crimson 3, vampire skin 3
LIGHT = set("CLbSWwr")       # Night 5-6, Wood 4, vampire skin 2, Bone, Crimson 4


def h(x, y, seed):
    """A deterministic hash in [0, 1)."""
    v = (x * 374761393 + y * 668265263 + seed * 2147483647) & 0xFFFFFFFF
    v = ((v ^ (v >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((v ^ (v >> 16)) & 0xFFFF) / 65536.0


def hc(x, y, seed):
    """Clumped noise: mostly 2x2 blocks, so mist breaks in tufts rather than single-pixel static."""
    return 0.7 * h(x // 2, y // 2, seed) + 0.3 * h(x, y, seed + 1)


def mist_of(ch, x, y, seed):
    """The mist colour a body pixel turns into: mostly Night 1-3, a few Night 4-5 wisps from the light parts."""
    n = hc(x, y, seed + 7)
    if ch in DARK:
        return "O" if n < 0.55 else "E"
    if ch in MID:
        return "E" if n < 0.5 else "m"
    return "m" if n < 0.6 else ("c" if n < 0.9 else "C")


def body_pixels(g):
    return [(x, y, g[y][x]) for y in range(W) for x in range(W) if g[y][x] != "."]


def edge(g, x, y):
    return any(not (0 <= x + dx < W and 0 <= y + dy < W) or g[y + dy][x + dx] == "."
               for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))


# The travel cloud: overlapping puffs, a billow rather than a puddle. (centre x, centre y, radius)
PUFFS = [(10.5, 27.0, 4.2), (15.5, 25.0, 5.6), (20.5, 27.2, 4.0), (13.0, 21.6, 3.2), (18.2, 22.4, 2.8)]
GLOW = (15.5, 24.0)
# A curling strand through the billow (left puff into the big one) and one over the right puff.
SWIRL = [(8, 26), (9, 25), (10, 25), (11, 26), (12, 27), (13, 27), (14, 28), (19, 21), (20, 21), (21, 22),
         (22, 25), (21, 26), (19, 28), (18, 28)]          # the crimson glow hangs in the upper middle, 5 px clear of the ground


def cloud(seed, reveal=1.0, trail=0):
    """The mist cloud Adrian travels as. Lit on its upper-left edges (Night 4-5), dark underneath (Night 1),
    a small crimson glow inside, well above the ground, so it never reads as a pool. `reveal` < 1 shows part
    of it, bottom rows first. `trail` leans its top back (side row)."""
    g = blank()
    for y in range(14, W):
        for x in range(W):
            lean = trail * max(0, 25 - y) // 3
            inside = None
            for px, py, r in PUFFS:
                d = (((x + 0.5 + lean - px) ** 2 + (y + 0.5 - py) ** 2) ** 0.5) / r
                inside = d if inside is None else min(inside, d)
            if inside > 1.0 + 0.18 * (h(x, y, seed) - 0.5) * 2:
                continue
            order = 0.5 * (1 - (y - 17) / 14.0) + 0.5 * hc(x, y, seed + 3)
            if order > reveal:
                continue
            gx, gy = (x + 0.5 + lean - GLOW[0]) / 3.6, (y + 0.5 - GLOW[1]) / 2.6
            gd = (gx * gx + gy * gy) ** 0.5
            n = hc(x, y, seed + 1)
            if gd < 0.45:
                ch = "Q"
            elif gd < 0.8:
                ch = "q" if n < 0.7 else "Q"
            elif gd < 1.05 and n < 0.35:
                ch = "q"
            elif y >= 29 or inside > 0.82:
                ch = "O" if n < 0.6 else "E"
            else:
                ch = "E" if n < 0.55 else "m"
            g[y][x] = ch
    # light from the top left: the upper-left edge of every puff in Night 4/5
    for y in range(W):
        for x in range(W):
            if g[y][x] in "Emq" and (y == 0 or g[y - 1][x] == ".") and (x == 0 or g[y][x - 1] == "." or h(x, y, seed + 5) < 0.5):
                g[y][x] = "C" if h(x, y, seed + 5) < 0.45 else "c"
    # swirl strands inside the billow (Night 4), and a few gaps at its rim, so it reads as vapour, not a mound
    for x, y in SWIRL:
        if g[y][x - trail * max(0, 25 - y) // 3] in "OEm":
            g[y][x - trail * max(0, 25 - y) // 3] = "c"
    for y in range(W):
        for x in range(W):
            if g[y][x] in "OE" and edge(g, x, y) and y < 29 and h(x, y, seed + 21) < 0.3:
                g[y][x] = "."
    # the ground row: the cloud always rests on row 31 (its shadow, Night 1-2) under its middle
    if any(g[30][x] != "." for x in range(W)) or reveal >= 0.1:
        for x in range(int(PUFFS[0][0]) - 1, int(PUFFS[2][0]) + 2):
            if g[30][x] != "." or reveal >= 0.1:
                g[31][x] = "O" if h(x, 31, seed) < 0.6 else "E"
    # the heart: one Crimson 3 and one Crimson 4 pixel at the glow
    cx, cy = int(GLOW[0] - trail * 0), int(GLOW[1])
    if g[cy][cx] != ".":
        g[cy][cx] = "r"
        g[cy][cx - 1] = "R"
    # two wisps rising off the top
    for i, (wx, wy) in enumerate(((11, 15), (19, 17))):
        if h(i, 0, seed + 9) < reveal and g[wy][wx - trail] == ".":
            g[wy][wx - trail] = "c"
    return g


def overlay(dst, src):
    for y in range(W):
        for x in range(W):
            if src[y][x] != ".":
                dst[y][x] = src[y][x]
    return dst


def underlay(dst, src):
    for y in range(W):
        for x in range(W):
            if dst[y][x] == "." and src[y][x] != ".":
                dst[y][x] = src[y][x]
    return dst


# Per frame of the dissolve: how much of the body is mist, removed, scattered, squashed toward the ground.
CONVERT = [0.0, 0.35, 0.75, 1.0]
REMOVE = [0.0, 0.06, 0.22, 0.45]
SCATTER = [0, 1, 2, 3]
SQUASH = [0.0, 0.0, 0.12, 0.38]
WIDEN = [0.0, 0.0, 0.08, 0.22]
CLOUD = [0.0, 0.12, 0.35, 0.65]


def onset(g, src, seed, trail):
    """Frame 0: Adrian whole, the change just starting: his collar's crimson flares (Crimson 1-2 at its
    edge) and a few dark motes lift off his shoulders. Also puts every mist colour in the row's first
    frame, as check_asset's frames rule expects. Nothing crimson below the chest (no drips)."""
    x0, y0, x1, y1 = bbox(src)
    motes = [(x0 - 1, y0 + 9, "m"), (x1 + 1, y0 + 11, "c"), (x0 - 1 - trail, y0 + 5, "C"), (x1 + 2, y0 + 7, "E"),
             (x1 + 1, y0 + 4, "q"), (x0 - 2 - trail, y0 + 8, "Q")]
    for x, y, ch in motes:
        if 0 <= x < W and 0 <= y < W and g[y][x] == ".":
            g[y][x] = ch
    return g


def dissolve_frame(src, k, seed, trail=0):
    """k 0..3 converts the figure; k 4 is the cloud."""
    if k == 4:
        return cloud(seed, 1.0, trail=trail)
    if k == 0:
        return onset(copy(src), src, seed, trail)
    x0, y0, x1, y1 = bbox(src)
    cx = (x0 + x1) / 2.0
    g = blank()
    for x, y, ch in body_pixels(src):
        skin = ch in "Ss"                     # face and hands stay clean on the first stage (no blotches, Q-37)
        if hc(x, y, seed) < REMOVE[k] and not (skin and k == 1):
            continue
        nch = mist_of(ch, x, y, seed + k) if hc(x, y, seed + 11) < CONVERT[k] and not (skin and k == 1) else ch
        nx = cx + (x - cx) * (1 + WIDEN[k])
        ny = y + (31 - y) * SQUASH[k]
        if edge(src, x, y) and SCATTER[k] and not (skin and k == 1):
            s = int(h(x, y, seed + 13) * (SCATTER[k] + 1))
            nx += s if x > cx else -s
            ny -= int(h(x, y, seed + 17) * SCATTER[k])        # wisps lift as they leave
            if nch == ch:
                nch = mist_of(ch, x, y, seed + 19)
        nx -= trail * (k - 1) * (1 if y < 20 else 0) * 0.5      # the side row trails back a little
        ix, iy = int(nx + 0.5), min(31, int(ny + 0.5))
        if 0 <= ix < W and 0 <= iy < W:
            g[iy][ix] = nch
    # the blood-mist core: a few crimson pixels at the chest
    chest_y = int(y0 + 11 + (31 - (y0 + 11)) * SQUASH[k])
    core = [(0, 0, "Q"), (-1, 1, "q"), (1, 1, "q"), (0, 2, "Q")] if k < 3 else \
           [(0, 0, "R"), (-1, 0, "Q"), (1, 0, "Q"), (0, 1, "Q"), (-1, 1, "q"), (1, 1, "q"), (0, -1, "q")]
    for dx, dy, ch in (core if k >= 2 else []):       # only once the body is mostly mist: never a 'wound'
        if g[chest_y + dy][int(cx) + dx] != ".":
            g[chest_y + dy][int(cx) + dx] = ch
    return underlay(g, cloud(seed + 101, CLOUD[k], trail=trail))


def reform_frame(src, k, seed, trail=0):
    """The dissolve in reverse with its own noise (so it is not a playback), mist rising into the figure;
    the last frame is Adrian whole with two motes settling."""
    if k == 0:
        return cloud(seed, 1.0, trail=trail)
    if k == 4:
        g = copy(src)
        x0, y0, x1, y1 = bbox(src)
        for x, y, ch in ((x0 - 1, y1 - 3, "m"), (x1 + 1, y1 - 1, "E"), (x1 + 2, y0 + 10, "c")):
            if g[y][x] == ".":
                g[y][x] = ch
        return g
    return dissolve_frame(src, 4 - k, seed, trail)


def side(row):
    return 1 if row == "right" else 0


def dissolve():
    return [(f"veil_dissolve_{r}_{k}", dissolve_frame(ADRIAN[f"idle_{r}_0"], k, 40 + i, side(r)))
            for i, r in enumerate(ROWS) for k in range(5)]


def reform():
    return [(f"veil_reform_{r}_{k}", reform_frame(ADRIAN[f"idle_{r}_0"], k, 70 + i, side(r)))
            for i, r in enumerate(ROWS) for k in range(5)]

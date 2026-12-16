"""M14 large props (64x64 cells, ground on row 63) and the HQ's animated fireplace (6 frames, 64x64).
Light from the top left; Candle 4-6 only on flame, embers and lit glass (prop_glow.gdshader keeps exactly those
bright under the night tint)."""
import sys
sys.path.insert(0, "R:/repos/blood-and-sovereignty/reports/m13_env")
from pixlib import *  # noqa: E402,F401
import random  # noqa: E402
import font  # noqa: E402

M3S = load_map(ROOT + "art_source/environment/street_tiles.txt")
BRICK_A = M3S["brick_a"]


def big():
    return grid(64, 64)


def glass(g, x, y, w, h):
    rect(g, x, y, w, h, CN(5)); hline(g, x, x + w - 1, y + h - 1, CN(4))
    px(g, x, y, CN(6)); px(g, x + 1, y, CN(6)); px(g, x, y + 1, CN(6))


def lantern(g, x, y, lit=True):
    """A ship's lantern 7 wide, 11 tall, top-left (x, y)."""
    hline(g, x + 2, x + 4, y, N(2)); px(g, x + 3, y - 1, N(2))
    hline(g, x, x + 6, y + 1, N(1)); rect(g, x, y + 2, 7, 7, N(1))
    if lit:
        rect(g, x + 1, y + 2, 5, 6, CN(5)); vline(g, x + 3, y + 2, y + 7, CN(6)); hline(g, x + 1, x + 5, y + 7, CN(4))
    else:
        rect(g, x + 1, y + 2, 5, 6, N(3)); px(g, x + 4, y + 3, N(6))
    vline(g, x + 3, y + 2, y + 7, N(1)) if not lit else None
    hline(g, x, x + 6, y + 9, N(1)); hline(g, x + 1, x + 5, y + 10, N(2))


def rope_coil(g, cx, cy, rx, ry):
    for k in range(4):
        ellipse(g, cx, cy, rx - k * 1.3, ry - k * 0.9, BN(1) if k % 2 == 0 else WD(3))
    px(g, int(cx), int(cy), WD(2)); hline(g, int(cx - rx) + 1, int(cx), int(cy - ry), BN(2))


# ======================================================= the chandler's shopfront
def shopfront_chandler():
    """A four-tile timber shopfront: cornice, a dark fascia with bone lettering strokes, cream pilasters (fascia lettered SHIP CHANDLER), two lit
    display windows full of the chandler's goods (rope, a lantern, a bell, bottles), a recessed green
    half-glazed door in the middle, panelled stall risers."""
    g = big()
    rect(g, 0, 4, 64, 3, BN(1)); hline(g, 0, 63, 4, BN(2)); hline(g, 0, 63, 7, ST(4))
    rect(g, 1, 8, 62, 9, N(4)); hline(g, 1, 62, 8, N(5)); hline(g, 1, 62, 16, N(2))
    font.draw(g, 32 - font.width("SHIP CHANDLER") // 2, 10, "SHIP CHANDLER", BN(2), N(2))
    for x0 in (0, 28, 33, 60):   # pilasters
        w = 4 if x0 in (0, 60) else 3
        rect(g, x0, 17, w, 46, BN(1)); vline(g, x0, 17, 62, BN(2)); vline(g, x0 + w - 1, 17, 62, ST(4))
    for wx in (4, 36):   # display windows
        rect(g, wx, 18, 24 if wx == 4 else 24, 26, N(1))
        glass(g, wx + 1, 19, 22, 24)
        for bx in (wx + 8, wx + 16):
            vline(g, bx, 19, 42, BN(1))
        hline(g, wx + 1, wx + 22, 26, BN(1))
        rect(g, wx, 44, 24, 2, ST(5)); hline(g, wx, wx + 23, 46, ST(3))
        for px0 in (wx + 2, wx + 13):    # stall riser panels
            rect(g, px0, 48, 9, 13, WD(2)); hline(g, px0, px0 + 8, 48, WD(3)); vline(g, px0, 48, 60, WD(3))
            hline(g, px0, px0 + 8, 60, WD(1)); vline(g, px0 + 8, 48, 60, WD(1))
        rect(g, wx, 47, 24, 1, WD(1)); rect(g, wx, 61, 24, 2, WD(1))
    # goods in the left window: a coil of rope, a lantern hanging, a brass bell
    rope_coil(g, 10, 38, 5, 3.5)
    vline(g, 16, 27, 29, N(2)); hline(g, 14, 18, 30, N(1)); rect(g, 14, 31, 5, 6, N(1)); rect(g, 15, 32, 3, 4, N(3))
    ellipse(g, 21, 38, 2.5, 3, CN(3)); hline(g, 19, 23, 41, CN(2)); px(g, 20, 36, CN(2)); px(g, 21, 34, N(1))
    # the right window: bottles on a shelf, oars, a folded flag-cloth
    hline(g, 37, 58, 33, WD(2))
    for bx, h in ((38, 6), (41, 5), (44, 7), (47, 5)):
        rect(g, bx, 33 - h, 2, h, MS(1)); px(g, bx, 33 - h, MS(2)); px(g, bx, 33 - h - 1, N(1))
    line(g, 51, 21, 56, 42, WD(3)); line(g, 52, 21, 57, 42, WD(4)); rect(g, 55, 38, 3, 5, WD(3))
    rect(g, 38, 37, 10, 5, N(5)); hline(g, 38, 47, 37, N(6)); hline(g, 38, 47, 39, BN(1))
    # recessed door in the middle
    rect(g, 31, 17, 2, 46, N(1))
    rect(g, 28, 17, 8, 2, N(2))
    rect(g, 28, 19, 8, 44, N(1))
    rect(g, 29, 21, 6, 41, MS(2)); vline(g, 29, 21, 61, MS(3)); vline(g, 34, 21, 61, MS(1))
    glass(g, 30, 23, 4, 14); vline(g, 31, 23, 36, MS(1)); hline(g, 30, 33, 29, MS(1))
    rect(g, 30, 40, 4, 9, MS(2)); hline(g, 30, 33, 40, MS(3)); hline(g, 30, 33, 48, MS(1))
    rect(g, 30, 51, 4, 9, MS(2)); hline(g, 30, 33, 51, MS(3)); hline(g, 30, 33, 59, MS(1))
    px(g, 33, 39, CN(3))
    hline(g, 0, 63, 63, ST(4)); hline(g, 28, 35, 62, ST(3))
    return g


def cargo_doorway_sable():
    """The Sable warehouse's main loading doorway: a segmental stone arch with a keystone over heavy double
    plank leaves with iron straps and a wicket door, iron wheel guards at the jambs, and Sable's board above
    (charcoal with a pewter tally-tag)."""
    g = big()
    cx = 31.5
    # arch and jambs (stone)
    for y in range(10, 64):
        for x in range(6, 58):
            if y >= 22:
                if x <= 11 or x >= 52:
                    g[y][x] = ST(3)
            else:
                d = ((x - cx) / 26.0) ** 2 + ((y - 24) / 14.0) ** 2
                if d <= 1.0:
                    inner = ((x - cx) / 20.5) ** 2 + ((y - 24) / 9.5) ** 2
                    g[y][x] = ST(3) if inner > 1.0 else None
    for y in range(10, 24):
        for x in range(6, 58):
            if g[y][x] == ST(3):
                d = ((x - cx) / 26.0) ** 2 + ((y - 24) / 14.0) ** 2
                if d > 0.86:
                    g[y][x] = ST(4) if x < cx else ST(2)
    for x0, y0, x1, y1 in ((14, 12, 17, 18), (22, 10, 24, 15), (39, 10, 41, 15), (46, 12, 49, 18)):
        line(g, x0, y0, x1, y1, ST(1))
    rect(g, 29, 9, 6, 7, ST(5)); hline(g, 29, 34, 15, ST(4)); vline(g, 34, 9, 15, ST(4))
    vline(g, 6, 22, 62, ST(4)); vline(g, 11, 22, 62, ST(2)); vline(g, 52, 22, 62, ST(4)); vline(g, 57, 22, 62, ST(2))
    for y in (30, 39, 48):
        hline(g, 6, 11, y, ST(1)); hline(g, 52, 57, y, ST(1))
    # the leaves (fill the arch opening)
    for y in range(13, 63):
        for x in range(12, 52):
            if y >= 22 or (((x - cx) / 20.5) ** 2 + ((y - 24) / 9.5) ** 2 <= 1.0):
                k = (x - 12) % 4
                g[y][x] = WD(3) if k == 0 else WD(1) if k == 3 else WD(2)
    vline(g, 31, 13, 62, N(1)); vline(g, 32, 13, 62, N(1))
    for y in (24, 52):   # iron straps with rivets
        hline(g, 12, 51, y, N(2)); hline(g, 12, 51, y + 1, N(1))
        for x in range(14, 51, 5):
            px(g, x, y, ST(4))
    line(g, 13, 51, 29, 27, WD(4)); line(g, 34, 27, 50, 51, WD(4))   # braces
    # wicket door in the right leaf
    rect(g, 37, 33, 11, 29, N(1)); rect(g, 38, 34, 9, 27, WD(2)); vline(g, 38, 34, 60, WD(3))
    px(g, 46, 47, CN(3)); hline(g, 38, 46, 42, N(2))
    # ring handles
    for x in (28, 35):
        px(g, x, 40, N(1)); px(g, x - 1, 41, N(1)); px(g, x + 1, 41, N(1)); px(g, x, 42, N(1)); px(g, x, 39, ST(4))
    # wheel guards
    for x0 in (4, 56):
        rect(g, x0, 55, 4, 8, N(3)); hline(g, x0, x0 + 3, 55, N(5)); vline(g, x0 + 3, 55, 62, N(1))
    # Sable's board over the arch
    rect(g, 22, 1, 20, 7, "Sable charcoal"); hline(g, 22, 41, 1, N(3)); hline(g, 22, 41, 7, N(1))
    vline(g, 22, 1, 7, N(3)); vline(g, 41, 1, 7, N(1))
    rect(g, 30, 3, 3, 3, "Sable pewter"); px(g, 31, 2, "Sable pewter"); px(g, 32, 5, ST(3))
    for x in (25, 26, 27, 36, 37, 38):
        px(g, x, 4, "Sable pewter")
    # threshold setts
    hline(g, 6, 57, 63, ST(4)); hline(g, 12, 51, 62, ST(2))
    return g


def fish_stall():
    """A fish stall: a trestle table with the day's catch on ice, a striped awning on two poles (the awning
    tiles' stripes), a hanging brass scale, a slate board, baskets, and a lit lantern on the pole."""
    g = big()
    # poles
    for x in (7, 56):
        vline(g, x, 10, 62, WD(3)); vline(g, x + 1, 10, 62, WD(1))
    # awning
    for y in range(8, 19):
        for x in range(3, 61):
            stripe = ((x - 3) // 4) % 2 == 0
            c = (BN(2) if stripe else N(6)) if y < 13 else (BN(1) if stripe else N(5)) if y < 17 else (ST(4) if stripe else N(4))
            g[y][x] = c
    hline(g, 3, 60, 7, N(1))
    for x in range(3, 61):
        if (x - 3) % 4 in (1, 2):
            px(g, x, 19, ST(3) if ((x - 3) // 4) % 2 == 0 else N(3)); px(g, x, 20, N(1))
    # the lantern on the left pole
    lantern(g, 9, 22)
    # hanging scale on the right
    vline(g, 48, 21, 27, N(2)); hline(g, 45, 51, 28, CN(3)); hline(g, 46, 50, 29, CN(2)); px(g, 45, 27, N(2)); px(g, 51, 27, N(2))
    # table top (seen from above) with ice and fish
    rect(g, 4, 34, 56, 12, WD(3)); hline(g, 4, 59, 34, WD(4)); hline(g, 4, 59, 45, WD(1))
    rect(g, 6, 35, 52, 9, N(7)); hline(g, 6, 57, 35, BN(2))
    r = random.Random(9)
    for i, fx in enumerate(range(8, 55, 7)):   # fish laid in a row, alternating heads
        fy = 37 + (i % 2) * 2
        hline(g, fx, fx + 5, fy, ST(4)); hline(g, fx, fx + 5, fy + 1, ST(3)); hline(g, fx + 1, fx + 4, fy + 2, N(6))
        tail = fx + 6 if i % 2 == 0 else fx - 1
        px(g, tail, fy, ST(3)); px(g, tail, fy + 2, ST(3)); px(g, tail, fy + 1, ST(2))
        eye = fx if i % 2 == 0 else fx + 5
        px(g, eye, fy, N(1)); px(g, fx + 2, fy, ST(5))
    for _ in range(10):
        px(g, r.randrange(6, 58), r.randrange(35, 44), BN(2))
    # front apron and trestle legs
    rect(g, 4, 46, 56, 4, WD(2)); hline(g, 4, 59, 49, WD(1))
    for x0 in (8, 52):
        line(g, x0, 50, x0 - 3, 62, WD(2)); line(g, x0 + 1, 50, x0 + 4, 62, WD(2))
    # baskets under
    for bx in (16, 34):
        rect(g, bx, 54, 12, 8, WD(4))
        for y in range(54, 62, 2):
            hline(g, bx, bx + 11, y, WD(3))
        hline(g, bx, bx + 11, 54, CN(2)); vline(g, bx + 11, 54, 61, WD(2))
        ellipse(g, bx + 6, 55, 4, 1, N(4))
    # slate board leaning on the right leg
    rect(g, 48, 52, 9, 10, ST(1)); rect(g, 49, 53, 7, 8, N(2)); hline(g, 50, 54, 55, BN(1)); hline(g, 50, 53, 58, BN(1))
    outline(g, WD(1))
    return g


def dray_cart():
    """A two-wheeled dray with no horse: shafts resting on the quay, a prop stick, barrels and a sack aboard."""
    g = big()
    # shafts to the right, resting on the ground
    line(g, 40, 40, 62, 61, WD(3)); line(g, 40, 41, 62, 62, WD(1)); line(g, 36, 42, 58, 62, WD(2))
    # bed and sideboards
    rect(g, 4, 34, 40, 6, WD(3)); hline(g, 4, 43, 34, WD(4)); hline(g, 4, 43, 39, WD(1))
    for x in range(8, 44, 7):
        vline(g, x, 35, 38, WD(2))
    rect(g, 4, 28, 40, 2, WD(2)); hline(g, 4, 43, 28, WD(3))     # back rail
    for x in (4, 23, 43):
        vline(g, x, 28, 34, WD(2))
    # cargo: two barrels and a sack
    for bx in (7, 18):
        rect(g, bx, 18, 10, 16, WD(3)); vline(g, bx, 18, 33, WD(4)); vline(g, bx + 9, 18, 33, WD(1))
        ellipse(g, bx + 4.5, 18, 4.6, 1.5, WD(2)); hline(g, bx + 1, bx + 8, 18, WD(1))
        for y in (22, 29):
            hline(g, bx, bx + 9, y, N(2))
    ellipse(g, 34, 29, 7, 5, BN(1)); hline(g, 30, 37, 25, BN(2)); hline(g, 29, 39, 33, ST(4)); px(g, 34, 24, WD(3))
    # the wheel (side-on), iron tyre, spokes, hub
    cx, cy = 22, 47
    ellipse(g, cx, cy, 12, 12, N(2))
    ellipse(g, cx, cy, 10.6, 10.6, None)
    ellipse(g, cx, cy, 10.5, 10.5, WD(3))
    ellipse(g, cx, cy, 8.6, 8.6, None)
    import math
    for k in range(10):
        a = k * math.pi / 5
        line(g, cx, cy, int(round(cx + 8.5 * math.cos(a))), int(round(cy + 8.5 * math.sin(a))), WD(2))
    ellipse(g, cx, cy, 2.4, 2.4, N(3)); px(g, cx - 1, cy - 1, N(5))
    for k in range(0, 360, 30):   # tyre highlight on the upper left
        a = math.radians(k)
        if 180 <= k <= 270:
            px(g, int(round(cx + 11.5 * math.cos(a))), int(round(cy + 11.5 * math.sin(a))), N(5))
    # prop stick under the shafts' end
    vline(g, 55, 56, 62, WD(2))
    outline(g, WD(1))
    return g


def chandler_display():
    """The chandler's goods set out by its door: an anchor for sale leaning on the wall, coils of rope on a low
    bench, two lanterns on a rail (one lit), oars and a boathook, a crate of tackle and cork floats."""
    g = big()
    # the rail with lanterns
    hline(g, 10, 44, 10, N(1)); hline(g, 10, 44, 11, N(3)); vline(g, 10, 8, 14, N(1)); vline(g, 44, 8, 14, N(1))
    lantern(g, 18, 13, True)
    lantern(g, 33, 13, False)
    # anchor leaning against the wall (left)
    vline(g, 9, 18, 56, N(3)); vline(g, 10, 18, 56, N(4)); vline(g, 8, 18, 56, N(2))
    hline(g, 4, 15, 23, N(3)); hline(g, 4, 15, 24, N(2)); ellipse(g, 9, 16, 2, 2, N(3)); px(g, 9, 16, None)
    for x, y in ((3, 51), (3, 52), (4, 54), (5, 55), (6, 56), (7, 57), (8, 57), (11, 57), (12, 57), (13, 56), (14, 55),
                 (15, 54), (16, 52), (16, 51)):
        px(g, x, y, N(3)); px(g, x, y + 1, N(2))
    px(g, 2, 50, N(4)); px(g, 17, 50, N(4)); px(g, 2, 49, N(3)); px(g, 17, 49, N(3))
    px(g, 9, 19, N(6)); px(g, 9, 30, N(6))
    # low bench with rope coils
    rect(g, 20, 46, 26, 3, WD(3)); hline(g, 20, 45, 46, WD(4)); hline(g, 20, 45, 49, WD(1))
    for x in (21, 44):
        vline(g, x, 50, 62, WD(2))
    rope_coil(g, 27, 42, 6, 4); rope_coil(g, 39, 42, 5, 3.5); rope_coil(g, 33, 36, 4.5, 3)
    # crate of tackle and cork floats on the ground
    rect(g, 24, 54, 14, 9, WD(3)); hline(g, 24, 37, 54, WD(4)); hline(g, 24, 37, 62, WD(1)); vline(g, 37, 54, 62, WD(1))
    for fx in (26, 29, 32, 35):
        px(g, fx, 53, CN(2)); px(g, fx + 1, 53, CN(3))
    hline(g, 25, 36, 57, WD(2))
    # oars and a boathook leaning on the right
    line(g, 50, 6, 54, 62, WD(4)); line(g, 51, 6, 55, 62, WD(3))
    rect(g, 52, 50, 4, 12, WD(3)); vline(g, 52, 50, 61, WD(4))
    line(g, 57, 4, 59, 62, WD(3)); px(g, 57, 3, N(3)); px(g, 58, 2, N(3)); px(g, 58, 4, N(3))
    outline(g, WD(1))
    return g


def build_site():
    """For the HQ's empty facility slot (if it is the owner's 'black mat'): a corner cleared for a table, a
    chalked outline on the boards, timber stacked inside it, two folded trestles, a rolled chart, a tool box."""
    g = big()
    # chalk outline (dashed), 44 x 16, on the floor
    for x in range(10, 54):
        if (x // 3) % 2 == 0:
            px(g, x, 46, BN(1)); px(g, x, 61, BN(1))
    for y in range(46, 62):
        if (y // 3) % 2 == 0:
            px(g, 10, y, BN(1)); px(g, 53, y, BN(1))
    # planks stacked
    for i, y in enumerate((55, 52, 49)):
        rect(g, 14 + i * 2, y, 22, 3, WD(3)); hline(g, 14 + i * 2, 35 + i * 2, y, WD(4))
        hline(g, 14 + i * 2, 35 + i * 2, y + 2, WD(1)); vline(g, 35 + i * 2, y, y + 2, WD(2))
    # two folded trestles leaning on each other
    for x0 in (40, 44):
        line(g, x0, 36, x0 + 6, 58, WD(3)); line(g, x0 + 1, 36, x0 + 7, 58, WD(2))
        line(g, x0 + 8, 36, x0 + 2, 58, WD(2))
    hline(g, 41, 51, 36, WD(4))
    # rolled chart tied with string, on the planks
    rect(g, 18, 44, 14, 4, BN(2)); hline(g, 18, 31, 47, BN(1)); ellipse(g, 31.5, 45.5, 1.4, 2, BN(1)); px(g, 31, 45, ST(4))
    vline(g, 22, 44, 47, WD(1)); vline(g, 27, 44, 47, WD(1))
    # tool box with a saw
    rect(g, 2, 52, 10, 9, WD(2)); hline(g, 2, 11, 52, WD(3)); vline(g, 6, 47, 52, WD(3)); hline(g, 4, 8, 47, WD(3))
    line(g, 3, 50, 11, 46, ST(4)); line(g, 3, 51, 11, 47, ST(3))
    outline(g, WD(1))
    # the chalk stays outside the outline pass: redraw it so no Wood 1 rim surrounds the dashes
    for x in range(10, 54):
        for y in (45, 47, 60, 62):
            if g[y][x] == WD(1) and not any(0 <= y + dy < 64 and g[y + dy][x] not in (None, BN(1), WD(1))
                                            for dy in (-1, 1)):
                g[y][x] = None
    for y in range(45, 63):
        for x in (9, 11, 52, 54):
            if g[y][x] == WD(1) and not any(0 <= x + dx < 64 and g[y][x + dx] not in (None, BN(1), WD(1))
                                            for dx in (-1, 1)):
                g[y][x] = None
    return g


# ======================================================= the animated fireplace
TONGUES = [  # (x, base height per frame) for the six frames of a loop
    (22, (5, 7, 6, 4, 6, 5)),
    (26, (10, 8, 11, 9, 12, 9)),
    (30, (14, 16, 13, 15, 12, 16)),
    (34, (12, 10, 14, 11, 15, 12)),
    (38, (8, 10, 7, 11, 8, 9)),
    (42, (5, 4, 6, 5, 4, 6)),
]
SWAY = (0, 1, 0, -1, 0, 1)
EMBERS = [(21, 56), (24, 57), (27, 56), (31, 57), (34, 56), (37, 57), (40, 56), (43, 57), (29, 55), (39, 55)]
SPARKS = [((28, 34), (35, 30)), ((33, 31),), ((26, 33), (36, 35)), ((31, 29),), ((29, 32), (38, 33)), ((34, 30),)]


def fireplace_body():
    g = big()
    # chimney breast, brick, rising to the top of the wall
    for y in range(0, 30):
        for x in range(10, 54):
            g[y][x] = BRICK_A[y % 16][x % 16]
    vline(g, 10, 0, 29, WD(3)); vline(g, 53, 0, 29, WD(1))
    # mantel shelf
    rect(g, 4, 24, 56, 4, WD(3)); hline(g, 4, 59, 24, WD(4)); hline(g, 4, 59, 27, WD(1)); hline(g, 5, 58, 28, N(2))
    # on the mantel: a carriage clock, two candlesticks (lit), a jar
    rect(g, 28, 17, 8, 7, WD(2)); hline(g, 28, 35, 17, WD(3)); ellipse(g, 31.5, 20.5, 2.4, 2.4, BN(2))
    px(g, 31, 20, N(1)); px(g, 32, 19, N(1))
    for cx in (14, 49):
        rect(g, cx - 1, 21, 3, 3, CN(2)); px(g, cx - 1, 21, CN(3)); vline(g, cx, 16, 20, BN(2))
        px(g, cx, 14, CN(6)); px(g, cx, 15, CN(5))
    rect(g, 40, 19, 4, 5, N(5)); hline(g, 40, 43, 19, N(6)); px(g, 41, 18, N(4))
    # stone surround: pilasters and lintel with a keystone
    for x0 in (8, 48):
        rect(g, x0, 29, 8, 30, ST(3)); vline(g, x0, 29, 58, ST(4)); vline(g, x0 + 7, 29, 58, ST(2))
        for y in (38, 48):
            hline(g, x0, x0 + 7, y, ST(2))
    rect(g, 8, 29, 48, 5, ST(3)); hline(g, 8, 55, 29, ST(4)); hline(g, 16, 47, 33, ST(2))
    rect(g, 29, 29, 6, 6, ST(4)); hline(g, 29, 34, 34, ST(2)); px(g, 29, 29, ST(5))
    # firebox: dark, a firebrick back
    rect(g, 16, 34, 32, 25, N(1))
    for y in range(36, 52, 3):
        hline(g, 18, 45, y, WD(1))
    for y in range(37, 52, 3):
        for x in range(18 + (y % 2) * 3, 46, 6):
            px(g, x, y, N(2))
    # grate and logs
    rect(g, 19, 52, 26, 3, N(2)); hline(g, 19, 44, 52, N(4)); hline(g, 19, 44, 54, N(1))
    for x in range(20, 45, 4):
        vline(g, x, 52, 56, N(3))
    vline(g, 19, 50, 57, N(3)); vline(g, 44, 50, 57, N(3))
    rect(g, 21, 49, 22, 3, WD(2)); hline(g, 21, 42, 49, WD(3)); line(g, 23, 52, 41, 47, WD(1)); line(g, 23, 51, 41, 46, WD(3))
    px(g, 21, 50, WD(4)); px(g, 42, 50, WD(4))
    rect(g, 17, 56, 30, 3, N(2))   # the ash bed
    # hearth slab and brass fender
    rect(g, 2, 59, 60, 5, ST(3)); hline(g, 2, 61, 59, ST(5)); hline(g, 2, 61, 60, ST(4)); hline(g, 2, 61, 63, ST(2))
    vline(g, 32, 61, 62, ST(2))
    hline(g, 13, 50, 58, CN(3)); hline(g, 13, 50, 59, CN(2)); px(g, 13, 57, CN(3)); px(g, 50, 57, CN(3))
    # fire irons leaning on the right pilaster
    vline(g, 58, 40, 58, N(3)); vline(g, 59, 40, 58, N(2)); px(g, 58, 39, CN(3)); px(g, 59, 39, CN(3)); px(g, 57, 58, N(3))
    px(g, 60, 57, N(3)); px(g, 60, 58, N(2))
    outline(g, ST(1))
    return g


def fireplace_frame(i):
    g = copy(fireplace_body())
    # the fire's glow on the firebrick behind (Candle 1-2, not emissive)
    for y in range(40, 52):
        for x in range(20, 44):
            if g[y][x] in (N(1), N(2), WD(1)) and (x + y + i) % 3 == 0 and y > 44 - (i % 2):
                g[y][x] = CN(1)
    for x in range(22, 42, 2):
        px(g, x + (i % 2), 48, CN(2))
    # the fire's body: one glowing mass on the logs, the tongues rise from it
    for y in range(46, 51):
        half = 11 - (50 - y) * 2 + (1 if (y + i) % 2 else 0)
        for x in range(32 - half, 32 + half):
            if x < 21 or x > 42:
                continue
            c = CN(6) if (y >= 49 and abs(x - 31.5) < half - 4) else CN(5) if abs(x - 31.5) < half - 2 else CN(4)
            px(g, x, y, c)
    # flames
    for tx, heights in TONGUES:
        h = heights[i]
        base = 50
        for k in range(h):
            y = base - k
            frac = k / max(1, h)
            w = 2 if frac < 0.35 else 1 if frac < 0.75 else 0
            sway = SWAY[(i + tx) % 6] if frac > 0.5 else 0
            x = tx + sway
            for dx in range(-w - 1, w + 2):
                edge = abs(dx) == w + 1
                if edge and frac > 0.85:
                    continue
                c = CN(3) if edge else (CN(6) if (frac < 0.3 and abs(dx) <= w - 1) else CN(5) if frac < 0.6 else CN(4))
                px(g, x + dx, y, c)
    # embers (flicker) and sparks
    for k, (ex, ey) in enumerate(EMBERS):
        c = (CN(4), CN(3), CN(2))[(k + i) % 3]
        px(g, ex, ey, c)
    for sx, sy in SPARKS[i]:
        px(g, sx, sy, CN(5))
    return g


FIREPLACE = [(f"fireplace_{i}", fireplace_frame(i)) for i in range(6)]


def flame_strip(i):
    """24x16: the same fire for W's FireplaceFire over the M13 `fireplace` prop. It covers that prop's firebox, cell
    x 20-43 and y 34-49 (bottom-centred on feet + (0, -14)): the M13 firebox's Night 1 with its Night 2 soot rows
    (cell rows 35, 38, 41, 44, 47), so the M13 still flames under it are hidden, and the six-frame flames on top."""
    g = grid(24, 16, N(1))
    for row in (1, 4, 7, 10, 13):
        hline(g, 0, 23, row, N(2))
    big_frame = fireplace_frame(i)
    for y in range(16):
        for x in range(24):
            c = big_frame[y + 35][x + 20]   # my firebox one row lower: its flames' base (row 50) lands on row 15
            if c in (CN(3), CN(4), CN(5), CN(6)):
                g[y][x] = c
    return g


FLAMES = [(f"flames_{i}", flame_strip(i)) for i in range(6)]
LARGE = [("shopfront_chandler", shopfront_chandler()), ("cargo_doorway_sable", cargo_doorway_sable()),
         ("fish_stall", fish_stall()), ("dray_cart", dray_cart()), ("chandler_display", chandler_display()),
         ("build_site", [[None] * 64, [None] * 64] + build_site()[:-2])]

ATLASES = [
    ("slice_quay_large_props", LARGE, (64, 64), 3, "M14 large quay props: the chandler's shopfront, Sable's "
     "loading doorway, fish stall, dray cart, chandler's display, the HQ build site", "art_source/props/"),
    ("slice_fireplace_anim", FIREPLACE, (64, 64), 6, "M14 HQ fireplace, 6-frame loop (about 10 fps)",
     "art_source/props/"),
    ("slice_fireplace_flames", FLAMES, (24, 16), 6, "M14 the same fire as a 24x16 strip for FireplaceFire over the "
     "M13 fireplace prop", "art_source/props/"),
]

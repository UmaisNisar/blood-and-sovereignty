"""M14 facade props (doors, signs, shutters, window box) and quay props (mooring posts, pallets, pump, trough,
the canal hatch), 32x48 cells, bottom-centred with the ground on row 47 (wall-mounted pieces are placed by their
drawn bounds). Light from the top left. Freestanding wood props: Wood 1 outline; iron: Night 1. Doors use a pale
frame as their edge (Art Bible 4.2's M3 finding). Candle 4-6 only on lit glass and flame."""
import sys
sys.path.insert(0, "R:/repos/blood-and-sovereignty/reports/m13_env")
from pixlib import *  # noqa: E402,F401
import font  # noqa: E402


def cell():
    return grid(32, 48)


def panel(g, x, y, w, h, base, lit, dark):
    """A raised door panel: base fill, lit top and left bevel, dark bottom and right bevel."""
    rect(g, x, y, w, h, base)
    hline(g, x, x + w - 1, y, lit); vline(g, x, y, y + h - 1, lit)
    hline(g, x, x + w - 1, y + h - 1, dark); vline(g, x + w - 1, y, y + h - 1, dark)


def glass(g, x, y, w, h, bars_x=(), bars_y=(), bar=None):
    """Lit glass (emissive Candle 5, a Candle 6 glint top left, Candle 4 low), with glazing bars."""
    bar = bar or WD(2)
    rect(g, x, y, w, h, CN(5))
    hline(g, x, x + w - 1, y + h - 1, CN(4))
    px(g, x, y, CN(6)); px(g, x + 1, y, CN(6)); px(g, x, y + 1, CN(6))
    for bx in bars_x:
        vline(g, bx, y, y + h - 1, bar)
    for by in bars_y:
        hline(g, x, x + w - 1, by, bar)


# ======================================================= facade props
def door_shop():
    """The chandler's shop door: a cream-painted timber doorcase with pilasters and a hood, a lit transom, a
    green half-glazed door. The way up to Adrian's room is through the shop."""
    g = cell()
    # hood (cornice) on two small consoles
    rect(g, 4, 8, 24, 3, BN(1)); hline(g, 4, 27, 8, BN(2)); hline(g, 5, 26, 11, ST(4)); hline(g, 5, 26, 12, N(2))
    px(g, 6, 12, BN(1)); px(g, 25, 12, BN(1))
    # pilasters
    for x0 in (5, 23):
        rect(g, x0, 13, 4, 34, BN(1)); vline(g, x0, 13, 46, BN(2)); vline(g, x0 + 3, 13, 46, ST(4))
        hline(g, x0, x0 + 3, 13, BN(2)); hline(g, x0, x0 + 3, 42, ST(4)); hline(g, x0, x0 + 3, 43, BN(2))
    # transom (lit), with a fanned bar
    rect(g, 9, 13, 14, 6, N(1)); glass(g, 10, 14, 12, 4, bars_x=(13, 16, 19))
    hline(g, 9, 22, 19, BN(1))
    # the door leaf: glazed upper, panelled lower, Moss green
    rect(g, 9, 20, 14, 27, N(1))
    rect(g, 10, 20, 12, 27, MS(2)); vline(g, 10, 20, 46, MS(3)); vline(g, 21, 20, 46, MS(1))
    glass(g, 12, 22, 8, 10, bars_x=(15, 16), bars_y=(26, 27), bar=MS(1))
    hline(g, 12, 19, 21, MS(1))
    panel(g, 12, 34, 3, 11, MS(2), MS(3), MS(1)); panel(g, 17, 34, 3, 11, MS(2), MS(3), MS(1))
    px(g, 20, 33, CN(3)); px(g, 20, 32, CN(2))      # brass knob
    hline(g, 12, 19, 33, MS(1))
    # a little brass shop bell on its spring, top right inside the case
    px(g, 21, 21, CN(3)); px(g, 21, 22, CN(2))
    # threshold
    hline(g, 4, 27, 47, ST(4)); hline(g, 9, 22, 46, ST(3))
    return g


def door_tavern():
    """The Anchor's door: a round-arched stone surround with a keystone, a lit fanlight in the arch, a heavy
    plank door with iron studs and strap hinges, a ring knocker."""
    g = cell()
    cx = 15.5
    # arch surround (stone), outer radius 12, inner 8
    for y in range(4, 48):
        for x in range(3, 29):
            dy = max(0.0, 17 - y)
            d = ((x - cx) ** 2 + (dy * 1.0) ** 2) ** 0.5
            if y >= 17:
                if 3 <= x <= 7 or 24 <= x <= 28:
                    g[y][x] = ST(3)
            elif d <= 12.4:
                g[y][x] = ST(3)
    for y in range(5, 18):   # arch voussoir joints and light
        for x in range(3, 29):
            if g[y][x] == ST(3):
                d = ((x - cx) ** 2 + (17 - y) ** 2) ** 0.5
                if d > 11.4:
                    g[y][x] = ST(4) if x < cx else ST(2)
    vline(g, 3, 17, 46, ST(4)); vline(g, 28, 17, 46, ST(2)); vline(g, 7, 17, 46, ST(2)); vline(g, 24, 17, 46, ST(4))
    for y in (24, 31, 38):
        hline(g, 3, 7, y, ST(1)); hline(g, 24, 28, y, ST(1))
    rect(g, 14, 4, 4, 5, ST(5)); hline(g, 14, 17, 8, ST(4)); px(g, 17, 5, ST(4))   # keystone
    # fanlight in the arch, radial bars
    for y in range(9, 18):
        for x in range(8, 24):
            d = ((x - cx) ** 2 + (17 - y) ** 2) ** 0.5
            if d <= 8.2:
                g[y][x] = CN(5) if y < 15 else CN(4)
    for x0, y0 in ((15, 9), (16, 9), (10, 12), (21, 12), (8, 16), (23, 16)):
        line(g, x0, y0, int(cx), 17, WD(1))
    px(g, 13, 10, CN(6)); px(g, 12, 11, CN(6)); hline(g, 8, 23, 17, WD(1))
    # plank door
    for x in range(8, 24):
        for y in range(18, 47):
            k = (x - 8) % 4
            g[y][x] = WD(4) if k == 0 else WD(1) if k == 3 else WD(3)
    for y in (22, 41):   # strap hinges with studs
        hline(g, 8, 19, y, N(2)); hline(g, 8, 18, y + 1, N(1))
        for x in (10, 13, 16):
            px(g, x, y, ST(4))
    for y in range(26, 39, 4):
        px(g, 10, y, N(1)); px(g, 21, y, N(1))
    # ring knocker (iron) and a brass latch glint
    px(g, 19, 30, N(1)); px(g, 18, 31, N(1)); px(g, 20, 31, N(1)); px(g, 19, 32, N(1)); px(g, 19, 29, ST(4))
    px(g, 21, 33, CN(3))
    hline(g, 3, 28, 47, ST(4)); hline(g, 8, 23, 46, WD(1))
    return g


def door_mission():
    """The seamen's mission's door: a dark-painted doorcase (it reads on pale render), a stone pediment on
    brackets, a lit rectangular fanlight, a blue panelled door with a brass plate."""
    g = cell()
    # pediment
    for i in range(6):
        hline(g, 15 - i * 2, 16 + i * 2, 4 + i, ST(4) if i < 5 else ST(3))
    hline(g, 4, 27, 10, ST(5)); hline(g, 4, 27, 11, ST(3)); hline(g, 5, 26, 12, N(2))
    for i in range(1, 5):   # the tympanum, shaded
        hline(g, 16 - i * 2 + 2, 15 + i * 2 - 2, 4 + i, ST(3))
    px(g, 15, 6, ST(5)); px(g, 16, 6, ST(5))
    for x0 in (5, 25):     # brackets
        rect(g, x0, 13, 2, 3, ST(4)); px(g, x0 + 1, 15, ST(2))
    # case (Night 3-4, painted)
    rect(g, 6, 13, 20, 34, N(3)); vline(g, 6, 13, 46, N(4)); vline(g, 25, 13, 46, N(2))
    hline(g, 6, 25, 13, N(4))
    # fanlight
    rect(g, 9, 14, 14, 5, N(1)); glass(g, 10, 15, 12, 3, bars_x=(14, 17), bar=N(2))
    # door: Night 5 panels
    rect(g, 9, 20, 14, 27, N(1))
    rect(g, 10, 20, 12, 27, N(5)); vline(g, 10, 20, 46, N(6)); vline(g, 21, 20, 46, N(3))
    for py, ph in ((22, 9), (33, 12)):
        panel(g, 12, py, 3, ph, N(5), N(6), N(3)); panel(g, 17, py, 3, ph, N(5), N(6), N(3))
    rect(g, 14, 31, 4, 1, CN(3)); px(g, 14, 31, CN(2))   # brass plate (letter slot)
    px(g, 19, 32, CN(3))
    hline(g, 4, 27, 47, ST(4)); hline(g, 9, 22, 46, ST(3))
    return g


def door_plain():
    """A plain house door: a pale stone frame (its edge, as M3's door), a dark transom, a panelled door."""
    g = cell()
    rect(g, 7, 10, 18, 37, ST(4)); vline(g, 7, 10, 46, ST(5)); vline(g, 24, 10, 46, ST(3))
    rect(g, 6, 9, 20, 3, ST(3)); hline(g, 6, 25, 9, ST(5)); hline(g, 6, 25, 12, N(2))
    rect(g, 10, 13, 12, 5, N(1)); rect(g, 11, 14, 10, 3, N(3)); px(g, 18, 14, N(6)); vline(g, 15, 14, 16, WD(1))
    rect(g, 10, 19, 12, 28, N(1)); rect(g, 11, 19, 10, 28, WD(3)); vline(g, 11, 19, 46, WD(4)); vline(g, 20, 19, 46, WD(2))
    for py, ph in ((21, 10), (33, 12)):
        panel(g, 12, py, 3, ph, WD(3), WD(4), WD(1)); panel(g, 16, py, 3, ph, WD(3), WD(4), WD(1))
    px(g, 19, 32, CN(3))
    hline(g, 6, 25, 47, ST(4)); hline(g, 10, 21, 46, ST(2))
    return g


def door_side_sable():
    """The Sable warehouse's side door: iron-banded planks in a stone frame, a barred grille, and Sable's plate
    beside it (charcoal with a pewter tally-tag, the family's shape motif)."""
    g = cell()
    rect(g, 7, 9, 18, 38, ST(3)); vline(g, 7, 9, 46, ST(4)); vline(g, 24, 9, 46, ST(2))
    rect(g, 6, 8, 20, 3, ST(4)); hline(g, 6, 25, 8, ST(5)); hline(g, 7, 24, 11, N(2))
    for x in range(10, 22):
        for y in range(12, 47):
            g[y][x] = WD(2) if (x - 10) % 3 else WD(3)
    vline(g, 9, 12, 46, N(1)); vline(g, 22, 12, 46, N(1))
    for y in (15, 27, 40):   # iron bands with rivets
        hline(g, 10, 21, y, N(2)); hline(g, 10, 21, y + 1, N(1))
        for x in (11, 15, 19):
            px(g, x, y, ST(4))
    rect(g, 13, 19, 6, 5, N(1))   # barred grille, dark behind
    for x in (14, 16):
        vline(g, x, 19, 23, N(4))
    hline(g, 13, 18, 19, N(3))
    px(g, 20, 32, N(1)); px(g, 20, 31, ST(4))
    # Sable's plate on the wall to the right of the frame
    rect(g, 26, 22, 5, 7, "Sable charcoal"); vline(g, 26, 22, 28, N(1)); hline(g, 26, 30, 28, N(1))
    rect(g, 28, 24, 2, 3, "Sable pewter"); px(g, 28, 23, "Sable pewter"); px(g, 29, 27, ST(3))
    hline(g, 6, 25, 47, ST(4)); hline(g, 10, 21, 46, ST(1))
    return g


def bracket(g):
    """A wrought-iron sign bracket from the wall (left) with a scroll brace."""
    hline(g, 1, 28, 9, N(1)); hline(g, 1, 27, 10, N(3)); vline(g, 1, 6, 16, N(1)); vline(g, 2, 7, 15, N(3))
    line(g, 2, 16, 14, 11, N(1))
    px(g, 14, 12, N(1)); px(g, 15, 12, N(1)); px(g, 15, 13, N(1)); px(g, 28, 8, N(1)); px(g, 28, 10, N(1))
    for cx in (9, 24):   # chains
        px(g, cx, 11, ST(3)); px(g, cx, 12, N(2)); px(g, cx, 13, ST(3))


def sign_anchor():
    """The Anchor's hanging sign: a dark board with a pale painted anchor, on an iron bracket."""
    g = cell()
    bracket(g)
    rect(g, 6, 14, 21, 17, WD(2)); hline(g, 6, 26, 14, WD(4)); vline(g, 6, 14, 30, WD(3))
    rect(g, 7, 15, 19, 15, N(3)); hline(g, 7, 25, 15, N(4))
    a = BN(2)
    vline(g, 16, 18, 27, a); hline(g, 13, 19, 19, a); ellipse(g, 16, 16.5, 1.2, 1.0, a); px(g, 16, 16, N(3))
    for x, y in ((11, 24), (11, 25), (12, 26), (13, 27), (14, 27), (15, 28), (17, 28), (18, 27), (19, 27), (20, 26),
                 (21, 25), (21, 24)):
        px(g, x, y, a)
    px(g, 10, 23, a); px(g, 22, 23, a); px(g, 17, 19, ST(4)); vline(g, 17, 20, 27, ST(4))
    outline(g, WD(1))
    return g


def sign_chandler():
    """The chandler's hanging sign: a cream board, a rope border, a painted ship's lantern (not lit glass)."""
    g = cell()
    bracket(g)
    rect(g, 6, 14, 21, 17, BN(1)); hline(g, 6, 26, 14, BN(2)); vline(g, 6, 14, 30, BN(2))
    for i, x in enumerate(range(6, 27)):   # rope border
        px(g, x, 14, WD(4) if i % 2 else BN(2)); px(g, x, 30, WD(3) if i % 2 else BN(1))
    for i, y in enumerate(range(14, 31)):
        px(g, 6, y, WD(4) if i % 2 else BN(2)); px(g, 26, y, WD(3) if i % 2 else BN(1))
    # painted lantern
    hline(g, 15, 17, 17, N(2)); px(g, 16, 16, N(2))
    rect(g, 13, 18, 7, 1, N(1)); rect(g, 13, 19, 7, 7, N(1)); rect(g, 14, 19, 5, 6, CN(3)); vline(g, 16, 19, 24, N(2))
    px(g, 14, 19, CN(2)); hline(g, 13, 19, 26, N(1)); hline(g, 14, 18, 27, N(2))
    for x in (9, 23):   # two little rope coils
        ellipse(g, x, 24, 2, 1.6, WD(3)); px(g, x, 24, BN(1))
    outline(g, WD(1))
    return g


def sign_mission():
    """The mission's fascia board over its door: dark board, bone lettering strokes (no legible words), a lamp
    hook."""
    g = cell()
    rect(g, 1, 20, 30, 9, N(4)); hline(g, 1, 30, 20, N(5)); hline(g, 1, 30, 28, N(2)); vline(g, 1, 20, 28, N(5))
    font.draw(g, 16 - font.width("MISSION") // 2, 22, "MISSION", BN(2), N(2))
    outline(g, N(1))
    return g


def window_box():
    """A flower box under a window: a little cozy colour (white and marigold), Moss leaves."""
    g = cell()
    rect(g, 9, 36, 14, 5, WD(3)); hline(g, 9, 22, 36, WD(4)); hline(g, 9, 22, 40, WD(1)); vline(g, 22, 36, 40, WD(2))
    px(g, 10, 41, WD(1)); px(g, 21, 41, WD(1))
    for x, h in ((10, 3), (11, 5), (12, 4), (13, 6), (14, 4), (15, 5), (16, 3), (17, 6), (18, 4), (19, 5), (20, 3),
                 (21, 4)):
        vline(g, x, 36 - h, 35, MS(2) if x % 2 else MS(1))
        px(g, x, 36 - h, MS(3))
    for x, y, c in ((11, 30, BN(2)), (13, 29, CN(3)), (15, 31, BN(2)), (17, 29, BN(2)), (19, 30, CN(3)),
                    (21, 31, BN(2)), (12, 32, CN(3)), (18, 32, BN(3))):
        px(g, x, y, c)
    outline(g, WD(1))
    return g


def shutters_open():
    """A pair of open plank shutters to flank a tall window (place the cell 8 px left of the window tile, its
    top on the window tile's top)."""
    g = cell()
    for x0 in (3, 24):
        rect(g, x0, 6, 5, 20, WD(3))
        vline(g, x0, 6, 25, WD(4)); vline(g, x0 + 4, 6, 25, WD(1)); vline(g, x0 + 2, 6, 25, WD(2))
        for y in (9, 21):
            hline(g, x0, x0 + 4, y, WD(4))
        line(g, x0, 20, x0 + 4, 10, WD(4))
        px(g, x0 + 4 if x0 < 16 else x0, 8, N(1)); px(g, x0 + 4 if x0 < 16 else x0, 23, N(1))
    outline(g, WD(1))
    return g


# ======================================================= quay props
def post(g, cx, top):
    """A timber mooring pile (8 wide) with an iron cap, rope wraps; ground at row 47."""
    x0 = cx - 4
    rect(g, x0, top, 8, 47 - top, WD(3)); vline(g, x0, top, 46, WD(4)); vline(g, x0 + 1, top, 46, WD(4))
    vline(g, x0 + 6, top, 46, WD(2)); vline(g, x0 + 7, top, 46, WD(1))
    for y in range(top + 6, 46, 5):
        px(g, x0 + 3, y, WD(2)); px(g, x0 + 4, y + 1, WD(2))
    rect(g, x0, top - 2, 8, 3, N(3)); hline(g, x0 + 1, x0 + 6, top - 3, N(4)); px(g, x0 + 1, top - 2, N(5))
    hline(g, x0, x0 + 7, top + 1, N(1))
    for y in (top + 9, top + 11):   # rope wraps
        hline(g, x0, x0 + 7, y, BN(1)); px(g, x0 + 7, y, ST(4)); px(g, x0, y, BN(2))
    hline(g, x0 + 1, x0 + 6, 47, MS(1))


def mooring_post():
    g = cell()
    post(g, 16, 25)
    outline(g, WD(1))
    return g


def mooring_post_rope():
    """The pile with a line made fast, running down toward the water (south)."""
    g = cell()
    post(g, 13, 25)
    line(g, 17, 35, 22, 41, BN(1)); line(g, 22, 41, 27, 47, BN(1)); line(g, 18, 35, 23, 41, ST(4))
    line(g, 23, 41, 28, 47, ST(4))
    outline(g, WD(1))
    return g


def pallet(g, y_top):
    """A 28 px cargo pallet (the crane's load and the cargo door's width), slats on three blocks."""
    rect(g, 2, y_top, 28, 2, WD(3)); hline(g, 2, 29, y_top, WD(4))
    for x in (2, 15, 27):
        rect(g, x, y_top + 2, 3, 3, WD(2)); px(g, x, y_top + 2, WD(3))
    hline(g, 2, 29, y_top + 5, WD(3)); hline(g, 2, 29, y_top + 6, WD(2))
    for x in range(5, 27, 6):
        px(g, x, y_top, WD(2))


def sack(g, x, y, w=10, h=8):
    ellipse(g, x + w / 2 - 0.5, y + h / 2, w / 2, h / 2, BN(1))
    hline(g, x + 2, x + w - 3, y + 1, BN(2)); px(g, x + 1, y + 2, BN(2))
    hline(g, x + 2, x + w - 2, y + h - 1, ST(4)); px(g, x + w - 1, y + h // 2, ST(4))
    px(g, x + w // 2, y, WD(3)); px(g, x + w // 2 - 1, y, WD(3))   # the tie


def pallet_sacks():
    g = cell()
    pallet(g, 40)
    for x in (2, 11, 20):
        sack(g, x, 32)
    for x in (6, 15):
        sack(g, x, 25)
    sack(g, 11, 19, 9, 7)
    px(g, 8, 36, N(5)); px(g, 9, 36, N(5)); px(g, 24, 35, WD(3))   # stencil marks
    outline(g, WD(1))
    return g


def crate(g, x, y, w, h, mark=False):
    rect(g, x, y, w, h, WD(3)); hline(g, x, x + w - 1, y, WD(4)); hline(g, x, x + w - 1, y + 1, WD(4))
    for xx in (x, x + w // 2, x + w - 1):
        vline(g, xx, y + 2, y + h - 1, WD(2))
    hline(g, x, x + w - 1, y + h // 2 + 1, WD(2))
    hline(g, x, x + w - 1, y + h - 1, WD(1)); vline(g, x + w - 1, y, y + h - 1, WD(1))
    if mark:
        hline(g, x + 2, x + 4, y + 4, BN(1)); vline(g, x + 3, y + 4, y + 7, BN(1)); px(g, x + 2, y + 7, BN(1))
        px(g, x + 4, y + 7, BN(1))


def pallet_crates():
    g = cell()
    pallet(g, 40)
    crate(g, 3, 27, 13, 13, mark=True); crate(g, 16, 27, 13, 13)
    crate(g, 9, 15, 14, 12)
    for x in (8, 23):   # the lashing
        vline(g, x, 16, 39, BN(1))
    hline(g, 3, 28, 33, BN(1))
    outline(g, WD(1))
    return g


def cargo_sling():
    """A netted load of three barrels on a pallet, the sling's iron ring on top: waiting for the crane's hook."""
    g = cell()
    pallet(g, 40)
    for x in (3, 12, 21):   # barrels standing
        rect(g, x, 26, 8, 14, WD(3)); vline(g, x, 26, 39, WD(4)); vline(g, x + 7, 26, 39, WD(1))
        vline(g, x + 1, 26, 39, WD(4)); ellipse(g, x + 3.5, 26, 3.6, 1.2, WD(2)); hline(g, x + 1, x + 6, 26, WD(1))
        for y in (29, 36):
            hline(g, x, x + 7, y, N(2))
    for x0 in (3, 28):              # the sling's two legs, up to the ring
        line(g, x0, 27, 15 if x0 < 16 else 16, 12, BN(1))
    line(g, 12, 26, 15, 12, BN(1)); line(g, 20, 26, 16, 12, BN(1))
    for y in (27, 33):              # the net's cords round the barrels
        hline(g, 2, 29, y, BN(1))
    for x in range(4, 29, 4):
        line(g, x, 27, x + 2, 33, ST(4))
    ellipse(g, 15.5, 9.5, 2.6, 2.6, ST(4)); ellipse(g, 15.5, 9.5, 1.4, 1.4, None); px(g, 14, 8, ST(5))
    px(g, 17, 11, ST(2))
    outline(g, WD(1))
    return g


def pump():
    """A cast-iron street pump: fluted column, cap, curved handle, spout, on a stone base with a drain."""
    g = cell()
    rect(g, 7, 41, 18, 6, ST(3)); hline(g, 7, 24, 41, ST(4)); hline(g, 7, 24, 46, ST(2)); vline(g, 24, 41, 46, ST(2))
    rect(g, 9, 43, 6, 2, N(2)); px(g, 10, 43, N(5))   # drain grate under the spout
    rect(g, 13, 14, 7, 27, N(4)); vline(g, 13, 14, 40, N(5)); vline(g, 14, 14, 40, N(6)); vline(g, 18, 14, 40, N(3))
    vline(g, 19, 14, 40, N(2)); vline(g, 16, 16, 38, N(3))
    rect(g, 12, 38, 9, 3, N(3)); hline(g, 12, 20, 38, N(5))
    rect(g, 12, 11, 9, 3, N(3)); hline(g, 12, 20, 11, N(5)); hline(g, 13, 19, 10, N(4))
    ellipse(g, 16, 8, 2.4, 2.0, N(4)); px(g, 15, 7, N(6)); px(g, 16, 5, N(3))   # cap and finial
    rect(g, 7, 24, 6, 2, N(3)); hline(g, 7, 12, 24, N(5)); rect(g, 7, 26, 2, 3, N(3)); px(g, 7, 29, N(2))  # spout
    for i, (x, y) in enumerate(((20, 18), (21, 17), (22, 16), (23, 16), (24, 17), (25, 18), (26, 20), (27, 22),
                                (27, 24))):  # the handle
        px(g, x, y, N(3)); px(g, x, y + 1, N(2))
    px(g, 27, 26, N(5)); px(g, 27, 25, N(3))
    px(g, 8, 31, N(6)); px(g, 8, 34, N(6))   # drip
    outline(g, N(1))
    return g


def trough():
    """A stone horse trough seen from above at 3/4: a thick rim around still water (a moonlit glint), the
    front face below."""
    g = cell()
    rect(g, 3, 28, 26, 18, ST(3))
    hline(g, 3, 28, 28, ST(5)); vline(g, 3, 28, 45, ST(4)); vline(g, 28, 28, 45, ST(2))
    rect(g, 6, 30, 20, 7, N(4)); hline(g, 6, 25, 30, N(2)); vline(g, 6, 30, 36, N(2))
    hline(g, 7, 25, 31, N(3)); px(g, 10, 33, N(6)); px(g, 11, 33, N(7)); px(g, 12, 33, N(6)); px(g, 20, 34, N(5))
    px(g, 17, 35, N(5))
    hline(g, 3, 28, 37, ST(4)); hline(g, 3, 28, 38, ST(4)); hline(g, 4, 27, 39, ST(2))
    for x in (9, 16, 23):
        vline(g, x, 40, 44, ST(2))
    hline(g, 3, 28, 45, ST(2)); hline(g, 3, 28, 46, ST(1))
    px(g, 5, 44, MS(1)); px(g, 6, 44, MS(2)); px(g, 26, 43, MS(1)); px(g, 4, 45, MS(1))
    outline(g, ST(1))
    return g


def hatch_frame(g):
    """The granite kerb around the canal hatch (28 x 20 at 3/4), lit top and left edges."""
    rect(g, 2, 27, 28, 20, ST(3))
    hline(g, 2, 29, 27, ST(5)); hline(g, 2, 29, 28, ST(4)); vline(g, 2, 27, 46, ST(5)); vline(g, 3, 28, 45, ST(4))
    hline(g, 2, 29, 46, ST(2)); vline(g, 29, 27, 46, ST(2))
    for x in (9, 22):
        px(g, x, 27, ST(2)); px(g, x, 46, ST(1))


def canal_hatch_closed():
    """The canal hatch, shut: an iron grating in a granite kerb, a hinge bar to the north, a ring handle to the
    south; through the grating, the top rungs of the ladder going down. Flat (floor layer)."""
    g = cell()
    hatch_frame(g)
    rect(g, 5, 30, 22, 14, N(1))      # the shaft below, dark
    vline(g, 11, 30, 43, ST(3)); vline(g, 20, 30, 43, ST(3))
    for y in (33, 37, 41):            # ladder rungs seen through the bars
        hline(g, 11, 20, y, ST(5)); hline(g, 11, 20, y + 1, ST(3))
    for x in range(5, 27, 4):         # the grating: iron bars, lit on their left
        vline(g, x, 30, 43, N(6)); vline(g, x + 1, 30, 43, N(4))
    for y in (30, 43):
        hline(g, 5, 26, y, N(4))
    hline(g, 5, 26, 30, N(6))
    rect(g, 4, 29, 24, 1, N(2))       # rim
    rect(g, 6, 28, 20, 2, N(3)); hline(g, 6, 25, 28, N(5))   # hinge bar
    for x in (7, 24):
        px(g, x, 28, ST(4))
    ellipse(g, 16, 44.5, 2.2, 1.4, ST(4)); px(g, 16, 44, N(1)); px(g, 15, 44, N(1)); px(g, 15, 43, ST(5))  # ring
    vline(g, 4, 30, 44, N(2)); vline(g, 27, 30, 44, N(1))
    return g


def canal_hatch_open():
    """The canal hatch, open: the grating swung up and back on its hinge (its underside to us), the shaft and
    its iron ladder going down into the dark, a glint of canal water far below. Its kerb is exactly the closed
    hatch's, so swapping the two never moves it."""
    g = cell()
    # the lid, standing up behind the opening: underside ribs and grating, rim lit on the left (outlined alone)
    rect(g, 4, 7, 24, 20, N(3))
    for x in range(5, 27, 4):
        vline(g, x, 8, 25, N(1)); vline(g, x + 1, 8, 25, N(4))
    for y in (8, 16, 25):
        hline(g, 4, 27, y, N(4))
    vline(g, 4, 7, 26, N(5)); hline(g, 4, 27, 7, N(5)); vline(g, 27, 7, 26, N(2))
    ellipse(g, 16, 10.5, 2.2, 1.4, ST(4)); px(g, 16, 10, N(1)); px(g, 15, 10, N(1)); px(g, 15, 9, ST(5))
    outline(g, N(1))
    hatch_frame(g)
    rect(g, 4, 29, 24, 16, N(1))
    vline(g, 11, 29, 44, ST(3)); vline(g, 20, 29, 44, ST(3)); vline(g, 12, 29, 44, ST(2)); vline(g, 21, 29, 44, ST(1))
    for y, c, c2 in ((31, ST(5), ST(3)), (35, ST(4), ST(2)), (39, N(5), N(3)), (43, N(4), N(2))):
        hline(g, 11, 21, y, c); hline(g, 11, 21, y + 1, c2)
    hline(g, 11, 12, 29, ST(5)); hline(g, 20, 21, 29, ST(4))
    px(g, 7, 43, N(6)); px(g, 8, 43, N(5)); px(g, 24, 42, N(5))      # water glint far below
    vline(g, 4, 29, 44, N(3)); hline(g, 4, 27, 29, N(2))
    rect(g, 6, 26, 20, 2, N(3)); hline(g, 6, 25, 26, N(5)); px(g, 7, 26, ST(4)); px(g, 24, 26, ST(4))  # hinge bar
    return g


def shift_down(g, n):
    return [[None] * len(g[0]) for _ in range(n)] + g[:-n]


FACADE = [("door_shop", door_shop()), ("door_tavern", door_tavern()), ("door_mission", door_mission()),
          ("door_plain", door_plain()), ("door_side_sable", door_side_sable()), ("sign_anchor", sign_anchor()),
          ("sign_chandler", sign_chandler()), ("sign_mission", sign_mission()), ("window_box", window_box()),
          ("shutters_open", shutters_open())]
QUAY = [("mooring_post", mooring_post()), ("mooring_post_rope", mooring_post_rope()),
        ("pallet_sacks", pallet_sacks()), ("pallet_crates", pallet_crates()), ("cargo_sling", cargo_sling()),
        ("pump", pump()), ("trough", trough()), ("canal_hatch_closed", shift_down(canal_hatch_closed(), 1)),
        ("canal_hatch_open", shift_down(canal_hatch_open(), 1))]

ATLASES = [
    ("slice_facade_props", FACADE, (32, 48), 5, "M14 facade props: framed doors, signs, shutters, window box",
     "art_source/props/"),
    ("slice_quay_props", QUAY, (32, 48), 9, "M14 quay street furniture and the canal hatch (closed, open)",
     "art_source/props/"),
]
try:
    import large
    ATLASES += large.ATLASES
except ImportError:
    pass

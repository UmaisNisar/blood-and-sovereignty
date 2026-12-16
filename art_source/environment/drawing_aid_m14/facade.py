"""M14 facade tile kit (16x16), Claude's drawing aid. Materials, roofs, edges and overlay pieces that stack into
intentional 1890s northern-European quay buildings. Builds on the approved M3 street tiles (read, never changed).
Tiles have no outline (Art Bible 4.2); light from the top left. Overlay tiles are transparent where the wall or
roof beneath shows. Candle 4-6 only on lit glass (prop_glow.gdshader keeps exactly those bright)."""
import random
import sys
sys.path.insert(0, "R:/repos/blood-and-sovereignty/reports/m13_env")
from pixlib import *  # noqa: E402,F401

M3S = load_map(ROOT + "art_source/environment/street_tiles.txt")
BRICK_A, BRICK_B = M3S["brick_a"], M3S["brick_b"]
FLAG = M3S["flagstone_a"]


def t(c=None):
    return grid(16, 16, c)


# ---------------------------------------------------------------- wall materials
def render(seed, patch=False):
    """Whitewashed lime render (the seamen's mission): pale, cool-shaded, a few hairline cracks."""
    r = random.Random(seed)
    g = t(BN(1))
    for _ in range(14):
        px(g, r.randrange(16), r.randrange(16), ST(5))
    for _ in range(9):
        px(g, r.randrange(16), r.randrange(16), ST(4))
    x = r.randrange(3, 13)
    for y in range(r.randrange(2, 6), r.randrange(9, 13)):   # a hairline crack wandering down
        px(g, x, y, ST(4))
        if r.random() < 0.3:
            x += r.choice((-1, 1))
    if patch:   # render fallen away: two courses of the M3 brick show through, a lit lower lip
        for y in range(9, 14):
            for xx in range(2, 9):
                if not ((y == 9 and xx in (2, 8)) or (y == 13 and xx in (2, 8))):
                    g[y][xx] = BRICK_A[y][xx]
        hline(g, 3, 7, 14, BN(2)); px(g, 2, 13, BN(2)); px(g, 8, 13, ST(4))
    return g


def boards(seed, replaced=False):
    """Painted board-and-batten (faded blue-grey paint, Night 4-7): vertical boards, a lit batten every 4 px
    with its shadow, nail heads in two rows; reads as timber, never as brick courses."""
    r = random.Random(seed)
    g = t()
    for x in range(16):
        k = x % 4
        vline(g, x, 0, 15, (N(7) if k == 0 else N(4) if k == 1 else N(6)))
    for x in range(0, 16, 4):
        for y in (3, 11):
            px(g, x, y, ST(3))
    for _ in range(7):   # worn paint
        x = r.randrange(16)
        if x % 4 in (2, 3):
            px(g, x, r.randrange(16), N(5))
    if replaced:   # one newer, unpainted board
        for x in (6, 7):
            vline(g, x, 0, 15, WD(3))
        vline(g, 6, 0, 15, WD(4)); px(g, 7, 3, ST(3)); px(g, 7, 11, ST(3))
    return g


def render_plinth():
    """Render over a tarred base band (the usual damp-proof plinth): Night 2-3 with a stone sill course."""
    g = render(31)
    hline(g, 0, 15, 8, ST(5)); hline(g, 0, 15, 9, ST(3)); hline(g, 0, 15, 10, N(1))
    rect(g, 0, 11, 16, 5, N(3)); hline(g, 0, 15, 11, N(4))
    for x in (3, 4, 11):
        px(g, x, 14, MS(1))
    hline(g, 0, 15, 15, N(2))
    return g


def boards_plinth():
    g = boards(7)
    hline(g, 0, 15, 9, N(1)); hline(g, 0, 15, 10, ST(4)); rect(g, 0, 11, 16, 4, ST(3)); hline(g, 0, 15, 15, ST(1))
    for x in (6, 14):
        vline(g, x, 11, 14, ST(2))
    px(g, 2, 12, ST(4)); px(g, 9, 13, MS(1))
    return g


# ---------------------------------------------------------------- roofs
def slate(seed, moss=False):
    """Slate roof seen from above at 3/4: 4 px courses, staggered joints, a wet glint here and there."""
    r = random.Random(seed)
    g = t()
    for y in range(16):
        k = y % 4
        hline(g, 0, 15, y, (N(5) if k == 0 else N(4) if k in (1, 2) else N(2)))
    for y0 in range(0, 16, 4):
        off = 0 if (y0 // 4) % 2 == 0 else 3
        for x in range(off, 16, 6):
            vline(g, x, y0, y0 + 2, N(3))
    for _ in range(3):
        x, y0 = r.randrange(16), r.randrange(4) * 4
        px(g, x, y0, N(6))
    for _ in range(4):   # a few darker, older slates
        x, y0 = r.randrange(15), r.randrange(4) * 4
        hline(g, x, min(15, x + 1), y0 + 1, N(3))
    if moss:
        for x, y in ((2, 6), (3, 6), (3, 5), (11, 14), (12, 14), (12, 13), (7, 2)):
            px(g, x, y, MS(1))
        px(g, 3, 5, MS(2))
    return g


def pantile(seed):
    """Weathered clay pantiles (warm, for the tavern): rolls every 4 px, a shadow line under each course."""
    r = random.Random(seed)
    g = t()
    for y in range(16):
        course = y % 5
        for x in range(16):
            k = x % 4
            if course == 4:
                c = WD(1) if k != 0 else WD(2)
            elif k == 0:
                c = WD(4) if course < 2 else WD(3)
            elif k == 3:
                c = WD(2)
            else:
                c = WD(3)
            g[y][x] = c
    for _ in range(4):
        x, y = r.randrange(4) * 4 + 1, r.randrange(3) * 5 + 1
        px(g, x, y, CN(2)); px(g, x + 1, y, CN(2)); px(g, x, y + 1, CN(1))
    return g


def roof_ridge():
    """Overlay for a roof's top row: the ridge capping and its shadow (Stone)."""
    g = t()
    hline(g, 0, 15, 0, ST(4)); hline(g, 0, 15, 1, ST(3)); hline(g, 0, 15, 2, ST(2)); hline(g, 0, 15, 3, N(1))
    for x in (0, 5, 10, 15):
        px(g, x, 1, ST(2))
    for x in (1, 6, 11):
        px(g, x, 0, ST(5))
    return g


def roof_eaves():
    """Overlay for a roof's bottom row: the last course's lit lip, the fascia board and the iron gutter."""
    g = t()
    hline(g, 0, 15, 10, N(6)); hline(g, 0, 15, 11, N(2))
    hline(g, 0, 15, 12, WD(3)); hline(g, 0, 15, 13, WD(2))
    hline(g, 0, 15, 14, N(5)); hline(g, 0, 15, 15, N(1))
    for x in (3, 11):
        px(g, x, 14, N(3))
    return g


def wall_eaves_shadow():
    """Overlay for the top wall row under eaves: the overhang's shadow, solid then broken."""
    g = t()
    hline(g, 0, 15, 0, N(1)); hline(g, 0, 15, 1, N(2))
    for x in range(0, 16, 2):
        px(g, x, 2, N(2))
    return g


def parapet(left):
    """Overlay: a brick firewall rising through the roofs between two houses, with a stone coping."""
    g = t()
    x0 = 0 if left else 11
    for y in range(16):
        for x in range(x0, x0 + 5):
            g[y][x] = BRICK_A[y][x]
    vline(g, x0, 0, 15, WD(3) if left else WD(2))
    vline(g, x0 + 4, 0, 15, WD(1))
    hline(g, x0, x0 + 4, 0, ST(4)); hline(g, x0, x0 + 4, 1, ST(3))
    vline(g, x0 + 5 if left else x0 - 1, 0, 15, N(1))     # its shadow on the roof beside it
    return g


def dormer(lit):
    """Overlay on a roof: a small dormer, its own slate cap, timber cheeks and a window."""
    g = t()
    # cap (a little gable roof)
    for i in range(5):
        hline(g, 7 - i - 1, 8 + i, 2 + i, N(5) if i < 2 else N(4))
    hline(g, 1, 14, 7, N(2))
    rect(g, 3, 8, 10, 7, WD(2)); vline(g, 3, 8, 14, WD(3)); vline(g, 12, 8, 14, WD(1))
    rect(g, 5, 9, 6, 5, N(1))
    if lit:
        rect(g, 5, 9, 6, 5, CN(5)); vline(g, 7, 9, 13, WD(2)); hline(g, 5, 10, 11, WD(2)); px(g, 5, 9, CN(6))
        px(g, 6, 9, CN(6)); hline(g, 8, 10, 13, CN(4))
    else:
        rect(g, 5, 9, 6, 5, N(2)); vline(g, 7, 9, 13, WD(1)); hline(g, 5, 10, 11, WD(1)); px(g, 9, 10, N(5))
    hline(g, 2, 13, 15, N(2))
    return g


def chimney(top):
    """Overlay: a brick chimney stack on a roof. The top tile has the stone cap and two clay pots; the stack
    tile extends it downward and meets the slates with a lead apron."""
    g = t()
    x0, x1 = 4, 12
    y0 = 6 if top else 0
    y1 = 15 if top else 11
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g[y][x] = BRICK_B[y][x]
    vline(g, x0, y0, y1, WD(3)); vline(g, x1, y0, y1, WD(1))
    if top:
        rect(g, x0 - 1, 4, x1 - x0 + 3, 2, ST(3)); hline(g, x0 - 1, x1 + 1, 4, ST(4)); hline(g, x0 - 1, x1 + 1, 6, N(1))
        for px0 in (6, 9):   # two clay pots
            rect(g, px0, 1, 2, 3, WD(3)); px(g, px0, 1, WD(4)); px(g, px0 + 1, 3, WD(2)); px(g, px0, 0, WD(1))
            px(g, px0 + 1, 0, WD(1))
    else:
        rect(g, x0 - 1, 12, x1 - x0 + 3, 2, ST(2)); hline(g, x0 - 1, x1 + 1, 12, ST(3))
        hline(g, x0, x1 + 2, 14, N(1))
    return g


# ---------------------------------------------------------------- wall details (overlays)
def cornice_stone():
    g = t()
    hline(g, 0, 15, 0, ST(5)); hline(g, 0, 15, 1, ST(4)); hline(g, 0, 15, 2, ST(3)); hline(g, 0, 15, 3, ST(2))
    for x in range(0, 16, 3):   # dentils
        px(g, x, 4, ST(4)); px(g, x + 1, 4, ST(3)); px(g, x + 2, 4, N(2))
        px(g, x, 5, ST(3)); px(g, x + 1, 5, ST(2)); px(g, x + 2, 5, N(2))
    hline(g, 0, 15, 6, N(2))
    return g


def string_course():
    g = t()
    hline(g, 0, 15, 6, ST(5)); hline(g, 0, 15, 7, ST(4)); hline(g, 0, 15, 8, ST(3)); hline(g, 0, 15, 9, N(2))
    for x in (5, 13):
        vline(g, x, 7, 8, ST(2))
    return g


def quoin(left):
    """Overlay: dressed stone quoins at a building's corner, long and short blocks alternating."""
    g = t()
    for i, y0 in enumerate((0, 4, 8, 12)):
        w = 7 if i % 2 == 0 else 4
        xs = range(0, w) if left else range(16 - w, 16)
        for y in range(y0, y0 + 3):
            for x in xs:
                g[y][x] = ST(3)
        for x in xs:
            g[y0][x] = ST(4)
        edge = (w if left else 15 - w)
        vline(g, edge, y0, y0 + 3, N(2))
        if left:
            vline(g, 0, y0, y0 + 2, ST(5) if i % 2 == 0 else ST(4))
        else:
            vline(g, 15, y0, y0 + 2, ST(2))
        for x in xs:
            g[y0 + 3][x] = ST(1)
    return g


def damp_moss():
    """Overlay for a plinth row: damp creeping up from the quay and a little moss at the foot."""
    g = t()
    for x, h in ((0, 2), (1, 3), (2, 2), (3, 4), (4, 3), (5, 1), (9, 2), (10, 3), (11, 2), (12, 1), (14, 2), (15, 3)):
        for y in range(15 - h, 16):
            px(g, x, y, N(3) if y < 15 else MS(1))
    for x in (1, 3, 10, 15):
        px(g, x, 15, MS(2))
    px(g, 3, 14, MS(2))
    return g


def drainpipe(kind):
    """Overlay: a cast-iron rainwater pipe (3 px, lit on the left). head: the hopper under the gutter;
    pipe: a straight run with a bracket; shoe: its foot turning out over the gutter stones."""
    g = t()
    y0, y1 = (6, 15) if kind == "head" else (0, 15) if kind == "pipe" else (0, 11)
    vline(g, 6, y0, y1, N(5)); vline(g, 7, y0, y1, N(3)); vline(g, 8, y0, y1, N(2)); vline(g, 9, y0, y1, N(1))
    if kind == "head":
        rect(g, 5, 1, 6, 4, N(3)); hline(g, 5, 10, 1, N(5)); vline(g, 5, 1, 4, N(4)); vline(g, 10, 1, 4, N(1))
        hline(g, 6, 9, 4, N(2)); hline(g, 6, 9, 5, N(1)); px(g, 7, 2, N(1))
    if kind in ("pipe", "head"):
        hline(g, 5, 10, 11, N(1)); px(g, 5, 11, ST(3))
    if kind == "shoe":
        hline(g, 5, 10, 4, N(1))
        rect(g, 6, 12, 7, 2, N(3)); hline(g, 6, 12, 12, N(5)); hline(g, 6, 12, 14, N(1)); px(g, 13, 13, N(1))
        px(g, 13, 15, N(6)); px(g, 14, 15, N(5))
    return g


def window_tall(state):
    """16x32 overlay: a tall sash window in a stone surround (lintel with keystone, sill), lit or dark, or with
    its shutters closed. Returns the two tiles (top, bottom)."""
    g = grid(16, 32)
    # lintel and keystone
    rect(g, 2, 2, 12, 3, ST(3)); hline(g, 2, 13, 2, ST(4)); hline(g, 2, 13, 5, N(2))
    rect(g, 7, 1, 2, 4, ST(5)); px(g, 8, 4, ST(4))
    # reveal and frame
    rect(g, 3, 6, 10, 20, N(1))
    rect(g, 4, 6, 8, 19, WD(2) if state != "lit" else WD(2))
    if state == "lit":
        rect(g, 5, 7, 6, 8, CN(5)); rect(g, 5, 16, 6, 8, CN(4))
        vline(g, 7, 7, 23, WD(2)); px(g, 8, 7, CN(6)); px(g, 5, 7, CN(6)); px(g, 6, 7, CN(6)); px(g, 5, 8, CN(6))
        hline(g, 4, 11, 15, WD(3))           # meeting rail
        px(g, 5, 9, BN(2)); px(g, 10, 9, BN(2)); px(g, 5, 10, BN(2)); px(g, 10, 10, BN(2))   # lace at the corners
        hline(g, 5, 10, 23, CN(3))
    elif state == "dark":
        rect(g, 5, 7, 6, 8, N(3)); rect(g, 5, 16, 6, 8, N(2))
        vline(g, 7, 7, 23, WD(1)); hline(g, 4, 11, 15, WD(2))
        px(g, 9, 8, N(6)); px(g, 10, 9, N(5)); px(g, 6, 17, N(4))   # a moonlit glint
    else:   # shuttered: two plank leaves with a Z brace
        rect(g, 4, 6, 8, 19, WD(3))
        vline(g, 7, 6, 24, WD(1)); vline(g, 8, 6, 24, WD(1))
        for x in (5, 10):
            vline(g, x, 6, 24, WD(2))
        line(g, 4, 21, 6, 9, WD(4)); line(g, 9, 9, 11, 21, WD(4))
        for y in (9, 21):
            hline(g, 4, 6, y, WD(4)); hline(g, 9, 11, y, WD(4))
        px(g, 6, 15, ST(4)); px(g, 9, 15, ST(4))
    vline(g, 3, 6, 25, N(2)); vline(g, 12, 6, 25, N(1))
    # sill
    rect(g, 2, 25, 12, 2, ST(4)); hline(g, 2, 13, 25, ST(5)); hline(g, 2, 13, 27, N(2)); hline(g, 3, 12, 28, N(2))
    for x in range(3, 13, 2):
        px(g, x, 28, None)
    return [g[0:16], g[16:32]]


def window_small(lit):
    """16x16 overlay: a small upper or attic window, lintel and sill."""
    g = t()
    rect(g, 3, 1, 10, 2, ST(3)); hline(g, 3, 12, 1, ST(4)); hline(g, 3, 12, 3, N(2))
    rect(g, 4, 4, 8, 8, N(1)); rect(g, 5, 4, 6, 7, CN(5) if lit else N(3))
    vline(g, 7, 4, 10, WD(2) if lit else WD(1)); hline(g, 5, 10, 7, WD(2) if lit else WD(1))
    if lit:
        px(g, 5, 4, CN(6)); px(g, 6, 4, CN(6)); hline(g, 8, 10, 10, CN(4))
    else:
        px(g, 9, 5, N(6)); px(g, 10, 6, N(5))
    rect(g, 3, 12, 10, 1, ST(5)); hline(g, 3, 12, 13, ST(3)); hline(g, 4, 11, 14, N(2))
    return g


def awning(part):
    """Overlay: a striped canvas awning (Bone and Night 5) seen from above at 3/4: the iron fixing rail at the
    wall, canvas falling forward and darkening, a scalloped valance. l, m and r pieces."""
    g = t()
    hline(g, 0, 15, 0, N(1)); hline(g, 0, 15, 1, N(3))
    for y in range(2, 11):
        for x in range(16):
            stripe = (x // 3) % 2 == 0
            if y < 6:
                c = BN(2) if stripe else N(6)
            elif y < 9:
                c = BN(1) if stripe else N(5)
            else:
                c = ST(4) if stripe else N(4)
            g[y][x] = c
    for x in range(16):   # valance scallops, 4 px each
        k = x % 4
        stripe = (x // 3) % 2 == 0
        px(g, x, 11, ST(4) if stripe else N(4))
        if k in (1, 2):
            px(g, x, 12, ST(3) if stripe else N(3))
        if k == 0:
            px(g, x, 12, N(1))
    for x in range(16):
        if x % 4 in (1, 2):
            px(g, x, 13, N(1))
    if part == "l":
        for y in range(1, 14):   # side cheek, in shadow
            for x in range(0, max(0, 3 - y // 5)):
                g[y][x] = None
        vline(g, 2, 2, 12, N(2)); vline(g, 1, 3, 11, N(3))
        line(g, 0, 1, 2, 12, N(1))
        px(g, 0, 0, N(1))
    if part == "r":
        for y in range(1, 14):
            for x in range(13 + y // 5, 16):
                g[y][x] = None
        vline(g, 13, 2, 12, N(1)); vline(g, 14, 3, 11, N(2))
        line(g, 15, 1, 13, 12, N(1))
    return g


def gable_stepped():
    """48x32 overlay (3x2 tiles): a stepped brick gable rising above the eaves line. Every step has a pale stone
    coping on its tread and its riser, so the stepped silhouette reads at night; iron wall anchors, a round loft
    window lit warm, and a hoist beam. Transparent around its steps (paint a roof behind it)."""
    g = grid(48, 32)
    steps = [(17, 30, 0), (11, 36, 7), (5, 42, 14), (0, 47, 21)]
    for x0, x1, y0 in steps:
        for y in range(y0, 32):
            for x in range(x0, x1 + 1):
                g[y][x] = BRICK_A[y % 16][x % 16]
    for x0, x1, y0 in steps:   # copings: tread (lit) and both risers
        hline(g, x0, x1, y0, ST(5)); hline(g, x0, x1, y0 + 1, ST(4)); hline(g, x0 + 1, x1 - 1, y0 + 2, WD(1))
        vline(g, x0, y0, y0 + 6, ST(4)); vline(g, x0 + 1, y0 + 1, y0 + 6, ST(3))
        vline(g, x1, y0, y0 + 6, ST(3)); vline(g, x1 - 1, y0 + 1, y0 + 6, ST(2))
    rect(g, 22, 0, 4, 1, ST(5)); px(g, 23, 0, BN(2))
    # round loft window, lit, in a stone ring
    ellipse(g, 23.5, 14.5, 4.4, 4.4, ST(4))
    ellipse(g, 23.5, 14.5, 3.2, 3.2, N(1))
    ellipse(g, 23.5, 14.7, 2.4, 2.4, CN(5))
    px(g, 22, 12, CN(6)); px(g, 21, 13, CN(6)); vline(g, 23, 12, 17, WD(2)); hline(g, 21, 26, 14, WD(2))
    hline(g, 22, 25, 17, CN(4)); px(g, 20, 11, ST(5)); px(g, 21, 10, ST(5))
    # iron wall anchors (S-shaped tie ends), Night 1
    for ax, ay in ((14, 24), (33, 24), (20, 6), (27, 6)):
        px(g, ax, ay, N(1)); px(g, ax + 1, ay - 1, N(1)); px(g, ax - 1, ay + 1, N(1)); px(g, ax, ay + 1, N(1))
        px(g, ax, ay - 1, N(1))
    # hoist beam jutting below the window
    rect(g, 22, 22, 4, 2, WD(3)); hline(g, 22, 25, 22, WD(4)); hline(g, 22, 25, 24, WD(1)); vline(g, 24, 25, 27, N(2))
    px(g, 24, 28, N(1)); px(g, 23, 29, N(1)); px(g, 25, 29, N(1))
    return split(g, 16, 16)


def gable_plain():
    """48x32 overlay (3x2 tiles): a pitched render gable with timber bargeboards and a finial, a small lit
    window; for render or boarded houses."""
    g = grid(48, 32)
    for y in range(32):
        half = int(y * 24 / 31)
        for x in range(23 - half, 25 + half):
            if 0 <= x < 48:
                g[y][x] = BN(1)
    r = random.Random(5)
    for _ in range(20):
        x, y = r.randrange(48), r.randrange(32)
        if g[y][x] is not None:
            px(g, x, y, ST(5) if r.random() < 0.6 else ST(4))
    for y in range(32):   # bargeboards, 2 px, lit on the left slope
        half = int(y * 24 / 31)
        for d, c in ((0, WD(4)), (1, WD(3)), (2, WD(1))):
            px(g, 23 - half + d, y, c)
        for d, c in ((0, WD(1)), (1, WD(2)), (2, WD(1))):
            px(g, 24 + half - d, y, c)
    rect(g, 23, 0, 2, 3, WD(3)); px(g, 23, 0, WD(4)); px(g, 24, 3, WD(1))   # finial
    # small lit window with lintel and sill
    rect(g, 19, 13, 10, 2, ST(3)); hline(g, 19, 28, 13, ST(4))
    rect(g, 20, 15, 8, 8, N(1)); rect(g, 21, 15, 6, 7, CN(5)); vline(g, 23, 15, 21, WD(2)); hline(g, 21, 26, 18, WD(2))
    px(g, 21, 15, CN(6)); px(g, 22, 15, CN(6)); hline(g, 24, 26, 21, CN(4))
    rect(g, 19, 23, 10, 1, ST(5)); hline(g, 20, 27, 24, N(2))
    # a timber collar tie across the base of the gable
    hline(g, 4, 43, 29, WD(3)); hline(g, 4, 43, 30, WD(1))
    return split(g, 16, 16)


def step(right):
    """A stone doorstep at the foot of a 32 px door, on the M3 flagstone: the top row against the plinth."""
    g = copy(FLAG)
    xs = range(0, 16) if right else range(0, 16)
    for x in xs:
        g[0][x] = ST(5); g[1][x] = ST(4); g[2][x] = ST(4); g[3][x] = ST(4); g[4][x] = ST(2); g[5][x] = N(2)
    if right:
        vline(g, 15, 0, 4, ST(2)); px(g, 15, 5, N(2))
        for x in (6,):
            px(g, x, 3, ST(3))
    else:
        vline(g, 0, 0, 4, ST(5)); px(g, 9, 2, ST(3))
    return g


def brick_band():
    """Overlay for brick fronts: a projecting header course with a dentil (sawtooth) row, between storeys."""
    g = t()
    hline(g, 0, 15, 5, WD(4)); hline(g, 0, 15, 6, WD(3)); hline(g, 0, 15, 7, WD(1))
    for x in range(0, 16, 2):
        px(g, x, 8, WD(3)); px(g, x + 1, 8, WD(1))
        px(g, x, 9, WD(2)); px(g, x + 1, 9, N(1))
    hline(g, 0, 15, 10, WD(1))
    return g


def wall_anchors():
    """Overlay: two iron wall anchors (the S-shaped ends of tie rods) for brick or render fronts."""
    g = t()
    for ax in (4, 11):
        vline(g, ax, 5, 10, N(1)); px(g, ax + 1, 5, N(1)); px(g, ax - 1, 10, N(1)); px(g, ax + 1, 4, N(1))
        px(g, ax - 1, 11, N(1)); px(g, ax, 7, N(3))
    return g


def cellar_flap():
    """Ground tile on the M3 flagstone: a tavern's pavement cellar flaps (two iron-bound leaves) for barrels."""
    g = copy(FLAG)
    rect(g, 1, 2, 14, 12, ST(1))
    for x in range(2, 14):
        for y in range(3, 13):
            g[y][x] = WD(3) if (x - 2) % 3 == 0 else WD(2)
    vline(g, 7, 3, 12, WD(1)); vline(g, 8, 3, 12, WD(1))
    hline(g, 2, 13, 3, WD(4))
    for y in (5, 10):
        hline(g, 2, 6, y, N(2)); hline(g, 9, 13, y, N(2)); px(g, 3, y, ST(4)); px(g, 12, y, ST(4))
    px(g, 6, 8, N(1)); px(g, 9, 8, N(1)); px(g, 6, 7, ST(4))
    hline(g, 1, 14, 14, ST(4))
    return g


def coal_plate():
    """Ground tile on the M3 flagstone: a round iron coal-hole cover with a cast pattern."""
    g = copy(FLAG)
    ellipse(g, 7.5, 7.5, 4.6, 4.0, ST(1))
    ellipse(g, 7.5, 7.5, 3.6, 3.0, N(3))
    for x in range(5, 11, 2):
        px(g, x, 6, N(5)); px(g, x + 1, 8, N(5))
    px(g, 5, 4, N(5)); px(g, 6, 4, N(6))
    return g


def build():
    tiles = []
    tiles += [("render_a", render(11)), ("render_b", render(12, patch=True)), ("boards_a", boards(3)),
              ("boards_b", boards(4, replaced=True)), ("render_plinth", render_plinth()),
              ("boards_plinth", boards_plinth()), ("slate_a", slate(21)), ("slate_b", slate(22, moss=True))]
    tiles += [("pantile_a", pantile(41)), ("pantile_b", pantile(42)), ("roof_ridge", roof_ridge()),
              ("roof_eaves", roof_eaves()), ("parapet_l", parapet(True)), ("parapet_r", parapet(False)),
              ("dormer_lit", dormer(True)), ("dormer_dark", dormer(False))]
    tiles += [("chimney_top", chimney(True)), ("chimney_stack", chimney(False)),
              ("eaves_shadow", wall_eaves_shadow()), ("cornice_stone", cornice_stone()),
              ("string_course", string_course()), ("quoin_l", quoin(True)), ("quoin_r", quoin(False)),
              ("damp_moss", damp_moss())]
    wl, wd, ws = window_tall("lit"), window_tall("dark"), window_tall("shut")
    tiles += [("drainpipe_head", drainpipe("head")), ("drainpipe", drainpipe("pipe")),
              ("drainpipe_shoe", drainpipe("shoe")), ("window_lit_t", wl[0]), ("window_lit_b", wl[1]),
              ("window_dark_t", wd[0]), ("window_dark_b", wd[1]), ("window_small_lit", window_small(True))]
    tiles += [("window_small_dark", window_small(False)), ("window_shut_t", ws[0]), ("window_shut_b", ws[1])]
    gs, gp = gable_stepped(), gable_plain()
    tiles += [("awning_l", awning("l")), ("awning_m", awning("m")), ("awning_r", awning("r")),
              ("brick_band", brick_band()), ("wall_anchors", wall_anchors())]
    # the two gables as contiguous 3x2 blocks (atlas columns 0-2 and 3-5 of rows 5-6)
    tiles += [("gable_step_tl", gs[0]), ("gable_step_tm", gs[1]), ("gable_step_tr", gs[2]),
              ("gable_plain_tl", gp[0]), ("gable_plain_tm", gp[1]), ("gable_plain_tr", gp[2]),
              ("step_l", step(False)), ("step_r", step(True))]
    tiles += [("gable_step_bl", gs[3]), ("gable_step_bm", gs[4]), ("gable_step_br", gs[5]),
              ("gable_plain_bl", gp[3]), ("gable_plain_bm", gp[4]), ("gable_plain_br", gp[5]),
              ("cellar_flap", cellar_flap()), ("coal_plate", coal_plate())]
    return tiles


TILES = build()

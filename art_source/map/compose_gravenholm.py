"""Gravenholm, the game-world map (M14 plan §4F): a composed plate of individually drawn buildings on living ground.

Replaces draw_gravenholm.py (roof clusters filling blocks, a plan view on parchment, archived outside the project).
Every building, tree group, field and path here is placed by hand from an explicit list; nothing fills an area with
buildings. Buildings are drawn in elevation (front wall, windows, door, roof) on top-down ground, each with a 1 px
dark outline and a short south-east shadow, from a small architectural grammar (walls, window rows, gables, hipped,
mansard and slate roofs, towers, spires, domes, colonnades). Deterministic: no randomness; a fixed hash varies small
details only.

Contracts with the renderer (ui/map/map_overlay.gd, map_canvas.gd, map_marks.gd) and the tests:
  - the plate and the district mask are text pixel maps (tools/art/render_pixel_map.gd renders them);
  - Night 6 and 7 are water and nothing else, and all water is Night 6 or 7 (`check` enforces it);
  - never on the plate: Night 5 (Adrian's pin), crimson (the mission ring), Candle 3 and 4 (home; the Old Town mask
    colour), the family accents;
  - Q-51: public geography and landmarks only; private places are ordinary anonymous buildings; no text at all;
  - the mask uses the same five mask colours; sea, harbour, river and moat are transparent, the canal and the pond
    belong to their district; every place's position and footprint centre lie on its own district (`--data` refuses
    to write otherwise);
  - each district name's anchor sits on calm open ground of its own district (the label and seal go there).

    py -I art_source/map/compose_gravenholm.py [--preview <dir>] [--centrepiece <dir>] [--detail <png> x y w h z]
                                               [--data]
      (no option)        write gravenholm_map.txt and gravenholm_districts.txt next to this script
      --preview <dir>    also write map_1x.png, map_3x.png and mask_1x.png (stdlib PNG writer; review aid only)
      --centrepiece <dir> also write Old Town's close-up at 1x and 3x (review aid)
      --detail <png> x y w h z  also write the plate's box (x, y, w, h) scaled z times (review aid)
      --data             also update content/world/gravenholm_map.tres: district anchors, and each place's position
                         and footprint (from the drawn buildings); ids, text, flags and `drawn` are kept as they are
    Unknown options, or an option without its values, are an error.
Then render both maps with tools/art/render_pixel_map.gd into assets/ui/map/.
"""
import math
import os
import re
import struct
import sys
import zlib

W, H = 400, 224
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))


def load_palette():
    cols = {}
    for line in open(os.path.join(ROOT, "art_source", "palette", "gravenholm.gpl"), encoding="utf-8"):
        p = line.split()
        if len(p) >= 4 and p[0].isdigit():
            cols[" ".join(p[3:-1]) if p[-1].startswith("#") else " ".join(p[3:])] = tuple(int(v) for v in p[:3])
    return cols


GPL = load_palette()
# Symbol -> palette name. Only these may appear on the plate.
SYM = {
    "0": "Night 1", "1": "Night 2", "2": "Night 3", "3": "Night 4", "W": "Night 6", "w": "Night 7",
    "T": "Stone 1", "t": "Stone 2", "S": "Stone 3", "s": "Stone 4", "z": "Stone 5",
    "K": "Wood 1", "k": "Wood 2", "h": "Wood 3", "H": "Wood 4",
    "X": "Moss 1", "M": "Moss 2", "m": "Moss 3",
    "o": "Bone 1", "p": "Bone 2", "P": "Bone 3",
    "y": "Skin start 1", "a": "Skin start 2", "b": "Skin start 3", "B": "Skin start 4", "n": "Skin start 5",
    "q": "Vampire skin 1", "e": "Vampire skin 2", "g": "Vampire skin 3", "G": "Vampire skin 4", "j": "Vampire skin 5",
    "c": "Candle 1", "C": "Candle 2",
}
FORBIDDEN = {"Night 5", "Candle 3", "Candle 4"} | {n for n in GPL if n.startswith("Crimson")} | {
    "Veyr plum", "Veyr gold", "Draven olive", "Draven iron", "Morvane verdigris", "Morvane pale green",
    "Sable charcoal", "Sable pewter"}
assert not FORBIDDEN & set(SYM.values()) and set(SYM.values()) <= set(GPL)
WATER = ("W", "w")
WET = ("sea", "river", "moat", "canal", "pond")
# Ground shadow: what each ground colour darkens to under a south-east shadow (never water).
SHADE = {"m": "M", "M": "X", "X": "1", "o": "g", "p": "o", "e": "g", "q": "e", "s": "S", "S": "t", "z": "s",
         "g": "G", "a": "b", "y": "a", "P": "p"}
MASK = {"O": ("Candle 4", "F0A033", "dist_old_town"), "H": ("Crimson 4", "B8293D", "dist_heights"),
        "L": ("Night 5", "3D5278", "dist_lowtown"), "G": ("Moss 3", "5E8C6A", "dist_garrison"),
        "C": ("Night 7", "8397B8", "dist_scholars_hill")}


def hsh(x, y, salt=0):
    """A fixed hash in [0, 1): small variation, never random."""
    n = (int(x) * 374761393 + int(y) * 668265263 + salt * 2246822519) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65536.0


def interp(pts, v, axis=1):
    """The other coordinate of polyline `pts` at `v` along `axis` (pts sorted along that axis)."""
    o = 1 - axis
    if v <= pts[0][axis]:
        return pts[0][o]
    for a, b in zip(pts, pts[1:]):
        if a[axis] <= v <= b[axis]:
            t = (v - a[axis]) / float(b[axis] - a[axis] or 1)
            return a[o] + t * (b[o] - a[o])
    return pts[-1][o]


def inside(px, py, poly):
    c = False
    for (x1, y1), (x2, y2) in zip(poly, poly[1:] + poly[:1]):
        if (y1 > py) != (y2 > py) and px < x1 + (py - y1) * (x2 - x1) / float(y2 - y1):
            c = not c
    return c


def seg_dist(px, py, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((px - a[0]) * dx + (py - a[1]) * dy) / float(dx * dx + dy * dy or 1)))
    return math.hypot(px - a[0] - t * dx, py - a[1] - t * dy)


def poly_dist(px, py, pts):
    return min(seg_dist(px, py, a, b) for a, b in zip(pts, pts[1:]))


# ------------------------------------------------------------------ geography (all [PROPOSED]) -------------------
# Land runs to the edges: woods and fields north, the sea south and south-east, the harbour basin below the quay,
# the fort's headland between the harbour and the open sea.
COAST = [(0, 0), (400, 0), (400, 184), (370, 186), (340, 188), (312, 190), (292, 194), (282, 200), (280, 210),
         (272, 221), (256, 224), (240, 221), (233, 210), (233, 196), (231, 184), (229, 174), (226, 172), (130, 172),
         (121, 177), (112, 183), (104, 189), (96, 195), (80, 198), (56, 200), (36, 199), (18, 201), (0, 200)]
RIVER = [(150, -4), (147, 8), (140, 20), (134, 32), (132, 46), (134, 60), (137, 72), (137, 86), (135, 100),
         (131, 114), (128, 128), (126, 142), (125, 156), (124, 174)]
RIVER_HALF = 3.5
MOLE = [(96, 196), (120, 201), (145, 205)]                 # the breakwater, its light at the tip
# Lowtown's canals (points, half width): the quay canal into the river mouth by the harbour, and one to the sea.
CANALS = [([(0, 169.5), (118, 169.5), (124, 172)], 2.0), ([(24, 171), (24, 187), (26, 202)], 1.6)]
POND = ((16, 103), (9, 4))                                  # the Heights park's pond: centre, radii
OLD_C, OLD_R = (205, 98), (54, 46)                         # Old Town: the town ring is this ellipse
RING = 7                                                    # the promenade (the filled moat) outside it
MOAT_ARC = (-55, 32)                                        # degrees (y down) of the moat water kept on the east
SQUARE = (170, 80, 70, 44)                                  # the great square
FOUNTAIN = (205, 104)
# District edges run along drawn features only (the mask uses these same lines):
LOW_STREET = [(2, 141), (40, 141), (70, 142), (100, 144), (116, 147), (121, 150)]   # Heights | Lowtown (x, y)
EAST_ROAD = [(239, 111), (252, 110), (266, 107), (290, 102), (330, 102), (370, 100), (400, 101)]  # Scholars | Garrison
HEDGE = [(214, 0), (217, 12), (215, 24), (218, 34), (216, 47)]     # Old Town | Scholars' Hill, north of the ring (x by y)
QUAY_LANE = [(131, 150), (148, 147), (167, 139)]                   # Old Town | Lowtown, bridge to promenade (x, y)
SE_LANE = [(244, 141), (240, 152), (234, 162), (229, 170)]         # Lowtown | Garrison, promenade to the quay (x by y)
WOOD_EDGE = [(0, 13), (20, 11), (40, 7), (60, 5), (80, 6), (92, 9), (110, 7), (126, 12), (140, 17), (152, 11),
             (176, 9), (200, 10), (226, 5), (262, 4), (300, 5), (330, 14), (346, 6), (372, 3), (400, 3)]
CLEARINGS = [(236, 0, 76, 28), (220, 0, 18, 28), (370, 0, 30, 40), (0, 0, 34, 12)]   # no wood: a label's ground and two fields
FIELDS = [(220, 6, 16, 21, "allot"), (372, 4, 27, 33, "wheat"), (318, 33, 26, 21, "allot"),
          (380, 106, 19, 30, "hay"), (2, 2, 30, 9, "wheat")]
# District names: (x, y) of the label's centre; calm ground is kept under each label and its seal (to its left).
ANCHORS = {"dist_old_town": (180, 24), "dist_heights": (36, 118), "dist_lowtown": (68, 187),
           "dist_garrison": (342, 173), "dist_scholars_hill": (278, 14)}
LABEL_HALF = {"dist_old_town": (25, 6), "dist_heights": (22, 6), "dist_lowtown": (27, 11),
              "dist_garrison": (27, 11), "dist_scholars_hill": (28, 11)}
CALM = [(ax - hx - 12, ay - hy, 2 * hx + 13, 2 * hy + 1) for d, (ax, ay) in ANCHORS.items()
        for hx, hy in [LABEL_HALF[d]]]
# Paths: (points, width, kind). Earth outside the town, cobbles in Old Town and the docks; each joins destinations.
PATHS = [
    ([(4, 53), (40, 54), (84, 55), (116, 58), (126, 64), (132, 76), (136, 90), (147, 96), (158, 98), (170, 100)],
     3, "earth"),                                                         # the Heights avenue to Old Town's west gate
    ([(62, 36), (62, 54)], 2, "earth"), ([(20, 47), (20, 53)], 2, "earth"), ([(21, 55), (21, 61)], 2, "earth"),
    ([(2, 96), (30, 95), (70, 96), (96, 101), (126, 100), (135, 92)], 2, "earth"),   # park, opera and bank fronts
    ([(64, 98), (66, 120), (64, 140)], 2, "earth"),                       # the park down to Lowtown
    ([(110, 57), (126, 55), (130, 50), (134, 44), (150, 42), (172, 40), (190, 40), (214, 42), (232, 48), (244, 52), (262, 66),
      (288, 67), (304, 67), (322, 58), (336, 46), (350, 32)], 2, "earth"),  # council, Old Town, library, university, crest
    ([(171, 80), (171, 66), (177, 54), (186, 45), (190, 40)], 2, "cobble"),    # Old Town's north lane
    (EAST_ROAD, 3, "earth"),                                              # the east road
    ([(295, 96), (295, 102)], 2, "earth"), ([(373, 93), (373, 100)], 2, "earth"),     # hospital, asylum gate
    ([(357, 102), (357, 140)], 2, "earth"),                               # by the barracks to the stables
    ([(318, 158), (310, 160), (296, 164), (282, 172), (268, 181), (260, 187)], 2, "earth"),   # south gate to the fort
    ([(205, 124), (205, 140), (203, 151), (201, 160), (201, 168)], 2, "cobble"),     # the square to the quay
    (LOW_STREET, 3, "cobble"),                                            # the Lowtown street
    (QUAY_LANE, 2, "cobble"), (SE_LANE, 2, "cobble"),                    # bridge to the promenade; to the east quay
    ([(131, 150), (131, 167)], 2, "cobble"),
    ([(2, 166), (120, 166)], 3, "cobble"),                                # the canal quay (the slice's quay)
    ([(29, 142), (29, 165)], 2, "cobble"), ([(0, 174), (98, 174)], 2, "cobble"),   # down to it; the far bank
]
BRIDGES = [((136, 90), 13, "h"), ((134, 44), 13, "h"), ((124, 150), 13, "h"), ((263, 108), 9, "h"),
           ((29, 170), 6, "v"), ((24, 174), 7, "h")]


# ------------------------------------------------------------------ the ground's kind and the districts ----------
def ring_r(x, y, extra=0):
    """Normalised radius from Old Town's centre: 1.0 on the town ring; `extra` widens the ellipse."""
    return math.hypot((x - OLD_C[0]) / float(OLD_R[0] + extra), (y - OLD_C[1]) / float(OLD_R[1] + extra))


def build_kind():
    """'sea', 'river', 'moat', 'canal', 'pond' or 'land' for every pixel."""
    k = [["land"] * W for _ in range(H)]
    (pcx, pcy), (prx, pry) = POND
    for y in range(H):
        for x in range(W):
            cx, cy = x + 0.5, y + 0.5
            if not inside(cx, cy, COAST):
                k[y][x] = "sea"
            elif poly_dist(cx, cy, RIVER) <= RIVER_HALF:
                k[y][x] = "river"
            elif any(poly_dist(cx, cy, pts) <= half for pts, half in CANALS):
                k[y][x] = "canal"
            elif ((cx - pcx) / prx) ** 2 + ((cy - pcy) / pry) ** 2 <= 1.0:
                k[y][x] = "pond"
            else:
                r, a = ring_r(cx, cy, RING), math.degrees(math.atan2(cy - OLD_C[1], cx - OLD_C[0]))
                if 0.93 < r <= 1.0 and MOAT_ARC[0] <= a <= MOAT_ARC[1]:
                    k[y][x] = "moat"
    return k


def district_at(x, y):
    """The district a land pixel belongs to. Every edge is a drawn feature: the river (Heights | the rest), the
    Lowtown street (Heights | Lowtown), the promenade ring (round Old Town), the hedge from the woods to the ring
    (Old Town's meadow | Scholars' Hill), the lane from the river bridge to the promenade (Old Town | Lowtown), the
    east road (Scholars' Hill | Garrison) and the lane from the promenade to the east quay (Lowtown | Garrison)."""
    if ring_r(x, y, RING) <= 1.0:
        return "O"
    if x < interp(RIVER, y):
        return "H" if y < interp(LOW_STREET, x, 0) else "L"
    if x < OLD_C[0]:
        if y < OLD_C[1]:
            return "O"
        return "O" if x < QUAY_LANE[-1][0] and y < interp(QUAY_LANE, x, 0) else "L"
    if y < OLD_C[1]:
        return "O" if x < interp(HEDGE, y) else "C"
    if y < interp(EAST_ROAD, x, 0):
        return "C"
    return "L" if x < interp(SE_LANE, y) else "G"


# ------------------------------------------------------------------ canvas and the sprite grammar ----------------
class Canvas:
    """The plate as palette symbols; `built` marks buildings (shadows fall only on open ground), `wet` the water
    sprites draw (the fountain), so the water check knows it is meant."""

    def __init__(self, kind):
        self.kind = kind
        self.img = [["m"] * W for _ in range(H)]
        self.built = [[False] * W for _ in range(H)]
        self.wet = set()

    def put(self, x, y, c):
        if 0 <= x < W and 0 <= y < H:
            self.img[y][x] = c

    def get(self, x, y):
        return self.img[y][x] if 0 <= x < W and 0 <= y < H else None

    def stamp(self, sp, x0, y0, outline="0", shadow=True):
        """A sprite at (x0, y0): its short south-east shadow on open ground, a 1 px outline, then its pixels."""
        own = {(x0 + x, y0 + y) for (x, y) in sp.px}
        rim = {(x + dx, y + dy) for (x, y) in own for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))} - own
        body = own | rim
        if shadow:
            for (x, y) in body:
                for sx, sy in ((x + 1, y + 1), (x + 2, y + 1)):
                    if (sx, sy) not in body and 0 <= sx < W and 0 <= sy < H and not self.built[sy][sx]:
                        c = self.img[sy][sx]
                        if c not in WATER:
                            self.img[sy][sx] = SHADE.get(c, c)
        for (x, y) in (rim if outline else ()):
            if 0 <= x < W and 0 <= y < H:
                self.img[y][x] = outline
                self.built[y][x] = True
        for (x, y), c in sp.px.items():
            if 0 <= x0 + x < W and 0 <= y0 + y < H:
                self.img[y0 + y][x0 + x] = c
                self.built[y0 + y][x0 + x] = True
                if c in WATER and getattr(sp, "water", False):
                    self.wet.add((x0 + x, y0 + y))


class Sprite:
    def __init__(self, w, h, oy=0):
        self.w, self.h, self.px, self.oy = w, h, {}, oy   # oy: rows added above the drawing for a taller top

    def put(self, x, y, c):
        y += self.oy
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[(x, y)] = c

    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.put(xx, yy, c)

    def art(self, x, y, rows):
        """Hand-drawn rows of symbols; '.' leaves the pixel as it is."""
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch != ".":
                    self.put(x + i, y + j, ch)

    def paste(self, other, x, y):
        for (a, b), c in other.px.items():
            self.put(x + a, y + b, c)


def art(rows):
    sp = Sprite(max(len(r) for r in rows), len(rows))
    sp.art(0, 0, rows)
    return sp


ROOF_TILE = ("a", "b", "B")
ROOF_DARKTILE = ("b", "B", "n")
ROOF_SLATE = ("S", "3", "2")
ROOF_LEAD = ("z", "s", "S")
WALLS = {"plaster": ("p", "o"), "cream": ("q", "e"), "peach": ("y", "a"), "brick": ("a", "b"),
         "stone": ("z", "s"), "ochre": ("e", "g"), "lime": ("P", "p"), "grey": ("s", "S"), "timber": ("h", "k"),
         "redbrick": ("b", "B")}


def wall(sp, x, y, w, h, col, shade):
    sp.rect(x, y, w, h, col)
    sp.rect(x + w - 1, y, 1, h, shade)


def windows(sp, x, y, w, rows, gap=2, tall=1, col="1", sill=None, start=1):
    for ry in rows:
        for wx in range(x + start, x + w - 1, gap):
            sp.rect(wx, ry, 1, tall, col)
            if sill:
                sp.put(wx, ry + tall, sill)


def roof_side(sp, x, y, w, h, roof):
    """An eaves-to-street (hipped) roof from the front and above: a lit ridge, courses, a dark eave."""
    lit, body, dark = roof
    for r in range(h):
        inset = max(0, 2 - r)
        sp.rect(x + inset, y + r, w - 2 * inset, 1, lit if r == 0 else dark if r == h - 1 else body)
        if 0 < r < h - 1 and r % 2 == 0:
            for xx in range(x + inset + (r // 2) % 2, x + w - inset, 3):
                sp.put(xx, y + r, dark)


def mansard(sp, x, y, w, h, roof):
    lit, body, dark = roof
    sp.rect(x + 1, y, w - 2, 1, lit)
    sp.rect(x, y + 1, w, h - 1, body)
    sp.rect(x, y + h - 1, w, 1, dark)
    for dx in range(x + 2, x + w - 2, 4):
        sp.put(dx, y + 2, "P")
        sp.put(dx, y + 3, "1")


def gable_step(sp, x, base, w, col, edge, inset=1):
    """A crow-stepped gable on row `base`: two rows per step, `inset` pixels in each side, coping on each step."""
    s = 0
    while inset * s <= w - 1 - inset * s:
        x0, x1 = x + inset * s, x + w - 1 - inset * s
        sp.rect(x0, base - 2 * s - 1, x1 - x0 + 1, 2, col)
        sp.put(x0, base - 2 * s - 1, edge)
        sp.put(x1, base - 2 * s - 1, edge)
        s += 1


def gable_point(sp, x, base, w, col, roof, steep=False):
    """A pointed front gable: a wall-coloured triangle edged by the roof's slopes; `steep` climbs two rows a step."""
    r = 0
    while True:
        i = r // 2 if steep else r
        x0, x1 = x + i, x + w - 1 - i
        if x0 > x1:
            break
        sp.rect(x0, base - r, x1 - x0 + 1, 1, col)
        sp.put(x0, base - r, roof[0])
        sp.put(x1, base - r, roof[2])
        if x1 - x0 > 3:
            sp.put(x0 + 1, base - r, roof[1])
            sp.put(x1 - 1, base - r, roof[1])
        r += 1


def pediment(sp, x, base, w, col, edge, shade):
    """A low classical pediment: three pixels in per row."""
    r = 0
    while 3 * r < w // 2:
        sp.rect(x + 3 * r, base - r, w - 6 * r, 1, col)
        sp.put(x + 3 * r, base - r, edge)
        sp.put(x + w - 1 - 3 * r, base - r, shade)
        r += 1
    sp.put(x + w // 2, base - r, edge)


def spire(sp, cx, base, h, half, lit, dark):
    for r in range(h):
        hw = int(half * (r + 1) / float(h) + 0.5)
        for xx in range(cx - hw, cx + hw + 1):
            sp.put(xx, base - h + 1 + r, lit if xx <= cx else dark)


def dome(sp, cx, base, r, lit, body, dark, rib=None):
    """A dome on row `base`, centred on column cx (odd width), lit from the top left, ribs if given."""
    for y in range(-r, 1):
        for x in range(-r, r + 1):
            if x * x + (y * 1.25) ** 2 <= r * r + 0.5:
                c = lit if x < -r / 3.0 and y < 0 else dark if x > r / 2.0 else body
                if rib and x in (-r // 2, r // 2) and y > -r + 1:
                    c = rib
                sp.put(cx + x, base + y, c)


def columns(sp, x, top, w, h, col="P", gap="1"):
    sp.rect(x, top, w, h, gap)
    for cx in range(x, x + w, 2):
        sp.rect(cx, top, 1, h, col)


def awning(sp, x, y, w, a="P", b="b"):
    for xx in range(x, x + w):
        sp.rect(xx, y, 1, 2, a if (xx - x) % 2 == 0 else b)
    sp.rect(x, y + 2, w, 1, "k")


def house(kind, w, wall_h, walls, roof, seed=0):
    """A townhouse in elevation; its bottom row is the street line. kind: 'step' (crow-stepped gable), 'point'
    (pointed gable), 'timber' (half-timbered, pointed gable), 'tall' (narrow, steep gable), 'hip' (eaves to the
    street), 'mansard' (with dormers) or 'turret' (hipped, with a round corner turret and a cone)."""
    col, shade = WALLS[walls]
    inset = 1 if w <= 11 else 2
    top = {"step": 2 * -(-w // (2 * inset)), "point": w // 2 + 1, "timber": w // 2 + 1, "tall": w, "hip": 4 + seed % 2,
           "mansard": 5, "turret": 4}[kind]
    extra = 6 if kind == "turret" else 0
    sp = Sprite(w, top + wall_h + extra, extra)
    if kind == "step":
        gable_step(sp, 0, top - 1, w, col, "s" if col != "z" else "S", inset)
        sp.put(w // 2, top - 4, "1")
    elif kind in ("point", "timber", "tall"):
        gable_point(sp, 0, top - 1, w, col, roof, steep=kind == "tall")
        sp.put(w // 2, top - 3 if kind == "tall" else top - 2, "1")
    elif kind == "mansard":
        mansard(sp, 0, 0, w, top, roof)
    else:
        roof_side(sp, 0, 0, w, top, roof)
        sp.rect(2 + (seed * 5) % max(1, w - 6), -1, 1, 2, "T")
    wall(sp, 0, top, w, wall_h, col, shade)
    if kind == "timber":
        for r in range(top, top + wall_h, 3):
            sp.rect(0, r, w, 1, "k")
        for xx in range(0, w, 4):
            sp.rect(xx, top, 1, wall_h, "k")
        for r in range(top + 1, top + wall_h - 2, 3):
            for xx in range(2, w - 1, 4):
                sp.put(xx, r, "1")
    else:
        windows(sp, 0, top, w, range(top + 1, top + wall_h - 2, 2))
    dx = 1 + (seed * 3) % max(1, w - 3)
    sp.rect(dx, top + wall_h - 2, 1, 2, "k")
    if kind == "turret":
        sp.rect(w - 3, -1, 3, top + wall_h + 1, col)
        sp.rect(w - 1, -1, 1, top + wall_h + 1, shade)
        sp.put(w - 2, 1, "1")
        sp.put(w - 2, 4, "1")
        spire(sp, w - 2, -2, 5, 2, roof[0], roof[2])
    sp.top = top + extra
    return sp


def hall(w, wall_h, walls, roof, roof_h=4, tall=2):
    """A public building's body: roof band, a pale cornice, rows of tall windows."""
    col, shade = WALLS[walls]
    sp = Sprite(w, roof_h + wall_h)
    roof_side(sp, 0, 0, w, roof_h, roof)
    wall(sp, 0, roof_h, w, wall_h, col, shade)
    sp.rect(0, roof_h, w - 1, 1, "P" if col not in ("P", "z") else "o")
    windows(sp, 0, roof_h, w, range(roof_h + 2, roof_h + wall_h - 2, tall + 2), tall=tall)
    sp.top = roof_h
    return sp


# ------------------------------------------------------------------ landmarks -------------------------------------
def cathedral():
    """Twin west towers with spires, the gable and rose window between them, the nave roof and a flèche behind, low
    aisles each side. 39 x 45."""
    sp = Sprite(39, 45, 3)
    for x0 in (0, 36):
        wall(sp, x0, 34, 3, 8, "z", "s")
        sp.put(x0 + 1, 37, "1")
    sp.art(0, 31, ["..2", ".23", "232"])
    sp.art(36, 31, ["2..", "32.", "232"])
    for r in range(6, 21):
        hw = 6 if r > 9 else 3 + (r - 6) // 2
        sp.rect(19 - hw, r, 2 * hw + 1, 1, "2")
        sp.put(19, r, "3")
    spire(sp, 19, 6, 8, 1, "3", "2")
    for tx in (3, 27):
        wall(sp, tx, 13, 9, 29, "z", "s")
        sp.rect(tx, 12, 9, 1, "o")
        for px in (tx, tx + 2, tx + 4, tx + 6, tx + 8):
            sp.put(px, 11, "o")
        spire(sp, tx + 4, 10, 13, 3, "3", "2")
        sp.put(tx + 4, -3, "z")
        sp.rect(tx + 2, 15, 1, 4, "1")
        sp.rect(tx + 6, 15, 1, 4, "1")
        sp.rect(tx + 4, 23, 1, 3, "1")
        sp.rect(tx + 4, 29, 1, 3, "1")
        sp.art(tx + 3, 35, [".s.", "sKs", "sKs", "sKs", "sKs", "sKs", "sKs"])
    for r in range(8):
        sp.rect(19 - r, 12 + r, 2 * r + 1, 1, "z")
        sp.put(19 - r, 12 + r, "o")
        sp.put(19 + r, 12 + r, "s")
    sp.put(19, 11, "o")
    sp.rect(12, 20, 15, 22, "z")
    sp.art(15, 19, ["..SSS..", ".S1C1S.", "S1CPC1S", "SCPCPCS", "S1CPC1S", ".S1C1S.", "..SSS.."])
    sp.rect(14, 28, 1, 4, "1")
    sp.rect(24, 28, 1, 4, "1")
    sp.art(15, 31, ["...o...", "..oKo..", ".oK1Ko.", "oK111Ko", "oK111Ko", "oK111Ko", "oK1K1Ko", "oK1K1Ko",
                    "oK1K1Ko", "oKKKKKo", "ooooooo"])
    return sp


def newspaper():
    """A brick press house: clock lantern and flag, mansard with dormers, a blank sign band, arched press windows,
    the press chimney. 17 x 30."""
    sp = Sprite(17, 30)
    sp.art(6, 0, ["..k..", "..kPb", "..kbP", "..k..", ".SSS.", "SzSzS", "SS1SS"])
    sp.rect(14, 1, 2, 8, "T")
    sp.rect(14, 1, 1, 8, "t")
    for r in range(7, 13):
        inset = 1 if r == 7 else 0
        sp.rect(inset, r, 17 - 2 * inset, 1, "S" if r == 7 else "t" if r < 12 else "T")
    for dx in (3, 8, 13):
        sp.art(dx - 1, 8, ["zSz", "z1z"])
    wall(sp, 0, 13, 17, 17, "b", "B")
    sp.rect(0, 13, 16, 1, "o")
    windows(sp, 0, 14, 17, (15, 19), gap=3, tall=2, sill="o")
    sp.rect(2, 22, 13, 1, "K")
    sp.rect(2, 23, 13, 2, "P")
    sp.rect(2, 25, 13, 1, "K")
    sp.art(1, 26, [".1.....k.....1.", "111...kKk...111", "111...kKk...111", "111...kKk...111"])
    return sp


def watch_house():
    """The town watch's lock-up: a squat stone block with barred windows, a crenellated corner turret, a lantern
    and a flag. 20 x 19."""
    sp = Sprite(20, 19)
    sp.paste(hall(14, 7, "stone", ROOF_SLATE, roof_h=4), 6, 8)
    for x in (8, 11, 14, 17):
        sp.rect(x, 14, 1, 2, "T")
    sp.rect(12, 16, 2, 3, "K")
    sp.art(0, 0, ["..k...", "..kSS.", "..kSS.", "..k...", "z.z.z.", "zzzzzs"])
    wall(sp, 0, 6, 6, 13, "z", "s")
    sp.put(1, 6, "o")
    sp.rect(2, 8, 2, 1, "T")
    sp.rect(2, 12, 1, 2, "T")
    sp.rect(2, 16, 2, 3, "K")
    return sp


def council():
    """The council hall: arcaded wings under a slate roof and a tall clock tower with a spire. 35 x 42."""
    sp = Sprite(35, 42)
    body = hall(35, 10, "cream", ROOF_SLATE, roof_h=5)
    sp.paste(body, 0, 27)
    for ax in range(2, 33, 3):
        sp.rect(ax, 38, 1, 4, "1")
        sp.put(ax, 37, "e")
    wall(sp, 13, 12, 9, 30, "z", "s")
    sp.rect(13, 12, 9, 1, "o")
    for px in (13, 15, 17, 19, 21):
        sp.put(px, 11, "o")
    spire(sp, 17, 10, 11, 4, "3", "2")
    sp.put(17, 0, "z")
    sp.art(15, 14, ["PPP", "P0P", "PPP"])
    sp.rect(15, 19, 1, 3, "1")
    sp.rect(19, 19, 1, 3, "1")
    sp.rect(17, 25, 1, 3, "1")
    sp.art(15, 36, [".K.", "KKK", "K1K", "K1K", "KKK"][:6])
    return sp


def opera():
    """The opera house: a ribbed copper dome on a drum, a pedimented portico of columns, wings with arched windows
    and corner cupolas. 41 x 36."""
    sp = Sprite(41, 36)
    sp.paste(hall(41, 13, "cream", ROOF_LEAD, roof_h=4), 0, 19)
    windows(sp, 0, 23, 41, (25, 29), gap=3, tall=2, sill="P")
    wall(sp, 14, 11, 13, 5, "z", "s")
    windows(sp, 14, 12, 13, (12,), gap=3, tall=2)
    dome(sp, 20, 10, 8, "m", "M", "X", rib="z")
    sp.art(19, 0, [".z.", "zsz", "zss"])
    for cx in (3, 37):
        dome(sp, cx, 18, 2, "m", "M", "X")
        sp.put(cx, 15, "z")
    columns(sp, 11, 24, 19, 9)
    sp.rect(10, 23, 21, 1, "P")
    pediment(sp, 10, 22, 21, "q", "P", "e")
    sp.rect(9, 33, 23, 1, "z")
    sp.rect(8, 34, 25, 1, "o")
    sp.rect(7, 35, 27, 1, "s")
    return sp


def bank():
    """The bank: a stone temple front, six columns under a low pediment, a statue at the apex, broad steps.
    27 x 22."""
    sp = Sprite(27, 22)
    roof_side(sp, 2, 3, 23, 4, ROOF_LEAD)
    sp.rect(1, 7, 25, 1, "P")
    pediment(sp, 1, 6, 25, "z", "P", "s")
    sp.put(13, 1, "S")
    sp.put(13, 0, "s")
    columns(sp, 2, 8, 23, 10, col="P", gap="S")
    sp.rect(1, 8, 1, 10, "z")
    sp.rect(25, 8, 1, 10, "s")
    sp.rect(12, 12, 3, 6, "K")
    sp.rect(1, 18, 25, 1, "z")
    sp.rect(0, 19, 27, 1, "o")
    sp.rect(0, 20, 27, 2, "s")
    return sp


def villa():
    """An Italianate villa: a hipped tile roof, a belvedere tower, a porch. 24 x 21."""
    sp = Sprite(24, 21)
    sp.paste(house("hip", 24, 9, "peach", ROOF_TILE, 3), 0, 7)
    wall(sp, 3, 4, 6, 17, "y", "a")
    sp.art(3, 0, ["..aa..", ".abbB.", "abbbBB", "BBBBBB"])
    sp.art(4, 6, ["1.1.", "....", "1.1."])
    sp.rect(14, 17, 6, 1, "P")
    sp.rect(14, 18, 1, 3, "P")
    sp.rect(19, 18, 1, 3, "P")
    sp.rect(16, 18, 2, 3, "k")
    return sp


def gothic_mansion():
    """A Gothic revival mansion: two steep slate gables, a round turret with a tall cone, pointed windows. 26 x 25."""
    sp = Sprite(26, 25)
    sp.paste(house("hip", 26, 9, "stone", ROOF_SLATE, 2), 0, 11)
    for gx in (5, 15):
        g = house("tall", 9, 1, "stone", ROOF_SLATE)
        sp.paste(g, gx, 7)
        sp.rect(gx + 2, 20, 1, 2, "1")
        sp.rect(gx + 6, 20, 1, 2, "1")
    wall(sp, 0, 9, 4, 16, "z", "s")
    spire(sp, 1, 8, 9, 2, "3", "2")
    sp.rect(1, 12, 1, 2, "1")
    sp.rect(1, 17, 1, 2, "1")
    sp.rect(12, 21, 2, 4, "K")
    return sp


def classical_mansion():
    """A classical mansion: a slate mansard with dormers, white stucco, a columned porch with a pediment. 28 x 18."""
    sp = Sprite(28, 18)
    sp.paste(house("mansard", 28, 11, "lime", ROOF_SLATE, 1), 0, 2)
    pediment(sp, 9, 7, 10, "P", "P", "p")
    columns(sp, 9, 9, 10, 8, col="P", gap="S")
    sp.rect(12, 14, 3, 3, "k")
    sp.rect(8, 17, 12, 1, "z")
    return sp


def bandstand():
    """The park's bandstand: a tiled octagonal roof with a finial, on slender posts over a pale platform."""
    return art([".....z.....", "....aab....", "..aaabbbB..", ".abbbbbbBB.", "bBBBBBBBBBn", ".k..k.k..k.",
                ".k..k.k..k.", ".k..k.k..k.", "ooooooooooo", "sssssssssss"])


def library():
    """The library: a long stone hall, pedimented centre, a small dome and lantern. 26 x 24."""
    sp = Sprite(27, 24)
    sp.paste(hall(27, 9, "stone", ROOF_SLATE, roof_h=5), 0, 10)
    pediment(sp, 7, 13, 13, "z", "P", "s")
    columns(sp, 9, 15, 9, 6, col="P", gap="1")
    wall(sp, 10, 6, 7, 4, "z", "s")
    dome(sp, 13, 6, 4, "z", "s", "S")
    sp.art(12, 0, [".z.", "zSz"])
    return sp


def university():
    """The university quad: a hall range north, ranges east and west seen down their roofs, a lawn with cross walks,
    the south range with its crenellated gate tower, the chapel and its spire on the north-east corner. 54 x 42."""
    sp = Sprite(54, 42)
    sp.rect(9, 14, 36, 16, "m")
    sp.rect(9, 21, 36, 1, "o")
    sp.rect(26, 14, 2, 16, "o")
    sp.paste(hall(40, 5, "cream", ROOF_TILE, roof_h=4), 7, 6)
    for x0, lit, dark in ((0, "a", "b"), (45, "a", "b")):
        sp.rect(x0, 8, 9, 24, lit)
        sp.rect(x0 + 5, 8, 4, 24, dark)
        sp.rect(x0 + 4, 8, 1, 24, "B")
        for r in range(10, 31, 3):
            sp.put(x0 + 2, r, "b")
            sp.put(x0 + 7, r, "B")
    sp.paste(hall(54, 6, "cream", ROOF_TILE, roof_h=4), 0, 32)
    wall(sp, 23, 24, 8, 18, "q", "e")
    for px in (23, 25, 27, 29):
        sp.put(px, 23, "q")
    sp.rect(23, 24, 8, 1, "P")
    sp.rect(26, 37, 2, 5, "1")
    sp.art(25, 36, ["oKKo"])
    sp.rect(25, 28, 1, 2, "1")
    sp.rect(28, 28, 1, 2, "1")
    wall(sp, 46, 6, 6, 10, "z", "s")
    spire(sp, 48, 5, 6, 2, "3", "2")
    sp.rect(48, 9, 1, 3, "1")
    sp.put(48, -1, "z")
    return sp


def observatory():
    """The observatory on the crest: a stone drum under a great metal dome with its slit, a small annex, the rock.
    22 x 22."""
    sp = Sprite(22, 22)
    sp.art(0, 16, ["....sSsszss.Ss.......", "..sSSsSsSSsSSsSs.....", ".sSSsSSSsSSSSsSSs....", "SSsSSSSSSSSSSSSSSS..."])
    sp.paste(hall(7, 4, "stone", ROOF_SLATE, roof_h=3), 13, 9)
    wall(sp, 3, 9, 11, 8, "z", "s")
    windows(sp, 3, 10, 11, (11,), gap=3, tall=2)
    sp.rect(8, 14, 1, 3, "K")
    dome(sp, 8, 8, 6, "P", "z", "s")
    sp.rect(9, 2, 1, 6, "1")
    sp.put(8, 1, "S")
    return sp


def hospital():
    """The town hospital: a pedimented centre with a cupola, two long ward wings, taller end pavilions. 60 x 22."""
    sp = Sprite(60, 22)
    for x0, w in ((6, 18), (36, 18)):
        sp.paste(hall(w, 9, "plaster", ROOF_SLATE, roof_h=4), x0, 9)
    for x0 in (0, 54):
        sp.paste(hall(6, 11, "plaster", ROOF_SLATE, roof_h=5), x0, 6)
    sp.paste(hall(14, 12, "lime", ROOF_SLATE, roof_h=4), 23, 6)
    pediment(sp, 23, 9, 14, "P", "P", "p")
    dome(sp, 30, 5, 2, "z", "s", "S")
    sp.put(30, 2, "S")
    sp.rect(29, 18, 2, 4, "K")
    return sp


def asylum():
    """The asylum: a long dark-stone block with small windows, a central tower with a pyramid roof. 36 x 22."""
    sp = Sprite(36, 22)
    sp.paste(hall(36, 9, "grey", ROOF_SLATE, roof_h=5), 0, 8)
    for r in (15, 18):
        for x in range(2, 34, 3):
            sp.put(x, r, "T")
    wall(sp, 15, 4, 7, 18, "s", "S")
    sp.art(15, 0, ["...2...", "..322..", ".33222.", "3332222"])
    sp.rect(18, 7, 1, 2, "T")
    sp.rect(17, 18, 3, 4, "K")
    return sp


def barrack_block():
    sp = hall(56, 8, "brick", ROOF_SLATE, roof_h=4)
    for x in range(4, 54, 8):
        sp.rect(x, 10, 1, 2, "k")
    for x in (10, 26, 42):
        sp.put(x, 0, "T")
    return sp


def barrack_wing(w=10, length=34):
    """A barrack block running north-south: its slate roof seen down its length, the brick gable end in front."""
    sp = Sprite(w, length)
    half = w // 2
    sp.rect(0, 0, half, length - 6, "3")
    sp.rect(half, 0, w - half, length - 6, "2")
    sp.rect(half, 0, 1, length - 6, "S")
    for y in range(2, length - 6, 3):
        sp.rect(1, y, half - 2, 1, "2")
        sp.rect(half + 2, y, w - half - 3, 1, "1")
    house_end = house("point", w, 5, "brick", ROOF_SLATE, 1)
    sp.paste(house_end, 0, length - house_end.h)
    return sp


def gatehouse():
    return art(["z.z..z.z..z.z.", "zzzz....zzzzzs", "zzzs....zzzzss", "z1zs....z1zzss", "zzzszzzzzzzzss",
                "zzzzz.s..zzzzs", "z1zzSSSSSzz1zs", "zzzS1111Szzzzs", "zzzS1111Szzzzs", "zzzS1111Szzzzs",
                "zzzS1111Szzzzs"])


def flagpole(flag="b"):
    return art(["kPP", "k" + flag + flag, "k..", "k..", "k..", "k..", "k..", "k..", "k..", "S.."])


def star_fort():
    """The star fort on the headland: five bastions, grass-topped ramparts with stone coping and scarp faces, a
    sand parade inside with a small barrack and a flag. 44 x 38."""
    cx, cy, rx, ry = 22.0, 17.0, 21.0, 15.0
    pts = []
    for i in range(10):
        a = math.radians(-90 + 36 * i)
        f = 1.0 if i % 2 == 0 else 0.62
        pts.append((cx + rx * f * math.cos(a), cy + ry * f * math.sin(a)))
    sp = Sprite(44, 38)
    inner = set()
    for y in range(36):
        for x in range(44):
            if inside(x + 0.5, y + 0.5, pts):
                inner.add((x, y))
    for (x, y) in inner:
        d = min(seg_dist(x + 0.5, y + 0.5, a, b) for a, b in zip(pts, pts[1:] + pts[:1]))
        sp.put(x, y, "z" if d < 1.2 else ("m" if (x + y) % 5 else "M") if d < 4.2 else "q" if hsh(x, y, 31) > 0.1 else "e")
    for (x, y) in inner:
        if (x, y + 1) not in inner:
            sp.put(x, y + 1, "s")
            sp.put(x, y + 2, "S")
    keep = hall(12, 4, "stone", ROOF_SLATE, roof_h=3)
    sp.paste(keep, 16, 13)
    sp.paste(flagpole("S"), 30, 8)
    return sp


def warehouse(style, w, seed=0):
    """A quay warehouse: 'gable' (brick, front gable with a hoist beam), 'long' (timber, slate, several doors),
    'step' (crow-stepped brick) or 'hip' (ochre stone, lead roof). Loading doors stack up its front."""
    if style == "gable":
        sp = house("point", w, 10, "grey", ROOF_DARKTILE, seed)
        doors = [w // 2]
        sp.put(w // 2, 1, "K")
        sp.put(w // 2, 2, "K")
    elif style == "step":
        sp = house("step", w, 10, "redbrick", ROOF_TILE, seed)
        doors = [w // 2]
    elif style == "long":
        sp = hall(w, 10, "timber", ROOF_SLATE, roof_h=5, tall=1)
        doors = list(range(5, w - 3, 9))
    else:
        sp = hall(w, 9, "ochre", ROOF_LEAD, roof_h=4, tall=1)
        doors = [6, w - 7]
    top = sp.top
    for d in doors:
        sp.rect(d - 1, top + 1, 3, sp.h - top - 1, "B" if style != "long" else "k")
        for r in range(top + 1, sp.h - 2, 3):
            sp.rect(d - 1, r, 3, 2, "K")
        sp.rect(d - 1, sp.h - 2, 3, 2, "1")
    return sp


def crane(flip=False):
    """A quay crane: a timber cabin on its base, a long jib raised over the water, a load on the rope. 13 x 15."""
    rows = ["...........sz", "..........sz.", ".........sz.T", "........sz..T", ".......sz...T", "......sz....T",
            ".....sz.....T", "....sz.....HH", "..SzzsS....hh", "..Szzzs......", "..Sz1zs......", "..Szzzs......",
            "...STS.......", "..SSSSS......", ".StttttS....."]
    return art([r[::-1] for r in rows] if flip else rows)


def brig():
    """A two-masted brig at a pier: furled sails on the yards, a dark hull with a pale gunport band."""
    return art(["......K.......K.......", "....hhKhh...hhKhh.....", "....PPPPP...PPPPP.....", "......K.......K.......",
                "...hhhKhhh.hhhKhhh....", "...PPPPPPP.PPPPPPP....", "......K.......K.......",
                "....hhhKhhhhhhhKhhh...", "....PPPPPPPPPPPPPPP...", "......K.......K....k..",
                "......K.......K.....k.", "kkkkkkkkkkkkkkkkkkkkkk", "HHHHHHHHHHHHHHHHHHHHk.",
                "P0P0P0P0P0P0P0P0P0PPk.", ".kkkkkkkkkkkkkkkkkkk..", "..KKKKKKKKKKKKKKKKK..."])


def steamer():
    return art(["............TT..........", "............bb..........", "............TT..........",
                "...K........TT.......K...", "...K....PPPPPPPPPP...K...", "...K....P1P1P1P1PP...K...",
                "TTTTTTTTTTTTTTTTTTTTTTTTTT", "tPtPtPtPtPtPtPtPtPtPtPtPT.", ".TTTTTTTTTTTTTTTTTTTTTTTT.",
                "..bbbbbbbbbbbbbbbbbbbbbb.."])


def sloop():
    return art(["...K....", "..PK....", ".PPK....", ".PPKP...", "PPPKPP..", "PPPKPPP.", "...K....", "hhhhhhhh",
                ".kkkkkk."])


def rowboat():
    return art(["hHHHHh", ".kkkk."])


def lighthouse():
    return art([".000.", ".zyz.", ".zyz.", "SSSSS", ".PPP.", ".PPs.", ".SSS.", ".PPs.", ".PPs.", ".SSS.",
                ".PPs.", "PPPPs", "zzzzs"])


def tavern():
    """The tavern on the corner: a hipped house with a hanging sign on a bracket (no text)."""
    sp = Sprite(16, 13)
    sp.paste(house("hip", 13, 8, "cream", ROOF_DARKTILE, 4), 0, 0)
    sp.rect(6, 10, 3, 2, "y")                                           # the warm window
    sp.rect(13, 6, 3, 1, "K")
    sp.rect(14, 7, 2, 3, "H")
    sp.put(15, 7, "h")
    sp.put(15, 9, "h")
    return sp


def mission():
    """The seamen's mission: a plain house with a porch roof on two posts over its door (no sign)."""
    sp = house("point", 10, 7, "cream", ROOF_DARKTILE, 7)
    b = sp.h
    sp.rect(2, b - 4, 6, 1, "S")
    for x in (2, 7):
        sp.rect(x, b - 3, 1, 3, "k")
    sp.rect(4, b - 2, 2, 2, "K")
    return sp


def chandlers():
    """A chandler's shop with rooms above: a shop window of ropes and lamps on the ground floor."""
    sp = house("point", 9, 8, "plaster", ROOF_DARKTILE, 5)
    b = sp.h
    sp.rect(1, b - 3, 4, 2, "P")
    sp.put(2, b - 3, "y")
    sp.put(3, b - 2, "h")
    return sp


def sable_warehouse():
    """A brick warehouse on the canal: dark upper windows, a plain grey gate (no family colour on the plate)."""
    sp = hall(20, 10, "redbrick", ROOF_SLATE, roof_h=4, tall=1)
    sp.rect(8, 9, 4, 5, "s")
    for x in (8, 11):
        sp.rect(x, 9, 1, 5, "S")
    return sp


def fenced_yard():
    """A fenced yard with a grey cart, beside the warehouse."""
    return art(["khkhkhkhkh", "k........h", "h.ss.....k", "k.SSS....h", "h.T.T....k", "k........h", "h........k",
                "k........h", "khkhk..khk"])


def lighter(mast=False):
    """A lighter moored in the canal: a low barge with its cargo, one with a stubby mast."""
    rows = ["khHhHhk", ".KkkkK."]
    return art(["...K...", "..PK...", "...K..."] + rows if mast else rows)


def fish_shed():
    """The fish market's open shed: a tiled roof on posts over slabs of the morning's catch."""
    sp = Sprite(21, 11)
    roof_side(sp, 0, 0, 21, 5, ROOF_TILE)
    sp.rect(0, 5, 21, 4, "K")
    for x in (0, 7, 13, 20):
        sp.rect(x, 5, 1, 6, "h")
    for x0 in (2, 9, 15):
        sp.rect(x0, 8, 4, 2, "H")
        sp.put(x0 + 1, 7, "z")
        sp.put(x0 + 2, 7, "s")
    sp.rect(0, 10, 21, 1, "o")
    return sp


def slipway():
    """The shipyard's slip: a new hull in profile, ribs still bare above the planking, on a timber cradle that
    runs down to the water."""
    return art(["H.................H...", "Hh.H.H.H.H.H.H.H.hH...", ".hHhHhHhHhHhHhHhHh....", ".hkkkkkkkkkkkkkkkh....",
                "..kkkkkkkkkkkkkkk.....", "...kKKKKKKKKKKKk......", "..h..h...h...h..h.....",
                ".hHhHhHhHhHhHhHhHhHh..", "hhhhhhhhhhhhhhhhhhhhhh"])


def timber_stack():
    return art(["hhhhhh", "HHHHHH", "hhhhhh"])


def terrace_row(seed):
    """The canal terraces: four narrow joined houses, each its own colour, under one dark roofline."""
    sp = Sprite(25, 12)
    for i, walls in enumerate(("plaster", "ochre", "cream", "brick")):
        h = house("point", 7, 8, walls, ROOF_DARKTILE, seed + i)
        sp.paste(h, i * 6, 12 - h.h)
    return sp


def stall(seed):
    """A market stall: a flat striped awning in two alternating tones over a counter of goods."""
    a, b = (("P", "S"), ("o", "h"), ("P", "H"))[seed % 3]
    w = 7 + seed % 2 * 2
    sp = Sprite(w, 5)
    for x in range(w):
        sp.rect(x, 0, 1, 2, a if x % 2 == 0 else b)
    sp.rect(0, 2, w, 1, "k")
    sp.rect(0, 3, w, 2, "h")
    for x in range(1, w - 1):
        sp.put(x, 3, ("y", "M", "a", "P", "e", "b", "m")[(seed * 3 + x) % 7])
    return sp


def parasol(seed):
    """A café parasol: a round canopy on its pole, the pole's shadow at the foot."""
    a, b = ("P", "p") if seed % 2 else ("q", "e")
    return art([".%s%s%s." % (a, a, b), "%s%s%s%s%s" % (a, a, a, b, b), ".%s%s%s." % (b, b, b), "..k..", "..kS."])


TREES = {
    4: [".mM.", "mMMX", "MMXX", ".kX."],
    5: [".mmM.", "mmMMM", "mMMMX", ".MXX.", "..k.."],
    6: [".mmM..", "mmmMM.", "mMMMMX", "MMMMXX", ".MXXX.", "..k..."],
    7: ["..mmM..", ".mmmMM.", "mmMMMMM", "mMMMMMX", "MMMMMXX", ".MMXXX.", "...k..."],
    "fir": ["..M..", ".mMX.", ".mMX.", "mMMXX", ".MMX.", "mMMXX", "MMXXX", "..k.."],
    "poplar": [".m.", "mMM", "mMX", "mMX", "MMX", ".X.", ".k."],
    "dark": ["..MX..", ".MMXX.", "MMXXXX", "MXXXXX", ".XXXX.", "..k..."],
}


def tree(kind, seed=0):
    rows = TREES[kind]
    sp = art(rows)
    if isinstance(kind, int) and kind >= 5:
        sp.put(1 + seed % (kind - 3), 1 + seed % 2, "m")
    return sp


def fountain():
    """The fountain over the old well: a stone basin, its water (marked as water for the plate check), the jets."""
    sp = art(["......P.P......", ".....P.z.P.....", "......zzs......", ".......z.......", "....zzzzzs.....",
                "..zzwwwzwwwzz..", ".zwwwwWWWwwwwz.", "zwwWwwwwwwWwwzs", "szwwwwwwwwwwzss", ".sszzzzzzzzsss.",
                "...SSSSSSSSS..."])
    sp.water = True
    return sp


def bridge(w, way="h"):
    """A stone bridge: parapets and a cobbled deck; 'h' spans a north-south river, 'v' an east-west canal."""
    if way == "v":
        sp = Sprite(5, w)
        sp.rect(0, 0, 1, w, "T")
        sp.rect(1, 0, 1, w, "z")
        sp.rect(2, 0, 2, w, "s")
        sp.rect(4, 0, 1, w, "T")
        return sp
    if w <= 7:                                                          # a footbridge
        sp = Sprite(w, 4)
        sp.rect(0, 0, w, 1, "T")
        sp.rect(0, 1, w, 2, "z" if way else "s")
        sp.rect(0, 2, w, 1, "s")
        sp.rect(0, 3, w, 1, "T")
        return sp
    sp = Sprite(w, 7)
    sp.rect(0, 0, w, 1, "T")
    sp.rect(0, 1, w, 1, "z")
    sp.rect(0, 2, w, 3, "s")
    for x in range(1, w - 1, 3):
        sp.put(x, 3, "z")
    sp.rect(0, 5, w, 1, "S")
    sp.rect(0, 6, w, 1, "T")
    return sp


def pier(length):
    """A timber pier: pale planks, a darker downstream edge, a post at the end."""
    sp = Sprite(3, length)
    sp.rect(0, 0, 2, length, "H")
    sp.rect(2, 0, 1, length, "h")
    for y in range(2, length, 3):
        sp.rect(0, y, 2, 1, "h")
    sp.rect(0, length - 1, 3, 1, "k")
    return sp


def compass():
    return art(["...P...", "...P...", "..sPs..", "SSPzPSS", "..sSs..", "...S...", "...S..."])


def person(seed):
    sp = Sprite(1, 2)
    sp.put(0, 0, "ya"[seed % 2])
    sp.put(0, 1, ("1", "k", "B", "S", "2", "h")[seed % 6])
    return sp


# ------------------------------------------------------------------ the composition --------------------------------
# Old Town's houses: kind, width, wall height, walls, roof, x, street line y, seed.
OLD_TOWN_HOUSES = [
    ("step", 9, 6, "cream", ROOF_TILE, 160, 79, 1), ("timber", 11, 6, "plaster", ROOF_SLATE, 174, 79, 2),
    ("point", 9, 6, "peach", ROOF_TILE, 226, 79, 3), ("turret", 10, 6, "plaster", ROOF_LEAD, 235, 79, 4),
    ("hip", 10, 5, "plaster", ROOF_TILE, 176, 66, 9), ("tall", 7, 7, "brick", ROOF_SLATE, 227, 66, 10),
    ("hip", 12, 6, "ochre", ROOF_TILE, 156, 94, 5), ("step", 9, 6, "lime", ROOF_SLATE, 155, 110, 6),
    ("timber", 9, 6, "plaster", ROOF_DARKTILE, 162, 123, 7), ("tall", 6, 8, "peach", ROOF_LEAD, 154, 124, 12),
    ("hip", 9, 5, "cream", ROOF_SLATE, 166, 136, 13), ("point", 9, 6, "cream", ROOF_SLATE, 240, 125, 8),
    ("tall", 7, 7, "lime", ROOF_DARKTILE, 249, 127, 14), ("hip", 8, 5, "peach", ROOF_DARKTILE, 238, 137, 11),
]
CAFES = [(177, 12, "plaster", ROOF_SLATE, "P", "S"), (190, 12, "cream", ROOF_TILE, "o", "h"),
         (209, 12, "peach", ROOF_DARKTILE, "P", "H"), (222, 11, "lime", ROOF_SLATE, "P", "S")]
STALLS = [(175, 86), (184, 88), (177, 107), (221, 85), (219, 106), (229, 109)]
PARASOLS = [(178, 116), (186, 118), (195, 116), (212, 118), (221, 115), (230, 118)]
PEOPLE = [(198, 92), (213, 96), (191, 101), (202, 116), (181, 97), (232, 99), (209, 88), (205, 140), (166, 100),
          (250, 109), (186, 119), (170, 168), (190, 169), (158, 170), (106, 178), (32, 108), (60, 116), (316, 132),
          (327, 140), (309, 146), (338, 128), (276, 66), (240, 54), (110, 60), (62, 98), (82, 99)]


class Plate:
    def __init__(self):
        self.kind = build_kind()
        self.cv = Canvas(self.kind)
        self.items = []
        self.rects = {}       # place id -> drawn rects (x0, y0, x1, y1), unioned into its footprint

    def add(self, sp, x, base, place=None, shadow=True, outline="0"):
        y0 = base - sp.h + 1
        self.items.append((base, x, sp, x, y0, shadow, outline))
        if place:
            xs = [a for a, _ in sp.px]
            ys = [b for _, b in sp.px]
            self.mark(place, (x + min(xs), y0 + min(ys), x + max(xs) + 1, y0 + max(ys) + 1))
        return sp

    def mark(self, place, rect):
        self.rects.setdefault(place, []).append(rect)

    def draw(self):
        ground(self)
        self.old_town()
        self.heights()
        self.scholars_hill()
        self.garrison()
        self.lowtown()
        self.trees()
        for (x, y), n, way in BRIDGES:
            sp = bridge(n, way)
            if way == "h":
                self.add(sp, x - n // 2, y + (2 if n <= 7 else 3), shadow=False, outline=None)
            else:
                self.add(sp, x - 2, y + n // 2, shadow=False, outline=None)
        self.items.sort(key=lambda t: (t[0], t[1]))
        for base, x, sp, x0, y0, shadow, outline in self.items:
            self.cv.stamp(sp, x0, y0, outline=outline, shadow=shadow)
        for i, (x, y) in enumerate(PEOPLE):
            self.cv.stamp(person(i), x, y, outline=None, shadow=False)
        for x, y in ((255, 78), (196, 175), (14, 149)):                 # smoke: the press, the steamer, a terrace hearth
            for i, (dx, dy) in enumerate(((0, 0), (1, -2), (0, -4), (2, -5))):
                self.cv.put(x + dx, y + dy, "s" if i < 2 else "z")
                self.cv.built[y + dy][x + dx] = True                 # smoke stands over water, not in it
        self.cv.stamp(compass(), 384, 204, outline="1", shadow=False)
        check(self.cv)
        self.mask = [[district_at(x + 0.5, y + 0.5) if self.kind[y][x] in ("land", "canal", "pond") else "."
                      for x in range(W)] for y in range(H)]
        small = fragments(self.mask)
        if small:
            raise SystemExit("mask fragments under 30 px (district, size, at): %s" % small)
        return self

    # -- Old Town: the great square and its ring, inside the promenade --------------------------------------------
    def old_town(self):
        for kind, w, wh, walls, roof, x, base, seed in OLD_TOWN_HOUSES:
            sp = self.add(house(kind, w, wh, walls, roof, seed), x, base)
            if x < 170 and 90 <= base <= 125:
                self.mark("place_old_lanes", (x, base - sp.h + 1, x + w, base + 1))
        for x, w, walls, roof, a, b in CAFES:
            sp = house("hip", w, 7, walls, roof, x)
            awning(sp, 0, sp.h - 4, w, a, b)
            self.add(sp, x, 136, "place_cafes")
        self.add(cathedral(), 186, 81, "place_cathedral")
        self.add(newspaper(), 241, 105, "place_newspaper")
        sx, sy, sw, sh = SQUARE
        self.mark("place_market", (sx, sy + 2, sx + sw, sy + sh))
        for i, (x, y) in enumerate(STALLS):
            self.add(stall(i), x, y + 4)
        for i, (x, y) in enumerate(PARASOLS):
            self.add(parasol(i), x, y + 4)
        self.add(fountain(), FOUNTAIN[0] - 7, FOUNTAIN[1] + 5, shadow=False)
        for i, a in enumerate(range(0, 360, 9)):                      # the promenade's trees, never a fence
            if any(abs((a - g + 180) % 360 - 180) < 9 for g in (8, 92, 182, 255, 268)) or hsh(a, 1, 11) < 0.3:
                continue
            moat = MOAT_ARC[0] <= ((a + 180) % 360 - 180) <= MOAT_ARC[1]
            rr = (1.5 if moat else 4.5) + (hsh(a, 2, 12) - 0.5) * 3
            tx = int(OLD_C[0] + (OLD_R[0] + rr) * math.cos(math.radians(a)) + 0.5)
            ty = int(OLD_C[1] + (OLD_R[1] + rr) * math.sin(math.radians(a)) + 0.5)
            kind = (5, "poplar", 6, 4, 7, 5)[int(hsh(a, 3, 13) * 6)] if not moat else (4, 5)[i % 2]
            sp = tree(kind, i)
            self.add(sp, tx - sp.w // 2, ty + 1)

    # -- The Heights: estates, the avenue, the council, the opera, the bank, the park --------------------------------
    def heights(self):
        self.add(villa(), 8, 40)
        self.add(gothic_mansion(), 48, 30)
        self.add(classical_mansion(), 7, 79)
        self.add(council(), 92, 52, "place_council")
        self.add(opera(), 50, 92, "place_opera")
        self.add(bank(), 100, 99, "place_bank")
        self.add(bandstand(), 44, 109)
        for kind, w, wh, walls, roof, x, base, seed in (
                ("turret", 11, 6, "cream", ROOF_SLATE, 95, 73, 1), ("mansard", 12, 6, "lime", ROOF_SLATE, 70, 114, 2),
                ("turret", 11, 6, "peach", ROOF_LEAD, 84, 115, 3), ("mansard", 12, 6, "plaster", ROOF_SLATE, 98, 120, 4),
                ("hip", 11, 5, "cream", ROOF_TILE, 72, 134, 5), ("mansard", 11, 6, "peach", ROOF_SLATE, 86, 134, 6),
                ("hip", 9, 5, "lime", ROOF_SLATE, 83, 50, 7), ("hip", 10, 5, "cream", ROOF_TILE, 112, 134, 8)):
            self.add(house(kind, w, wh, walls, roof, seed), x, base)

    # -- Scholars' Hill: the quad, the library, the observatory, the hospital, the asylum ---------------------------
    def scholars_hill(self):
        self.add(library(), 228, 49)
        self.add(university(), 262, 64, "place_university")
        self.add(observatory(), 344, 30, "place_observatory")
        self.add(hospital(), 266, 96, "place_hospital")
        self.add(asylum(), 356, 70, "place_asylum")
        self.mark("place_asylum", (350, 42, 397, 95))
        self.add(art(["zSz", "sPs", "zSz", "zzz"]), 324, 46)                 # the physic garden's glasshouse
        for kind, w, wh, walls, roof, x, base, seed in (
                ("turret", 10, 6, "stone", ROOF_SLATE, 328, 82, 1), ("hip", 10, 5, "plaster", ROOF_SLATE, 336, 96, 2),
                ("hip", 9, 5, "stone", ROOF_LEAD, 316, 76, 4)):
            self.add(house(kind, w, wh, walls, roof, seed), x, base)

    # -- The Garrison Quarter: barracks round the parade ground, the watch house, the fort --------------------------
    def garrison(self):
        self.add(watch_house(), 268, 125, "place_watch_house")
        self.add(barrack_block(), 292, 117, "place_barracks")
        self.add(barrack_wing(), 288, 153, "place_barracks")
        self.add(barrack_wing(), 344, 153, "place_barracks")
        self.mark("place_barracks", (298, 118, 344, 157))
        self.add(flagpole(), 319, 126)
        self.add(art(["zz....zz", "zs....zs"]), 314, 158)                     # the south gate's piers
        self.add(hall(18, 6, "stone", ROOF_LEAD, roof_h=4), 360, 128)        # the armoury
        st = hall(30, 6, "timber", ROOF_TILE, roof_h=4, tall=1)
        for x in range(2, 28, 4):
            st.rect(x, 7, 2, 3, "K")
        self.add(st, 360, 152)                                               # the stables
        self.add(gatehouse(), 386, 103)                                      # the east gate over the road
        self.add(star_fort(), 235, 222, "place_fort")

    # -- Lowtown Docks: warehouses, cranes, piers and ships, the tavern, terraces, the fish market, the shipyard ----
    def lowtown(self):
        self.add(warehouse("gable", 17, 0), 134, 167)
        self.add(warehouse("long", 30, 1), 152, 167)
        self.add(warehouse("step", 17, 2), 183, 167)
        self.add(warehouse("hip", 23, 3), 204, 167)
        for x, base, flip in ((150, 171, False), (198, 171, True)):
            self.add(crane(flip), x, base)
        for x, n in ((142, 19), (173, 21), (215, 16)):
            self.add(pier(n), x, 171 + n, shadow=False, outline=None)
        self.add(brig(), 147, 192)
        self.add(steamer(), 183, 188)
        self.add(sloop(), 220, 186)
        for x, y in ((108, 188), (115, 184), (88, 196), (226, 196)):
            self.add(rowboat(), x, y, shadow=False)
        self.add(lighthouse(), 143, 205)
        # The canal quay, the slice's quay (quest_slice_factors_books.md): its north bank, west to east, ending at
        # the Sable warehouse and its fenced yard by the river mouth. Q-51: all ordinary, anonymous buildings.
        self.add(terrace_row(1), 2, 164, "place_terraces")
        self.add(mission(), 32, 164, "place_mission")
        self.add(tavern(), 44, 164, "place_anchor")
        self.add(chandlers(), 62, 164, "place_hq")                     # home, above the chandler's, masts in view
        self.add(art(["y..", "SSS", "sTs", "s1s", "sss"]), 72, 167, "place_watch_box")   # a booth with its lamp
        self.add(crane(), 75, 167)
        self.add(sable_warehouse(), 90, 164, "place_warehouse")
        self.add(fenced_yard(), 110, 164, "place_warehouse", shadow=False, outline=None)
        self.mark("place_quay", (40, 165, 100, 168))
        for x, sp in ((48, lighter()), (60, lighter()), (98, lighter(True))):    # lighters moored in the canal
            self.add(sp, x, 171, shadow=False)
        self.add(art(["hhh", "k.k"]), 34, 167, outline=None)                # the mission's bench
        self.add(art(["TT"]), 106, 167, outline=None, shadow=False)          # the canal hatch
        # The far bank: a green with nets drying on poles, the fish market's shed, the shipyard on the beach.
        self.add(fish_shed(), 100, 180, "place_fish_market")
        self.add(art(["k...k...k", "kgegkgegk", "kegekegek", "k...k...k"]), 4, 183, outline=None)
        self.add(slipway(), 0, 199)
        self.add(timber_stack(), 6, 189)
        for kind, w, wh, walls, roof, x, base, seed in (
                ("hip", 9, 5, "plaster", ROOF_DARKTILE, 238, 170, 4), ("point", 7, 6, "brick", ROOF_SLATE, 136, 145, 6)):
            self.add(house(kind, w, wh, walls, roof, seed), x, base)

    # -- Trees: the woods' edge, groves, the avenue, gardens, the asylum's dark trees ------------------------------
    def trees(self):
        def calm(x, y):
            return any(cx - 2 <= x <= cx + cw + 2 and cy - 2 <= y <= cy + ch + 2 for cx, cy, cw, ch in CALM)
        for y in range(-4, 30, 4):                                      # the northern woods, crown over crown
            for x in range(-4, W + 4, 5):
                jx, jy = int(hsh(x, y, 21) * 5) - 2, int(hsh(x, y, 22) * 3)
                tx, ty = x + jx, y + jy
                if in_woods(tx, ty) and not calm(tx, ty):
                    kind = ("fir", 6, 7, "dark", "fir", 6)[int(hsh(x, y, 23) * 6)]
                    sp = tree(kind, x)
                    self.add(sp, tx - sp.w // 2, ty + 2, shadow=False, outline="1")
        avenue = PATHS[0][0]
        for i, x in enumerate(range(6, 122, 8)):                         # the avenue, both sides
            y = int(interp(avenue, x, 0) + 0.5)
            for side, off in ((0, -4), (1, 5)):
                if hsh(x, side, 24) < 0.2:
                    continue
                kind = ("poplar", 5)[(i + side) % 2]
                sp = tree(kind, i)
                self.add(sp, x - sp.w // 2 + side, y + off + (0 if side else 0))
        groves = [  # (x, top y, kind): gardens, the park, the riverbanks, the hill, the docks' edge
            (32, 24, 4), (4, 32, "poplar"), (74, 20, 4), (80, 36, 5), (35, 63, 4), (4, 84, 5), (26, 98, 6),
            (4, 126, 7), (14, 132, 5), (58, 128, 6), (60, 104, "poplar"), (28, 128, 5), (124, 110, 5), (126, 84, 4),
            (90, 120, 4), (146, 31, 5), (214, 22, 7), (208, 32, 5), (222, 36, 4), (326, 16, 6), (258, 54, 5),
            (312, 71, 4), (340, 56, "poplar"), (264, 98, 4), (366, 108, 6), (290, 176, 5), (284, 150, 4),
            (392, 152, 6), (390, 168, 5), (393, 138, "poplar"), (156, 140, 4), (256, 150, 6),
            (262, 160, "fir"), (270, 140, 5)]
        for i, (x, y, kind) in enumerate(groves):
            sp = tree(kind, i)
            self.add(sp, x, y + sp.h - 1)
        for i, (x, y) in enumerate(((352, 46), (352, 58), (352, 72), (352, 84), (390, 46), (390, 60), (390, 74),
                                    (390, 86), (364, 44), (376, 44), (384, 44), (360, 84), (382, 84))):
            sp = tree("dark" if i % 3 else "fir", i)                    # the asylum's dark trees, inside its wall
            self.add(sp, x - 2, y + sp.h - 1)


def in_woods(x, y):
    return 0 <= x < W and y < interp(WOOD_EDGE, x, 0) and not any(
        cx <= x < cx + cw and cy <= y < cy + ch for cx, cy, cw, ch in CLEARINGS)


# ------------------------------------------------------------------ the ground ------------------------------------
def ground(plate):
    """Living ground: grass with tufts, woods' floor, fields, water with glints, stone embankments, sand and rock at
    the shore, the quay, paths, garden walls, the parade ground, the promenade and the great square."""
    cv, k = plate.cv, plate.kind
    for y in range(H):
        for x in range(W):
            kd = k[y][x]
            if kd != "land":
                bright = kd != "sea" and x > 0 and k[y][x - 1] == "land"
                foam = kd == "sea" and any(k[y + dy][x + dx] == "land" for dx, dy in ((0, -1), (-1, 0), (1, 0))
                                           if 0 <= y + dy < H and 0 <= x + dx < W)
                glint = hsh(x // 3, y, 7) < (0.03 if kd == "sea" else 0.05)
                cv.put(x, y, "w" if bright or foam or glint else "W")
                continue
            near = [k[y + dy][x + dx] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                    if 0 <= x + dx < W and 0 <= y + dy < H]
            sea3 = any(k[y + d][x] == "sea" for d in (1, 2, 3) if y + d < H) or any(
                k[y][x + d] == "sea" for d in (-2, -1, 1, 2) if 0 <= x + d < W)
            h = hsh(x, y, 1)
            if any(n in ("river", "moat", "canal", "pond") for n in near) and 24 < y:
                cv.put(x, y, "s" if k[y][x] != "pond" else "e")
            elif sea3 and 126 <= x <= 230 and 164 <= y <= 174:
                cv.put(x, y, "z" if (x + 2 * y) % 6 == 0 else "S" if h > 0.92 else "s")   # the quay's stone
            elif sea3 and x > 228:
                cv.put(x, y, "S" if h < 0.35 else "s" if h < 0.7 else "z" if h < 0.85 else "t")  # rock
            elif sea3:
                cv.put(x, y, "e" if h < 0.18 else "o" if h < 0.3 else "q")              # sand
            elif in_woods(x, y):
                cv.put(x, y, "X" if h > 0.15 else "M")
            else:
                cv.put(x, y, "M" if h < 0.022 else "m")
                if h < 0.008:
                    cv.put(x + 2, y, "M")
                    cv.put(x + 1, y + 1, "M")
                elif 0.97 < h and hsh(x, y, 2) < 0.12:
                    cv.put(x, y, "P" if h > 0.985 else "y")                  # a flower now and then
    for fx, fy, fw, fh, crop in FIELDS:
        for y in range(fy, fy + fh):
            for x in range(fx, fx + fw):
                h = hsh(x, y, 3)
                edge = x in (fx, fx + fw - 1) or y in (fy, fy + fh - 1)
                if edge:
                    c = "M"
                elif crop == "wheat":
                    c = "e" if (y - fy) % 3 == 0 else "q" if h < 0.25 else "o"
                elif crop == "hay":
                    c = "o" if (x - fx) % 4 == 0 else "e" if h < 0.1 else "q"
                else:
                    c = "e" if (x - fx) % 5 == 0 else ("M" if (y - fy) % 2 else "m") if (x - fx) % 5 != 4 else "g"
                cv.put(x, y, c)
    for x in range(258, 350):                                           # the hill's edge below the university
        y = 68 + int(2 * math.sin(x / 9.0))
        cv.put(x, y, "M")
        cv.put(x, y + 1, "X")
        if hsh(x, 0, 14) < 0.3:
            cv.put(x, y + 1, "S")
    walls = [(2, 16, 36, 32, 20), (42, 6, 38, 30, 62), (2, 60, 38, 30, 21), (350, 42, 47, 53, 373)]
    for wx, wy, ww, wh, gate in walls:                                  # garden and asylum walls, with their gates
        for x in range(wx, wx + ww):
            cv.put(x, wy, "s")
            if abs(x - gate) > 1:
                cv.put(x, wy + wh - 2, "z")
                cv.put(x, wy + wh - 1, "S")
        for y in range(wy, wy + wh):
            cv.put(wx, y, "s")
            cv.put(wx + ww - 1, y, "S")
    for gx, gy, gw, gh in ((6, 41, 28, 4), (8, 81, 26, 6)):    # parterres and kitchen beds
        for y in range(gy, gy + gh):
            for x in range(gx, gx + gw):
                if (x + y) % 4 == 0 or y in (gy, gy + gh - 1):
                    cv.put(x, y, "M")
                else:
                    cv.put(x, y, "o")
    for y in range(186, 212):                                           # the breakwater over the sea
        for x in range(90, 150):
            d = poly_dist(x + 0.5, y + 0.5, MOLE)
            if k[y][x] == "sea" and d <= 2.0:
                above = poly_dist(x + 0.5, y - 0.5, MOLE) > 2.0
                below = poly_dist(x + 0.5, y + 1.5, MOLE) > 2.0
                cv.put(x, y, "z" if above else "S" if below else "s" if hsh(x, y, 17) > 0.2 else "z")
                cv.built[y][x] = True
    for y in range(0, 48):                                              # the hedgerow from the woods to the ring
        hx = interp(HEDGE, y)
        for x in range(int(hx) - 1, int(hx) + 2):
            if k[y][x] == "land" and ring_r(x + 0.5, y + 0.5, RING) > 1.0:
                cv.put(x, y, "X" if x > hx or (y + x) % 4 == 0 else "M" if hsh(x, y, 18) > 0.25 else "m")
    draw_paths(cv, k)
    for y in range(118, 157):                                           # the parade ground's sand
        for x in range(298, 344):
            h = hsh(x, y, 15)
            cv.put(x, y, "e" if x in (298, 343) or y in (118, 156) else "o" if h < 0.1 else "q")
    for x0, y0, x1, y1 in ((94, 53, 124, 57), (52, 93, 90, 96)):        # the council's and the opera's forecourts
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                cv.put(x, y, "o" if hsh(x, y, 16) > 0.1 else "q")
    for y in range(H):                                                  # the promenade walk round Old Town
        for x in range(W):
            if k[y][x] == "land" and ring_r(x + 0.5, y + 0.5) > 1.0 and ring_r(x + 0.5, y + 0.5, 2) > 1.0 \
                    and ring_r(x + 0.5, y + 0.5, 4) <= 1.0:
                cv.put(x, y, "e" if hsh(x, y, 4) > 0.15 else "q")
    sx, sy, sw, sh = SQUARE
    fx, fy = FOUNTAIN
    for y in range(sy - 4, sy + sh + 4):                               # the streets round the square
        for x in range(sx - 4, sx + sw + 4):
            if ring_r(x + 0.5, y + 0.5) <= 1.0:
                h = hsh(x, y, 8)
                cv.put(x, y, "z" if h < 0.18 else "S" if h > 0.9 else "s")
    for y in range(sy, sy + sh):
        for x in range(sx, sx + sw):
            edge = x in (sx, sx + sw - 1) or y in (sy, sy + sh - 1)
            d = math.hypot((x + 0.5 - fx) / 1.35, y + 0.5 - fy)
            c = "e" if edge else "p" if 10.5 <= d < 12 or abs(x + 0.5 - fx) < 1 or abs(y + 0.5 - fy) < 1 else "o"
            cv.put(x, y, "q" if c == "o" and hsh(x, y, 9) < 0.06 else c)


def draw_paths(cv, k):
    """Paths: a darker edge first for all, then the cores, so crossings join cleanly. Earth becomes cobbles inside
    Old Town."""
    for core in (False, True):
        for pts, wd, kd in PATHS:
            x0, x1 = max(0, min(p[0] for p in pts) - wd - 2), min(W, max(p[0] for p in pts) + wd + 3)
            y0, y1 = max(0, min(p[1] for p in pts) - wd - 2), min(H, max(p[1] for p in pts) + wd + 3)
            for y in range(y0, y1):
                for x in range(x0, x1):
                    if k[y][x] != "land":
                        continue
                    d = poly_dist(x + 0.5, y + 0.5, pts)
                    cobble = kd == "cobble" or ring_r(x + 0.5, y + 0.5) <= 1.0
                    h = hsh(x, y, 8)
                    if core and d <= wd / 2.0 + 0.2:
                        cv.put(x, y, ("z" if h < 0.15 else "S" if h > 0.92 else "s") if cobble
                               else "q" if h < 0.12 else "g" if h > 0.95 else "e")
                    elif not core and d <= wd / 2.0 + 1.0:
                        cv.put(x, y, "S" if cobble else "g")


def check(cv):
    """The plate's contracts: palette symbols only; Night 6/7 only on water (or in the fountain); and all water
    Night 6/7 except where something stands on it (a bridge, a pier, a boat, the mole)."""
    bad = [(x, y) for y in range(H) for x in range(W) if cv.img[y][x] not in SYM]
    wrong = [(x, y) for y in range(H) for x in range(W) if cv.img[y][x] in WATER
             and cv.kind[y][x] == "land" and (x, y) not in cv.wet]
    dry = [(x, y) for y in range(H) for x in range(W) if cv.kind[y][x] in WET
           and cv.img[y][x] not in WATER and not cv.built[y][x]]
    if bad or wrong or dry:
        raise SystemExit("contract broken: %d unknown symbols, %d water colours on land, %d water not Night 6/7, "
                         "e.g. %s" % (len(bad), len(wrong), len(dry), (bad or wrong or dry)[0]))


def fragments(mask, smallest=30):
    """District pieces of the mask smaller than `smallest` pixels (4-connected): stray bits that ink broken edges
    and steal clicks."""
    seen, small = set(), []
    for y in range(H):
        for x in range(W):
            d = mask[y][x]
            if d == "." or (x, y) in seen:
                continue
            todo, size = [(x, y)], 0
            seen.add((x, y))
            while todo:
                cx, cy = todo.pop()
                size += 1
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in seen and mask[ny][nx] == d:
                        seen.add((nx, ny))
                        todo.append((nx, ny))
            if size < smallest:
                small.append((d, size, (x, y)))
    return small


# ------------------------------------------------------------------ output ---------------------------------------
def write_map(path, title, symbols, rows, note):
    used = sorted({ch for row in rows for ch in row} - {"."})
    with open(path, "w", newline="\n") as f:
        f.write("# %s\n# %s\n" % (title, note))
        f.write("# Written by art_source/map/compose_gravenholm.py (M14 plan 4F); regenerate, don't hand-edit.\n")
        f.write("frame_size: %dx%d\nlegend:\n" % (W, H))
        for ch in used:
            f.write("%s = %s\n" % (ch, symbols[ch]))
        f.write("frame: %s\n" % os.path.splitext(os.path.basename(path))[0])
        for row in rows:
            f.write("".join(row) + "\n")


def write_png(path, rgb_rows, scale=1):
    """A plain RGB(A) PNG from rows of (r, g, b) or None (transparent); stdlib only, so `py -I` needs no Pillow."""
    h, w = len(rgb_rows), len(rgb_rows[0])
    raw = bytearray()
    for row in rgb_rows:
        line = bytearray()
        for px in row:
            line += (bytes(px) + b"\xff" if px else b"\x00\x00\x00\x00") * scale
        for _ in range(scale):
            raw += b"\x00" + line

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w * scale, h * scale, 8, 6, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def rgb(rows, colours, box=(0, 0, W, H)):
    x0, y0, w, h = box
    return [[GPL[colours[rows[y][x]]] if rows[y][x] != "." else None for x in range(x0, x0 + w)]
            for y in range(y0, y0 + h)]


def footprints(plate):
    """Each place's footprint: the union of what was drawn for it; its position, the footprint's centre."""
    out = {}
    for pid, rects in plate.rects.items():
        x0, y0 = min(r[0] for r in rects), min(r[1] for r in rects)
        x1, y1 = max(r[2] for r in rects), max(r[3] for r in rects)
        out[pid] = ((x0 + x1) // 2, (y0 + y1) // 2), (x0, y0, x1 - x0, y1 - y0)
    return out


def update_tres(path, plate):
    """Writes the anchors and each place's position, footprint and drawn; ids, names, text and flags untouched.
    Refuses if a place's position or footprint centre is off its own district."""
    text = open(path, encoding="utf-8").read()
    prints = footprints(plate)
    code = {v[2]: k for k, v in MASK.items()}
    blocks = dict(re.findall(r'\[sub_resource type="Resource" id="(\w+)"\]\n(.*?)(?=\n\n|\Z)', text, re.S))
    missing = [pid for pid in blocks if pid.startswith("place_") and pid not in prints]
    if missing:
        raise SystemExit("not drawn or marked: %s" % missing)
    for pid, ((px, py), (fx, fy, fw, fh)) in prints.items():
        district = re.search(r'district = &"(\w+)"', blocks[pid]).group(1)
        for x, y in ((px, py), (fx + fw // 2, fy + fh // 2)):
            if plate.mask[y][x] != code[district]:
                raise SystemExit("%s: (%d, %d) is on %s, not %s" % (pid, x, y, plate.mask[y][x], district))
    for d, (x, y) in ANCHORS.items():
        if plate.mask[y][x] != code[d]:
            raise SystemExit("%s's anchor is off its district" % d)

    def block(sid, fn):
        nonlocal text
        m = re.search(r'(\[sub_resource type="Resource" id="%s"\]\n)(.*?)(?=\n\n|\Z)' % sid, text, re.S)
        text = text[:m.start(2)] + fn(m.group(2)) + text[m.end(2):]

    for sid, (x, y) in ANCHORS.items():
        block(sid, lambda b, x=x, y=y: re.sub(r"anchor = Vector2\([^)]*\)", "anchor = Vector2(%d, %d)" % (x, y), b))
    for pid, ((px, py), rect) in prints.items():
        drawn = "drawn = true" in blocks[pid]

        if "\nposition = " not in "\n" + blocks[pid]:
            raise SystemExit("%s has no position line in %s" % (pid, path))

        def edit(b, px=px, py=py, rect=rect, drawn=drawn):
            out = []
            for ln in b.split("\n"):
                if ln.startswith(("footprint = ", "drawn = ")):
                    continue
                if ln.startswith("position = "):
                    out += ["position = Vector2(%d, %d)" % (px, py), "footprint = Rect2(%d, %d, %d, %d)" % rect]
                    continue
                out.append(ln)
            if drawn:
                at = next((i for i, ln in enumerate(out) if ln.startswith("home = ")), len(out))
                out.insert(at, "drawn = true")
            return "\n".join(out)
        block(pid, edit)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


ARITY = {"--preview": 1, "--centrepiece": 1, "--detail": 6, "--data": 0}


def options(args):
    """The command line: known options with all their values, or an error."""
    out, i = {}, 0
    while i < len(args):
        a = args[i]
        if a not in ARITY:
            raise SystemExit("unknown option %r; usage: see the top of this script" % a)
        vals = args[i + 1:i + 1 + ARITY[a]]
        if len(vals) < ARITY[a] or any(v.startswith("--") for v in vals):
            raise SystemExit("%s needs %d value(s)" % (a, ARITY[a]))
        if a == "--detail" and not all(v.isdigit() for v in vals[1:]):
            raise SystemExit("--detail needs <png> x y w h scale, numbers after the path")
        out[a] = vals
        i += 1 + ARITY[a]
    return out


def main():
    opts = options(sys.argv[1:])
    plate = Plate().draw()
    plate_syms = {k: v for k, v in SYM.items()}
    mask_syms = {k: v[0] for k, v in MASK.items()}
    write_map(os.path.join(HERE, "gravenholm_map.txt"), "Gravenholm: the game-world map (M14 plan 4F), 400x224.",
              plate_syms, plate.cv.img, "Ground, water, paths, buildings and trees; names, boundaries and marks are "
              "drawn at run time.")
    write_map(os.path.join(HERE, "gravenholm_districts.txt"), "Gravenholm: the district mask (M14 plan 4F), 400x224.",
              mask_syms, plate.mask, "One flat colour per district (MapDistrictData.mask_colour); sea, harbour, "
              "river and moat transparent.")
    counts = {k: sum(row.count(k) for row in plate.mask) for k in MASK}
    total = sum(counts.values())
    print("district shares: " + ", ".join("%s %.1f%%" % (MASK[k][2], 100.0 * v / total) for k, v in counts.items()))
    for pid, (pos, rect) in sorted(footprints(plate).items()):
        print("%-20s %-11s %s" % (pid, pos, rect))
    if "--preview" in opts:
        out = opts["--preview"][0]
        os.makedirs(out, exist_ok=True)
        write_png(os.path.join(out, "map_1x.png"), rgb(plate.cv.img, SYM))
        write_png(os.path.join(out, "map_3x.png"), rgb(plate.cv.img, SYM), 3)
        write_png(os.path.join(out, "mask_1x.png"), rgb(plate.mask, mask_syms))
    if "--centrepiece" in opts:
        out = opts["--centrepiece"][0]
        os.makedirs(out, exist_ok=True)
        box = (122, 32, 164, 124)
        write_png(os.path.join(out, "centrepiece.png"), rgb(plate.cv.img, SYM, box))
        write_png(os.path.join(out, "centrepiece_3x.png"), rgb(plate.cv.img, SYM, box), 3)
    if "--detail" in opts:                                              # a close-up for review: path x y w h scale
        x, y, w, h, z = (int(v) for v in opts["--detail"][1:])
        write_png(opts["--detail"][0], rgb(plate.cv.img, SYM, (x, y, w, h)), z)
    if "--data" in opts:
        update_tres(os.path.join(ROOT, "content", "world", "gravenholm_map.tres"), plate)
        print("updated content/world/gravenholm_map.tres")
    print("wrote gravenholm_map.txt and gravenholm_districts.txt")


if __name__ == "__main__":
    main()

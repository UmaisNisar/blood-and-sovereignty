"""M14 review aids (not project code): a labelled 4x contact sheet of the new atlases, and a mock quay building
row composed from the Godot-rendered PNGs under the M13 mocks' APPROXIMATE night lighting (albedo x (ambient + sum
of smooth point lights), Candle 4-6 pixels unshaded as prop_glow.gdshader does). Not the game renderer, not a
layout: W composes the real quay."""
import sys
sys.path.insert(0, "R:/repos/blood-and-sovereignty/reports/m13_env")
from PIL import Image, ImageOps  # noqa: E402
import mock as m13  # noqa: E402

R = "R:/repos/blood-and-sovereignty/"
OUT = R + "art_source/environment/previews/"
load = m13.load
FT = load("environment/slice_facade_tiles.png")
FP = load("props/slice_facade_props.png")
QP = load("props/slice_quay_props.png")
QL = load("props/slice_quay_large_props.png")
FA = load("props/slice_fireplace_anim.png")
ST, DT, DP, LP = m13.M3_STREET, m13.DT, m13.DP, m13.LP
M3P = m13.M3_PROPS
ADRIAN = load("characters/adrian/adrian_idle.png").crop((0, 0, 32, 32))

FN = [l.split(":", 1)[1].strip() for l in open(R + "art_source/environment/slice_facade_tiles.txt") if l.startswith("frame:")]
F = {n: i for i, n in enumerate(FN)}


def names(path):
    return m13.names(path)


def contact_sheet():
    items = [
        ("slice_facade_tiles.png - 56 tiles, 16x16, 8 columns (6x). Overlays are transparent around their shapes",
         m13.labelled_grid(FT, 16, 16, 8, FN, 6)),
        ("slice_facade_props.png - 10 pieces, 32x48 cells, 5 columns (4x)",
         m13.labelled_grid(FP, 32, 48, 5, names("art_source/props/slice_facade_props.txt"), 4)),
        ("slice_quay_props.png - 9 props, 32x48 cells, 9 columns (4x)",
         m13.labelled_grid(QP, 32, 48, 9, names("art_source/props/slice_quay_props.txt"), 4)),
        ("slice_quay_large_props.png - 6 props, 64x64 cells, 3 columns (4x)",
         m13.labelled_grid(QL, 64, 64, 3, names("art_source/props/slice_quay_large_props.txt"), 4)),
        ("slice_fireplace_anim.png - 6 frames, 64x64, one row (4x); about 10 fps",
         m13.labelled_grid(FA, 64, 64, 6, [f"frame {i}" for i in range(6)], 4)),
        ("slice_fireplace_flames.png - the same fire, 6 frames of 24x16 for FireplaceFire over the M13 fireplace (8x)",
         m13.labelled_grid(load("props/slice_fireplace_flames.png"), 24, 16, 6, [str(i) for i in range(6)], 8)),
    ]
    sheet = m13.stack(items)
    sheet.save(OUT + "m14_contact_sheet_4x.png")
    print("wrote", OUT + "m14_contact_sheet_4x.png", sheet.size)


def ft(name):
    return m13.tile(FT, F[name], 8)


def fp(i):
    return m13.prop(FP, i, 5)


def qp(i):
    return m13.prop(QP, i, 9)


def ql(i):
    return m13.prop(QL, i, 3, 64, 64)


class Row(m13.Room):
    def o(self, name, tx, ty):
        """An overlay tile on top of what is already painted."""
        self.ground.alpha_composite(ft(name), (tx * 16, ty * 16))

    def s(self, im, tx, ty):
        """A wall-mounted piece pasted on the wall (not sorted), top-left at a tile corner plus an offset."""
        self.ground.alpha_composite(im, (tx, ty))


def quay_row():
    W, H = 40, 18
    r = Row(W, H, (0.40, 0.47, 0.66))
    GROUND = 128   # the house fronts' ground line (bottom of row 7)
    # ---------------- the quay
    for tx in range(W):
        r.t(ST, 3 + tx % 2, 8, tx, 8)
        for ty in (9, 10, 11, 12):
            r.t(ST, (tx * 7 + ty * 3) % 3, 8, tx, ty)
        r.t(ST, 3 + (tx + 1) % 2, 8, tx, 13)
        r.t(ST, 16, 8, tx, 14)
        for ty in (15, 16, 17):
            r.t(ST, 14, 8, tx, ty)
    for tx in range(14, 17):   # a short pier
        for ty in (14, 15, 16):
            r.t(DT, [16, 17, 18][tx - 14], 8, tx, ty)
        r.t(DT, [24, 25, 26][tx - 14], 8, tx, 17)
    r.t(DT, 8, 8, 36, 14)     # the quay ladder under the canal hatch
    r.t(DT, 22, 8, 6, 14)     # steps down to the water
    for tx, ty in ((3, 10), (22, 11), (29, 9), (12, 12)):
        r.t(DT, 1, 8, tx, ty)
    r.t(DT, 4, 8, 19, 9)
    # ---------------- 1. the chandler's (M3 masonry), cols 0-7: HQ stair door, shopfront, display under an awning
    for tx in range(0, 8):
        r.t(FT, F["slate_a" if tx % 3 else "slate_b"], 8, tx, 0)
        r.t(FT, F["slate_a" if (tx + 1) % 3 else "slate_b"], 8, tx, 1)
        r.o("roof_ridge", tx, 0); r.o("roof_eaves", tx, 1)
        for ty in range(2, 7):
            r.t(ST, 6 + (tx + ty) % 2, 8, tx, ty)
        r.t(ST, 9, 8, tx, 7)
        r.o("eaves_shadow", tx, 2)
    r.o("chimney_top", 1, 0); r.o("dormer_lit", 4, 1); r.o("parapet_r", 7, 0); r.o("parapet_r", 7, 1)
    for tx, lit in ((1, True), (3, True), (5, True), (7, False)):
        k = "lit" if lit else "dark"
        r.o(f"window_{k}_t", tx, 2); r.o(f"window_{k}_b", tx, 3)
    for ty in range(2, 8):
        r.o("quoin_r", 7, ty)
    r.o("awning_l", 6, 4); r.o("awning_r", 7, 4)
    r.o("damp_moss", 0, 7); r.o("damp_moss", 6, 7)
    r.s(fp(6), 6 * 16 - 2, 2 * 16 + 4)              # the chandler's hanging sign
    r.p(fp(3), 16, GROUND)                           # the stair door up to Adrian's room (the HQ)
    r.t(FT, F["step_l"], 8, 0, 8); r.t(FT, F["step_r"], 8, 1, 8)
    r.p(ql(0), 64, GROUND, sort=GROUND - 60)         # the shopfront (on the wall)
    r.p(ql(4), 112, GROUND + 4)                      # the chandler's display, under the awning
    # ---------------- 2. the Anchor (M3 brick) cols 8-12: a stepped-gable house and a lower bay
    for tx in range(8, 13):
        for ty in range(2, 7):
            r.t(ST, 10 + (tx + ty) % 2, 8, tx, ty)
        r.t(DT, 20, 8, tx, 7)
    for tx in (8, 9, 10):   # the Anchor's own pantile roof, seen behind its gable
        r.t(FT, F["pantile_a" if tx % 2 else "pantile_b"], 8, tx, 0); r.t(FT, F["pantile_b"], 8, tx, 1)
    for i, (dx, dy) in enumerate(((0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1))):
        nm = ("gable_step_" + ("tl", "tm", "tr", "bl", "bm", "br")[i])
        r.o(nm, 8 + dx, dy)
    for tx in (11, 12):   # the lower bay: pantiles, its own eaves
        r.t(FT, F["pantile_a" if tx % 2 else "pantile_b"], 8, tx, 1)
        r.t(ST, 10 + tx % 2, 8, tx, 0)
        r.o("roof_eaves", tx, 1); r.o("eaves_shadow", tx, 2)
    for tx in (11, 12):
        r.t(FT, F["pantile_b" if tx % 2 else "pantile_a"], 8, tx, 0)
        r.o("roof_ridge", tx, 0)
    r.o("parapet_l", 11, 0); r.o("parapet_l", 11, 1)
    for tx in range(8, 13):
        r.o("brick_band", tx, 4)
    r.o("wall_anchors", 8, 3); r.o("wall_anchors", 10, 3)
    r.o("window_small_lit", 8, 2); r.o("window_small_lit", 10, 2); r.o("window_small_lit", 9, 3)
    r.o("window_lit_t", 10, 5); r.o("window_lit_b", 10, 6)
    r.o("window_lit_t", 12, 2); r.o("window_lit_b", 12, 3)
    r.o("window_lit_t", 12, 5); r.o("window_lit_b", 12, 6)
    r.s(fp(8), 12 * 16 - 8, 4 * 16 + 3)              # window box
    for ty in range(2, 8):
        r.o("quoin_l", 8, ty)
    r.p(fp(1), 144, GROUND)                          # the Anchor's door
    r.t(FT, F["step_l"], 8, 8, 8); r.t(FT, F["step_r"], 8, 9, 8)
    r.s(fp(5), 11 * 16 - 1, 3 * 16 - 4)              # the Anchor's sign
    r.t(FT, F["cellar_flap"], 8, 11, 8)
    r.p(ql(3), 214, 172)                             # the dray, barrels for the cellar flap
    # ---------------- 3. the seamen's mission (render) cols 13-19: a pitched gable, a central door
    for tx in range(13, 20):
        r.t(FT, F["slate_a" if tx % 2 else "slate_b"], 8, tx, 0); r.t(FT, F["slate_a"], 8, tx, 1)
        r.o("roof_ridge", tx, 0); r.o("roof_eaves", tx, 1)
        for ty in range(2, 7):
            r.t(FT, F["render_b" if (tx, ty) == (19, 6) else "render_a"], 8, tx, ty)
        r.t(FT, F["render_plinth"], 8, tx, 7)
        r.o("eaves_shadow", tx, 2)
        r.o("string_course", tx, 4)
    for i, (dx, dy) in enumerate(((0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1))):
        r.o("gable_plain_" + ("tl", "tm", "tr", "bl", "bm", "br")[i], 15 + dx, dy)
    for tx in (14, 18):
        r.o("window_lit_t", tx, 2); r.o("window_lit_b", tx, 3)
        r.o("window_lit_t", tx, 5); r.o("window_lit_b", tx, 6)
        r.s(fp(8), tx * 16 - 8, 7 * 16 - 21)
    r.o("drainpipe_head", 13, 2)
    for ty in range(3, 7):
        r.o("drainpipe", 13, ty)
    r.o("drainpipe_shoe", 13, 7)
    r.p(fp(2), 264, GROUND)                          # the mission's door
    r.s(fp(7), 264 - 16, 3 * 16 - 1 + 4 - 20 + 16)   # MISSION over it
    r.t(FT, F["step_l"], 8, 16, 8); r.t(FT, F["step_r"], 8, 17, 8)
    r.p(m13.prop(DP, 15, 8), 300, 146)               # the bench (the quay's save point)
    r.p(ql(2), 262, 222)                             # the fish stall by the pier
    # ---------------- 4. a boarded house cols 20-24, chimney and dormer, the pump and trough
    for tx in range(20, 25):
        r.t(FT, F["slate_b" if tx == 22 else "slate_a"], 8, tx, 0); r.t(FT, F["slate_a"], 8, tx, 1)
        r.o("roof_ridge", tx, 0); r.o("roof_eaves", tx, 1)
        for ty in range(2, 7):
            r.t(FT, F["boards_b" if (tx, ty) == (24, 5) else "boards_a"], 8, tx, ty)
        r.t(FT, F["boards_plinth"], 8, tx, 7)
        r.o("eaves_shadow", tx, 2)
    r.o("chimney_top", 23, 0); r.o("dormer_dark", 21, 1)
    r.o("window_small_dark", 20, 3); r.o("window_small_lit", 22, 3); r.o("window_small_dark", 24, 3)
    r.o("window_shut_t", 20, 5); r.o("window_shut_b", 20, 6)
    r.o("window_dark_t", 21, 5); r.o("window_dark_b", 21, 6)
    r.o("damp_moss", 20, 7); r.o("damp_moss", 21, 7)
    r.p(fp(3), 384, GROUND)
    r.t(FT, F["step_l"], 8, 23, 8); r.t(FT, F["step_r"], 8, 24, 8)
    r.p(qp(5), 340, 140); r.p(qp(6), 360, 146)       # pump and trough
    # ---------------- 5. the Sable warehouse (M3 brick, M13 cornice/plinth) cols 25-39, a parapet, no roof seen
    for tx in range(25, 40):
        r.t(DT, 19, 8, tx, 0)
        for ty in range(1, 7):
            r.t(ST, 10 + (tx + ty) % 2, 8, tx, ty)
        r.t(DT, 20, 8, tx, 7)
    r.o("parapet_l", 25, 0)
    for tx in (27, 29, 35, 37):
        r.o("window_dark_t", tx, 1); r.o("window_dark_b", tx, 2)
    for tx in (26, 38):
        r.o("wall_anchors", tx, 3)
    for tx in (27, 37):
        r.o("window_small_dark", tx, 5)
    r.t(DT, 5, 8, 32, 2); r.t(DT, 13, 8, 32, 3)      # M13 loading hatch
    r.p(m13.prop(DP, 8, 8), 520, 48, sort=0)         # M13 hoist above it
    r.p(ql(1), 520, GROUND, sort=GROUND - 60)        # the loading doorway
    r.p(fp(4), 440, GROUND)                          # the side door
    for x in (476, 564):
        r.p(m13.prop(DP, 7, 8), x, 104, sort=0)      # M13 wall lanterns
        r.light(x, 84, energy=0.8, radius=70)
    r.p(qp(2), 470, 156); r.p(qp(3), 572, 152); r.p(qp(3), 600, 158)   # pallets by the doorway
    r.p(m13.prop(LP, 2, 4, 64, 64), 612, 226)        # M13 crane at the edge
    r.p(qp(4), 640 - 30, 205)                        # the sling under its hook
    r.flat(qp(7), 584, 224)                          # the canal hatch above the ladder
    # ---------------- the edge: mooring posts, bollards, boats, lamps
    for x in (40, 132, 316, 440):
        r.p(qp(0), x, 226)
    r.p(qp(1), 200, 226); r.p(m13.prop(DP, 5, 8), 520, 226)
    r.p(m13.prop(LP, 1, 4, 64, 64), 200, 286, sort=240); r.p(m13.prop(LP, 0, 4, 64, 64), 470, 282, sort=238)
    for x in (88, 320, 520):
        r.p(m13.prop(M3P, 0, 7), x, 212)
        r.light(x, 176, energy=1.0, radius=110)
    for x, y in ((24, 52), (56, 52), (88, 52), (168, 92), (200, 52), (200, 100), (232, 52), (232, 100), (296, 52),
                 (296, 100), (360, 52)):
        r.light(x, y, energy=0.4, radius=38)
    r.light(64, 100, energy=0.6, radius=60); r.light(144, 70, energy=0.5, radius=40); r.light(104, 104, energy=0.4, radius=40)
    r.light(250, 196, energy=0.5, radius=50)
    # Adrian for scale, by the HQ door
    r.p(ADRIAN, 52, 150)
    return r.render()


def hatch_and_fire():
    """The hatch's two states on the quay, and the fireplace in an HQ wall, under the same approximation."""
    r = Row(6, 6, (0.40, 0.47, 0.66))
    for tx in range(6):
        for ty in range(3):
            r.t(ST, (tx * 7 + ty * 3) % 3, 8, tx, ty)
        r.t(ST, 16, 8, tx, 3)
        for ty in (4, 5):
            r.t(ST, 14, 8, tx, ty)
    r.t(DT, 8, 8, 1, 3); r.t(DT, 8, 8, 4, 3)
    r.flat(qp(7), 24, 48); r.p(qp(8), 72, 48)
    r.p(ADRIAN, 72, 30, sort=29)
    r.light(48, 20, energy=0.6, radius=80)
    # the HQ corner, interior ambient
    hq = Row(8, 6, (0.36, 0.32, 0.36))
    I3, IT = m13.M3_INT, m13.IT
    for tx in range(8):
        hq.t(I3, 4, 8, tx, 0); hq.t(IT, 13, 5, tx, 1); hq.t(I3, 3, 8, tx, 2)
        for ty in (3, 4, 5):
            hq.t(I3, (tx + ty) % 2, 8, tx, ty)
    hq.t(IT, 14, 5, 3, 3); hq.t(IT, 14, 5, 4, 3)
    hq.p(FA.crop((0, 0, 64, 64)), 64, 62)
    hq.light(64, 50, energy=1.5, radius=120)
    a, b = r.render(), hq.render()
    out = Image.new("RGBA", (a.width + 16 + b.width, max(a.height, b.height)), m13.BG + (255,))
    out.alpha_composite(a, (0, 0)); out.alpha_composite(b, (a.width + 16, 0))
    return out


def mocks():
    q = quay_row()
    items = [("Mock quay row at night (approximate lighting, NOT the game renderer, not a layout), 2x. West to east: "
              "the chandler's (HQ door, shopfront, display), the Anchor (stepped gable), the mission (pitched gable), "
              "a boarded house (pump, trough), the Sable warehouse (loading doorway, pallets, crane, canal hatch)",
              m13.up(q, 2)),
             ("Canal hatch closed and open (Adrian for scale), and the fireplace (frame 0) in an HQ wall, 2x",
              m13.up(hatch_and_fire(), 2))]
    sheet = m13.stack(items)
    sheet.save(OUT + "m14_mock_quay_row_2x.png")
    ImageOps.grayscale(sheet.convert("RGB")).convert("RGBA").save(OUT + "m14_mock_quay_row_2x_grey.png")
    print("wrote", OUT + "m14_mock_quay_row_2x.png", sheet.size)


if __name__ == "__main__":
    contact_sheet()
    mocks()

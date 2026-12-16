"""In-context previews for the M14 addendum art, written beside the M13/M14 previews."""
from PIL import Image, ImageDraw, ImageOps
from common import R
OUT = R + "art_source/characters/previews/"
BG, INK = (30, 32, 40, 255), (230, 222, 205)
A = R + "assets/"


def L(p):
    return Image.open(A + p).convert("RGBA")


def cell(im, c, r, w=32, h=32):
    return im.crop((c * w, r * h, c * w + w, r * h + h))


tile = L("environment/slice_interior_tiles.png").crop((48, 0, 64, 16))


def floor(w, h):
    f = Image.new("RGBA", (w, h))
    for y in range(0, h, 16):
        for x in range(0, w, 16):
            f.paste(tile, (x, y))
    return f


adr_i, adr_w = L("characters/adrian/adrian_idle.png"), L("characters/adrian/adrian_walk.png")
rim_i = L("characters/adrian/adrian_frenzy_idle.png")
feed = L("characters/adrian/adrian_feed.png")
g_idle = L("characters/sable_quay_guard/sable_quay_guard_idle.png")
g_int = L("characters/sable_quay_guard/sable_quay_guard_interrupted.png")
g_wind = L("characters/sable_quay_guard/sable_quay_guard_wind_up.png")
k_idle = L("characters/sable_hold_keeper/sable_hold_keeper_idle.png")
k_int = L("characters/sable_hold_keeper/sable_hold_keeper_interrupted.png")
on, off = L("vfx/frenzy_on.png"), L("vfx/frenzy_off.png")
ten, claw, bind = L("vfx/grasp_tendril.png"), L("vfx/grasp_claw.png"), L("vfx/grasp_bind.png")
bolt, imp = L("vfx/blood_bolt.png"), L("vfx/blood_bolt_impact.png")


def scene(fn, w=112):
    s = floor(w, 40)
    fn(s)
    return s


def put_feet(s, im, fx, fy):
    s.alpha_composite(im, (fx - 16, fy - 32))


def frenzy(f, burst, rim_row=0):
    def d(s):
        put_feet(s, cell(k_idle, 0, 2).transpose(Image.FLIP_LEFT_RIGHT), 78, 36)    # a keeper facing him
        if burst is not None:
            s.alpha_composite(cell(burst, f, 0, 48, 32), (24 - 24, 36 - 28))
        put_feet(s, cell(adr_i, 0, 2), 24, 36)
        put_feet(s, cell(rim_i, 0, 2 + rim_row), 24, 36)
    return d


def grasp(f, n_seg):
    def d(s):
        put_feet(s, cell(g_idle, 0, 2).transpose(Image.FLIP_LEFT_RIGHT), 92, 36)
        put_feet(s, cell(adr_i, 0, 2), 20, 36)
        y = 36 - 18                                   # chest height, band top at the cell's row 4
        for i in range(n_seg):
            s.alpha_composite(cell(ten, i % 3 == 0 and f or (f + i) % 3, 0, 16, 16), (26 + i * 16, y - 8))
        s.alpha_composite(cell(claw, min(f, 2), 0, 16, 16), (26 + n_seg * 16, y - 8))
        if f == 2:
            put_feet(s, cell(bind, 1, 0), 92, 36)
    return d


def bolt_scene(f):
    def d(s):
        if f < 2:
            put_feet(s, cell(g_wind, 0, 2).transpose(Image.FLIP_LEFT_RIGHT), 92, 36)
            s.alpha_composite(cell(bolt, f, 0, 16, 16), (40 + f * 24 - 11, 36 - 10 - 8))
        else:
            put_feet(s, cell(g_int, f - 2, 2).transpose(Image.FLIP_LEFT_RIGHT), 92, 36)
            s.alpha_composite(cell(imp, f - 2, 0, 16, 16), (86 - 8, 36 - 14 - 8))
        put_feet(s, cell(adr_i, 0, 2), 20, 36)
    return d


def feed_scene(row, f):
    """Fed from behind, the target faces away from Adrian. y-sorted as in the game: the lower feet draw on top."""
    def d(s):
        if row == 2:
            put_feet(s, cell(g_int, 1, 2), 56, 36)                         # the guard, his back to Adrian
            put_feet(s, cell(feed, f, 2), 56 - 6, 36)
        elif row == 1:                                                     # Adrian faces up: the target beyond him
            put_feet(s, cell(g_idle, 0, 1), 56, 32)
            put_feet(s, cell(feed, f, 1), 56, 36)
        else:                                                              # Adrian faces down: the target in front
            put_feet(s, cell(feed, f, 0), 56, 32)
            put_feet(s, cell(g_idle, 0, 0), 56, 36)
    return d


rows = [
    ("Blood Frenzy: activation burst (4 frames), then active bright / dim rim (the pulse), then expiry (4 frames)",
     [frenzy(i, on) for i in range(4)] + [frenzy(0, None, 0), frenzy(0, None, 3)] + [frenzy(i, off) for i in range(4)]),
    ("Predatory Grasp: reach (segments + claw 0), contact (claw 1), grip with the bind on the guard (claw 2)",
     [grasp(0, 1), grasp(0, 2), grasp(1, 3), grasp(2, 3)]),
    ("Blood Bolt: in flight (2 of 4 frames) at a guard winding up, then impact + the interrupted flinch (2 frames)",
     [bolt_scene(0), bolt_scene(1), bolt_scene(2), bolt_scene(3)]),
    ("Feeding pose: side (lean in, bite) on a guard from behind; facing up (beyond him); facing down (in front)",
     [feed_scene(2, 0), feed_scene(2, 1), feed_scene(1, 0), feed_scene(1, 1), feed_scene(0, 0), feed_scene(0, 1)]),
]
K = 3
strips = []
for title, fns in rows:
    imgs = [scene(fn) for fn in fns]
    w = sum(i.width + 4 for i in imgs)
    one = Image.new("RGBA", (w, 40), BG)
    x = 0
    for i in imgs:
        one.paste(i, (x, 0)); x += i.width + 4
    strips.append((title, one))
W_ = max(o.width for _, o in strips) * K + 16
H_ = sum(40 * K + 40 + 40 + 24 for _ in strips) + 16
sheet = Image.new("RGBA", (W_, H_), BG)
d = ImageDraw.Draw(sheet)
y = 8
for title, one in strips:
    d.text((8, y), title + "   [warehouse planks; 3x, then 1x and 1x greyscale]", fill=INK)
    sheet.alpha_composite(one.resize((one.width * K, one.height * K), Image.NEAREST), (8, y + 14))
    sheet.alpha_composite(one, (8, y + 14 + 40 * K + 4))
    sheet.alpha_composite(ImageOps.grayscale(one.convert("RGB")).convert("RGBA"), (16 + one.width, y + 14 + 40 * K + 4))
    y += 40 * K + 40 + 40 + 24
sheet.save(OUT + "m14_abilities_3x.png")

icons = L("ui/abilities/ability_icons.png")
p = Image.new("RGBA", (icons.width + 8, icons.height + 8), (20, 27, 45, 255))       # the HUD panel, Night 2
p.alpha_composite(icons, (4, 4))
big = p.resize((p.width * 6, p.height * 6), Image.NEAREST)
s = Image.new("RGBA", (big.width + 16, big.height + 30 + p.height * 2 + 8), BG)
ImageDraw.Draw(s).text((8, 4), "ability icons on the HUD panel (Night 2): feed, veil, bolt, senses, frenzy, grasp; row 2 unavailable. 6x, then 1x and greyscale", fill=INK)
s.alpha_composite(big, (8, 22))
s.alpha_composite(p, (8, 26 + big.height))
s.alpha_composite(ImageOps.grayscale(p.convert("RGB")).convert("RGBA"), (16 + p.width, 26 + big.height))
s.save(OUT + "m14_ability_icons_6x.png")
print("ok")

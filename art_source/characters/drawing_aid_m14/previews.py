"""Writes the M14 preview sheets into art_source/characters/previews/ (beside the M13 lineup): every new sheet
on the real floors, colour and greyscale (ITU-R 601), plus a 1x state ladder per enemy."""
from PIL import Image, ImageDraw, ImageOps
from common import R
OUT = R + "art_source/characters/previews/"
BG, INK = (30, 32, 40, 255), (230, 222, 205)
TILES = {"street cobbles": (R + "assets/environment/street_tiles.png", (0, 0)),
         "warehouse planks": (R + "assets/environment/slice_interior_tiles.png", (48, 0)),
         "HQ boards": (R + "assets/environment/interior_tiles.png", (0, 0))}


def tile(name):
    p, (x, y) = TILES[name]
    return Image.open(p).convert("RGBA").crop((x, y, x + 16, y + 16))


def floor(t, w, h):
    f = Image.new("RGBA", (w, h))
    for y in range(0, h, 16):
        for x in range(0, w, 16):
            f.paste(t, (x, y))
    return f


def sheet(path):
    return Image.open(R + path).convert("RGBA")


def panel(img, t, gap=2, cell=32):
    """A sheet laid out with a gap between frames, on a floor."""
    cols, rows = img.width // cell, img.height // cell
    p = floor(t, cols * (cell + gap) - gap, rows * (cell + gap) - gap)
    for r in range(rows):
        for c in range(cols):
            p.alpha_composite(img.crop((c * cell, r * cell, c * cell + cell, r * cell + cell)), (c * (cell + gap), r * (cell + gap)))
    return p


def up(im, k):
    return im.resize((im.width * k, im.height * k), Image.NEAREST)


def labelled(sections, k, floor_name, grey=False, title=""):
    """sections: list of (label, image path, cell). Lays them left to right."""
    t = tile(floor_name)
    ps = [(lab, panel(sheet(p), t, cell=c)) for lab, p, c in sections]
    w = sum(p.width * k + 12 for _, p in ps) + 12
    h = max(p.height for _, p in ps) * k + 40
    out = Image.new("RGBA", (w, h), BG)
    d = ImageDraw.Draw(out)
    d.text((8, 4), title + f"  [{floor_name}{', GREYSCALE ITU-R 601' if grey else ''}; {k}x nearest; rows down, up, right]", fill=INK)
    x = 12
    for lab, p in ps:
        d.text((x, 20), lab, fill=INK)
        im = up(p, k)
        if grey:
            im = ImageOps.grayscale(im.convert("RGB")).convert("RGBA")
        out.alpha_composite(im, (x, 36))
        x += im.width + 12
    return out


def stack(images):
    w = max(i.width for i in images)
    out = Image.new("RGBA", (w, sum(i.height for i in images)), BG)
    y = 0
    for i in images:
        out.alpha_composite(i, (0, y))
        y += i.height
    return out


def ladder(name, k=1):
    """Every state of one enemy facing right on the warehouse planks, at 1x and 3x: the readability test."""
    base = f"assets/characters/{name}/{name}_"
    picks = [("idle", "idle", 2, 0), ("look", "look", 2, 1), ("look", "look", 2, 3), ("walk", "walk", 2, 2),
             ("patrol", "patrol", 2, 2), ("suspicious", "suspicious", 2, 0), ("alert", "alert", 2, 0),
             ("run", "run", 2, 2), ("wind_up", "wind_up", 2, 0), ("staggered", "react", 0, 0), ("defeated", "react", 1, 0)]
    t = tile("warehouse planks")
    strip = floor(t, len(picks) * 36, 32)
    for i, (lab, f, row, col) in enumerate(picks):
        im = sheet(base + f + ".png")
        strip.alpha_composite(im.crop((col * 32, row * 32, col * 32 + 32, row * 32 + 32)), (i * 36, 0))
    return [lab for lab, *_ in picks], strip


def ladders():
    rows = []
    for n in ("sable_quay_guard", "sable_hold_keeper"):
        labels, s = ladder(n)
        rows.append((n, labels, s))
    k = 3
    w = rows[0][2].width * k + 24
    out = Image.new("RGBA", (w, len(rows) * (32 * k + 32 + 32 + 32) + 24), BG)
    d = ImageDraw.Draw(out)
    d.text((8, 4), "state ladder, facing right, warehouse planks: 3x, then 1x, then 1x greyscale", fill=INK)
    y = 22
    for n, labels, s in rows:
        d.text((12, y), n + ":  " + " | ".join(labels), fill=INK)
        out.alpha_composite(up(s, k), (12, y + 14))
        out.alpha_composite(s, (12, y + 14 + 32 * k + 6))
        out.alpha_composite(ImageOps.grayscale(s.convert("RGB")).convert("RGBA"), (12 + s.width + 12, y + 14 + 32 * k + 6))
        y += 32 * k + 32 + 32 + 32
    return out


for n, short in (("sable_quay_guard", "guard"), ("sable_hold_keeper", "keeper")):
    b = f"assets/characters/{n}/{n}_"
    a = [("idle (M13)", b + "idle.png", 32), ("look", b + "look.png", 32), ("suspicious", b + "suspicious.png", 32),
         ("alert", b + "alert.png", 32), ("wind_up", b + "wind_up.png", 32)]
    g = [("walk (M13)", b + "walk.png", 32), ("patrol", b + "patrol.png", 32), ("run", b + "run.png", 32)]
    stack([labelled(a, 3, "street cobbles", title=n + ": poses"), labelled(a, 3, "warehouse planks", True, title=n + ": poses"),
           labelled(g, 3, "street cobbles", title=n + ": gaits"), labelled(g, 3, "warehouse planks", True, title=n + ": gaits")]
          ).save(OUT + f"m14_{short}_postures_3x.png")
v = [("dissolve", "assets/characters/adrian/adrian_veil_dissolve.png", 32), ("reform", "assets/characters/adrian/adrian_veil_reform.png", 32)]
stack([labelled(v, 3, f, title="adrian Blood Veil") for f in TILES] +
      [labelled(v, 3, "warehouse planks", True, title="adrian Blood Veil")]).save(OUT + "m14_blood_veil_3x.png")
fx = [("veil_mist (16x16 x4)", "assets/vfx/veil_mist.png", 16), ("takedown_glint (16x16 x2)", "assets/vfx/takedown_glint.png", 16)]
stack([labelled(fx, 6, f, title="vfx") for f in TILES] + [labelled(fx, 6, "street cobbles", True, title="vfx")]).save(OUT + "m14_vfx_6x.png")
ladders().save(OUT + "m14_enemy_state_ladder.png")
print("previews written")

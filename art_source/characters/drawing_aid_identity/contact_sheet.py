"""Contact sheets of the M14 identity pass for the owner's handoff (reports/m14/identity/, git-ignored).
- identity_before_after.png: per character, M13 (down), pass 1 (down, right), pass 2 (down, right), pass 2 as solid black
  silhouettes (Art Bible §5.1), the gesture's key frame and the startle's first frame; then a lineup of every pass-2
  figure beside Adrian on one baseline (height and build).
- identity_portraits.png: per character, pass 1 above pass 2 (base and every expression).
Before: R:/repos/bas-archive/m14-identity-replaced/ (M13) and R:/repos/bas-archive/m14-identity-pass1/ (pass 1).
Usage: python contact_sheet.py"""
import os
from PIL import Image, ImageDraw

R = "R:/repos/blood-and-sovereignty/"
M13 = "R:/repos/bas-archive/m14-identity-replaced/"
PASS1 = "R:/repos/bas-archive/m14-identity-pass1/"
OUT = R + "reports/m14/identity/"
NAMES = ["factor", "ida", "hanne", "bram", "lamplighter", "fishwife", "shift_dockhand_a", "shift_dockhand_b",
         "captive_seamstress", "captive_dockhand_a", "captive_dockhand_b", "captive_sailor", "captive_older_man"]
PORTRAITS = [("factor", ["calculating", "afraid", "grim", "angry", "startled"]),
             ("ida", ["wary", "determined", "relieved", "sly", "afraid"]),
             ("hanne", ["grim", "warm", "afraid"]),
             ("bram", ["afraid", "warm", "angry", "grim", "startled"])]
MINE = {"factor": {"grim", "angry", "startled"}, "ida": {"sly", "afraid"}, "hanne": {"grim", "warm", "afraid"},
        "bram": {"afraid", "warm", "angry", "grim", "startled"}}
K = 4
BG, CELL, INK = (30, 32, 40), (92, 96, 107), (232, 220, 196)


def cell(sheet, col, row):
    return Image.open(sheet).convert("RGBA").crop((col * 32, row * 32, col * 32 + 32, row * 32 + 32))


def black(im):
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    for y in range(im.height):
        for x in range(im.width):
            if im.getpixel((x, y))[3]:
                out.putpixel((x, y), (11, 14, 26, 255))
    return out


def tile(im, light=False):
    t = Image.new("RGBA", im.size, (200, 200, 200, 255) if light else CELL + (255,))
    t.alpha_composite(im)
    return t.resize((im.width * K, im.height * K), Image.NEAREST)


def characters():
    labels = ["M13", "pass 1", "", "pass 2", "", "silhouette", "", "gesture", "startle"]
    cw, lw = 32 * K + 6, 150
    lineup_h = 32 * K + 40
    sheet = Image.new("RGBA", (max(lw + cw * 9, 12 + 34 * (len(NAMES) + 1) * 4), 24 + len(NAMES) * (32 * K + 6) + lineup_h),
                      BG + (255,))
    d = ImageDraw.Draw(sheet)
    for i, t in enumerate(labels):
        d.text((lw + i * cw + 4, 6), t, fill=INK)
    for r, n in enumerate(NAMES):
        y = 24 + r * (32 * K + 6)
        d.text((6, y + 8), n.replace("_", " "), fill=INK)
        new = R + f"assets/characters/{n}/{n}_idle.png"
        p1 = PASS1 + f"assets/characters/{n}/{n}_idle.png"
        imgs = [tile(cell(M13 + f"assets/characters/{n}/{n}_idle.png", 0, 0)), tile(cell(p1, 0, 0)), tile(cell(p1, 0, 2)),
                tile(cell(new, 0, 0)), tile(cell(new, 0, 2)), tile(black(cell(new, 0, 0)), True),
                tile(black(cell(new, 0, 2)), True),
                tile(cell(R + f"assets/characters/{n}/{n}_gesture.png", 2, 0)),
                tile(cell(R + f"assets/characters/{n}/{n}_startle.png", 0, 0))]
        for i, im in enumerate(imgs):
            sheet.paste(im, (lw + i * cw, y))
    y = 24 + len(NAMES) * (32 * K + 6) + 20
    d.text((6, y - 16), "pass 2 lineup, one baseline (Adrian first, for scale)", fill=INK)
    strip = Image.new("RGBA", (34 * (len(NAMES) + 1), 32), CELL + (255,))
    strip.alpha_composite(cell(R + "assets/characters/adrian/adrian_idle.png", 0, 0), (0, 0))
    for i, n in enumerate(NAMES):
        strip.alpha_composite(cell(R + f"assets/characters/{n}/{n}_idle.png", 0, 0), (34 * (i + 1), 0))
    sheet.paste(strip.resize((strip.width * 4, 32 * 4), Image.NEAREST), (6, y))
    sheet.save(OUT + "identity_before_after.png")


def portraits():
    pk, lw = 3, 150
    cols = 1 + max(len(e) for _, e in PORTRAITS)
    row_h = 64 * pk + 22
    ps = Image.new("RGBA", (lw + cols * (64 * pk + 6), 24 + len(PORTRAITS) * 2 * row_h), BG + (255,))
    d = ImageDraw.Draw(ps)
    for r, (who, exprs) in enumerate(PORTRAITS):
        for half, label in ((0, "pass 1"), (1, "pass 2")):
            y = 24 + (r * 2 + half) * row_h
            d.text((6, y + 8), f"{who} ({label})", fill=INK)
            for i, e in enumerate(["base"] + exprs):
                name = f"portrait_{who}" if e == "base" else f"portrait_{who}_{e}"
                mine = e in MINE[who]
                path = (PASS1 + f"assets/portraits/{name}.png") if (half == 0 and mine) else (R + f"assets/portraits/{name}.png")
                x = lw + i * (64 * pk + 6)
                if not os.path.exists(path):
                    d.text((x + 4, y + 8), "(new in pass 2)", fill=INK)
                    continue
                im = Image.open(path).convert("RGBA")
                t = Image.new("RGBA", im.size, (20, 27, 45, 255))
                t.alpha_composite(im)
                ps.paste(t.resize((64 * pk, 64 * pk), Image.NEAREST), (x, y))
                d.text((x + 2, y + 64 * pk + 4), e + ("" if mine or e == "base" else " (M13)"), fill=INK)
    ps.save(OUT + "identity_portraits.png")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    characters()
    portraits()
    print("wrote", OUT + "identity_before_after.png", "and", OUT + "identity_portraits.png")

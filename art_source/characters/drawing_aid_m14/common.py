"""Claude's M14 drawing aid (not project code; the pixel maps it writes are the source of truth).
Reuses the M13 engine read-only (reports/m13/characters/engine.py)."""
import os, sys
sys.path.insert(0, "R:/repos/blood-and-sovereignty/reports/m13/characters")
from engine import blank, copy, paint, sink, stamp, swing_arm, write_map, image, W, R, HEX  # noqa: F401
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from view import load

ART = R + "art_source/characters/"


def frames_of(name, kind):
    lg, fr, nm = load(ART + f"{name}/{name}_{kind}.txt")
    return lg, {n: [list(r) for r in g] for n, g in zip(nm, fr)}


def put(g, x, y, rows, transparent="."):
    """Stamp `rows` (list of str) with top-left (x, y); `transparent` chars are skipped."""
    for j, s in enumerate(rows):
        for i, ch in enumerate(s):
            if ch != transparent and 0 <= y + j < W and 0 <= x + i < W:
                g[y + j][x + i] = ch
    return g


def erase(g, x0, y0, x1, y1):
    for y in range(max(0, y0), min(W, y1 + 1)):
        for x in range(max(0, x0), min(W, x1 + 1)):
            g[y][x] = "."
    return g


def cut(g, x0, y0, x1, y1):
    """Returns the rect as rows (str) and erases it."""
    rows = ["".join(g[y][x0:x1 + 1]) for y in range(y0, y1 + 1)]
    erase(g, x0, y0, x1, y1)
    return rows


def move(g, x0, y0, x1, y1, dx, dy):
    rows = cut(g, x0, y0, x1, y1)
    return put(g, x0 + dx, y0 + dy, rows)


def mirror_rect(g, x0, y0, x1, y1):
    rows = cut(g, x0, y0, x1, y1)
    return put(g, x0, y0, [r[::-1] for r in rows])


def _rect(rect):
    x0, y0, x1, y1 = rect or (0, 0, W - 1, W - 1)
    return [(x, y) for y in range(max(0, y0), min(W, y1 + 1)) for x in range(max(0, x0), min(W, x1 + 1))]


def fix_outline(g, rect=None):
    """Night 1 outline on every transparent pixel (inside `rect`) next (4-way) to a coloured pixel."""
    add = [(x, y) for x, y in _rect(rect) if g[y][x] == "." and any(
        0 <= y + dy < W and 0 <= x + dx < W and g[y + dy][x + dx] not in (".", "O")
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
    for x, y in add:
        g[y][x] = "O"
    return g


def clean(g, rect=None):
    """Removes outline pixels (inside `rect`) with no coloured 8-neighbour (left behind by a move)."""
    drop = [(x, y) for x, y in _rect(rect) if g[y][x] == "O" and not any(
        0 <= y + dy < W and 0 <= x + dx < W and g[y + dy][x + dx] not in (".", "O")
        for dx in (-1, 0, 1) for dy in (-1, 0, 1))]
    for x, y in drop:
        g[y][x] = "."
    return g


def tidy(g, rect):
    """Outline repair limited to the edited rect: the M13 art keeps deliberate selective-outline gaps
    and outline-only seams elsewhere, which a whole-frame pass would change."""
    return clean(fix_outline(g, rect), rect)


def same(a, b):
    return all("".join(r) == "".join(s) for r, s in zip(a, b))


def bbox(g):
    ys = [y for y in range(W) if any(c != "." for c in g[y])]
    xs = [x for x in range(W) if any(g[y][x] != "." for y in range(W))]
    return min(xs), min(ys), max(xs), max(ys)


def report(name, frames):
    """Prints top row, centre and bottom row per frame (the check_asset frames and baseline rules)."""
    for n, g in frames:
        x0, y0, x1, y1 = bbox(g)
        print(f"  {n:24s} top {y0:2d} centre {(x0 + x1) // 2:2d} bottom {y1:2d}")


if __name__ == "__main__":
    # tidy() must not change any M13 frame: proves it only repairs what a move leaves behind.
    for n in ("sable_quay_guard", "sable_hold_keeper", "adrian"):
        for k in ("idle", "walk"):
            _, fs = frames_of(n, k)
            bad = [f for f, g in fs.items() if not same(tidy(copy(g), (0, 0, 0, 0)), g)]
            print(n, k, "tidy changes:", bad or "none")


def sheet_preview(path, frames, legend, columns, k=6):
    from view import strip
    strip([(["".join(r) for r in g], legend) for _, g in frames], k=k, cols=columns).save(path)


def floor_preview(path, rows_of_frames, legend, k=3, tiles=("street", "warehouse", "interior")):
    """Each sheet row on the real floors (approved street cobbles, interior boards, slice quay planks),
    at k x and 1 x, plus greyscale. rows_of_frames: list of lists of grids."""
    from PIL import Image, ImageOps
    from view import grid_img
    src = {"street": (R + "assets/environment/street_tiles.png", (0, 0)),
           "interior": (R + "assets/environment/interior_tiles.png", (0, 0)),
           "warehouse": (R + "assets/environment/slice_interior_tiles.png", (48, 0)),   # planks_a
           "pier": (R + "assets/environment/slice_docks_tiles.png", (16, 32))}          # pier_deck
    n = max(len(r) for r in rows_of_frames)
    bands = []
    for t in tiles:
        p, (tx, ty) = src[t]
        tile = Image.open(p).convert("RGBA").crop((tx, ty, tx + 16, ty + 16))
        band = Image.new("RGBA", (n * 34, len(rows_of_frames) * 32))
        for y in range(0, band.height, 16):
            for x in range(0, band.width, 16):
                band.paste(tile, (x, y))
        for ri, frames in enumerate(rows_of_frames):
            for fi, g in enumerate(frames):
                band.alpha_composite(grid_img(["".join(r) for r in g], legend), (fi * 34, ri * 32))
        bands.append(band)
    one = Image.new("RGBA", (bands[0].width * len(bands) + 8 * len(bands), bands[0].height), (30, 32, 40, 255))
    for i, b in enumerate(bands):
        one.paste(b, (i * (b.width + 8), 0))
    grey = ImageOps.grayscale(one.convert("RGB")).convert("RGBA")
    big = Image.new("RGBA", (one.width * k, one.height * k * 2 + 8 + one.height * 2 + 8), (30, 32, 40, 255))
    big.paste(one.resize((one.width * k, one.height * k), Image.NEAREST), (0, 0))
    big.paste(grey.resize((one.width * k, one.height * k), Image.NEAREST), (0, one.height * k + 8))
    big.paste(one, (0, one.height * k * 2 + 16))
    big.save(path)

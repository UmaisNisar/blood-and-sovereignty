"""Drawing aid for the roster's two stand-in portraits (M14 §4G, agent F3). Method ai-pixel-map (Art Bible §10, D11):
it writes text pixel maps in palette colour names, which tools/art/render_pixel_map.gd rasterizes. No image is
generated, converted or traced. Status: candidate.

- portrait_unseen_contact: the quay contact is never seen (content/characters/char_slice_contact.tres; the quest note),
  so the dossier shows their letter instead of a face: a folded sheet in an ink hand, signed with a drawn fish.
- portrait_no_likeness: anyone on the roster without a portrait yet: a hooded shape with no face, in the night blues.

Both 64x64 on a transparent ground, framed and lit as the M13 busts (light from the upper left).
Run: py -I art_source/portraits/draw_roster_stand_ins.py   (writes the two .txt files next to this script)
"""
import os

SIZE = 64
HERE = os.path.dirname(os.path.abspath(__file__))


def blank():
    return [["." for _ in range(SIZE)] for _ in range(SIZE)]


def put(grid, x, y, sym):
    if 0 <= x < SIZE and 0 <= y < SIZE:
        grid[y][x] = sym


def rect(grid, x0, y0, x1, y1, sym):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(grid, x, y, sym)


def write(name, legend, grid, comment):
    lines = [f"# {name}: {comment}",
             "# Hand-specified pixel map written by art_source/portraits/draw_roster_stand_ins.py (Claude, an AI tool),",
             "# method ai-pixel-map (Art Bible 10, D11); no generated image was converted. Status: candidate.",
             "frame_size: 64x64", "columns: 1", "legend:"]
    lines += [f"{sym} = {colour}" for sym, colour in legend.items()]
    lines.append("frame: neutral")
    lines += ["".join(row) for row in grid]
    with open(os.path.join(HERE, name + ".txt"), "w", encoding="utf-8", newline="\n") as out:
        out.write("\n".join(lines) + "\n")


def letter():
    """A folded letter, a little tilted by a stepped edge, with ink lines and a drawn fish as the signature."""
    legend = {"A": "Night 1", "B": "Bone 2", "C": "Bone 1", "D": "Wood 1", "E": "Wood 2", "F": "Stone 4",
              "G": "Bone 3", "H": "Candle 3"}
    g = blank()
    # Shadow, then the sheet (Bone 2) with its lit top edge (Bone 3), its shaded right edge (Bone 1) and an ink rim.
    rect(g, 14, 15, 53, 53, "A")
    rect(g, 12, 13, 51, 51, "B")
    for x in range(12, 52):
        put(g, x, 13, "G")
    for y in range(13, 52):
        put(g, 51, y, "C")
    for x in range(11, 53):
        put(g, x, 12, "D")
        put(g, x, 52, "D")
    for y in range(12, 53):
        put(g, 11, y, "D")
        put(g, 52, y, "D")
    # The fold across the middle: a crease (Bone 1) with a lit lip under it.
    for x in range(12, 51):
        put(g, x, 31, "C")
        put(g, x, 32, "G")
    # Dog-eared top right corner, turned down.
    for i in range(7):
        for j in range(7 - i):
            put(g, 51 - j, 13 + i, ".")
        put(g, 51 - (6 - i), 13 + i, "D")
    for i in range(6):
        for j in range(i + 1):
            put(g, 45 + j, 13 + i, "C")
    # The ink hand: broken strokes of uneven length, five lines above the fold, three below.
    rows = [(17, 16, 44), (20, 16, 40), (23, 16, 46), (26, 16, 33), (29, 16, 42), (36, 16, 45), (39, 16, 38),
            (42, 16, 30)]
    for k, (y, x0, x1) in enumerate(rows):
        x = x0
        while x <= x1:
            word = 3 + (x * 7 + k * 5) % 5
            for i in range(word):
                if x + i <= x1:
                    put(g, x + i, y, "E")
                    if (x + i + k) % 4 == 0:
                        put(g, x + i, y - 1, "F")
            x += word + 2
    # The signature: a small fish drawn in ink, facing left, at the foot of the sheet.
    fish = ["....DDDD....",
            "..DDBBBBDD.D",
            ".DBDBBBBBBDD",
            "DBBBBBBBBBD.",
            ".DBBBBBBBBDD",
            "..DDBBBBDD.D",
            "....DDDD...."]
    for y, row in enumerate(fish):
        for x, sym in enumerate(row):
            if sym != ".":
                put(g, 35 + x, 42 + y, sym)
    put(g, 37, 44, "A")  # its eye
    # A candle-warm smudge where a thumb held it.
    for x, y in [(14, 49), (15, 49), (14, 50), (15, 48)]:
        put(g, x, y, "H")
    write("portrait_unseen_contact", legend, g,
          "the quay contact, never seen: their letter, signed with a drawn fish (M14 4G roster, F3)")


def hooded():
    """A hooded shape with no face, lit faintly from the upper left: someone the roster has no likeness of yet."""
    legend = {"A": "Night 1", "B": "Night 2", "C": "Night 3", "D": "Night 4", "E": "Night 5"}
    g = blank()
    cx, cy = 32, 27
    # Shoulders and cloak: a widening trapezoid from the neck to the frame's foot.
    for y in range(41, 64):
        half = 12 + (y - 41) * 9 // 11
        half = min(half, 27)
        for x in range(cx - half, cx + half + 1):
            put(g, x, y, "C")
    # The hood: a rounded dome over the head, coming to a soft point at the top.
    for y in range(8, 46):
        for x in range(SIZE):
            dx, dy = (x - cx) / 15.0, (y - cy) / 18.0
            if dx * dx + dy * dy <= 1.0 and not (y < 12 and abs(x - cx) > 4 + (y - 8) * 2):
                put(g, x, y, "C")
    # The opening: a deep shadow where the face would be, no features.
    for y in range(18, 42):
        for x in range(SIZE):
            dx, dy = (x - (cx + 1)) / 8.5, (y - 30) / 11.0
            if dx * dx + dy * dy <= 1.0:
                put(g, x, y, "A")
    for y in range(20, 40):  # the inner rim of the hood, a step lighter than the shadow
        for x in range(SIZE):
            dx, dy = (x - (cx + 1)) / 9.5, (y - 30) / 12.0
            d = dx * dx + dy * dy
            if 1.0 < d <= 1.25 and g[y][x] == "C":
                put(g, x, y, "B")
    # Light from the upper left: a rim on the hood's left and the shoulder.
    for y in range(SIZE):
        for x in range(SIZE):
            if g[y][x] == "C" and (x == 0 or g[y][x - 1] == ".") and y < 60:
                put(g, x + 1, y, "D")
                put(g, x, y, "E" if y < 34 else "D")
    for y in range(SIZE):
        for x in range(SIZE):
            if g[y][x] == "C" and (y == 0 or g[y - 1][x] == ".") and x < cx + 4:
                put(g, x, y, "E")
    # A clasp at the throat and the cloak's fold lines.
    for x, y in [(31, 46), (32, 46), (31, 47), (32, 47)]:
        put(g, x, y, "D")
    for y in range(49, 64):
        put(g, cx - 9 + (y - 49) // 4, y, "B")
        put(g, cx + 10 - (y - 49) // 5, y, "B")
    # A 1 px Night 1 outline round the whole shape.
    shape = {(x, y) for y in range(SIZE) for x in range(SIZE) if g[y][x] != "."}
    for x, y in list(shape):
        for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + ox, y + oy) not in shape and 0 <= x + ox < SIZE and 0 <= y + oy < SIZE:
                put(g, x + ox, y + oy, "A")
    write("portrait_no_likeness", legend, g,
          "a hooded shape with no face, for anyone on the roster without a portrait yet (M14 4G roster, F3)")


if __name__ == "__main__":
    letter()
    hooded()
    print("wrote portrait_unseen_contact.txt and portrait_no_likeness.txt")

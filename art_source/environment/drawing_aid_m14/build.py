"""Writes the M14 environment pixel maps and quick previews (reports/m14_env/iter/). Claude's drawing aid."""
import os
import sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, "R:/repos/blood-and-sovereignty/reports/m13_env")
from pixlib import ROOT, HEX, SYMBOLS  # noqa: E402

ITER = ROOT + "reports/m14_env/iter/"
os.makedirs(ITER, exist_ok=True)


def write(path, name, frames, size, columns, note):
    used = []
    for fname, g in frames:
        assert len(g) == size[1] and all(len(r) == size[0] for r in g), f"{name}/{fname} is not {size}"
        for row in g:
            for c in row:
                if c is not None and c not in used:
                    assert c in HEX, f"{name}/{fname}: '{c}' is not a palette colour"
                    used.append(c)
    sym = {c: SYMBOLS[i] for i, c in enumerate(used)}
    lines = [f"# {name}: {note}",
             "# AI-authored pixel map (method ai-pixel-map, Art Bible 10): written by Claude (an AI tool) with",
             "# master-palette colour names, no generative image input; M14 candidate, not approved.",
             "# Atlas coordinates: art_source/environment/M14_ATLAS_NOTES.md. Render with",
             "# tools/art/render_pixel_map.gd.",
             f"frame_size: {size[0]}x{size[1]}", f"columns: {columns}", "legend:"]
    lines += [f"{sym[c]} = {c}" for c in used]
    for fname, g in frames:
        lines.append(f"frame: {fname}")
        for row in g:
            lines.append("".join("." if c is None else sym[c] for c in row))
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print(f"{name}: {len(frames)} frames, {len(used)} colours -> {path}")


def sheet(frames, size, columns):
    rows = (len(frames) + columns - 1) // columns
    im = Image.new("RGBA", (size[0] * columns, size[1] * rows), (0, 0, 0, 0))
    for i, (_, g) in enumerate(frames):
        for y, row in enumerate(g):
            for x, c in enumerate(row):
                if c is not None:
                    h = HEX[c]
                    im.putpixel(((i % columns) * size[0] + x, (i // columns) * size[1] + y),
                                (int(h[:2], 16), int(h[2:4], 16), int(h[4:], 16), 255))
    return im


def preview(name, frames, size, columns, scale=4):
    im = sheet(frames, size, columns)
    big = im.resize((im.width * scale, im.height * scale), Image.NEAREST)
    bg = Image.new("RGBA", big.size, (70, 74, 86, 255))
    bg.alpha_composite(big)
    bg.save(ITER + name + ".png")


def atlases():
    import facade
    out = [("slice_facade_tiles", facade.TILES, (16, 16), 8, "M14 Lowtown facade kit, 16x16 tiles",
            "art_source/environment/")]
    try:
        import pieces
        out += pieces.ATLASES
    except ImportError:
        pass
    return out


def main(which):
    for name, frames, size, cols, note, folder in atlases():
        if which and name not in which:
            continue
        write(ROOT + folder + name + ".txt", name, frames, size, cols, note)
        preview(name, frames, size, cols, 6 if size[0] == 16 else 4)


if __name__ == "__main__":
    main(sys.argv[1:])

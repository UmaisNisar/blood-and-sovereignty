"""Quick look at one character's sheets (scratch preview; not project output).
Usage: python preview.py <module> <out.png> [k]"""
import importlib
from types import SimpleNamespace


def load_mod(spec):
    if ":" in spec:
        m, n = spec.split(":")
        lg, _, sh = importlib.import_module(m).sheets_of(n)
        return SimpleNamespace(LEGEND=lg, sheets=lambda: sh)
    return importlib.import_module(spec)

import sys
from PIL import Image
from idkit import *


def grid_img(g, legend):
    im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    for y, r in enumerate(g):
        for x, ch in enumerate(r):
            if ch != ".":
                h = HEX[legend[ch]]
                im.putpixel((x, y), (int(h[:2], 16), int(h[2:4], 16), int(h[4:], 16), 255))
    return im


def sheet_img(frames, legend, columns, k, bg=(92, 96, 107, 255)):
    rows = (len(frames) + columns - 1) // columns
    out = Image.new("RGBA", (columns * 34, rows * 34), (30, 32, 40, 255))
    for i, (_, g) in enumerate(frames):
        cell = Image.new("RGBA", (W, W), bg)
        cell.alpha_composite(grid_img(g, legend))
        out.paste(cell, ((i % columns) * 34, (i // columns) * 34))
    return out.resize((out.width * k, out.height * k), Image.NEAREST)


if __name__ == "__main__":
    mod = load_mod(sys.argv[1])
    k = int(sys.argv[3]) if len(sys.argv) > 3 else 5
    sh = mod.sheets()
    imgs = [sheet_img(fr, mod.LEGEND, cols, k) for fr, cols in sh.values()]
    out = Image.new("RGBA", (sum(i.width for i in imgs) + 10 * k * len(imgs), max(i.height for i in imgs)), (20, 20, 26, 255))
    x = 0
    for i in imgs:
        out.paste(i, (x, 0))
        x += i.width + 10 * k
    out.save(sys.argv[2])
    for kind, (fr, cols) in sh.items():
        for p in check_rows(kind, fr, cols):
            print("CHECK", p)

"""Claude's viewer for text pixel maps (M14 drawing aid; not project code)."""
import sys
from PIL import Image, ImageDraw
R = "R:/repos/blood-and-sovereignty/"
HEX = {}
for line in open(R + "art_source/palette/gravenholm.gpl", encoding="utf-8"):
    p = line.split("\t")
    if len(p) == 2 and p[0].strip()[:1].isdigit():
        n, h = p[1].strip().rsplit(" #", 1); HEX[n] = h

def load(path):
    legend, frames, cur, names = {}, [], None, []
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if line.startswith("#") or not line.strip(): continue
        if " = " in line and cur is None: k, v = line.split(" = "); legend[k.strip()] = v.strip()
        elif line.startswith("frame:"): cur = []; frames.append(cur); names.append(line[6:].strip())
        elif cur is not None: cur.append(line.strip())
    return legend, frames, names

def rgb(name):
    h = HEX[name]; return (int(h[:2], 16), int(h[2:4], 16), int(h[4:], 16), 255)

def grid_img(g, legend):
    im = Image.new("RGBA", (len(g[0]), len(g)), (0, 0, 0, 0))
    for y, r in enumerate(g):
        for x, ch in enumerate(r):
            if ch != ".": im.putpixel((x, y), rgb(legend[ch]))
    return im

def strip(items, k=8, bg=(92, 96, 107, 255), cols=None, gap=2):
    """items: list of (grid, legend). Returns a k-times nearest image with a 1-frame gap."""
    cols = cols or len(items)
    w, h = len(items[0][0][0]), len(items[0][0])
    rows = (len(items) + cols - 1) // cols
    out = Image.new("RGBA", (cols * (w + gap), rows * (h + gap)), (30, 32, 40, 255))
    for i, (g, lg) in enumerate(items):
        cell = Image.new("RGBA", (w, h), bg); cell.alpha_composite(grid_img(g, lg))
        out.paste(cell, ((i % cols) * (w + gap), (i // cols) * (h + gap)))
    return out.resize((out.width * k, out.height * k), Image.NEAREST)

if __name__ == "__main__":
    path, sel, out = sys.argv[1], sys.argv[2], sys.argv[3]
    lg, fr, nm = load(path)
    idx = [i for i, n in enumerate(nm) if any(n.startswith(s) for s in sel.split(","))]
    strip([(fr[i], lg) for i in idx], k=int(sys.argv[4]) if len(sys.argv) > 4 else 8).save(out)
    print([nm[i] for i in idx])

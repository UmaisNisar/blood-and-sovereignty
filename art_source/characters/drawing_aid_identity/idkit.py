"""Claude's M14 identity drawing aid (plan 4D, H2). Not project code: the text pixel maps it writes are the source
of truth, rendered by tools/art/render_pixel_map.gd. Reuses the M13 engine read-only (reports/m13/characters/engine.py,
as drawing_aid_m14 does). Method ai-pixel-map (Art Bible 10, D11). Status of every output: candidate."""
import os
import sys

R = "R:/repos/blood-and-sovereignty/"
sys.path.insert(0, R + "reports/m13/characters")
from engine import build, blank, copy, paint, sink, swing_arm, stamp, make_sheets, write_map, image, W, HEX  # noqa
from chars import front_legs_fn, side_legs_fn, recolour  # noqa

ART = R + "art_source/characters/"
ROWS = ("down", "up", "right")
SWING = [0, -1, -1, 0, 1, 1]


def load(path):
    legend, frames, cur, names = {}, [], None, []
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if line.startswith("#") or not line.strip():
            continue
        if " = " in line and cur is None:
            k, v = line.split(" = ")
            legend[k.strip()] = v.strip()
        elif line.startswith("frame:"):
            cur = []
            frames.append(cur)
            names.append(line[6:].strip())
        elif cur is not None:
            cur.append(list(line.strip()))
    return legend, list(zip(names, frames))


def sheet_of(name, kind):
    return load(ART + f"{name}/{name}_{kind}.txt")


def put(g, x, y, rows, transparent="."):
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


def shift(g, x0, y0, x1, y1, dx, dy):
    """Moves the opaque pixels of a rect by (dx, dy); what they leave is cleared, what they land on is covered."""
    px = [(x, y, g[y][x]) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1) if g[y][x] != "."]
    for x, y, _ in px:
        g[y][x] = "."
    for x, y, c in px:
        if 0 <= x + dx < W and 0 <= y + dy < W:
            g[y + dy][x + dx] = c
    return g


def swap(g, mapping, rect=None):
    x0, y0, x1, y1 = rect or (0, 0, W - 1, W - 1)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g[y][x] = mapping.get(g[y][x], g[y][x])
    return g


def outline(g, rect=None, ink="O"):
    """Night 1 on every transparent pixel next (4-way) to a coloured one, inside rect; then drops stray outline
    pixels with no coloured 8-neighbour."""
    x0, y0, x1, y1 = rect or (0, 0, W - 1, W - 1)
    pts = [(x, y) for y in range(max(0, y0), min(W, y1 + 1)) for x in range(max(0, x0), min(W, x1 + 1))]
    add = [(x, y) for x, y in pts if g[y][x] == "." and any(
        0 <= y + dy < W and 0 <= x + dx < W and g[y + dy][x + dx] not in (".", ink)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
    for x, y in add:
        g[y][x] = ink
    drop = [(x, y) for x, y in pts if g[y][x] == ink and not any(
        0 <= y + dy < W and 0 <= x + dx < W and g[y + dy][x + dx] not in (".", ink)
        for dx in (-1, 0, 1) for dy in (-1, 0, 1))]
    for x, y in drop:
        g[y][x] = "."
    return g


def bbox(g):
    ys = [y for y in range(W) if any(c != "." for c in g[y])]
    xs = [x for x in range(W) if any(g[y][x] != "." for y in range(W))]
    return min(xs), min(ys), max(xs), max(ys)


def check_rows(name, frames, columns, max_bob=2, max_shift=3):
    """Python twin of check_asset's frames and baseline rules, for quick iteration (check_asset is the gate)."""
    bad = []
    for r in range(0, len(frames), columns):
        row = frames[r:r + columns]
        info = []
        for n, g in row:
            x0, y0, x1, y1 = bbox(g)
            cols = {c for line in g for c in line if c != "."}
            info.append((n, y0, (x0 + x1) // 2, y1, cols))
        tops = [i[1] for i in info]
        cents = [i[2] for i in info]
        if max(tops) - min(tops) > max_bob:
            bad.append(f"{name} row {r // columns}: bob {tops}")
        if max(cents) - min(cents) > max_shift:
            bad.append(f"{name} row {r // columns}: shift {cents}")
        for n, _, _, y1, cols in info:
            if y1 != 31:
                bad.append(f"{name} {n}: bottom {y1}")
            extra = cols - info[0][4]
            if extra:
                bad.append(f"{name} {n}: colours not in frame 0: {extra}")
    return bad


HEADER_TAIL = ["Hand-specified pixel map by Claude (an AI tool), method ai-pixel-map (Art Bible 10, D11), written with",
               "art_source/characters/drawing_aid_identity/ (M14 plan 4D, H2). Feet on row 31. Render with",
               "tools/art/render_pixel_map.gd. Status: candidate."]
SHEETS = {"idle": (4, 6.0, True), "walk": (6, 10.0, True)}


def write_character(name, about, legend, sheets):
    """sheets: {kind: (frames, columns)}. Writes art_source/characters/<name>/<name>_<kind>.txt."""
    problems = []
    for kind, (frames, columns) in sheets.items():
        head = [f"{name}_{kind}: {about}. 32x32. Rows: down, up, right (left = right flipped at runtime)."] + HEADER_TAIL
        write_map(ART + f"{name}/{name}_{kind}.txt", head, legend, frames, columns)
        problems += check_rows(f"{name}_{kind}", frames, columns)
    return problems


def frames_tres(name, kinds):
    """kinds: list of (kind, columns, fps, loop). The SpriteFrames as the M13 files: one AtlasTexture per frame,
    animations `<kind>_<row>`."""
    ext, subs, anims = [], [], []
    for i, (kind, cols, fps, loop) in enumerate(kinds):
        ext.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{name}/{name}_{kind}.png" '
                   f'id="{i + 1}_{kind}"]')
        for r, row in enumerate(ROWS):
            items = []
            for f in range(cols):
                sid = f"AtlasTexture_{kind}_{row}_{f}"
                subs.append(f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("{i + 1}_{kind}")\n'
                            f'region = Rect2({f * 32}, {r * 32}, 32, 32)\n')
                items.append('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % sid)
            anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s_%s",\n"speed": %s\n}' % (
                ", ".join(items), "true" if loop else "false", kind, row, fps))
    text = '[gd_resource type="SpriteFrames" format=3]\n\n' + "\n".join(ext) + "\n\n" + "\n".join(subs) + \
           "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n"
    return text


def reshape(sheets, drop=(), widen=None, narrow=None):
    """Pass 2 (proportions): the same transform on every frame of every sheet, so animations stay coherent.
    `drop`: rows removed (everything above moves down 1 per row: shorter); `widen`: (left_col, right_col, y0, y1),
    pixels left of left_col move 1 px left and right of right_col 1 px right on rows y0-y1 (broader)."""
    out = {}
    for kind, (frames, cols) in sheets.items():
        done = []
        for n, g in frames:
            g = copy(g)
            if drop:                                     # rows by their original numbers
                kept = [row for y, row in enumerate(g) if y not in drop]
                g = [["."] * W for _ in range(W - len(kept))] + kept
            for lc, rc, y0, y1 in ([widen] if isinstance(widen, tuple) else (widen or [])):
                for y in range(y0, y1 + 1):
                    row = g[y]
                    g[y] = row[1:lc + 1] + [row[lc]] + row[lc + 1:rc] + [row[rc]] + row[rc:W - 1]
            if narrow and ("_right_" not in n):          # front and back only: columns lc and rc removed
                lc, rc, y0, y1 = narrow
                for y in range(y0, y1 + 1):
                    row = g[y]
                    g[y] = ["."] + row[:lc] + row[lc + 1:rc] + row[rc + 1:] + ["."]
            done.append((n, g))
        out[kind] = (done, cols)
    return out

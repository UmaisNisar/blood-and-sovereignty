"""M14 identity pass (plan 4D), pass 2: thirteen exaggerated, intentional expression portraits on the M13 busts (same
base bust, framing and light; only brows, eyes and mouth change, in bold shapes with no stray pixels). Reuses the M13
portrait aid read-only (reports/m13/characters/portraits2.py, its own save loop not run) and replaces its face drawing
for these expressions:

- brows: 2 px thick, at strong angles (angry: a steep V; worried: the inner ends pulled up; high: flown up; low:
  heavy and level; sly: one level, one cocked);
- eyes: wide whites with the iris high (fear), wide whites with a pinprick pupil (shock), a narrow slit, a glare (the
  slit cut down at the inner corner), crinkled shut (a laugh), soft, or a heavy-lidded sideways look (sly);
- mouths: an open O, a small o, a hard line, a frown, a broad grin, clenched teeth, a smirk, a shy half-smile.

The Factor: angry, startled (the spectacles knocked askew), grim. Hanne: grim, warm (the laugh), afraid. Bram: afraid,
warm, angry, grim, startled. Ida: sly, afraid. Writes art_source/portraits/portrait_<name>_<expression>.txt.
Usage: python portraits_identity.py"""
import sys
import types

R = "R:/repos/blood-and-sovereignty/"
M13 = R + "reports/m13/characters/"
sys.path.insert(0, M13)
# portraits.py draws (and saves) two superseded busts when imported: load it without those trailing calls.
_base = open(M13 + "portraits.py", encoding="utf-8").read()
_base = _base[:_base.rindex("\nrecruit()")]
_mod = types.ModuleType("portraits")
exec(compile(_base, M13 + "portraits.py", "exec"), _mod.__dict__)
sys.modules["portraits"] = _mod
src = open(M13 + "portraits2.py", encoding="utf-8").read()
src = src[:src.index('\nfor e in ("courteous"')]
src = src.replace('"afraid": ("worried", "wide", "open")}[expr]', '"afraid": ("worried", "wide", "open"), **NEW["factor"]}[expr]')
src = src.replace('"relieved": ("gentle", "soft", "smile")}[expr]', '"relieved": ("gentle", "soft", "smile"), **NEW["ida"]}[expr]')
src = src.replace('def hanne():', 'def hanne(expr="warm"):')
src = src.replace('    eyes(c, skin, "gentle", "soft", cy=26)\n    mouth(c, skin, "smile", cy=26)\n',
                  '    brow, eye, mth = NEW["hanne"][expr]\n    eyes(c, skin, brow, eye, cy=26)\n    mouth(c, skin, mth, cy=26)\n')
src = src.replace('def bram():', 'def bram(expr="neutral"):')
src = src.replace('    eyes(c, skin, "gentle", "open", cy=25)\n    mouth(c, skin, "plain", cy=25)\n',
                  '    brow, eye, mth = NEW["bram"][expr]\n    eyes(c, skin, brow, eye, cy=25)\n    mouth(c, skin, mth, cy=25)\n')
src = src.replace('    mouth(c, skin, mth, cy=25)\n    finish(c, "Wood 1")\n    name = "factor"',
                  '    mouth(c, skin, mth, cy=25)\n    if expr == "startled":\n        askew(c)\n    finish(c, "Wood 1")\n'
                  '    name = "factor"')
assert src.count('NEW[') == 4 and "askew(c)" in src, "the M13 portrait aid changed; re-check the patch points"

NEW = {
    "factor": {"angry": ("angry", "glare", "snarl"), "startled": ("high", "pin", "O"), "grim": ("low", "narrow", "frown")},
    "hanne": {"grim": ("low", "glare", "frown"), "warm": ("gentle", "crinkle", "grin"), "afraid": ("worried", "wide", "O")},
    "bram": {"afraid": ("worried", "wide", "o"), "warm": ("gentle", "soft", "shy"), "angry": ("angry", "glare", "snarl"),
             "grim": ("low", "narrow", "line"), "startled": ("high", "pin", "O")},
    "ida": {"sly": ("sly", "side", "smirk"), "afraid": ("worried", "wide", "o")},
}
BROWS = {  # (left outer, left inner, right inner, right outer) dy from cy - 3
    "angry": (-2, 2, 2, -2), "high": (-2, -3, -3, -2), "worried": (0, -3, -3, 0), "low": (1, 1, 1, 1),
    "gentle": (0, -1, -1, 0), "sly": (1, 1, -1, -3),
}
MOUTHS = {  # dy from cy + 11: (x0, pixels); X line, D shadow, N Night 2, W Bone 1
    "O": {-1: (31, "XXX"), 0: (30, "XNNNX"), 1: (30, "XNNNX"), 2: (30, "XNNNX"), 3: (31, "XXX")},
    "o": {0: (31, "XXX"), 1: (30, "XNNNX"), 2: (31, "XXX")},
    "line": {0: (28, "XXXXXXXXX"), 1: (31, "DDD")},
    "frown": {0: (29, "XXXXXXX"), 1: (28, "X.......X"), 2: (27, "D.........D")},
    "grin": {-2: (26, "X...........X"), -1: (27, "XXXXXXXXXXX"), 0: (28, "WWWWWWWWW"), 1: (29, "NNNNNNN"),
             2: (30, "XXXXX")},
    "snarl": {-1: (28, "XXXXXXXXX"), 0: (27, "XWWWWWWWWWX"), 1: (28, "XXXXXXXXX")},
    "smirk": {-2: (36, "X"), -1: (35, "X"), 0: (29, "XXXXXX")},
    "shy": {-1: (34, "XX"), 0: (30, "XXXX")},
}


def _skin_at(skin, x, yy, cy):
    """The bust's own lighting (portraits2.head): lit left cheek, shadowed right side and jaw."""
    L, B, D, X = skin
    if x >= 37 or (yy >= cy + 10 and x >= 34):
        return D
    return L if x <= 26 and cy - 6 <= yy <= cy + 5 else B


def eyes(c, skin, brow, expr, cy=25, white="Bone 1", iris="Night 2"):
    L, B, D, X = skin
    y = cy + 1
    for x in range(22, 43):                                         # a clean face: brows, eyes and cheeks
        for yy in range(cy - 7, y + 6):
            if c.g[yy][x] in (L, B, D, X, "BROW", white, iris) and not 31 <= x <= 33:
                c.put(x, yy, _skin_at(skin, x, yy, cy))
    if L.startswith("Vampire"):                                     # Art Bible 3.2: darker sockets
        for x in list(range(23, 30)) + list(range(35, 42)):
            c.put(x, cy, X)
    lo, li, ri, ro = BROWS[brow]
    for i in range(7):
        t = i / 6
        for x, a, b in ((23 + i, lo, li), (41 - i, ro, ri)):
            dy = round(a + (b - a) * t)
            c.put(x, cy - 3 + dy, "BROW")
            c.put(x, cy - 2 + dy, "BROW")
    for x0, inner in ((25, 28), (36, 36)):
        if expr in ("wide", "pin"):
            for x in range(x0, x0 + 4):
                for yy in (y - 1, y, y + 1):
                    c.put(x, yy, white)
                c.put(x, y - 2, X)
            if expr == "wide":
                for x in (x0 + 1, x0 + 2):
                    c.put(x, y - 1, iris)
                    c.put(x, y, iris)
            else:
                c.put(x0 + 2 if x0 < 30 else x0 + 1, y, iris)
        elif expr in ("narrow", "glare"):
            for x in range(x0 - 1, x0 + 5):
                c.put(x, y - 1, X)
            for i, col in enumerate((D, iris, iris, D)):
                c.put(x0 + i, y, col)
            if expr == "glare":
                c.put(inner, y, X)
        elif expr == "crinkle":
            for (dx, dy) in ((0, 0), (1, -1), (2, -1), (3, 0)):
                c.put(x0 + dx, y + dy, X)
            c.put(x0 + 1, y + 1, L)
            c.put(x0 + 2, y + 1, L)
        elif expr == "side":
            for x in range(x0 - 1, x0 + 5):
                c.put(x, y - 1, X)
            for i, col in enumerate((white, white, iris, iris)):
                c.put(x0 + i, y, col)
        else:                                                       # soft
            for x in range(x0, x0 + 4):
                c.put(x, y - 1, X)
            for i, col in enumerate((white, iris, iris, white)):
                c.put(x0 + i, y, col)
            c.put(x0 + 1, y + 2, L)
            c.put(x0 + 2, y + 2, L)


def mouth(c, skin, expr, cy=25):
    L, B, D, X = skin
    y = cy + 11
    for x in range(26, 39):                                         # a clean mouth area
        for yy in range(y - 2, y + 4):
            if c.g[yy][x] in (L, B, D, X, "Night 2", "Bone 1"):
                c.put(x, yy, _skin_at(skin, x, yy, cy))
    colours = {"X": X, "D": D, "N": "Night 2", "W": "Bone 1"}
    for dy, (x0, s) in MOUTHS[expr].items():
        for i, ch in enumerate(s):
            if ch != ".":
                c.put(x0 + i, y + dy, colours[ch])


def askew(c):
    """The Factor's spectacles knocked crooked: the right half-moon drops 1 px."""
    for x in range(35, 41):
        if c.g[29][x] == "Sable pewter":
            c.g[30][x] = "Sable pewter"
            c.g[29][x] = None


ns = {"__name__": "portraits2_m13", "NEW": NEW, "askew": askew}
exec(compile(src, M13 + "portraits2.py", "exec"), ns)
ns["eyes"], ns["mouth"] = eyes, mouth

if __name__ == "__main__":
    real_save = ns["Canvas"].save

    def saver(label=None):
        def save(self, name, comment):
            if name in ("factor", "hanne", "bram", "ida"):
                if label is None:
                    raise SystemExit("refusing to overwrite a base portrait")
                name = f"{name}_{label}"
            comment = comment.replace("(M13;", "(M14 identity pass 2;").replace(", warm (", f", {label} (")
            return real_save(self, name, comment.replace(", neutral (", f", {label} ("))
        return save
    for who in ("factor", "ida"):
        for e in NEW[who]:
            ns["Canvas"].save = saver()
            ns[who](e)
    for who in ("hanne", "bram"):
        for e in NEW[who]:
            ns["Canvas"].save = saver(e)
            ns[who](e)
    ns["Canvas"].save = real_save

"""A 5-row capital pixel font (mostly 3 wide; M, N and I sized to stay distinct) for in-world signs (only the letters the quay's signs need)."""
GLYPHS = {
    "A": ["010", "101", "111", "101", "101"], "C": ["011", "100", "100", "100", "011"],
    "D": ["110", "101", "101", "101", "110"], "E": ["111", "100", "110", "100", "111"],
    "H": ["101", "101", "111", "101", "101"], "I": ["1", "1", "1", "1", "1"],
    "L": ["100", "100", "100", "100", "111"], "M": ["10001", "11011", "10101", "10001", "10001"],
    "N": ["1001", "1101", "1011", "1001", "1001"], "O": ["010", "101", "101", "101", "010"],
    "R": ["110", "101", "110", "110", "101"], "S": ["011", "100", "010", "001", "110"],
    "T": ["111", "010", "010", "010", "010"], "P": ["110", "101", "110", "100", "100"], " ": ["000", "000", "000", "000", "000"],
}


def width(text):
    return sum(len(GLYPHS[c][0]) + 1 for c in text) - 1


def draw(g, x, y, text, colour, shadow=None):
    for ch in text:
        for j, row in enumerate(GLYPHS[ch]):
            for i, b in enumerate(row):
                if b == "1":
                    if shadow is not None and 0 <= y + j + 1 < len(g) and 0 <= x + i + 1 < len(g[0]) \
                            and g[y + j + 1][x + i + 1] != colour:
                        g[y + j + 1][x + i + 1] = shadow
                    g[y + j][x + i] = colour
        x += len(GLYPHS[ch][0]) + 1

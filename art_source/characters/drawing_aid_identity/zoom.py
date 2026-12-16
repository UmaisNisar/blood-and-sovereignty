"""Scratch zoom: python zoom.py <module[:name]> <out.png> <kind:frame,frame...>... (k=9)"""
import sys
from preview import sheet_img, load_mod
mod = load_mod(sys.argv[1])
sh = mod.sheets()
sel = []
for spec in sys.argv[3:]:
    kind, idx = spec.split(":")
    sel += [sh[kind][0][int(i)] for i in idx.split(",")]
sheet_img(sel, mod.LEGEND, min(len(sel), 10), 8).save(sys.argv[2])

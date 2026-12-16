"""Writes every M14 identity sheet (idle, walk, gesture, startle) as text pixel maps under art_source/characters/<name>/,
and the SpriteFrames actors/npcs/<name>_frames.tres. Then render each map with tools/art/render_pixel_map.gd and check
it with tools/art/check_asset.gd (render_all.ps1 beside this file).

    python write_all.py            # writes; prints any frames-rule problem (check_asset is the gate)
"""
import importlib
from idkit import *
import townsfolk

ABOUT = {
    "factor": "The Factor, Anselm Wyck (House Sable key figure): narrow, bell-skirted frock coat, hands behind his back",
    "ida": "Ida Kessel (the recruit candidate): arms folded, a pencil through her bun, a loose lock",
    "hanne": "Hanne Toller: a mended net over her left shoulder, the net needle working",
    "bram": "Bram Toller: top-heavy lighterman, head sunk between broad shoulders, his cap wrung in his hands",
    "lamplighter": "The quay lamplighter (townsperson): his lighting pole, taller than he is",
    "fishwife": "A fishwife (townsperson): a wicker creel on her back",
    "shift_dockhand_a": "A dockhand off shift (townsperson): a sack on his shoulder",
    "shift_dockhand_b": "A second dockhand off shift (townsperson): a stocking cap and a pipe",
    "captive_seamstress": "Captive: a seamstress (non-talking NPC): the hooded shawl",
    "captive_dockhand_a": "Captive: a dockhand (non-talking NPC): a grey blanket round his shoulders",
    "captive_dockhand_b": "Captive: a second dockhand (non-talking NPC): bare-headed, grey-bearded",
    "captive_sailor": "Captive: a sailor (non-talking NPC): a flat round sailor's cap with ribbons",
    "captive_older_man": "Captive: an older man (non-talking NPC): a stoop and a walking stick",
}
FPS = {"idle": (6.0, True), "walk": (10.0, True), "gesture": (8.0, False), "startle": (10.0, False)}


def sheets_for(name):
    if name in ("factor", "ida", "hanne", "bram"):
        mod = importlib.import_module(name)
        return mod.LEGEND, mod.sheets()
    lg, _, sh = townsfolk.sheets_of(name)
    return lg, sh


def main():
    problems = []
    for name, about in ABOUT.items():
        legend, sh = sheets_for(name)
        problems += write_character(name, f"{about}, M14 identity pass (plan 4D)", legend, sh)
        kinds = [(k, cols, *FPS[k]) for k, (_, cols) in sh.items()]
        with open(R + f"actors/npcs/{name}_frames.tres", "w", encoding="utf-8", newline="\n") as f:
            f.write(frames_tres(name, kinds))
        print("wrote", name, {k: len(fr) for k, (fr, _) in sh.items()})
    for p in problems:
        print("PROBLEM", p)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())

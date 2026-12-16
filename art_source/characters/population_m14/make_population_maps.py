"""M14 (plan F5): the slice's new population, as recolours of existing M13/M14 pixel maps (the M3 method).

Each new character copies every sheet of a source character's text pixel maps, keeps every pixel, and changes only
legend entries (palette colour names, so the result stays in the palette). Then render each map with
tools/art/render_pixel_map.gd and write the SpriteFrames by copying the source's, with its paths swapped.

    python art_source/characters/population_m14/make_population_maps.py            # writes the maps and frames
    (then, per map) godot --headless --path . -s res://tools/art/render_pixel_map.gd -- --in=<txt> --out=<png>

Drawing aid by Claude (an AI tool), 2026-11-08. Status of every output: candidate.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[3]
CHARS = ROOT / "art_source" / "characters"
GUARD_SHEETS = ["idle", "walk", "react", "look", "patrol", "suspicious", "alert", "run", "wind_up", "interrupted"]
NPC_SHEETS = ["idle", "walk"]

# new id: (source id, sheets, frames dir (res://), source frames, description, {symbol: palette colour name})
RECOLOURS = {
    "sable_lookout": ("sable_quay_guard", GUARD_SHEETS, "actors/enemies", "sable_quay_guard_frames.tres",
        "Sable warehouse loader, first drawn as a quay lookout (guard enemy; recolour of the Sable quay guard): brown reefer jacket, dark knit cap",
        {"U": "Wood 4", "V": "Wood 3", "v": "Wood 2", "H": "Wood 1", "g": "Night 4", "h": "Night 3",
         "S": "Skin start 3", "s": "Skin start 4", "w": "Night 2"}),
    "sable_crew": ("sable_quay_guard", GUARD_SHEETS, "actors/enemies", "sable_quay_guard_frames.tres",
        "Sable warehouse tallyman (guard enemy; recolour of the Sable quay guard): grey work smock, "
        "brown cap and trousers",
        {"U": "Stone 4", "V": "Stone 3", "v": "Stone 2", "H": "Stone 1", "g": "Wood 3", "h": "Wood 2",
         "S": "Skin start 1", "s": "Skin start 2", "w": "Candle 2", "T": "Wood 3", "t": "Wood 2"}),
    "lamplighter": ("captive_older_man", NPC_SHEETS, "actors/npcs", "captive_older_man_frames.tres",
        "The quay lamplighter (townsperson NPC; recolour of the captive older man): blue round coat, brass badge",
        {"J": "Night 5", "j": "Night 4", "n": "Candle 3", "T": "Night 3", "t": "Night 2"}),
    "fishwife": ("captive_seamstress", NPC_SHEETS, "actors/npcs", "captive_seamstress_frames.tres",
        "A fishwife packing up her stall (townsperson NPC; recolour of the captive seamstress): red-brown hair, "
        "blue-grey dress, dark skirt",
        {"h": "Candle 2", "m": "Night 6", "n": "Night 5", "T": "Stone 3", "t": "Stone 2", "b": "Night 4",
         "B": "Night 3", "S": "Skin start 2", "s": "Skin start 3"}),
    "shift_dockhand_a": ("captive_dockhand_a", NPC_SHEETS, "actors/npcs", "captive_dockhand_a_frames.tres",
        "A dockhand off shift (townsperson NPC; recolour of the captive dockhand): grey jacket, ochre neckerchief",
        {"c": "Night 4", "C": "Night 3", "J": "Stone 3", "j": "Stone 2", "n": "Candle 3", "T": "Wood 3", "t": "Wood 2",
         "S": "Skin start 2", "s": "Skin start 3", "m": "Skin start 3"}),
    "shift_dockhand_b": ("captive_dockhand_b", NPC_SHEETS, "actors/npcs", "captive_dockhand_b_frames.tres",
        "A second dockhand off shift (townsperson NPC; recolour of the captive second dockhand): blue jersey, brown cap",
        {"c": "Wood 2", "C": "Wood 1", "J": "Night 5", "j": "Night 4", "n": "Bone 1", "T": "Stone 3", "t": "Stone 2"}),
}


def recolour(text: str, mapping: dict, header: str) -> str:
    out = []
    in_legend = False
    done_header = False
    for line in text.split("\n"):
        if line.startswith("#") and not done_header:
            if not out:
                out.append(header)
                out.append("# Recolour by make_population_maps.py (Claude, an AI tool; method ai-pixel-map, Art Bible 10, "
                           "D11): every pixel kept from the source map, only the legend changed. Status: candidate.")
            continue
        done_header = True
        if line.startswith("legend:"):
            in_legend = True
        elif line.startswith("frame:"):
            in_legend = False
        elif in_legend:
            found = re.match(r"^(\S) = (.+)$", line)
            if found and found.group(1) in mapping:
                line = "%s = %s" % (found.group(1), mapping[found.group(1)])
        out.append(line)
    return "\n".join(out)


def main() -> int:
    for new_id, (source, sheets, frames_dir, frames_file, about, mapping) in RECOLOURS.items():
        target = CHARS / new_id
        target.mkdir(exist_ok=True)
        for sheet in sheets:
            src = (CHARS / source / ("%s_%s.txt" % (source, sheet))).read_text(encoding="utf-8")
            header = "# %s_%s: %s, M14 vertical slice. 32x32. Rows: down, up, right (left = right flipped at runtime)." % (
                new_id, sheet, about)
            (target / ("%s_%s.txt" % (new_id, sheet))).write_text(recolour(src, mapping, header), encoding="utf-8",
                                                                 newline="\n")
        frames = (ROOT / frames_dir / frames_file).read_text(encoding="utf-8")
        frames = frames.replace("res://assets/characters/%s/%s_" % (source, source),
                                "res://assets/characters/%s/%s_" % (new_id, new_id))
        if source in frames:
            print("unexpected reference to %s left in %s" % (source, frames_file))
            return 1
        (ROOT / frames_dir / ("%s_frames.tres" % new_id)).write_text(frames, encoding="utf-8", newline="\n")
        print("wrote %s (%d sheets)" % (new_id, len(sheets)))
    return 0


if __name__ == "__main__":
    sys.exit(main())

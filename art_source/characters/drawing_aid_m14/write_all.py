"""Writes every M14 character/VFX pixel map into art_source/ (the source of truth). Rendering and checks are
done by the project's own tools (render_pixel_map.gd, check_asset.gd), run headless."""
import os, json
from common import *
import guard, keeper, veil, vfx

COMMON = ["Hand-specified pixel map by Claude (an AI tool), method ai-pixel-map (Art Bible 10, D11); drawn with a",
          "scratch drawing aid (reports/m14/characters/, ignored) on the M13/M3 frames, which are unchanged.",
          "Render with tools/art/render_pixel_map.gd. Status: candidate (M14; owner review)."]
WHO = {"sable_quay_guard": "Sable quay guard (the guard enemy)", "sable_hold_keeper": "Sable hold keeper (the brawler enemy)"}
WHAT = {
    "look": ("idle look-around: 0 rest, 1 head turned one way, 2 rest (breath, 1 px lower), 3 head turned the other way", 4),
    "patrol": ("relaxed patrol walk: shorter steps; guard: lantern low on a long bail, swaying", 6),
    "suspicious": ("suspicious: leaning in, head toward the noise; guard: lantern raised; keeper: cosh readied. 1: further", 2),
    "alert": ("alert/combat stance: feet wide, weapon raised. 1: sinks 1 px (bounce)", 2),
    "run": ("alert run (chase): leaning in, long strides, weapon up", 6),
    "wind_up": ("wind-up in every row: the weapon laid back over the head, body coiled 1 px. right = react row 2", 1),
}
OUT = []


def emit(path, header, legend, frames, columns, frame_size="32x32"):
    write_map(path, header, legend, frames, columns, frame_size)
    OUT.append(path)


for who, mod in (("sable_quay_guard", guard), ("sable_hold_keeper", keeper)):
    for kind, fn in (("look", mod.look), ("patrol", mod.patrol), ("suspicious", mod.suspicious),
                     ("alert", mod.alert), ("run", mod.run), ("wind_up", mod.wind_up)):
        desc, cols = WHAT[kind]
        hdr = [f"{who}_{kind}: {WHO[who]}, M14 (R19, plan E10). 32x32. Rows: down, up, right (left = right flipped).",
               f"{desc}. Feet on row 31."] + COMMON
        emit(ART + f"{who}/{who}_{kind}.txt", hdr, mod.LG, fn(), cols)

for kind, fn, desc in (("veil_dissolve", veil.dissolve, "Blood Veil dissolve: 0 the change starts (collar flares, motes), 1-3 the figure breaks into crimson-black mist and sinks, 4 the travel cloud"),
                       ("veil_reform", veil.reform, "Blood Veil reform: 0 the travel cloud, 1-3 mist rising into the figure, 4 Adrian whole, two motes settling")):
    hdr = [f"adrian_{kind}: Adrian Vale, M14 (R18, plan E1). 32x32. Rows: down, up, right (left = right flipped).",
           f"{desc}. Lowest pixel on row 31 (the cloud rests there). Drawn on adrian_idle frame 0 per row."] + COMMON
    emit(ART + f"adrian/adrian_{kind}.txt", hdr, veil.LEGEND, fn(), 5)

VFX = R + "art_source/vfx/"
emit(VFX + "veil_mist.txt", ["veil_mist: Blood Veil mist puff (trail), M14 (plan E1). 16x16, 4 frames: dense, opening, tufts, motes.",
                             "Centred (no baseline). No outline (an effect)."] + COMMON,
     vfx.PUFF_LEGEND, [(n, [list(r) for r in g]) for n, g in vfx.PUFF], 4, "16x16")
emit(VFX + "takedown_glint.txt", ["takedown_glint: takedown cue glint, M14 (plan E10). 16x16, 2 frames: small, flared.",
                                  "Centred (no baseline). No outline (an effect)."] + COMMON,
     vfx.GLINT_LEGEND, [(n, [list(r) for r in g]) for n, g in vfx.GLINT], 2, "16x16")
json.dump([p.replace(R, "") for p in OUT], open("written.json", "w"), indent=1)
print("\n".join(p.replace(R, "") for p in OUT))

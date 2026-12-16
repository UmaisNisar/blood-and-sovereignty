"""Writes the M14 addendum pixel maps (plan §4A) into art_source/; same conventions as write_all.py."""
import json
from common import *
import abilities_adrian as A
import abilities_fx as F
import guard, keeper

COMMON = ["Hand-specified pixel map by Claude (an AI tool), method ai-pixel-map (Art Bible 10, D11); drawn with a",
          "scratch drawing aid (reports/m14/characters/, ignored). Existing art it builds on is unchanged.",
          "Render with tools/art/render_pixel_map.gd. Status: candidate (M14 addendum; owner review)."]
OUT = []
FX = R + "art_source/vfx/"


def emit(path, first, legend, frames, columns, size="32x32"):
    write_map(path, [first] + COMMON, legend, frames, columns, size)
    OUT.append(path)


LGA = dict(A.LG_ADRIAN)
emit(ART + "adrian/adrian_feed.txt", "adrian_feed: Adrian's feeding embrace (plan E12, Q-37), 32x32, rows down/up/right, 0 leaning in, 1 the bite.", LGA, A.feed(), 2)
emit(ART + "adrian/adrian_frenzy_idle.txt", "adrian_frenzy_idle: Blood Frenzy rim overlay matching adrian_idle frame for frame; rows down/up/right bright, then dim.", A.RIM_LEGEND, A.frenzy_rim("idle"), 4)
emit(ART + "adrian/adrian_frenzy_walk.txt", "adrian_frenzy_walk: Blood Frenzy rim overlay matching adrian_walk frame for frame; rows down/up/right bright, then dim.", A.RIM_LEGEND, A.frenzy_rim("walk"), 6)
emit(FX + "frenzy_on.txt", "frenzy_on: Blood Frenzy activation burst, 48x32, Adrian's feet at (24, 28); 4 frames.", A.BURST_LEGEND, A.frenzy_on(), 4, "48x32")
emit(FX + "frenzy_off.txt", "frenzy_off: Blood Frenzy expiry, 48x32, Adrian's feet at (24, 28); 4 frames.", A.BURST_LEGEND, A.frenzy_off(), 4, "48x32")
emit(FX + "grasp_tendril.txt", "grasp_tendril: Predatory Grasp tendril segment, 16x16, seamless left to right (band rows 4-12), 3-frame writhe.", F.FX_LEGEND, F.tendril(), 3, "16x16")
emit(FX + "grasp_claw.txt", "grasp_claw: Predatory Grasp head, 16x16, joins the segment at its left edge; 0 reaching, 1 open, 2 gripping.", F.FX_LEGEND, F.CLAW, 3, "16x16")
emit(FX + "grasp_bind.txt", "grasp_bind: coils on a grasped enemy, 32x32 overlay on its figure (feet on row 31); 0 coiling, 1 closed, 2 tight.", F.FX_LEGEND, F.bind(), 3)
emit(FX + "blood_bolt.txt", "blood_bolt: Blood Bolt projectile, 16x16, pointing right, centre (11, 8); 4-frame loop.", F.FX_LEGEND, F.bolt(), 4, "16x16")
emit(FX + "blood_bolt_impact.txt", "blood_bolt_impact: Blood Bolt impact, 16x16, centred (8, 8); 4 frames, motes only, nothing left behind (Q-37).", F.FX_LEGEND, F.IMPACT, 4, "16x16")
for who, n, lg in (("guard", "sable_quay_guard", guard.LG), ("keeper", "sable_hold_keeper", keeper.LG)):
    emit(ART + f"{n}/{n}_interrupted.txt", f"{n}_interrupted: the hit/interrupted flinch (plan E12), 32x32, rows down/up/right; 0 the jolt, 1 recovering. Feet on row 31.", lg, F.interrupted(who), 2)
emit(R + "art_source/ui/abilities/ability_icons.txt", "ability_icons: six 16x16 icons (feed, veil, bolt, senses, frenzy, grasp); row 0 normal, row 1 unavailable (greyed).", F.ICON_LEGEND, F.icons(), 6, "16x16")
json.dump([p.replace(R, "") for p in OUT], open("written_abilities.json", "w"), indent=1)
print("\n".join(p.replace(R, "") for p in OUT))

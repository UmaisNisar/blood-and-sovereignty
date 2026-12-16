"""Inserts the M14 addendum rows (plan §4A) after the earlier M14 character rows, and their hashes into the
"M14 characters (candidate)" hash table. Refuses to run twice or on an ambiguous anchor."""
import hashlib, json
R = "R:/repos/blood-and-sovereignty/"
D = "2026-11-07"
DESC = {
    "adrian_feed": "Adrian's feeding embrace (Q-37: an embrace, no gore), 2 frames x down/up/right; drawn on his approved idle frame 0, unchanged",
    "adrian_frenzy_idle": "Blood Frenzy rim overlay (1 px crimson ring, glowing eyes) matching adrian_idle frame for frame; rows bright then dim (the pulse)",
    "adrian_frenzy_walk": "Blood Frenzy rim overlay matching adrian_walk frame for frame; rows bright then dim (the pulse)",
    "frenzy_on": "Blood Frenzy activation burst, 48x32 x 4 frames, a ground ring and a few sparks at Adrian's feet",
    "frenzy_off": "Blood Frenzy expiry, 48x32 x 4 frames, dim motes settling and a dark ring closing in",
    "grasp_tendril": "Predatory Grasp tendril segment, 16x16 x 3 frames (writhe loop), seamless horizontally for Line2D tiling",
    "grasp_claw": "Predatory Grasp head, 16x16 x 3 frames (reaching, open, gripping)",
    "grasp_bind": "Predatory Grasp bind coils, 32x32 x 3 frames, an overlay on the grasped enemy's figure",
    "blood_bolt": "Blood Bolt projectile, 16x16 x 4-frame loop, pointing right (rotated to its flight)",
    "blood_bolt_impact": "Blood Bolt impact, 16x16 x 4 frames, crimson motes only, nothing left on the ground (Q-37)",
    "sable_quay_guard_interrupted": "Sable quay guard: hit/interrupted flinch, 2 frames x down/up/right",
    "sable_hold_keeper_interrupted": "Sable hold keeper: hit/interrupted flinch, 2 frames x down/up/right",
    "ability_icons": "six 16x16 ability icons (feed, veil, bolt, senses, frenzy, grasp), row 0 normal, row 1 unavailable (greyed)",
}
items = []
for src in json.load(open(R + "reports/m14/characters/written_abilities.json")):
    aid = src.split("/")[-1][:-4]
    png = src.replace("art_source/", "assets/").replace(".txt", ".png")
    items.append((aid, src, png, hashlib.sha256(open(R + src, "rb").read()).hexdigest(),
                  hashlib.sha256(open(R + png, "rb").read()).hexdigest()))
assert {i[0] for i in items} == set(DESC), set(DESC) ^ {i[0] for i in items}


def insert_after(text, prefix, block, marker):
    if marker in text:
        raise SystemExit(f"already present: {marker}")
    lines = text.split("\n")
    hits = [i for i, l in enumerate(lines) if l.startswith(prefix)]
    if len(hits) != 1:
        raise SystemExit(f"anchor {prefix!r} found {len(hits)} times")
    return "\n".join(lines[:hits[0] + 1] + block + lines[hits[0] + 1:])


lic_p, prov_p = R + "assets/ASSET_LICENSES.md", R + "assets/PROVENANCE.md"
lic = open(lic_p, encoding="utf-8").read()
rows = [f"| `{png}` | `ai-pixel-map` | `{src}`, rendered by `tools/art/render_pixel_map.gd` | Claude (AI tool) | "
        f"Project-made; see PROVENANCE.md | {D}, n/a (own work) | None | M14 characters (candidate): {DESC[aid]} | `candidate` | {D} |"
        for aid, src, png, _, _ in items]
lic = insert_after(lic, "| `assets/vfx/takedown_glint.png`", rows, "`assets/vfx/grasp_tendril.png`")
prov = open(prov_p, encoding="utf-8").read()
basis = {"adrian_feed": "Adrian's approved `adrian_idle` frame 0 per row (unchanged), the head, hands and sleeve moved by hand-written edits",
         "adrian_frenzy_idle": "the 1 px ring computed from Adrian's approved `adrian_idle` silhouettes (unchanged), eye pixels added",
         "adrian_frenzy_walk": "the 1 px ring computed from Adrian's approved `adrian_walk` silhouettes (unchanged), eye pixels added",
         "grasp_tendril": "two strands sampled from a sine Claude wrote, so the segment tiles",
         "sable_quay_guard_interrupted": "edits on the unchanged M13 frames, arm blocks written by hand",
         "sable_hold_keeper_interrupted": "edits on the unchanged M13 frames, arm blocks written by hand",
         "frenzy_on": "ground rings sampled from ellipses, sparks placed by hand", "frenzy_off": "ground rings sampled from ellipses, motes placed by hand",
         "grasp_bind": "bands sampled from ellipse arcs, the joining strand placed by hand"}
prow = []
for aid, src, png, _, _ in items:
    b = basis.get(aid, "every pixel written by hand as text in `abilities_fx.py`")
    ref = "None (no generated image; Adrian's approved idle/walk are the base, unchanged)" if aid.startswith("adrian") else "None (no generated image)"
    prow.append(f"| `{aid}`: `{png}` (source `{src}`) | `ai-pixel-map` (D11 method) | Claude (AI tool): drawing aid writing a text "
                f"pixel map (scratch Python in the ignored `reports/m14/characters/`: {b}); rasterized by `tools/art/render_pixel_map.gd` | {D} | "
                f"Lead's M14 addendum (`.claude/plans/m14-ux-redesign.md` §4A, E12, E13); Art Bible §1, §3, §4.3, §7, §8.3, §9; Q-37; "
                f"hashes under \"M14 characters (candidate)\" below | {ref} | Human: none. Claude: the whole asset | "
                f"**Yes: Pre-Generated AI content if shipped** (D11) | not approved (M14 characters (candidate); owner review) |")
prov = insert_after(prov, "| `takedown_glint`: ", prow, "| `grasp_tendril`: ")
hrows = [f"| `{aid}` | `{hs}` | `{hp}` |" for aid, _, _, hs, hp in items]
prov = insert_after(prov, "| `takedown_glint` | `", hrows, "| `grasp_tendril` | `")
open(lic_p, "w", encoding="utf-8", newline="\n").write(lic)
open(prov_p, "w", encoding="utf-8", newline="\n").write(prov)
print("inserted", len(rows), "licence rows,", len(prow), "provenance rows,", len(hrows), "hash rows")

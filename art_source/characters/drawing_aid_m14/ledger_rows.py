"""Inserts the M14 character/VFX rows into the ledgers (inside the main tables) and the hash section.
Anchored on unique row prefixes; refuses to run twice or on an ambiguous anchor."""
import hashlib, json
R = "R:/repos/blood-and-sovereignty/"
D = "2026-11-07"
DESC = {
    "sable_quay_guard_look": "Sable quay guard: idle look-around (head turns), 4 frames x down/up/right",
    "sable_quay_guard_patrol": "Sable quay guard: relaxed patrol walk, lantern low on a long bail and swaying, 6 frames x down/up/right",
    "sable_quay_guard_suspicious": "Sable quay guard: suspicious, leaning in, lantern raised to see by, 2 frames x down/up/right",
    "sable_quay_guard_alert": "Sable quay guard: alert/combat stance, feet wide, truncheon raised, 2 frames x down/up/right",
    "sable_quay_guard_run": "Sable quay guard: alert run (chase), leaning in, long strides, truncheon up, 6 frames x down/up/right",
    "sable_quay_guard_wind_up": "Sable quay guard: wind-up in all three rows (truncheon laid back over the head; right row = react row 2), 1 frame x down/up/right",
    "sable_hold_keeper_look": "Sable hold keeper: idle look-around (head turns), 4 frames x down/up/right",
    "sable_hold_keeper_patrol": "Sable hold keeper: relaxed patrol walk, shorter steps, cosh dangling, 6 frames x down/up/right",
    "sable_hold_keeper_suspicious": "Sable hold keeper: suspicious, head craned, cosh readied, 2 frames x down/up/right",
    "sable_hold_keeper_alert": "Sable hold keeper: alert/combat stance, feet wide, cosh raised, 2 frames x down/up/right",
    "sable_hold_keeper_run": "Sable hold keeper: alert run (chase), leaning in, long strides, cosh up, 6 frames x down/up/right",
    "sable_hold_keeper_wind_up": "Sable hold keeper: wind-up in all three rows (cosh laid back over the head; right row = react row 2), 1 frame x down/up/right",
    "adrian_veil_dissolve": "Adrian, Blood Veil dissolve into crimson-black mist (no gore, Q-37), 5 frames x down/up/right; drawn on his approved idle frame 0, which is unchanged",
    "adrian_veil_reform": "Adrian, Blood Veil reform from the mist cloud, 5 frames x down/up/right; drawn on his approved idle frame 0, which is unchanged",
    "veil_mist": "Blood Veil mist puff for the trail, 16x16 x 4 frames, centred, no outline (an effect)",
    "takedown_glint": "takedown cue glint (crimson), 16x16 x 2 frames, centred, optional beside the Senses-style rim",
}
written = json.load(open(R + "reports/m14/characters/written.json"))
items = []
for src in written:
    aid = src.split("/")[-1][:-4]
    png = src.replace("art_source/", "assets/").replace(".txt", ".png")
    items.append((aid, src, png, hashlib.sha256(open(R + src, "rb").read()).hexdigest(),
                  hashlib.sha256(open(R + png, "rb").read()).hexdigest()))
assert len(items) == 16 and set(DESC) == {i[0] for i in items}


def insert_after(text, prefix, block, marker):
    if marker in text:
        raise SystemExit(f"already present: {marker}")
    lines = text.split("\n")
    hits = [i for i, l in enumerate(lines) if l.startswith(prefix)]
    if len(hits) != 1:
        raise SystemExit(f"anchor {prefix!r} found {len(hits)} times")
    return "\n".join(lines[:hits[0] + 1] + block + lines[hits[0] + 1:])


lic_path = R + "assets/ASSET_LICENSES.md"
lic = open(lic_path, encoding="utf-8").read()
rows = [f"| `{png}` | `ai-pixel-map` | `{src}`, rendered by `tools/art/render_pixel_map.gd` | Claude (AI tool) | "
        f"Project-made; see PROVENANCE.md | {D}, n/a (own work) | None | M14 characters (candidate): {DESC[aid]} | `candidate` | {D} |"
        for aid, src, png, _, _ in items]
lic = insert_after(lic, "| `assets/characters/sable_hold_keeper/sable_hold_keeper_react.png`", rows, "M14 characters (candidate)")

prov_path = R + "assets/PROVENANCE.md"
prov = open(prov_path, encoding="utf-8").read()
how = ("Claude (AI tool): drawing aid writing a text pixel map (scratch Python in the ignored `reports/m14/characters/`: "
       "{basis}); rasterized by `tools/art/render_pixel_map.gd`")
basis_enemy = "poses edited on the unchanged M13 idle/walk/react frames and rebuilt with the M13 engine's leg and arm transforms, arm and weapon blocks written by hand"
basis_veil = "Adrian's approved `adrian_idle` frame 0 per row (unchanged) converted to mist by a deterministic hash-noise script Claude wrote; the cloud from hand-placed puff shapes"
basis_vfx = "every pixel written by hand as text in `vfx.py`"
prow = []
for aid, src, png, _, _ in items:
    basis = basis_veil if aid.startswith("adrian") else (basis_vfx if src.startswith("art_source/vfx") else basis_enemy)
    ref = ("None (no generated image; Adrian's approved idle frame 0 is the base, unchanged)" if aid.startswith("adrian")
           else "None (no generated image)")
    prow.append(f"| `{aid}`: `{png}` (source `{src}`) | `ai-pixel-map` (D11 method) | {how.format(basis=basis)} | {D} | "
                f"Lead's M14 brief (`.claude/plans/m14-ux-redesign.md` E1, E10; the owner's R18, R19); Art Bible §1, §3, §4.3, §5, §7, §8.3; Q-37; "
                f"hashes under \"M14 characters (candidate)\" below | {ref} | Human: none. Claude: the whole asset | "
                f"**Yes: Pre-Generated AI content if shipped** (D11) | not approved (M14 characters (candidate); owner review) |")
prov = insert_after(prov, "| `sable_hold_keeper_react`: ", prow, "M14 characters (candidate)")
section = ["## M14 characters (candidate)", "",
           "The M14 enemy posture sheets (R19, plan E10), Adrian's Blood Veil frames (R18, plan E1) and two small effect sprites,",
           "drawn by Claude on 2026-11-07 by the M3 method (text pixel maps, `ai-pixel-map`). **Candidates, not approved**; the owner",
           "reviews them. The M13 sheets and Adrian's approved idle and walk are unchanged (their hashes above still match). Drawing",
           "aids (Python, not project code) are in the ignored `reports/m14/characters/`; the maps are the source of truth. Layout,",
           "animation names and timing: `art_source/characters/M14_FRAME_NOTES.md`; previews in `art_source/characters/previews/m14_*`.",
           "Hashes as rendered (SHA-256, 2026-11-07):", "",
           "| Asset | Pixel map (source) SHA-256 | Rendered PNG SHA-256 |", "|---|---|---|"]
section += [f"| `{aid}` | `{hs}` | `{hp}` |" for aid, _, _, hs, hp in items] + [""]
anchor = "## Generation records"
assert prov.count(anchor) == 1
prov = prov.replace(anchor, "\n".join(section) + "\n" + anchor)
open(lic_path, "w", encoding="utf-8", newline="\n").write(lic)
open(prov_path, "w", encoding="utf-8", newline="\n").write(prov)
print("inserted", len(rows), "licence rows,", len(prow), "provenance rows, 1 hash section")

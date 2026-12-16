# M14 ability art (plan §4A addendum, E12, E13): names, frames, timing

All files are `candidate` (the owner reviews them), method `ai-pixel-map`, drawn by Claude on 2026-11-07. Sources are
the text pixel maps beside or matching each PNG (`art_source/characters/…`, `art_source/vfx/`, `art_source/ui/abilities/`).
Ledger rows: "M14 characters (candidate)" in `assets/ASSET_LICENSES.md` and `assets/PROVENANCE.md`. Previews, in
context on the warehouse planks (3x, 1x, greyscale): `art_source/characters/previews/m14_abilities_3x.png` and
`m14_ability_icons_6x.png`. Consumers: **B2** (Frenzy, Grasp, Bolt, feeding), **B** (the enemies' flinch),
**G2** (the icons). The Blood Veil and the enemy postures are in `M14_FRAME_NOTES.md`.

Adrian's approved idle and walk, and every M13 sheet, are unchanged; everything here is new and sits beside them.
**No code was changed**; the suggestions below are for the agents that wire the art.

## Blood Frenzy (B2)

**Adrian has no attack frames** (his swings are the code-drawn arcs of Art Bible §7), so Frenzy's look is an
**aura**: a 1 px crimson ring just outside his silhouette, with his eyes glowing, that pulses. There is no frenzy
swing sprite. A quicker, harsher swing is code: for example, all three combo hits drawn with the heavy hit's
Crimson 4 arc edged in Crimson 5, at the faster frenzy timing.

| File | Size | Layout | Use |
|---|---|---|---|
| `assets/characters/adrian/adrian_frenzy_idle.png` | 128x192 | 32x32; 4 columns = `adrian_idle`'s; rows 0-2 `down`, `up`, `right` **bright**, rows 3-5 the same **dim** | names `frenzy_idle_<row>` (rows 0-2), `frenzy_idle_<row>_dim` (rows 3-5) |
| `assets/characters/adrian/adrian_frenzy_walk.png` | 192x192 | 32x32; 6 columns = `adrian_walk`'s; rows as above | `frenzy_walk_<row>`, `frenzy_walk_<row>_dim` |

- **Frame for frame with the body:** cell (c, r) of the overlay is the ring around cell (c, r) of `adrian_idle`/`_walk`.
  Show it on a second `Sprite2D` drawn just above his sprite, with the same region, `offset (-16, -32)`, `flip_h` and
  position (so it follows the feeding draw-in or any nudge).
- **The pulse:** switch between the bright and dim rows about every 0.25 s. Bright is Crimson 4 with Crimson 5 on
  the lit upper-left edges; dim is Crimson 2 and 3. Swap sheets rather than fade alpha, so no off-palette blend.
- **The eyes** (front and side rows) are part of the overlay: Crimson 5 bright, Crimson 3 dim. The back row has none.
- Hide it during the Veil (dissolve and reform have their own frames) and during the feeding pose.

| File | Size | Frames | Anchor | Suggested speed |
|---|---|---|---|---|
| `assets/vfx/frenzy_on.png` | 192x32 | 4 of 48x32: a bright ground ring snaps out from his feet, a few sparks lift at his sides | his feet at cell (24, 28): `offset (-24, -28)`, `centered = false` | 16 fps, once |
| `assets/vfx/frenzy_off.png` | 192x32 | 4 of 48x32: dim motes settle from the shoulders, a dark ring closes in | same | 12 fps, once |

Draw both **below** Adrian (the ring is on the ground; his boots stay on top). They're restrained on purpose:
nothing reaches more than 20 px to either side or above his head, so they never cover an enemy standing in melee
reach (checked against a keeper 54 px away in the preview).

## Predatory Grasp (B2)

| File | Size | Frames | Use |
|---|---|---|---|
| `assets/vfx/grasp_tendril.png` | 48x16 | 3 of 16x16, a writhe loop | **The tiling segment.** Its band is rows 4-12, centred on row 8; it is seamless left to right (16 px period) |
| `assets/vfx/grasp_claw.png` | 48x16 | 0 reaching (closed), 1 open (contact), 2 gripping | The head, joined to the segment at its **left edge**, centred on row 8 |
| `assets/vfx/grasp_bind.png` | 96x32 | 0 coiling in from both sides, 1 closed, 2 tightened | An overlay on the grasped enemy's figure: same `offset (-16, -32)` as its sprite |

- **Tendril:** a `Line2D` from Adrian's chest (about 18 px above his feet) to the target's chest, `width` 16,
  `texture_mode` TILE with **one frame cut out as its own texture** (an `AtlasTexture` region does not repeat), and
  texture repeat enabled. Swap the three frames at about 10 fps. The claw is a `Sprite2D` at the line's end, rotated
  to the line, `offset (0, -8)`.
- **Rotation:** effects may rotate (Art Bible §2), but diagonal lines step and alias. For mostly horizontal reaches,
  stamping whole segments without rotation stays pixel-exact.
- **Reach (the "short reach animation"):** grow the line over about 0.12 s (claw frame 0), switch to frame 1 for
  2-3 physics frames on contact, then frame 2 while it pulls. The bind plays 0 → 1 → 2 at about 12 fps on the target,
  then loops 1 ↔ 2 at about 4 fps while the target is held. On release, drop both; a `veil_mist` puff
  (`M14_FRAME_NOTES.md`) at the claw makes a clean end.
- **Colours:** Night 1-3 strands with Night 5 glints and a travelling Crimson 1-3 vein (crimson-black, Art Bible §1).
  The bind's bands are 2-3 px, with gaps, so the enemy stays readable under them (preview, Grasp row).

## Blood Bolt (B2) and the enemies' flinch (B)

| File | Size | Frames | Anchor | Suggested speed |
|---|---|---|---|---|
| `assets/vfx/blood_bolt.png` | 64x16 | 4 of 16x16, a loop: a crimson shard, a shimmering Crimson 5 core, a writhing dark tail | the shard's centre at (11, 8): `offset (-11, -8)`; drawn **pointing right**, rotate it to its velocity | 12 fps |
| `assets/vfx/blood_bolt_impact.png` | 64x16 | 4 of 16x16: a small star, then a ring of motes widening and fading to Night | centred (8, 8) at the hit point | 16 fps, once, then free it |

The impact is **motes only**: nothing falls, nothing is left on the ground (Q-37). It replaces the code-drawn
diamond (`blood_bolt_projectile.gd`) if B2 wants a sprite; the flight height (10 px) stays.

| File | Size | Rows | Names | Frames | Speed |
|---|---|---|---|---|---|
| `assets/characters/sable_quay_guard/sable_quay_guard_interrupted.png` | 64x96 | `down`, `up`, `right` | `interrupted_down/up/right` | 0 the jolt (head snapped aside, arms flung wide, the lantern swung out; side: leaning back, the near arm thrown behind), 1 recovering (head still turned) | 8 fps, then hold frame 1 |
| `assets/characters/sable_hold_keeper/sable_hold_keeper_interrupted.png` | 64x96 | same | same | same, with the cosh | same |

32x32 cells, feet on row 31, `offset (-16, -32)`, left = right mirrored, as every enemy sheet. Use it when
`Enemy.interrupt()` cancels a wind-up (the Bolt, a medium Grasp) and, if wanted, for `HURT` (the react sheet has
no hit frame). It differs from `staggered` (hunched, lowered 3 px) and from every posture.

## Feeding pose (B2; `actors/player/feeding_embrace.gd` stays the presenter)

| File | Size | Rows | Names | Frames |
|---|---|---|---|---|
| `assets/characters/adrian/adrian_feed.png` | 64x96 | `down`, `up`, `right` | `feed_down/up/right` | 0 leaning in, arms round the target (during the 0.15 s draw-in); 1 the bite, head bowed 1 px further (from the flash until the end) |

Same cell, baseline and mirroring as his idle. It shows instead of his idle while `FeedingEmbrace.is_embracing()`
is true, on the sprite the embrace already moves, so the draw-in and the Crimson 5 flash work as they do now; frame
1 starts with the flash. **Q-37:** an embrace with the head bowed, no mouth, no blood. In the front row the target
stands in front of him and y-sorting draws it over most of him: his bowed head shows above it. The side row is the
one that reads best.

## Ability icons (G2)

`assets/ui/abilities/ability_icons.png`, 96x32: **16x16 cells, 6 columns × 2 rows.**

| Column | 0 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|
| Icon | Feed (two fangs under a crimson gum, a drop) | Blood Veil (a figure breaking into mist) | Blood Bolt (a shard and its trail) | Senses (an eye, crimson iris) | Frenzy (three claw slashes) | Grasp (a tendril with talons) |

- Row 0 normal; **row 1 the same icon greyed** (Night/Stone only), for the unavailable state. Swap regions rather
  than modulating, so the colours stay on the palette. The cooldown sweep is G2's, drawn over it.
- Designed for the HUD panel (Night 2 `#141B2D`): checked on it at 1x, 2x and in greyscale (preview).
- Region for `(column, row)`: `Rect2(column * 16, row * 16, 16, 16)`. `hud_order` is the abilities' own; the column
  order above is only the sheet's.

## Checks (as run, 2026-11-07)

`check_asset`, every file valid:
- `adrian_feed`, `adrian_frenzy_idle`, `adrian_frenzy_walk`, both `*_interrupted`: `--size=32x32 --baseline=31`,
  every rule.
- `grasp_tendril`, `blood_bolt`: `--size=16x16`, every rule (no baseline: centred effects).
- `grasp_bind`: `--size=32x32`, every rule except the baseline. It is an overlay aligned to the enemy's feet, but
  its lowest pixel is the knee band.
- `ability_icons`: `--size=16x16 --atlas` (independent icons, not frames).
- **Bob relaxed only for effects that grow, by design:** `frenzy_on` `--max-bob=13`, `frenzy_off` `--max-bob=17`
  (the burst rises and settles); `grasp_claw` and `blood_bolt_impact` `--max-bob=3` (talons open, motes spread).
  Their colours, shift, palette and pixel-scale rules run at the defaults.

`check_ledgers` valid. A headless load test loads all 13 textures at their expected sizes through Godot's importer.

## Known weaknesses

- **Frenzy has no swing art**, only the aura (no attack frames exist to vary). A violent swing is code.
- **The Frenzy rim is the same kind of crimson ring as the Senses tell on enemies.** On Adrian it is unambiguous,
  but if the owner finds it confusing, its dim phase could become Night 6 instead of crimson.
- **The Grasp icon** is the weakest of the six at 1x (the talons are 2-3 px). It reads as a reaching tendril, but less
  instantly than the eye or the slashes.
- **Rotated tendrils** step at diagonal angles (rotation is allowed for effects, but it is not pixel-exact).
- **The bind is drawn for an upright figure** and doesn't change with facing. On a side-facing enemy the bands
  still wrap, but they are wider than his body.
- The keeper's flung arms in the flinch are 2 px thick, thinner than his usual arms; it reads in motion.
- Nothing has been seen in the running game: the previews are composites on the real floor tiles.

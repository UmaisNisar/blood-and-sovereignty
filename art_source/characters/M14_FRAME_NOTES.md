# M14 character and VFX frames: layouts for wiring SpriteFrames

All files are `candidate` (the owner reviews them), method `ai-pixel-map`, drawn by Claude on 2026-11-07 for plan
`.claude/plans/m14-ux-redesign.md` **E10** (R19, enemy visual language) and **E1** (R18, Blood Veil). Sources are the
text pixel maps beside each sheet (`art_source/characters/<name>/`, `art_source/vfx/`); render with
`tools/art/render_pixel_map.gd`. Previews: `art_source/characters/previews/m14_*.png`. Ledger rows: "M14 characters
(candidate)" in `assets/ASSET_LICENSES.md` and `assets/PROVENANCE.md` (hashes in its section of that name).

**Unchanged:** every M13 sheet (idle, walk, react) and Adrian's approved `adrian_idle` / `adrian_walk` (their recorded
hashes still match). Everything below is a new sheet beside them; the existing `*_frames.tres` keep working as they are.

**Ability art** (plan §4A addendum: Frenzy, Grasp, Bolt, the enemies' `interrupted` flinch, the feeding pose, the
ability icons) is documented separately in `M14_ABILITY_NOTES.md`.

## Common layout (as M13 and Adrian)

- 32x32 cells; **rows top to bottom `down`, `up`, `right`; left is `right` flipped** at run time.
- **Feet (lowest pixel) on row 31 of every cell**: `offset = (-16, -32)`, `centered = false`, as EnemyLook and Adrian.
- Animation names follow `ActorFrames`: `<anim>_<row>`, so `ActorFrames.resolve(&"<anim>")` picks the facing row with
  no code change. A `<anim>_<row>` set wins over a row-less `<anim>` of the same base.
- Props as in M13: the guard's lantern in his right hand (front: screen left; back: screen right; side: near hand),
  his truncheon in his left; the keeper's cosh in his right hand.

## Enemy posture sheets (`assets/characters/<enemy>/<enemy>_<anim>.png`), both enemies

`<enemy>` is `sable_quay_guard` and `sable_hold_keeper`; both have the same six sheets with the same layout.

| Sheet | Size | Columns | Animation names | Suggested speed | Loop | Pose |
|---|---|---|---|---|---|---|
| `_look` | 128x96 | 4 | `look_down`, `look_up`, `look_right` | 2.5 fps, or per-frame durations 1.2 / 0.6 / 1.2 / 0.6 s | yes | 0 rest; 1 head turned one way; 2 rest with the idle breath (1 px lower; the guard's lantern dims); 3 head turned the other way. Side row: 1 looks back over the shoulder, 3 glances toward the viewer |
| `_patrol` | 192x96 | 6 | `patrol_down`, `patrol_up`, `patrol_right` | 8 fps | yes | Relaxed walk: shorter steps; guard's lantern 2 px lower on a long bail, swaying 1 px; keeper's cosh dangling. Frames as the walk: 0 and 3 the down (bob) frames |
| `_suspicious` | 64x96 | 2 | `suspicious_down`, `suspicious_up`, `suspicious_right` | 3 fps | yes | Leaning in, head toward the noise (face the noise: the row is the facing). Guard: lantern held up and out to see by (1 px higher on frame 1). Keeper: forearm out, cosh upright at the hip (1 px crouch on frame 1) |
| `_alert` | 64x96 | 2 | `alert_down`, `alert_up`, `alert_right` | 4 fps | yes | Combat stance: feet 1 px wider each side, weapon raised (guard: truncheon; keeper: cosh); frame 1 sinks 1 px (a bounce) |
| `_run` | 192x96 | 6 | `run_down`, `run_up`, `run_right` | 12 fps | yes | The alert gait (chase): leaning in (side: head 2 px, shoulders 1 px forward), long strides and high knees, weapon up; guard's lantern swinging |
| `_wind_up` | 32x96 | 1 | `wind_up_down`, `wind_up_up`, `wind_up_right` | hold (5 fps, as M13) | no | The weapon laid back **over the head** (a bar above the cap: its own silhouette, Art Bible §7), body coiled 1 px. `wind_up_right` is the M13 react row 2, pixel for pixel |

**Kept from M13** (react sheet, right-facing only, mirrored by `side_flip`): `staggered`, `defeated`, and the row-less
`wind_up`, which the new `wind_up_<row>` set supersedes once wired. No strike frame (the strike pose and telegraph
carry it, as in M13).

**Suggested state mapping** (B owns the decision; `EnemyBrain.State` and `GuardAlert.Alert` as they are now):

| Behaviour | Animation |
|---|---|
| Unaware, standing (a patrol point, a post) | `look` (or `idle` between looks) |
| Unaware, moving along the patrol | `patrol` |
| `GuardAlert.SUSPICIOUS` (the "?" glyph) | `suspicious`, facing the noise; `patrol` if it walks to investigate |
| `CHASE` | `run` |
| In reach but not striking yet, `RECOVER` | `alert` |
| `WIND_UP` | `wind_up` (now four directions) |
| `ATTACK` | the existing strike fallback (lunge) |
| `STAGGERED`, `DEFEATED` | the M13 react poses |
| `RETURN` | `walk` (M13) or `patrol` |

Integration notes (code, for B; I changed no code):
- `EnemyVisuals._show_framed()` today maps the IDLE pose to `walk`/`idle` only; choosing `look`/`patrol`/`run`/`alert`
  by state needs a small change there.
- `ActorFrames.play()` keeps the stride only between animations whose names begin with `walk`. Switching
  `patrol` → `run` restarts at frame 0, a one-frame hitch. Extending `keep_stride` to the gaits (`walk`, `patrol`,
  `run`: all 6 frames, same frame meaning) would make the switch seamless.
- The Senses tell rim reads the frame showing (`_refresh_tell`), so animated poses keep working.

## Blood Veil (Adrian), `assets/characters/adrian/adrian_veil_*.png`

| Sheet | Size | Columns | Animation names | Frames |
|---|---|---|---|---|
| `adrian_veil_dissolve.png` | 160x96 | 5 | `veil_dissolve_down`, `veil_dissolve_up`, `veil_dissolve_right` | 0 Adrian whole, the change starting (his collar flares, a few motes lift off the shoulders); 1 the coat frays into mist (face and hands still clean); 2 the figure mostly mist, a small crimson core at the chest; 3 the mist collapsing toward the ground; 4 **the travel cloud** |
| `adrian_veil_reform.png` | 160x96 | 5 | `veil_reform_down`, `veil_reform_up`, `veil_reform_right` | 0 the travel cloud (a different noise from dissolve 4); 1-3 mist rising back into the figure; 4 Adrian whole, two dark motes settling (then switch to `idle_<row>`) |

- Same cell, baseline and mirroring as his idle (`offset (-16, -32)`); the cloud rests on row 31. The side row's mist
  trails slightly backwards, so the mirrored left row trails the right way.
- **Not a playback:** reform uses its own noise, so the effect doesn't look like a rewind.
- **Look (Q-37, Art Bible §1):** crimson-black mist, mostly Night 1-3 with Night 4-5 wisps on the lit (upper-left)
  edges; crimson only as a core: Crimson 1-2 inside the cloud, one Crimson 3 and one Crimson 4 pixel at its heart,
  **held about 5 px above the ground** so it reads as a glow in vapour, never a pool. No drops, nothing on the ground.
  The first dissolve frame keeps his face and hands clean, and the chest core appears only once the body is mostly
  mist (frame 2), so nothing reads as a wound.
- **Timing (suggestion; B tunes it by feel):** the plan's travel is about 0.22 s. Dissolve frames 0-3 over about
  0.1 s as he starts to move (about 40 fps; dashes may hold or speed frames, Art Bible §7), the cloud (dissolve 4,
  alternating with reform 0 at about 15 fps for a boil) while travelling, reform 1-4 over about 0.1 s at arrival.
  If that is too busy, play only frames 0, 2, 4 of each sheet.
- A shader isn't needed for the look; one could add a 1-frame Crimson 5 flash on frame 0 like the feeding flash, but
  that's optional.

## Small effects, `assets/vfx/` (16x16 cells, **centred**: `centered = true`, no baseline; no outline)

| Sheet | Size | Columns | Animation name | Speed | Loop | Use |
|---|---|---|---|---|---|---|
| `veil_mist.png` | 64x16 | 4 | `veil_mist` | 12 fps | no (free it on the last frame) | The trail: drop one puff every ~16-24 px along the Veil's path, at the feet (y about -6 from Adrian's origin). 0 dense with a Crimson 1-2 core; 1 opening; 2 tufts lifting; 3 motes |
| `takedown_glint.png` | 32x16 | 2 | `takedown_glint` | 4 fps | yes | Optional takedown cue (E10). 0 a small crimson plus, 1 flared. Above the enemy's head (about 36 px above its feet), only while Adrian is behind an unaware enemy in reach. It never shows with a "?"/"!" glyph (those mean aware) |

**Takedown cue: what I'd use.** The plan's E10 cue is "a subtle crimson rim and the feed prompt". The rim needs no new
art: `EnhancedSenses.add_highlight` already draws the approved 1 px Crimson 4→5 rim from the sprite's alpha (the
enemy tell). The glint is a second, shape-based cue (Art Bible §9: never colour alone) in case the rim alone is too
subtle without Senses on. Whether to show the glint, the rim, or both is B's call. I couldn't ask B through the lead
(no messaging tool in this session).

## Checks (as run, 2026-11-07)

`check_asset --size=32x32 --baseline=31` with every rule, on all twelve enemy sheets: **valid**. The Veil sheets
have two minimal, deliberate relaxations, because they are transformations, not cycles:
- `adrian_veil_dissolve`: `--max-bob=13` (the figure sinks into a cloud: the top row moves from 2 to 15 by design).
  Colours, shift, baseline, palette, pixel scale: default rules, valid.
- `adrian_veil_reform`: `--max-bob=13 --no-frame-colours` (frame 0 is the cloud, so Adrian's colours appear only in
  later frames). The rest at default rules, valid.
- `veil_mist`, `takedown_glint`: `--size=16x16` (no baseline: centred effects), valid.

`check_ledgers`: valid. A headless load test (Godot importer + `ActorFrames.resolve`) loads every sheet at its size
and resolves `<anim>_<row>` for all four facings.

## Known weaknesses

- **Patrol vs the M13 walk is subtle** in the side row (the lantern 2 px lower, a shorter step). The strong contrast is
  patrol (relaxed) vs run (leaning, long stride, weapon up), which is the one R19 asks for; if patrol must also
  differ from walk at a glance, the next step would be a lowered head or a slower 4-frame cycle.
- **Head turns in `look` are 1 px** shifts of the face in the front and back rows (a nose pixel past the outline in
  the back row). They read in motion at 1x; on a still frame they are subtle. The side row's look-back is strong.
- The keeper's side `suspicious` arm crosses his apron, so at 1x the cosh reads mostly by its outline.
- The Veil cloud is a dark mass with a small crimson heart. It reads as vapour at 3x; at 1x on dark boards it reads
  as a dark shape with a red glint. That is legible but plain; the boil (alternating two cloud frames) and the
  puffs carry the "mist" in motion.
- Crimson in the travel cloud is the most the effect uses: 19-20 of its 168-184 pixels are Crimson 1-2 (about 11%),
  plus one Crimson 3 and one Crimson 4 pixel (counted on all six cloud frames). Whether that is "sparing" enough is
  the owner's judgement.
- Nothing has been seen in the running game: the previews are composites on the real floor tiles, not captures.

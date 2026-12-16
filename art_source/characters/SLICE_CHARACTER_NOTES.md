# M13 slice characters: sheet layouts for wiring SpriteFrames

All sheets are `candidate` (owner review at M14), method `ai-pixel-map`, drawn by Claude on 2026-11-04 from
the lead's brief and the design note's "Art list" (`docs/quests/quest_slice_factors_books.md`). Sources are the
text pixel maps beside each sheet under `art_source/characters/<name>/` and `art_source/portraits/`; render with
`tools/art/render_pixel_map.gd`. Previews (4x nearest, beside Adrian, on the approved cobbles and boards, plus
greyscale): `art_source/characters/previews/`.

## Layout: identical to Adrian's (`actors/player/adrian_frames.tres`)

| Sheet | Size | Cells | Rows (top to bottom) | Columns | Speed | Loop |
|---|---|---|---|---|---|---|
| `<name>_idle.png` | 128x96 | 32x32 | `down`, `up`, `right` | 4 frames | 6 fps | yes |
| `<name>_walk.png` | 192x96 | 32x32 | `down`, `up`, `right` | 6 frames | 10 fps | yes |

- **Left is `right` flipped** at run time (as Adrian). Asymmetric props (lantern, cosh, Hanne's needle) are drawn
  for that: front view in the character's right hand (screen left), back view in the same hand (screen right),
  side view in the forward hand.
- **Baseline: the feet's last row is row 31 of every cell** (feet on the node's origin with
  `offset = (-16, -32)`, `centered = false`, as EnemyLook and Adrian). Checked with
  `check_asset --size=32x32 --baseline=31` (all rules, including frames and pixel_scale).
- **Frame meaning (as Adrian):** idle frames 0-1 rest, 2-3 the upper body sinks 1 px; walk frames 0 and 3 are the
  down (bob) frames, 1/4 passing, 2/5 stride. The quay guard's lantern dims on idle 2-3 and walk 2/5 (a flicker).
- **Height:** feet on row 31, top on row 2 (Adrian's), except the Factor (top on row 1: tall) and the seamstress
  (top on row 3: she stoops).

## Enemy react sheets (`<name>_react.png`, 32x96: one 32x32 frame per row, right-facing only)

| Row | Animation | Pose |
|---|---|---|
| 0 | `staggered` | hunched, lowered 3 px, head forward (as EnemyLook STAGGERED) |
| 1 | `defeated` | lying, about 7 px tall, body on rows 24-31 (as EnemyLook DEFEATED); the guard's dimmed lantern beside him |
| 2 | `wind_up` | weapon drawn back over the shoulder, body coiled 1 px: its own silhouette (Art Bible §7). The keeper raises the cosh; the guard keeps the lantern low and raises a short truncheon in the other hand |

One frame each (hold it). Rows 0 and 1 are where they were in the earlier `sable_thug_react` / `sable_watchman_react`
sheets; row 2 is new. **No strike frame is drawn** (the existing strike pose and telegraph VFX carry it).

**M14 additions** (new sheets beside these, which are unchanged): the enemies' posture sheets (`look`, `patrol`,
`suspicious`, `alert`, `run`, `wind_up` in four directions) and Adrian's Blood Veil frames: `M14_FRAME_NOTES.md`.

## Final files

| Name | Sheets (`assets/characters/<name>/`) | Portraits (`assets/portraits/`) | Was (earlier default-brief name) |
|---|---|---|---|
| `sable_quay_guard` | idle, walk, react | none | `sable_watchman` |
| `sable_hold_keeper` | idle, walk, react | none | `sable_thug` |
| `ida` | idle, walk | `portrait_ida` (neutral), `portrait_ida_wary`, `portrait_ida_determined`, `portrait_ida_relieved` | `slice_recruit`, `portrait_slice_recruit` |
| `factor` | idle, walk | `portrait_factor` (courteous), `portrait_factor_calculating`, `portrait_factor_afraid` | `sable_operator`, `portrait_sable_operator` |
| `hanne` | idle, walk | `portrait_hanne` | (new) |
| `bram` | idle, walk | `portrait_bram` | (new) |
| `captive_seamstress` | idle, walk | none | `captive` (same pixels) |
| `captive_dockhand_a`, `captive_dockhand_b`, `captive_sailor`, `captive_older_man` | idle, walk | none | `captive_alt` (dropped: replaced by these four recolours of one male base) |

**Portrait expressions:** the dialogue box shows one `CharacterData.portrait` per character; there is no expression
mechanism yet. The default file (no suffix) is what `portrait` should point at; the suffixed files follow the Art
Bible §11 naming (`portrait_<name>_<expression>.png`) and need an integration decision to be shown. **Since M14** (plan §4D) they are wired through `CharacterData.expressions` and a line's `[#face=…]` tag; the identity pass is in `M14_IDENTITY_NOTES.md`.

**Superseded files:** the earlier default-brief sheets, portraits, maps and frames were deleted on 2026-11-04 (lead), with
their ledger rows, after every reference was moved to the final names.

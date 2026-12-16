# M14 identity pass: the slice NPCs' sheets (plan §4D H2)

All `candidate`, method `ai-pixel-map`, drawn by Claude on 2026-11-11. Sources are the text pixel maps beside each sheet
(`art_source/characters/<name>/<name>_<kind>.txt`), written by `drawing_aid_identity/write_all.py` (Python; the M13
engine in the ignored `reports/m13/characters/` is reused read-only, as `drawing_aid_m14/` does) and rendered and checked by
`drawing_aid_identity/render_all.ps1` (`render_pixel_map.gd`, then `check_asset.gd --size=32x32 --baseline=31`, all rules).
The earlier idle and walk files are archived in `R:\repos\bas-archive\m14-identity-replaced\`.

## Sheets per character (`assets/characters/<name>/`; SpriteFrames `actors/npcs/<name>_frames.tres`)

| Sheet | Cells | Rows | Frames per row | Speed | Loop | Animation names |
|---|---|---|---|---|---|---|
| `<name>_idle.png` | 32x32 | down, up, right | 4 | 6 fps | yes | `idle_<row>` |
| `<name>_walk.png` | 32x32 | down, up, right | 6 | 10 fps | yes | `walk_<row>` |
| `<name>_gesture.png` | 32x32 | down, up, right | 5 (the Factor 6) | 8 fps | no (holds the last frame) | `gesture_<row>` |
| `<name>_startle.png` | 32x32 | down, up, right | 3 | 10 fps | no | `startle_<row>` |

- Left is `right` mirrored at run time (ActorFrames). Feet on row 31 in every frame.
- **Gesture:** frame 0 is the rest pose, the last frame returns to it, so `Npc` can go back to idle without a jump.
- **Startle:** frame 0 the jolt (the body 1 px up, a hand or both flung out), frame 1 the recoil (a hand to the chest, the head
  drawn in), frame 2 settling. It reads differently from the idle in every row (`tests/m14/identity_frames_test.gd`).
- Idle and walk keep the M13 frame meanings (idle 2-3 the upper body sinks 1 px; walk 0 and 3 the bob). The characterful
  idles add one small motion on frames 2-3 (the Factor's glint and chain, Ida's glance, Hanne's needle, Bram's cap).

## Pass 2: build and height (the lead's review)

Applied by `idkit.reshape` to every frame of every sheet, so idle, walk, gesture and startle stay coherent: the Factor's
head, shoulders and chest narrowed 1 px each side (front and back) and the skirt widened in two steps to a 21 px hem;
Bram 4 leg rows out and the arms 1 px broader each side, the shoulders hunched round the head; Ida 2 skirt rows and a
shawl row out; Hanne a skirt row and an apron row out, 1 px broader each side, the head forward and down in profile.
Heights: the Factor 31 px, Adrian 30, Hanne 28, Ida 26 (plus the pencil), Bram 25. Frames stay 32x32: `Npc` fixes
`offset = -Vector2(16, 32)` (`actors/npcs/npc.gd`), so nothing can be taller than the canvas without changing it.
Pass 1 is archived in `R:\repos\bas-archive\m14-identity-pass1\`.

## Silhouettes

| Character | Signature | Gesture |
|---|---|---|
| The Factor | narrow, bell-skirted frock coat; hands clasped behind his back (never swung); craned forward in profile; spectacle glint | the pocket watch: drawn, read, snapped shut |
| Ida | arms folded tight; a pencil through her bun; a loose lock | tucks the lock behind her ear |
| Hanne | a mended net over her left shoulder, to the knee | the scold with the net needle |
| Bram | top-heavy: shoulders 4 px broader, head sunk between them; the cap wrung in his hands | wrings the cap, looks up |
| Lamplighter | the lighting pole, taller than he is, brass hook | reaches it up to a lamp |
| Fishwife | a wicker creel wider than her shoulders | a hand to her mouth, crying her wares |
| Dockhand (off shift) | a sack on his shoulder | hitches it up |
| Second dockhand | a stocking cap flopping to one side, a smoking pipe | a puff |
| Seamstress (captive) | the hooded shawl and a bundle of cloth under her arm | draws it tight |
| Dockhand (captive) | a grey blanket round his shoulders | pulls it closer |
| Second dockhand (captive) | bare-headed, a pale spade beard broader than his face | rubs his beard |
| Sailor (captive) | a flat round cap with ribbons | touches the cap |
| Older man (captive) | a stoop and a 2 px crooked stick held out from his body | a hand to the small of his back |

## Portraits (`assets/portraits/`, 64x64; `drawing_aid_identity/portraits_identity.py`)

New: `portrait_factor_angry`, `_startled`, `_grim`; `portrait_hanne_grim`, `_warm` (a broad laugh; her base is already a
gentle smile), `_afraid`; `portrait_bram_afraid`, `_warm`, `_angry`, `_grim`, `_startled`; `portrait_ida_sly`, `_afraid`.
Pass 2 redrew all of them in bold shapes (2 px brows, eye whites or slits, clear mouth shapes, no stray pixels). Wired in `content/characters/char_slice_*.tres` `expressions`.

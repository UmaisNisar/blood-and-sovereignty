# M14 environment kit: index for the world builder

Environment art for M14 (plan `.claude/plans/m14-ux-redesign.md` E11; the owner's R7, R14-R17). Status
**candidate**, not approved (`assets/ASSET_LICENSES.md`, `assets/PROVENANCE.md`, "M14 environment (candidate)").
Method `ai-pixel-map`, the M3 method: text pixel maps rendered by `tools/art/render_pixel_map.gd`. The maps are the
source; to change art, edit the map (or the drawing aid in the ignored `reports/m14_env/`), re-render, then update
the hashes in `assets/PROVENANCE.md`. Nothing here changes an M3 or M13 file; the kit is drawn to join them.

| Atlas | Source map | Cell | Columns | Count |
|---|---|---|---|---|
| `assets/environment/slice_facade_tiles.png` (128x112) | `art_source/environment/slice_facade_tiles.txt` | 16x16 | 8 | 56 |
| `assets/props/slice_facade_props.png` (160x96) | `art_source/props/slice_facade_props.txt` | 32x48 | **5** | 10 |
| `assets/props/slice_quay_props.png` (288x48) | `art_source/props/slice_quay_props.txt` | 32x48 | **9** | 9 |
| `assets/props/slice_quay_large_props.png` (192x128) | `art_source/props/slice_quay_large_props.txt` | 64x64 | **3** | 6 |
| `assets/props/slice_fireplace_anim.png` (384x64) | `art_source/props/slice_fireplace_anim.txt` | 64x64 | 6 | 6 frames |
| `assets/props/slice_fireplace_flames.png` (144x16) | `art_source/props/slice_fireplace_flames.txt` | 24x16 | 6 | 6 frames |

Previews: `art_source/environment/previews/m14_contact_sheet_4x.png` (every cell labelled) and
`m14_mock_quay_row_2x.png` / `_grey.png` (a quay row, the hatch's two states and the fireplace, under the M13
mocks' approximate lighting). **The mock is a review aid, not a layout and not the game renderer.**

## Conventions (as M3 and M13)

- 1x pixels, master palette only, light from the top left. Tiles have no outline; freestanding props have a 1 px
  outline (Wood 1 on wood, Night 1 on iron, Stone 1 on stone). Doors have **no dark outline**: their pale frame is
  their edge (Art Bible §4.2, the M3 door finding). The exception is the mission's door, whose dark case is the
  edge on pale render.
- **Props are bottom-centred**, feet on the cell's last row (47 or 63). Draw at `feet - Vector2(cell.x / 2,
  cell.y)`. A door's feet are its threshold: put them on the plinth line (the docks' `y 112`), like M3's door.
- **Wall-mounted pieces** (`sign_*`, `window_box`, `shutters_open`) don't stand on the last row. Place them by
  their drawn bounds against the wall (`check_asset --baseline=47` reports exactly these five, by design).
- **Overlay tiles** (marked "overlay" in the index) are transparent around their shape and go on a layer **above**
  the tile they sit on. The docks builder has `_ground`, `_detail`, `_walls` and `_overhead`; the kit needs two more:
  - a `facade` layer above `_walls` (below the sorted props) for wall overlays;
  - a `roof_detail` layer above `_overhead` for roof overlays.

  The alternative is a `Sprite2D` per overlay piece. Which to use is W's call.
- **Emissive pixels:** only lit glass, flames and embers use Candle 4-6, so `world/props/prop_glow.gdshader` keeps
  exactly those bright under the night tint. Brass, painted emblems and terracotta use Candle 1-3 and light
  normally. Lit pieces:
  - the lit windows: `window_lit_*`, `window_small_lit`, `dormer_lit`, the stepped gable's loft window and the plain
    gable's window;
  - every door's fanlight or glazing, except `door_plain` and `door_side_sable`;
  - the shopfront's windows and door;
  - the fish stall's lantern and the display's lit lantern;
  - the fireplace.

  A lit piece wants a light (the `window_glow` preset: `#FFB050` at 0.4, about 38 px), or it reads as painted.
- **Sign lettering** is real English ("SHIP CHANDLER", "MISSION") in a 5-row pixel font, so the player can name the
  buildings at a glance. The Anchor's sign is an emblem, with no word on it. Localisation would need new maps.

## The facade grammar: stacking a building

The docks today have 7 front rows: roof, roof, cornice, wall x3, plinth (`build_slice_docks.gd` `ROWS`). The kit
works in that, but the mock uses **one more wall row** (roof x2, wall x5 with the eaves shadow on the first,
plinth). That gives each house a real upper storey: tall windows over a 3-row ground floor. Recommendation only;
the layout is W's.

Top to bottom, per building:
1. **Roof** (2 rows, `_overhead`): `slate_a/b` (cold, most houses) or `pantile_a/b` (warm, the Anchor).
   - Overlays: `roof_ridge` on the top row and `roof_eaves` on the bottom row.
   - On the roof: `chimney_top` (plus `chimney_stack` for a taller stack) and `dormer_lit/dark`. Draw dormers and
     chimneys after the eaves.
   - `parapet_l/r` where two roofs meet: a brick firewall through the roofline.
2. **Gables** instead of a plain roof band, over 3 columns x 2 rows of roof: `gable_step_*` (brick, the Anchor) or
   `gable_plain_*` (render or boards, the mission).
   - They are overlays: **paint roof tiles behind them.** In the mock, a gable with nothing behind it read as a dark
     jumble.
   - Leave `roof_eaves` and `eaves_shadow` off the gable's columns: the wall rises straight into the gable.
3. **Wall** (`_walls`), one material per building:
   - M3 `masonry_a/b` (the chandler's);
   - M3 `brick_a/b` (the Anchor, the warehouse);
   - `render_a/b` (the mission): pale lime render, which reads as a welcoming beacon;
   - `boards_a/b`: painted board-and-batten, for a small house or shed.

   Overlays (on `facade`):
   - `eaves_shadow` on the first wall row under a roof;
   - `cornice_stone` (masonry, render) or M13 `brick_cornice` (warehouse);
   - `string_course` (stone) or `brick_band` (brick) between storeys;
   - `quoin_l/r` up a building's corners, so neighbours read as separate buildings;
   - `drainpipe_head`, `drainpipe` and `drainpipe_shoe`: a full-height pipe at a building's edge also separates it;
   - `wall_anchors` on brick or render gables and fronts.
4. **Windows** (overlays): `window_lit_t/b`, `window_dark_t/b` or `window_shut_t/b` (1x2, a tall sash with lintel,
   keystone and sill), or `window_small_lit/dark` (1x1, upper or attic). Optional props: `window_box` under a lit
   window; `shutters_open` around one (its cell 8 px left of the window tile, its top on the window tile's top).
5. **Plinth** (the ground row): M3 `masonry_base`, M13 `brick_plinth`, `render_plinth` (a tarred base band) or
   `boards_plinth` (a stone sill). Add the `damp_moss` overlay here and there.
6. **Entrance** (props on the plinth line):
   - one of the framed doors (leaf rects below), with a hanging sign beside it;
   - `step_l`/`step_r` (ground tiles on the M3 flagstone) on the first quay row under a 32 px door;
   - `cellar_flap` in front of the tavern; `coal_plate` anywhere on flagstones.

The buildings named in the slice, as composed in the mock:
- **The chandler's** (Adrian's room upstairs): masonry, slate, lit upper windows (his lamp). Its front:
  - `shopfront_chandler` (64 wide, "SHIP CHANDLER");
  - `chandler_display` under a two-piece `awning_l`/`awning_r`, with `sign_chandler` above;
  - the way up to the HQ: `door_plain` beside the shop, or the shopfront's own door (the lead's choice).
- **The Anchor:** brick, `gable_step_*`, `brick_band`, `door_tavern` (lit fanlight), `sign_anchor` and `cellar_flap`;
  a lower pantiled bay beside it.
- **The seamen's mission:** render, `gable_plain_*`, `string_course`, `door_mission` with `sign_mission` over it,
  symmetric lit windows with window boxes, and its bench (the save point) in front.
- **The Sable warehouse:** brick up to the parapet, with no roof seen, so it reads as bigger and harder than the
  houses. Its front:
  - `cargo_doorway_sable` (64 wide), with Sable's charcoal-and-pewter board over the arch;
  - `door_side_sable`, with Sable's plate beside it;
  - dark windows, the M13 loading hatch and hoist above the doorway, and M13 wall lanterns either side.

**Door leaves** (cell coordinates; the rest of each prop is frame), for a `Door`'s shape or prompt:

| Prop | Leaf rect (x, y, w, h) |
|---|---|
| `door_shop` | (10, 20, 12, 27) |
| `door_tavern` | (8, 18, 16, 29) |
| `door_mission` | (10, 20, 12, 27) |
| `door_plain` | (11, 19, 10, 28) |
| `door_side_sable` | (10, 12, 12, 35) |
| `shopfront_chandler` (64x64) | the door: (29, 21, 6, 41) |
| `cargo_doorway_sable` (64x64) | the leaves: (12, 13, 40, 50); the wicket door: (37, 33, 11, 29) |

## Street furniture: what each implies (for W)

Each prop has a reason to be where it is; put it where that reason is.

| Prop | Where it belongs, and why |
|---|---|
| `mooring_post`, `mooring_post_rope` | On the last quay row at the edge, where a boat is tied. The rope runs south toward the water, so put it opposite a moored boat. The M13 iron bollards do the same job; mix the two |
| `pallet_sacks`, `pallet_crates` | Beside the warehouse's loading doorway and under the crane, never in the open quay; their long side faces the doorway they came out of. Each is 28 px wide: one hook's load, narrower than a 32 px door |
| `cargo_sling` | Barrels netted on a pallet, the sling's ring on top: directly under the crane's hook (the M13 `crane`'s hook hangs about 29 px right of its feet) |
| `pump`, `trough` | Against a house front beside a door, never in a path; the trough's long side along the wall. A public pump belongs between houses (in the mock, at the boarded house) |
| `fish_stall` | Near the boats or the pier, where the catch comes off, facing the quay. The M13 `net_rack` and `net_pile` belong beside it |
| `dray_cart` | Outside the Anchor, next to its `cellar_flap` (barrels for the cellar), pointing along the quay. Its shafts rest on the ground (no horse). Never in a doorway |
| `chandler_display` | Against the chandler's front, beside its shop window. This is where the anchor belongs: the M13 free-standing `anchor` on the open quay should go, or move here or onto a boat |
| `canal_hatch_closed`, `canal_hatch_open` | See "The canal hatch" below |
| M13 `handcart`, `crate_stack`, `barrel_side` | By the warehouse or the cart, in groups, never alone mid-quay |

Keep the quay's middle clear as the walking street. Clutter goes in clusters against walls, by the cargo doorway
and along the edge (Art Bible §6).

## The canal hatch (R16)

`canal_hatch_closed` and `canal_hatch_open` share an identical granite kerb: drawn bounds (2, 28, 28, 20), feet on
row 47. Swapping them never moves it.
- **Closed:**
  - what it shows: an iron grating, a hinge bar to the north, a ring handle to the south, and **the top rungs of an
    iron ladder visible through the bars**;
  - it is flat, so it belongs in the floor-props layer (`FLAT_PROPS`), under Adrian.
- **Open:**
  - what it shows: the lid stands up behind the opening, its underside toward the camera; the shaft shows the ladder
    going down into the dark, with a glint of water at the bottom;
  - the lid is upright, so sort the open state like a normal prop, by its feet.
- **Placement:** on the last quay row, directly above the M13 `quay_ladder` tile (`build_slice_docks.gd`
  `LADDER_COLUMN`), so the ladder in the quay face continues the one in the shaft.
- **Interaction and collision:** the prompt and the interaction go on the hatch's kerb rect, not on the ladder or the
  edge. A collider for the open hole is the kerb's inside, (4, 30, 24, 16).
- **Readability:** the pale kerb against the cobbles is its edge; in the greyscale mock it reads. A small light near
  it, or the warm puddle tile, helps it at night (W's decision).

## The fireplace (R7)

`slice_fireplace_anim.png` is 6 frames of 64x64 in one row, looping at about **10 fps** (Art Bible §7: 8-12). Feet on
row 63; drawn bounds (1, 0, 62, 64). Every frame has the same body; only the flames, the embers, the glow on the
firebrick and two sparks change.
- **What it is:**
  - a brick chimney breast to the top of the cell, which runs up the HQ's 3-row wall to the cap;
  - a timber mantel with a carriage clock, two lit candlesticks and a jar;
  - a stone surround with a keystone, an iron grate with logs;
  - a stone hearth slab with a brass fender, and fire irons.
- **Placement:** against the HQ's back wall, its feet on the floor just below the wainscot, like the stove's
  (`build_demo_hq.gd` `STOVE`, feet `y 62`); its top then meets the room's top edge. It replaces the M13 static
  `fireplace` (`slice_large_props` 4), which is now unused.
- **Build it as two sprites:** an `AnimatedSprite2D` with the sheet's frames, plus a **second** `AnimatedSprite2D`
  with the same frames and `prop_glow.gdshader`, playing in sync. The flames, embers and candle flames then stay
  bright under the night tint while the stone lights normally.
- **Light:** a `PointLight2D` in the lamp colour `#FFB050`, centred on the firebox at **feet + (0, -18)**:
  - energy about 1.5 (the interior preset's candelabra), radius about 120-150 px;
  - flicker on energy only, 6-8% (Art Bible §8.1).
- M13 `hearth` (interior tile 14) can extend the slab.
- The ambience's fire crackle (agent U) should come from here.

**For W's existing `FireplaceFire`** (`world/props/fireplace_fire.gd`, over the M13 `fireplace` prop):
`slice_fireplace_flames.png` is the same fire as 6 frames of 24x16, cut to that component's contract.
- Use: a `SpriteFrames` animation "default" from the strip, at 10 fps, in `frames`. The component draws it
  bottom-centred on feet + (0, -14), which covers the M13 firebox at cell x 20-43, y 34-49.
- Coverage: the strip is opaque. It repaints the M13 firebox's Night 1 and its soot rows (cell rows 35, 38, 41, 44,
  47), so the M13 still flames under it are hidden; the M13 still flames below row 49 stay (they read as the fire's
  base).
- Checked in the real renderer with the component's unshaded material: no visible seam at the strip's edge.

So the two choices are the M13 fireplace with this strip, or the new `slice_fireplace_anim` (brick breast, a fire
twice as wide). Both were captured in the real renderer (see the report).

## The "black mat" (R14): not identified yet

No message from W or the lead identified it during this work. The M13 captures (`reports/m13/world/`) show two
candidates:
1. **The HQ's facility slot mark.** `build_demo_hq.gd` `_slot()` draws `SLOT_MARK`, a flat 40x14 Stone polygon on
   the floor: the dark rectangle right of the rug in `hq_slice_2x.png`. It is greybox and building-related (the slot
   where the Map room is built). **`build_site` (`slice_quay_large_props` 5) is drawn for it:**
   - what it shows: a dashed chalk outline about 44x16 on the boards, stacked planks, two folded trestles, a rolled
     chart and a tool box, so it says "something will be set up here";
   - placement: in the floor-props layer except the trestles, so sort it by its feet; its feet on the slot's front
     edge (`SLOT_FEET`).
2. **The Anchor's brick front on the stone row** (`docks_west_2x.png`, columns 12-26). The M3 brick under the night
   tint turns into a near-black flat panel set into the grey masonry. The facade grammar above fixes this: quoins,
   eaves, a gable, lit windows and a framed door.

If W identifies something else, it needs a new piece.

## Index (generated from the maps)

### slice_facade_tiles

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) |
|---|---|---|---|
| 0 | `render_a` | (0, 0) | (0, 0, 16, 16) |
| 1 | `render_b` | (1, 0) | (16, 0, 16, 16) |
| 2 | `boards_a` | (2, 0) | (32, 0, 16, 16) |
| 3 | `boards_b` | (3, 0) | (48, 0, 16, 16) |
| 4 | `render_plinth` | (4, 0) | (64, 0, 16, 16) |
| 5 | `boards_plinth` | (5, 0) | (80, 0, 16, 16) |
| 6 | `slate_a` | (6, 0) | (96, 0, 16, 16) |
| 7 | `slate_b` | (7, 0) | (112, 0, 16, 16) |
| 8 | `pantile_a` | (0, 1) | (0, 16, 16, 16) |
| 9 | `pantile_b` | (1, 1) | (16, 16, 16, 16) |
| 10 | `roof_ridge` (overlay) | (2, 1) | (32, 16, 16, 16) |
| 11 | `roof_eaves` (overlay) | (3, 1) | (48, 16, 16, 16) |
| 12 | `parapet_l` (overlay) | (4, 1) | (64, 16, 16, 16) |
| 13 | `parapet_r` (overlay) | (5, 1) | (80, 16, 16, 16) |
| 14 | `dormer_lit` (overlay) | (6, 1) | (96, 16, 16, 16) |
| 15 | `dormer_dark` (overlay) | (7, 1) | (112, 16, 16, 16) |
| 16 | `chimney_top` (overlay) | (0, 2) | (0, 32, 16, 16) |
| 17 | `chimney_stack` (overlay) | (1, 2) | (16, 32, 16, 16) |
| 18 | `eaves_shadow` (overlay) | (2, 2) | (32, 32, 16, 16) |
| 19 | `cornice_stone` (overlay) | (3, 2) | (48, 32, 16, 16) |
| 20 | `string_course` (overlay) | (4, 2) | (64, 32, 16, 16) |
| 21 | `quoin_l` (overlay) | (5, 2) | (80, 32, 16, 16) |
| 22 | `quoin_r` (overlay) | (6, 2) | (96, 32, 16, 16) |
| 23 | `damp_moss` (overlay) | (7, 2) | (112, 32, 16, 16) |
| 24 | `drainpipe_head` (overlay) | (0, 3) | (0, 48, 16, 16) |
| 25 | `drainpipe` (overlay) | (1, 3) | (16, 48, 16, 16) |
| 26 | `drainpipe_shoe` (overlay) | (2, 3) | (32, 48, 16, 16) |
| 27 | `window_lit_t` (overlay) | (3, 3) | (48, 48, 16, 16) |
| 28 | `window_lit_b` (overlay) | (4, 3) | (64, 48, 16, 16) |
| 29 | `window_dark_t` (overlay) | (5, 3) | (80, 48, 16, 16) |
| 30 | `window_dark_b` (overlay) | (6, 3) | (96, 48, 16, 16) |
| 31 | `window_small_lit` (overlay) | (7, 3) | (112, 48, 16, 16) |
| 32 | `window_small_dark` (overlay) | (0, 4) | (0, 64, 16, 16) |
| 33 | `window_shut_t` (overlay) | (1, 4) | (16, 64, 16, 16) |
| 34 | `window_shut_b` (overlay) | (2, 4) | (32, 64, 16, 16) |
| 35 | `awning_l` (overlay) | (3, 4) | (48, 64, 16, 16) |
| 36 | `awning_m` (overlay) | (4, 4) | (64, 64, 16, 16) |
| 37 | `awning_r` (overlay) | (5, 4) | (80, 64, 16, 16) |
| 38 | `brick_band` (overlay) | (6, 4) | (96, 64, 16, 16) |
| 39 | `wall_anchors` (overlay) | (7, 4) | (112, 64, 16, 16) |
| 40 | `gable_step_tl` (overlay) | (0, 5) | (0, 80, 16, 16) |
| 41 | `gable_step_tm` (overlay) | (1, 5) | (16, 80, 16, 16) |
| 42 | `gable_step_tr` (overlay) | (2, 5) | (32, 80, 16, 16) |
| 43 | `gable_plain_tl` (overlay) | (3, 5) | (48, 80, 16, 16) |
| 44 | `gable_plain_tm` (overlay) | (4, 5) | (64, 80, 16, 16) |
| 45 | `gable_plain_tr` (overlay) | (5, 5) | (80, 80, 16, 16) |
| 46 | `step_l` | (6, 5) | (96, 80, 16, 16) |
| 47 | `step_r` | (7, 5) | (112, 80, 16, 16) |
| 48 | `gable_step_bl` (overlay) | (0, 6) | (0, 96, 16, 16) |
| 49 | `gable_step_bm` (overlay) | (1, 6) | (16, 96, 16, 16) |
| 50 | `gable_step_br` (overlay) | (2, 6) | (32, 96, 16, 16) |
| 51 | `gable_plain_bl` (overlay) | (3, 6) | (48, 96, 16, 16) |
| 52 | `gable_plain_bm` (overlay) | (4, 6) | (64, 96, 16, 16) |
| 53 | `gable_plain_br` (overlay) | (5, 6) | (80, 96, 16, 16) |
| 54 | `cellar_flap` | (6, 6) | (96, 96, 16, 16) |
| 55 | `coal_plate` | (7, 6) | (112, 96, 16, 16) |

### slice_facade_props

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) | Drawn bounds in the cell (x, y, w, h) |
|---|---|---|---|---|
| 0 | `door_shop` | (0, 0) | (0, 0, 32, 48) | (4, 8, 24, 40) |
| 1 | `door_tavern` | (1, 0) | (32, 0, 32, 48) | (3, 4, 26, 44) |
| 2 | `door_mission` | (2, 0) | (64, 0, 32, 48) | (4, 4, 24, 44) |
| 3 | `door_plain` | (3, 0) | (96, 0, 32, 48) | (6, 9, 20, 39) |
| 4 | `door_side_sable` | (4, 0) | (128, 0, 32, 48) | (6, 8, 25, 40) |
| 5 | `sign_anchor` | (0, 1) | (0, 48, 32, 48) | (0, 5, 30, 27) |
| 6 | `sign_chandler` | (1, 1) | (32, 48, 32, 48) | (0, 5, 30, 27) |
| 7 | `sign_mission` | (2, 1) | (64, 48, 32, 48) | (0, 19, 32, 11) |
| 8 | `window_box` | (3, 1) | (96, 48, 32, 48) | (8, 28, 16, 15) |
| 9 | `shutters_open` | (4, 1) | (128, 48, 32, 48) | (2, 5, 28, 22) |

### slice_quay_props

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) | Drawn bounds in the cell (x, y, w, h) |
|---|---|---|---|---|
| 0 | `mooring_post` | (0, 0) | (0, 0, 32, 48) | (11, 21, 10, 27) |
| 1 | `mooring_post_rope` | (1, 0) | (32, 0, 32, 48) | (8, 21, 22, 27) |
| 2 | `pallet_sacks` | (2, 0) | (64, 0, 32, 48) | (1, 18, 30, 30) |
| 3 | `pallet_crates` | (3, 0) | (96, 0, 32, 48) | (1, 14, 30, 34) |
| 4 | `cargo_sling` | (4, 0) | (128, 0, 32, 48) | (1, 6, 31, 42) |
| 5 | `pump` | (5, 0) | (160, 0, 32, 48) | (6, 4, 23, 44) |
| 6 | `trough` | (6, 0) | (192, 0, 32, 48) | (2, 27, 28, 21) |
| 7 | `canal_hatch_closed` | (7, 0) | (224, 0, 32, 48) | (2, 28, 28, 20) |
| 8 | `canal_hatch_open` | (8, 0) | (256, 0, 32, 48) | (2, 7, 28, 41) |

### slice_quay_large_props

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) | Drawn bounds in the cell (x, y, w, h) |
|---|---|---|---|---|
| 0 | `shopfront_chandler` | (0, 0) | (0, 0, 64, 64) | (0, 4, 64, 60) |
| 1 | `cargo_doorway_sable` | (1, 0) | (64, 0, 64, 64) | (4, 1, 56, 63) |
| 2 | `fish_stall` | (2, 0) | (128, 0, 64, 64) | (2, 6, 60, 58) |
| 3 | `dray_cart` | (0, 1) | (0, 64, 64, 64) | (3, 16, 61, 48) |
| 4 | `chandler_display` | (1, 1) | (64, 64, 64, 64) | (1, 1, 60, 63) |
| 5 | `build_site` | (2, 1) | (128, 64, 64, 64) | (1, 37, 53, 27) |

### slice_fireplace_anim

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) | Drawn bounds in the cell (x, y, w, h) |
|---|---|---|---|---|
| 0 | `fireplace_0` | (0, 0) | (0, 0, 64, 64) | (1, 0, 62, 64) |
| 1 | `fireplace_1` | (1, 0) | (64, 0, 64, 64) | (1, 0, 62, 64) |
| 2 | `fireplace_2` | (2, 0) | (128, 0, 64, 64) | (1, 0, 62, 64) |
| 3 | `fireplace_3` | (3, 0) | (192, 0, 64, 64) | (1, 0, 62, 64) |
| 4 | `fireplace_4` | (4, 0) | (256, 0, 64, 64) | (1, 0, 62, 64) |
| 5 | `fireplace_5` | (5, 0) | (320, 0, 64, 64) | (1, 0, 62, 64) |

### slice_fireplace_flames

Six frames `flames_0`..`flames_5`, each 24x16, in one row: frame *i* at (24*i, 0, 24, 16). Opaque.

## Pass 2 (the lead's request, 2026-11-07): the road, the HQ, the warehouse

Three more atlases, for W's second composition pass (the quay's roadway, the HQ floor and the warehouse floor looked
empty). Same conventions as above. Status `candidate`; ledger rows "M14 environment (candidate)".

| Atlas | Source map | Cell | Columns | Count |
|---|---|---|---|---|
| `assets/environment/slice_pass2_tiles.png` (128x80) | `art_source/environment/slice_pass2_tiles.txt` | 16x16 | 8 | 35 |
| `assets/props/slice_pass2_props.png` (192x96) | `art_source/props/slice_pass2_props.txt` | 32x48 | **6** | 12 |
| `assets/props/slice_pass2_large_props.png` (256x64) | `art_source/props/slice_pass2_large_props.txt` | 64x64 | 4 | 4 |

Previews: `art_source/environment/previews/m14_pass2_contact_sheet_4x.png` and `m14_pass2_mock_2x.png` / `_grey.png`
(a road strip, the HQ room and a warehouse corner; approximate lighting, not a layout).

**Already drawn: reuse these, not new copies.**
- The horse trough: `slice_quay_props` 6 `trough`.
- The parked, loaded cart: `slice_quay_large_props` 3 `dray_cart` (barrels and a sack aboard, shafts down).
- The side table with a teapot: M13 `slice_hq_props` 4 `side_table_tea`.
- M13's `coat_stand` stays a free-standing stand. The new `coat_rack_adrian` is the wall rack with *his* coat.

### The quay road

- **A road strip, top to bottom** (as in the mock):
  - `setts_kerb_n`, then `setts_rut`, then `setts_a`/`setts_b`, then `setts_rut`, then `setts_kerb_s`;
  - the two ruts are 32 px apart, a cart's wheel gauge;
  - the setts are rectangular granite in courses, so the road reads apart from the M3 cobbles and flagstones on
    either side;
  - for a road that stays cobbled, use `cobbles_rut`, a rut on M3 `cobbles_b`, joining the M3 cobbles.
- **Puddles:** `puddle_lamp_a`/`_b` are a 2-frame shimmer pair (animate like M13's lamp-lit water, about 0.7 s a
  frame), placed under or near a lamp.
  - Their reflection uses Candle 3-5.
  - A `TileMapLayer` doesn't use `prop_glow`, so under the night tint they read as dim warm streaks, like M13's
    `water_lamp`. Put them on a glow-material layer if they should shine.
- **Clutter** (overlays on the `_detail` layer): `straw`, `rope_end`, `dropped_cap`, `leaves`, `hay_litter`.
  - Scatter them by the cart, the stalls and the doors, never as a sprinkle across the whole road.
  - All are walkable, so add no collider.
- **The lamplighter's ladder** (`slice_pass2_props` 0):
  - put its feet on an M3 lamp post's feet; its top rests against the pole at cell x 17-23, y 12;
  - his pole leans beside it, and an oil can stands at its foot;
  - one ladder, at one lamp, tells a story (the lamplighter is on his round). Don't repeat it.

### The HQ

| Piece | What it is and where it goes |
|---|---|
| `bed_alcove` (large 0) | A timber pelmet with a green valance and two curtains drawn back and tied with brass; the middle is open. Put the M13 `bed` inside with its feet 1 px above the alcove's feet, so the curtains draw over the bed's sides. The opening is about x 14-49 of the cell. The curtains are Moss green (red is reserved) |
| `stove_nook` (large 1) | A small kitchen corner against the back wall: a tiled splashback, a shelf (jars, plates on edge), pans on hooks, a cast-iron range with a lit firebox slit (emissive), a kettle with steam, a pot, its flue up to the cap. It can stand where the M13 stove stands. A small warm light (energy about 0.5, radius about 50) at the firebox |
| `trunk` (props 1) | A steamer trunk (domed lid, iron bands, brass lock, travel labels). At the bed's foot or by the door |
| `papers_boxes` (props 2) | Archive boxes with labels and tied bundles. By Adrian's desk or the corkboard (paperwork), or in the counting room |
| `coat_rack_adrian` (props 3) | Wall-mounted: a peg board with Adrian's long coat (Night 4-6, its collar's Crimson lining), a scarf and a hat. Place it by its drawn bounds beside the quay door, so he takes his coat on the way out |
| `wall_shelves_books` (props 4) | Wall-mounted: two shelves on iron brackets, books, a lit candle (emissive), a jar and a box. On the wainscot above a chair or the desk |
| `window_seat` (props 5) | A rain-streaked window above a cushioned seat with a folded blanket. It stands on the floor against the back wall (feet on row 47) and its window sits on the wall. It can replace the M3 rain window as the room's window |

These make the HQ a home: the bed in its alcove, a kitchen corner, his coat by the door, books, a place to sit at the
window. Keep the middle of the room open around the rug: the player's path is chair, fire, desk.

### The warehouse

**Partitions with thickness.** Two kinds, both two tiles tall like the room's walls:

- **Brick, full height** (the hold | the counting room). Its cap is M3's wall-cap band (Night 2), the same top as
  the room's outer walls, so it reads as one of them.
  - Running east-west:
    - `brick_cap_h` (overlay, the cap's band in the tile's lower half; the floor behind shows above it);
    - `brick_wash_a`/`_b` (face), then `brick_wash_base` (face on its stone footing).
  - Running north-south: `brick_cap_v` (overlay, a 10 px band with its shadow on the floor east of it).
  - The south end of a north-south run: `brick_end_cap`, then `brick_end_face`, then `brick_end_base`. These are 10 px
    wide and show the wall's thickness.
  - The faces are **whitewashed brick**: in the mock, plain M3 brick on a partition disappeared into the brown plank
    floor. Lime-washed interior brick is period-true, and it reads.
- **Plank, a timber partition** (the counting room | the office): its cap is a visible top rail.
  - Running east-west: `plank_cap_h` (overlay), then `plank_face`, then `plank_face_base`.
  - Running north-south: `plank_cap_v` (overlay).
  - Its south end: `plank_end_cap`, then `plank_end_face`, then `plank_end_base`.
- **Corners and tees:** overlay a `_cap_h` and a `_cap_v` in the same cell.
- Colliders follow the cap and face rows (W's).

**Doorways in a plank partition** (32x48, feet on the partition's base line, the cell over the 2-column gap):
- `doorframe_plank_open` (props 6): posts, lintel and threshold, open through the middle (cell x 8-23). For the
  counting room.
- `doorframe_office` (props 7): the same frame with the Factor's door shut in it, its glass lit (someone is in). Swap
  it for the open frame when the story opens the office.

**Aisles** (sizes for runs of cover, all with the Sable stencil on some crates):
- `crate_stack_s` (props 8): one crate and a small box.
- `crate_stack_m` (props 9): three crates.
- `crate_stack_l` (large 2): six crates, three high, lashed.
- `bale_stack_m` (props 10): three straw bales.
- `bale_stack_l` (large 3): six bales.

Line them into aisles with a clear lane between, against the racks and walls; never a lone crate mid-floor.

**Floor marks** (overlays on the planks, `_detail`; all walkable):
- `scuff_a`/`_b`: drag scratches and worn patches, along the aisles and from the cargo door;
- `oil_stain`: where the cart stands;
- `sawdust`: around the open crate;
- `hay_litter`: around the bales;
- the loading bay's chalk: `chalk_line` (a staging line), `chalk_corner` and `chalk_tally` (tally marks and an
  arrow toward the door). Chalk is the period mark; no painted hazard stripes, which would be anachronistic.

**The hanging lamp** (props 11):
- An iron shade over a lit globe on a chain from the beams.
- Put it on an **overhead** layer, placed by its drawn bounds; it has no feet.
- Its light (lamp colour `#FFB050`, energy about 1.0, radius about 100) goes about 6 px below the globe, at cell
  (16, 29).
- One over each aisle and the bay replaces the M13 `lantern_post`s where posts would block a lane.

### Pass 2 index (generated from the maps)

#### slice_pass2_tiles

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) |
|---|---|---|---|
| 0 | `setts_a` | (0, 0) | (0, 0, 16, 16) |
| 1 | `setts_b` | (1, 0) | (16, 0, 16, 16) |
| 2 | `setts_rut` | (2, 0) | (32, 0, 16, 16) |
| 3 | `cobbles_rut` | (3, 0) | (48, 0, 16, 16) |
| 4 | `setts_kerb_n` | (4, 0) | (64, 0, 16, 16) |
| 5 | `setts_kerb_s` | (5, 0) | (80, 0, 16, 16) |
| 6 | `puddle_lamp_a` (overlay) | (6, 0) | (96, 0, 16, 16) |
| 7 | `puddle_lamp_b` (overlay) | (7, 0) | (112, 0, 16, 16) |
| 8 | `straw` (overlay) | (0, 1) | (0, 16, 16, 16) |
| 9 | `rope_end` (overlay) | (1, 1) | (16, 16, 16, 16) |
| 10 | `dropped_cap` (overlay) | (2, 1) | (32, 16, 16, 16) |
| 11 | `leaves` (overlay) | (3, 1) | (48, 16, 16, 16) |
| 12 | `scuff_a` (overlay) | (4, 1) | (64, 16, 16, 16) |
| 13 | `scuff_b` (overlay) | (5, 1) | (80, 16, 16, 16) |
| 14 | `oil_stain` (overlay) | (6, 1) | (96, 16, 16, 16) |
| 15 | `sawdust` (overlay) | (7, 1) | (112, 16, 16, 16) |
| 16 | `chalk_line` (overlay) | (0, 2) | (0, 32, 16, 16) |
| 17 | `chalk_corner` (overlay) | (1, 2) | (16, 32, 16, 16) |
| 18 | `chalk_tally` (overlay) | (2, 2) | (32, 32, 16, 16) |
| 19 | `brick_cap_h` (overlay) | (3, 2) | (48, 32, 16, 16) |
| 20 | `brick_cap_v` (overlay) | (4, 2) | (64, 32, 16, 16) |
| 21 | `brick_end_cap` (overlay) | (5, 2) | (80, 32, 16, 16) |
| 22 | `brick_end_face` (overlay) | (6, 2) | (96, 32, 16, 16) |
| 23 | `brick_end_base` (overlay) | (7, 2) | (112, 32, 16, 16) |
| 24 | `brick_wash_a` | (0, 3) | (0, 48, 16, 16) |
| 25 | `brick_wash_b` | (1, 3) | (16, 48, 16, 16) |
| 26 | `brick_wash_base` | (2, 3) | (32, 48, 16, 16) |
| 27 | `plank_cap_h` (overlay) | (3, 3) | (48, 48, 16, 16) |
| 28 | `plank_face` | (4, 3) | (64, 48, 16, 16) |
| 29 | `plank_face_base` | (5, 3) | (80, 48, 16, 16) |
| 30 | `plank_cap_v` (overlay) | (6, 3) | (96, 48, 16, 16) |
| 31 | `plank_end_cap` (overlay) | (7, 3) | (112, 48, 16, 16) |
| 32 | `plank_end_face` (overlay) | (0, 4) | (0, 64, 16, 16) |
| 33 | `plank_end_base` (overlay) | (1, 4) | (16, 64, 16, 16) |
| 34 | `hay_litter` (overlay) | (2, 4) | (32, 64, 16, 16) |

#### slice_pass2_props

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) | Drawn bounds in the cell (x, y, w, h) |
|---|---|---|---|---|
| 0 | `lamplighter_ladder` | (0, 0) | (0, 0, 32, 48) | (2, 4, 30, 44) |
| 1 | `trunk` | (1, 0) | (32, 0, 32, 48) | (3, 28, 26, 20) |
| 2 | `papers_boxes` | (2, 0) | (64, 0, 32, 48) | (2, 18, 28, 30) |
| 3 | `coat_rack_adrian` | (3, 0) | (96, 0, 32, 48) | (1, 5, 30, 39) |
| 4 | `wall_shelves_books` | (4, 0) | (128, 0, 32, 48) | (1, 9, 30, 31) |
| 5 | `window_seat` | (5, 0) | (160, 0, 32, 48) | (2, 4, 28, 44) |
| 6 | `doorframe_plank_open` | (0, 1) | (0, 48, 32, 48) | (3, 3, 26, 45) |
| 7 | `doorframe_office` | (1, 1) | (32, 48, 32, 48) | (3, 3, 26, 45) |
| 8 | `crate_stack_s` | (2, 1) | (64, 48, 32, 48) | (4, 30, 26, 18) |
| 9 | `crate_stack_m` | (3, 1) | (96, 48, 32, 48) | (1, 15, 30, 33) |
| 10 | `bale_stack_m` | (4, 1) | (128, 48, 32, 48) | (1, 25, 31, 23) |
| 11 | `hanging_lamp` | (5, 1) | (160, 48, 32, 48) | (5, 0, 23, 29) |

#### slice_pass2_large_props

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) | Drawn bounds in the cell (x, y, w, h) |
|---|---|---|---|---|
| 0 | `bed_alcove` | (0, 0) | (0, 0, 64, 64) | (1, 1, 62, 63) |
| 1 | `stove_nook` | (1, 0) | (64, 0, 64, 64) | (3, 0, 58, 64) |
| 2 | `crate_stack_l` | (2, 0) | (128, 0, 64, 64) | (5, 15, 54, 49) |
| 3 | `bale_stack_l` | (3, 0) | (192, 0, 64, 64) | (2, 27, 62, 37) |

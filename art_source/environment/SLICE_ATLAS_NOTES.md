# M13 slice atlases: index for the world builder

Environment art for the vertical slice (Roadmap M13: one night in the Lowtown Docks). Status **candidate**,
not approved: the owner reviews it at M14 (`assets/ASSET_LICENSES.md`, `assets/PROVENANCE.md`, "M13
environment (candidate)"). Method `ai-pixel-map`, the M3 method: text pixel maps rendered by
`tools/art/render_pixel_map.gd`. The maps are the source; to change art, edit the map and re-render, then
update the hashes in `assets/PROVENANCE.md`.

| Atlas | Source map | Cell | Columns | Count |
|---|---|---|---|---|
| `assets/environment/slice_docks_tiles.png` (128x64) | `art_source/environment/slice_docks_tiles.txt` | 16x16 | 8 | 27 |
| `assets/environment/slice_interior_tiles.png` (80x48) | `art_source/environment/slice_interior_tiles.txt` | 16x16 | **5** | 15 |
| `assets/props/slice_docks_props.png` (256x144) | `art_source/props/slice_docks_props.txt` | 32x48 | **8** | 17 |
| `assets/props/slice_warehouse_props.png` (256x96) | `art_source/props/slice_warehouse_props.txt` | 32x48 | **8** | 16 |
| `assets/props/slice_hq_props.png` (256x96) | `art_source/props/slice_hq_props.txt` | 32x48 | **8** | 14 |
| `assets/props/slice_large_props.png` (256x128) | `art_source/props/slice_large_props.txt` | **64x64** | 4 | 8 |

Previews: `art_source/environment/previews/slice_contact_sheet_4x.png` (every atlas at 4x, labelled with
index and name, next to the M3 atlases) and `slice_mock_rooms_2x.png` / `_grey.png`. The mock rooms are a
review aid under approximate lighting, **not layouts and not the game renderer**.

## Conventions (same as M3 unless marked)

- 1x pixels, master palette only, light from the top left, no outline on tiles, 1 px outline on props
  (Wood 1 on wood, Night 1 on iron).
- **Props are bottom-centred**: the feet (ground contact) are on the cell's last row (row 47 of a 32x48 cell,
  row 63 of a 64x64 cell); a few large props end one row higher (row 62), as their drawn bounds show. Draw a prop at `feet - Vector2(cell.x / 2, cell.y)`, as `Prop._draw_rect()` does.
  The "drawn bounds" column gives the opaque box inside the cell, for footprints and placement.
- **Wall-mounted props** (`wall_lantern`, `hoist`, `tally_board`, `painting`, `corkboard`, `wall_sconce`, `stove`'s flue) do
  not stand on row 47. Place them by their drawn bounds against the wall, as M4 places the M3 windows.
- **Flat props** (`straw_bedding`, `ledger`, `rope_coil`, `net_pile`, `drag_marks`, `books_pile` if on the floor) belong in
  the floor-props layer under the actors, like M3's letter and notebook (`FLAT_PROPS`).
- **Emissive pixels:** only flames, lit glass and embers use Candle 4-6, so `world/props/prop_glow.gdshader`
  keeps exactly those bright under the night tint. Brass, straw and leather use Candle 1-3 and stay lit
  normally. Props with glowing pixels: `wall_lantern`, `lantern_floor`, `lantern_post`, `clerk_desk` (oil
  lamp), `stove`, `bookcase_low`, `candle_stand`, `side_table_tea`, `wall_sconce`, `books_pile`,
  `boat_moored` (lantern), `fireplace`, `map_table` (candle), `watch_box` (lamp). Each wants a matching `PointLight2D`
  (lamp colour `#FFB050`, Art Bible §11.2).
- `Prop` (`world/props/prop.gd`) is bound to the M3 atlas (`ATLAS`, `CELL` 32x48, `COLUMNS` 7). These atlases
  use 8 columns (props) and 64x64 cells (large), so the builder needs its own atlas, cell and column values.
  That is a code decision for the lead; no game code was changed here.

## Reused from M3 (approved, unchanged): use these instead of redrawing

- **`street_tiles.png`:** quay surface `cobbles_a/b/c` (0-2), `flagstone_a/b` (3-4), `kerb` (5), stone
  fronts `masonry_*` (6-9), **warehouse brick `brick_a/b` (10-11)**, `roof_a/b` (12-13), **water
  `water_a`/`water_b` (14-15, the 2-frame animation the M4 builder sets up)**, and **`canal_edge` (16), the
  plain quay edge to water**. The new quay tiles are drawn to join it.
- **`interior_tiles.png`:** `boards_a/b` (HQ floor), `wallpaper`, `wainscot`, `wall_cap` (both interiors), the
  navy `rug_*`.
- **`props.png`:** `lamp_post` (the docks gas lamp), `crate`, `barrel`, `door`, `window_lit` /
  `window_dark` / `window_rain` (warehouse windows), `bookshelf`, `desk` (the HQ writing desk),
  `candelabra`, `chair`, `clue_letter`, `clue_notebook`.

## How the pieces fit

**Docks tiles.**
- `water_lamp_a`/`water_lamp_b` (2, 3) are a **2-frame animation pair over M3 water** (same 0.7 s per frame as
  M4 water). Place them in the water column under a lamp post or lit window near the edge.
- `cobbles_puddle` / `cobbles_puddle_warm` are M3 cobbles with a puddle (navy sky / a lamp's reflection);
  place the warm one under lamps.
- **Quay edges** join M3 `canal_edge` (water to the south):
  - `quay_ladder` and `quay_steps` replace one `canal_edge` in a run;
  - `quay_edge_w` / `quay_edge_e` are the coping with water to the west / east (the side face is not visible
    in 3/4);
  - `quay_corner_sw` / `quay_corner_se` close a quay or jetty that juts into water: corner below the
    side-edge column, `canal_edge` between them.
  - Collision (lead): the coping strip is walkable, the water is not, like `canal_edge`'s `lower` collider.
- **Pier** (a 3x2 block in the atlas, cols 0-2, rows 2-3): `pier_edge_l | pier_deck | pier_edge_r`, repeated
  south for length, then `pier_end_l | pier_end | pier_end_r` (deck, end beam, pilings in water). Its first
  row replaces `canal_edge` where it meets the quay. A 1-tile pier is `pier_deck` + `pier_end`.
- **Warehouse front**, top to bottom:
  - M3 `roof`, then `brick_cornice`, then M3 `brick_a/b`, then `brick_plinth` on the ground row;
  - `cargo_door_tl/tr/bl/br` is a **2x2 door** (atlas cols 6-7, rows 0-1) with the threshold on its bottom
    row;
  - `hatch_top`/`hatch_bottom` is a **1x2 upper-storey loading hatch** (col 5, rows 0-1). The `hoist` prop
    goes above it.
- `railing` has a transparent background: put it on a layer **above** the quay coping tiles. It reads as
  the iron rail along the edge.
- `drain` (a grate in M3 cobbles) and `gutter` (a horizontal stone channel) are ground detail. Both are
  walkable.

**Interior tiles.** `rug_*` is a **3x3 nine-patch** (cols 0-2, rows 0-2): corners, edges, and a centre whose
diamond tiles into a lattice when repeated. `planks_a/b/c` are the worn warehouse floor (cooler and greyer
than the study's M3 boards). `trapdoor` sits in the planks. `wallpaper_warm` is an optional warmer HQ wall
over M3 `wainscot`. `hearth` is a stone floor slab for in front of a fireplace.

**Large props.**
- `holding_pen` is open-topped, built to stand **against a back wall**: back top rail, corner posts, front
  bars with a door and a brass padlock on its right.
  - Captives stand inside, between the wall and the front bars. Sort the pen by its front (feet, row 63) so
    the bars draw over them.
  - `cage_panel` (warehouse props) has the same rail rows and the same 4 px bar spacing. Chain it beside the
    pen, or use it alone, for a longer run of bars.
- `boat_rowing` and `boat_moored` lie on water tiles, bow to the right. Their waterline ripples (Night 4) are
  inside the cell.
- `crane` stands on the quay, with its hook and rope at the jib tip.
- `fireplace` has its own hearth slab and stands against the back wall.
- `map_table` (a city map with two Crimson pins as story marks) can replace the M11 greybox politics-table
  polygons. `settee` faces up toward a fireplace.

## Lead follow-up props (2026-11-04)

Appended at the end of their atlases, so **every earlier index and region is unchanged**.

| Prop | Atlas, index, cell | Cell size | Drawn size | Notes |
|---|---|---|---|---|
| `drag_marks` | `slice_docks_props.png`, 16, (0, 2) | 32x48 | 14x45 | Floor decal for the quay, **no outline**, Night 3-4 and Stone 1 on transparent. The north end (top, the scuffed start) points away from the edge; the streaks run south toward it. Put it in the floor-props layer. Subtle by design on M3 cobbles; the Senses rim comes from its alpha. The docks atlas had no free cell, so it gained a third row (now 256x144) |
| `spilled_ink` | `slice_warehouse_props.png`, 15, (7, 1) | 32x48 | 20x15 | Desk-top scale: a closed Night 4 cloth book with blue-black ink (Night 1) across the cover and running off its edge, and the inkwell on its side. No blood (Q-37). Place it on the desk top (the M3 `desk` or `clerk_desk`), sorted just above the desk |
| `corkboard` | `slice_hq_props.png`, 13, (5, 1) | 32x48 | 28x26 | Wall-mounted operations board: tidy cards, a map scrap, Bone 1 string between pins (brass pins; three Crimson 4 pins mark the linked targets, as story marks) |
| `watch_box` | `slice_large_props.png`, 7, (3, 1) | 64x64 | 46x58 | Draven's town-watch sentry box: Draven olive and iron planking, an iron shield-and-chevron plate (iron in Draven's colours; no Sable charcoal), its own lamp on a bracket (emissive), a roster box on its right side, a stone step. Feet on row 63 |

## Index (generated from the maps)

### slice_docks_tiles

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) |
|---|---|---|---|
| 0 | `cobbles_puddle` | (0, 0) | (0, 0, 16, 16) |
| 1 | `cobbles_puddle_warm` | (1, 0) | (16, 0, 16, 16) |
| 2 | `water_lamp_a` | (2, 0) | (32, 0, 16, 16) |
| 3 | `water_lamp_b` | (3, 0) | (48, 0, 16, 16) |
| 4 | `drain` | (4, 0) | (64, 0, 16, 16) |
| 5 | `hatch_top` | (5, 0) | (80, 0, 16, 16) |
| 6 | `cargo_door_tl` | (6, 0) | (96, 0, 16, 16) |
| 7 | `cargo_door_tr` | (7, 0) | (112, 0, 16, 16) |
| 8 | `quay_ladder` | (0, 1) | (0, 16, 16, 16) |
| 9 | `quay_edge_w` | (1, 1) | (16, 16, 16, 16) |
| 10 | `quay_edge_e` | (2, 1) | (32, 16, 16, 16) |
| 11 | `quay_corner_sw` | (3, 1) | (48, 16, 16, 16) |
| 12 | `quay_corner_se` | (4, 1) | (64, 16, 16, 16) |
| 13 | `hatch_bottom` | (5, 1) | (80, 16, 16, 16) |
| 14 | `cargo_door_bl` | (6, 1) | (96, 16, 16, 16) |
| 15 | `cargo_door_br` | (7, 1) | (112, 16, 16, 16) |
| 16 | `pier_edge_l` | (0, 2) | (0, 32, 16, 16) |
| 17 | `pier_deck` | (1, 2) | (16, 32, 16, 16) |
| 18 | `pier_edge_r` | (2, 2) | (32, 32, 16, 16) |
| 19 | `brick_cornice` | (3, 2) | (48, 32, 16, 16) |
| 20 | `brick_plinth` | (4, 2) | (64, 32, 16, 16) |
| 21 | `railing` | (5, 2) | (80, 32, 16, 16) |
| 22 | `quay_steps` | (6, 2) | (96, 32, 16, 16) |
| 23 | `gutter` | (7, 2) | (112, 32, 16, 16) |
| 24 | `pier_end_l` | (0, 3) | (0, 48, 16, 16) |
| 25 | `pier_end` | (1, 3) | (16, 48, 16, 16) |
| 26 | `pier_end_r` | (2, 3) | (32, 48, 16, 16) |

### slice_interior_tiles

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) |
|---|---|---|---|
| 0 | `rug_tl` | (0, 0) | (0, 0, 16, 16) |
| 1 | `rug_t` | (1, 0) | (16, 0, 16, 16) |
| 2 | `rug_tr` | (2, 0) | (32, 0, 16, 16) |
| 3 | `planks_a` | (3, 0) | (48, 0, 16, 16) |
| 4 | `planks_b` | (4, 0) | (64, 0, 16, 16) |
| 5 | `rug_l` | (0, 1) | (0, 16, 16, 16) |
| 6 | `rug_c` | (1, 1) | (16, 16, 16, 16) |
| 7 | `rug_r` | (2, 1) | (32, 16, 16, 16) |
| 8 | `planks_c` | (3, 1) | (48, 16, 16, 16) |
| 9 | `trapdoor` | (4, 1) | (64, 16, 16, 16) |
| 10 | `rug_bl` | (0, 2) | (0, 32, 16, 16) |
| 11 | `rug_b` | (1, 2) | (16, 32, 16, 16) |
| 12 | `rug_br` | (2, 2) | (32, 32, 16, 16) |
| 13 | `wallpaper_warm` | (3, 2) | (48, 32, 16, 16) |
| 14 | `hearth` | (4, 2) | (64, 32, 16, 16) |

### slice_docks_props

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) | Drawn bounds in the cell (x, y, w, h) |
|---|---|---|---|---|
| 0 | `crate_stack` | (0, 0) | (0, 0, 32, 48) | (1, 19, 30, 29) |
| 1 | `crates_high` | (1, 0) | (32, 0, 32, 48) | (7, 8, 18, 40) |
| 2 | `barrel_side` | (2, 0) | (64, 0, 32, 48) | (5, 35, 23, 13) |
| 3 | `sacks` | (3, 0) | (96, 0, 32, 48) | (2, 28, 29, 20) |
| 4 | `rope_coil` | (4, 0) | (128, 0, 32, 48) | (6, 36, 24, 12) |
| 5 | `bollard` | (5, 0) | (160, 0, 32, 48) | (9, 29, 14, 19) |
| 6 | `bollard_rope` | (6, 0) | (192, 0, 32, 48) | (9, 29, 22, 19) |
| 7 | `wall_lantern` | (7, 0) | (224, 0, 32, 48) | (7, 14, 17, 20) |
| 8 | `hoist` | (0, 1) | (0, 48, 32, 48) | (11, 0, 10, 40) |
| 9 | `notice_board` | (1, 1) | (32, 48, 32, 48) | (2, 9, 28, 39) |
| 10 | `net_rack` | (2, 1) | (64, 48, 32, 48) | (2, 11, 28, 37) |
| 11 | `net_pile` | (3, 1) | (96, 48, 32, 48) | (4, 35, 25, 13) |
| 12 | `fish_boxes` | (4, 1) | (128, 48, 32, 48) | (3, 27, 26, 20) |
| 13 | `handcart` | (5, 1) | (160, 48, 32, 48) | (3, 23, 29, 25) |
| 14 | `anchor` | (6, 1) | (192, 48, 32, 48) | (2, 4, 29, 44) |
| 15 | `bench` | (7, 1) | (224, 48, 32, 48) | (2, 25, 28, 23) |
| 16 | `drag_marks` | (0, 2) | (0, 96, 32, 48) | (9, 2, 14, 45) |

### slice_warehouse_props

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) | Drawn bounds in the cell (x, y, w, h) |
|---|---|---|---|---|
| 0 | `rack_crates` | (0, 0) | (0, 0, 32, 48) | (2, 3, 28, 45) |
| 1 | `rack_sacks` | (1, 0) | (32, 0, 32, 48) | (2, 3, 28, 45) |
| 2 | `cage_panel` | (2, 0) | (64, 0, 32, 48) | (0, 9, 32, 38) |
| 3 | `straw_bedding` | (3, 0) | (96, 0, 32, 48) | (3, 37, 26, 11) |
| 4 | `water_bucket` | (4, 0) | (128, 0, 32, 48) | (8, 30, 19, 17) |
| 5 | `crate_open` | (5, 0) | (160, 0, 32, 48) | (4, 27, 25, 21) |
| 6 | `lantern_floor` | (6, 0) | (192, 0, 32, 48) | (11, 28, 10, 19) |
| 7 | `lantern_post` | (7, 0) | (224, 0, 32, 48) | (5, 3, 19, 45) |
| 8 | `clerk_desk` | (0, 1) | (0, 48, 32, 48) | (3, 12, 26, 36) |
| 9 | `ledger` | (1, 1) | (32, 48, 32, 48) | (6, 37, 20, 11) |
| 10 | `cabinet` | (2, 1) | (64, 48, 32, 48) | (4, 6, 24, 42) |
| 11 | `strongbox` | (3, 1) | (96, 48, 32, 48) | (6, 31, 20, 16) |
| 12 | `stool` | (4, 1) | (128, 48, 32, 48) | (9, 35, 14, 13) |
| 13 | `stove` | (5, 1) | (160, 48, 32, 48) | (8, 0, 18, 48) |
| 14 | `tally_board` | (6, 1) | (192, 48, 32, 48) | (3, 11, 26, 22) |
| 15 | `spilled_ink` | (7, 1) | (224, 48, 32, 48) | (7, 33, 20, 15) |

### slice_hq_props

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) | Drawn bounds in the cell (x, y, w, h) |
|---|---|---|---|---|
| 0 | `armchair` | (0, 0) | (0, 0, 32, 48) | (3, 20, 26, 28) |
| 1 | `bed` | (1, 0) | (32, 0, 32, 48) | (3, 2, 26, 46) |
| 2 | `bookcase_low` | (2, 0) | (64, 0, 32, 48) | (2, 11, 28, 37) |
| 3 | `candle_stand` | (3, 0) | (96, 0, 32, 48) | (8, 9, 16, 39) |
| 4 | `side_table_tea` | (4, 0) | (128, 0, 32, 48) | (6, 24, 20, 24) |
| 5 | `clock` | (5, 0) | (160, 0, 32, 48) | (8, 0, 16, 48) |
| 6 | `fern` | (6, 0) | (192, 0, 32, 48) | (2, 17, 28, 31) |
| 7 | `log_basket` | (7, 0) | (224, 0, 32, 48) | (4, 28, 24, 20) |
| 8 | `painting` | (0, 1) | (0, 48, 32, 48) | (3, 11, 26, 22) |
| 9 | `wall_sconce` | (1, 1) | (32, 48, 32, 48) | (13, 9, 7, 20) |
| 10 | `footstool` | (2, 1) | (64, 48, 32, 48) | (8, 36, 16, 12) |
| 11 | `coat_stand` | (3, 1) | (96, 48, 32, 48) | (9, 2, 17, 46) |
| 12 | `books_pile` | (4, 1) | (128, 48, 32, 48) | (7, 27, 18, 20) |
| 13 | `corkboard` | (5, 1) | (160, 48, 32, 48) | (2, 9, 28, 26) |

### slice_large_props

| # | Name | Cell (col, row) | Pixel region (x, y, w, h) | Drawn bounds in the cell (x, y, w, h) |
|---|---|---|---|---|
| 0 | `boat_rowing` | (0, 0) | (0, 0, 64, 64) | (5, 34, 54, 26) |
| 1 | `boat_moored` | (1, 0) | (64, 0, 64, 64) | (3, 16, 58, 48) |
| 2 | `crane` | (2, 0) | (128, 0, 64, 64) | (7, 7, 54, 56) |
| 3 | `holding_pen` | (3, 0) | (192, 0, 64, 64) | (0, 8, 64, 55) |
| 4 | `fireplace` | (0, 1) | (0, 64, 64, 64) | (5, 4, 54, 60) |
| 5 | `map_table` | (1, 1) | (64, 64, 64, 64) | (5, 22, 54, 42) |
| 6 | `settee` | (2, 1) | (128, 64, 64, 64) | (6, 29, 52, 34) |
| 7 | `watch_box` | (3, 1) | (192, 64, 64, 64) | (8, 6, 46, 58) |


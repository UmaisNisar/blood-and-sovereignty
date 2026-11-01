# Blood & Sovereignty: Art Bible

Version 0.1, 2026-11-01. Status: draft for owner review.

Tags: `[ESTABLISHED]` = from the owner's brief. `[PROPOSED]` = a starting standard, to be **validated in
the M3 art test** before any production art is made or bought. `[OPEN Q-xx]` = see
[GDD §17](GAME_DESIGN_DOCUMENT.md#17-open-questions).

> **Nothing visual has been made yet.** No placeholder art has been generated and no assets have been
> downloaded. The numbers below are standards to test, not descriptions of existing work.

---

## 1. Art direction

`[ESTABLISHED]` Stylised gothic pixel art:
- Dark navy and desaturated blue environments.
- Deep crimson accents.
- Warm orange candlelight.
- Atmospheric lighting, rain and fog.
- Detailed interiors.
- Distinctive character portraits.
- Readable top-down scenes.
- **Beautiful and atmospheric, not excessively grim or visually muddy.**
- Consistent pixel resolution, proportions, palette and animation. No incompatible asset-pack mixes.

`[PROPOSED]` **The image in one sentence:** *a cold blue town lit by small, warm pools of light, where
red means blood.*

Three rules follow from that sentence:
1. **Cold by default, warm by exception.** Most of every screen is navy and blue-grey. Warmth (candles,
   windows, fires) is where the eye goes, so use it to guide the player toward doors, people and clues.
2. **Red is a signal.** Crimson is reserved for blood, vampiric power, danger and important story marks.
   If everything is red, nothing is.
3. **Dark, not black.** The darkest colour is a deep navy, never pure black, and the important things
   (player, NPCs, interactables, enemies) always stand out from the background in brightness (§4.3).

`[OPEN Q-05, Q-26]` The era and regional flavour change architecture, clothing and props. The art test
cannot start until they are answered. The proposal is about the 1890s.

**Expectation check:** Eastward's environments are among the most labour-intensive in the genre. We aim
for its *atmosphere*, achieved through lighting, weather and a few hero props per room, not its density
of hand-placed detail. Agree on this before budgeting art.

---

## 2. Technical canvas

| Standard | Value | Status |
|---|---|---|
| Base game resolution | 640 × 360, scaled by whole numbers only | `[PROPOSED]` (matches `project.godot`) |
| Tile size | **16 × 16 px** | `[PROPOSED]` |
| Pixel scale | **Everything is drawn at 1×.** Nothing is scaled up or down in-engine | `[PROPOSED]` |
| Perspective | Top-down 3/4 view: you see the ground from above and the fronts of walls and characters | `[PROPOSED]` |
| Wall height | Front-facing walls are 2–3 tiles tall (32–48 px) | `[PROPOSED]` |
| Rotation | Pixel sprites are never rotated by arbitrary angles (allowed for effects only, such as particles and slashes) | `[PROPOSED]` |
| Texture filtering | Nearest only (set project-wide) | `[DECIDED]` |

**Mixels are forbidden.** A *mixel* is a pixel of a different size from the others on screen, caused by
scaling one asset differently. Every asset must sit on the same 1× pixel grid.

---

## 3. Colour palette

`[PROPOSED]` A single **master palette** of about 48 colours. Every asset is drawn from it or remapped
onto it. The values below are a starting point for the M3 art test, which will adjust them on real
sprites.

### 3.1 Core ramps

| Ramp | Use | Colours (dark → light) |
|---|---|---|
| **Night** | Sky, shadows, outlines, the darkest values | `#0B0E1A` `#141B2D` `#1E2A44` `#2B3B5C` `#3D5278` `#5A7096` `#8397B8` |
| **Stone** | Masonry, cobbles, metal (desaturated blue-grey) | `#2A2C33` `#3F424C` `#5C606B` `#858A94` `#B4B8BF` |
| **Crimson** | Blood, vampiric effects, danger, key story marks | `#3A0A12` `#5E0F1C` `#8C1A2B` `#B8293D` `#E04A5A` |
| **Candle** | Fire, lamps, lit windows, warm highlights | `#4A2A14` `#8A4A1C` `#C9741F` `#F0A033` `#FFD27A` `#FFF1C9` |
| **Wood** | Furniture, beams, doors | `#2E1E1A` `#4A3026` `#6B4636` `#8E6248` |
| **Moss** | Plants, damp, decay (muted) | `#1F3A33` `#2F5A4A` `#5E8C6A` |
| **Bone** | Paper, lace, highlights, UI text | `#B9AE98` `#E8DCC4` `#F6F0E2` |

### 3.2 Skin ramps
Gravenholm's people vary. Provide at least **five skin ramps** spanning light to dark, each with 3–4
tones and hue-shifted shadows. Starting points: `#F2C9A0`, `#D49A73`, `#A06A4A`, `#6B4430`, `#3E2618`.
**Vampires are shown by a shift**, not by one shared grey skin: the same ramp, desaturated and cooled,
with slightly darker eye sockets. Vampires keep their ethnicity.

### 3.3 Family accent colours

| Family | Accent pair | Reading |
|---|---|---|
| House Veyr | Plum `#4B2A4F` + muted gold `#C9A54A` | Old money, royalty |
| House Draven | Olive drab `#3E4A34` + iron `#7C8A6A` | Uniforms, soldiers |
| House Morvane | Verdigris `#3F8A84` + pale sickly green `#A8C9A0` | Laboratories, chemicals |
| House Sable | Charcoal `#1C1A1F` + pewter `#9AA0A8` | Smoke, coins, shadows |
| Adrian's faction | Bone + crimson (to be decided) | `[OPEN Q-11]` |

Family colours appear on clothing, banners, seals and their districts' details. **Every family also has
a distinct shape motif** (crest, silhouette details), so colour is never the only way to tell them
apart, which also matters for colour-blind players.

### 3.4 Shading rules
- Ramps are **hue-shifted**: shadows move toward blue and purple, highlights toward warm yellow.
- 3–4 tones per material is the norm. More tones mean more noise at this resolution.
- **No pure black (`#000000`) and no pure white (`#FFFFFF`)** in sprites or tiles.
- Light comes from the **top left** in baked shading. Runtime lights (§8) add local warmth on top.

---

## 4. Pixel-art consistency requirements

### 4.1 Hard rules (an asset that breaks one is rejected)
1. Uses the master palette, or has been remapped onto it.
2. Drawn at 1× on the shared grid. No mixels.
3. Matches the 3/4 top-down perspective.
4. Uses the outline style in §4.2.
5. Has a licence entry in `assets/ASSET_LICENSES.md` (§10).
6. Characters use the proportions in §5.

### 4.2 Outlines `[PROPOSED]`
- Characters and interactable props: a **1 px selective outline** using the darkest colour of the
  object's own ramp, not black, and lighter or absent on lit edges.
- Background tiles: **no outline**. Edges come from value contrast.
- This separates the layers the player interacts with from the scenery.

### 4.3 Readability
- **The greyscale test:** every finished screen is checked in greyscale. The player, NPCs, enemies,
  doors and interactables must be distinguishable by brightness alone.
- The darkest values (Night `#0B0E1A`–`#1E2A44`) belong to the background. Characters stay at least two
  steps lighter, or carry a rim light.
- Interactables get a subtle highlight (a one-pixel glint or a warm edge) so they can be found without
  Enhanced Senses. Enhanced Senses adds clarity; it is never the only way to find required items.

### 4.4 Using bought or free assets
`[ESTABLISHED]` No random combinations of incompatible packs.
`[PROPOSED]` Any third-party pack must pass the §12 checklist on a sample **before** purchase or import,
and it is remapped to the master palette. Prefer one artist or one pack family per category (characters,
tilesets, UI).

---

## 5. Character sprite guidelines

### 5.1 Proportions `[PROPOSED]`
| Type | Canvas | Body | Notes |
|---|---|---|---|
| Humanoid (Adrian, NPCs, standard enemies) | 32 × 32 px | About 14–16 px wide, 28–30 px tall | Roughly 2.5 heads tall, which is readable at this scale |
| Large enemies and bosses | 48 × 48 or 64 × 64 px | Free | Same pixel scale, never upscaled |

- **The origin is at the feet.** The feet sit on the same row in every frame, so sorting by height and
  placing characters on the ground stays correct.
- **Silhouette first.** Each major character must be recognisable as a solid black shape at 1×. Adrian:
  a long coat and a distinctive collar or scarf. Each recruit gets one signature silhouette feature.

### 5.2 Directions
- **Four directions** (down, up, left, right), with movement in eight.
- Left is a horizontal mirror of right **only if the design is symmetric**. Asymmetric details (a satchel
  on one hip, a scar) either get both sides drawn or get moved to the centre line.

### 5.3 Portraits `[PROPOSED]`
- **64 × 64 px**, bust framing, same palette, slightly more detail than sprites.
- Expression budget:

  | Character tier | Expressions |
  |---|---|
  | Adrian | 6 (neutral, smirk, angry, grief, shocked, hungry) |
  | Seraphina | 6 (the romance scenes need a wider emotional range; the exact set is chosen with her design) |
  | Recruits, family leaders, Clara, Adrian's sire | 4 (neutral plus 3 chosen per character) |
  | Key figures (eight lieutenants) | 3 |
  | Minor named NPCs | 1–2 |
  | Unnamed NPCs | None (no portrait) |

- Portraits face right by default (the dialogue box mirrors them for the right-hand speaker).

---

## 6. Environment asset guidelines

- **Tilesets** are 16 × 16 and built for Godot terrain auto-tiling (`TileMapLayer` terrains) wherever the
  material repeats: cobbles, walls, roofs, water, floors.
- **One tileset per material family** (exterior stone, interior wood, sewer, and so on) rather than one
  per location. Locations are made by reuse plus a few unique props.
- **Props** are drawn on the pixel grid. Their size is free but multiples of 16 are preferred. Each
  district has 3–5 **hero props** that make it recognisable (Heights: statues and gates; Docks: cranes
  and crates; Scholars' Hill: telescopes and iron beds).
- **Interiors:** walls 2–3 tiles tall, with the front wall cut away; one strong warm light source per
  room; clutter grouped in clusters with empty floor between them so the player can read the walkable
  space.
- **Layer order** (matches the TDD location template): ground → ground detail → walls → height-sorted
  props and actors → overhead (roofs, arches) → lights → weather.
- **Walkable must look walkable.** Blocking objects have a clear base or shadow; floor detail never
  reads as an obstacle.

---

## 7. Animation requirements

`[PROPOSED]` Frame counts per direction. Animations run at **8–12 fps**; hits and dashes may hold frames.

| Animation | Adrian | Recruits / NPCs | Standard enemies |
|---|---|---|---|
| Idle | 4 | 2–4 | 2–4 |
| Walk | 6 | 4–6 | 4–6 |
| Dash | 3 | – | – |
| Attack (3-hit combo) | 3 × 3–4 | – | 1 attack × 4–5, including a readable **wind-up** |
| Cast ability | 4 | – | – |
| Feed | 6 (one direction is acceptable, with the camera framing it) | – | – |
| Hurt | 2 | 2 | 2 |
| Death or defeat | 5 | – | 4–5 |
| Interact or pick up | 3 | – | – |

- **Wind-ups are mandatory** for enemy attacks. Readable tells are what makes simple combat fair.
- Story-specific animations (kneeling, embracing, collapsing) are budgeted per scene, not per character.
- Budget check: across four directions, Adrian's list above is about 160 frames (fewer where left/right
  can be mirrored). Each recruit is about 50. Keep this in mind
  when choosing recruits who appear on the map rather than only in the HQ menu.

---

## 8. Lighting and visual effects

### 8.1 Lighting model `[PROPOSED]` (tested in the M2 trial: TDD §2.1)
- **Ambient:** each location has a `CanvasModulate` that tints the scene night-blue (exteriors darker
  and bluer, interiors warmer). Values are chosen per location from a small set of presets so the game
  stays consistent.
- **Point lights:** `PointLight2D` using custom **stepped** radial textures (3–4 hard-edged bands rather
  than a smooth gradient) so light looks like pixel art, not airbrush.
  - Candle and lamp colour: around `#FFB050` at moderate energy.
  - Moonlight: around `#8397B8`, large and soft, exteriors only.
  - Vampiric light (blood effects): crimson, short-lived.
- **Flicker:** small changes in energy (±5–10%), not visible changes in size.
- **Shadows** (`LightOccluder2D`): used sparingly, for dramatic spots only. Every occluder costs setup
  time.
- **Normal maps:** none, unless the M2 spike shows they are cheap enough. They double the art work for
  every lit asset. (Not tested in M2.)
- **Findings from the M2 trial** (TDD §2.1):
  - Stepped and smooth falloff both render correctly; **choose between them in the M3 art test**. The
    stepped rings were very visible in the trial; smooth falloff read as more atmospheric.
  - Flames with an unshaded material stay bright under the night tint, which is the intended look.
  - Lights spill outside rooms and across walls unless blocked, so every location needs wall occluders or
    light masks.
  - Keep any one piece of floor or wall art under about 12 overlapping lights. Beyond that, extra lights
    are silently dropped.
  - The trial room came out too dark and muddy. That was the placeholder values (energy and ambient
    tint), not an engine limit. Tune it in M3 against the greyscale readability test (§4.3).
  - With pixel snapping on and a whole-pixel camera (TDD §2.2, approved technical decisions), light
    bands stay fixed on the floor texels while the camera moves. Without them, the bands crawl across the texels. Stepped falloff is
    therefore not ruled out by camera motion.
  - Sprites stay pixel-exact in motion: in every recorded frame each sprite texel was intact, with none
    doubled or dropped. Movement is in whole pixels, so a slow walk steps 1 px at a time, never by a
    fraction. Animation timing and walk speeds in M3 should be judged with that in mind. The final
    visual check of camera motion with real art is part of M4.

### 8.2 Weather and atmosphere
- **Rain:** 1 px streaks at a consistent angle in two depth layers (fine and far, heavier and near),
  splash sprites on the ground, and wet highlights on cobbles near lights. Interiors show rain on
  windows.
- **Fog:** a tiling, slowly scrolling noise texture at low opacity, snapped to the pixel grid, thicker
  near the docks and canals.
- Weather is a **per-location setting**, not global simulation.

### 8.3 Effects and post-processing
- Allowed: a subtle vignette, brief hit-flash (a white or crimson sprite flash), small screen shake (with
  an option to turn it off), and particles drawn at 1×.
- **Avoid:** bloom, blur, chromatic aberration, and film grain. They smear pixels and make the image
  muddy, which the brief explicitly rules out.
- Any full-screen shader must keep the master palette readable. Check it with the §4.3 greyscale test.

---

## 9. UI visual direction

- **Panels:** deep navy (`#141B2D`) with a 1 px bone (`#B9AE98`) border and small brass or crimson
  corner accents. Gothic but restrained, with no heavy ornamental frames on every box.
- **Fonts:** a pixel font rendered at whole-number sizes with anti-aliasing off. Body text glyphs about
  7–9 px tall at 640×360 (21–27 px on a 1080p screen). The licence must be OFL or CC0 and recorded in
  the ledger.
- **Dialogue box:** bottom of the screen, about 96 px tall, portrait on the left, speaker name on a tab,
  text appearing at a speed the player can set, choices as a vertical list.
- **Icons:** 16 × 16 px on the master palette.
- **Information never relies on colour alone.** Loyalty bands, family standing and alert states use an
  icon or word as well as a colour.
- **The HQ board** (operations, families, roster) is the most information-dense screen. It must be
  readable at 1280×720 and designed in the M9 milestone with real data.

---

## 10. Asset licensing requirements

`[PROPOSED]` These rules assume a commercial release (`[OPEN Q-23]`). If the game will never be sold,
some can be relaxed, but following them anyway keeps that option open.

### Allowed
- **CC0 / public domain.**
- **CC-BY 3.0 or 4.0**: credit in the in-game credits and the ledger.
- **Commercial licences** that explicitly allow use in commercial games **and** modification (palette
  remapping counts as modification). Keep a copy of the licence text or purchase receipt.
- **Commissioned work** with a written agreement covering commercial use and modification.
- **Fonts under OFL** (credit them; the font cannot be sold on its own).

### Check before use
- **CC-BY-SA**: share-alike applies to the modified asset. Usually workable for art, but decide each case
  deliberately.
- Packs with "per-project" or "per-seat" terms: confirm they cover this project and the team.

### Not allowed
- NC (non-commercial) or ND (no-derivatives) licences. ND blocks palette remapping.
- "Free for personal use" with no commercial terms.
- No licence stated, or a licence that cannot be verified.
- Anything ripped from games, films or other media, or fan art of other IP.
- **AI-generated assets, until the owner decides a policy** `[OPEN Q-22]`. If they are allowed later,
  Steam requires disclosure of AI-generated content, and their copyright status needs checking.

### Process
1. Before importing, add a row to `assets/ASSET_LICENSES.md`: path, source, licence, proof, credit
   needed, modified or not, date.
2. Keep proof (licence file, receipt, contract reference) somewhere durable, outside the game build.
3. The credits screen is generated from or checked against the ledger before every release build.

---

## 11. Asset pipeline

`[OPEN]` Decided in **M3**. Proposed defaults to evaluate:

| Step | Proposal |
|---|---|
| Drawing tool | **Aseprite** (paid; LibreSprite is a free fork) |
| Source files | `art_source/` (excluded from Godot import by `.gdignore`) |
| Export | PNG at 1×, sprite sheets on a fixed cell grid, one sheet per character per animation set |
| Godot import | Lossless, no mipmaps, nearest filter. Sprite frames set up in `SpriteFrames` resources |
| Naming | `snake_case`: `adrian_walk_down.png`, `tiles_exterior_stone.png`, `portrait_adrian_grief.png` |
| Palette | The master palette is kept as an Aseprite or `.gpl` file in `art_source/palette/` and a PNG swatch in `assets/` |

---

## 12. Asset review checklist

Run this on every new asset or pack sample:

- [ ] Master palette (or remapped onto it), with no pure black or white
- [ ] 1× scale on the 16 px grid, no mixels
- [ ] Top-down 3/4 perspective matches existing tiles
- [ ] Outline style matches §4.2
- [ ] Characters: 32 × 32 canvas, feet on the baseline, readable silhouette
- [ ] Passes the greyscale readability test in a real lit scene
- [ ] Looks right under night ambience **and** near a warm light
- [ ] Licence recorded in `assets/ASSET_LICENSES.md` with proof

---

## 13. Change log

| Date | Change |
|---|---|
| 2026-11-01 | First version from the Milestone 1 brief. All standards are proposals pending the M3 art test |
| 2026-11-01 | M2 trial findings added to §8.1: lighting limits and leaks, unshaded flames, and pixel snapping with a whole-pixel camera keeping light bands and sprites stable in motion (TDD §2.1–2.2) |

# Blood & Sovereignty: Art Bible

Authority: art and audio direction, asset licensing and the art pipeline (see
[AUTHORITY.md](governance/AUTHORITY.md); story canon defers to the Narrative Bible). Status: current. Last reviewed:
2026-11-11 (decision status reconciled against the [decision register](decisions/README.md)).

Version 0.1, 2026-11-01. Status: draft for owner review. `[SUPERSEDED 2026-11-11 by the header above (ADR-0022)]`:
M3 was approved and closed on 2026-11-01, and art and audio have been built since (§11.2–§11.4, §14.7).

Tags: `[ESTABLISHED]` = from the owner's brief. `[PROPOSED]` = a starting standard, to be **validated in
the M3 art test** before any production art is made or acquired. [SUPERSEDED 2026-11-11, stale: the M3 art test
closed on 2026-11-01 (§13). What now validates a remaining `[PROPOSED]` standard is not stated (issue register);
assets are approved one by one and carry their own status, `candidate` or `release-approved` (§10).] `[OPEN Q-xx]` = see
[GDD §17](GAME_DESIGN_DOCUMENT.md#17-open-questions).

> **Nothing visual has been made yet.** No placeholder art has been generated and no assets have been
> downloaded. The numbers below are standards to test, not descriptions of existing work.

> **Superseded (2026-11-01 onward, by M3 and later milestones):** the box above was true when written. M3 made and
> the owner approved Adrian's sprites, tiles, props and the pipeline (§11.2); M13 and M14 added `candidate` art
> (§11.3, §11.4); M12 downloaded licensed third-party audio (§14.7). Current: §11, §14.7,
> [assets/ASSET_LICENSES.md](../assets/ASSET_LICENSES.md).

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

`[ESTABLISHED]` (owner, 2026-11-01; Q-05, Q-26) **The 1890s**, and **Gravenholm is a fictional northern
European port city** with period-inspired gothic architecture rather than strict historical
reconstruction. Architecture, clothing and props follow from this: gas lamps and candles, brick and
timber, canals and docks.

**Expectation check:** Eastward's environments are among the most labour-intensive in the genre. We aim
for its *atmosphere*, achieved through lighting, weather and a few hero props per room, not its density
of hand-placed detail. Agree on this before budgeting art.

**Visual references** `[ESTABLISHED]` (owner, 2026-11-01), as broad guides, never as looks to copy:
- **Stardew Valley** for readability.
- **Eastward** for environmental detail and atmospheric lighting.
- **Children of Morta** for character animation and combat presentation.

`[PROPOSED]` What to take from each, and what not to:

| Reference | Take | Do not take |
|---|---|---|
| Stardew Valley | Obvious walkable space, characters separated from the ground by value, clear silhouettes on a 16 px grid | Its bright, warm palette (we are cold by default) |
| Eastward | Lived-in rooms through hero props and clustered clutter; warm light against cool shadow | Its density of hand-placed detail |
| Children of Morta | Weight, anticipation and follow-through; hit-flash, shake and effect timing; readable wind-ups | Its frame counts and animation density (far beyond the §7 budget) |

Reference images are never traced, and never stored in the repository or the build.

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

`[ESTABLISHED]` (owner, M3, 2026-11-01) **Vampire skin variants.** The warm human tones stay in the
palette, and each one has a subtle vampire partner:

| Human (warm) | `#F2C9A0` | `#D49A73` | `#A06A4A` | `#6B4430` | `#3E2618` |
|---|---|---|---|---|---|
| **Vampire (cooled)** | `#DEC3A9` | `#BE977F` | `#8C6A57` | `#5B453B` | `#332722` |

- **How they are made:** HLS saturation × 0.8, then a 10% mix toward Night 7 `#8397B8`. Brightness is
  then rescaled to 96% of the human tone's greyscale luma, so the value structure and the readability
  stay the same.
- **Use:** a vampire character uses the partner of each tone their human ramp uses. Adrian uses
  Vampire skin 2 as the base and Vampire skin 3 as the shadow.
- **Not yet done:** full 3–4-tone ramps for every skin tone are drawn as characters need them.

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
- **M3 finding:** an outline has to differ in value from what the object stands against. The street
  door's Stone 1 outline matched the masonry mortar and the plinth exactly, and failed the readability
  metric (§4.3) in both rooms (edge fraction 0.19–0.24). Without it, the pale Stone 4 frame is the
  edge and it passes (0.94–0.95). Check outlines in the real scene, not on a transparent background.
- This separates the layers the player interacts with from the scenery.

### 4.3 Readability
- **The greyscale test:** every finished screen is checked in greyscale. The player, NPCs, enemies,
  doors and interactables must be distinguishable by brightness alone.
- The darkest values (Night `#0B0E1A`–`#1E2A44`) belong to the background. Characters stay at least two
  steps lighter, or carry a rim light.
- `[ESTABLISHED]` (owner, M3-T1 review, 2026-11-01) **Dark clothing on dark floors needs deliberate
  palette design.** Greyscale brightness (ITU-R 601 luma) puts a Night 5 `#3D5278` coat at 80. That is
  inside the Stone 1–3 floor range (44–96), so a navy coat does not separate from a stone floor by
  value. Crimson (Crimson 3–4, luma 62–86) adds hue but no value contrast. For a dark-clothed
  character:
  - keep the clothing at Night 4–6, never Night 1–3 except the outline;
  - carry the separation with a light element (shirt, collar, face), lighter boots or a rim light;
  - judge it on the floor the character will actually stand on.
- `[ESTABLISHED]` (M3, measured) **The readability metric** (`tools/art/art_readability.gd`), run on 1×
  captures of the real scene:
  - **Edge (judged):** every pair of an object pixel and its outside neighbour is compared in luma
    (ITU-R 601, 0–255). The object reads when **at least 80% of pairs differ by 16 or more**.
  - **Body contrast (reported only):** the median luma inside the object against the median of a 4 px
    ring around it.
  - Required for the player and every interactable, in normal light and with Enhanced Senses on.
  - **Disclosure:** the constants were fixed in M3 Phase 4, after E1a's informative measurements had
    been seen, but before any M3 production asset was judged. They have not been changed since.
- Interactables get a subtle highlight (a one-pixel glint or a warm edge) so they can be found without
  Enhanced Senses. Enhanced Senses adds clarity; it is never the only way to find required items.

### 4.4 Using free assets
`[ESTABLISHED]` No random combinations of incompatible packs.

`[ESTABLISHED]` (owner, 2026-11-01):
- **The art budget is $0.** No paid packs, commissions, paid tools, subscriptions or services.
  External assets must be free and licensed for commercial use. The other source is art made
  in-house: by the owner, or through the AI-assisted workflow (§10, §11).
- Licences are verified **per asset** on the asset's own page, never assumed from the platform (Kenney,
  OpenGameArt, itch.io and others). CC0 and similarly permissive licences are preferred.
- Assets stay visually cohesive: unrelated sets are never combined just to fill gaps. Any candidate must
  pass this Art Bible's palette, readability, grid, lighting and consistency requirements.
- **The art direction is not forced.** If no free set meets these requirements, the game uses greybox or
  clearly labelled placeholders, and production art is revisited later without blocking technical work.

`[PROPOSED]` How:
- Candidates are screened from their public pages first (licence, provenance, grid, perspective,
  coverage, cohesion).
- With the owner's approval, the shortlist is downloaded and checked in-engine against the §12
  checklist.
- Whether a set is remapped onto the master palette, or its palette becomes the base of the master
  palette, is decided in M3 after that evaluation (§3).
- Prefer one author or one family of sets per category (characters, tilesets, UI).
- **Placeholders** are original, made with free tools, kept under `assets/placeholder/`, flagged in the
  ledger, never presented as production art, and excluded from release builds.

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
- The M3 art test wants **one** Adrian portrait (one expression). It is the best fit for the AI-assisted
  workflow (§11): one larger image with no animation. Otherwise it uses a suitable free asset, or a
  clearly labelled placeholder. The rest of the budget below waits until
  production art is settled.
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
- `[PROPOSED]` **Expressions in dialogue** (M14 plan §4D). A line tagged `[#face=<name>]` shows the speaker's
  `CharacterData.expressions[<name>]`; with none drawn, the base portrait. The names are a closed list of seven:
  neutral, warm, angry, afraid, sly, grim, startled (the dialogue lint rejects any other). Drawn so far: the Factor 6
  (courteous base, calculating = sly, afraid, grim, angry, startled), Ida 6 (neutral base, wary = grim, determined =
  angry, relieved = warm, sly, afraid), Hanne 4 (warm base, grim, a broad laugh = warm, afraid, which also serves
  startled), Bram 6 (neutral base, afraid, warm, angry, grim, startled). The Factor, Ida, Hanne and Bram now exceed
  their tiers in the budget above (key figure 3, recruit 4, minor named NPC 1–2), because the slice's lines use these
  faces: the budget is the owner's to confirm or raise.
- `[PROPOSED]` **Expressions are exaggerated and intentional, in bold shapes** (pass 2): 2 px brows at strong angles
  (a steep V, inner ends pulled up, flown up, heavy and level, one cocked); eye whites with the iris high or a
  pinprick pupil, a narrow slit, a glare, crinkled shut, a sideways heavy-lidded look; a clear mouth shape (an open O,
  a hard line, a frown, a broad grin, clenched teeth, a smirk). No crease or sweat specks: every pixel belongs to a
  shape. One prop may move (the Factor's spectacles knocked askew). Drawn on the same base bust and its lighting, so
  a face is never a different person.

### 5.4 Character identity `[PROPOSED]` (M14 plan §4D H2)
Recognisable without a name on screen. The inspiration is a broad philosophy of bold, slightly heightened characters;
no design is taken from any other game or character.
- **One signature shape per character, on the outline.** A prop, a hat, a posture or a proportion that changes the
  solid black silhouette (§5.1), never only an interior detail or a colour.
- **Posture is character.** How someone stands and walks (hands behind the back, arms folded, shoulders hunched) is
  drawn into the idle and walk, not only into a gesture.
- **A characteristic gesture and a startle per character.** `gesture_<row>` (5 frames, 8 fps; the Factor 6) is the
  signature gesture of Narrative Bible §3A; `startle_<row>` (3 frames, 10 fps) is a jolt, a recoil and settling. Both
  one-shot, starting and ending near the rest pose. Layout: `art_source/characters/M14_IDENTITY_NOTES.md`.
- **Build and height differ, not only props** (pass 2). Heights on the one baseline: the Factor 31 px (the tallest
  the canvas allows), Hanne 28, Ida 26 (plus the pencil), Bram 25; Adrian is 30. **Taller than 32 px is not possible
  today:** `Npc` places every frame with a fixed `offset = -Vector2(16, 32)` (`actors/npcs/npc.gd`), so variety comes
  from making figures shorter. A taller canvas would need that offset per frames resource (a change to `npc.gd`).
- **Exaggerate within the canvas:** 32×32, feet on row 31, the §11.2 frame rules (bob 2 px, centre 3 px, no new
  colour after a row's first frame). The body tells it; no icons.
- **The cozy rule holds** (GDD §1A): townsfolk are warm and a little comic; captives keep their dignity (Q-37: a
  blanket, never chains or injuries).

**Visual briefs (the slice; costume facts from the design note's Art list, all `[PROPOSED]`):**

| Character | Silhouette and posture | Idle | Gesture (Narrative Bible §3A) |
|---|---|---|---|
| The Factor | Tall, thin and stooped: a 7 px head over 11 px of sloped shoulder, the dove-grey frock coat flaring to a 21 px hem; hands clasped behind his back, never swung; in profile the neck craned far forward, peering over the half-moons (a Bone 3 glint) | the glint crosses lenses, the chain sways; in profile he cranes further | lifts the spectacles off and sets them down on the page |
| Ida Kessel | Small and upright (26 px), sharp: arms folded tight across the grey shawl (guarded, even walking); a pencil pushed through her bun; a loose lock | her eyes slide aside; her fingers drum | rubs at the ink worn into her fingers |
| Hanne Toller | Sturdy and weather-hunched: 2 px broader than the template, shorter, the head forward and down in profile; a length of mended net (a Wood 1 and 4 diamond mesh) over her left shoulder to the knee; the needle in her hand | the needle hand works | draws the needle through and pulls the knot tight |
| Bram Toller | Short and broad (25 px): a 21 px span of shoulder and arm over stubby legs, the heavy head sunk between hunched shoulders; his cap wrung in both hands | turns the cap | turns his cap round, then looks up |
| The lamplighter | A lighting pole taller than he is, a brass hook at the top | – | taps the lamp post twice with the pole |
| The fishwife | A wicker creel wider than her shoulders | – | wipes her hands on her apron |
| The dockhands | One with a sack on his shoulder; one with a stocking cap flopping sideways and a pipe | – | hitches the sack; wets a finger and holds it to the wind |
| The captives | The seamstress's hooded shawl and a bundle of cloth under her arm; a grey blanket round a dockhand's shoulders; a pale spade beard broader than its wearer's face, jutting in profile; a flat sailor's cap with ribbons; an old man's stoop and a 2 px crooked stick held out from his body (planted ahead of him in profile) | – | small, quiet: drawing the shawl or blanket closer, a hand to the beard or cap or the small of the back |

Contact sheets (pass 1 against pass 2, solid-black silhouettes and a lineup on one baseline):
`reports/m14/identity/identity_before_after.png`, `identity_portraits.png`. The captives stay closest to one template:
they are background figures, shown mostly sitting together in the hold.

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

### 6.1 Gravenholm as a town `[PROPOSED]` (M14 plan §4D H9; Narrative Bible §1 "A town, not a stage")
Gravenholm is a larger, lived-in 1890s northern European town, and the families work inside it. The slice shows one
district (Lowtown); the map and these notes carry the rest until it is built. The inspiration is the feel of a
small-town square that people love to come back to; nothing is copied.

| District | Visual identity (what makes it recognisable) | Hero props (§6) | Light at night |
|---|---|---|---|
| **Old Town** (the heart) | Crooked lanes of narrow, leaning houses inside the old moat (now a tree-lined promenade, M14 §4F `[PROPOSED]`); the cathedral's twin spires (`[PROPOSED]` 2026-11-11, Claude proposed, was "tower"); arcades and striped café awnings round **the great square** | the fountain over the old well (the owner's map brief asks for a fountain), market stalls, café tables and awnings, the cathedral steps | warm: café windows, lamps round the square |
| The Heights | Wide boulevards, villas behind railings, the opera's dome and colonnade | statues, gates, railings | sparse, cool gas lamps; lit upper windows |
| Scholars' Hill | The university's courts, the observatory's dome, **the hospital's long ward block**, the asylum's walls | telescopes, iron beds, lecture-hall lamps | lamps that burn all night |
| The Garrison Quarter | An orderly grid, the parade ground, the fort on the headland | the watch's boxes, drums, flagpoles | regular, hard-edged lamps |
| The Lowtown Docks | Canals, warehouses, the quay, **terraced dock-family streets**, **the Anchor** tavern, **the fish market**, the seamen's mission | cranes, crates, nets, boats | taverns and the mission's porch lamp, darkness between |

- **The great square** is a major future place (not built in M14): stalls round the fountain over the old well by day; at night lamps,
  a closing café, a chestnut seller, people crossing from every district. Warm and communal; the darkness is
  underneath, not on show. When it is built it gets its own hero props and a warm-light preset.
- **On the map** (`content/world/gravenholm_map.tres`, §11.4): the market square is promoted to *The great square*,
  and seven everyday places are marked (the cafés on the square, the old lanes, the town hospital, the fish market, the
  canal terraces, the Anchor, the seamen's mission). They follow the reveal rules (Q-51): public places are known from
  the start, the canal terraces once the slice begins, the Anchor and the mission once Adrian has been to the quay.
  None is a game location yet; each is a footprint on an ordinary block, inked or dotted by the overlay.

---

## 7. Animation requirements

`[PROPOSED]` Frame counts per direction. Animations run at **8–12 fps**; hits and dashes may hold frames.

| Animation | Adrian | Recruits / NPCs | Standard enemies |
|---|---|---|---|
| Idle | 4 | 2–4 | 2–4 |
| Walk | 6 | 4–6 | 4–6 |
| Dash `[SUPERSEDED 2026-11-07: the dash was replaced by Blood Veil (ADR-0018); Veil frames in §11.4]` | 3 | – | – |
| Attack (3-hit combo) | 3 × 3–4 | – | 1 attack × 4–5, including a readable **wind-up** |
| Cast ability `[SUPERSEDED 2026-11-08: the cast abilities (Bolt, Grasp, Frenzy) were removed; ADR-0020]` | 4 | – | – |
| Feed | 6 (one direction is acceptable, with the camera framing it) | – | – |
| Hurt | 2 | 2 | 2 |
| Death or defeat | 5 | – | 4–5 |
| Interact or pick up | 3 | – | – |

- **Wind-ups are mandatory** for enemy attacks. Readable tells are what makes simple combat fair.
- Story-specific animations (kneeling, embracing, collapsing) are budgeted per scene, not per character.
- Budget check: across four directions, Adrian's list above is about 160 frames (fewer where left/right
  can be mirrored). Each recruit is about 50. Keep this in mind
  when choosing recruits who appear on the map rather than only in the HQ menu.

**As built (M8): greybox only, no new frames.** No attack, dash, cast, feed, hurt or death frames exist, so
M8 adds no art, image files or assets. Nothing below is art-approved; the visual review is deferred to the
full-game review.
- **Adrian** keeps his approved idle and walk frames: walk while dashing, idle otherwise. Defeated, his
  idle pose is tinted Night 6 `#5A7096`.
- **His attacks are code-drawn palette shapes:** a 1 px slash arc in Bone 2 `#E8DCC4` for the light swings,
  a wider 2 px Crimson 4 `#B8293D` arc edged in Crimson 5 `#E04A5A` for the heavy third; a dash streak of
  1 px lines in Night 6 and Night 4 `#2B3B5C`; the Blood Bolt a 4 px Crimson 4 diamond with a Crimson 5
  core and a Crimson 2 `#5E0F1C` trail; Shadow Step a 0.2 s flicker of 1×1 Night 3 `#1E2A44` and Night 5
  `#3D5278` pixels where he leaves and arrives. **Since M14** the dash streak and the Shadow Step flicker are gone
  (Blood Veil has drawn frames) and the bolt is a drawn sprite (§11.4). `[SUPERSEDED 2026-11-08: the Blood Bolt was
  removed (owner's M14 addendum 3, ADR-0020); its sprite was deleted (§11.4)]`
- **Enemies** are whole-pixel palette rectangles drawn into an image at run time (so the Senses rim can
  read them), 32×32 frames with a Night 1 outline, in five poses: idle, wind-up, strike, staggered (hunched,
  28 px tall) and defeated (lying, 7 px tall). The brawler: Skin 3 `#A06A4A` head and hands, Wood 3
  `#6B4636` body. The guard: Skin 2 `#D49A73` head and hands, Moss 2 `#2F5A4A` body.
- **The wind-up is readable without Enhanced Senses** (the rule above): its own silhouette (the striking
  arm raised above the shoulder) plus a 1 px Bone 2 outline of the area the strike will hit, shown only
  during the wind-up. A shape, not colour alone.

**As built (M14):** Adrian's Blood Veil, feeding and Frenzy `[SUPERSEDED 2026-11-08: Frenzy removed, ADR-0020]` frames, the enemies' posture and flinch sheets, and the
ability effects: §11.4.

---

## 8. Lighting and visual effects

### 8.1 Lighting model `[PROPOSED]` (tested in the M2 trial: TDD §2.1)
- **Ambient:** each location has a `CanvasModulate` that tints the scene night-blue (exteriors darker
  and bluer, interiors warmer). Values are chosen per location from a small set of presets so the game
  stays consistent.
- **Point lights:** `PointLight2D` with a radial texture. `[ESTABLISHED]` (M3, routine decision):
  **smooth falloff.** Both falloffs passed the readability metric in the M3 scene, but stepped drew hard
  ring targets across Adrian and the rug, and smooth read as candlelight. Stepped stays available in
  the test scene (`--falloff=stepped`).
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
    visual check of camera motion with real art was part of M4; the owner deferred it to the full-game
    review (2026-11-01).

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
- **Enhanced Senses** (the M3 supernatural-effect test, decided by the owner 2026-11-01): the world dims
  and relevant clues get a **crimson** treatment, consistent with "red is a signal" (§1). `[PROPOSED]`
  approach:
  - the world desaturates and darkens toward the Night ramp through a canvas shader;
  - clues get a crimson rim or glint, a slow pulse, and a few particles drawn at 1×;
  - no bloom or blur;
  - the player and every interactable must still pass the greyscale test while it is active.
- **Enhanced Senses as built and measured in M3** (`tests/art_scene/`):
  - **World:** a screen shader moves each pixel toward the Night ramp hue (80% desaturation) and dims
    it with a tone curve. Shadows keep their value; mid-tones and highlights drop to 60%. A flat
    multiply was tried first and failed: it shrank the dark-outline-on-dark-floor contrast that keeps
    Adrian readable. Per pixel only, so no blur and no bloom. Like lighting, it changes on-screen
    colours, not the art.
  - **Interactables:** a 1 px opaque crimson rim built from the object's own alpha, pulsing from
    Crimson 4 toward Crimson 5, drawn above the dimmed world. Clues also shed a few 1×1 crimson
    particles.
  - **Without Senses:** every interactable shows a slow 1 px warm glint (Candle 5), so nothing
    depends on Senses (§4.3).
  - **Measured:** Adrian, the door and the clue pass the metric in both locations with Senses on.
    Adrian's body contrast is low with Senses on (1.8–6.3), so his edges carry it.
- **Enhanced Senses as built in M7** (the game, not the test scene: `systems/abilities/`; TDD §9 "Enhanced
  Senses"). No new art and no changed standard:
  - **The M3 look, ported:** the world shader has the M3 test's uniforms, defaults and maths unchanged
    (80% desaturation toward the Night ramp hue, mid-tones and highlights down to 60%). It is drawn on a
    canvas layer below the UI, so menus, the dialogue box, the journal and the fade are never dimmed. It
    fades in and out over 0.25 s.
  - **Clues:** only clues marked with `SensesHighlight` or `SensesReveal` get the 1 px crimson rim (built
    from the clue's own alpha, pulsing Crimson 4 `#B8293D` toward Crimson 5 `#E04A5A`, at the M3 speed and
    stagger) and the few 1×1 crimson particles, drawn above the dimmed world and below the UI.
  - **Occlusion rule** (lead, M7): the rim sits above the whole world, so while a character (Adrian or an
    NPC) covers a clue's drawn pixels, that clue's rim and particles are hidden. A rim is never drawn over a
    person. Walking up to the demo's torn page covers it, so its rim hides as Adrian reaches it; accepted
    (his body is drawn over the page).
  - **Not ported:** the M3 warm glint (Candle 5) on every interactable without Senses. In M7, nothing that
    is required depends on Senses (§4.3): the demo's Senses-only clue belongs to one approach, and the other
    approach reaches the same information through a person. Whether the glint returns is for the full-game
    review.
  - Visual review of the port in motion is deferred to the full-game review, like every M4–M7 visual.
- **Combat effects as built in M8** (`systems/combat/fx/`, `core/camera/`; TDD §9 "Combat feedback and
  debug tools"). Greybox, code-drawn, not art-approved; reviewed at the full-game review:
  - **Hit flash:** the hurt sprite turns one flat colour for 0.08 s: **Bone 3 `#F6F0E2`** on an enemy,
    **Crimson 5 `#E04A5A`** on Adrian. Only its material is swapped and restored.
  - **Hit-stop:** a near-freeze of 0.05 s (0.08 s on a heavy hit), **only on hits Adrian lands**.
  - **Screen shake, whole pixels only,** so the camera rule holds: **2 px for 0.2 s** when Adrian is hit,
    **1 px for 0.12 s** on a heavy hit he lands; it steps down one pixel at a time. It can be turned off in
    the debug menu until the options menu (M18).
  - **Particles at 1×:** 4–6 sparks of one palette colour (Bone 2 from an enemy, Crimson 4 from Adrian),
    each a single whole pixel, never scaled or blended, gone within 0.3 s.
  - **No damage numbers.** No bloom, blur or other post-processing.
  - **Senses tells:** with Senses on, an enemy's wind-up and stagger get the approved 1 px crimson rim
    (no particles). **Exception to the M7 occlusion rule** (M8 review): a tell's rim stays visible while
    Adrian overlaps the enemy, because a tell is read at striking range. Clue rims keep the rule.
  - **The guard's sight cone:** a wedge in its alert colour (Night 7 `#8397B8`, Candle 4 `#F0A033`, Crimson
    4) at 18% opacity with 1 px edges at 55%, behind the guard. The translucent fill blends to off-palette
    pixels over the floor: flagged for the art review.

**Extended in M14** (§11.4): a gold "important" rim (Candle 5→6, no particles) beside the crimson evidence rim; enemies
sensed through walls in their stance colour; trails; Senses lines; the takedown rim and glint; the keeper's awareness
ring, which shares the cone's colours (and its translucent fill's off-palette blending).

---

## 9. UI visual direction

- **Panels:** deep navy (`#141B2D`) with a 1 px bone (`#B9AE98`) border and small brass or crimson
  corner accents. Gothic but restrained, with no heavy ornamental frames on every box.
- **Fonts:** a pixel font rendered at whole-number sizes with anti-aliasing off. Body text glyphs about
  7–9 px tall at 640×360 (21–27 px on a 1080p screen). The licence must be OFL or CC0 and recorded in
  the ledger.
- **Dialogue box:** bottom of the screen, about 96 px tall, portrait on the left, speaker name on a tab,
  text appearing at a speed the player can set, choices as a vertical list.
  - **As built in M5** (`ui/dialogue/`; TDD §9 "Dialogue box"):
    - **Sizes:** a 608×96 body, 16 px from the bottom and sides of the 640×360 view, plus 18 px tabs
      above it (the speaker's name on the left, the key hint on the right). A 64×64 portrait in a 66×66
      frame; six text rows of 15 px. The box never changes size.
    - **Selection:** a `>` cursor plus brighter text, so it doesn't rely on colour alone. No approach is
      shown.
    - **Text speed:** 40 characters per second. No player setting until the options menu (M18).
    - **Colours:** panel fill Night 2 `#141B2D`; 1 px border Bone 1 `#B9AE98`; 2×2 corner accents
      Crimson 3 `#8C1A2B`; line, name and selected response Bone 2 `#E8DCC4`; other responses and the
      hint Bone 1; the empty portrait slot Night 1 `#0B0E1A`.
    - **Font:** the M4 placeholder (the default font without anti-aliasing) until a licensed pixel font
      is chosen.
    - **Portrait:** Adrian's approved portrait when he speaks; an empty frame otherwise (no NPC portraits
      exist).
  - **NPCs in M5 are greybox, not art:** palette-coloured rectangles drawn in code (no image files),
    12×32 px like Adrian's body. They are never presented as art and need replacing before release.
- **Menus** (pause, load, save, confirmation):
  - **As built in M6** (`ui/menus/`; TDD §9 "Menus"). Greybox presentation, not art-approved; the look is
    reviewed in the full-game review:
    - **Sizes (fixed, centred in the 640×360 view):** pause 208×96; load 416×200 (four slot rows); save
      416×168 (three); confirmation 288×96; each slot row 400×32 (two lines). Rows are 15 px apart, as in
      the dialogue box. Nothing moves or resizes with its text; long text ends with an ellipsis.
    - **Panels:** the dialogue box's: Night 2 fill, a 1 px Bone 1 border, 2×2 Crimson 3 corners.
    - **Selection:** a `>` cursor plus brighter text (Bone 2 against Bone 1), never colour alone.
    - **Key hints:** "[E] Choose  [Esc] Back", or "(A) Choose  (B) Back" on a gamepad. Long key names are
      shortened to fit: "[Esc]", "[Bksp]".
    - **Confirmations default to Cancel,** so a quick second press never overwrites a save or quits.
    - **Font:** the M4 placeholder, as in the dialogue box.
  - **As built in M12** (TDD §9 "Menus"), greybox like the rest: the pause menu has a fourth row (Resume,
    Load, Audio, Quit) and is now **208×112**; the **audio settings** box is **240×128**, five rows 15 px
    apart (Master, Music, Ambience, Effects, Mute), each volume a ten-step bar (an 82×7 Night 1 `#0B0E1A`
    track with a Bone 2 fill, 8 px per step) plus its percentage ("70%"), Mute "On"/"Off". Only the fills'
    lengths change, in whole pixels; nothing moves or resizes.
  - **The debug menu is a developer tool,** in debug builds only, and not styled for release: Godot's own
    buttons and text field themed with the placeholder font and palette colours, in a fixed 608×328
    panel (Night 1 fill at 94% opacity, a 1 px Crimson 3 border). **Since M7 it has two pages,** chosen
    by "World" and "Quests" buttons in the title row: World keeps the three columns (flags, jump, items,
    now from the item registry); Quests lists every quest's state with one button per control. The panel
    keeps its size on both pages.
- **Journal:**
  - **As built in M7** (`ui/journal/`; TDD §9 "Journal"). Greybox presentation, not art-approved; the look
    is reviewed in the full-game review:
    - **Sizes (fixed, centred in the 640×360 view):** a 560×288 box; on the left the quest list, 168×236;
      on the right the details, 360×236, behind a 1 px Night 4 `#2B3B5C` divider. Rows and wrapped lines
      are 15 px apart, as in the dialogue box and menus. **Scroll bars are 3 px** (a Bone 1 grabber on a
      Night 1 track) and **their space is always reserved,** so content never shifts when one appears.
      Nothing resizes; one-line labels end with an ellipsis, descriptions wrap.
    - **Panel:** the menus' (Night 2 fill, a 1 px Bone 1 border, 2×2 Crimson 3 corners).
    - **Text:** Bone 1 for section words, the status, done objectives, item descriptions and unchosen
      quests; Bone 2 for titles, summaries, open objectives, item names and the chosen quest. **Selection:** a `>` cursor plus brighter text, never colour alone. Objectives are marked "[x]" (done) or
      "[-]" (not yet; "[ ]" collapsed in the placeholder font), a glyph rather than a colour.
    - **Words only:** no numbers, meters, icons or approach names (GDD §1A, §12.4.8). Items are shown by
      name and description until item art exists.
    - **Font:** the M4 placeholder, as in the dialogue box.
- **Combat HUD:**
  - **As built in M8** (`ui/hud/`; TDD §9 "HUD"). Greybox presentation, not art-approved; the look is
    reviewed in the full-game review:
    - **Size and place (fixed):** a 122×36 panel at (8, 8) in the 640×360 view. Two rows, each a word,
      "Health" and "Blood", and a bar: a 64×5 fill in a 66×7 Night 1 `#0B0E1A` track. Only the fill's
      length changes, in whole pixels; nothing moves or resizes.
    - **Panel:** the menus' (Night 2 fill, a 1 px Bone 1 border, 2×2 Crimson 3 corners). Words in Bone 2.
      Fills: **Bone 2 for Health, Crimson 4 for Blood**. The length carries a low value, not a colour
      change.
    - **Bars, never numbers.** Health and Blood are combat resources, not political or moral state.
    - **Hidden while any menu is open.** Font: the M4 placeholder.

    > **Superseded (2026-11-08, by the owner's M14 addendum 2 and Blood decision; ADR-0021):** the M8 panel above,
    > including its **Blood** row, bar and fill. The HUD is minimal with Health as the primary survival indicator,
    > and Adrian has no Blood meter. Current: §11.4 ("The HUD", addendum 2; addendum 3); [UI and HUD sheet](systems/ui-and-hud.md).
- **Guard alert glyphs** (M8): nothing when unaware, **"?"** in Candle 4 when suspicious, **"!"** in
  Crimson 5 when alarmed, above the guard's head in the placeholder font, plus the cone's colour (§8.3).
  A glyph as well as a colour.
- **Icons:** 16 × 16 px on the master palette.
- **Information never relies on colour alone.** Loyalty bands, family standing and alert states use an
  icon or word as well as a colour.
- **The HQ board** (operations, families, roster) is the most information-dense screen. It must be
  readable at 1280×720 and designed in the M9 milestone with real data.

---

## 10. Asset licensing requirements

`[ESTABLISHED]` (owner, 2026-11-01): a commercial Steam release remains a possible goal, so **every
external asset must have a licence that permits commercial use** and the modifications we make. The
art, tool and asset budget is **$0** (§4.4). The licence is checked on each asset's own page; platforms and authors mix
licences.

### Allowed
- **CC0 / public domain** (preferred).
- **CC-BY 3.0 or 4.0** and **OGA-BY**: credit in the in-game credits and the ledger.
- **Fonts under OFL** (credit them; the font cannot be sold on its own).
- Custom free licences (common on itch.io), **only if** the text explicitly allows commercial use and
  modification in a game. Archive a copy of the text.

### Check before use `[PROPOSED]` (owner decision D12 in the M3 plan)
- **CC-BY-SA**: modified art stays under the same licence. Decide each case deliberately.
- Packs with "per-project" or "per-seat" terms: confirm they cover this project.

### Not used while the budget is $0
- Paid licences, asset services and commissioned work. Any of them needs the owner's explicit approval
  first. If that happens, commissions need a written agreement covering commercial use and modification
  (perpetual, worldwide), credit terms, and disclosure of any generative AI used.

### Not allowed
- NC (non-commercial) or ND (no-derivatives) licences. ND blocks palette remapping.
- "Free for personal use" with no commercial terms.
- No licence stated, or a licence that cannot be verified.
- GPL-only art `[PROPOSED]`: how it applies to a commercial game is unclear, so it is avoided.
- Anything ripped from games, films or other media, or fan art of other IP.
- AI-generated assets in a release build **before individual review and approval** (policy below).
- AI-generated images in player-facing marketing or store pages, until `[OPEN Q-52]` is decided.
- `[PROPOSED]` Third-party asset packs that are AI-generated, or whose provenance cannot be confirmed:
  their prompts, references and service terms cannot be checked.

### AI-generated artwork: current project policy
`[ESTABLISHED]` (owner, 2026-11-01). This replaces the brainstorming-only policy recorded earlier the
same day.

- **AI-generated artwork may become final game assets.** Image generation may be used to explore and
  develop Gravenholm's visual identity and to make character, environment, prop, portrait and effect
  concepts. Approved generated images are turned into game assets through the conversion workflow in
  §11, never used as they come out of the generator.
- **Every AI-assisted asset stays out of the release until it has been individually reviewed and
  approved** by the owner. Its status is recorded in `assets/ASSET_LICENSES.md`.
- **No unauthorised references.** Never use copyrighted game characters, existing game sprites or
  another artist's artwork as direct generation references without permission. `[PROPOSED]` This also
  means no prompts that name a living artist or a specific game's style. Only the project's own
  approved images are reused as references.
- **Provenance ledger:** `assets/PROVENANCE.md` covers every asset made for the project. Per asset it
  records:
  - the **actual production method** (below);
  - the tool or code, and who wrote the code;
  - the creation date;
  - the prompt and reference inputs;
  - the manual modifications, with who made them and the time spent;
  - the Steam classification;
  - the final approval.
- **Service terms:** review the terms of each image-generation service before its first use. That
  covers commercial use of outputs, ownership or licence of outputs, free-tier limits, whether outputs
  are public, and use of inputs for training. Record the result, and re-check before release. The
  budget stays $0, so no paid tiers or subscriptions.
- **Tool (owner decision, 2026-11-01):** reference images come from **ChatGPT's built-in image
  generation**. No other image services are signed up for, and no subscriptions are bought. Generated
  references are never assumed to be production-ready pixel art. Claude Code owns the conversion
  pipeline, image processing, palette validation, asset integration and documentation.
- **Data controls (owner decision, 2026-11-01):** the owner turns off "Improve the model for everyone"
  (ChatGPT Settings → Data Controls) before generating any project reference. The live terms are
  confirmed before the first generation (M3 experiment E1a).
- **Copyright:** never claim that AI-generated artwork automatically has enforceable copyright. The US
  Copyright Office's January 2025 report (*Copyright and Artificial Intelligence, Part 2:
  Copyrightability*) says purely AI-generated material is not protectable, while human selection,
  arrangement and modification can be. **Record human modifications and original creative
  contributions** for every AI-assisted asset. This is not legal advice.
- **Steam disclosure:**
  - Valve's Content Survey defines **Pre-Generated** AI content as "any kind of content that ships with
    your game and is consumed by players that is created with the help of AI tools during development"
    (checked 2026-11-01 at https://partner.steamgames.com/doc/gettingstarted/contentsurvey).
  - **Pre-generated AI content shipped with the game must be disclosed.** The provenance ledger is the
    source for that answer.
  - **AI-assisted programming is not AI-generated player-facing content.** Valve's page says that
    efficiency gains from AI-powered development tools are "not the focus" of the section.
  - The same section also asks developers to describe AI services used during development. So re-check
    the survey wording before release and answer it fully and truthfully.
- **Production methods** `[ESTABLISHED]` (owner, 2026-11-01). Each asset is classified by what
  actually happened, never by default:

  | Method | Meaning | Steam Pre-Generated AI content? |
  |---|---|---|
  | `generative-ai` | Produced by a generative image model, after only mechanical processing (conversion, quantisation, artefact cleanup) | Yes: disclose |
  | `ai-assisted` | A generative-AI source **substantially** modified by a human; the changes and the time spent are recorded | Yes (project reading: "created with the help of AI tools") |
  | `procedural` | Produced by an algorithm or code (noise, gradients, palette tools); records who wrote the code, and whether an AI tool wrote it. Pixel maps an AI tool chose the pixels for are `ai-pixel-map` | No if human-written with no AI input; otherwise **`uncertain: review`** |
  | `ai-referenced` | Pixels drawn **by a person** without converting a generated image; a generative-AI image was only a visual design reference | Yes (project reading); owner confirms per asset |
  | `ai-pixel-map` | **AI-authored pixel maps, deterministically rasterized** (owner, D11, 2026-11-01): an AI tool (Claude) wrote the text pixel map and `tools/art/render_pixel_map.gd` rendered it. Not human-authored, not procedural. All M3 art | **Yes: Pre-Generated** if shipped (owner, 2026-11-01) |
  | `human-made` | Drawn or edited by a person with no generative-AI source | No |

  - Procedural assets are **not** automatically classified as generative AI.
  - Where Steam's classification is uncertain, the asset is **flagged for review**, not given an
    invented answer. Flagged cases are re-checked against Valve's current wording before release.
  - Every asset made for the project, whatever its method, stays out of the release until the owner
    has reviewed and approved it.
  - Runtime effects written as code (shaders, particles, rain, fog) are part of the game's code.
- Generated originals are archived **unmodified**: ChatGPT images carry C2PA metadata, which conversion
  removes. Rejected generations stay outside the repository. The selected original for an asset is
  kept in `art_source/ai/<asset_id>/` with its provenance entry.

### Process
1. Before importing, add a row to `assets/ASSET_LICENSES.md`: path, origin, source, author, licence or
   terms, the date verified with proof, attribution text, modifications, and status (`placeholder`,
   `candidate` or `release-approved`). Assets made for the project also get an
   entry in `assets/PROVENANCE.md` with their production method.
2. Keep proof (the licence text and page as of the download date) somewhere durable, outside the game
   build.
3. The credits screen is generated from or checked against the ledger before every release build.

---

## 11. Asset pipeline

`[ESTABLISHED]` (owner, 2026-11-01, Q-22, third revision): a **$0, AI-assisted pipeline**. It replaces
the earlier free-assets-only and hybrid plans.

| Art | Source | Notes |
|---|---|---|
| Characters, portraits and props | **The AI-assisted workflow below:** generated references, then conversion, then cleanup and animation by hand in Pixelorama or LibreSprite | Each asset is individually approved before release (§10) |
| Environment tiles | The AI-assisted workflow, **or** one cohesive set of free, commercially usable assets (§4.4), whichever passes the M3 tests; otherwise greybox | Never mix incompatible sources to fill gaps |
| Placeholders | Owner-drawn, or pixels specified by Claude in code | Labelled, under `assets/placeholder/`, excluded from release builds; classified by actual production method (§10) |
| Palette files, import conventions, automated checks, greybox, lighting, rain, fog, shaders, effects, scene assembly | **Claude Code** (technical presentation) | Code, not drawn art |

### 11.1 AI-assisted conversion workflow `[PROPOSED]`, proven in M3
Image generators do **not** reliably produce production-ready sprite sheets: their pixel grids are
irregular, their edges are anti-aliased, they use far too many colours, and characters drift between
views and frames. The workflow therefore treats a generated image as a **reference**, not as an asset.

1. **Brief and prompt template:** a fixed style block (era, region, gothic night, top-down 3/4 view,
   limited palette, plain background). No artist names, no game titles, no third-party images.
2. **Generate in ChatGPT** (the owner): one conversation per asset, so follow-up edits keep the
   subject. Archive each original PNG unmodified, and record the prompt in the provenance ledger.
3. **Select** one. Keep only the selected source, in `art_source/ai/<asset_id>/`.
4. **Convert automatically** with `tools/art/convert_reference.gd`:
   - **Background removal** happens only with an explicit `--background` colour and tolerance. The
     colour is never guessed.
   - Optionally use `--region` (one view of a sheet) and `--trim`.
   - Downscale with **area sampling** or **nearest-neighbour**. `--sheet` writes both at 1×, 2× and 4× for
     comparison. **Area sampling is the preferred initial method**; nearest-neighbour is kept as an
     alternative (owner, 2026-11-01). Both turn small details into neighbouring colours or stray edge
     pixels, so **both need the manual cleanup in step 5**.
   - Map colours to the master palette, without dithering.
   - Make alpha fully opaque or fully transparent.
   - Optionally add a 1 px outline in a palette colour. It is a plain outline; the selective outline
     in §4.2 is finished by hand.
   - The input file is never modified.
5. **Clean up by hand** in Pixelorama or LibreSprite: fake-pixel artefacts, symmetry, faces and
   readability at 1×. Log the time spent and the changes made; these are the human contribution.
6. **Animate from the cleaned master frame** (pose edits). Frames are not generated one by one.
7. **Automated checks** with `tools/art/check_asset.gd`:
   - frame size (sheets must be whole frames) and grid;
   - palette membership;
   - no pure black or white;
   - alpha only 0 or 255;
   - the feet baseline. It is supplied with `--baseline` or a `--meta` file and is never inferred.

   - **pixel_scale:** fails art that was scaled up (every run of identical pixels a multiple of N),
     which is how mixels get in;
   - **frames:** in an animation sheet, each row's frames keep the same top row within 2 px (bob), the
     same horizontal centre within 3 px, and no colour the row's first frame lacks. `--atlas` skips
     this for tilesets and prop atlases.

   Exit code 0 means valid, 1 invalid, 2 usage error. `tools/art/check_ledgers.gd` checks the ledgers
   (step 8), and `tools/art/art_readability.gd` measures greyscale readability in real captures (§4.3).
8. **Review:** the owner approves the asset individually, and its ledger status becomes
   `release-approved`.

`[PROPOSED]` Tooling defaults (free tools only), proven or replaced in M3:

| Step | Proposal |
|---|---|
| Drawing tool | **Pixelorama** (free, MIT licence) or **LibreSprite** (free, GPL-2.0). The tool's licence does not restrict the art made with it. Aseprite is paid and so excluded |
| Source files | `art_source/` (excluded from Godot import by `.gdignore`) |
| Export | PNG at 1×, sprite sheets on a fixed cell grid, one sheet per character per animation set |
| Godot import | Lossless, no mipmaps, nearest filter. Sprite frames set up in `SpriteFrames` resources |
| Naming | `snake_case`: `adrian_walk_down.png`, `tiles_exterior_stone.png`, `portrait_adrian_grief.png` |
| Image generation | **ChatGPT's built-in image generation** (owner decision, 2026-11-01). No other services and no subscriptions. Terms reviewed per §10 before the first use |
| Conversion and checks | **Godot-native GDScript tools** in `tools/art/`, run headless (commands in `CLAUDE.md`): `convert_reference.gd` (workflow step 4) and `check_asset.gd` (step 7). No external dependencies |
| Palette | **`art_source/palette/gravenholm.gpl`** (51 colours, exactly the §3 values; readable by Pixelorama, LibreSprite and GIMP) is the single source. The swatch **`art_source/palette/gravenholm_swatch.png`** sits beside it. It is a reference image, not a game asset, and is regenerated by `tools/art/make_swatch.gd`; a test fails if it drifts from the `.gpl` |

### 11.2 Style spec sheet (M3 outcome: **Mixed**)
`[ESTABLISHED]` (owner, M3 closure, 2026-11-01). The M3 assets and scene are approved and
`release-approved`. **Outcome Mixed:** the standards below are established and proven in a lit scene,
but the generated-reference conversion (§11.1) did not survive 16–32 px. The art that works was drawn as text
pixel maps, not converted. The limitations are in the M3 plan, section 11.

**Source format.** All M3 art is a **text pixel map** in `art_source/` (one character per pixel, legend
symbols naming master-palette colours, `.` transparent; format at the top of
`tools/art/art_pixel_map.gd`). `tools/art/render_pixel_map.gd` renders it to `assets/`. Off-palette
pixels cannot exist, every pixel shows in a diff, and nothing outside Godot is needed. A generated
image may still be used as a **design reference**, but it is not converted into the sprite. Art Claude
writes this way is method `ai-pixel-map` (§10).

| Area | Standard |
|---|---|
| Characters | 32×32 frames; feet on row 31; body about 14–16 px wide (§5.1). Sheets have one row per direction: down, up, right. Left is right mirrored at runtime |
| Animation | Idle 4 frames at **6 fps**; walk 6 frames at **10 fps**, starting on the down (bob) frame so every colour of the row is in frame 0. Bob at most 2 px, centre drift at most 3 px (`check_asset` frames rule) |
| Adrian's ramps | Coat Night 4–6 with Night 1–2 outline; collar lining Crimson 3–4; shirt Bone 1–2; hair and boots Wood 1–4; buttons and details Stone 1–2; skin Vampire skin 2 (base) and 3 (shadow). Warm skin stays for humans (§3.2) |
| Outline | 1 px selective (§4.2), and it must differ in value from what the object stands against |
| Portraits | 64×64, at most 16 colours, same ramps as the sprite |
| Tiles | 16×16, no outline, value contrast only. Street: cobbles, flagstones, kerb, masonry, brick, roof, water, canal edge. Interior: boards, wallpaper, wainscot, wall cap, rug |
| Props | 32×48 cells, bottom-centred, one atlas (`check_asset --atlas`) |
| Interactables | Readable without Senses: a 1 px warm glint; with Senses, the crimson rim (§8.3) |
| Lighting presets | Street ambient (0.40, 0.47, 0.66), lamps `#FFB050` energy 1.0, moonlight `#8397B8` 0.55. Interior ambient (0.36, 0.32, 0.36), one candelabra at energy 1.5, window moonlight 0.3. Smooth falloff; flicker on energy only (6–8%). `[PROPOSED]` (M4; not art-approved; the owner's look at it is deferred to the full-game review): **window glow**, lamp colour `#FFB050` at energy 0.4, radius about 38 px, under each lit street window (`world/lighting/window_glow.tscn`) |
| Checks | `check_asset` (all rules), `check_ledgers`, and the readability metric (§4.3) in normal and Senses states |

**Prompt template for design references** (ChatGPT, owner-run; used once in E1a): the full brief,
style block and gate are in `.claude/plans/m3-e1a-adrian-reference.md`. Keep its fixed parts: 1890s
fictional northern European port city; top-down 3/4 view; front, side and back on a plain flat
background; limited palette; no artist names, game titles or third-party images. E1a showed what a
reference is good for: costume, colours and silhouette. Proportions and pixel detail are drawn, not
taken from it.

### 11.3 As built (M13): the vertical slice's art
Made in M13 by the approved M3 method, **`ai-pixel-map`** (D11): text pixel maps written by Claude with
master-palette colour names, rendered by `tools/art/render_pixel_map.gd`; no generated image was converted.
**Every new file is `candidate` until the owner's M14 review**; nothing here is approved. Ledger rows are in
`assets/ASSET_LICENSES.md`, hashes and Steam classification (Pre-Generated AI content if shipped) in
`assets/PROVENANCE.md`. Layout notes: `art_source/environment/SLICE_ATLAS_NOTES.md` and
`art_source/characters/SLICE_CHARACTER_NOTES.md`.

**Environment** (the Lowtown quay, the Sable warehouse, the HQ re-skinned as a room above a chandler's):

| Atlas | Size | Cell, columns | Count |
|---|---|---|---|
| `assets/environment/slice_docks_tiles.png` | 128×64 | 16×16, 8 | 27 |
| `assets/environment/slice_interior_tiles.png` | 80×48 | 16×16, 5 | 15 |
| `assets/props/slice_docks_props.png` | 256×144 | 32×48, 8 | 17 |
| `assets/props/slice_warehouse_props.png` | 256×96 | 32×48, 8 | 16 |
| `assets/props/slice_hq_props.png` | 256×96 | 32×48, 8 | 14 |
| `assets/props/slice_large_props.png` | 256×128 | 64×64, 4 | 8 |

- The approved M3 atlases are reused where they fit (cobbles, brick, water, canal edge, boards, wallpaper,
  lamp post, crates, door, windows, desk); the new quay tiles are drawn to join them.
- Props are bottom-centred like M3's, with a 1 px outline (Wood 1 on wood, Night 1 on iron); tiles have none.
  Only flames, lit glass and embers use Candle 4–6, so the glow shader keeps exactly those bright.
- Hero props placed: the crane, boats, net racks, the mission bench and Draven's watch box on the quay; the
  timber holding pen and the Factor's desk (`clerk_desk`, also Adrian's desk in the HQ) in the warehouse; the Lowtown chart (the map table), the stove and the
  corkboard in the HQ. The `fireplace` and `settee` are drawn but not placed.
- **Crimson only as story marks:** two pins on the map table, three on the corkboard. The office aftermath
  (`spilled_ink`) is blue-black ink over a closed book, never blood (Q-37).

**Characters** (32×32, laid out as Adrian's: idle 4 frames at 6 fps, walk 6 frames at 10 fps, rows down, up,
right, left mirrored, feet on row 31): the Factor (tall: top on row 1), Ida, Hanne, Bram, the Sable quay guard
and hold keeper, and five captives (the seamstress, and four recolours of one male base). The two enemies also
have a **react sheet** (32×96, right-facing, one frame each): `staggered`, `defeated` and **`wind_up`**, the
weapon drawn back over the shoulder, its own silhouette (§7). No strike frame is drawn; the strike pose and
telegraph carry it.

**Portraits** (64×64, §5.3 tiers): Ida 4 (neutral, wary, determined, relieved), the Factor 3 (courteous,
calculating, afraid), Hanne 1, Bram 1. **The dialogue box shows only the default** (`CharacterData.portrait`,
the file with no suffix); there was no expression mechanism yet, so the other expressions were drawn but unused. **Since M14** a line's `[#face=…]` tag shows them (§5.3).
Clara has no portrait.

**Family accents** (§3.3). **Sable:** charcoal `#1C1A1F` and pewter `#9AA0A8` are master-palette entries and
are used as they are: the guards' charcoal pea coats and pewter buttons, the keepers' pewter tally-tags (the
proposed shape motif), the Factor's charcoal waistcoat and pewter details. Each accent is a single tone, so
folds and shadows come from the Stone and Night ramps. **Draven:** olive drab and iron on the town-watch box on
the quay (planking and a shield-and-chevron plate, no Sable colour).

**Feeding** (Q-37; TDD §9 "Player"): no new frames. Adrian's figure draws in to 6 px from the target over
0.15 s, and the target is tinted **Crimson 5 `#E04A5A` for 0.1 s** at the bite. No particles, no blood on the
ground; a fed enemy lies down like any defeated one.

### 11.4 As built (M14): the redesign's art
Made in M14 for the owner's R7, R14–R20 and the ability addendum (M14 plan E10, E11, E12, E13, E8), by the same method,
**`ai-pixel-map`**. **Every file is `candidate`**: nothing here is approved, and no M3 or M13 file was changed. Ledger
rows are in `assets/ASSET_LICENSES.md` ("M14 … (candidate)"), hashes in `assets/PROVENANCE.md`. Layout notes:
`art_source/environment/M14_ATLAS_NOTES.md`, `art_source/characters/M14_FRAME_NOTES.md` and `M14_ABILITY_NOTES.md`;
the map's generator is `art_source/map/compose_gravenholm.py` (§4F; it replaced `draw_gravenholm.py`, archived
outside the project; the earlier `art_source/ui/map/` was removed).

**Environment kit, pass 1** (R15–R17: buildings as layered architecture, props where they have a reason):

| Atlas | Size | Cell, columns | Count |
|---|---|---|---|
| `assets/environment/slice_facade_tiles.png` | 128×112 | 16×16, 8 | 56 |
| `assets/props/slice_facade_props.png` | 160×96 | 32×48, 5 | 10 |
| `assets/props/slice_quay_props.png` | 288×48 | 32×48, 9 | 9 |
| `assets/props/slice_quay_large_props.png` | 192×128 | 64×64, 3 | 6 |
| `assets/props/slice_fireplace_anim.png` | 384×64 | 64×64, 6 | 6 frames |
| `assets/props/slice_fireplace_flames.png` | 144×16 | 24×16, 6 | 6 frames (drawn for the M13 fireplace; **not used**) |

- **The facade grammar:** a building is stacked from a plinth, wall courses, a cornice, a roofline with chimneys,
  framed doors and windows (lit ones use Candle 4–6, so the glow shader keeps them) and signage.
- **The canal hatch** (R16): `canal_hatch_closed` (an iron grating in a pale granite kerb, the ladder's top rungs
  visible through the bars) and `canal_hatch_open` (the lid upright, the shaft and a glint of water), with an identical
  kerb, on the last quay row above the M13 quay ladder. The kerb's pale edge is what reads against the cobbles.
- **The fireplace** (R7): a brick chimney breast, a timber mantel (a carriage clock, two lit candlesticks, a jar), a
  stone surround with a keystone, an iron grate with logs, a hearth slab and fender; 6 frames at 10 fps in which only
  the flames, embers, the glow on the firebrick and two sparks change. Played as two sprites in step, one through the
  glow shader, with a lamp-coloured `#FFB050` light whose energy follows the flames within 8% (§8.1).
- **The "black mat"** (R14) was the HQ Map-room slot's flat, unlit 40×14 floor mark. `build_site` replaces it: a
  chalked outline, stacked planks, two folded trestles, a rolled chart and a tool box, so the slot says "something will
  be set up here"; it hides once the Map room is built.

**Environment kit, pass 2** (the quay road, the HQ, the warehouse looked empty): `slice_pass2_tiles.png` (128×80, 16×16,
35), `slice_pass2_props.png` (192×96, 32×48, 6 columns, 12), `slice_pass2_large_props.png` (256×64, 64×64, 4). The HQ
gains the bed in a curtained alcove (Moss green curtains: red is reserved), a stove nook with a lit firebox, a steamer
trunk, archive boxes, Adrian's coat on a wall rack by the quay door (its collar's Crimson lining), wall shelves with a
lit candle and a window seat; the middle of the room stays open. The warehouse gains partitions with visible
thickness: **whitewashed brick** (plain brick vanished into the plank floor; lime-washed interior brick is
period-true) and timber with a top rail.

**Characters and effects** (32×32 cells, feet on row 31, left mirrored from right, as Adrian's):
- **Enemy postures** (R19), for both the Sable quay guard and the hold keeper: `_look` (4 frames, head turns),
  `_patrol` (6, a relaxed walk), `_suspicious` (2, leaning toward the noise; the guard holds his lantern up), `_alert`
  (2, combat stance, weapon raised), `_run` (6, the chase gait), `_wind_up` (1 per row, now in four directions) and
  `_interrupted` (2, the jolt and recovery: the flinch). The M13 react poses (`staggered`, `defeated`) stay.
- **Adrian:** `adrian_veil_dissolve` and `adrian_veil_reform` (5 frames per row: the coat frays into **crimson-black
  mist**, mostly Night 1–3 with a small Crimson core held about 5 px above the ground, never a pool; reform has its
  own noise, so it never looks like a rewind); `adrian_feed` (2 frames: an embrace with the head bowed, no mouth, no
  blood; Q-37); `adrian_frenzy_idle` / `_walk` (an aura overlay frame for frame with his idle and walk: a 1 px ring
  and glowing eyes, bright Crimson 4–5 and dim Crimson 2–3 rows swapped every 0.25 s instead of fading alpha).
- **Effects** (`assets/vfx/`): `veil_mist` (a puff left every 20 px of the Veil's path), `takedown_glint` (a small
  crimson plus that flares, above an enemy that can be taken down), `frenzy_on` / `frenzy_off` (a ground ring under
  his feet, nothing reaching more than 20 px out), `grasp_tendril` (a seamless 16 px writhe), `grasp_claw` and
  `grasp_bind` (Night 1–3 strands, Night 5 glints, a travelling Crimson 1–3 vein; the bind's bands leave the enemy
  readable), `blood_bolt` (a crimson shard with a Crimson 5 core and a dark tail) and `blood_bolt_impact` (**motes
  only**, nothing left on the ground; Q-37).
- **Ability icons** (`assets/ui/abilities/ability_icons.png`, 96×32): six 16×16 icons (fangs and a drop; a figure
  breaking into mist; a shard; an eye with a crimson iris; three claw slashes; a tendril with talons), row 0 normal and
  row 1 greyed (Night and Stone only) for the unavailable state, swapped rather than modulated.
  `[SUPERSEDED 2026-11-08: now three icons (Veil, Senses, Feed), 48×32; see "Addendum 3" below. The `blood_bolt`
  and `blood_bolt_impact` effects above were removed with the Bolt. ADR-0020]`

**Code-drawn cues (palette only):** the Veil's cooldown ring at Adrian's feet in Crimson 3 `#8C1A2B`, pulsing Crimson 4
when ready; the Bolt's aim line, three pixels in Crimson 4 (castable) or Crimson 2 (not) `[SUPERSEDED 2026-11-08:
the Bolt and its aim line were removed, ADR-0020]`. The ability bar's slots: an
active ability's border Crimson 4 with a 2 px timer bar; an opening (Feed) blinks Candle 4 and Bone 3; a refusal
flashes Crimson 5 and shakes by whole pixels.

**Enemy stance colours** (shared by the guard's cone, the keeper's awareness ring and the Senses outline): calm Night 7
`#8397B8`, suspicious Candle 4 `#F0A033`, alert Crimson 4 `#B8293D`, each with a second cue (no glyph, "?", "!" and a
posture), so colour is never the only one. The keeper's ring is dotted, with a faint fill.

**Enhanced Senses, as extended** (§8.3): **evidence keeps the approved crimson rim** (Crimson 4→5, with particles);
**an important interactable or character gets a gold rim, Candle 5 `#FFD27A` → Candle 6 `#FFF1C9`, with no
particles**, so the two read apart. Nearby enemies are drawn as a 1 px inner edge of their current frame in their
stance colour, through walls. Trails are Crimson 4 marks with every third one Crimson 3, in a fixed pattern. Senses
lines are Bone 2 `#E8DCC4` text with a Night 1 outline. All on the rim layer, above the dimmed world.

**The takedown cue:** a 1 px rim on the enemy's figure plus the glint and the feed prompt above it: a shape and a
prompt, not colour alone (§9).

**The map of Gravenholm: §4F game-world map** (`assets/ui/map/`; R20; **redrawn as a game-world map, plan §4F,
owner brief OB-2026-11-11 "I am rejecting the latest map redesign", 2026-11-11, `[PROPOSED]`**; both files
`candidate`; the §4E plate and its generator are archived at `R:\repos\bas-archive\m14-map-v2\`). The plate is a
**game-world map**, not a city plan: a place you could walk into, with buildings you recognise at a glance, in the
spirit of a friendly game's world map (principles only; no building, colour, asset or setting is copied).
- **Plate:** `gravenholm_map.png` (400×224, 1:1, never panned), drawn by `art_source/map/compose_gravenholm.py`
  (method `ai-pixel-map`).
- **Ground, not paper:** grass (Moss 3, with Moss 2 tufts and a few flowers), a dark wood on the north edge (Moss 1
  floor under crowns), pale fields and allotments north and east (Bone 1, Vampire skin 1 and 2), sand and rock at the
  shore, stone quays. The world runs to the edges; no border, cartouche or scale bar; one small compass in the sea.
- **Buildings in elevation:** each shows its front wall (windows, door) under its roof, on top-down ground, with a
  1 px dark outline (Night 1) and a short shadow to the south-east. Light comes from the top left.
  - **Landmarks, about twenty, each its own silhouette (24–60 px):**
    - Old Town: the cathedral (twin spires, rose window, portal, nave roof and flèche); the great square (about
      70×44, the brightest open space) with the fountain, striped market stalls and café parasols; the brick
      newspaper office (clock lantern, mansard, blank sign band, press chimney).
    - The Heights: the council hall's clock tower; the opera's green dome and pedimented portico; the bank's
      columned temple front; three walled estates (an Italianate villa, a Gothic revival mansion, a classical
      mansion with a parterre); the tree-lined avenue; the park with pond and bandstand.
    - Scholars' Hill: the university quad (ranges round a lawn, gate tower, chapel spire); the library's dome; the
      observatory on its rock; the hospital's long wings; the asylum behind its wall among dark trees.
    - The Garrison: barrack blocks round the sandy parade ground; the turreted watch house; the armoury, stables
      and east gate; the five-bastion star fort on the headland.
    - Lowtown Docks, the harbour: four warehouses, each different in length, roof and colour; iron cranes;
      timber piers; a brig, a steamer and a sloop; the lighthouse on the breakwater.
    - Lowtown Docks, the canals (the playable slice's quay, `docs/quests/quest_slice_factors_books.md`): two narrow
      canals (3–4 px of Night 6/7 with stone edges and footbridges), one west-east into the river mouth by the
      harbour, one south to the sea. Along the first, a cobbled quay with, west to east: the canal terraces, the
      seamen's mission (porch and bench), the tavern (hanging sign, warm window), home above the chandler's (masts in
      view), the watch box (a booth with a lamp), a crane, moored lighters, and the brick warehouse with dark upper
      windows, a grey gate and its fenced yard at the quay's east end. All ordinary anonymous buildings (Q-51). Over
      the canal: a green with nets drying on poles, the fish market's open shed, the shipyard's hull on the slip.
  - **Background houses:** about forty-five, every one placed by hand, never a fill: crow-stepped, pointed,
    half-timbered, tall narrow, hipped, mansard and turreted townhouses, with slate (Night 3–4), tile (Skin start
    2–5) and lead (Stone 3–5) roofs.
- **Composition `[PROPOSED]`:** Old Town in the centre as the focal point: the square, its ring of townhouses, and
  the filled moat as a tree-lined promenade ring with one curved stretch of water kept on the east. The river runs
  down the west side of Old Town to the harbour; the Heights lie west and north-west, Scholars' Hill north-east,
  the Garrison east and south-east, Lowtown south and south-west round the harbour.
- **Paths:** a few, 2–3 px: packed earth (Vampire skin 2) with a darker edge (Vampire skin 3) between real
  destinations; cobbles (Stone 4, Stone 3 edge) only in Old Town and the docks. Three bridges over the river, one
  over the moat, footbridges over the two canals.
- **Open space on purpose:** the square, the park, the parade ground, the fields, the promenade, and a calm patch of
  open ground under each district name and its seal (the name's anchor sits on it, on land of its own district).
- **Contracts with the run-time layer:** Night 6 and Night 7 are water and nothing else, and all water is Night 6 or
  7 (the generator refuses to write otherwise); no Night 5, crimson, Candle 3 or 4 (home, the mission ring) or §3.3
  family colour on the plate. The one candle tone used is Candle 2, in the cathedral's rose window.
- **Q-51 on the plate:** no text at all. Private and everyday places (Adrian's rooms above the chandler's, the Sable
  warehouse, Draven's watch box, the Anchor, the mission, the terraces, the fish market) are ordinary anonymous
  buildings; only the overlay marks them.
- **Method:** the generator draws the ground, water and paths, then stamps buildings from a small architectural
  grammar (walls, window rows, gables, roofs, towers, spires, domes, colonnades) from an explicit placement list,
  back to front, then trees. A fixed hash varies small details, so a run is repeatable. `--data` writes the district
  anchors and each place's footprint (the union of what was drawn for it) and position (its centre) into
  `content/world/gravenholm_map.tres`, and refuses if one would fall off its own district.
- **District mask:** `gravenholm_districts.png`, never shown, the same five colours. **Every edge follows a
  feature the plate draws**, never a straight line across grass (an edge inks solid when its district is selected):
  the river; the Lowtown street (Heights | Lowtown); the promenade ring round Old Town; a hedgerow from the woods to
  the ring (Old Town's cathedral meadow | Scholars' Hill); a cobbled lane from the river bridge to the promenade
  (Old Town | Lowtown); the east road (Scholars' Hill | Garrison); a cobbled lane from the promenade down to the east
  quay (Lowtown | Garrison). Sea, harbour, river and moat are transparent; the canals and the pond belong to their
  districts. The mask is sampled at pixel centres, and the generator refuses a district fragment under 30 px.
  The water check runs both ways: no Night 6/7 on land except the fountain, and no other colour on water except
  where something stands on it (a bridge, a pier, a boat, the mole, smoke).

> **Superseded (2026-11-11, by §4F):** the owner rejected the §4E plate below: better rendering, but still an
> illustrated city-planning map. Kept as a record.

**The map of Gravenholm** (`assets/ui/map/`; R20; redrawn for addendum 2, plan §4B F6; **redrawn again as an
illustrated plate, plan §4E, 2026-11-11, `[PROPOSED]`**; the addendum 2 town plan is archived outside the project).
The plate is an illustrated, hand-made-looking map of the **whole town**, in the spirit of a friendly town map, of
environmental pixel art and of antique cartography (principles only, nothing copied). It does not read as a zoning
diagram: no grid of blocks, no hatching, no repeated texture.
- **Plate:** `gravenholm_map.png` (400×224, 1:1, never panned), drawn by `art_source/map/draw_gravenholm.py` (method
  `ai-pixel-map`, `candidate`).
  - **Composition `[PROPOSED]`:** the sea to the south and south-east; the harbour basin in the middle of the south
    shore, between Lowtown's mole (with a lighthouse) and the Garrison's headland (with the star fort).
    - **The river** curves down from the north between the Heights and Scholars' Hill.
    - **Old Town** is an island between the river and the old moat, which loops east from the river to the harbour.
      The great square is its open hub round the old well, under the cathedral, with the cafés on its south side.
      Its five main streets leave it by bridges: west to the Heights and Lowtown, north to the hill, east and
      south-east to the Garrison, south to the quay.
    - **The Heights** sit on a plateau whose wooded escarpment falls to the escarpment road.
    - **Lowtown** lies below, between two curving canals with walks and bridges. Its north quay carries four
      warehouses, and a quay bridge crosses the river mouth to Old Town.
    - **The Garrison** is south of the east road; **Scholars' Hill**, with the observatory on its summit, is north
      of it.
  - **District edges follow streets and water:** the river, the moat, the harbour, the escarpment road (Heights and
    Lowtown) and the east road (Scholars' Hill and the Garrison). Lowtown is about a fifth of the land (19.9%).
  - **Style:**
    - **Ground and streets:** ground on parchment (Bone 2), with relief shade on the slopes facing away from the
      top-left light (Vampire skin 1, Bone 1) and the paper aging toward the border. Streets are pale and top-down
      (Bone 3). Country roads are cased.
    - **Roofs:** each building is drawn in a three-quarter bird's-eye view (lit slope, shaded slope, a facade row).
      Small clusters along the streets in each district's roofs:
      - Old Town: terracotta, dense, crooked lanes;
      - the Heights: pale slate villas in rows fronting their streets, three walled garden estates, groves in the
        back gardens;
      - Lowtown: dark brown terraces and grey warehouses;
      - the Garrison: lead-grey long ranges in an orderly layout;
      - Scholars' Hill: its precincts (university, hospital, asylum) with terraces only along its two roads,
        groves and open slope between.
    - **Calm, not speckle:** trees only as groves, the park, the cathedral close, the escarpment wood and the
      boulevard's avenue (no lone tree); no stray single pixels on the ground; no road spur that leads nowhere;
      calm ground under each district name and its seal.
    - **Landmarks:** distinct silhouettes:
      - the cathedral (west tower and spire, lead nave, transepts, apse);
      - the opera (a dome over a colonnade, its piazza);
      - the council (four ranges and a clock tower);
      - the bank (a pillared portico);
      - the watch house (a yard and a lookout);
      - the barracks round the parade ground, and the star fort with its glacis;
      - the university (a lawned quad, a chapel spire, a gate tower);
      - the hospital (a corridor block with ward wings);
      - the observatory (a dome with its shutter on a round terrace);
      - the asylum (walls round a long block);
      - on the quays: cranes, warehouses, jetties and boats.
    - **Water:** tinted Night 7, with a Night 6 shore line, Night 6 canals and a deeper Night 6 open sea. Highlights
      are a few short Stone 5 glints. Quays, the river and the moat have stone coping (Stone 4); the open sea has
      sand and rock.
    - **Furniture:** a restrained aged-paper border, a small eight-point compass rose, a scale bar, and a title
      cartouche reading GRAVENHOLM in a 5 px capital face. That title is the only text on the plate.
  - **Contracts with the run-time layer:**
    - Night 6 and Night 7 are water and nothing else (the overlay never tints them).
    - The plate uses no Night 5 (Adrian's pin), no crimson (the mission ring), no candle (home) and no §3.3 family
      colour, so the knowledge layer and the markers never compete with it.
    - Calm ground (no buildings) is kept under each district name's anchor.
  - **Q-51 on the plate:** it shows only public geography and public landmarks. Private and story places (Adrian's
    rooms, the Sable warehouse, Draven's watch box) are ordinary anonymous buildings, and so are the everyday places
    (the Anchor, the mission, the terraces, the fish market). Only the overlay marks them.
  - **Method:** a Python drawing aid places palette symbols in order:
    1. ground and relief;
    2. water and shores;
    3. streets and bridges;
    4. landmarks;
    5. roofs packed along the streets per district;
    6. the named ordinary houses;
    7. trees, shadows and boats;
    8. the border, compass, scale bar and cartouche.

    A fixed hash and smooth value noise give the variation, so a run is repeatable. `--data` writes the district
    anchors and the places' positions, footprints and `drawn` into `content/world/gravenholm_map.tres`;
    `tools/art/render_pixel_map.gd` renders the PNGs.
- **District mask:** `gravenholm_districts.png`, never shown, with the same five colours. The sea, the harbour, the
  river and the moat are transparent, so each district ends at its bank; the canals belong to Lowtown.
- **Map lettering:** dark ink (parchment backing per the renderer).
- **Knowledge is drawn at run time** (`ui/map/map_overlay.gd`). **Family colours are the §3.3 accent pairs unchanged.**
  - Confirmed: a 2 px two-tone ribbon inside the district edge, plus a wash. The wash blends with transparency, so the
    composite leaves the palette, as lighting does; the plate itself stays on the palette.
  - Contested: the two tones alternate every 3 px.
  - Rumoured: a broken dark ribbon and a sparse hatch.
  - Unknown: faded parchment.
  - Water is never washed. Land boundaries are a dashed ink line.
- **Markers:**
  - Visited places are inked solid, and heard-of places get a dotted outline.
  - Home is a candle mark.
  - One mission ring, thin crimson with a pennant beside it, never covering its building.
  - A family seal appears only once the holder is named.
- `map_icons.png` and `map_overlays.png` were removed.

**Addendum 2: the interface and combat art** (plan §4B; all `candidate`):
- **The UI follows a role-based hierarchy** (`PixelUi.Role`): Bone 3 primary, Bone 2 body, Bone 1 secondary, Stone 4
  optional or read, Candle 4 story, Candle 5 interactive, Crimson 5 warning, Moss 3 completed, Stone 3 unavailable,
  Crimson 4 vampiric.
- **Over the world during play** (the HUD, the tracker, the ability bar, the prompt, hint cards, the dialogue box):
  - no border and no corner accents;
  - text gets a 1 px Night 1 shadow;
  - cards are Night 2 at 86% opacity.
- **Modal menus keep §9's frame.** The journal is a field notebook: no border, the current tab Bone 3 with a 1 px
  crimson underline.
- **The HUD:** a heart and a blood drop with thin bars instead of the 122×51 panel. §9's HUD box is superseded.
- **Claws:** `assets/characters/adrian/adrian_claw.png`, 9 frames: anticipation, rake and follow-through in the down,
  up and right rows. The second swing mirrors them, so the hands alternate.
  - Trail: three parallel 1 px streaks at chest height, Bone heads (Crimson on the heavy third) with a Crimson 3 tail,
    about 4 frames.
  - A landed hit adds a short rake mark and 2–3 crimson flecks.
- **Feeding:** `adrian_feed.png` gains a grab column (hands out, talons open). The bite keeps the Crimson 5 flash and
  adds four flecks, crimson motes stream into Adrian while he drinks, and a gain ring closes it. Nothing is left on
  the ground (Q-37).

**Addendum 3: the notebook, the board and the three abilities** (plan §4C; all `candidate`):
- **The journal is an open notebook,** drawn by code at run time from palette pixels (no PNG):
  - two aged-paper pages with grain, foxing and shading toward the spine, a dark gutter and a red ribbon;
  - paper index tabs;
  - ink-coloured text mapped from the roles (`PaperInk`, contrast 4.6:1 or more);
  - red underlines and ink rings, never a second font.
- **Documents** are a pinned paper sheet (`ui/document/`), the same in Notes and in the world.
- **The map** marks Adrian's place with a blue-ink pin and a pale halo, distinct from the crimson mission ring.
- **The operations board:** a dark cork tile in a wood frame (`assets/ui/hq/board_surface.png`, procedural). Choices
  are pinned paper cards; information is written on the cork.
- **Ability icons:** now three (Veil, Senses, Feed), 48×32.
- **Removed with their abilities:** the Blood Bolt, Grasp and Frenzy VFX and the frenzy sprites (archived outside the
  project).
- **Blood Veil:** a frayed Night 3–4 and crimson mist ribbon, a burst on dissolving and mist drawn back on reforming
  (`veil_trail.gd`).
- **Enhanced Senses:** a thin dotted crimson ripple from Adrian's feet; the dimming and reveals spread with it.
- **Feeding:** a gulp frame and a release pose with crimson eyes (`adrian_feed.png`, derived by code); the target
  pales as it is drained.
- **Guards:** an investigating guard's cone is Candle 3, and its glyph is "??".

**Addendum 4: character identity** (plan §4D H2, H9; all `candidate`; §5.3, §5.4, §6.1):
- **The slice's thirteen NPCs redrawn** (the Factor, Ida, Hanne, Bram, the lamplighter, the fishwife, two dockhands, five
  captives): signature silhouettes, characterful idles, and new `<name>_gesture.png` and `<name>_startle.png` sheets
  (32×32, rows down, up, right). The idle and walk sheets replace the M13 and population drawings (archived outside
  the project). Written by `art_source/characters/drawing_aid_identity/`; every sheet passes `check_asset` (all rules).
- **Thirteen expression portraits** (pass 2, bold shapes): the Factor angry, startled and grim; Hanne grim, warm (a laugh)
  and afraid; Bram afraid, warm, angry, grim and startled; Ida sly and afraid. Wired with the M13 variants through
  `CharacterData.expressions` and the `[#face=…]` tag.
- **Pass 2** (the lead's review against the owner's bar): build and height varied for the four principals (§5.4), three
  captives given a readable silhouette feature, the expressions redrawn; pass 1 archived outside the project.
- **The map** names the great square and seven everyday places (§6.1); the plate is unchanged.
- Contact sheets: `reports/m14/identity/identity_before_after.png`, `identity_portraits.png`.

#### As built (M14 §4G, F3): roster dossiers and the map's marks and filters
All `candidate`; Claude decided (delegated) within §9; for the owner's hands-on review. Provenance and hashes:
`assets/PROVENANCE.md` "M14 roster (candidate)".
- **The roster** (`ui/hq/roster_panel*`): the M10 popup became a 592×322 dossier screen in the §9 panel style (Night 2,
  a 1 px Bone 1 border, Crimson 3 corners).
  - **Left:** a list of 184×44 cards, each with a 32×32 face (the portrait's face, cropped at 1:1, never scaled), the
    name, kind and role, and the state.
  - **Right:** a 376×256 dossier on Night 1. It has the 64×64 portrait in a 66×66 Bone 1 frame, the name in the title
    size and who they are.
  - **Sections:** Now, Standing and Lately, each a small Candle 4 heading over Body text, then the actions.
  - **Selection:** a `>` cursor and Primary text; an action that can't be taken now is in Unavailable.
  - **Fixed:** every label has a fixed rect and line limit, so nothing moves.
- **Portraits:** the dossier reuses each character's own bust (`CharacterData.portrait`, M13 and M14 identity), so a
  face is the same in dialogue and on the roster. Two new stand-ins (`art_source/portraits/draw_roster_stand_ins.py`):
  - `portrait_unseen_contact.png`: the quay contact is never seen, so the dossier shows their letter, an ink hand
    signed with a drawn fish;
  - `portrait_no_likeness.png`: a faceless hooded shape in the night blues, for anyone without a portrait.
- **The map's new marks,** each its own shape so none reads as another (§9 "never colour alone"):
  - **a lead:** a Night 2 tag with a Candle 4 question mark and a Bone 3 rim, its tail on the place. It echoes the
    guards' "?";
  - **a safehouse:** a square ink-framed Bone 3 badge with a lit candle house, in place of the place's diamond;
  - **an informant:** an ink eye on a Bone 3 halo, under the district's seal, left of its name.
- **The legend is the filter row:** You, Missions, Leads, Places, Territory and Your people, each with its marks on a
  parchment scrap.
  - **Hidden:** the scrap fades to about a third and is struck through with an ink diagonal, and the word turns
    Unavailable.
  - **Focus:** corner brackets, Bone 3 at the chart table and ink in the notebook.
  - **The plate is unchanged** (the §4F game-world map), and so are the names, boundaries, band, ring and pin.
- Captures: `reports/m14/fun_ux/before/` and `reports/m14/fun_ux/after/`.

#### As built (M14 §4G, F1): combat, feeding, Blood Veil and Senses readability

Code-drawn, whole palette pixels, no new image files (§8.3: particles at 1×, no bloom or blur; Q-37 restrained,
nothing left on the ground). Everything here is `[PROPOSED]` presentation for the owner's review; nothing approved.
- **Impact by outcome** (`systems/combat/fx/impact_burst.gd`): the stagger bursts a broken ring of ten 3 px dashes to
  15 px, squashed to the ground, Crimson 5 then Crimson 4 (past the body, so the Bone 3 hit flash can't hide it); the
  kill throws four streaks to 18 px (the longest along the blow), Crimson 5 then Crimson 3, round a 2×2 Bone 3 core.
  The claw rake and flecks moved 4 px to the struck side.
- **The two falls** (`actors/enemies/enemy_fall_look.gd`; the existing `defeated` frames and idle frames, sheared and
  moved like the H6 stagger): a death reels with its top thrown 5 px along the blow, buckles 3 px, drops with a 1 px
  bounce and a Stone 4 dust puff, head along the blow. A drained body sags 3 px, folds 3 px toward Adrian, lies head
  toward him, is drawn drained of colour and rises 1 px every 2.2 s. **QA S3 (the Stone 5 multiply only darkened it and
  didn't read at 1×):** the drained figure is a palette swap, every coloured pixel moved to Stone 2, 3, 4, 5 or Bone 2 by
  its brightness lifted one step, the Night 1 outline kept (`EnemyFallLook.drained_image`). Capture at 1× and 3×:
  `reports/m14_f1/after/fun_s3/fun_bodies_{1x,3x}_dead_left_drained_right.png`.
- **Enemy tells** (`strike_telegraph.gd`): the wind-up outline turns Crimson 5 with 4 px corner brackets for its last
  0.15 s; the strike is a 1 px Bone 3 slash with a Crimson 4 tail across the area. The telegraph draws at z 90, above the
  characters. The opening after a strike holds the figure 2 px along it, leaned 2 px, 1 px low, easing back.
- **Blood Veil's evade:** four crimson motes a side flung out across the blow at his chest, Crimson 5 then 3, 0.24 s.
  **A torn-off feed:** two short crimson strands whipping away from the neck, 0.22 s.
- **Senses' investigation marks** (`world/components/senses_*.gd`; three appended rim kinds in `SensesRim`):
  footprints in Bone 2 fading to Bone 1 and Stone 4 (a toe pixel points the way); scuffs in Bone 1 with a Bone 2 head;
  a forced latch's jagged Bone 3 scratch and a pale DISTURBANCE rim (Bone 1 toward Bone 3); a dropped item's pale rim and
  a blinking Bone 3 glint; a suspicious object's amber SUSPICIOUS rim (Candle 3 toward Candle 4) and a 3×5 Candle 4 "?"
  backed by Night 1; a threat's creeping dashed Crimson 3 ring (every fourth dash Crimson 4) and a small "!"; a detail's
  rising wisps (Night 7 cold, Candle 4 warm, Bone 1 scent) under its line; a lead's LEAD rim (Bone 3 toward Crimson 5)
  and a 5 px Bone 3 diamond with a Crimson 5 heart. Each carries a shape as well as a colour (§9).
- Captures: `reports/m14_f1/before/` (the existing harnesses on the old code) and `reports/m14_f1/after/`
  (`tests/m14/fun_combat_capture.tscn`, `fun_senses_capture.tscn`).
---

## 12. Asset review checklist

Run this on every new asset or set sample:

- [ ] Master palette (or remapped onto it), with no pure black or white
- [ ] 1× scale on the 16 px grid, no mixels
- [ ] Top-down 3/4 perspective matches existing tiles
- [ ] Outline style matches §4.2
- [ ] Characters: 32 × 32 canvas, feet on the baseline, readable silhouette
- [ ] Passes the greyscale readability test in a real lit scene
- [ ] Looks right under night ambience **and** near a warm light
- [ ] Licence verified on the asset's own page, allows commercial use and modification, and is recorded
      in `assets/ASSET_LICENSES.md` with proof and attribution text
- [ ] Production method (§10) and status recorded. Assets made for the project have a provenance entry
      with human modifications and the Steam classification (uncertain cases flagged). Individual
      approval before release. Placeholders are flagged

---

## 13. Change log

| Date | Change |
|---|---|
| 2026-11-11 | M14 plan §4F (owner brief OB-2026-11-11 "I am rejecting the latest map redesign"): §11.4 the map of Gravenholm redrawn as a game-world map: living ground running to the edges, about twenty individually drawn landmarks and about forty-five hand-placed houses in elevation with outlines and shadows, a few paths between destinations, Old Town's square as the focal point inside a promenade ring, calm ground under each district name. New generator `art_source/map/compose_gravenholm.py`; the §4E text is kept, marked superseded. All `[PROPOSED]`; both files `candidate`; no established standard changed |
| 2026-11-11 | Decision-status reconciliation (knowledge-base framework, agent D1): header in the Authority/Status/Last reviewed form; the "Version 0.1 … draft" line, the M3-test tag definition and the "Nothing visual has been made yet" box marked superseded in place; §7's Dash and Cast ability rows, the M8 bolt note and "Frenzy frames", §9's M8 HUD with its Blood row, §11.4's six icons and the Bolt's aim line, and §14.7's Grasp, Frenzy and Bolt sounds marked superseded (ADR-0018 to ADR-0021). No art standard changed |
| 2026-11-11 | M14 plan §4E (owner brief OB-2026-11-11): §11.4 the map of Gravenholm redrawn as an illustrated plate of the whole town. It records the recomposed geography (a curving river, Old Town's island between the river and the moat round the great square, Lowtown's canals and quays, the fort's headland), the three-quarter roof style per district, the landmark silhouettes, the water and furniture, the plate's colour contracts with the overlay, Q-51 on the plate (private places anonymous; no text but the cartouche title) and the method. The district mask was regenerated with the same colours. All `[PROPOSED]`; both files `candidate`; no established standard changed |
| 2026-11-11 | M14 addendum 4 (plan §4D H2, H9): §5.3 expressions in dialogue (`[#face=…]`, seven names, what is drawn; the Factor and Hanne exceed their tier budgets, for the owner); §5.4 character identity (principles and a visual brief per slice character); §6.1 Gravenholm as a town (district identities, the great square as a major future place, the map's new places); §11.4 addendum 4 (thirteen NPCs redrawn with gesture and startle sheets, eight expression portraits). All `[PROPOSED]`, every file `candidate`; no established standard changed |
| 2026-11-08 | M14 addendum 3 (plan §4C): the notebook journal and document sheet (code-drawn paper), the map's "you are here" pin, the cork operations board, three ability icons, the Veil mist, the Senses ripple, the feed gulp and release frames, the investigating guard's colour; the Bolt, Grasp and Frenzy art removed. Every file `candidate`; no art standard changed |
| 2026-11-08 | M14 addendum 2 (plan §4B): the map redrawn as a town plan (§11.4; the icons and overlays sheets removed); the role-based UI hierarchy and the borderless in-play UI (the §9 HUD box superseded); the claw sheet and feed grab, with claw trails, rake marks, flecks and feed motes. Every file `candidate`; no art standard changed |
| 2026-11-07 | M14: §11.4 "As built (M14)" added: the environment kit (passes 1 and 2: facades, quay, the canal hatch, the animated fireplace, the build site that replaced the "black mat", the HQ's home pieces, whitewashed partitions), the enemies' posture and flinch sheets, Blood Veil, feeding and Frenzy frames, the ability effects and icons, the map of Gravenholm with its icons, sigils and the §3.3 family colours unchanged, the enemy stance colours, the gold "important" Senses rim beside the crimson evidence rim. §7 and §8.3 point to it; the M8 dash streak and Shadow Step flicker are marked removed. §14.2 and §14.7: no ticking clock (owner, R6), fire only where seen, the typing tick and the ability sounds. Every file `candidate`; no art standard changed |
| 2026-11-04 | M13: §11.3 "As built (M13)" added: the slice's six environment and prop atlases, the character sheets and enemy react poses (with a drawn wind-up), the portraits (expressions drawn; only the default shown), the Sable and Draven accents as used, and the feeding flash (Crimson 5, 0.1 s). Method `ai-pixel-map` (D11); every new asset `candidate` until the owner's M14 review. No art standard changed |
| 2026-11-03 | M12: §14.7 "As built (M12)" added (the sources, the one placeholder, the location profiles, `[PROPOSED]` volumes, what to listen for at M14); the M12 menus added to §9 (pause 208×112 with an Audio row; audio settings 240×128). Nothing approved; no art or audio standard changed |
| 2026-11-03 | §14 added: the audio direction (Q-24, Q-25), the owner's cozy-atmosphere direction, audio sourcing and licensing, and the audio review checklist (M12) |
| 2026-11-02 | M8: greybox combat as built added to §7 (no new frames; code-drawn attacks, bolt, dash and Shadow Step; enemy figures and their colours; the wind-up's own tell), §8.3 (hit flash Bone 3 on enemies and Crimson 5 on Adrian, hit-stop on hits Adrian lands, whole-pixel shake 2 px / 0.2 s and 1 px / 0.12 s, 1×1 sparks, no damage numbers, the Senses tell rim and its exception to the occlusion rule, the sight cone with its off-palette blending flagged) and §9 (the 122×36 HUD with words and bars, hidden under menus; the "?" and "!" alert glyphs). Nothing art-approved; visual review deferred to the full-game review. No art standard changed |
| 2026-11-02 | M7: Enhanced Senses as built in the game added to §8.3 (the M3 look ported unchanged, only marked clues rimmed, the rim hidden while a character covers the clue, the M3 warm glint not ported); the journal as built (560×288 box, 168×236 list, 360×236 details, 15 px rows, 3 px scroll bars with their space always reserved, `[x]` and `[-]` objective marks) and the debug menu's two pages added to §9. No art standard changed |
| 2026-11-02 | M6: the menus as built added to §9 (sizes, panels, the `>` cursor, short key labels, confirmations defaulting to Cancel), with a note that the debug menu is a developer tool, not styled for release. No art standard changed |
| 2026-11-02 | M5: the dialogue box as built added to §9 (sizes, the `>` cursor, 40 characters per second, colours, the empty portrait slot), with a note that M5's NPCs are greybox drawn in code, not art. No art standard changed |
| 2026-11-01 | M4: a `window_glow` light preset (a small steady spill under lit street windows) added to §11.2 as `[PROPOSED]`. It stays `[PROPOSED]` and is not art-approved: the owner accepted M4 on 2026-11-01 and deferred the look to the full-game review |
| 2026-11-01 | **M3 approved and closed by the owner.** All M3 assets approved. D11 decided: method `ai-pixel-map` (AI-authored pixel maps, deterministically rasterized), Steam Pre-Generated if shipped (§10); `ai-referenced` now means person-drawn pixels only |
| 2026-11-01 | M3 completed by Claude, outcome **Mixed**, pending the owner's review: style spec sheet (§11.2); readability metric with its timing disclosed (§4.3); outline finding (§4.2); smooth light falloff (§8.1); Enhanced Senses as built (§8.3). All M3 assets are `candidate` |
| 2026-11-01 | First version from the Milestone 1 brief. All standards are proposals pending the M3 art test |
| 2026-11-01 | M3-T1 approved by the owner. Area sampling is the preferred initial reduction method and nearest-neighbour the alternative, with manual cleanup after both (§11.1). Dark clothing on dark floors needs deliberate palette design (§4.3). The synthetic test fixture showed the conversion's limits, not production-art quality |
| 2026-11-01 | M3-T1: master palette file and swatch in `art_source/palette/` (§11); conversion and check tools described in §11.1 |
| 2026-11-01 | Q-05 and Q-26 decided (§1): the 1890s; a fictional northern European port city with period-inspired gothic architecture. ChatGPT data controls rule added (§10) |
| 2026-11-01 | Owner corrections: reference images come from ChatGPT's built-in image generation; assets are classified by **actual production method** (generative AI, AI-assisted, procedural, human-made), with uncertain Steam cases flagged for review rather than every code-made asset being treated as generative AI (§10). The provenance ledger is now `assets/PROVENANCE.md` and covers all assets made for the project |
| 2026-11-01 | Owner decision: **AI-assisted art pipeline** at $0. AI-generated artwork may become final assets after individual review. New provenance ledger, reference rules, service-terms review, copyright and Steam disclosure notes (§10). Conversion workflow (§11.1). Store-page and marketing use is open (Q-52) |
| 2026-11-01 | Owner decision: **$0 art budget**. The hybrid pipeline is replaced by free, commercially usable assets with per-asset licence checks, plus labelled original placeholders where free assets do not fit (§4.4, §10, §11). Portrait may be a placeholder (§5.3). Free tools only (§11) |
| 2026-11-01 | Owner decisions: hybrid art pipeline (later replaced, see above) (§4.4, §11), AI-generated image policy (§10), visual references (§1), Enhanced Senses as the M3 effect (§8.3), one Adrian portrait in M3 (§5.3) |
| 2026-11-01 | M2 trial findings added to §8.1: lighting limits and leaks, unshaded flames, and pixel snapping with a whole-pixel camera keeping light bands and sprites stable in motion (TDD §2.1–2.2) |

---

## 14. Audio direction

`[ESTABLISHED]` (owner, 2026-11-03: Q-24, Q-25 and the cozy-atmosphere direction; GDD §1A.3a). Built from M12.

### 14.1 Emotional identity
- Gothic dark fantasy that is also **cozy, comforting, beautiful and relaxing**: welcoming places,
  melancholic beauty, mystery, supernatural tension, and *occasional* genuine dread.
- Never relentlessly dark, grim, oppressive or sinister. Gothic is not depressing; cozy is not childish.
- Gravenholm sounds like a beautiful, functioning 1890s town with something deeply wrong underneath, a
  place players enjoy returning to.
- **One cohesive identity:** few sources with a consistent style. Never mix unrelated styles to fill a gap;
  a labelled placeholder is better than a mismatch.

### 14.2 By place
| Place | Music | Ambience | Feel |
|---|---|---|---|
| **The HQ** | Warm, gentle chamber music | Fireplace, room tone, small lived-in sounds | Home: familiar and safe |
| **Streets and residential areas** | Gentle piano and strings | Rain, wind, harbour, distant bells, warm gas lamps | Atmospheric and inviting; **no constant ominous drones** |
| **Interiors** | Quiet and intimate | Fireplaces (only where a fire is seen), wooden floors, quiet room tone; **no ticking clock** (owner, M14 R6) | Warm and close |
| **Supernatural places** | Lower tones, unusual textures, restrained | Subtle unsettling drones and effects | Introduced gradually; the contrast with ordinary Gravenholm is intentional |
| **Combat and danger** | Tense and energetic | — | Threatening while it lasts; calmer soundscapes return after |

### 14.3 Music
- Restrained gothic chamber music: strings, piano, organ, subtle low drones. Acoustic, period-plausible
  instruments; no synth leads, rock or modern electronic textures (restrained drones excepted).
- Changes fade: a track fades out completely before the next fades in. Two tracks are never heard together,
  and nothing cuts abruptly.

### 14.4 Sound effects
- **Combat is clear, distinctive and readable.** An enemy's wind-up has its own sound, distinct from every
  other, and is always visible too.
- **No essential gameplay information is carried by audio alone:** every cue that matters has a visual
  counterpart (the wind-up, the guard's alert, first light). Captions for sounds come in M18.
- **Voices:** no dialogue voice acting (Q-25). Non-verbal vocalisations (breathing, grunts, pained gasps,
  combat effort) are sound effects.
- Variation without randomness: each sound cycles through its recorded variations and pitch steps.

### 14.5 Sourcing and licensing (owner, 2026-11-03)
- Free audio under **CC0**, **CC-BY** or **OGA-BY** (credit for the last two), with the licence verified on
  the asset's own page and allowing commercial use and modification. Sources that need an account are not
  used. Ripped, unverifiable, NC, ND and personal-use-only audio is prohibited; paid audio needs separate
  approval.
- **No AI-generated audio** (music, effects or voices) without a separate owner decision.
- The §10 process applies unchanged: a row in `assets/ASSET_LICENSES.md` (third-party audio enters as
  `candidate`; only the owner sets `release-approved`), licence proof archived outside the build
  (`art_source/audio_licences/`), and credits for every attributed item.
- **Placeholders:** procedural sounds made by a project tool, under `assets/placeholder/audio/`, recorded as
  `procedural` in `PROVENANCE.md`, never presented as production audio.
- Formats: any Godot imports natively (`.ogg`, `.wav`, `.mp3`), kept as published; no transcoding tools are
  used. Prefer `.ogg` for new loops (`.mp3` can leave a small gap at the loop point) and `.wav` for short
  effects. As built in M12 the music is `.mp3` (§14.7).

### 14.6 Audio review checklist
- [ ] Fits §14.1–14.2 for its place: inviting where ordinary, unsettling only where supernatural
- [ ] Consistent with the rest of the set (instrumentation, recording character, loudness)
- [ ] Loops cleanly where it loops; never two music tracks at once
- [ ] Gameplay cues are distinct and also visible
- [ ] Licence verified, proof archived, ledger row and credits complete; no AI-generated audio
- [ ] Owner's individual approval before release (`release-approved`)

### 14.7 As built (M12)
Built in M12 (TDD §9 "Audio (M12)"; the files, sources and licences are in `assets/ASSET_LICENSES.md`, the
reasons for each choice in `tools/content/build_m12_audio.gd`). **Claude cannot listen:** every file was
chosen from its page's description, instrumentation, tags and duration, and **nothing is approved**. Every
third-party file is `candidate`; the owner judges the sound at M14.

**Sources, few and of one character** (§14.1):
- **Music: Kevin MacLeod's chamber pieces, via Wikimedia Commons, CC BY 3.0** (credited). One composer and
  performer, one palette (piano, cello, low strings, harp, celesta):

  | Id | Piece | Why (from its page) |
  |---|---|---|
  | `mus_hq` | "Reawakening" | Piano and cello, calming, "easy love theme": home |
  | `mus_town` | "Water Lily" | Piano with cellos and basses, relaxed and elegant: the streets |
  | `mus_interior` | "Gymnopedie No. 1" (Satie, 1888, in MacLeod's performance) | Solo piano, pensive: quiet rooms; period-true |
  | `mus_uncanny` | "Darkest Child" | Harp, celesta, cellos, deep basses, eerie, acoustic: supernatural places only (none in the demo) |
  | `mus_combat` | "Constancy Part One" | Driving strings and bassoons, intense, a 1:05 loop |
  | `mus_dawn` | "Resignation" | 54 s of quiet solo piano; it does not loop |

  The forced-retreat cue is also MacLeod's: a two-note orchestral hit from his "Danse Macabre"
  (Saint-Saëns, 1874).
- **Everyday effects: Kenney's three CC0 packs** (Interface Sounds, Impact Sounds, RPG Audio): UI ticks and
  clicks, stone and wood footsteps, doors, the latch, book pages and the closing book (the save), a pouch
  (pick-ups), wood blows (building), punches (hits), bells (a guard's alarm), and **the wind-up: a blade
  drawn from its sheath**, a bright metallic scrape no other id uses.
- **Field recordings: Work With Sounds, via Wikimedia Commons, CC BY 4.0** (credited): small harbour waves
  (`amb_harbour`), a ship's bell (first light), an 18th-century quarter-hour tower clock striking (leaving the
  HQ at dusk).
- **A few OpenGameArt items:** CC0: Ylmir's rain loop, PagDev's fireplace loop, bart's heartbeats (his ticking
  clock was removed in M14, file and ledger row), JaggedStone's low wind with drips (`amb_uncanny`), artisticdude's
  swishes (swings; since M14, pitched further down, Predatory Grasp's lash instead of the removed dash), HaelDB's grunts
  and yells (used under its CC0 option: vocalist 1 is Adrian throughout, vocalist 3 the enemies), rubberduck's spells
  and slime (Blood Bolt; since M14 also Blood Frenzy, the Grasp's pull and the Bolt's interrupt), Ogrebane's teleport
  (Shadow Step until M14, now Blood Veil); CC BY 3.0: dklon's whistles (a guard's suspicion), credited.
  `[SUPERSEDED 2026-11-08 in part: Predatory Grasp, Blood Frenzy and the Blood Bolt were removed (owner's M14
  addendum 3, ADR-0020), so the uses named for them above no longer play. Whether each file is still referenced:
  the audio system sheet (docs/systems/audio.md) and the ledgers.]`
- **One procedural placeholder:** the gas lamp (`amb_gaslamp`), a soft filtered-noise hiss with a faint
  flicker (`tools/audio/make_placeholder_sounds.gd`, under `assets/placeholder/audio/`; `procedural` in
  `PROVENANCE.md`, Steam classification `uncertain: review`). No licensed recording was a plain gas-lamp hiss.
  Never production audio; replace before release.
- **Formats differ from §14.5:** the music is MP3 (as published on Commons, not transcoded), the fireplace
  and placeholder loops are WAV (the clock loop was WAV too, until M14 removed it), and Kenney's effects are OGG.
  Nothing was transcoded.
- **Credits:** `assets/CREDITS.md`, generated from the ledger by `tools/audio/make_credits.gd` (every CC BY
  item with its attribution text, and the CC0 sources thanked); the audio lint fails when it is stale.

**The mix is a starting point.** Every `volume_db` in the content is **`[PROPOSED]`**, set by reasoning only:
music lowest (−15 to −19 dB), ambience under the key cues (−12 to −20 dB), the cues that carry gameplay loud
(the wind-up −2 dB, hits and guard alarms −4 dB). The Music volume starts at 80% so cues stay readable over
the score. All of it is tuned by ear at M14.

**Location profiles** (`[PROPOSED]`; TDD §9 "Audio (M12)"). **No demo place is uncanny:** the arena and the
corridor are danger places but ordinary streets of Gravenholm, so they stay `town` and calm until enemies
engage, when the combat music takes over.

| Location | Mood | Music | Ambience | Footsteps |
|---|---|---|---|---|
| `loc_demo_hq` | home | `mus_hq` | fire (only while the fireplace shows, M14), room tone (rain through the walls since M14; a clock in M12) | wood |
| `loc_demo_street` | town | `mus_town` | rain, gas lamp | stone |
| `loc_demo_yard` | town | `mus_town` | harbour, gas lamp | stone |
| `loc_demo_study` | interior | `mus_interior` | room tone (rain since M14; a clock in M12); the fire was removed in M14 (none is visible) | wood |
| `loc_demo_arena` | town | `mus_town` | rain, gas lamp | stone |
| `loc_demo_corridor` | town | `mus_town` | harbour | stone |

**Listen for at M14** (what reading couldn't settle):
- the guard's suspicious **whistle**: whether a whistle reads as a guard noticing something, in period;
- **Senses off** reuses the Senses-on heartbeat, slower and quieter: whether it reads as "off";
- whether **"Water Lily" (the streets) and "Darkest Child" (uncanny)** are too dark for the cozy direction;
- the **combat loop's seam** ("Constancy Part One");
- **gaps at MP3 loop points** (MP3 encoders pad the start and end);
- the **seams of field recordings looped by the game** (the harbour waves were not published as a loop);
- **mechanism noise** in the tower-clock recording;
- ~~the room tone being a ticking clock only~~ (settled by the owner in M14: no ticking clock; below);
- **the overall mix**: music under ambience under the cues, and the wind-up distinct from every other sound.

**Changed in M14** (owner's R6–R8; TDD §9 "The UX redesign (M14)"; every choice still `candidate`, made without
listening):
- **No ticking clock.** `amb_room` is Ylmir's rain loop at −24 dB, a quiet bed of rain heard through the walls, in the
  HQ, the study and the warehouse. The tower clock striking as Adrian leaves the HQ (a one-off cue) stays.
- **The fire sounds only where a fire is seen:** PagDev's loop plays in the HQ while its animated fireplace is visible.
- **The typing tick:** Kenney Interface Sounds' three darkest short clicks at −22 dB, in turn, at most one every three
  letters (never on spaces or punctuation), with a "Text sounds" switch.
- **Abilities**, from the packs already in use (one style): Blood Veil keeps Shadow Step's teleport; Frenzy's surge
  and ebb are rubberduck's fire spells; the Grasp's lash is artisticdude's swishes pitched down, its pull rubberduck's
  slime, a heavy enemy's resistance HaelDB's grunts; the Bolt's interrupt is a metallic strike; a refused press is a
  soft Kenney error click at −16 dB. Each has its visual counterpart (§11.4).
  `[SUPERSEDED 2026-11-08 in part: the Frenzy, Grasp and Bolt sounds went with their abilities (ADR-0020); Blood
  Veil's sound stands. Current: the audio system sheet, docs/systems/audio.md]`
- **Listen for:** whether the rain bed reads as room tone indoors; the typing tick's level and rate; whether the
  refused-press click is soft enough to hear often.


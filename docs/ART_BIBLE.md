# Blood & Sovereignty: Art Bible

Version 0.1, 2026-11-01. Status: draft for owner review.

Tags: `[ESTABLISHED]` = from the owner's brief. `[PROPOSED]` = a starting standard, to be **validated in
the M3 art test** before any production art is made or acquired. `[OPEN Q-xx]` = see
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
| Lighting presets | Street ambient (0.40, 0.47, 0.66), lamps `#FFB050` energy 1.0, moonlight `#8397B8` 0.55. Interior ambient (0.36, 0.32, 0.36), one candelabra at energy 1.5, window moonlight 0.3. Smooth falloff; flicker on energy only (6–8%) |
| Checks | `check_asset` (all rules), `check_ledgers`, and the readability metric (§4.3) in normal and Senses states |

**Prompt template for design references** (ChatGPT, owner-run; used once in E1a): the full brief,
style block and gate are in `.claude/plans/m3-e1a-adrian-reference.md`. Keep its fixed parts: 1890s
fictional northern European port city; top-down 3/4 view; front, side and back on a plain flat
background; limited palette; no artist names, game titles or third-party images. E1a showed what a
reference is good for: costume, colours and silhouette. Proportions and pixel detail are drawn, not
taken from it.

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

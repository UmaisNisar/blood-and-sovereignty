# Blood & Sovereignty: Technical Design Document

Version 0.1, 2026-11-01. Status: draft for owner review. Nothing in this document has been implemented
yet. It is the plan that later milestones build to and update.

Related: [GDD](GAME_DESIGN_DOCUMENT.md) · [Narrative Bible](NARRATIVE_BIBLE.md) · [Art Bible](ART_BIBLE.md) ·
[Roadmap](ROADMAP.md)

Tags: `[DECIDED]` = settled for now (record any change in §13). `[PROPOSED]` = the recommended approach,
to be confirmed by a spike or by the milestone that builds it. `[OPEN]` = undecided.

---

## 1. Principles

1. **Small game, small architecture.** About 5 hours of content does not need a framework. Add an
   abstraction only once a second use of it exists.
2. **Data separate from logic separate from presentation.**
   - Authored content (characters, quests, operations) lives in Resource files (`.tres`).
   - Runtime state lives in a few autoload managers, as plain data that can be saved.
   - Scenes display state and send player intent. They do not own long-lived state.
3. **Pure logic in plain classes.** Rules such as loyalty changes, the final-war resolver and save
   migration go in `RefCounted` classes with no node dependencies, so they can be tested headless.
4. **Godot-native first.** Built-in nodes, Resources, signals and `FileAccess`. An addon is allowed only
   with a written reason in §13 (the dialogue addon is the one likely candidate).
5. **Static typing everywhere.** The project setting `debug/gdscript/warnings/untyped_declaration` is
   already set to *warn* in `project.godot`.
6. **Focused scripts.** One responsibility per script. A script past about 300 lines is a review flag,
   not a hard limit.

---

## 2. Engine and project settings

| Setting | Value | Status | Why |
|---|---|---|---|
| Engine | Godot **4.7.2-stable** standard build (not .NET), installed and verified in M2 | `[DECIDED]` | GDScript only. The latest stable release as of 2026-11-01 |
| Renderer | **Forward+** (Vulkan on Windows) | `[DECIDED]` by the owner, 2026-11-01 | The M2 trial found identical visuals and ample performance in both renderers, and better diagnostics in Forward+ (§2.1) |
| Base resolution | **640 × 360** | `[PROPOSED]`; works as intended (M2) | Scales by whole numbers to 1280×720 (2×), 1920×1080 (3×) and 2560×1440 (4×). At 16 px tiles it shows 40 × 22.5 tiles, roughly Stardew Valley's field of view |
| Stretch | mode `viewport`, scale mode `integer` | `[PROPOSED]`; integer scaling verified in M2 (§2.1) | Pixel-perfect output with no shimmering. Costs letterboxing on non-16:9 screens (for example Steam Deck's 1280×800) |
| Default window | 1280 × 720 | `[PROPOSED]` | Fits on a 1080p laptop screen with the taskbar visible |
| Texture filter | Nearest | `[DECIDED]` | Pixel art |
| Pixel snapping | **Snap 2D transforms to pixel: on.** Snap 2D vertices to pixel: off (default) | `[DECIDED]` by the owner, 2026-11-01, on measured evidence (§2.2) | Removes light-band and edge shimmer, keeps sprites in step with the world, and breaks rounding ties consistently. Vertex snapping made no measurable difference |
| Camera follow | Whole-pixel follow (§2.2); **never** `Camera2D.position_smoothing`; custom smoothing rounds with `floor(v + 0.5)` | `[DECIDED]` by the owner, 2026-11-01. **M4 must still validate it visually with real game assets** | With snapping on, Camera2D's built-in smoothing makes the player shake by one pixel on screen (§2.2) |

All of these except the open items are already written into `project.godot`. The base resolution is the
hardest to change later because UI layouts and art depend on it, so **confirm it in the M3 art test**.

### 2.1 M2 technical trial results (2026-11-01)

Method: a disposable candlelit room built from placeholder shapes (`tests/tech_trial/`). It has a
`CanvasModulate` night tint, 5 `PointLight2D` lights (candles, sconces, moonlight) and pillar
`LightOccluder2D`s, and a stress variant adds 32 extra candles. The scene measures itself: render
times, FPS, a 640×360 screenshot, and pixel sampling compared with a baseline image.
Machine: RTX 5070 Ti Laptop GPU (#0) and Radeon 610M integrated GPU (#1, the low-end stand-in).

**Confirmed:**

| Finding | Evidence |
|---|---|
| Godot 4.7.2-stable official (`4.7.2.stable.official.ed1daf0bf`) is installed; the editor opens the project with no errors or warnings | Headless `--import` and a GUI editor run both exit 0 with clean logs; `project.godot` was not rewritten |
| Every project setting loads as written | A settings probe printed all values, including 640×360, viewport stretch, integer scale, nearest filter, and the untyped-declaration warning |
| Windows defaults: Forward+ uses **Vulkan**, Compatibility uses **OpenGL 3** | Probe output and renderer startup lines |
| **Integer scaling works** | Final scale 2.0 at 1280×720, **2.0 at 1500×900** (not 2.34), 3.0 at 1920×1080, 2.0 at 1280×800 (letterboxed). The image is always rendered at 640×360 |
| **Both renderers produce the same image** | Only 0.4% of pixels differ by more than 0.04 brightness; pillar shadows are equally dark in both (0.052 vs 0.049) |
| **Performance is not a concern for this art style** | Table below: even the integrated GPU renders the 37-light stress room in about 1.4 ms on the GPU |
| **Lights per canvas item are limited, and extra lights are dropped silently** | One floor sprite under 37 lights: in Forward+ only 10 of the 32 extra candles lit it (consistent with roughly 15–16 lights per item); in Compatibility (OpenGL) 20 of 32. With the floor split into 64×64 chunks, **all 32 lit it in both renderers, on both GPUs** |
| 2D lights affect everything within range, including outside walls | The screenshots show light pooling on the black background and across walls. Levels need wall occluders and/or light and item cull masks |
| Unshaded flame sprites (`CanvasItemMaterial` `LIGHT_MODE_UNSHADED`) stay bright under the night tint | Screenshots |
| Stepped (banded) and smooth light falloff both render correctly, and hard (`NONE`) and PCF5 shadow filters both work | Screenshots and pixel samples |
| Startup to first frame: Forward+ about 1.25–1.3 s (1.76 s on the first run, while it builds its shader cache); Compatibility about 1.0 s | Three timed runs each |
| `--import` is **not** a validation step | It exits 0 even with a script that has parse errors. Hence `tests/tools/validate_project.gd` (§11) |

| Run | GPU | Lights | Avg FPS, vsync off | GPU render ms | CPU render ms |
|---|---|---|---|---|---|
| Forward+ (Vulkan) | RTX 5070 Ti | 5 | 1,730–3,117 | 0.041 | 0.030 |
| Forward+ (Vulkan) | Radeon 610M | 5 | 736 | 0.774 | 0.046 |
| Compatibility (OpenGL 3.3) | RTX 5070 Ti (chosen by Windows) | 5 | 1,753 | 0.077 | 0.520 |
| Forward+, stress | RTX 5070 Ti | 37 | 729 | 0.109 | 0.065 |
| Forward+, stress | Radeon 610M | 37 | 181 | 1.442 | 0.106 |
| Compatibility, stress | RTX 5070 Ti | 37 | 1,305 | 0.240 | 0.501 |
| Forward+, stress, chunked floor | Radeon 610M | 37 | 435 | 1.320 | 0.081 |

FPS varies a lot between identical runs; GPU milliseconds are the steadier measure. At 60 FPS the budget
is 16.7 ms per frame.

**Decision (owner approved, 2026-11-01): Forward+.** It was already the project's setting, so no
change was needed; `tests/project_settings_test.gd` now guards it.
- The look is identical in both renderers.
- The weakest GPU tested has large headroom.
- Diagnostics are better: GPU timings are reported, and `--gpu-index` selects a GPU (Compatibility
  reported no GPU time through ANGLE and cannot be pointed at a GPU).
- Compatibility's advantages are real but small or avoidable: about 0.3 s faster startup, a more forgiving
  per-item light limit (avoided by the authoring rules below), and support for OpenGL-only machines.
- If target-hardware data later shows players without Vulkan or Direct3D 12, switching is one setting
  plus a re-run of this trial, because our 2D content renders identically in both.

**Lighting authoring rules from the trial** `[PROPOSED]`:
1. Never let more than about 12 lights overlap any one canvas item. Large single sprites under many lights
   lose lights silently; tilemap rendering chunks keep this a non-issue.
2. Every location blocks light at its walls, with occluders or cull masks, so light does not leak outside
   the room or through walls.
3. Flames and other light sources use unshaded materials so they read as the brightest thing on screen.

**Not tested in M2 (still open):**
- **Compatibility on the integrated GPU.** Windows routed OpenGL and ANGLE to the NVIDIA GPU. A Windows
  per-app graphics preference set to "Power saving" for the Godot executable would force the Radeon 610M.
- **Normal-mapped lighting.** Not tested; the Art Bible already excludes it unless it proves cheap.
- **Exporting.** The export templates are installed, but no export preset exists until M12.

### 2.2 Camera jitter and pixel snapping (M2, 2026-11-01)

**Method.** Measured automatically, not judged by eye. The trial room (`tests/tech_trial/`, options
`--pan`, `--walk`, `--no-smoothing`, `--pixel-camera`, `--snap`, `--record`) was recorded frame by frame
at a fixed timestep (`--fixed-fps`, so every frame advances exactly 1/60 s or 1/240 s), with light flicker
frozen and the true camera and figure positions logged for every frame. There were 19 recordings
(10,500 frames), all on the RTX 5070 Ti in Forward+. Scenarios:
- **Pan:** the camera alone drifts with `Camera2D` smoothing.
- **Walk:** a 16×32 textured figure walks a loop at 76 px/s (1.27 px per frame at 60 FPS, deliberately
  not a whole number), and the camera follows it.

A Python analysis (numpy) then measured each recording:
- **World motion:** the best whole-pixel shift between consecutive frames, compared with the true camera
  path.
- **Shimmer:** the share of pixels that still differ after that rigid shift, meaning anything that did
  not move as one image.
- **Figure:** an exact template match, giving its on-screen position and whether every texel is intact.
- **Jitter frames:** frames whose step differs from a perfectly consistent whole-pixel rounding of the
  true motion.
- **Reversals:** the figure stepping back and forth on screen.

Re-running a configuration gave identical numbers.

| Configuration (60 FPS unless stated) | Shimmer: pixels changed per frame beyond a rigid shift | Figure vs floor: jitter frames | Figure on screen: 1 px reversals | Verdict |
|---|---|---|---|---|
| Camera2D smoothing, snap off | 0.64% (pan: 0.98%), in 95–100% of frames | **93 of 419** (x), 16 (y); figure drifts up to 1.7 px against the floor | 0 | Shimmer, and the figure slides against the floor |
| Camera2D smoothing, snap transforms (vertices on or off: identical) | 0 | 0 | **92** in 7 s; at 240 FPS **236** in 3.5 s | **Player shakes on screen** |
| Camera locked to the figure, snap off | 0.58% | 0 | 0 | Shimmer |
| Camera locked to the figure, snap transforms | 0 | 0 | 0 | Clean |
| Whole-pixel follow (below), snap off | 0 | 0 | 0 at 60 FPS; **28** at 240 FPS (one-frame blips on exact .5 positions) | Rounding ties disagree with the GPU |
| **Whole-pixel follow, snap transforms** (60 and 240 FPS; also with the setting coming only from `project.godot`) | **0** | **0** | **0** | **Clean: adopted** |

**What the measurements show:**
- **Without snapping, lighting shimmers whenever the camera sits between pixels.** Texels land on whole
  pixels, but lights are shaded at the fractional camera offset, so the stepped light bands crawl across
  the floor texels. A heatmap shows the shimmer following the light rings, plus some polygon edges. Sprites
  and the floor round independently, so a walking figure slides against the floor by up to about 1.7 px.
- **With snapping, all of that disappears,** but Camera2D's built-in smoothing then rounds the camera
  and the player separately. The player's offset from the camera hovers around a half pixel and flips
  every few frames: the figure visibly shakes by one pixel, about 67 times a second at 240 FPS.
- **A camera that only ever sits on whole pixels removes both problems.** Locked to the player, or
  smoothed as below, every metric was zero.
- In every clean configuration, rendered positions stayed within 1 px of the true path. Motion at a
  speed that is not a whole number of pixels per frame steps unevenly (1, 1, 1, 2 px, …). That is
  inherent to rendering at 640×360 and is consistent, not jitter.
- Every sprite texel was intact in every frame of every run: nearest filtering never doubled or dropped a
  texel.

**Decision (approved by the owner, 2026-11-01): `rendering/2d/snap/snap_2d_transforms_to_pixel = true`**
(in `project.godot`, guarded by `tests/project_settings_test.gd`). `snap_2d_vertices_to_pixel` stays
off: it changed nothing measurable.

**Camera rules** `[DECIDED]` (approved by the owner, 2026-11-01), to be implemented in M4:
1. Do not enable `Camera2D.position_smoothing_enabled`.
2. Either lock the camera to the player's whole-pixel position, or smooth it in whole pixels. To smooth,
   keep a float smoothed position `s` (same formula as Camera2D:
   `s = s.lerp(target, min(1, speed * delta))`), then set
   `camera.position = px(target) - px(target - s)`.
   The player's offset from the screen centre then changes only when the lag crosses a whole pixel.
3. Round with `px(v) = floor(v + 0.5)`, the renderer's rule. GDScript's `round()` rounds halves away from
   zero; it disagreed at negative .5 positions and made the figure blip for a frame (measured, then fixed
   in the trial).
4. Any other screen-space motion (screen shake, cut-scene pans) also lands on whole pixels.

**Limits of this measurement:**
- Fixed timesteps remove frame-time variation. With vsync in real play, delta varies a little; that
  changes when steps happen, not whether rounding is consistent.
- It cannot see the display's own presentation: frame pacing, panel persistence, or how a person
  perceives uneven 1-px stepping.
- Recorded on one GPU. Snapped rounding is applied before the GPU draws, so it should not differ on
  other GPUs; unsnapped tie-breaking might.
- Placeholder art.

**Visual validation is still required.** The camera rules are approved on measured evidence, but they
must be validated by eye in M4. That means the real camera with Adrian's sprite and a lit location from
the M3 art test, in motion, on the owner's screen, as an item in M4's "Done when" list. The M3 art test is
where a person first sees real art move. If the cadence of 1 px steps looks wrong there, the next step is a sub-pixel camera: render a 1-pixel border and shift the
upscaled image by the fractional offset. That is not needed on current evidence.


---

## 3. Folder structure

```
res://
├─ project.godot
├─ CLAUDE.md                  Rules for AI-assisted sessions
├─ docs/                      Design documents (this file and others)
├─ core/                      Cross-cutting glue: event bus, game state, save, scene routing, debug
│  └─ autoload/               Scripts registered as autoloads
├─ systems/                   One folder per game system: its manager, data classes, logic, tests
│  ├─ dialogue/
│  ├─ quests/
│  ├─ factions/
│  ├─ roster/                 Recruits and loyalty
│  ├─ operations/             Night operations and dawn resolution
│  ├─ combat/                 Shared combat components and data
│  └─ abilities/
├─ content/                   Authored data: .tres resources and dialogue files. Writers work here
│  ├─ characters/
│  ├─ recruits/
│  ├─ families/
│  ├─ quests/
│  ├─ operations/
│  ├─ items/                  Evidence and key items
│  └─ dialogue/
├─ actors/                    Scenes for things that move: player/, npcs/, enemies/
├─ world/                     Locations: world/locations/<district>/<location>.tscn, tilesets
├─ ui/                        HUD, dialogue box, menus, HQ screens, theme
├─ assets/                    Imported final art, audio and fonts (licence ledger: ASSET_LICENSES.md)
├─ art_source/                Pixel-art source files (Pixelorama, LibreSprite) and the palette. Has .gdignore, so Godot skips it
├─ tools/                     Development tools, never game code. tools/art/: palette, conversion, pixel-map rendering, asset, ledger and readability checks (M3). Excluded from export presets
├─ tests/                     Test runner config and cross-system tests
└─ addons/                    Third-party addons, created only when one is adopted
```

`[PROPOSED]` **Rule of thumb:** code lives next to the system it belongs to. Content lives in `content/`
so writers and designers never have to dig through code folders. Only the top-level folders exist today;
subfolders are created by the milestone that first needs them.

---

## 4. Scene organisation

### 4.1 The persistent main scene `[PROPOSED]`
Rather than `get_tree().change_scene_to_file()`, which destroys the whole tree, a single `Main` scene
stays loaded and swaps locations inside it. HUD, dialogue and transitions then persist without being
autoloads.

```
Main (Node)                         main.tscn: the project's main scene
├─ WorldRoot (Node2D)               holds exactly one location instance at a time
├─ UI (CanvasLayer, layer 10)
│  ├─ HUD
│  ├─ DialogueBox
│  └─ Menus                         pause, journal, HQ screens
└─ Transition (CanvasLayer, layer 20)   fade-to-black between locations
```

### 4.2 Location scene template `[PROPOSED]`
Every location (street, interior, HQ) follows the same layout so tools and code can rely on it:

```
Location (Node2D, location.gd: @export location_id: StringName)
├─ CanvasModulate                   night ambience (Art Bible §8)
├─ Ground (TileMapLayer)
├─ GroundDetail (TileMapLayer)
├─ Walls (TileMapLayer, with collision)
├─ Sorted (Node2D, y_sort_enabled)  props, NPCs, enemies; the player is added here
├─ Overhead (TileMapLayer or Node2D) roofs and arches drawn above actors
├─ Lights (Node2D)                  PointLight2D nodes
├─ Weather (Node2D)                 rain and fog, if any
├─ SpawnPoints (Node2D)             Marker2D children named by spawn id, e.g. "from_market"
└─ Exits (Node2D)                   Exit areas: target_location + target_spawn
```

`SceneRouter.go_to(location_id, spawn_id)` fades out, frees the current location, instances the new one,
places the player at the named spawn point, and fades in. Locations are listed in a
`LocationRegistry` resource that maps ids to scene paths (see §5.3 for why it is an explicit list).

### 4.3 Reusable components `[PROPOSED]`
Small scenes or scripts that are attached rather than inherited:

| Component | Node type | Does |
|---|---|---|
| `Interactable` | Area2D | Shows a prompt; emits `interacted(actor)` |
| `Health` | Node | Holds HP; emits `damaged`, `died` |
| `Hitbox` / `Hurtbox` | Area2D | Deal and receive damage, carrying a `DamageInfo` |
| `PresenceCondition` | Node | Frees or hides its parent unless GameState flags match (for example "this NPC only appears after Clara's death") |

### 4.4 Collision layers `[PROPOSED]`
Named in Project Settings so code uses names, never bare numbers.

| Layer | Name | Used by |
|---|---|---|
| 1 | `world` | Walls, solid props |
| 2 | `player` | Player body |
| 3 | `npc` | NPC bodies |
| 4 | `enemy` | Enemy bodies |
| 5 | `player_hit` | Player hitboxes and projectiles |
| 6 | `enemy_hit` | Enemy hitboxes and projectiles |
| 7 | `interact` | Interactable areas |
| 8 | `trigger` | Exits and story triggers |
| 9 | `sight` | Guard sight cones (light stealth) |

---

## 5. Data architecture

### 5.1 Authored content: custom Resources
Each content type is a `class_name` Resource with `@export` fields, saved as text `.tres` (diffs cleanly
in git). Proposed types:

| Class | Key fields |
|---|---|
| `CharacterData` | `id`, `display_name`, `portrait`, `family` (or none), `description` |
| `RecruitData` | `character`, `role`, `values: Array[StringName]`, `can_be_turned`, `personal_quest` |
| `FamilyData` | `id`, `display_name`, `accent_color`, `seat_location` |
| `QuestData` | `id`, `title`, `objectives: Array[ObjectiveData]`, `rewards` |
| `ObjectiveData` | `id`, `description`, `optional` |
| `OperationData` | `id`, `template` (T1–T5, GDD §12.2), `objective` (steal, plant, eliminate, abduct…), `location_id`, `target` (a family or key figure), `requirements: Array[ConditionData]`, `outcomes: Array[OutcomeData]` |
| `OutcomeData` | `result` (success, partial, failure), `exposure`, `attribution` (Adrian, framed family, unknown), `effects: Array[EffectData]`, `reputation_tags`, `civilian_harm` (authored severity, intent and circumstance modifier, GDD §12.7) |
| `KeyFigureData` | `character`, `family`, `archetype`, `supports` (attributes), `vulnerability`, `approaches: Array[OperationData]` (at least 3), `replacement_delay_nights` |
| `FamilyEventData` | `id`, `family` (or shared), `category`, `priority`, `conditions: Array[ConditionData]`, `effects: Array[EffectData]`, `spawns_operation`, `cooldown_nights`, `report_text` |
| `ConditionData` | One of a **closed set**: flag set; family attribute compared with a value; relation between two families; standing; a reputation at or above a level; Civilian Harm band; a family crisis condition; night number |
| `EffectData` | One of a **closed set**: change a family attribute; change a relation; set standing; set a flag; change notoriety; add reputation; add Civilian Harm; remove a key figure (by rank); set or clear a family crisis condition; add a war modifier; unlock an operation |
| `ItemData` | `id`, `display_name`, `icon`, `kind` (EVIDENCE or KEY), `leverage_against` (a family or none) |
| `AbilityData` | `id`, `blood_cost`, `cooldown` |
| `FacilityData` | `id`, `cost`, `effects` |

`ConditionData` and `EffectData` are deliberately small, fixed lists of types, **not a scripting
language**. A new kind of condition or effect is a code change reviewed against the scope guardrails
(GDD §12.8), not something authored ad hoc.

### 5.2 Ids
- Every piece of content has a stable `id: StringName` in snake_case with a type prefix, for example
  `&"recruit_street_doctor"`, `&"quest_claras_casebook"`, `&"flag_clara_dead"`.
- **Saves store ids, never resource paths.** Moving a file must not break a save.
- **Renaming an id after saves exist needs a save migration** (§6.4).

### 5.3 Finding content: explicit registries
Each content type has one registry resource (for example `content/recruits/recruit_registry.tres` holding
`Array[RecruitData]`). Managers look content up by id through the registry.

Why not scan folders at runtime? In exported builds Godot converts and remaps resource files, so listing
`res://` folders behaves differently from the editor. That is a classic "works in editor, broken in
export" bug. An explicit list avoids it. (Check in M2 whether Godot 4.7's `ResourceLoader` offers a
remap-aware listing; if so, this can be revisited.)

### 5.4 Never mutate authored resources at runtime
Godot caches loaded resources and **shares one instance** between every user. Changing
`recruit_data.loyalty` at runtime would change it everywhere and could even be saved back into the
`.tres` from the editor. Rule: **authored resources are read-only at runtime.** Runtime values (loyalty,
quest progress, standing) live in the managers' state (§7), keyed by id.

---

## 6. Save and load

### 6.1 Format `[PROPOSED]`
- **JSON**, written with `FileAccess` to `user://saves/slot_<n>.json`, with `user://saves/autosave.json`
  as the autosave.
- **Not** Godot Resources (`.tres`/`.res`) for saves. A loaded resource file can carry embedded scripts,
  so a save file downloaded from someone else could run code. JSON is inert, readable for debugging, and
  easy to migrate.
- Writes are **atomic**: write to `slot_<n>.json.tmp`, then rename over the real file, so a crash
  mid-write never corrupts the last good save.
- Note: Godot's JSON parser returns every number as a float. Loaders convert ints explicitly.

### 6.2 What is saved `[PROPOSED]`
**Saving is allowed only at checkpoints**: at the HQ during dusk and dawn, and at chapter starts. This is
the most important simplification in the save design. Saves never have to capture enemies mid-fight,
projectiles, or NPC positions in the street; they only hold the managers' state.

```json
{
  "save_version": 1,
  "game_version": "0.1.0",
  "saved_at": "2026-11-01T21:14:00Z",
  "playtime_seconds": 5321,
  "checkpoint": { "location_id": "hq_main", "spawn_id": "default", "chapter": "act_2", "night": 14 },
  "game_state": { "flags": ["flag_clara_dead"], "counters": { "notoriety": 35 }, "money": 120, "blood": 40, "items": ["item_sable_ledger"] },
  "quests":   { "quest_claras_casebook": { "status": "active", "objectives": { "obj_find_page_2": true } } },
  "factions": {
    "families": { "family_draven": { "military": 4, "influence": 2, "intelligence": 2, "resources": 3, "stability": 2 } },
    "relations": { "family_draven|family_sable": "hostile" },
    "standing": { "family_draven": "hostile" },
    "key_figures": { "kf_draven_commander": { "state": "dead", "vacant_until_night": 21, "replacement": "more_aggressive" } },
    "family_conditions": { "family_sable": ["civil_war"] },
    "civilian_harm": 7,
    "notoriety": 35,
    "reputation": { "ghost": 6, "diplomat": 2, "butcher": 1, "architect": 9 },
    "event_cooldowns": { "fe_sable_buys_informant": 18 },
    "war_modifiers": ["wm_draven_armoury_sabotaged"],
    "last_intel_op_night": { "family_draven": 12 },
    "rng_seed": 912734
  },
  "roster":   { "recruit_street_doctor": { "state": "active", "loyalty": 64, "flags": [] } }
}
```

### 6.3 How managers take part
Each stateful autoload implements two methods:

```gdscript
func to_save_data() -> Dictionary
func load_save_data(data: Dictionary) -> void
```

`SaveManager` holds a **fixed, ordered list** of these managers (no auto-discovery), builds the
dictionary, and writes it. Loading resets every manager, then feeds each one its section.

### 6.4 Versioning
`save_version` is an integer. When the format changes, bump it and add a migration function
(`_migrate_1_to_2(data) -> Dictionary`). Old saves are migrated step by step on load. Each migration has
a unit test that loads a stored example of the old format.

---

## 7. Autoloads (singletons)

Keep the list short. Each autoload owns one area of state or one service. Order matters: earlier entries
are ready when later ones run `_ready()`.

| Order | Autoload name | Script | Owns |
|---|---|---|---|
| 1 | `EventBus` | `core/autoload/event_bus.gd` | Signals only. No state |
| 2 | `GameState` | `core/autoload/game_state.gd` | Story flags, counters, money, Blood reserve, items, chapter, night number |
| 3 | `Quests` | `systems/quests/quest_manager.gd` | Quest and objective status |
| 4 | `Factions` | `systems/factions/faction_manager.gd` | The political world (§10.1): family attributes, relations between families, standing toward Adrian, key-figure states, family crisis conditions, notoriety, Adrian's reputation values, Civilian Harm, event cooldowns, war modifiers, the simulation's random seed |
| 5 | `Roster` | `systems/roster/roster_manager.gd` | Recruit states, loyalty, assignments |
| 6 | `SaveManager` | `core/autoload/save_manager.gd` | Reading and writing saves (§6) |
| 7 | `SceneRouter` | `core/autoload/scene_router.gd` | Location changes (§4.2) |
| + | Dialogue addon autoload, if adopted | (addon) | Running dialogue (§8) |

**Godot gotcha:** an autoload's name is a global identifier. Its script must **not** declare a
`class_name` with the same name, or the project fails to load. Scripts above have no `class_name`.

### How this maps to the module list in the brief

| Brief's module | Where it lives | Note |
|---|---|---|
| PlayerController | `actors/player/` scene and scripts | A scene, not an autoload |
| CharacterInteraction | `Interactable` component | |
| DialogueManager | Dialogue addon or `systems/dialogue/` | §8 |
| QuestManager | `Quests` autoload | |
| InventoryManager | Part of `GameState` (items list) | Inventory is only evidence and key items (GDD Q-20) |
| CombatManager | **Not needed.** Combat runs on components (`Health`, `Hitbox`, `Hurtbox`) | A global combat manager would couple every fight to one script |
| VampireAbilities | `systems/abilities/` components on the player | |
| NPCManager | **Not needed.** NPCs are scenes placed in locations with `PresenceCondition` | No schedules (scope) |
| RecruitmentManager + RelationshipManager | Merged into `Roster` | Relationships are recruit loyalty plus family standing |
| FactionManager | `Factions` autoload | Also holds the family simulation and reputation; the rules live in pure classes (§10.1) |
| WorldStateManager | `GameState` autoload | |
| SaveManager | `SaveManager` autoload | |

### EventBus usage rules
- Use it only for **cross-system broadcasts** where the sender should not know the listeners, for
  example `objective_event(id)`, `notoriety_changed(value)`, `recruit_state_changed(id, state)`.
- Parent and child communication uses direct calls and the node's own signals, not the bus.
- Signal names are past tense or event-like, and every bus signal is declared and documented in
  `event_bus.gd`.

---

## 8. Dialogue and quest architecture

### 8.1 Dialogue `[PROPOSED]`: spike in M5
Branching dialogue with conditions and state changes is the backbone of this game, and writing a good
dialogue system is a known time sink. Options:

| Option | Pros | Cons |
|---|---|---|
| **A. Dialogue Manager addon** (Nathan Hoad, MIT licence) | Plain-text dialogue scripts (writer-friendly, diff well in git); conditions and mutations call into autoloads; supports translation; widely used | External dependency; must be confirmed compatible with Godot 4.7 |
| B. Dialogic 2 | Visual editor, many features | Heavier; brings its own character and portrait system, which overlaps ours |
| C. Custom, built on Resources or JSON | No dependency; exactly the features we need | Needs a parser or editor, branching, conditions and tooling. Weeks of work before any writing |

**Recommendation: A**, confirmed by an M5 spike: one conversation with a choice, a condition on a
`GameState` flag, a mutation that sets a flag, a portrait, and a custom dialogue box in our UI style. If
it fails any of these, fall back to C with a minimal feature set. This is the one place where an
external dependency earns its keep, which is why it needs a recorded decision (§13).

Dialogue may only touch game state through a **narrow API**, so dialogue files never reach into
internals:

```
GameState.has_flag(id)      GameState.set_flag(id)     GameState.has_item(id)
Roster.loyalty_band(id)     Roster.change_loyalty(id, amount, reason)
Factions.standing(family)   Quests.start(id)           Quests.complete_objective(quest, objective)
Factions.attribute(family, name)   Factions.relation(a, b)   Factions.reputation_level(name)   Factions.civilian_harm_band()
```

The player-driven dialogue requirement (GDD §8A) narrows this further. Dialogue changes state only
through reusable consequence bundles, and the M5 spike gains extra acceptance criteria (§8.4.4).

### 8.2 Quests `[PROPOSED]`
- A quest is a `QuestData` with a list of objectives. Status: `inactive → active → completed | failed`.
- Objectives are completed by **explicit calls** (from dialogue, triggers or operation results) or by
  `EventBus.objective_event(id)`. No generic condition language. If a quest needs special logic, it gets
  a small script. (Quests may reuse the closed `ConditionData` set from §5.1 for availability checks.)
- The journal UI reads `Quests` state and `QuestData` text. Nothing more.
- Approaches, convergence, failure and recorded outcomes extend this model in §8.4.

### 8.3 Operations and the night cycle `[PROPOSED]`
- Templates T1–T4 are **playable**: choosing one sends Adrian to a location with that operation's quest
  and objective active. The location scene reads the objective (steal, plant, eliminate, abduct…) and
  enables the matching interaction. There are no per-operation scenes beyond the location itself.
- Template T5 is **assigned**: recruits are assigned at dusk; at dawn `OperationResolver` (a pure
  `RefCounted` class) picks an outcome from role ratings, loyalty band and intel. Pure function,
  unit-tested.
- **Dawn runs in a fixed order**, so results are predictable and testable:
  1. Resolve assigned operations.
  2. Apply the night's playable outcome.
  3. **Attribution**: unknown attacks are checked against the victim's Intelligence.
  4. **Family turn**: `FamilyTurn` selects at most one or two events.
  5. **Recovery**: families replace losses where Resources and Stability allow.
  6. Recompute reputation levels and the Civilian Harm band.
  7. Build the dawn report, then autosave.
- The final war (GDD §14) reuses the same resolver idea: `WarResolver` is pure logic and unit-tested
  with tables of inputs and expected results.

### 8.4 Player-driven dialogue and quests `[PROPOSED]`
**The requirement** is GDD §8A (B-1 to B-10), established by the owner on 2026-11-01. This section is the
proposed architecture for it; nothing is built.
- **What it extends:** §5.1 (data), §6 (saves), §8.1–8.3 (dialogue, quests, operations) and §10.1 (the
  pure rules).
- **What it adds:** **no new autoload**, and no new dependency beyond the dialogue addon already under
  evaluation in §8.1.

**Goals** (B-9):
- data-driven, with reusable conditions and consequences;
- persistent through the existing checkpoint saves;
- deterministic;
- testable with GdUnit4;
- small.

#### 8.4.1 Data model

| Class | Key fields | Notes |
|---|---|---|
| `ConditionData` (existing, §5.1) | **New types, approved under Q-53:**<br>• a named NPC's attitude<br>• recruit state or loyalty band<br>• a quest's status, approach or outcome<br>• a choice tag recorded<br>• intelligence tier on a family<br><br>**Deferred:** has item (until Q-20); Seraphina's relationship state (until her M10 state design) | Still a closed list, still not a scripting language. Conditions may read internal values; text never shows them (Q-51) |
| `StoryEffectData` (new, closed list, Q-53) | One of:<br>• set or clear a story flag<br>• set a named NPC's attitude<br>• record a choice tag<br>• quest: start, complete an objective, record the approach or outcome, fail<br>• recruit state: met, candidate, refused (under the existing recruitment rules)<br><br>**Deferred:** give or take an item (until Q-20). **Excluded:** change money (for now); any informed-consent effect | Applied immediately to `GameState`, `Quests` and `Roster`. **Informed consent is never a consequence:** only the recruitment flow records it, after the candidate's explicit consent (Q-10, Q-53) |
| `ConsequenceData` (new) | `id` (`csq_…`); `story_effects: Array[StoryEffectData]`; `political_effects: Array[EffectData]`; `reputation_tags`; `civilian_harm` (the same authored shape as in `OutcomeData`) | **One reusable bundle**, shared by dialogue responses, quest approaches and operation outcomes. `OutcomeData` keeps `result`, `exposure` and `attribution`, and holds a `ConsequenceData` instead of its own effect list |
| `QuestData` (extended, §5.1) | `start_conditions`; `objectives`; `approaches: Array[ApproachData]`; `convergence_objective`; `on_complete` and `on_fail: ConsequenceData`; `fail_conditions` | Template fields 3, 5, 8, 14 and 15 become data. The narrative fields stay in the design note |
| `ApproachData` (new) | `id` (for example `&"bribe"`); `verb` (Talk, Sneak, Investigate, Fight); `available_if: Array[ConditionData]`; `objectives: Array[StringName]`; `consequence` | At least one approach in every main-story quest has no conditions |
| Dialogue content | Conversation → nodes (speaker id, lines) → responses (text, `approach`, conditions, consequence id, next node) | The file format depends on the runner (§8.4.4) |

- **Level 3 key-figure branches stay operations** (`KeyFigureData.approaches`, §5.1). Playable operations
  already wrap a quest (§8.3), so one template serves both.
- **NPC attitude** is a closed enum: `hostile`, `fearful`, `suspicious`, `neutral`, `cooperative`,
  `trusting` (Q-55, decided 2026-11-01).
  - It applies only to **named, important NPCs** (with a `CharacterData` id). There is no general
    population simulation; other NPCs use flags.
  - It changes only through authored consequences, never by simulation.

#### 8.4.2 Where state lives

| State | Owner | Save section (§6.2) |
|---|---|---|
| Flags, items, money | `GameState` (existing) | `game_state` |
| NPC attitudes (`char_… → attitude`) | `GameState` | `game_state.attitudes` |
| The choice record: tag, source id, night | `GameState` | `game_state.choices` |
| Quest status, objectives, approach, outcome | `Quests` | `quests.<id>` |
| Recruit state, loyalty, informed consent | `Roster` (existing) | `roster` |
| Seraphina's relationship state and violation record | Its own small state (§10, designed in M10) | Designed in M10 |
| Political state | `Factions` (existing) | `factions` |

Additions to the §6.2 format, made to version 1 before any save exists:

```json
"game_state": { "attitudes": { "char_ex_dockworker": "fearful" },
                "choices": [ { "tag": "threatened_innocent", "source": "quest_ex_draven_warehouse", "night": 9 } ] },
"quests": { "quest_ex_draven_warehouse": { "status": "completed", "objectives": { "obj_ex_find_shipment_record": true },
                                           "approach": "sneak", "outcome": "frightened_witness" } }
```

**Queued political effects never need saving:**
- Saves happen only at checkpoints (§6.2).
- Dawn applies the night's queue (§8.3, step 2) before the autosave, so a dusk save always has an empty
  queue.
- A chapter-start checkpoint applies the queue the same way. Where no dawn runs yet (the prologue, early
  Act I), that checkpoint applies it. This needs confirming when M14 is planned.

#### 8.4.3 Runtime flow: pure rules
Each rule is a `RefCounted` class, following §1 principle 3:

| Class | Does |
|---|---|
| `WorldView` | A read-only snapshot of what conditions read, built from the managers. Tests construct one directly |
| `ConditionEvaluator` (existing, §10.1) | Gains the new condition types and reads a `WorldView` instead of separate state objects |
| `ConsequenceApplier` (new) | Applies story effects to plain state, and passes choice tags to `LoyaltyRules` and to Seraphina's record. **Returns** the political effects, reputation tags and harm events for the night's queue, rather than applying them |
| `QuestRules` (new) | Works out the available approaches, objective completion, convergence and failure |

- **The dialogue runner** asks `ConditionEvaluator` which responses are available, and calls
  `ConsequenceApplier` on the chosen one. **Dialogue files never change state directly.**
- **Political effects reach `Factions.apply` only at dawn.** No dialogue or quest code calls it.
- **Determinism:** there is no randomness in dialogue, approach availability or consequences, so the same
  state and the same choices always give the same result. Family events keep their saved-seed
  tie-break (§10.1).
- **Logging:** debug builds log every consequence with its source id, as they do for loyalty and
  politics.

#### 8.4.4 The dialogue runner: addon or in-house
**Position: Dialogue Manager is still the better first choice, but only as the layer that holds the
lines and the flow.** The conditions and consequences stay ours. The M5 spike (§8.1) keeps the final
decision, with stricter acceptance criteria.

**Why the addon still earns its place:**
- Writing volume is the largest content cost (GDD §16.2, risk 5).
- Dialogue in a plain-text format is far quicker to write, review and diff than nested `.tres`
  sub-resources.
- The real cost of option C is that authoring format (a parser, or editing in the inspector), not the
  runner.

**Why its default usage does not fit:**
- Its inline expressions can call any autoload method. That bypasses the closed condition and effect
  lists (§5.1).
- It scatters consequences through text, where they cannot be reused or checked statically.

**The spike's acceptance criteria** (added to the five in §8.1):

1. **Only a narrow bridge.** Dialogue files call only a `StoryBridge` object, passed to the runner when a
   conversation starts (so it needs no autoload of its own, if the addon allows that):
   - one function per closed condition type, as in the §8.1 API;
   - `apply(&"csq_…")` for consequences.
2. **A GdUnit4 lint test** reads every dialogue file. It rejects any call that is not to the bridge, and
   any id that is not in a registry.
3. **No random line selection** in any conversation that has consequences.
4. **Headless.** A conversation can be driven in a GdUnit4 test, choosing responses by index.
5. **Each response carries its approach,** through the addon's tags or a naming convention.
6. **It works on Godot 4.7.2.** This has **not** been verified yet.

**If any criterion fails, use the in-house runner (option C, kept minimal):**
- `DialogueData` resources: nodes and responses holding `ConditionData` and a consequence id.
- A pure `DialogueRunner` of a few hundred lines.
- No editor, no parser, no new syntax.
- Writing costs more, but the logic is identical.

Either way, content reaches the runner only through the bridge and `ConsequenceData`. Switching later
means re-authoring the text, not the logic.

#### 8.4.5 Testing (GdUnit4)
- **Table tests** for every new condition type and every story-effect type, each with a passing case and
  a deliberately failing case.
- **`ConsequenceApplier` tests:**
  - political effects are returned and queued, not applied;
  - choice tags reach `LoyaltyRules`.
- **Quest path tests,** one per approach (template field 17):
  - start from the start conditions;
  - play the approach's objectives and consequence;
  - assert that the quest converged, and that the template's field-10 state is set.
- **Content lint,** one suite over the explicit registries (§5.3):
  - every id resolves;
  - every main-story quest has a convergence objective and an unconditional approach;
  - no dialogue file or consequence bundle records informed consent, and only the recruitment flow can
    (Q-53);
  - only the Q-53 condition and effect types are used;
  - dialogue files call only the bridge.
- **The save round trip** covers attitudes, the choice record, and each quest's approach and outcome.
- **Branch reachability through the debug menu,** per act (Roadmap M14–M17).

#### 8.4.6 Deliberately not built
- Dialogue stats, skill checks or dice (B-4).
- Per-NPC simulation, NPC schedules or numeric relationship scores (GDD §12.8, Q-55).
- A visual node editor, or a general scripting language in content.
- Automatic effects from approach categories (Q-54).
- Saving in the middle of a conversation or a night. Saves stay at checkpoints only.

---

## 9. NPC architecture

```
NPC (CharacterBody2D, npc.gd)
├─ Sprite (AnimatedSprite2D)
├─ Collision (CollisionShape2D)
├─ Interactable                      → starts dialogue
└─ PresenceCondition (optional)
@export character: CharacterData
@export dialogue: Resource            the dialogue file to open
@export dialogue_start: String        the starting node or title
@export behaviour: IDLE | WANDER | PATROL
```

- Behaviour is a small enum-based state machine inside `npc.gd`. No behaviour-tree addon.
- **Guards** (light stealth) extend this with a sight cone (Area2D on the `sight` layer plus a raycast
  for line of sight) and an alert state `UNAWARE → SUSPICIOUS → ALARMED`.
- **Enemies** are a separate scene family under `actors/enemies/` built on the combat components. A
  guard that is alarmed becomes, or spawns, an enemy.
- NPC changes across the story are expressed with `PresenceCondition` and dialogue conditions, so one
  location scene serves every chapter.

### Player
`actors/player/player.tscn`, a `CharacterBody2D` with an enum state machine
(`IDLE, MOVE, DASH, ATTACK, ABILITY, FEED, HURT, DEAD, INTERACTING`) and child components for
interaction, combat and abilities. Input goes through named input actions only, never physical keys, so
controller support (GDD Q-27) and rebinding work.

Proposed input actions: `move_up`, `move_down`, `move_left`, `move_right`, `interact`, `attack`, `dash`,
`ability_1`–`ability_3`, `senses`, `feed`, `journal`, `pause`.

---

## 10. Faction and recruitment architecture

```
Roster (autoload)                                 Factions (autoload)
  _states: Dictionary[StringName, RecruitState]     _politics: PoliticsState          see §10.1
  get_state(id) / set_state(id, state)              standing(family) / attribute(family, name)
  change_loyalty(id, amount, reason)                relation(a, b)    key "a|b", sorted
  loyalty_band(id) -> Band                          reputation_level(name) / civilian_harm_band()
  assign(id, operation_id)                          apply(effects: Array[EffectData], reason)
  to_save_data() / load_save_data()                 run_dawn(night_results) -> DawnReport
                                                    to_save_data() / load_save_data()
```

- `RecruitState` is a small `RefCounted` holding `state`, `loyalty`, `flags`, and is serialised to a
  dictionary.
- **Loyalty rules** live in `systems/roster/loyalty_rules.gd` (pure, tested): given a recruit's values
  and a choice tag (for example `&"fed_on_innocent"`), return the loyalty change. Choices are tagged
  once in dialogue or quest code, and every recruit reacts according to their own values. This keeps
  loyalty logic out of dialogue files.
- `change_loyalty` takes a `reason` string, which is logged in debug builds. Loyalty bugs are otherwise
  very hard to trace.
- **Seraphina's relationship state** (GDD §7A.3) is not built yet. She is an independent ally, not a
  faction member, so it is **not** a `Roster` entry. It is a small state of its own, designed in M10:
  plain saved data that reacts to the same choice tags as loyalty, with state changes only at designed
  story beats. It includes the **Ruptured** state, and a **violation record**: one entry per hard-line
  crossing, holding the line, its authored severity, context tags, who was hurt, and whether amends were
  completed. It is **not a strike counter**: authored scenes read the record to judge a repeat by
  severity and context (GDD §7A.3, Q-49).
- **Informed consent is enforced in data, not only in writing** (Q-10). A recruit can be turned only if
  their state records informed consent, which only the recruitment flow sets, after the candidate's
  explicit consent (Q-53); no consequence bundle or dialogue approach can set it. The turn action does not exist
  without it, and **no code path turns an unwilling character**.
- Standing transitions are validated (for example *Allied* cannot jump straight to *At war* without a
  story flag), so invalid states fail loudly in debug builds.

### 10.1 The family simulation and reputation
GDD §12.4–12.6. Not implemented; this is the intended shape.

- **State** lives in `Factions` as one `PoliticsState` (`RefCounted`) holding plain values: attributes
  clamped to 0–5, relations as an enum per sorted family pair, standing, key-figure states (including
  vacancies and replacement types), family crisis conditions, notoriety, reputation values, Civilian
  Harm, cooldowns, war modifiers, the night of the last intelligence operation against each family, and
  the seed. It serialises to the dictionary in §6.2.
- **Political numbers never reach release UI** (Q-51). Screens, dialogue and reports read political state
  only through `IntelAssessment`, which returns authored phrases. Only the debug menu reads raw values,
  and only in debug builds.
- **Scope:** it represents the four families, their heads and key figures, their relations, and authored
  events. **No individual vampire or human is ever simulated.** "Ordinary members" exist only as the
  authored effects of an operation.
- **Rules are pure functions**, each in its own small class under `systems/factions/`:

  | Class | Does |
  |---|---|
  | `EffectApplier` | Applies `EffectData` to a `PoliticsState`, clamping values and validating transitions |
  | `ConditionEvaluator` | Evaluates `ConditionData` against a `PoliticsState` and `GameState` flags |
  | `Attribution` | Decides who gets blamed from exposure, victim Intelligence and framing |
  | `FamilyTurn` | Picks the dawn's family events: conditions, then priority, then a seeded tie-break |
  | `Recovery` | Recovers attribute losses by rank (GDD §12.4.4); fills key-figure vacancies after their delay, and picks the replacement type (less competent, more aggressive, politically vulnerable, like for like) from the family's state, never at random |
  | `Crises` | Places and lifts family crisis conditions (GDD §12.4.6), and **guarantees that no family is eliminated before the finale** |
  | `ReputationRules` | Adds reputation from outcome tags and Civilian Harm; turns each value into a qualitative level (several can be known at once) |
  | `IntelAssessment` | Works out Adrian's intelligence tier on a family (limited, reliable, excellent) from informants, double agents, recent intelligence operations and the Map room, then returns the authored phrases for that tier (GDD §12.4.8). Pure, and table-tested |
  | `CivilianHarmRules` | Turns an authored harm event (severity × intent, adjusted by circumstances) into a weight and the running total into a band; marks deliberate harm for Seraphina's hard line 2 and keeps accidental harm separate |
  | `WarResolver` | The finale (GDD §14), reading attributes, relations, modifiers and assignments |

- **Determinism:** the same state and seed always give the same dawn. The seed is saved, so reloading
  and repeating the same night gives the same result. This makes bugs reproducible and stops players
  "rerolling" dawns.
- Every change made by an effect is recorded with a short reason in debug builds, for the same reason
  as loyalty changes: politics bugs are otherwise impossible to trace.

---

## 11. Testing and verification

| Layer | How | When |
|---|---|---|
| Scripts parse and scenes load | `tests/tools/validate_project.gd`, run headless: loads every script and scene outside `addons/` and **exits 1 if Godot reports any error**. Verified in M2 against a broken script and a scene with a missing dependency. `--import` alone is not enough: it exits 0 on parse errors | Every change |
| Art pipeline tools (`tools/art/`) | GdUnit4 suites in `tests/art/` build their images in memory. Every checker rule and conversion step has a passing case and a deliberately invalid case. A guard test fails if the committed palette swatch drifts from the `.gpl` file | Every change to the tools or the palette |
| Art in a real scene (M3) | `tests/art_scene/` (disposable) captures each location in normal and Enhanced Senses states and measures readability with `ArtReadability` (Art Bible §4.3); `--perf` reports GPU time. Assets are checked with `check_asset.gd` and the ledgers with `check_ledgers.gd` | Every new or changed asset; before any asset is approved |
| Pure logic (resolvers, loyalty rules, save migration, standing transitions) | Unit tests with **GdUnit4 6.2.2** (chosen by the owner in M2; `addons/gdUnit4/`). Test suites are `*_test.gd` files under `tests/` extending `GdUnitTestSuite`. Headless runs need `--ignoreHeadlessMode`. Exit code 0 means pass, 100 means fail | Every change to that logic |
| Save round trip | Test: build state, save, reset, load, compare | Every change to saved state |
| Dialogue and quests (§8.4.5) | GdUnit4: table tests for conditions and story effects, a quest path test per approach, and a content lint (ids resolve, an unconditional approach in every main-story quest, no consent on Intimidating or Deceptive responses, dialogue files call only the bridge) | From M5 (dialogue) and M7 (quests); every change to dialogue or quest content |
| Gameplay | Manual play in the editor against a checklist per milestone | End of each milestone |
| Story states | **Debug menu** (debug builds only): set flags, jump to chapters, change loyalty and standing, add items; later also family attributes, relations and reputation, and forcing a family event | Built in M6, extended in M11; essential for testing a branching story |
| Family simulation | Table-driven unit tests for `FamilyTurn`, `Attribution`, `Recovery` and `ReputationRules`; a **headless balance run** that plays 40+ simulated nights with scripted strategies (all-violent, all-political, mixed) and reports values that run away, such as every family at 0 or no family ever recovering. It also asserts that **no family is ever eliminated before the finale** | M11, and after every change to events or numbers |
| Combat and HQ time share | A debug-build timer records time in combat, and time on HQ **planning and administrative report screens** (the operations board, assignments, roster and politics panels, the dawn report), against total play time each session. **Not counted as HQ time:** narrative conversations, character interactions and walking around the HQ. Playtests check the 25–35% combat target (GDD §9) and the soft target of about 15% or less of HQ time (GDD §1A.5) | From M8 (combat) and M9 (HQ); reviewed at the M13 scope gate |

"It compiles" is not "it works". A feature counts as verified only when it has been run in Godot and the
checklist item has been observed.

The exact commands are in `CLAUDE.md` ("Commands"). GdUnit4's officially listed compatibility stops at
Godot 4.7.1; on 4.7.2 it was verified with a passing suite and a deliberately failing test (exit code 100)
in M2. Re-check that whenever either version changes.

---

## 12. Future expansion considerations

Things to keep possible without building them now:

| Future need | What we do now to keep it cheap |
|---|---|
| **Localisation** | All player-facing text lives in dialogue files and content resources, never hard-coded in scripts. Godot's translation system can be added later |
| **Controller and Steam Deck** | Input actions only (§9). Integer scaling means letterboxing at 1280×800, which is acceptable |
| **Steam release** (achievements, cloud saves) | Saves are small JSON files in `user://`; achievements would later come from `EventBus` events. GodotSteam can be evaluated at release time |
| **Accessibility** | Text speed, input rebinding, screen-shake toggle, and never conveying information through colour alone (Art Bible §9) |
| **More content** (extra recruits, operations) | Data-driven content plus registries mean new content is mostly new `.tres` files |
| **Linux build** | Godot exports it cheaply; avoid Windows-only paths and APIs |

Out of scope, and should stay so: multiplayer, procedural generation, modding support, a 3D renderer,
open-world NPC schedules.

---

## 13. Decision log

| Date | Decision | Status | Reason |
|---|---|---|---|
| 2026-11-01 | Godot 4.7, GDScript, standard build | Decided | Brief requires Godot 4 and GDScript; 4.7.2 is the latest stable |
| 2026-11-01 | **M2:** Godot 4.7.2-stable installed as a portable build outside the repository (the path is in the git-ignored `CLAUDE.local.md`), checked against the official SHA-512 and code signature; export templates installed in `%APPDATA%\Godot\export_templates\4.7.2.stable\` | Done | Owner approved the download |
| 2026-11-01 | **M2 complete**, approved by the owner. Approved together: Godot 4.7.2, Forward+, transform snapping on, vertex snapping off, the camera rules (§2.2), GdUnit4 6.2.2 | Done | Rows below give each decision's reasons |
| 2026-11-01 | **M2: Forward+** as the renderer | **Decided by the owner** | Identical visuals to Compatibility, ample performance on an integrated GPU, better diagnostics (§2.1) |
| 2026-11-01 | **M2: snap 2D transforms to pixel on**, vertex snapping off | **Decided by the owner** on measured evidence; set in `project.godot` | Without it, light bands and edges shimmer and sprites slide against the floor; vertex snapping changed nothing (§2.2) |
| 2026-11-01 | **M2: camera follows in whole pixels; no `Camera2D` position smoothing; custom smoothing rounds with `floor(v + 0.5)`** | **Decided by the owner**; implemented in M4, which must also validate it visually with real assets | Built-in smoothing plus snapping shook the player by 1 px up to 236 times in 3.5 s; the whole-pixel follow measured clean (§2.2) |
| 2026-11-01 | **M3-T1: art-pipeline tooling in GDScript** under `tools/art/`. `ArtPalette` loads the `.gpl` master palette; `ArtConvert` handles background removal, area and nearest resizing, palette mapping without dithering, hard alpha and outline; `ArtCheck` covers size, grid, palette, black and white, alpha and feet baseline. Thin command-line wrappers run headless with `-s`. No external dependencies; tested with GdUnit4. `tools/` is excluded from export presets when they are created (M12) | Done; approved by the owner 2026-11-01 (area sampling preferred, nearest kept as an alternative; no rendering or camera changes) | "Godot-native first": no Python or other runtime to install, testable with the existing GdUnit4 setup |
| 2026-11-01 | **Release builds include only `release-approved` assets.** Placeholders, and assets made for the project that are still awaiting approval (whatever their production method), are excluded. A headless ledger check compares every file under `assets/` with `assets/ASSET_LICENSES.md`; in release mode it fails if any referenced asset is not `release-approved`. The export preset also excludes `assets/placeholder/` | Proposed: the ledger check is built in M3, the export filter when the preset is created (M12) | Owner AI-art policy (Art Bible §10) |
| 2026-11-01 | **Ledger check built (M3 Phase 4):** `ArtLedger` and `tools/art/check_ledgers.gd`. Normal mode: coverage, valid and unique rows, a provenance entry with a matching method. `--release`: every file under `assets/` (except `assets/placeholder/`) and every asset referenced by game content must be `release-approved` with a recorded final approval. Method `ai-pixel-map` added at M3 closure (D11) | Done; approved by the owner 2026-11-01 | Makes the release rule above executable |
| 2026-11-01 | **M3 art is authored as text pixel maps** (`art_source/**/*.txt`, rendered by `tools/art/render_pixel_map.gd`, `ArtPixelMap`). Colours are palette names, so off-palette pixels cannot exist; every pixel is diffable | Done; approved by the owner 2026-11-01 | Converting generated references did not survive 32 px (E1a); no external tool is needed |
| 2026-11-01 | **Greyscale readability metric** (`ArtReadability`): edge luma difference ≥ 16 on ≥ 80% of object boundary pairs, measured on real 1× captures (Art Bible §4.3). `check_asset` gained `pixel_scale` and `frames` rules | Done; approved by the owner 2026-11-01 | Turns the Art Bible's greyscale test into a number |
| 2026-11-01 | **Smooth light falloff** for `PointLight2D` (Art Bible §8.1). No rendering or camera settings changed in M3 | Decided by Claude as routine, reversible; approved with M3 on 2026-11-01 | Both pass readability; stepped draws ring targets across characters |
| 2026-11-01 | **M2: GdUnit4 6.2.2** as the test framework (addon, vendored in `addons/gdUnit4/`, editor plugin not enabled) | Decided by the owner | Reason for the dependency: assertions, test discovery, headless runner and JUnit/HTML reports that would otherwise be hand-built. Verified on 4.7.2 in M2. GUT 9.7.1 was the alternative considered |
| 2026-11-01 | **M2: `tests/tools/validate_project.gd`** as the headless validation step | Decided | `--import` and a null check on `load()` both miss parse errors; the validator counts engine errors through a `Logger` |
| 2026-11-01 | **M2:** the nine collision layers named in `project.godot` (§4.4) | Done | Code and scenes use names, not numbers |
| 2026-11-01 | 640×360, integer scaling, nearest filter | Proposed | Pixel-perfect at common resolutions; confirm in the M3 art test |
| 2026-11-01 | Forward+ renderer | Proposed | Default; compare with Compatibility in M2 |
| 2026-11-01 | JSON saves at checkpoints only | Proposed | Security, readability, migration, and avoiding mid-scene serialisation |
| 2026-11-01 | Dialogue Manager addon | Proposed, pending M5 spike | Dialogue is core; a custom system is a time sink |
| 2026-11-01 | No CombatManager or NPCManager autoloads | Proposed | Components and scene data cover these |
| 2026-11-01 | Explicit content registries | Proposed | Avoid export-only folder-listing bugs |
| 2026-11-01 | Family simulation as authored events plus pure rules, resolved only at dawn, deterministic with a saved seed | Proposed | Owner direction: lightweight, no real-time or grand-strategy simulation |
| 2026-11-01 | Closed sets of condition and effect types, not a scripting language | Proposed | Keeps the political layer data-driven without becoming an engine within the engine |
| 2026-11-01 | Five mission templates for all political and aggressive operations | Proposed | Owner direction: reuse existing mission mechanics |
| 2026-11-01 | Reputation and Civilian Harm as internal values, read only through qualitative levels and bands | Proposed (owner decisions Q-43, Q-48) | No player-facing meters; content depends on levels, not numbers |
| 2026-11-01 | Replacement type chosen by rule from family state, not randomly | Proposed (owner decision Q-41) | Deterministic and testable; lets the player plan successions |
| 2026-11-01 | Turning gated on a recorded informed-consent state; no code path turns an unwilling character | Decided (owner decision Q-10) | Makes the core ideological line impossible to break by accident in code or content |
| 2026-11-01 | Seraphina's hard-line crossings stored as a violation record, not a counter | Proposed (owner decision Q-49) | Authored scenes need severity and context to judge a repeat; a counter would make it a two-strike rule |
| 2026-11-01 | Civilian Harm weight = severity × intent, adjusted by authored circumstances | Proposed (owner confirmation of Q-48) | Proportional consequences while staying deterministic and testable |
| 2026-11-01 | Political state reaches release UI only through `IntelAssessment` phrases; raw numbers are debug-only | Decided (owner decision Q-51) | No numerical strategy dashboard; numbers stay internal for the simulation, balancing, tests and the war |
| 2026-11-01 | **Player-driven dialogue and quests** (§8.4): one reusable `ConsequenceData` shared by dialogue, quests and operations; local story effects applied at once, political effects queued for dawn; NPC attitudes and the choice record in `GameState`; approaches and convergence in `QuestData`; pure `ConditionEvaluator`, `ConsequenceApplier` and `QuestRules`; no new autoload | Proposed (owner requirement, GDD §8A); the condition and effect vocabulary is decided (Q-53, 2026-11-01) | Data-driven, deterministic and testable, without a scripting language, and within the dawn-only rule for political change |
| 2026-11-01 | Dialogue Manager kept as the first choice **for lines and flow only**, behind a `StoryBridge` limited to the closed condition types and consequence ids, enforced by a lint test; a minimal in-house runner is the fallback | Proposed, pending the M5 spike (acceptance criteria revised, §8.4.4) | Its plain-text format saves the most writing time. Its unrestricted expressions would bypass the closed lists |

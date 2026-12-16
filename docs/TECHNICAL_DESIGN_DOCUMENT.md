# Blood & Sovereignty: Technical Design Document

Authority: the architecture: engine settings, structure, data, saves, autoloads and system design (current sections;
the "as built" notes record what each milestone built). Status: current. Last reviewed: 2026-11-11. Milestone status:
[milestone register](project/MILESTONES.md).

> **Superseded (2026-11-11, by the KB governance framework):** the version line below. As-built sections now run
> through M14 addendum 4 (§9 "The UX redesign (M14)"), not only to M9. Current: the header above.

Version 0.1, 2026-11-01. Status: draft for owner review. Sections built so far are marked "as built"
(M2 settings and camera trial, M3 art tooling, M4 world foundation, M5 dialogue and game state, M6
save, load and debug tools, M7 quests, evidence and investigation, M8 combat core and light stealth, M9
the night cycle and the HQ); the rest is the plan that later
milestones build to and update.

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
| Camera follow | Whole-pixel follow (§2.2); **never** `Camera2D.position_smoothing`; custom smoothing rounds with `floor(v + 0.5)` | `[DECIDED]` by the owner, 2026-11-01. **Built in M4** (`core/camera/`, §2.2 "As built"); **the owner's visual validation with real art in motion is deferred to the full-game review** (owner, 2026-11-01) | With snapping on, Camera2D's built-in smoothing makes the player shake by one pixel on screen (§2.2) |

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
- **Exporting.** The export templates are installed, but no export preset exists until M13. **As built
  (M13):** the "Windows Desktop" preset (§9 "The vertical slice (M13)", "Export").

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

**As built in M4 (2026-11-01).** `core/camera/pixel_camera.gd` (`PixelCamera`, pure maths, unit-tested)
and `core/camera/world_camera.gd` (`WorldCamera`, the node in `Main`):
- Rules 1–3 as written: speed 5.0, `px(v) = floor(v + 0.5)`, output `px(target) − px(target − s)`.
  `position_smoothing_enabled` is off, and Camera2D's own limits are not used.
- **The smoothed value `s` is clamped** to the allowed camera centres, not only the output. At a
  location's edge the player's offset from the screen centre still changes only when the lag crosses a
  whole pixel, and the camera eases out from an edge instead of starting at full speed.
- An axis where the location is smaller than the view is centred on a whole pixel.
- `snap_to_target()` on arrival, so the camera never smooths across a transition.
- **Update order:** `_physics_process` at physics priority 1000, after the player's move in the same
  tick. That is the M2 trial's order (move the figure, then place the camera). `_process` would advance
  the lag on frames where the player has not moved (a 144 Hz display at the 60 Hz tick) and bring back
  the 1 px shake. This is reasoned from the findings above, **not measured**.
- Assumes an even view size (640×360 is): a whole-pixel centre then puts every view edge on a whole pixel.
- Rule 4 (screen shake, pans) has no user yet.
- **Deferred to the full-game review** (owner, 2026-11-01): the owner's visual check with real art in
  motion (above). M4 was accepted on the measured evidence.


---

## 3. Folder structure

```
res://
├─ project.godot
├─ CLAUDE.md                  Rules for AI-assisted sessions
├─ docs/                      Design documents (this file and others)
│  └─ quests/                 Quest and dialogue design notes in the templates (M7)
├─ core/                      Cross-cutting glue: event bus, game state, save, scene routing, debug
│  ├─ autoload/               Scripts registered as autoloads
│  ├─ state/                  Story state and its pure rules (M5)
│  ├─ save/                   Save files, envelope, migrations, checkpoint check, slot summary (M6)
│  └─ content/                Content classes and registries shared by several systems (M5)
├─ systems/                   One folder per game system: its manager, data classes, logic, tests
│  ├─ dialogue/
│  ├─ quests/                 Quest data, rules, state and the `Quests` autoload (M7)
│  ├─ factions/
│  ├─ roster/                 Recruits and loyalty
│  ├─ operations/             Night operations and dawn resolution
│  ├─ combat/                 Shared combat components and data
│  └─ abilities/              Enhanced Senses (M7)
├─ content/                   Authored data: .tres resources and dialogue files. Writers work here
│  ├─ characters/
│  ├─ recruits/
│  ├─ families/
│  ├─ quests/                 Quest resources and the quest registry (M7)
│  ├─ operations/
│  ├─ items/                  Evidence and key items, and the item registry (M7)
│  └─ dialogue/
├─ actors/                    Scenes for things that move: player/, npcs/, enemies/
├─ world/                     Locations: world/locations/<district>/<location>.tscn, tilesets
├─ ui/                        HUD, dialogue box, menus, journal (ui/journal/, M7), HQ screens, theme
├─ assets/                    Imported final art, audio and fonts (licence ledger: ASSET_LICENSES.md)
├─ art_source/                Pixel-art source files (Pixelorama, LibreSprite) and the palette. Has .gdignore, so Godot skips it
├─ tools/                     Development tools, never game code. tools/art/: palette, conversion, pixel-map rendering, asset, ledger and readability checks (M3). Excluded from export presets
├─ tests/                     Test runner config and cross-system tests
└─ addons/                    Third-party addons, created only when one is adopted
```

`[PROPOSED]` **Rule of thumb:** code lives next to the system it belongs to. Content lives in `content/`
so writers and designers never have to dig through code folders. Only the top-level folders exist today;
subfolders are created by the milestone that first needs them.

**As built (M7):** M7 created `systems/quests/` (`QuestData`, `ObjectiveData`, `ApproachData`,
`QuestRegistry`, `QuestStatus`, `QuestProgress`, `QuestRules`, `QuestBook`, `QuestSaveSection` and the
`Quests` autoload's `quest_manager.gd`), `systems/abilities/` (`EnhancedSenses`, its shader and
`SensesRim`), `ui/journal/`, `content/quests/`, `content/items/` and `docs/quests/` (the demo quest's design
notes; the quest template had planned that folder for M12). `ItemData` and `ItemRegistry` live in
`core/content/`, beside the other shared registries, and the clue components `SensesHighlight` and
`SensesReveal` in `world/components/`. Tests stay under `tests/m7/`, not in the system folders.

**As built (M8):**

| Folder | What M8 put there |
|---|---|
| `systems/combat/` | The components and data (`CombatLayers`, `DamageInfo`, `Health`, `Hitbox`, `Hurtbox`, `Feedable`) and the `Vitals` autoload's `vitals_manager.gd` [SUPERSEDED by OB-2026-11-08 Blood decision (M14 plan §4C G3): `Vitals` and the `vitals` section were removed; save version 7] |
| `systems/combat/fx/` | Combat feedback (`CombatFeedback`, `HitFlash` and its shader, `HitStop`, `HitSparks`), the debug `HitboxOverlay`, and the combat clock (`CombatClock`, `CombatClockCounter`) |
| `systems/abilities/` | Added `BloodBoltAbility`, `BloodBoltProjectile`, `ShadowStepAbility`, `ShadowStepRules`, `ShadowFlicker`, `FeedingAbility`, `FeedTargeting`, `SensesDrain`, `AbilityCooldown`, `BodyQuery` |
| `actors/player/` | Added `PlayerMelee`, `MeleeCombo`, `PlayerDash`, `DashRules`, `PlayerAim` |
| `actors/enemies/` | New: `Enemy` (`brawler.tscn`), `Guard` (`guard.tscn`), `EnemyBrain`, `EnemyVisuals`, `EnemyLook`, `StrikeTelegraph`, `GuardAlert`, `PatrolRoute`, `SightCone`, `AlertGlyph` |
| `ui/hud/` | New: the combat HUD (`Hud`) |
| `core/main/` | Added `respawn.gd` (`Respawn`, death and respawn) |
| `core/camera/` | Added `screen_shake.gd` (`ScreenShake`) |
| `tools/world/` | Added `build_demo_combat.gd`, called by `build_demo.gd` |

Tests are under `tests/m8/`.

**As built (M9):**

| Folder | What M9 put there |
|---|---|
| `systems/operations/` | New: `OperationData`, `OutcomeData`, `OperationRegistry`, `OperationResult`, `NightPhase`, `DawnReport`, the pure rules (`OperationResolver`, `NightClock`, `DawnResolution`, `NightCycleSection`) and the `NightCycle` autoload's `night_cycle.gd` |
| `systems/headquarters/` | New: `FacilityData`, `FacilityRegistry` and the `Headquarters` autoload's `headquarters.gd` |
| `content/operations/`, `content/facilities/` | New: the five demo operations and the Map room, each with its registry |
| `world/components/` | Added `OperationsBoardStation`, `FacilitySlot`, `FacilityVisual` (the greybox map table) and `HqBed` |
| `world/locations/demo/` | Added `hq.tscn` (`loc_demo_hq`) |
| `ui/hq/` | New: `HqScreen` (shared), `OperationsBoard`, `HqNote`, `FacilityPrompt`, `DawnReportScreen` and the debug `HqScreenClock` |
| `ui/debug/` | Added `debug_night_section.gd` (`DebugNightSection`, the Night page) |
| `tools/world/` | Added `build_demo_hq.gd`, called by `build_demo.gd` |

Tests are under `tests/m9/`.

**As built (M10):**

| Folder | What M10 put there |
|---|---|
| `systems/roster/` | New: `RecruitData`, `RecruitState` (states and bands), `RecruitRegistry`, `LoyaltyRuleData`, `LoyaltyRuleTable`, the pure rules (`LoyaltyRules`, `TurningRules`, `BetrayalRules`, `RosterSection`), `RecruitmentFlow` (with its inner `ConsentRecord`) and the `Roster` autoload's `roster_manager.gd` |
| `content/roster/` | New: the recruit registry, the demo recruit and the loyalty rule table. **The tree above planned `content/recruits/`;** the folder is named after its system |
| `content/characters/`, `content/dialogue/` | Added `char_demo_recruit.tres` and `demo_recruit.dialogue` |
| `world/components/` | Added `RosterStation` |
| `ui/hq/` | Added `RosterPanel`, `RosterWords`, `RecruitmentFlowScreen` and `OperationsBoardAssignee` (the board's "Who goes" row) |
| `ui/debug/` | Added `debug_roster_section.gd` (`DebugRosterSection`, the Roster page) |

`tools/world/build_demo_hq.gd` places the recruit's NPC and the roster desk in `loc_demo_hq`. Tests are
under `tests/m10/`.

**As built (M11):**

| Folder | What M11 put there |
|---|---|
| `systems/factions/` | New: the vocabulary (`Politics`), the data classes (§5.1 "As built (M11)"), `PoliticsState`, `PoliticsDawnInput`, `PoliticsReport`, the pure rules (§10.1), `FactionsSection` and the `Factions` autoload's `faction_manager.gd` |
| `systems/operations/` | Added `dawn_processor.gd` (`DawnProcessor`, §8.3) |
| `core/state/` | Added `story_context.gd` (`StoryContext`, §8.4.3) |
| `content/factions/` | New: `politics_content.tres` (the families, starting relations, the test key figure, six events, rumours, assessment phrases) |
| `content/operations/`, `content/consequences/` | Added six greybox assignments (`op_demo_watch_draven`, `op_demo_lieutenant_blackmail`, `op_demo_lieutenant_ambush`, `op_demo_lieutenant_turn_soldiers`, `op_demo_frame_morvane`, `op_demo_strike_morvane_head`) and their consequences |
| `world/components/` | Added `MapTable` (the politics table's station) |
| `ui/hq/`, `ui/debug/` | Added `PoliticsScreen` and `debug_factions_section.gd` (`DebugFactionsSection`, the Factions page) |

`tools/world/build_demo_hq.gd` places the politics table in `loc_demo_hq`. Tests are under `tests/m11/`.

**As built (M12):**

| Folder | What M12 put there |
|---|---|
| `systems/audio/` | New: the vocabulary (`AudioIds`), the data classes (§5.1 "As built (M12)"), `AudioSettings`, the `Audio` autoload's `audio_manager.gd` and its helpers (`MusicFader`, `AmbienceMixer`, `SfxPool`), and the director (`AudioDirector`, `AudioActorCues`, `AudioWorldCues`, the pure `MusicRules` and `FootstepCadence`) |
| `content/audio/` | New: `audio_content.tres`, every id's streams and every location's profile, written by `tools/content/build_m12_audio.gd` |
| `assets/audio/` | New: `music/`, `ambience/`, `sfx/` (third-party files, each `candidate` in `ASSET_LICENSES.md`) |
| `assets/placeholder/audio/` | New: the one procedural placeholder, `amb_gaslamp_placeholder.wav` |
| `assets/` | Added `CREDITS.md`, generated from the ledger |
| `tools/audio/` | New: `make_placeholder_sounds.gd` (the procedural placeholder), `asset_credits.gd` (`AssetCredits`) and `make_credits.gd` (writes `assets/CREDITS.md`) |
| `tools/content/` | Added `build_m12_audio.gd` |
| `art_source/audio_licences/` | New: licence proof per source (the page's key text, archived 2026-11-03) and the CC0, CC BY 3.0 and CC BY 4.0 licence texts. Outside the build |
| `ui/menus/` | Added `AudioSettingsScreen` and `UiSounds` |
| `core/main/` | `main.tscn` gained the `AudioDirector` node; `main.gd` points `Audio` at the real settings file (§6.6) |
| project root | Added `default_bus_layout.tres` (the four buses) |

Tests are under `tests/m12/`.

**As built (M13):**

| Folder | What M13 put there |
|---|---|
| `ui/title/` | New: `TitleScreen` (`title_screen.tscn`, the project's main scene), `GameStart` and `SliceEndCard` (§9 "The vertical slice (M13)") |
| `core/main/` | Added `new_game_data.gd` (`NewGameData`) |
| `content/story/` | Added `new_game.tres`, the New Game and end-of-slice data |
| `actors/common/` | New: `actor_frames.gd` (`ActorFrames`), shared by enemies, guards and NPCs |
| `actors/player/` | Added `feeding_embrace.gd` (`FeedingEmbrace`) |
| `actors/enemies/`, `actors/npcs/` | The slice characters' `*_frames.tres` (SpriteFrames): two for enemies, nine for NPCs and captives |
| `world/props/` | Added `prop_atlas.gd` (`PropAtlas`) and the four `slice_*_atlas.tres` |
| `world/locations/slice/` | New: `docks.tscn` (`loc_slice_docks`), `warehouse.tscn` (`loc_slice_warehouse`) |
| `world/tilesets/` | Added `slice_docks.tres`, `slice_interior.tres` |
| `tools/world/` | Added `build_slice.gd`, `build_slice_docks.gd`, `build_slice_warehouse.gd`, called through `build_demo.gd` |
| `tools/content/` | Added `build_m13_slice.gd`, called by `build_m11_content.gd` |
| `tools/build/` | New: `export_windows.ps1` |
| project root | Added `export_presets.cfg`; `.gitignore` ignores `/builds/` |

Tests are under `tests/m13/`.

**As built (M14)** (§9 "The UX redesign (M14)"):

| Folder | What M14 put there |
|---|---|
| `systems/guidance/` | New: `GuidanceDirector`, `GuidanceSteps`, `GuidanceAbilityWatch`, `HintData`, `HintRegistry` |
| `systems/abilities/` | New: `AbilityStatus`, `BloodVeil` + `BloodVeilRules` + `VeilMist`, `BloodFrenzy` + `BloodFrenzyRules`, `PredatoryGrasp` + `GraspTargeting`, `SensesFigures`, `SensesSilhouette` (+ shader). **Removed:** `DashRules`, `ShadowStepAbility`, `ShadowStepRules`, `ShadowFlicker` |
| `actors/player/` | Added `takedown_cue.gd` (`TakedownCue`). **Removed:** `player_dash.gd` (`PlayerDash`) |
| `actors/enemies/` | Added `enemy_stance.gd` (`EnemyStance`), `awareness_ring.gd` (`AwarenessRing`) |
| `world/components/` | Added `hint_zone.gd`, `story_exit.gd`, `senses_trail.gd`, `senses_note.gd` |
| `world/props/` | Added `fireplace_fire.gd` (`FireplaceFire`) and five more `slice_*_atlas.tres` |
| `ui/journal/` | Added `JournalPageHost`, `JournalItemsView` |
| `ui/hud/` | Added the `ObjectiveTracker`, `AbilityBar`, `AbilityBarSlot`, `AbilityPage` |
| `ui/notice/` | Added `GuidanceCard` (`pickup_toast.tscn`, `hint_card.tscn`) |
| `ui/map/` | New: `MapData`, `MapDistrictData`, `MapPlaceData`, `MapKnowledge`, `MapCanvas`, `GravenholmMap`, `MapScreen` |
| `content/hints/` | New: 19 `hint_*.tres` and `hint_registry.tres` |
| `content/world/` | New: `gravenholm_map.tres` |
| `systems/audio/` | Added `machine_settings.gd` (`MachineSettings`), `typing_ticks.gd` (`TypingTicks`) |
| `tools/qa/` | New: `hidden_run.py` |
| `tools/world/` | Added `slice_texts.gd` (every player-facing string the slice builders write) |
| `assets/vfx/`, `assets/ui/abilities/`, `assets/ui/map/` | New: ability effects, the ability icons, the map art (all `candidate`; Art Bible §11.4) |

Tests are under `tests/m14/` (`ability_*`, `abilitybar_*`, `audio_*`, `combat_*`, `content_*`, `guide_*`, `map_*`,
`senses_*`, `world_*`; the hidden-run fixture in `tests/m14/fixtures/`).

---

## 4. Scene organisation

### 4.1 The persistent main scene `[DECIDED]`, built in M4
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

**As built (M4):** `core/main/main.tscn` is the project's main scene (`run/main_scene`).
- Nodes: `World/WorldRoot`, `World/WorldCamera` (beside the location, so it survives swaps), `UI`
  (layer 10: `InteractionPrompt`, `InspectNotice`), `Transition` (layer 20: `ScreenFade`).
- `main.gd` creates the one player, calls `SceneRouter.setup()`, and starts at `start_location` /
  `start_spawn` (`loc_demo_street` / `start`), fading in from black.
- "Black" is Night 1 (`#0B0E1A`), the darkest palette colour; pure black is not in the palette.
- HUD and Menus come with the milestones that need them. **M5** added `UI/DialogueBox` after
  `InspectNotice` (§9 "Dialogue box").
- **M6** added the menus after `DialogueBox`, as direct children of `UI` (no `Menus` node):
  - `SaveMenu` (`ui/menus/save_menu.tscn`): opens on `EventBus.save_point_used`;
  - `PauseMenu` (`ui/menus/pause_menu.tscn`), holding its own `LoadMenu` and `Confirm` (a `ConfirmBox`);
  - `DebugMenu` (`ui/debug/debug_menu.tscn`): freed at start-up in release builds.

  So `UI` is now `InteractionPrompt`, `InspectNotice`, `DialogueBox`, `SaveMenu`, `PauseMenu`,
  `DebugMenu`. The pause, load and save menus run while the tree is paused (§9 "Menus").
- **M7** added (M7 plan D6, D8):
  - `UI/Journal` (`ui/journal/journal.tscn`), between `PauseMenu` and `DebugMenu` (§9 "Journal");
  - `EnhancedSenses` (a `Node`, `systems/abilities/enhanced_senses.gd`), a direct child of `Main` between
    `UI` and `Transition`. It makes its own two canvas layers: the dimming shader on layer 5 and the clue
    rims on layer 6, both below the UI (layer 10) and the fade (layer 20) (§9 "Enhanced Senses").

  So `Main` is now `World` (`WorldRoot`, `WorldCamera`), `UI` (`InteractionPrompt`, `InspectNotice`,
  `DialogueBox`, `SaveMenu`, `PauseMenu`, `Journal`, `DebugMenu`), `EnhancedSenses` and `Transition`
  (`ScreenFade`).
- **M8** added (M8 plan D10, D13, D15):
  - `CombatFeedback`, `HitboxOverlay` and `CombatClock`, direct children of `Main` between `World` and `UI`.
    The overlay and the clock free themselves at start-up in release builds;
  - `UI/Hud` (`ui/hud/hud.tscn`), the first child of `UI` (§9 "HUD");
  - `Respawn` (`core/main/respawn.gd`), made in code by `main.gd` at start-up, not in the scene (§9
    "Player").

  So `Main` is now `World`, `CombatFeedback`, `HitboxOverlay`, `CombatClock`, `UI` (`Hud` first, then the
  M7 list), `EnhancedSenses`, `Transition`, and `Respawn` at run time.
- **M12** added `AudioDirector` (`systems/audio/audio_director.gd`), a direct child of `Main` after
  `HqScreenClock` (M9), before `UI` ("Audio (M12)" below), and the `PauseMenu` now also holds its
  `AudioSettings` screen (§9 "Menus").
- **M13:** `run/main_scene` is now the title screen (`ui/title/title_screen.tscn`), not `main.tscn`. The title
  instances Main, sets its exports and makes it the current scene (§9 "The vertical slice (M13)"). Main gained
  `start_slot` (default -1) and `start_slot_refused`. `GameStart.make_main` adds the `SliceEndCard` as a child
  of Main (a `CanvasLayer`, layer 15: above the UI, below the fade). `main.tscn`'s defaults
  (`loc_demo_street` / `start`) are unchanged, so every test and harness that instances it is unchanged.

### 4.2 Location scene template `[DECIDED]`, built in M4
Every location (street, interior, HQ) follows the same layout so tools and code can rely on it:

```
Location (Node2D, location.gd: @export location_id: StringName)
├─ CanvasModulate                   night ambience (Art Bible §8)
├─ Ground (TileMapLayer)
├─ GroundDetail (TileMapLayer)
├─ Walls (TileMapLayer, with collision)
├─ FloorProps (Node2D)               flat floor props (letters, notebooks): under every actor (M4)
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

**As built (M4):**

| Part | File | Notes |
|---|---|---|
| `Location` | `world/location/location.gd` | `location_id`, `bounds: Rect2i` (the camera area, in the location's own coordinates), `get_spawn(id)`, `get_sorted_root()` |
| `SpawnPoint` | `world/location/spawn_point.gd` | A `Marker2D` named by the spawn id, with a `facing` |
| `LocationRegistry` | `world/location/location_registry.gd`; data in `content/locations/location_registry.tres` | Explicit id → scene path list |
| `SceneRouter` | `core/autoload/scene_router.gd` | See the transition order below |
| `ScreenFade` | `ui/transition/screen_fade.gd` | Awaitable `fade_out` / `fade_in`; both always finish on a later frame |
| Demo locations | `world/locations/demo/` | `loc_demo_street` (960×448, larger than the view both ways), `loc_demo_study` (400×208, centred), `loc_demo_yard` (640×368). Demo only, not story content |

**`SceneRouter.go_to(location_id, spawn_id)`, in order:**
1. **Validates everything before the fade:** the id is registered, the scene loads, it is a `Location`,
   it has `Sorted`, and it has the spawn. An error is a `push_error` and leaves the current state as it
   was; no crash.
2. Blocks the player's input with reason `&"transition"`, then fades out over 0.25 s (0 s on the first
   arrival).
3. Frees the old location, adds the new one under `WorldRoot`, and moves the player into `Sorted`.
4. `place_at` the spawn; then the camera's `set_bounds` (the location's bounds shifted into global
   coordinates), `follow` and `snap_to_target`.
5. Fades in over 0.3 s (0.6 s on the first arrival), then releases the input block.

A second `go_to` during a transition is ignored. Because a fade always ends on a later frame, an `Exit`
that fires from a physics callback never swaps locations inside it.

**Authoring rules (M4):**
- Doors and edge exits live under `Exits`. Doors are `Door` interactables; edge exits are `Exit` areas.
- **Spawn points sit just outside interaction reach** (28 px from a door's threshold) and **never inside
  an exit**, so arriving never re-triggers a door prompt or an exit.
- **M6: no spawn point lies within reach of any interactable,** so arriving by a door, an exit or a load
  never starts with a prompt. Checked over every real location by
  `tests/m6/world_study_save_point_test.gd`.
- **Invisible edge blockers** (`Walls/EdgeBlockers`, a `StaticBody2D` on `world`) close every side where
  the walkable area ends and there is no wall.
- An interior smaller than the view is surrounded by Night 1 that no light reaches, so light does not
  spill outside the room.
- The demo scenes, TileSets, prop scene, lighting presets and registry are written by
  `tools/world/build_demo.gd`. It **overwrites** them; once a scene is edited in the editor, the scene is
  the source of truth (see the script's header).
- **As built (M13)** (M13 plan H3, H4, H7):
  - **Sub-builders.** `build_demo.gd` calls `tools/world/build_slice.gd`, which builds `loc_slice_docks`
    (`build_slice_docks.gd`; spawns `from_hq`, `rest`, `warehouse_front`, `warehouse_hatch`; a second
    `SavePoint` on the quay bench) and `loc_slice_warehouse` (`build_slice_warehouse.gd`; spawns `front`,
    `hatch`; no save point). `build_demo.gd` still writes the one location registry ("Lowtown quay", "Sable
    warehouse"). `build_slice.gd`'s `check_content` stops the build before anything is written if an id it
    names is missing; a missing `*_frames.tres` stops it too. The world hooks are listed in
    `docs/quests/slice_world_hooks.md`.
  - **Per-atlas props.** `Prop.atlas` (a `PropAtlas`: texture, cell, columns, glowing indexes) draws from
    another atlas; null keeps `Prop.ATLAS`, the M3 atlas, exactly as before. The four slice atlases are
    32×48 cells in 8 columns, and 64×64 in 4 for the large props (`build_slice.gd`'s `PROP_ATLASES`, the one
    table to swap art). `SensesRim.frame_image` reads a prop's own atlas and cell.
  - **The HQ** (`loc_demo_hq`, `build_demo_hq.gd`) is re-skinned with the slice art. Every station keeps its
    place and node name, and `from_yard` stays the first spawn; `from_quay` is added. Gating by negated
    `PresenceCondition`s: the yard door, its prop and the demo recruit are present only without
    `flag_slice_active`; the quay door, packet and notebook only with it; the bed's Sleep only without
    `flag_slice_work_pending` (the bed stays). The end note needs `flag_slice_dawn_passed`; Ida by the stove
    needs her recruit state candidate, recruited or active. The demo never sets either slice flag, so the
    demo HQ is as before.
  - **Godot 4.7.2 crash:** a `const` typed collection of packed arrays built from literals is corrupt and
    crashes on read (signal 11). The builders use plain arrays (`build_slice.gd`, `build_slice_docks.gd`).

### 4.3 Reusable components `[PROPOSED]`; `Interactable` built in M4, `PresenceCondition` in M5, `SavePoint` in M6, `SensesHighlight` and `SensesReveal` in M7, the combat components in M8
Small scenes or scripts that are attached rather than inherited:

| Component | Node type | Does |
|---|---|---|
| `Interactable` | Area2D | Shows a prompt; emits `interacted(actor)` |
| `Health` | Node | Holds HP; emits `damaged`, `died` |
| `Hitbox` / `Hurtbox` | Area2D | Deal and receive damage, carrying a `DamageInfo` |
| `PresenceCondition` | Node | Frees or hides its parent unless GameState flags match (for example "this NPC only appears after Clara's death"). As built (M5) it only hides; see below |

**As built (M4, extended in M5):** `Interactable` and the behaviours below. `Health` and
`Hitbox` / `Hurtbox` were built in M8 ("Combat components as built (M8)", below).

| Part | File | Does |
|---|---|---|
| `Interactable` | `world/components/interactable.gd` | Area2D on layer 7 `interact`; `verb` (the prompt word), `enabled`, `can_interact()`, `interact(actor)`, signal `interacted(actor)`; behaviours override `_on_interacted()` |
| `Door` | `world/components/door.gd` | Verb "Open"; `SceneRouter.go_to(target_location, target_spawn)`. Unusable during a transition |
| `Exit` | `world/components/exit.gd` | Area2D on layer 8 `trigger`, mask 2 (the player only); fires on entry |
| `Inspectable` | `world/components/inspectable.gd` | Sends its `lines` through `EventBus.inspect_requested`. Demo text, not dialogue. **M5:** an optional `consequence` (`csq_…`) applied through `GameState.apply_consequence` **on every use** (setting a set flag again changes nothing), so it **may not record a choice**, which would repeat (`tests/m5/lead_inspectable_content_test.gd`); the source is `<location_id>/<path inside the location>`, or the node's name outside a location |
| `NpcHook` | `world/components/npc_hook.gd` | Verb "Talk"; `character_id`, `dialogue`, `dialogue_start`. **M5:** sends `EventBus.npc_talk_requested(character_id, dialogue, start)`. A missing `character_id` or `dialogue` warns and sends nothing. An `Npc` fills all three in `_ready` (§9) |
| `PresenceCondition` | `world/components/presence_condition.gd` | **M5.** A child of what it controls; `conditions: Array[ConditionData]`, all must hold (empty: always present). Re-checks on `GameState.changed` and (**M7**) `Quests.changed`, so a character can appear while the player watches, and its conditions may read items and quests (§5.1). See below |
| `SavePoint` | `world/components/save_point.gd` | **M6** (§6.2). Verb "Rest"; `spawn_id`. Using it autosaves at its checkpoint (the enclosing `Location`'s `location_id` and `spawn_id`), then sends `EventBus.save_point_used(location_id, spawn_id)`, which opens the save menu. A failed autosave still opens the menu. No enclosing `Location`, an empty `spawn_id` or a spawn the location doesn't have is a content error: it warns, saves nothing and opens nothing. The demo's is invisible, at the study's reading chair |
| `Interactor` | `actors/player/interactor.gd` | On the player. Picks one target with `InteractionTargeting` (below), keeps the prompt up to date, uses the target on `interact`, and blocks input with reason `&"inspect"` until `inspect_closed`; (M5) with reason `&"dialogue"` from `dialogue_started` until `dialogue_ended`; and (M6) with reason `&"menu_<id>"` from `menu_opened(id)` until `menu_closed(id)`. Each block has its own reason, so no menu releases another's, the dialogue's, the inspect notice's or a transition's. Disabled Interactables are never targets |
| `InteractionTargeting` | `actors/player/interaction_targeting.gd` | Pure rule; see below |
| `SensesHighlight` | `world/components/senses_highlight.gd` | **M7** (M7 plan D6). A child of a visible clue. While Enhanced Senses is on, every `Prop` and `Sprite2D` in its parent (the parent included) gets the approved M3 crimson rim and, unless `particles` is off, a few 1×1 crimson particles (Art Bible §8.3). The parent itself is never changed. The visuals are read once, when the parent is ready. The rims are drawn by the `EnhancedSenses` node; without one, nothing is drawn and nothing breaks |
| `SensesReveal` | `world/components/senses_reveal.gd` | **M7** (M7 plan D6, D7). Extends `SensesHighlight`: a clue that **exists only while Senses is on**. Off, its parent is hidden and every `Interactable` in it disabled; on, they are shown, enabled and rimmed. It follows `EventBus.senses_changed`, so it needs no `EnhancedSenses` node to work. See below |
| Prompt and notice | `ui/prompt/`, `ui/notice/` | Listen to `EventBus`; see §9 "Player" |
| `Prop` | `world/props/prop.gd`, `prop.tscn` | One scene for every prop: picked by atlas index, origin at the feet, `footprint` becomes a `StaticBody2D` on `world`; lamps, lit windows and candle flames glow through an unshaded shader (`prop_glow.gdshader`) |

**Targeting rule:** reach is **24 px** (1.5 tiles), measured from the player's feet to the
Interactable's origin. Among candidates in reach:
1. those in front win (the facing half-plane, including exactly beside the player);
2. then the nearest;
3. then the smaller y, then the smaller x, then the earlier one.

**Authoring rule:** an Interactable's origin sits at its point of use (a door's threshold, the front of a
desk), and its shape covers that point.

**`PresenceCondition` as built (M5):**
- **Absent** means:
  - the parent is hidden (`visible = false`), not freed, so it can come back live;
  - every other `CollisionObject2D` in the parent's subtree, the parent included, gets collision layer
    and mask 0, so nothing bumps into it;
  - every `Interactable` in it is disabled (`enabled = false`), and **keeps its collision layer**.
- **Present again** restores the exact values each node had when it went absent.
- **The first check waits until the parent is ready**, because a parent's `_ready` runs after its
  children's and may still set collision up (a `Prop` adds its footprint body there).
- **Leaving the tree** disconnects from `GameState.changed` (and, from M7, `Quests.changed`); re-entering
  reconnects and re-checks.

**`SensesReveal` as built (M7):**
- Like `PresenceCondition`, it **leaves collision layers alone** and hides a clue's `Interactable`s through
  `enabled` only (the gotcha below). So a Senses-only clue has **no solid body of its own**: it would block
  the player unseen. The demo's torn page is a flat floor prop.
- **With a `PresenceCondition`** on the parent or an ancestor, the clue is shown only when both allow it:
  `SensesReveal` owns the final `visible` and `enabled` (shown = Senses on and every such
  `PresenceCondition` present), and re-applies its rule after every `GameState.changed` and
  `Quests.changed`, at once and again at the end of the frame, so a `PresenceCondition` restoring its saved
  values can never show a clue that Senses hasn't revealed. Collision of other bodies stays
  `PresenceCondition`'s alone.
- **Never the only way to required information** (Art Bible §4.3; quest template field 6; M7 plan D7): the
  demo's Senses-only page belongs to the Investigate approach, and the Talk approach reaches the same
  information through an NPC.

**Gotcha (found in M5, Godot 4.7.2):** an `Interactable` whose `collision_layer` is set to 0 and later
restored is **never reported again** to the Interactor's `Area2D` if the zeroing happened in the same
frame the player entered (a location swap). An NPC that appeared later could not be talked to. So
absence disables Interactables through `enabled` and leaves their layer alone; the Interactor skips
disabled targets. Don't hide an Interactable by zeroing its layer.

**Combat components as built (M8)** (`systems/combat/`; M8 plan D2, D7). No combat manager: every fight
runs on these, so §7's "CombatManager: not needed" still holds.

| Component | Node type | As built |
|---|---|---|
| `CombatLayers` | Not a node (`RefCounted`) | The layer bits (§4.4) and the two body masks, so code never writes bare numbers |
| `DamageInfo` | Not a node | One hit: `amount`, `direction` (unit), `knockback` (px/s), `heavy`, `kind`, `position`, `source`. `make(...)` builds one. **One kind of damage** (D1): `kind` (`melee`, `bolt`, `enemy_melee`) only says how it was delivered |
| `Health` | Node | `maximum`, `current`; `take_damage(info) -> int`, `heal(n) -> int`, `restore_full()`, `is_dead()`; signals `changed`, `damaged(info, taken)`, then `died(info)` once at 0. **Invulnerability is per reason**, like input blocks: `set_invulnerable(reason, on)`; damage is taken only when no reason is held. `debug_set_current(n)` (clamped to 1…maximum, never kills) is for the debug menu and tests only. **Not saved** (§6.2) |
| `Hitbox` | Area2D | On its team's hit layer, monitors nothing. `activate(direction)` starts a new **swing**; `deactivate()`. A `single_target` hitbox (the bolt) switches off after its first hit. `source` defaults to the scene's owner |
| `Hurtbox` | Area2D | On no layer, monitors the other team's hit layer (`hit_mask`). **Every physics frame** it checks the active hitboxes it overlaps and takes **one hit per swing** from each, so a hit lands whether the swing started before or after the overlap. Nothing is taken while its `Health` is dead or invulnerable (that swing can still land afterwards). Then `hit_received(info)` and `EventBus.hit_landed(info, hurtbox)`. `flash_visual` names the CanvasItem that flashes |
| `Feedable` | Node2D | A feeding target at the owner's feet; group `feedable`. The owner sets `available` (staggered or unaware). `begin(feeder)`, `cancel(noticed := true)`, `last_cancel_noticed()`, `finish()`, `retire()` (defeated some other way); signals `feeding_started`, `feeding_cancelled`, `fed`. Exports `consequence` (`csq_…`), `source_id`, `blood_gain` (40), `health_gain` (25) |

- **The moral side is content** (D7; GDD §12.7): `finish()` applies `consequence` through
  `GameState.apply_consequence`, so each target's content decides what feeding on it records. Empty records
  nothing.
- **"Noticed"** (M8 review W1): a feeding cut short by an input block (a menu, the pause or the journal, a
  conversation, a transition) is cancelled with `noticed` false, so an unaware target doesn't wake up. A
  release, a hit or the target moving off is noticed.
- **The player's and enemies' components** are in §9 ("Player", "Enemies and guards").

### 4.4 Collision layers `[DECIDED]`; named in M2, first used in M4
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

**As used in M4 and M5:**
- **1 `world`:** solid TileSet tiles, prop footprints and edge blockers. The canal edge tile collides
  only on its lower (water) half, so its stone coping is walkable.
- **2 `player`:** the player body. Mask 1 `world` in M4; **from M5, mask 1 and 3** (`world` and `npc`),
  so the player bumps into NPCs.
- **3 `npc`** (M5): NPC bodies (mask 1 `world`). An absent NPC's body has layer and mask 0 (§4.3).
- **7 `interact`:** Interactables, including each NPC's `NpcHook`.
- **8 `trigger`:** `Exit` areas (mask 2).

**As used in M8** (M8 plan D3; `CombatLayers`):
- **2 `player`:** the player body masks 1 `world`, 3 `npc` and **4 `enemy`**. While dashing it masks only
  `world` and `npc`, and keeps doing so after the dash until his feet no longer overlap an enemy.
- **4 `enemy`:** enemy bodies, masking `world` and `enemy` only. **One-way with the player (M8 QA fix):** an enemy that also masked `player` was shoved along by a dash meant to pass through it, so enemies no longer collide with Adrian's body; walking, he is still stopped by them, and they stop at attack range. A defeated enemy's body has layer and
  mask 0. **Enemies are not NPCs:** clue rims (§9 "Enhanced Senses") and the M5 NPC lint ignore them.
- **5 `player_hit`:** Adrian's melee hitbox and the Blood Bolt. Only enemy hurtboxes monitor it.
- **6 `enemy_hit`:** enemy strike hitboxes. Only the player's hurtbox monitors it. So there is **no
  friendly fire**.
- **Hurtboxes sit on no layer;** hitboxes monitor nothing.
- **9 `sight`:** a guard's `SightCone`, monitoring 2 `player`. Line of sight is a ray against 1 `world`
  only, feet to feet. Walls also stop the bolt (a ray along each frame's path) and Shadow Step (a cast of
  the feet).

**As used in M14:** the dash and Shadow Step are gone. **Blood Veil** casts the feet against walls only; while mist
the body masks only `world` (so it passes enemies **and NPCs**), and after the reform it keeps not masking `enemy` and
`npc` until the feet are clear of them. Predatory Grasp's pull casts the enemy's feet against `world`.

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

**As built (M5):** the types whose state `GameState` owns (M5 plan D2, D3). Enum values are stored as
numbers in `.tres` files, so **new types are appended at the end** of each enum.

| Class | File | As built |
|---|---|---|
| `ConditionData` | `core/state/condition_data.gd` | `type`: `FLAG_SET` (`subject` is a set flag), `ATTITUDE_IN` (`subject` is a character whose attitude is one of `values`), `CHOICE_RECORDED` (`subject` is a recorded choice tag); `subject`; `values` (`ATTITUDE_IN` only); `negate`. The political types in the table above and the §8.4.1 quest, recruit and intelligence types are not built yet (§8.4 "Built in M5"); **M7** appended the item and quest types (below) |
| `StoryEffectData` | `core/state/story_effect_data.gd` | `type`: `SET_FLAG`, `CLEAR_FLAG`, `SET_ATTITUDE` (`subject` a character, `value` an attitude), `RECORD_CHOICE` (`subject` a choice tag, recorded with the source and the night); `subject`; `value` |
| `ConsequenceData` | `core/state/consequence_data.gd` | `id` (`csq_…`) and `story_effects` only. `political_effects`, `reputation_tags` and `civilian_harm` come with `Factions` (M11) |
| `CharacterData` | `core/content/character_data.gd` | `id` (`char_…`), `display_name`, `portrait` (64×64 or null), `family`, `description`, as proposed above |
| `Attitude` | `core/state/attitude.gd` | Not a resource: the closed list of attitude ids (§8.4.1) as `StringName` constants, `ALL`, `DEFAULT` (`neutral`) and `is_valid()` |

- **An invalid condition** (no subject, an `ATTITUDE_IN` with no values or an unknown attitude, an
  unknown type) is reported with `push_error` and is **never met**, whatever its `negate` says, so a
  broken condition can't unlock anything.
- **An invalid effect** is reported and skipped; the effects around it still apply.

**As built (M7):** the item and quest types (M7 plan D3: exactly Q-53's quest types, plus the item types
Q-20 unlocked) and the quest and item data (plan D4). New enum values are appended after M5's.

| Class | File | As built |
|---|---|---|
| `ConditionData` | `core/state/condition_data.gd` | Adds `ITEM_HELD` (`subject` an item Adrian holds), `QUEST_STATUS_IN` (`subject` a quest whose status is one of `values`, from `QuestStatus.ALL`), `QUEST_APPROACH_IN` and `QUEST_OUTCOME_IN` (`subject` a quest whose recorded approach or outcome is one of `values`). **No objective-done condition:** Q-53 didn't approve one; content reads progress through flags, the approach or the outcome |
| `StoryEffectData` | `core/state/story_effect_data.gd` | Adds `GIVE_ITEM` and `TAKE_ITEM` (`subject` an item; holding it already, or not holding it, changes nothing), `START_QUEST` (`subject`), `COMPLETE_OBJECTIVE`, `RECORD_APPROACH`, `RECORD_OUTCOME` (`subject` the quest, `value` the objective, approach or outcome id) and `FAIL_QUEST` (`subject`). Money and informed-consent effects still don't exist (Q-53, Q-10) |
| `ItemData` | `core/content/item_data.gd` | `id` (`item_…`), `display_name`, `kind` (`EVIDENCE` or `KEY`), `description` (two or three lines, for the journal). **Not built:** `icon` (no item art; the journal shows words) and `leverage_against` (waits for the families, M11). Held or not: no quantities (Q-20) |
| `QuestData` | `systems/quests/quest_data.gd` | `id` (`quest_…`), `title`, `summary` (the journal's), `main_story` (default true; the lint holds such quests to the main-story rules), `start_conditions: Array[ConditionData]`, `objectives: Array[ObjectiveData]`, `approaches: Array[ApproachData]`, `convergence_objective` (an objective id), `outcomes: Array[StringName]` (the ids `RECORD_OUTCOME` may record), `on_complete` and `on_fail` (**`csq_…` ids**, not `ConsequenceData`), `fail_conditions: Array[ConditionData]`; `find_objective(id)`, `find_approach(id)`. `QuestData.VERBS`: `talk`, `sneak`, `investigate`, `fight`. The proposed `rewards` field is not built |
| `ObjectiveData` | `systems/quests/objective_data.gd` | `id` (`obj_…`, unique within its quest), `description` (the journal's), `optional` (never blocks completion) |
| `ApproachData` | `systems/quests/approach_data.gd` | `id` (for example `talk`; unique within its quest), `verb` (one of `QuestData.VERBS`; metadata for writers, tests and the lint), `available_if: Array[ConditionData]` (empty: always available), `objectives: Array[StringName]` (ids from the quest's objectives, required only when this approach is recorded), `consequence` (a `csq_…` id, applied once when the quest completes with this approach recorded) |
| `QuestStatus` | `systems/quests/quest_status.gd` | Not a resource: `INACTIVE`, `ACTIVE`, `COMPLETED`, `FAILED` as `StringName` constants (saved as strings), `ALL`, `is_valid()` |

- **References by id** (M7 plan D4): `on_complete`, `on_fail` and `ApproachData.consequence` are `csq_…` ids
  resolved through the consequence registry when they are applied, as dialogue's are; the §8.4.1 table
  first said `ConsequenceData`. The quest lint checks that they resolve.
- **An invalid new condition** (a `QUEST_STATUS_IN` with no values or a value outside `QuestStatus.ALL`; a
  `QUEST_APPROACH_IN` or `QUEST_OUTCOME_IN` with no values or an empty one) is reported and never met, like
  M5's. Whether an approach or outcome id is declared by its quest is the lint's check, not the
  evaluator's.
- **An invalid new effect** (a quest effect missing its objective, approach or outcome id, or applied with
  no quest book) is reported and skipped. Unknown item ids aren't checked at run time (the lint does);
  unknown quest, objective, approach and outcome ids are reported by the `QuestBook` and change nothing.

**Not built in M8:** `AbilityData`. There are three fixed abilities (GDD §9: at most four), so each one's
Blood cost, cooldown and numbers are exports on its node on the player (§9 "Player"). A resource waits for
a second use, such as story unlocks (M15). **Still not built in M14:** six abilities now (the owner's addendum), each
still with its numbers as exports; the UI reads them only through the `AbilityStatus` contract (§9 "The UX redesign
(M14)").

**As built (M14):** content types, read-only at run time (§5.4). No new save section.

| Class | File | As built |
|---|---|---|
| `ItemData` | `core/content/item_data.gd` | Adds `purpose` (one line: why it matters; the toast and the Pocket), `body` (a document's full text; the Notes), `found_at` (a few words; empty leaves the line out) and a third kind, **`DOCUMENT`** (appended: `EVIDENCE` 0, `KEY` 1, `DOCUMENT` 2). The journal lists `DOCUMENT` items in **Notes** and `EVIDENCE`/`KEY` items in **Pocket**. Still binary possession (Q-20) |
| `HintData` | `systems/guidance/hint_data.gd` | `id` (`hint_…`; its seen flag is `flag_` + id, registered in the flag registry), `text` (one to three short lines; keys only as `{action}` tokens), `trigger` (`ZONE`: a `HintZone` with this id; `EVENT`: one of `GuidanceDirector.EVENTS`), `event`, `conditions: Array[ConditionData]` |
| `HintRegistry` | `systems/guidance/hint_registry.gd` | `hints`, at `PATH` `content/hints/hint_registry.tres`; the first match wins and the hint lint (`tests/m14/guide_hint_lint_test.gd`) rejects duplicates |
| `MapData` | `ui/map/map_data.gd` | `PATH` `content/world/gravenholm_map.tres`: `size` (400×224), `illustration`, `mask` (one flat colour per district), `icons`, `overlays`, greybox `water`, `districts`, `places`, `objective_places` (`"quest_id:objective_id"` → place id). A null texture draws its greybox stand-in |
| `MapDistrictData` | `ui/map/map_district_data.gd` | `id` (`dist_…`), `display_name`, `description`, `polygon`, `mask_colour`, `anchor`, `family` (authored, never shown as such), `contested`, `rumoured`, `rumour_flag`, `confirm_flag` |
| `MapPlaceData` | `ui/map/map_place_data.gd` | `id` (`place_…`), `display_name`, `description`, `district`, `position`, `location_id` (its visit flag), `known_flag`, `drawn` (the illustration draws it), `home` |

**As built (M9):** the operation and facility types (M9 plan D6, D10). **`ConditionData` and
`StoryEffectData` gained nothing:** operations read the existing closed list through
`GameState.world_view()`, and **resource changes are outcome fields, not story effects**, so Q-53's
exclusion of money effects from dialogue and consequences still holds.

| Class | File | As built |
|---|---|---|
| `OperationData` | `systems/operations/operation_data.gd` | `id` (`op_…`), `title`, `briefing` (the board's lines), `template` (enum `Template`: `INVESTIGATION`, `INFILTRATION`, `MEETING`, `ASSAULT`, `ASSIGNMENT`, T1–T5, append only), `objective` (metadata: steal, eliminate…), `location_id` (playable only), `requirements: Array[ConditionData]` (all must hold to be on the board), `repeatable`, `start_consequence` (a `csq_…` applied when the night begins with it planned); playable: `success_conditions` (all met), `failure_conditions` (any met), `progress_conditions` (any met: partial); assignment: `difficulty`; `outcomes: Array[OutcomeData]`. `is_playable()`, `find_outcome(result)`. The proposed `target` waits for the families (M11) |
| `OutcomeData` | `systems/operations/outcome_data.gd` | `result` (`OperationResult`: `success`, `partial`, `failure`), `report_text` (the dawn report's line; an assignment names whoever went only as `{who}`, `DawnReport.WHO`, which the screen fills with the recruit's name or "Your contacts"; the operation lint enforces it), `money`, `blood_reserve`, `notoriety` (signed changes, clamped by `Headquarters`), `consequence` (a `csq_…` id for story effects, applied at dawn). The proposed `exposure`, `attribution`, `effects`, `reputation_tags` and `civilian_harm` come with `Factions` (M11) |
| `FacilityData` | `systems/headquarters/facility_data.gd` | `id` (`facility_…`), `display_name`, `description` (the build prompt's), `cost` (money, above 0), `intel_bonus` (added to every assignment's score while built). The proposed `effects` list is this one field until a second facility needs more |

`OperationResult` and `NightPhase` (`dusk`, `night`, `dawn`; a save holds only the first two) are
`StringName` constant classes like `QuestStatus`. `DawnReport` is plain data, never saved.

**As built (M10):** the recruit and loyalty types (M10 plan E1–E7, E11). New enum values are appended after
M7's.

| Class | File | As built |
|---|---|---|
| `RecruitData` | `systems/roster/recruit_data.gd` | `id` (`recruit_…`), `character` (a `char_…`), `kind` (enum `Kind`: `HUMAN`, `DEFECTOR`, append only), `role` (metadata), `rating` (the assignment score), `values: Array[StringName]` (read by the loyalty rules), `start_loyalty` (0–100); `recruit_conditions` (all must hold to recruit a candidate); `can_be_turned` (HUMAN only), `consent_conditions` (all must hold for them to agree when asked), `turning_fails_if` (any met: the turning fails), `turning_risk_text` (shown before they are asked); `betrayal_conditions` and `betrayal_consequence` (a `csq_…`), DEFECTOR only. The proposed `personal_quest` waits for personal storylines. Runtime state is the Roster's, keyed by `id` (§5.4) |
| `LoyaltyRuleData` | `systems/roster/loyalty_rule_data.gd` | One row: `value`, `tag`, `change` (signed). A recruit holding `value` changes loyalty by `change` when choice tag `tag` is recorded |
| `LoyaltyRuleTable` | `systems/roster/loyalty_rule_table.gd` | `rules: Array[LoyaltyRuleData]`, at `PATH` (`content/roster/loyalty_rules.tres`) |
| `ConditionData` | `core/state/condition_data.gd` | Adds `RECRUIT_STATE_IN` (`subject` a recruit whose state is one of `values`, from `RecruitState.ALL`) and `LOYALTY_BAND_IN` (`subject` a recruit whose band is one of `values`, from `RecruitState.BANDS`). A recruit never met (unknown) has no band, so a `LOYALTY_BAND_IN` on them is never met (negated, always met) |
| `StoryEffectData` | `core/state/story_effect_data.gd` | Adds `SET_RECRUIT_STATE` (`subject` a recruit, `value` met, candidate or refused only, `RecruitState.DIALOGUE_SETTABLE`). **No effect recruits, records consent or turns** (Q-10, Q-53) |

`RecruitState` (`systems/roster/recruit_state.gd`) is not a resource: the states (`unknown`, `met`,
`candidate`, `refused`, `recruited`, `transitioning`, `active`, `lost`) as `StringName` constants saved as
strings, the lost reasons (`left`, `betrayed`; no `dead`, Q-16), and the bands (`wavering` below 34 ≤
`steady` below 67 ≤ `devoted`; proposed numbers) with `band_of(loyalty)`. An invalid new condition (no
values, or a value outside its list) is reported and never met, like M7's; whether a recruit id is
registered is the recruit lint's check.

**As built (M11):** the family simulation's types (M11 plan F1–F3), in `systems/factions/` unless noted.
New enum values are appended after M10's. Politics has **its own two closed lists**,
`PoliticalEffectData` and `PoliticalConditionData`, read only by consequences, family events and rumours;
`ConditionData` gains one type. **Approved by the owner on 2026-11-03:** `INTEL_TIER_IN`, all 14 political
effect types and 11 political condition types (`ATTRIBUTE_AT_MOST` and `NIGHT_AT_LEAST` were removed: a negated
`ATTRIBUTE_AT_LEAST` and authored story flags do the same). Adding a type is a code change the owner approves.

| Class | File | As built |
|---|---|---|
| `ConsequenceData` | `core/state/consequence_data.gd` | Adds `political_effects: Array[PoliticalEffectData]` and `harm: Array[HarmEventData]`, **applied only at dawn** (§8.4.3). No `reputation_tags`: reputation is an effect (`ADD_REPUTATION`) |
| `ConditionData` | `core/state/condition_data.gd` | Adds `INTEL_TIER_IN` (`subject` a family on which Adrian's intelligence is one of `values`, `Politics.TIERS`). The only political state dialogue and quests can read (Q-53) |
| `PoliticalEffectData` | `political_effect_data.gd` | `type`, 14: `CHANGE_ATTRIBUTE`, `DISRUPT_ATTRIBUTE` (back after `nights`), `SHIFT_RELATION`, `SET_STANDING`, `ADD_REPUTATION`, `REMOVE_FIGURE`, `COMPROMISE_FIGURE`, `REMOVE_HEAD`, `SET_CRISIS`, `CLEAR_CRISIS`, `RECORD_INTEL`, `SET_INFORMANT`, `SET_DOUBLE_AGENT`, `RECORD_ATTACK` (`value` adrian, framed or unknown; `other` the framed family; `amount` the exposure); fields `family`, `other`, `subject`, `value`, `amount`, `nights`. A bad effect is reported and skipped |
| `PoliticalConditionData` | `political_condition_data.gd` | `type`, 11: `ATTRIBUTE_AT_LEAST`, `RELATION_IN`, `STANDING_IN`, `REPUTATION_LEVEL_IN`, `HARM_BAND_IN`, `CRISIS_ACTIVE`, `FIGURE_STATE_IN`, `FIGURE_REPLACEMENT_IN`, `HEAD_STATE_IN`, `NOTORIETY_AT_LEAST`, `UNSOLVED_ATTACK_ON` ("at most" is a negated `ATTRIBUTE_AT_LEAST` one higher; `HEAD_STATE_IN` stays separate from `CRISIS_ACTIVE`: leadership and crisis are distinct, owner 2026-11-03); fields `family`, `other`, `subject`, `values`, `amount`, `negate`. An invalid one is reported and never met |
| `HarmEventData` | `harm_event_data.gd` | `severity` (minor 1, serious 2, grave 3), `intent` (accidental 1, reckless 2, deliberate 3), `circumstance` (−2 … +2), `leverage` (deliberate only), `note` (the debug log only) |
| `FamilyData` | `family_data.gd` | `id`, `display_name`, `start_attributes` (all five). The proposed `accent_color` and `seat_location` are not built |
| `KeyFigureData` | `key_figure_data.gd` | `id` (`kf_…`), `family`, `title` (no name: Q-50), `supports` (attribute → 1 or 2), `replacement_delay_nights`, `vulnerability_text` (excellent intelligence only), `approaches` (`op_…` ids, at least 3). The proposed `character` and `archetype` are not built |
| `FamilyEventData` | `family_event_data.gd` | `id` (`fe_…`), `family` ("" for a shared event), `category`, `priority`, `conditions` (`ConditionData`), `political_conditions`, `effects` (applied at once in the family turn), `consequence` (a `csq_…` with story effects only; it replaces the proposed `spawns_operation`, since a flag can open an operation), `cooldown_nights` (0: once), `during_succession`, `report_text` |
| `RumourData`, `AssessmentPhraseData` | `rumour_data.gd`, `assessment_phrase_data.gd` | A rumour: `id` (`rm_…`), conditions of both kinds, `priority`, `cooldown_nights`, `text`. A phrase: `kind` (attribute, relation, crisis, standing, reaction, head), `key`, `value` (attributes only), `specific` and `vague` texts with `{family}` and `{other}` |
| `PoliticsContent` | `politics_content.gd` | Everything the simulation reads, one resource at `PATH` (`content/factions/politics_content.tres`): `families`, `start_relations` (all six pairs), `figures`, `events`, `rumours`, `phrases` |

`Politics` (`politics.gd`) is not a resource: the closed vocabulary (families, attributes, relations,
standings, reputations and levels, harm bands, tiers, figure and head states, replacements, crises, event
categories, attributions, the two choice tags) as `StringName` constants saved as strings, and every number
the rules use, the lead's tuning ones marked proposed (§13). **`OutcomeData` is unchanged:** attribution
rides on `RECORD_ATTACK` in the outcome's consequence, so operations and dialogue share one path. The
proposed `OperationData.target` and `ItemData.leverage_against` are still not built (leverage on a key
figure is `COMPROMISE_FIGURE`). The content lint is `tests/m11/content_factions_lint_test.gd` (§10.1).

**As built (M12):** the audio types (M12 plan G2), in `systems/audio/`. Audio is never saved, so none of this
reaches a save.

| Class | File | As built |
|---|---|---|
| `SoundData` | `sound_data.gd` | One effect: `id` (from `AudioIds.SFX_IDS`), `streams` (played in turn: round robin), `bus` (SFX for every effect, UI included), `volume_db`, `pitch_steps` (cycled with the streams; empty = 1.0), `positional` (an `AudioStreamPlayer2D` when the caller gives a position; UI sounds never), `max_voices` (a new one past it is skipped), `min_interval_ms` (the same id again sooner is skipped) |
| `MusicTrackData` | `music_track_data.gd` | `id` (`AudioIds.MUSIC_IDS`), `stream`, `volume_db`, `loop` (false only for `mus_dawn`) |
| `AmbienceData` | `ambience_data.gd` | `id` (`AudioIds.AMBIENCE_IDS`), `stream`, `volume_db`. Always loops |
| `LocationAudioData` | `location_audio_data.gd` | `location_id` (a registered location), `mood` (`AudioIds.MOODS`: `home`, `town`, `interior`, `uncanny`), `music` (a place's music, never combat or dawn), `ambience` (layers played together), `surface` (`stone` or `wood`, for footsteps) |
| `AudioContent` | `audio_content.gd` | Everything the audio layer plays, one resource at `PATH` (`content/audio/audio_content.tres`): `sounds`, `music`, `ambience`, `locations`, with `find_sound`, `find_music`, `find_ambience`, `find_location`. Read-only at run time (§5.4) |

`AudioIds` (`audio_ids.gd`) is not a resource: the closed vocabulary as `StringName` constants: the four buses,
the four moods, the two surfaces, 6 music ids, 6 ambience ids and 34 effect ids (M14: 41; `sfx_dash` and
`sfx_shadow_step` removed, nine added, §9 "The UX redesign (M14)"). A new id is added there, then
given content; the audio lint fails until every id resolves. No randomness: variation comes from the round
robin over streams and pitch steps.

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

**As built (M4, M5):** each registry is a `Resource` at a fixed path. The M5 registries have a `PATH`
constant and a linear `find(id)` (lookups happen when a conversation or choice starts, not per frame); a
duplicate id is reported with `push_error` and the first entry wins. `LocationRegistry` is an id → path
dictionary, and its path is `SceneRouter.REGISTRY_PATH`.

| Registry | Class | Data | Holds |
|---|---|---|---|
| Locations (M4) | `LocationRegistry` | `content/locations/location_registry.tres` | Location id → scene path (§4.2) |
| Characters (M5) | `CharacterRegistry` (`core/content/character_registry.gd`) | `content/characters/character_registry.tres` | `CharacterData` resources, one `.tres` each in `content/characters/` |
| Consequences (M5) | `ConsequenceRegistry` (`core/content/consequence_registry.gd`) | `content/consequences/consequence_registry.tres` | The `ConsequenceData` bundles, as sub-resources of the registry file |
| Story flags (M5) | `IdRegistry` (`core/content/id_registry.gd`), `FLAGS_PATH` | `content/story/flag_registry.tres` | Allowed flag ids only |
| Choice tags (M5) | `IdRegistry`, `CHOICE_TAGS_PATH` | `content/story/choice_tag_registry.tres` | Allowed choice tags only |
| Items (M7) | `ItemRegistry` (`core/content/item_registry.gd`), `PATH` | `content/items/item_registry.tres` | `ItemData` resources, one `.tres` each in `content/items/`. The debug menu's item list and the journal read it |
| Quests (M7) | `QuestRegistry` (`systems/quests/quest_registry.gd`), `PATH` | `content/quests/quest_registry.tres` | `QuestData` resources, one `.tres` each in `content/quests/`, with their objectives and approaches as sub-resources. **The order is the journal's order** |
| Operations (M9) | `OperationRegistry` (`systems/operations/operation_registry.gd`), `PATH` | `content/operations/operation_registry.tres` | `OperationData` resources, one `.tres` each in `content/operations/`, conditions and outcomes as sub-resources. **The order is the board's order** |
| Facilities (M9) | `FacilityRegistry` (`systems/headquarters/facility_registry.gd`), `PATH` | `content/facilities/facility_registry.tres` | `FacilityData` resources, one `.tres` each in `content/facilities/` |
| Recruits (M10) | `RecruitRegistry` (`systems/roster/recruit_registry.gd`), `PATH` | `content/roster/recruit_registry.tres` | `RecruitData` resources, one `.tres` each in `content/roster/`, conditions as sub-resources. **The order is the roster panel's order** |
| Loyalty rules (M10) | `LoyaltyRuleTable` (`systems/roster/loyalty_rule_table.gd`), `PATH` | `content/roster/loyalty_rules.tres` | `LoyaltyRuleData` rows (value, tag, change) as sub-resources. Not looked up by id: every matching row applies |
| Politics (M11) | `PoliticsContent` (`systems/factions/politics_content.gd`), `PATH` | `content/factions/politics_content.tres` | The families, starting relations, key figures, family events, rumours and phrases as sub-resources. The order matters only for phrases (the first match wins) and figures' vulnerabilities; events are ordered by the tie-break (§10.1). `Factions` loads it in `_ready()`; tests inject their own |
| Audio (M12) | `AudioContent` (`systems/audio/audio_content.gd`), `PATH` | `content/audio/audio_content.tres` | Every sound, music track, ambience loop and location profile, as sub-resources, looked up by id (`find_*`, the first match wins). The `Audio` autoload loads it in `_ready()` unless one is injected; it is written by `tools/content/build_m12_audio.gd` |

Flags and choice tags have id-only registries so the dialogue lint (§8.4.5) can catch a misspelt id in a
dialogue file or a consequence (M5 plan D7).

**M7:** `ItemRegistry` and `QuestRegistry` work like the M5 registries (`has(id)`, `find(id)`, the first
match wins). Duplicate ids are rejected by the quest content lint (§8.4.5), not reported at run time. The
`Quests` autoload loads its registry on first use; with none (or a file that isn't a `QuestRegistry`) it
reports it once and treats every quest as unknown, without crashing.

**M9:** `OperationRegistry` and `FacilityRegistry` work the same way (`has(id)`, `find(id)`, the first match
wins; duplicates are rejected by `tests/m9/content_operation_lint_test.gd`). `NightCycle` and `Headquarters`
load theirs on first use, keep them across `reset()`, and accept an injected one in tests.

**M10:** `RecruitRegistry` works the same way; duplicates and the rest are rejected by the recruit lint,
`tests/m10/content_recruit_lint_test.gd` (§10 "As built (M10)"). `Roster` loads its registry in `_ready()`
(`WorldView` reads it) and the rule table on first use; both are injectable in tests.

### 5.4 Never mutate authored resources at runtime
Godot caches loaded resources and **shares one instance** between every user. Changing
`recruit_data.loyalty` at runtime would change it everywhere and could even be saved back into the
`.tres` from the editor. Rule: **authored resources are read-only at runtime.** Runtime values (loyalty,
quest progress, standing) live in the managers' state (§7), keyed by id.

---

## 6. Save and load

### 6.1 Format `[DECIDED]`, built in M6
- **JSON**, written with `FileAccess` to `user://saves/slot_<n>.json`, with `user://saves/autosave.json`
  as the autosave.
- **Not** Godot Resources (`.tres`/`.res`) for saves. A loaded resource file can carry embedded scripts,
  so a save file downloaded from someone else could run code. JSON is inert, readable for debugging, and
  easy to migrate.
- Writes are **atomic**: a crash mid-write never costs the last good save. (The plan before M6 was "write
  `slot_<n>.json.tmp`, then rename over the real file"; M6 found that unsafe on Windows, see below.)
- Note: Godot's JSON parser returns every number as a float. Loaders convert ints explicitly.

**As built (M6)** (`core/autoload/save_manager.gd`, `core/save/`; M6 plan D1–D3):
- **Files** in `SaveManager.save_dir` (`user://saves`):
  - `autosave.json` (slot 0, `AUTOSAVE_SLOT`) and `slot_1.json` … `slot_3.json` (`MANUAL_SLOTS`);
  - each may have a `.bak`, the previous save;
  - an interrupted save may leave a `.tmp`. Reading ignores it; the next save replaces it.
- **Writing never renames onto an existing file** (`SaveFile.write_atomic`):
  1. write `<file>.tmp`, flush and close it, then read it back: it must parse as a JSON object and match
     the bytes written;
  2. if the current file is a good save (or one made by a newer version), delete the old `.bak` and move
     the current file to `.bak`; if the current file is damaged, delete it instead, so it never pushes
     out a good backup;
  3. move the `.tmp` into place.

  A crash or error at any step leaves either the previous save or its `.bak` loadable
  (`tests/m6/save_atomic_test.gd` stops a save before each step).
- **Why (Godot 4.7.2 on Windows):** `DirAccess.rename` onto an existing file deletes the target first, then
  moves. If the move then fails (a missing or locked source), the target is gone. Found in a scratch
  project and pinned by `test_engine_a_failed_rename_onto_an_existing_file_deletes_it_on_windows`.
- **Reading never trusts the file.** Everything below is checked before anything is touched:
  1. **the bytes** (`SaveFile.read_dictionary`): over 1 MiB (`MAX_FILE_BYTES`) is refused unread; empty,
     not valid UTF-8, not JSON, or JSON that isn't an object is damage. A leading UTF-8 byte-order mark is
     accepted;
  2. **the version**, then the **migration** (§6.4);
  3. **the envelope** (`SaveEnvelope.check`): every field has its type, `saved_at` is UTC ISO 8601, whole
     numbers are whole and in range, every section in `MANAGERS` is an object;
  4. **(M7) each manager's own check of its section** (`SaveSections.problem`): every manager that has
     `validate_save_data(data) -> String` is asked, in `MANAGERS` order, **before any section is applied**.
     A refusal (or anything but a `String` back) is `ERR_INVALID_DATA`. `Quests` and (M8) `Vitals` have
     one (§6.3);
  5. **the checkpoint** (`SaveCheckpoint`): the location is registered, its scene is a `Location` with
     `Sorted`, and it has the spawn point. These are the checks `SceneRouter.go_to` makes before its fade.
- **The menu's summary and the load use the same reading,** so a menu never offers a slot the load would
  refuse.
- **Unknown extra keys are ignored.** A bad entry inside `game_state` is skipped with an error by
  `GameState.load_save_data` (M5); the rest of the save loads. **The `quests` section is strict** (M7): one
  bad entry refuses the whole load (§6.3).
- **A failed load changes nothing.** There is no partial load.
- **Error codes** (the table at the top of `save_manager.gd`), returned and sent with `save_finished` /
  `load_finished`:

| Code | Meaning |
|---|---|
| `OK` | Done. For `load_slot`: the load has started; `load_finished` follows |
| `ERR_INVALID_PARAMETER` | Not a slot; or `save_checkpoint()` got an unknown location or spawn |
| `ERR_BUSY` | A save, a load or a scene transition is running. **No signal is sent:** the call never started |
| `ERR_FILE_NOT_FOUND` | The slot is empty (no file and no backup) |
| `ERR_FILE_CORRUPT` | Damaged: too big, empty, not UTF-8, not a JSON object, a bad `save_version`, or an envelope field or section of the wrong type or missing |
| `ERR_INVALID_DATA` | A well-formed save that can't be used here: a migration is missing or failed, a manager's `validate_save_data()` refused its section (M7: an unknown quest, objective, approach or outcome, a bad status, or an entry of the wrong type), or its checkpoint's location or spawn doesn't exist |
| `ERR_UNAVAILABLE` | Made by a newer version of the game (`save_version` above `SAVE_VERSION`) |
| `ERR_FILE_CANT_WRITE` | The save couldn't be written; the previous save in the slot is still there |
| `ERR_CANT_RESOLVE` | The load was valid, but `SceneRouter` refused or abandoned the trip to the checkpoint |
| `ERR_UNCONFIGURED` | A manager in `MANAGERS` is not in the tree (`load_slot`; nothing changed) |

A `DAMAGED` slot loads with the main file's error, or the backup's when only a backup exists.

### 6.2 What is saved: the checkpoint rule `[DECIDED]`, built in M6; the full format `[PROPOSED]`
**Saving is allowed only at checkpoints**: at the HQ during dusk and dawn, and at chapter starts. This is
the most important simplification in the save design. Saves never have to capture enemies mid-fight,
projectiles, or NPC positions in the street; they only hold the managers' state.

**As built (M6)** (M6 plan D1, D6, D11):
- **A checkpoint is a location id and a spawn id.** A load puts the player at that spawn point.
- **The M6 save point is a stand-in** until the HQ (M9) and chapter starts (M15) exist: a `SavePoint`
  (§4.3) at the study's reading chair, verb "Rest", with its own spawn `rest`. Using it autosaves at that
  checkpoint, then opens the save menu (slots 1–3). The HQ and chapter starts will call
  `SaveManager.autosave` / `save_checkpoint` the same way. **Since M9** the HQ has its own save point
  (`loc_demo_hq`, spawn `rest`), also the dawn autosave's checkpoint. The study's stays as a demo
  checkpoint; saving there at night stores the night and its clock (M9 plan D17).
- **No save-anywhere,** not even in the debug menu.
- **The envelope** (`SaveEnvelope.build`): `save_version`, `game_version` (`application/config/version`),
  `saved_at` (UTC, ISO 8601, to the second), `playtime_seconds` (whole seconds), `checkpoint`
  (`location_id`, `spawn_id`), then one section per manager in `MANAGERS` (§6.3). Version 1 (M6) had
  only `game_state`; **version 2 (M7) adds `quests`**; **version 3 (M8) adds `vitals`** (Adrian's Blood);
  **version 4 (M9) adds `headquarters` and `night_cycle`**; **version 5 (M10) adds `roster` and
  `night_cycle.plan.assignee`**; **version 6 (M11) adds `factions`**; **version 7 (M14) removes `vitals`** (Adrian's Blood meter, removed by
  the owner) and marks the slice quest's new first step done in a save that has the quest going.
  **No sections for systems that don't exist yet** (the chapter).
- **Example of a version-1 (M6) file**: a demo save after threatening the Lamplighter, reading the study
  letter and resting at the chair (the time and play time are illustrative). This is the shape of the
  genuine M6 fixtures that M7's migration is tested against (§6.4). `JSON.stringify` sorts the keys and
  indents with tabs:

```json
{
	"checkpoint": {
		"location_id": "loc_demo_study",
		"spawn_id": "rest"
	},
	"game_state": {
		"attitudes": {
			"char_demo_lamplighter": "fearful"
		},
		"choices": [
			{
				"night": 0,
				"source": "char_demo_lamplighter",
				"tag": "threatened_innocent"
			}
		],
		"counters": {},
		"flags": [
			"flag_demo_ferryman_called",
			"flag_demo_read_letter"
		],
		"items": [],
		"night": 0
	},
	"game_version": "0.1.0",
	"playtime_seconds": 412,
	"save_version": 1,
	"saved_at": "2026-11-02T21:14:00Z"
}
```

- **Version 2 (M7)** writes the same envelope with `"save_version": 2` and a `quests` section after
  `playtime_seconds` (keys sorted). For example, after the demo quest is completed by the Talk approach
  with the outcome `word_given` (illustrative):

```json
	"quests": {
		"quest_demo_broken_seal": {
			"approach": "talk",
			"objectives": [
				"obj_demo_settle",
				"obj_demo_witness"
			],
			"outcome": "word_given",
			"status": "completed"
		}
	},
	"save_version": 2,
```

- **Version 3 (M8)** adds `vitals` after `quests` (keys sorted), holding Adrian's Blood, 0–100:
  `"vitals": { "blood": 60 }`, with `"save_version": 3`.
- **Version 4 (M9)** adds `headquarters` and `night_cycle` (keys sorted, so they sit between `game_version`
  and `playtime_seconds`). For example, during night 2, saved at the HQ's save point after the Map room was
  built at dusk (night 1's watch on the quay succeeded); the numbers are illustrative:

```json
	"headquarters": {
		"blood_reserve": 20,
		"facilities": [
			"facility_map_room"
		],
		"money": 5,
		"notoriety": 0
	},
	"night_cycle": {
		"clock": {
			"running": true,
			"seconds_left": 312
		},
		"phase": "night",
		"plan": {
			"assignment": "op_demo_restock_reserve",
			"operation": "op_demo_quiet_guard"
		},
		"records": {
			"op_demo_watch_quay": {
				"night": 1,
				"result": "success"
			}
		}
	},
```

  `night_cycle.phase` is `dusk` or `night`, never `dawn` (the dawn autosave is written once the next dusk
  has begun); the clock never runs at dusk; `seconds_left` is whole seconds (0–480); `records` holds each
  operation's last result and the night it resolved. An operation id in `plan` or `records` must be in the
  operation registry (renaming one needs a migration).
- **Version 5 (M10)** adds `roster` (keys sorted, after `quests`) and `night_cycle.plan.assignee`: "" for
  "your contacts", or a recruit id, which must be in the recruit registry. For example, at dusk after the
  demo recruit was turned (the numbers are illustrative):

```json
	"night_cycle": {
		...
		"plan": {
			"assignee": "",
			"assignment": "op_demo_restock_reserve",
			"operation": ""
		},
		...
	},
	...
	"roster": {
		"recruit_demo_recruit": {
			"consent": true,
			"lost_reason": "",
			"loyalty": 60,
			"nights_left": 3,
			"state": "transitioning",
			"turning_failed": false,
			"warned": false
		}
	},
```

  Only known recruits are written (unknown ones are left out), sorted by id. `nights_left` is above 0
  exactly while transitioning; `lost_reason` is `left` or `betrayed` exactly while lost; `warned` is true
  only for a recruited or active defector who was wavering at the last dawn (§10 "As built (M10)").
  Loyalty is saved as a number; it is never shown as one (Q-17).
- **Version 6 (M11)** adds `factions` (keys sorted, right after `checkpoint`). The `5 → 6` migration writes
  `{}`, which loads as a new game's political world; the game itself always writes every key. For example
  (one family shown; the numbers are illustrative):

```json
	"factions": {
		"attacks": [
			{ "attribution": "framed", "exposure": 3, "framed": "family_morvane", "night": 4, "victim": "family_draven" }
		],
		"civilian_harm": 0,
		"event_nights": {},
		"families": {
			"family_draven": {
				"attributes": { "influence": 2, "intelligence": 2, "military": 5, "resources": 2, "stability": 3 },
				"blows": [ { "amount": 1, "night": 4 } ],
				"crises": { "isolated": 0 },
				"disruptions": [ { "amount": 1, "attribute": "resources", "nights_left": 2 } ],
				"double_agent": false,
				"head": { "generation": 1, "nights_left": 0, "state": "present" },
				"informant": false,
				"last_intel_night": 3,
				"last_recovery_night": 3,
				"standing": "unaware"
			},
			...
		},
		"figures": {
			"kf_demo_lieutenant": { "nights_left": 0, "replacement": "", "state": "compromised", "taken": {} }
		},
		"harm_band": "none",
		"queue": [],
		"relations": { "family_draven|family_morvane": "hostile", ... },
		"reputation": { "architect": 4, "butcher": 0, "diplomat": 0, "ghost": 1 },
		"rumour_nights": { "rm_demo_architect_whispered": 4 }
	},
```

  All four families with every attribute 0–5 (none is ever removed, Q-46) and all six relations are
  required; values come from `Politics`' closed lists; figures, events and rumours must be in the content
  (one the save leaves out reads as a new game's); a crisis's number is the dawns left (0: until lifted);
  `was_compromised` is written only while the state holds it. **The queue is saved** (`{"consequence",
  "source", "night"}`, oldest first): ids only, resolved again from the consequence registry at dawn. A
  consequence applied at dusk or during the night waits for the next dawn, and a save can come between
  (§8.4.2). Attributes, reputation and harm are saved as numbers and never shown as numbers (Q-51).

**What M8 saves and doesn't** (M8 plan D9):
- **Blood is saved.** Only feeding refills it, so it is real progress.
- **Health is not saved.** Saves happen only at checkpoints, and Adrian is at full Health at every one:
  resting at a save point restores it, a finished load restores it, and so does a respawn. Resting stands
  in for the HQ, the one place Health regenerates (GDD §9).
- **Nothing about a fight is saved:** enemies, defeated enemies, alert states, cooldowns, projectiles,
  hit-stop, the combat clock. An encounter resets when its location reloads; a defeated enemy stays down
  only until then.
- **The last checkpoint** (`SaveManager.get_last_checkpoint() -> {location_id, spawn_id}`, or `{}`) is set
  by every successful save (any slot) and every successful load, never by a refused or abandoned one. It is
  where Adrian respawns (§9 "Player"). It lives in memory only; `clear_last_checkpoint()` is for tests and a
  future New Game.

**The planned format once every system exists** `[PROPOSED]` (the sections arrive with their milestones,
each with a version bump and a migration, §6.4):

```json
{
  "save_version": 1,
  "game_version": "0.1.0",
  "saved_at": "2026-11-01T21:14:00Z",
  "playtime_seconds": 5321,
  "checkpoint": { "location_id": "hq_main", "spawn_id": "default", "chapter": "act_2" },
  "game_state": { "flags": ["flag_clara_dead"], "counters": {}, "items": ["item_sable_ledger"], "night": 14 },
  "headquarters": { "money": 120, "blood_reserve": 40, "notoriety": 35, "facilities": ["facility_map_room"] },
  "night_cycle": { "phase": "dusk", "clock": { "running": false, "seconds_left": 480 }, "plan": { "operation": "", "assignment": "" }, "records": {} },
  "quests":   { "quest_claras_casebook": { "status": "active", "objectives": ["obj_find_page_2"], "approach": "", "outcome": "" } },
  "vitals":   { "blood": 60 },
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

The `roster` line above is the plan; **M10 built** the shape in the "Version 5" example above (no `flags`).
The `factions` line is the plan too; **M11 built** the "Version 6" shape: no `notoriety` (it stays in
`headquarters`, below), no `war_modifiers` (the finale, M17) and **no `rng_seed`** (there is no randomness,
§10.1).

The `quests` line above uses the shape built in M7 (§6.3): objectives are a sorted list of the completed
ids, and every entry has `approach` and `outcome` (empty when none is recorded). The `save_version` in this
example is illustrative: each new section bumps it (§6.4).

> **Superseded (2026-11-08, by [OB-2026-11-08 Blood decision](owner-briefs/OB-2026-11-08-m14-design-decision-i-want-to-remove-the-blood-resource-mete.md)):**
> Adrian has no Blood meter. `vitals` and `Vitals` were removed and save version 7 drops the section. Only the HQ's
> Blood reserve (`headquarters.blood_reserve`) remains. Current: §9 "As built: addendum 3 and the Blood decision".

**Two kinds of Blood** (M8 plan D8): `vitals.blood` is **Adrian's meter** (built in M8, the `Vitals`
autoload). `headquarters.blood_reserve` is the **HQ's Blood reserve**, a faction resource (GDD §11). It
was planned as `game_state.blood_reserve`; **M9 put it, money and notoriety in the `headquarters`
section** (the `Headquarters` autoload, §7; M9 plan D9). Until M8 the example had one `game_state.blood`.
Notoriety appears in both `headquarters` and the planned `factions` above: M11 decides whether it moves to
`Factions`, with a migration. **Settled in M11 (plan F2): notoriety stays in `headquarters`** (decided by the owner on 2026-11-03). No accepted
section is migrated; `Factions` reads it from `Headquarters` (a family event's `NOTORIETY_AT_LEAST`).

**The night number lives in `game_state.night`** (M5; `GameState` owns it, §7). The example first also
had `checkpoint.night`; that copy is **dropped**, so the night has one source. **Confirmed in M6** (plan
D11): the checkpoint holds only `location_id` and `spawn_id` (a round-trip test checks it has no `night`),
and `SaveSlotSummary.night` reads `game_state.night`. The load menu doesn't show the night. **Since M9**
`NightCycle` advances it at dawn; `GameState` still owns it.

**The `game_state` section as built in M5** (`GameState.to_save_data()`, §6.3): `flags` and `items` as
sorted lists of id strings, `counters` (id → int; counters at 0 are left out), `attitudes` (character
id → attitude string; `neutral` is left out), `choices` (`{tag, source, night}`, oldest first) and
`night`. Ids are plain strings, never `StringName`s or paths. `load_save_data()` resets first, reads numbers
that come back from JSON as floats, treats a missing key as empty, and reports and skips an entry of the
wrong shape without losing the rest. The chapter waits for the milestone that needs it (M5 plan D4).
Adrian's Blood is not in `game_state`: it is the `vitals` section (M8) [removed in M14, version 7]. Nor are money and the HQ's Blood
reserve: they are the `headquarters` section (M9).

### 6.3 How managers take part
Each stateful autoload implements two methods:

```gdscript
func to_save_data() -> Dictionary
func load_save_data(data: Dictionary) -> void
```

`SaveManager` holds a **fixed, ordered list** of these managers (no auto-discovery), builds the
dictionary, and writes it. Loading resets every manager, then feeds each one its section.

**As built (M6)** `[DECIDED]` (M6 plan D1, D5, D10):
- **`SaveManager.MANAGERS`**: section key → autoload path, in load order: `game_state` →
  `/root/GameState`, then (**M7**) `quests` → `/root/Quests`, then (**M8**) `vitals` → `/root/Vitals` [removed in M14], then
  (**M9**) `headquarters` → `/root/Headquarters`, (**M10**) `roster` → `/root/Roster`, then (M9)
  `night_cycle` → `/root/NightCycle`, then (**M11**) `factions` → `/root/Factions`.
  **To add a manager:** add it there, bump
  `SAVE_VERSION`, and add a migration that gives older saves its section. Every listed section is
  required, so without the migration an older save would be refused as damaged.
- **Checking before applying** (M7 plan D5; `core/save/save_sections.gd`): a manager may also have
  `validate_save_data(data: Dictionary) -> String`, "" when its section is valid or why it isn't; it must
  change nothing. `SaveSections.problem()` asks every such manager before **any** section is applied, so a
  refusal by `Quests` leaves `GameState` untouched too; then `SaveSections.apply()` feeds each manager its
  section in order. A manager without the method is never refused there (`GameState` skips bad entries
  itself, §6.2).
- **The `quests` section** (`QuestSaveSection`, written by `QuestBook.to_dict()`): `{quest_id: {"status",
  "objectives": [ids, sorted], "approach", "outcome"}}`, in registry order, holding **only quests that
  aren't inactive**; `approach` and `outcome` are "" when none is recorded. Every key and value is a
  string, so a JSON round trip changes nothing, and the same state always writes the same section.
  `Quests.validate_save_data()` is strict: every quest, objective, approach and outcome must be declared by
  the current registry, every status must be one of `QuestStatus.ALL`, every value must have its type,
  and no objective may be listed twice. An `inactive` entry is accepted only if it holds nothing (it loads
  as nothing). **Renaming a quest, objective, approach or outcome id after saves exist needs a migration**
  (§5.2). Loading replaces the whole quest state and queues no consequences: a loaded completion already had
  them.
- **The `vitals` section** [SUPERSEDED by OB-2026-11-08 Blood decision (M14 plan §4C G3): `Vitals` and the `vitals` section were removed; save version 7] (M8 plan D9; `Vitals.to_save_data()`): `{"blood": int}`. Strict, like `quests`:
  `Vitals.validate_save_data()` refuses an unknown key, a missing `blood`, or a value that isn't a whole
  number from 0 to 100 (a whole float from JSON, such as `64.0`, is accepted). A refusal is
  `ERR_INVALID_DATA` and nothing is applied; a section that isn't an object, or is missing, is
  `ERR_FILE_CORRUPT` (the envelope check). Tested case by case in `tests/m8/save_vitals_test.gd` (deleted in M14 with
  the section).
- **The `headquarters` and `night_cycle` sections** (M9 plan D13; shapes in §6.2). Strict, like `vitals`:
  `Headquarters.validate_save_data()` refuses an unknown or missing key, money, reserve or notoriety that
  isn't a whole number in range (0–99999, 0–100, 0–100), and an unknown or repeated facility;
  `NightCycle.validate_save_data()` (`NightCycleSection.problem`, pure) refuses an unknown or missing key at
  any level, the phase `dawn`, a running clock at dusk, seconds outside 0–480, an unknown operation or one of
  the wrong kind in `plan`, and a record with an unknown operation, result or night. The checks look at each
  section on its own, not at whether two sections agree (an accepted limitation). Tested in
  `tests/m9/save_headquarters_test.gd` and `night_save_test.gd`.
  **As built (M13):** the check no longer ties `seconds_left` to the night's length. It accepts whole
  numbers 0–99,999 (`NightCycleSection.MAX_SECONDS_LEFT`; above that is damage), and
  `NightCycle.load_save_data` clamps the value to `NIGHT_SECONDS`. Why: the night length is a tuning
  constant (§8.3), and a later, shorter night must not make a dusk or early-night save unloadable. Negative,
  fractional and non-numeric values are still refused. No save version change: the shape is the same.
- **The `roster` section** (M10 plan E10; shape in §6.2). `Roster.validate_save_data()` is
  `RosterSection.problem` (pure), strict like the others: every id in the current recruit registry, every
  key required (`state`, `loyalty`, `consent`, `turning_failed`, `nights_left`, `lost_reason`, `warned`) and
  no other, `state` one of the states except `unknown`, loyalty 0–100 and `nights_left` 0–3 as whole
  numbers. It also refuses what the fixed points rule out, so a hand-edited save can't break them:
  transitioning or active without consent, after a failed turning, or for anyone but a HUMAN; consent for
  someone who can't be turned or before they joined; a failed turning for a non-human; `betrayed` for
  anyone but a defector; `nights_left` outside transitioning; a lost reason outside lost; `warned` for
  anyone but a recruited or active, wavering defector. **`night_cycle.plan.assignee`** must be a string,
  "" or in the recruit registry (`NightCycleSection`); whether that recruit can still go is dawn's question
  (§8.3). Tested in `tests/m10/roster_save_test.gd` and `night_assignee_test.gd`.
- **The `factions` section** (M11 plan F2; shape in §6.2). `Factions.validate_save_data()` is
  `FactionsSection.problem` (pure), strict like the others: `{}` (a new game's world), or every key at every
  level and no other; all four families with all five attributes as whole numbers 0–5; all six relations;
  standings, head states, crises, figure states, replacements, attributions and bands from `Politics`' lists;
  figures, events and rumours known to the content; every queued consequence in the consequence registry;
  nights and counts in range (the ceiling for growing counts is 99999). Tested in
  `tests/m11/save_factions_test.gd`.
- **Saving** (`save_checkpoint(slot, location_id, spawn_id)`, `autosave(location_id, spawn_id)`): refused
  with `ERR_BUSY` during a save, a load or a transition. The checkpoint is checked first. Each manager's
  `to_save_data()` must return a Dictionary, or nothing is written.
- **Loading** (`load_slot(slot)`):
  1. refused with `ERR_BUSY` during a save, a load or a transition, and with `ERR_UNCONFIGURED` if a
     manager is missing;
  2. reads, migrates and checks the whole file (§6.1), including every manager's `validate_save_data`
     (M7). Any failure returns the error and changes nothing;
  3. calls `SceneRouter.go_to(location_id, spawn_id, on_faded)`. **`on_faded` runs once the screen is
     black and before the new location enters the tree**: every manager's `load_save_data(section)`
     (which resets it first), then the play time. So `PresenceCondition` and every other reader see the
     loaded state when the location appears, and nothing visibly changes mid-fade;
  4. `load_finished(slot, OK)` follows when the fade-in ends. `ERR_CANT_RESOLVE` if the router refused
     the trip or a new `Main` (`setup()`) abandoned it.
- **`SceneRouter.go_to(location_id, spawn_id, on_faded := Callable())`:** the optional callback (M6) is
  not called when the transition is ignored, fails validation, or is abandoned before the fade-out ends.
  Abandoned after it, the state is already applied (a known limitation, M6 plan §5).
- **Play time** counts in real time while the tree isn't paused (`SaveManager` runs while paused so it can
  tell). It is saved as whole seconds and restored on load. `get_playtime_seconds()`.
- **Other public members:** `SAVE_VERSION`, `AUTOSAVE_SLOT`, `MANUAL_SLOTS`, `MAX_FILE_BYTES`, `save_dir`,
  `get_summary(slot) -> SaveSlotSummary` (the header, without loading), `is_busy()`. Debug builds log
  each save and load as `[save] …`.
- **`SaveSlotSummary.Status`:** `EMPTY`, `READY`, `BACKUP` (the latest save is damaged; its valid backup
  loads instead), `DAMAGED`, `TOO_NEW`. §6.5 shows what each means for the player.

### 6.4 Versioning `[DECIDED]`, built in M6
`save_version` is an integer. When the format changes, bump it and add a migration function
(`_migrate_1_to_2(data) -> Dictionary`). Old saves are migrated step by step on load. Each migration has
a unit test that loads a stored example of the old format.

**As built (M6)** (`core/save/save_migrations.gd`; M6 plan D3, D4):
> **Superseded (2026-11-08, by the M14 plan §4C G3; owner's Blood decision):** `SAVE_VERSION` is **7**
> (`core/autoload/save_manager.gd`). `_migrate_6_to_7` drops `vitals` and marks `obj_slice_hear_hanne` done in a save
> with the slice quest active. Current: §9 "As built: addendum 3 and the Blood decision" and §6.2.

- **`SAVE_VERSION` is 6** (M11). Version 1 was the first save format (M6, `game_state` only); version 2
  (M7) adds the `quests` section; version 3 (M8) adds `vitals`; version 4 (M9) adds `headquarters` and
  `night_cycle`; version 5 (M10) adds `roster` and the plan's `assignee`; version 6 (M11) adds `factions`.
- **Reading the version:** missing, or not a whole number from 1 up, is damage (`ERR_FILE_CORRUPT`). Above
  `SAVE_VERSION` is "made by a newer version" (`TOO_NEW`, `ERR_UNAVAILABLE`) and is never loaded. Below
  it is migrated.
- **`SaveMigrations`** runs an ordered chain of steps, `n → n+1`, from the file's version up to
  `SAVE_VERSION`:
  - each step takes a version-`n` dictionary and returns it as version `n+1`; `save_version` is updated
    after each step, and the file's data is never changed in place;
  - the whole chain must exist before any step runs;
  - a missing step, or one that returns an empty or non-dictionary value (also what a step with a script
    error gives back), fails the load with `ERR_INVALID_DATA` and changes nothing;
  - the envelope is checked after migration, against the current format.
- **M6 D4: how "a tested migration" was met before any old format existed.** M6 wrote the first format,
  so no real migration existed, and inventing a fake old format would have added dead code. The mechanism
  was proven with a **test-only step** on a **hand-edited version-1 file**
  (`tests/m6/fixtures/save_v1_old_format.json`: its flags are an object of booleans and its attitudes are
  called `npc_attitudes`), loaded through the real load path (`tests/m6/save_migration_test.gd`). It proves
  detection, chaining in order, the result, and that a gap or a failing step changes nothing. **Since M7**
  that test-only reshaping is a `2 → 3` step chained after the real `1 → 2`, and the same file also loads
  through the real chain alone. **Since M8** it is a `3 → 4` step chained after the real `1 → 2` and
  `2 → 3`; **since M9** a `4 → 5` step after the real `1 → 2`, `2 → 3` and `3 → 4`; **since M10** a
  `5 → 6` step after the real chain to version 5; **since M11** a `6 → 7` step after the real chain to
  version 6.
- **The first real migration, `1 → 2` (M7 plan D5;** `SaveMigrations._migrate_1_to_2`, the game's chain
  `{1: _migrate_1_to_2}`**):**
  - it adds `quests` as an empty section and **changes nothing else**: every flag, counter, item,
    attitude, choice, the night, the checkpoint and the play time are kept, and every quest is inactive;
  - **a `quests` key already in a version-1 file is replaced, not refused:** version 1 never wrote one and
    ignored it as an unknown key, so replacing it loads the save exactly as M6 did, and nothing in a
    version-1 file can start, complete or fail a quest;
  - a version-1 file with a malformed body is migrated and then refused by the envelope check, with
    nothing changed. Loading never writes the file; the next save writes version 2 and keeps the
    version-1 file as the `.bak`;
  - **tested against three genuine M6 saves**, written by the unchanged M6 build before any M7 change
    (`tests/m7/fixtures/m6_genuine_restart_slot_1.json`, `m6_genuine_restart_autosave.json`,
    `m6_genuine_rich_slot_2.json`; read-only inputs). Each loads through the real `load_slot` with the game's
    own locations, migrates to version 2 and restores exactly what it holds; loaded, saved and loaded again,
    it gives the same state; a crash during the first version-2 save keeps the version-1 save
    (`tests/m7/save_genuine_m6_test.gd`, `save_migration_1_to_2_test.gd`).
- **The second real migration, `2 → 3` (M8 plan D9;** `SaveMigrations._migrate_2_to_3`, the game's chain
  `{1: _migrate_1_to_2, 2: _migrate_2_to_3}`**):**
  - it adds `"vitals": {"blood": 100}`, a new game's Blood, and **changes nothing else**. Version 2 had no
    Blood, and a version-2 game always had full Blood in effect;
  - the 100 is a **literal**, not `Vitals.START_BLOOD`: a migration describes the format change it was
    written for, so a later change to a new game's Blood never changes what an old save loads as, and the
    class stays pure;
  - **a `vitals` key already in a version-2 file is replaced, not refused,** for the same reason as M7's
    `quests` key;
  - **tested against four genuine M7 saves**, written by the unchanged M7 build before any M8 change
    (`tests/m8/fixtures/m7_genuine_midquest_slot_1.json`, `m7_genuine_midquest_autosave.json`,
    `m7_genuine_completed_slot_2.json`, `m7_genuine_failed_slot_3.json`; captured by the lead with
    `tests/m8/fixtures/capture_m7_saves.gd` and the M7 restart harness; read-only inputs). Each loads
    through the real `load_slot`, migrates to version 3 with full Blood and restores exactly what it holds;
    the next save writes version 3 and keeps the version-2 file as the `.bak`; loaded, saved and loaded
    again, it gives the same state. **The genuine M6 saves still load,** through `1 → 2 → 3`
    (`tests/m8/save_genuine_m7_test.gd`, `save_vitals_test.gd` [deleted in M14]).
- **The third real migration, `3 → 4` (M9 plan D13;** `SaveMigrations._migrate_3_to_4`, the game's chain
  `{1: _migrate_1_to_2, 2: _migrate_2_to_3, 3: _migrate_3_to_4}`**):**
  - it adds `"headquarters": {"money": 30, "blood_reserve": 20, "notoriety": 0, "facilities": []}` and
    `"night_cycle": {"phase": "night", "clock": {"running": false, "seconds_left": 480}, "plan":
    {"operation": "", "assignment": ""}, "records": {}}`, and **changes nothing else**. Every version-3 game
    was in the opening night (§8.3), which has no dusk and so no deadline;
  - **literals**, not `Headquarters`' or `NightCycle`'s constants, for the reason the `2 → 3` step gives
    (**M13:** the `480` stays although `NIGHT_SECONDS` is now 960; it is below the new length, and the
    opening night has no running clock);
  - keys of these names already in a version-3 file are **replaced, not refused**, as before;
  - **tested against four genuine M8 saves**, written by the unchanged M8 build before any M9 change
    (`tests/m9/fixtures/m8_genuine_midquest_slot_1.json` and `m8_genuine_midquest_autosave.json`, both with
    Blood 80; `m8_genuine_completed_slot_2.json`; `m8_genuine_failed_slot_3.json`; read-only inputs). Each
    loads through the real `load_slot`, migrates to version 4 with a new game's HQ and the opening night, and
    restores exactly what it holds; the next save writes version 4 and keeps the version-3 file as the
    `.bak`, byte for byte; loaded, saved and loaded again, it gives the same state. **The genuine M6 and M7
    saves still load,** through `1 → 2 → 3 → 4` and `2 → 3 → 4` (`tests/m9/save_genuine_m8_test.gd`).
- **The fourth real migration, `4 → 5` (M10 plan E10;** `SaveMigrations._migrate_4_to_5`, the game's chain
  `{1: …, 2: …, 3: …, 4: _migrate_4_to_5}`**):**
  - it adds `"roster": {}` (no recruit known: version 4 had no Roster) and `night_cycle.plan.assignee` `""`
    (your contacts, the only assignee version 4 had), and **changes nothing else**;
  - **literals**, for the reason the `2 → 3` step gives; a `roster` key or a plan `assignee` already in a
    version-4 file is **replaced, not refused**. A `night_cycle` (or plan) that isn't a dictionary is left
    as it is, and the section check refuses the save afterwards;
  - **tested against three genuine M9 saves**, written by the unchanged M9 build before any M10 change
    (`tests/m10/fixtures/m9_genuine_dusk_slot_1.json`, `m9_genuine_dusk_autosave.json`,
    `m9_genuine_autosave_bak.json`; all at dusk of night 1 at the HQ, the first two with an operation and
    an assignment planned and the Map room built, the backup with nothing planned or built; read-only
    inputs). Each loads through the real `load_slot`, migrates to version 5 with no
    recruit known and "your contacts" as the assignee, and restores exactly what it holds; the next save
    writes version 5 and keeps the version-4 file as the `.bak`, byte for byte; loaded, saved and loaded
    again, it gives the same state; a genuine backup alone loads as the slot's backup. **The genuine M6, M7
    and M8 saves still migrate** through the whole chain (`tests/m10/save_migration_4_to_5_test.gd`).
- **The fifth real migration, `5 → 6` (M11 plan F2;** `SaveMigrations._migrate_5_to_6`, the game's chain
  `{1: …, 2: …, 3: …, 4: …, 5: _migrate_5_to_6}`**):**
  - it adds `"factions": {}`, which loads as a new game's political world (the content's starting values,
    nothing queued), and **changes nothing else**. The literal is `{}` rather than today's starting values,
    so a later change to the starting profiles reaches old saves through the content, never through a stale
    literal;
  - a `factions` key already in a version-5 file is **replaced, not refused**, as before;
  - **tested against four genuine M10 saves**, written by the unchanged M10 build before any M11 change
    (`tests/m11/fixtures/m10_genuine_slot_1.json`: the demo recruit recruited, consenting and planned as the
    assignee; `m10_genuine_slot_2.json`: transitioning, with the Blood reserve at 0;
    `m10_genuine_autosave.json` and `m10_genuine_autosave_bak.json`; all at the HQ at dusk; read-only
    inputs). Each loads through the real `load_slot`, migrates to version 6 with a new game's political
    world, and restores every section it holds; the next save writes version 6 and keeps the version-5 file
    as the `.bak`, byte for byte; loaded again, it gives the same state; a genuine backup alone loads as the
    slot's backup. **The genuine M6–M9 saves still migrate** through the whole chain
    (`tests/m11/save_migration_5_to_6_test.gd`).
- Renaming a content id after saves exist also needs a migration (§5.2).

### 6.5 Corruption and recovery (as built in M6)
What a slot's files lead to. The load menu shows the status in words; the save menu asks before
overwriting anything that isn't `EMPTY`.

| Case | Summary status | What the player sees (load menu) | Loadable |
|---|---|---|---|
| No file and no backup | `EMPTY` | "Empty" | No |
| A valid file | `READY` | The place, play time (h:mm) and local date | Yes |
| The file is damaged or unusable, the backup is valid | `BACKUP` | The backup's place, play time and date, and "Latest save damaged — loads the backup from <date>" | Yes, the backup |
| The file is missing, the backup is valid (a crash between steps 2 and 3 of a save) | `BACKUP` | As above | Yes, the backup |
| The file and the backup are both damaged, or only a damaged backup exists | `DAMAGED` | "Damaged — can't be loaded" | No. Saving over it is allowed; the damaged file is deleted, not kept as the backup |
| The checkpoint's location or spawn no longer exists, or a migration is missing or fails (and no valid backup) | `DAMAGED` | "Damaged — can't be loaded" | No |
| (M7) A `quests` section that `Quests.validate_save_data()` refuses: an unknown quest, objective, approach or outcome (for example a renamed id), a bad status, or an entry of the wrong type | `DAMAGED`, or `BACKUP` if the backup is valid | As above | No, or the backup. Nothing is applied: `GameState` is untouched too |
| (M7) A version-2 file with no `quests` section | `DAMAGED` (`ERR_FILE_CORRUPT`, the envelope check), or `BACKUP` | As above | No, or the backup |
| (M7) A valid version-1 (M6) file | `READY` | As any valid file | Yes, migrated to version 4 as it loads (§6.4; to version 2 before M8, 3 before M9) |
| (M8) [SUPERSEDED in M14: since version 7 a `vitals` section is dropped before validation, so even a malformed one loads] A `vitals` section that `Vitals.validate_save_data()` refuses: Blood not a whole number from 0 to 100, missing, or an unknown key | `DAMAGED`, or `BACKUP` if the backup is valid | As above | No, or the backup. Nothing is applied |
| (M8) [SUPERSEDED in M14: `vitals` is no longer required] A version-3 file with no `vitals` section, or one that isn't an object | `DAMAGED` (`ERR_FILE_CORRUPT`), or `BACKUP` | As above | No, or the backup |
| (M8) A valid version-2 (M7) file | `READY` | As any valid file | Yes, migrated to version 3 with full Blood (to version 4 since M9) |
| (M9) A `headquarters` or `night_cycle` section that its manager refuses (§6.3) | `DAMAGED`, or `BACKUP` if the backup is valid | As above | No, or the backup. Nothing is applied |
| (M9) A valid version-3 (M8) file | `READY` | As any valid file | Yes, migrated to version 4: a new game's HQ, in the opening night (to version 5 since M10) |
| (M10) A `roster` section that `RosterSection` refuses, or a plan `assignee` not in the recruit registry (§6.3) | `DAMAGED`, or `BACKUP` if the backup is valid | As above | No, or the backup. Nothing is applied |
| (M10) A valid version-4 (M9) file | `READY` | As any valid file | Yes, migrated to version 5: no recruit known, your contacts as the assignee (to version 6 since M11) |
| (M11) A `factions` section that `FactionsSection` refuses (§6.3) | `DAMAGED`, or `BACKUP` if the backup is valid | As above | No, or the backup. Nothing is applied |
| (M11) A valid version-5 (M10) file | `READY` | As any valid file | Yes, migrated to version 6: a new game's political world, nothing queued |
| The file (or, when the file is damaged, the backup) was made by a newer version | `TOO_NEW` | "Made by a newer version" | No. Saving over it keeps it as the backup |
| A leftover `.tmp` | Ignored | Nothing | Not read; the next save replaces it |

Choosing a row that can't be loaded says "That slot can't be loaded." A load refused for another reason
(the file changed after the menu opened) keeps the menu open with the reason in words. The cases are
tested in `tests/m6/save_corruption_test.gd` (damaged, hostile or newer files: 35 at M6's integration,
and 16 more rows after the M6 review) and `save_atomic_test.gd`; the M7 rows in `tests/m7/save_quests_test.gd`,
`quest_save_test.gd`, `save_migration_1_to_2_test.gd` and `save_genuine_m6_test.gd`; the M8 rows in
`tests/m8/save_vitals_test.gd` [deleted in M14] and `save_genuine_m7_test.gd`; the M9 rows in `tests/m9/save_headquarters_test.gd`,
`night_save_test.gd` and `save_genuine_m8_test.gd`; the M10 rows in `tests/m10/roster_save_test.gd`,
`night_assignee_test.gd` and `save_migration_4_to_5_test.gd`; the M11 rows in
`tests/m11/save_factions_test.gd` and `save_migration_5_to_6_test.gd`.

### 6.6 Player settings (as built in M12)
Audio settings are **per machine, not per save**, and never go through `SaveManager` (M12 plan G5):
- **File:** `user://settings.cfg` (`AudioSettings.DEFAULT_PATH`), a Godot `ConfigFile`, section `audio`:
  `version` (1), `master`, `music`, `ambience`, `sfx` (volumes 0.0–1.0) and `muted`. Separate from
  `user://saves/`; loading or saving a game never touches it, and it is the same for every slot.
- **Defaults:** every volume 1.0 except Music 0.8 (so gameplay cues stay readable over the score; the player
  can raise it), not muted.
- **Reading never trusts the file:** a missing file (the first run) or one that won't parse gives the
  defaults; a damaged value keeps the default for that value only; volumes are clamped to 0.0–1.0 and a
  non-finite number falls back. The reason is in `Audio.settings_problem()` (a warning, or a plain line for a
  missing file).
- **Nothing reads or writes it unless a path is set.** `Audio.settings_path` is empty by default, and
  `load_settings()` / `save_settings()` then return `ERR_UNCONFIGURED`. **Main sets the real path only when no
  path is set yet and Main is the scene the game started with** (`get_tree().current_scene`;
  `Main.audio_settings_path_for`), and then only reads. Tests and QA harnesses instance Main under their own
  scene, so they never get the real file; they set their own path under `user://test_settings/`.
  `tests/m12/director_settings_guard_test.gd` checks the rule, including statically: no test or tool
  makes Main the started scene, no Python runner starts the game without `--scene`, and no code under `tests/`
  or `tools/` names the real file.
- **Written only by the audio settings screen** (§9 "Menus"), when it closes and only if a volume or Mute
  differs from when it opened. Main and the `AudioDirector` never save settings.
- **M14 added two switches** to the same file, both on by default and written by the same screen (titled "Settings"
  since M14) under the same net-change rule: `text_sounds` in section `audio` (`AudioSettings`; the typing tick), and
  `[guide] hints` (the hint cards), kept through **`MachineSettings`** (`systems/audio/machine_settings.gd`): one value in
  its own section, every other section and key kept, written only when the value really changes; an empty path reads
  the default and writes nothing. Always given `Audio.settings_path`, so tests stay under `user://test_settings/`. The
  `GuidanceDirector` reads `[guide] hints` each time it offers a hint.

---

## 7. Autoloads (singletons)

Keep the list short. Each autoload owns one area of state or one service. Order matters: earlier entries
are ready when later ones run `_ready()`.

| Order | Autoload name | Script | Owns |
|---|---|---|---|
| 1 | `EventBus` | `core/autoload/event_bus.gd` | Signals only. No state |
| 2 | `GameState` | `core/autoload/game_state.gd` | Story flags, counters, items, chapter, night number; NPC attitudes and the choice record (§8.4.2). **Built in M5** without the chapter (below). **Not money or the HQ's Blood reserve:** M9 put them in `Headquarters` (plan D9), and Adrian's Blood is `Vitals`' [no Blood meter since M14] |
| 3 | `Quests` | `systems/quests/quest_manager.gd` | Quest status, completed objectives, the recorded approach and outcome (§8.2, §8.4.2). **Built in M7** |
| 4 | `Vitals` | `systems/combat/vitals_manager.gd` | Adrian's Blood meter (0–100). **Built in M8** (below). [SUPERSEDED by OB-2026-11-08 Blood decision (M14 plan §4C G3): `Vitals` and the `vitals` section were removed; save version 7]. The order numbers below it are as written; `project.godot` now has ten game autoloads plus `DialogueManager` |
| 5 | `Headquarters` | `systems/headquarters/headquarters.gd` | Money, the HQ's Blood reserve, notoriety (it stays here: M11 plan F2), the facilities built. **Built in M9** |
| 6 | `Roster` | `systems/roster/roster_manager.gd` | Recruit states, loyalty, informed consent, turning and transition, the betrayal warning. **Built in M10** (below); tonight's assignee is `NightCycle`'s plan |
| 7 | `NightCycle` | `systems/operations/night_cycle.gd` | The phase, the night clock, tonight's plan (with its assignee since M10), each operation's last result; runs dawn (§8.3). **Built in M9** |
| 8 | `Factions` | `systems/factions/faction_manager.gd` | The political world (§10.1): family attributes, relations between families, standing toward Adrian, heads, key-figure states, family crises, Adrian's reputation values, Civilian Harm, unsolved attacks, Adrian's intelligence sources, when each event and rumour last fired, and the night's queue of political consequences. **Built in M11** (below). Not notoriety (`Headquarters`), war modifiers (M17) or a random seed (there is none, §10.1) |
| 9 | `SaveManager` | `core/autoload/save_manager.gd` | Reading and writing saves (§6), the play time. **Built in M6** |
| 10 | `SceneRouter` | `core/autoload/scene_router.gd` | Location changes (§4.2) |
| 11 | `Audio` | `systems/audio/audio_manager.gd` | Playing audio by id: the buses, music, ambience, effects, ducking, and the per-machine audio settings (§6.6). **Built in M12** ("Audio (M12)"). **Saves nothing** and holds no game state |
| + | `DialogueManager`, the Dialogue Manager addon's own autoload (**adopted in M5**, §8.1) | `addons/dialogue_manager/dialogue_manager.gd` | Running dialogue (§8); after `SceneRouter` (and, since M12, `Audio`). Holds no game state |

> **Superseded (2026-11-08, by the M14 plan §4C G3):** the list below. As registered in `project.godot` on 2026-11-11:
> `EventBus`, `GameState`, `Quests`, `Headquarters`, `Roster`, `NightCycle`, `Factions`, `SaveManager`, `SceneRouter`,
> `Audio` and `DialogueManager`. No `Vitals`; M13 and M14 added no autoload.

**Built so far (M4–M12):** `EventBus`, `GameState`, `Quests`, `Vitals`, `Headquarters`, `Roster`,
`NightCycle`, `Factions`, `SaveManager`, `SceneRouter`, `Audio` and `DialogueManager`, registered in that
order in `project.godot`. **M12 put `Audio` after `SceneRouter`** (plan G1): it depends on no other autoload and
no autoload uses it; it is not in `MANAGERS`. **M11 put `Factions` between `NightCycle` and `SaveManager`, as planned;** `MANAGERS`
loads `factions` last, after `night_cycle`. **M10
put `Roster` before `NightCycle`,** not after it as first planned: `NightCycle` connects to
`Roster.changed` in its `_ready()` (a planned assignee who can't go is cleared), and `MANAGERS` loads
`roster` before `night_cycle` in the same order.
- **`EventBus`** was brought forward from M5 to M4. Objects in whichever location is loaded must reach
  the UI, which is the cross-system case below.
  - **M4 signals:** `interaction_prompt_changed(verb)` (empty = hide), `inspect_requested(lines)`,
    `inspect_closed`.
  - **M5 signals** (M5 plan D8, D9): `npc_talk_requested(character_id, dialogue, start)` replaced M4's
    one-argument version (nothing listened to it); `dialogue_started(character_id)` and
    `dialogue_ended(character_id)`, sent by the dialogue box. The Interactor blocks the player between
    them.
  - **M6 signals** (M6 plan D6, D7): `save_point_used(location_id, spawn_id, autosave_error)`, sent by a
    `SavePoint` (the save menu opens on it and reports a failed autosave; the third argument came from the
    M6 review); `menu_opened(menu_id)` and `menu_closed(menu_id)`, sent by the pause, save, load and debug
    menus and (M7) the journal. The Interactor blocks the player with `&"menu_<menu_id>"` between them.
  - **M7 signal** (M7 plan D6): `senses_changed(active)`, sent by `EnhancedSenses` once per change. Clue
    components (`SensesHighlight`, `SensesReveal`) follow it.
  - **M8 signals** (M8 plan §4, D10): `hit_landed(info, hurtbox)`, sent by a `Hurtbox` for every hit it
    takes (combat feedback follows it, so no actor needs a reference to it); `player_health_changed(current,
    maximum)`, sent by the player on every change and when he enters a location (the HUD follows it);
    `player_died` (Respawn and Enhanced Senses follow it) and `player_respawned` (sent by Respawn once he
    stands at the checkpoint again). Blood changes go out on `Vitals.blood_changed`, not the bus [removed in M14].
  - **M9 signals** (M9 plan §4): `operations_board_requested`, sent by the HQ's `OperationsBoardStation`
    (the board screen opens), and `facility_slot_used(facility_id)`, sent by a `FacilitySlot` (the build
    prompt opens). The night cycle's own changes go out on `NightCycle`'s signals, not the bus.
  - **M10 signal** (M10 plan §3): `roster_requested`, sent by the HQ's `RosterStation` (the roster panel
    opens). The Roster's own changes go out on `Roster.changed`, not the bus.
  - **M11 signal** (M11 plan F10): `politics_requested`, sent by the HQ's `MapTable` (the politics screen
    opens). The political world's changes go out on `Factions.changed`, not the bus.
  - **M14 signals** (appended): `takedown_available(enemy)`, sent by the player's `TakedownCue` once per opportunity
    (the hints teach the takedown from it); `map_requested`, sent by the HQ's `MapTable` (since M14 the map screen
    opens; its family reports are the M11 politics screen, which `MapScreen` opens with `politics_requested`).
- **`GameState`** (M5; `core/autoload/game_state.gd`) holds, in one `StoryState` (`core/state/`):
  - story flags, counters, items (an id set: each item held or not, Q-20; `ItemData` and the item
    registry arrived in M7, §5.1);
  - named NPCs' attitudes (§8.4.1; none recorded reads as `neutral`);
  - the choice record (tag, source id, night);
  - the night number: 0 in the opening night; **since M9** `NightCycle` advances it at dawn.

  Notes:
  - **The chapter** is not built; it arrives with its milestone (M5 plan D4). **Adrian's Blood is not
    here** but in `Vitals` (M8) [removed in M14: no Blood meter]: it is player state, not story state. **Nor are money and the HQ's Blood
    reserve** (M9, `Headquarters`): they are faction resources, not story state.
  - **The only writer of story state, and (M7) the single entry point for quest effects.**
    `apply_consequence(id, source)` looks the bundle up in the consequence registry and runs it through
    `ConsequenceRunner` (§8.4.3): story effects to its own `StoryState`, quest effects to `Quests.book()`,
    then the follow-ups and the fail check. Dialogue and `Inspectable` both call it (M5 plan D6, M7 plan
    D1). Debug builds print `[consequence] <id> from <source>`, and each follow-up with its own source.
    **M7 added `apply_effects(effects, source)`**: a raw list of effects applied as one change, exactly as
    a consequence's would be, for the debug menu and tests (debug builds print `[effects] …`). Its direct
    setters (`set_flag`, `add_item`, `set_attitude`, `record_choice`…) are for code, the save loader, the
    debug menu and tests, never for content: content gains and loses items only through `GIVE_ITEM` and
    `TAKE_ITEM`.
  - **`changed` signal** on `GameState` itself, not on the bus: sent once per call that really changed
    something (setting a set flag sends nothing; a consequence with several effects sends one). Readers
    such as `PresenceCondition` re-check on it. **M7:** a consequence that changes both story and quest
    state sends `GameState.changed` once and has `Quests` send its own `changed` once.
  - **`choice_recorded(tag, source)` signal** (M10 plan E4): sent for every recorded choice, whether from
    `record_choice()` (code, the debug menu, tests) or a consequence's `RECORD_CHOICE`. For a consequence it
    is sent after the whole run (effects, follow-ups, the quest fail checks and the `changed` signals), once
    per tag recorded on the way, oldest first. `Roster` applies the loyalty rules on it. **Accepted
    limitation:** because it comes after the fail checks, a quest that fails on a loyalty band sees the band
    one change late (no content does that).
  - **`world_view()` reads the Roster too** (M10): `WorldView.from_state()` copies each registered recruit's
    state and band from the `Roster` autoload when no roster is passed (an accepted limitation, as is
    `ConsequenceRunner` doing the same, §8.4.3). **Since M11** it reads the Roster and `Factions` (each
    family's intelligence tier) through a `StoryContext` that `GameState` builds once per change
    (`story_context()`), and every consequence it applies is queued with `Factions` for dawn (§8.4.3).
  - **Fails loudly:** an empty id, an attitude outside the closed list or a negative night is reported
    and changes nothing.
  - `world_view()` returns a read-only snapshot for `ConditionEvaluator` (§8.4.3); since M7 it includes
    the quest state when `Quests` exists.
  - `to_save_data()` / `load_save_data()` are built (§6.2, §6.3); M6 wired them into `SaveManager`
    unchanged.
  - `reset()` returns to a new game's **story state**: since the M7 review it also calls `Quests.reset()`
    when `Quests` exists (lead decision), (M8) `Vitals.reset()` when `Vitals` exists [removed in M14], and (M9)
    `Headquarters.reset()` and `NightCycle.reset()` (the opening night), (M10) `Roster.reset()` and (M11)
    `Factions.reset()` when they exist; each manager
    sends its own signal once. Nothing calls it
    in the game yet: there is no New Game until a title screen exists (**M13:** New Game calls it, through
    `GameStart.reset_to_fresh_start`, §9 "The vertical slice (M13)"). **Loading never calls it:**
    `load_save_data()` clears only `GameState`'s own state, so the quests `SaveManager` loads after it are
    kept (tested in both orders, `tests/m7/integration_reset_test.gd`).
- **`Quests`** (M7; `systems/quests/quest_manager.gd`; M7 plan D1): owns one `QuestBook`, the plain quest
  state plus the quest rules (§8.2 "As built"). After `GameState`: the bridge and `PresenceCondition` read
  both.
  - **Reads:** `status(id)`, `approach(id)`, `outcome(id)`, `is_objective_done(id, objective)`,
    `can_start(id)`, `available_approaches(id)` (an active quest's approaches whose `available_if` holds
    now). Unknown quests read as inactive.
  - **Quest state changes only through story effects,** which `GameState` applies to `book()`. `book()` is
    for `GameState` and `WorldView` only. `notify_changed()` is `GameState`'s way to send `changed` once.
  - **`changed` signal** on `Quests` itself: the journal, `PresenceCondition` and `SensesReveal` re-check
    on it.
  - **Saves:** `to_save_data()`, `validate_save_data(data) -> String` and `load_save_data(data)` (§6.3).
    `reset()` returns every quest to inactive; `GameState.reset()` calls it.
  - `registry` is injectable (tests); otherwise loaded from `QuestRegistry.PATH` on first use, and kept by
    `reset()`. Debug builds log each status change as `[quest] <id> <status>`.
> **Superseded (2026-11-08, by [OB-2026-11-08 Blood decision](owner-briefs/OB-2026-11-08-m14-design-decision-i-want-to-remove-the-blood-resource-mete.md)):**
> the `Vitals` entry below. The autoload, its script and its save section were removed in M14 (plan §4C G3).

- **`Vitals`** (M8; `systems/combat/vitals_manager.gd`; M8 plan D8, D9): **Adrian's Blood**, 0–100; a new
  game starts at 100 (`START_BLOOD`).
  - **Why an autoload:** Blood is long-lived player state, so it doesn't belong to the player scene (§1),
    and it isn't story state, so it isn't in `GameState`. **It is not the HQ's Blood reserve** (GDD §11),
    a faction resource in `Headquarters` (M9) that never refills Adrian.
  - **Calls:** `get_blood()`, `get_max_blood()`, `has_blood(n)`, `spend_blood(n) -> bool` (all or nothing;
    an amount not above 0 is an error), `add_blood(n) -> int` (never past 100). `set_blood(n)` is for the
    debug menu and tests, never content. Signal `blood_changed(current, maximum)` on `Vitals` itself.
  - **Only feeding adds Blood** in the game; Blood Bolt, Shadow Step and Enhanced Senses spend it (§9). Since M14:
    Blood Bolt, Blood Veil, Blood Frenzy, Predatory Grasp and Enhanced Senses (Shadow Step is gone).
  - **Saves:** the `vitals` section (§6.3). `reset()` returns to 100; `GameState.reset()` calls it.
  - **Health is not here:** it is the player's `Health` component, full at every checkpoint (§6.2).
- **`Headquarters`** (M9; `systems/headquarters/headquarters.gd`; M9 plan D9, D10): the HQ's faction
  resources. A new game has money 30 (0–99999), a Blood reserve of 20 (0–100) and notoriety 0 (0–100), and
  nothing built.
  - **Calls:** `get_money()`, `get_blood_reserve()`, `get_notoriety()`, `can_afford(n)`, `change_money(n)`,
    `change_blood_reserve(n)`, `change_notoriety(n)` (each clamped, returning the change made),
    `has_facility(id)`, `built_facilities()`, `build_facility(id)` (spends the cost; the caller checks the
    phase), `intel_bonus()`, `find_facility(id)`. `set_…` and `debug_set_facility` are for the debug menu
    and tests. Signal `changed` on `Headquarters` itself, once per call that changed something.
  - **Who changes it:** operation outcomes at dawn (`NightCycle`), building a facility, the loader, the
    debug menu and tests; **never dialogue or a consequence** (Q-53).
  - **Notoriety is never shown as a number** in release UI (plan D9, applying GDD §1A.5); money and the
    reserve are resources and are shown as numbers. The dawn report says notoriety's change in words,
    and only the debug menu shows it. M11 decides whether it moves to `Factions` (with a migration).
    **Decided in M11 (plan F2): it stays here;** `Factions` reads it at dawn.
  - **Saves:** the `headquarters` section (§6.3). `reset()` returns to a new game; `GameState.reset()` calls it.
- **`NightCycle`** (M9; `systems/operations/night_cycle.gd`; M9 plan D2–D8, D11, D12): §8.3 "As built". After
  `Headquarters`, whose intel and resources it uses at dawn. Signals on `NightCycle` itself:
  `phase_changed(phase)`, `clock_changed(seconds_left, total, running)`, `first_light`, `plan_changed`,
  `dawn_reported(report)`. **Saves:** the `night_cycle` section (§6.3); `reset()` returns to the opening
  night. Debug builds log `[night] …`.
- **`Roster`** (M10; `systems/roster/roster_manager.gd`; M10 plan E1–E10): §10 "As built (M10)". After
  `Headquarters`, whose Blood reserve a turning spends, and before `NightCycle`, which reads it at dusk and
  dawn. **Reads:** `get_state(id)` (unknown when never met), `get_loyalty(id)` (code and debug only),
  `loyalty_band(id)`, `has_consent(id)`, `turning_failed(id)`, `nights_left(id)`, `lost_reason(id)`,
  `display_name(id)`, `find_recruit(id)`, `assignable()`, `recruit_problem(id)`, `turning_problem(id)`.
  **Changes:** `set_state_from_story(id, state)` (the story effect's only way in), `apply_choice(tag,
  reason)` (on `GameState.choice_recorded`), `run_dawn()` (NightCycle's dawn step), and `recruit`,
  `record_consent`, `withdraw_consent` and `turn`, which refuse every caller but a `RecruitmentFlow` passing
  that very call; `debug_set_state` and `debug_set_loyalty` for the debug menu and tests. Signal `changed`
  on `Roster` itself, once per call that changed something. **Saves:** the `roster` section (§6.3);
  `reset()` makes every recruit unknown; `GameState.reset()` calls it. Debug builds log `[roster] …`, each
  loyalty change with its rows, tag and source.
- **`Factions`** (M11; `systems/factions/faction_manager.gd`; M11 plan F2–F5, F10): §10.1 "As built (M11)".
  After `NightCycle`, before `SaveManager`. It holds the `PoliticsState` and the night's queue, and runs the
  pure rules. Its dependencies (`content`, `headquarters`, `game_state`) are set by tests, otherwise taken
  once in `_ready()` (the content file and the autoloads by path). **Reads for release UI** (words or
  closed-list ids, never numbers, Q-51): `family_name`, `intel_tier`, `intel_tiers`, `assessment`,
  `standing`, `reputation_level`, `civilian_harm_band`, `crises`, `head_state`, `figure_state`. **Raw
  values** (`attribute`, `relation`, `reputation_value`, `civilian_harm`, `state`, `queued`) are for the
  debug menu, tests and the balance run. **Changes:** `queue_consequence(id, source)` (the story path),
  `run_dawn(night)` (dawn only, §8.3), and `apply_effects`, `debug_*` (the debug menu and tests). Signal
  `changed` on `Factions` itself. **Saves:** the `factions` section (§6.3); `reset()` returns to a new
  game's world with nothing queued; `GameState.reset()` calls it. Debug builds log `[factions] …`.
- **`SaveManager`** (M6; `core/autoload/save_manager.gd`, helpers in `core/save/`): §6. After `GameState`,
  `Quests`, `Vitals` [removed in M14], `Headquarters`, `Roster`, `NightCycle` and `Factions`, whose `load_save_data` it calls, and before
  `SceneRouter`, which it drives on a load. **M8:** `get_last_checkpoint()` (§6.2).
- **`SceneRouter`:** §4.2. M6 added the `on_faded` callback to `go_to` (§6.3).
- **`Audio`** (M12; `systems/audio/audio_manager.gd`; M12 plan G1, G5): plays ids from `AudioContent` and knows
  nothing about gameplay; **what plays when is the `AudioDirector`'s** (a node in `Main`, "Audio (M12)").
  - **Calls:** `play_music(id, fast)`, `stop_music(fast)`, `current_music()`; `set_ambience(ids)`,
    `current_ambience()`; `play_sfx(id, position)`; `set_ducked(bool)`; `set_volume(bus, value)`,
    `get_volume`, `set_muted`, `is_muted`; `load_settings()`, `save_settings()`, `settings_problem()`.
  - **Signals** on `Audio` itself: `music_changed(id)`, `music_finished(id)` (a track that doesn't loop
    ended), `ambience_changed(ids)`, `sfx_played(id)` (only for sounds that started), `settings_changed`.
  - **Read-only hooks** for tests and QA (the dummy audio driver makes no sound, so the node's own state is
    what is checked): `music_track_now()`, `music_volume_now()`, `is_music_fading()`, `ambience_level(id)`,
    `ambience_player(id)`, `duck_db_now()`, `active_voices(id)`, `sfx_voice_players(id)`, `problems()`.
  - **Time moves only through `advance(delta)`**, called from `_process`; tests turn processing off and step
    it. An unknown id plays nothing and is reported once (`problems()`).
  - `content` is injectable (tests); otherwise loaded from `AudioContent.PATH` in `_ready()`.
  - **Saves nothing.** Its settings are a separate per-machine file (§6.6).
- **`DialogueManager`:** the addon's runner (§8.1). Dialogue files never reach it or any other autoload:
  `DialogueSession` restricts the runner to the bridge (§8.1 "As built").

**Godot gotcha:** an autoload's name is a global identifier. Its script must **not** declare a
`class_name` with the same name, or the project fails to load. Scripts above have no `class_name`.

### How this maps to the module list in the brief

| Brief's module | Where it lives | Note |
|---|---|---|
| PlayerController | `actors/player/` scene and scripts | A scene, not an autoload |
| CharacterInteraction | `Interactable` component | |
| DialogueManager | The Dialogue Manager addon (the runner) behind `systems/dialogue/` (session and bridge) | §8.1; adopted in M5 |
| QuestManager | `Quests` autoload | |
| InventoryManager | Part of `GameState` (items list) | Inventory is only evidence and key items, each held or not (GDD Q-20, decided for M7 and confirmed by the owner) |
| CombatManager | **Not needed.** Combat runs on components (`Health`, `Hitbox`, `Hurtbox`) | A global combat manager would couple every fight to one script. **Still true after M8:** fights run on the components; presentation follows `EventBus.hit_landed`; `Vitals` holds only Adrian's Blood |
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

### 8.1 Dialogue `[DECIDED]`: Dialogue Manager v4.1.0, adopted after the M5 spike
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

**As built (M5, extended in M7).** The list above is superseded by the bridge below: four methods in M5,
eight since M7. [SUPERSEDED by later milestones: 13 methods since M14 addendum 4 (`talks_with`, `talked_recently`;
§13, 2026-11-11).]
- **Decision:** option A, **Dialogue Manager v4.1.0** (Nathan Hoad, MIT, "for Godot 4.7", released
  2026-09-04), installed in `addons/dialogue_manager/` (189 files). The spike judged it against all
  eleven criteria (this section's five and §8.4.4's six); all pass on the TDD's wording, with two known
  issues under criterion 6 (§8.4.4). The full spike record is `.claude/plans/m5-dialogue-spike.md`.
- **Why adopt:** writing volume is the largest content cost (GDD §16.2, risk 5); plain-text dialogue is
  far quicker to write, review and diff than nested `.tres`; every functional and safety criterion
  passes; both problems are exit-time leak reports with a confirmed cause, one fixed upstream and worked
  around here. The in-house runner (option C) would have cost the most writing time to remove log noise.
  - **Verified install:** from the release's source archive, SHA-256
    `48cdc626e01a91dce21bfc905900edf634ba3b93d979663565bbb4388d5afd1a`, checked again before copying;
    the installed folder is identical to the archive. v4.2.0 was two days old at the spike, so it was not
    used.
  - **`project.godot`** gained only the `DialogueManager` autoload (after `SceneRouter`), the plugin in
    `[editor_plugins]`, and `[dialogue_manager] editor/translations/UPDATE_TRANSLATION_TEMPLATES_AUTOMATICALLY=false`.
    Without that last key, the first `--import` added a translation-template key to `project.godot`.
- **Never use the addon's self-update** (its update button or download panel). It downloads the latest
  release over `addons/dialogue_manager/`, bypassing the pinned, verified version. Upgrades go through a
  new spike and a verified archive.
- **Its editor update check is on by default, per machine.** While on, the editor sends one GET to the
  GitHub releases API when the plugin's main view loads, then every 12 hours. There is no project
  setting. Turn it off on each machine, with the editor closed: set `"check_for_updates":false` in
  `%APPDATA%\Godot\app_userdata\Blood & Sovereignty\dialogue_manager_user_config.json` (the addon creates
  the file the first time the editor or `--import` loads the plugin). All the addon's network, process
  and browser code is editor-only; none is in the runtime runner.
- **Re-spike at v4.2.x** once it has matured (at least two weeks old). Check whether the import-time leak
  noise (known issue a) is gone, and remove `DialogueSession._unlink()` (known issue b) on upgrade (§8.4.4,
  criterion 6). The evaluation was planned here and in §8.4.4 before M5; adoption is contained behind the
  `StoryBridge` (four methods in M5, eight since M7; 13 since M14 addendum 4), so a change of runner means re-authoring text, not logic. Owner, at M5
  acceptance: keep the dependency; don't remove or replace it as part of closing M5.

| Part | File | Does |
|---|---|---|
| `StoryBridge` | `systems/dialogue/story_bridge.gd` | The only object dialogue may call, named **`story`** in dialogue files. **Eight methods** (`StoryBridge.METHODS`): M5's `has_flag(id)`, `attitude_is(character, attitude)`, `has_choice(tag)`, `apply(consequence_id)`, and (**M7**) `has_item(id)` (`ITEM_HELD`), `quest_status_is(quest, status)` (`QUEST_STATUS_IN` with one value; a quest never started is `inactive`), `quest_approach_is(quest, approach)` and `quest_outcome_is(quest, outcome)` (never true while none is recorded). Reads go to `GameState` and `Quests`; the one write, `apply`, goes through `GameState`. Holds no state. One per conversation, carrying the source id for `apply` |
| `DialogueSession` | `systems/dialogue/dialogue_session.gd` | One conversation: `start(dialogue, start, character_id)`, `advance()`, `choose(index)`, `is_finished()`; all awaitable. Passes the bridge in the runner's `extra_game_states` as `{"story": bridge}`, and installs the runner's member-access filter, which allows only the bridge's methods (`StoryBridge.METHODS`). Lists only allowed responses (hidden, not greyed out). Resolves speaker ids to names (through `tr()`) and portraits from the character registry. Ends the conversation, with an error, if every response at a choice is hidden. Headless-safe |
| `DialogueStep`, `DialogueResponseView` | `systems/dialogue/` | What the UI sees: speaker id, name, portrait, text, responses (text and `approach`), `is_end`. The UI never touches the runner |
| `DialogueBox` | `ui/dialogue/dialogue_box.gd`, `.tscn` | §9 "Dialogue box" |
| Demo content | `content/dialogue/demo_yard.dialogue` | The M5 test conversation (M5 plan §3, D13): demo ids, not canon |

**Dialogue file rules** (enforced by the lint, §8.4.5):
- **Speakers are character ids** (`char_…`) from the character registry.
- **State only through `story`:** `story.has_flag("flag_…")`, `story.attitude_is("char_…", "<attitude>")`,
  `story.has_choice("<tag>")` and (M7) `story.has_item("item_…")`, `story.quest_status_is("quest_…",
  "<status>")`, `story.quest_approach_is("quest_…", "<approach>")`, `story.quest_outcome_is("quest_…",
  "<outcome>")` in conditions, and `do story.apply("csq_…")` as the only mutation. Quest progress changes
  only through consequences.
- **A response condition is `[if … /]`.** A plain `[if …]` is silently taken as response text, and the
  response stays allowed.
- **Every response carries exactly one approach tag,** `[#approach=<id>]`, from `diplomatic`,
  `intimidating`, `deceptive`, `investigative`, `empathetic`, `sarcastic` (GDD §8A.2). The approach is
  never shown to the player.
- **Every choice has at least one response with no condition,** so the player always has something to say.
- **Every id resolves** in its registry (§5.3): since M7 also items, quests, statuses, and the approach and
  outcome ids that quest declares (the dialogue lint and the quest content lint, §8.4.5).
- **Banned:** random lines (`%`), `[[a|b]]`, `roll_dice`, `using`, `import`, `set`, inline mutations,
  `{{…}}`, inline `[if]` text, `while`, `match`, and any id or consequence that records consent (Q-10,
  Q-53).
- **After editing a dialogue file, run `--import`.** The game and the tests load the importer's compiled
  copy in `.godot/imported/`; without a re-import they silently run the old text.
  `test_imported_dialogue_matches_its_source` fails when the copy is stale. A file with compile errors
  still "imports" with exit 0 (the importer prints `N errors found` and saves nothing); the lint reports
  compile errors.

### 8.2 Quests `[PROPOSED]`
- A quest is a `QuestData` with a list of objectives. Status: `inactive → active → completed | failed`.
- Objectives are completed by **explicit calls** (from dialogue, triggers or operation results) or by
  `EventBus.objective_event(id)`. No generic condition language. If a quest needs special logic, it gets
  a small script. (Quests may reuse the closed `ConditionData` set from §5.1 for availability checks.)
- The journal UI reads `Quests` state and `QuestData` text. Nothing more.
- Approaches, convergence, failure and recorded outcomes extend this model in §8.4.

**As built (M7)** (`systems/quests/`; M7 plan D1, D2; the data is §5.1, the save section §6.3):
- **Objectives are completed only by `COMPLETE_OBJECTIVE` story effects,** applied through
  `GameState.apply_consequence` (from dialogue, an `Inspectable` or a quest's own follow-ups). There is no
  `EventBus.objective_event` and no per-quest script: everything goes through the closed effect list.
- **The parts:**
  - `QuestBook` (`RefCounted`, no nodes): every quest's plain state (`QuestProgress`: status, completed
    objectives as a set, recorded approach and outcome) plus the rules that change it. A quest with no
    entry is inactive. Completions and failures **queue** their consequences
    (`take_pending_consequences()`); applying them is the caller's job, so the book never needs
    `GameState`. A rule broken (an unknown quest or objective, a quest that isn't active) is reported with
    `push_error` and changes nothing. `get_revision()` moves on every real change.
  - `QuestRules` (pure, static): `required_objectives(quest, approach)`, `is_complete(quest, progress)`,
    `available_approaches(quest, view)`, `should_fail(quest, view)`, `declares_approaches(quest)`.
  - `QuestSaveSection`: writes, validates and reads the `quests` section (§6.3).
  - The `Quests` autoload (§7) owns one book.
- **The rules** (M7 plan D2, with the lead's as-built decisions):
  - **Start** (`START_QUEST`): starts an inactive quest only if its `start_conditions` hold (read at that
    moment, so the effects before it in the same bundle count). Unmet conditions: a warning, no change.
    **Starting a quest that has already started (active, completed or failed) is a silent no-op** (lead,
    M7): inspectables re-apply their consequence on every use. Debug builds print a line.
  - **Objectives** (`COMPLETE_OBJECTIVE`): only an objective the quest declares, only while it is active;
    completing one twice changes nothing. Each new objective checks for completion.
  - **Completion:** an active quest completes when every **required** objective is done: each
    non-optional objective that belongs to no approach (always including the convergence objective), plus
    the non-optional objectives of the **recorded** approach. **A quest that declares approaches also needs
    an approach recorded** (lead, M7): if its last required objective comes first, it stays active, and
    `RECORD_APPROACH` then completes it; otherwise an approach's consequence could be skipped silently. A
    quest with no approaches needs only its objectives. On completion it queues the recorded approach's
    `consequence`, then `on_complete`.
  - **Approaches** (`RECORD_APPROACH`): only a declared approach, only while active; it may replace an
    earlier one (the player may switch), so only the final approach's consequence is applied, at
    completion. It doesn't check the approach's `available_if` (review, accepted): the dialogue conditions
    that offer the recording response are the gate, and `Quests.available_approaches()` is for UI. In the
    demo, dialogue records the approach at the convergence beat, so a switch midway is reachable only
    through the debug menu (QA).
  - **Outcomes** (`RECORD_OUTCOME`): only one of the quest's declared `outcomes`, on a quest that has
    started (active, completed or failed); recording another replaces it.
  - **Failure** (`FAIL_QUEST`, or any `fail_conditions` holding after a change made through
    `apply_consequence` or `apply_effects`): only an active quest; it queues `on_fail`. **Completed and
    failed are final.** Fail conditions are not re-checked after the direct setters (debug menu, save
    loader) or a load (review, accepted).
  - **Recovery** is authored content (GDD §8A.4 "always reachable"): an `on_fail` that starts a follow-up
    quest or makes an approach available. There is no reset. Q-21 (fail-forward) was decided by the owner
    on 2026-11-02 (GDD §8.4): failures lead to authored consequences, never a hidden random failure; M9
    applies it to operations.
- **Author's order:** record the approach before, or in the same bundle as, the convergence objective, so
  the quest completes at convergence and not at some later, unrelated moment. Follow-ups run only after
  every effect of the bundle, so an outcome recorded in the same bundle is in place before `on_complete`
  runs (the demo's convergence bundles record the outcome, then complete the convergence objective).
- **The journal** (§9 "Journal") reads `Quests` and `QuestData` text only, as planned.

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

**As built (M9)** (`systems/operations/`; M9 plan D1–D17 and the review decisions in §13). The sunlight
rule (Q-09) is the dawn deadline; no damage, death or game over comes from it, and there is no calendar
(Q-18): only `GameState.night` advances.
- **Phases** (`NightPhase`): `dusk` at the HQ (plan, build, save), `night` in Gravenholm, `dawn` (only while
  the night resolves; never saved). **A new game starts in the opening night:** phase night, night 0, the
  clock stopped, exactly where M4–M8 start. It has no deadline because it had no dusk; it ends when Adrian
  sleeps at the HQ.
- **The night clock** (`NightClock`, pure): `NIGHT_SECONDS` 480 of unpaused play, first light at
  `FIRST_LIGHT_SECONDS` 90 left (sent once per night). It runs only in a night that began at a dusk, and is
  **held** while the tree is paused, a dialogue, menu or inspect notice is open, the router is transitioning,
  or Adrian is dead (`player_died` until `player_respawned`; Health back above 0 without a respawn also
  releases it). Saved as whole seconds left.
  **M13 (plan H2, D2): `NIGHT_SECONDS` 960, `FIRST_LIGHT_SECONDS` 120**, up from 480 and 90: the night is
  960 seconds (16 minutes) of counted play: the clock starts when Adrian leaves the HQ at dusk and counts
  only while it is not held (held while the game is paused, a dialogue, menu or inspect notice is open, a
  transition is running, or Adrian is dead; it is not held merely by being in the HQ at night). **First light
  comes when 120 seconds remain**, i.e. after 840 counted seconds (14 minutes), not 120 seconds in. At 0 the
  night ends: dawn in place at the HQ, otherwise the forced retreat. `[PROPOSED]`
  tuning, reviewed at M14: a first run of the slice needs 10–15 minutes of free play. The M9 and M12 tests
  read the constants; the debug menu's "just before first light" is `FIRST_LIGHT_SECONDS + 5` (125 s). Saves
  clamp the clock on load (§6.3).
- **Beginning and ending the night:** leaving the HQ at dusk (`SceneRouter.location_changed`) begins it:
  phase night, the clock full and running, and the planned operation's `start_consequence` applied.
  Entering the HQ at night doesn't end it; sleeping at its bed (`HqBed`, verb "Sleep", night only;
  `end_night()`) does. Playable operations are reached on foot: the board names the place, and nothing
  sends Adrian there (the "choosing one sends Adrian" above is not built).
- **The forced retreat:** the clock reaching 0 at the HQ runs dawn in place. Elsewhere, `NightCycle` waits
  for a free router and a living Adrian, travels to `HQ_LOCATION` (`loc_demo_hq`) / `HQ_SPAWN` (`rest`),
  and runs dawn when that transition has finished. A refused or abandoned trip is tried again. A death on
  the way waits for the respawn, then retreats again (or dawns in place if he respawned at the HQ). After
  `MAX_RETREAT_ATTEMPTS` (3) failed trips, dawn runs where he stands, and the next door he uses begins the
  following night (an accepted limitation, practically unreachable).
- **The plan:** at dusk, at most one playable operation (T1–T4) and one assignment (T5), each optional and
  changeable until Adrian leaves (`plan`, `clear_plan`). **The board offers** an operation whose
  requirements hold and none of whose failure conditions hold, and which is repeatable or hasn't succeeded
  yet: a partial result or a plain failure keeps a one-off operation available (fail forward, Q-21).
- **Dawn's order** (`run_dawn`): step 1 resolves the assignment, step 2 the playable operation
  (`DawnResolution`, pure, both from one `WorldView` taken before anything applies); steps 3–6 (attribution,
  family turn, recovery, reputation) come with M11; step 7 applies each outcome (the `Headquarters` changes,
  then its `consequence` through `GameState.apply_consequence`), records each result with the night, and
  builds the `DawnReport`. Then the night advances, dusk begins (clock stopped and full, plan cleared), the
  autosave is written at `loc_demo_hq` / `rest`, and `dawn_reported` is sent. `Respawn` follows it: dawn is
  a checkpoint, so Adrian's Health is full.
- **`OperationResolver`** (pure, static, **no randomness**, Q-21): `resolve_playable(succeeded, failed,
  progressed)`: failure wins, then success, then progress (partial), else failure. `resolve_assignment(
  difficulty, rating, loyalty_band, intel)`: score = rating + intel + the band's modifier (wavering −1,
  steady 0, devoted +1); at least `difficulty` succeeds, one short is partial, lower fails. The board shows
  each assignment's expected result in words before the player commits (`expectation(id)`).
- **The assignee** is a stand-in until the Roster (M10): "your contacts", `DEMO_ASSIGNEE_RATING` 2, band
  steady. Not a character or a recruit. **Since M10** (below) it is one choice of several.
- **Demo content** (non-canon): `op_demo_broken_seal` (T1, the street: starts the M7 quest; success when it
  is completed, failure when it fails, partial with a clue held, which pays nothing so it can recur),
  `op_demo_quiet_guard` (T2 eliminate, the corridor: success once `flag_demo_guard_taken_down` is set, by
  feeding on the guard or defeating it in combat), and three repeatable assignments of difficulty 2, 3 and 4
  (`op_demo_watch_quay`, `op_demo_restock_reserve`, `op_demo_copy_ledger`), so the assignee reaches success,
  partial and failure, one step better with the Map room (`facility_map_room`, cost 40, +1 intel; built
  at dusk only). The content lint is
  `tests/m9/content_operation_lint_test.gd`.
- **Accepted limitation:** `night_cycle.gd` is about 430 lines (about 280 of code); the forced retreat's
  state machine could become its own class.

**As built (M10)** (M10 plan E8, E9):
- **The assignee:** the plan gains `assignee` (saved since version 5): "" for "your contacts", still
  available, or one recruit the Roster lists as assignable (`recruited` or `active`; never transitioning).
  `plan_assignee(id)` works only at dusk. The resolver uses the recruit's `rating` and loyalty band
  (`DawnResolution.assignee`), and the board's expectation (`expectation_with`) uses the same. **A planned
  assignee who can no longer go is cleared at once** (on `Roster.changed`), so the board and the
  expectation agree; one loaded from a save who can't go at dawn is replaced by the contacts, and the dawn
  report says so.
- **Dawn's order:** steps 1, 2 and 7 as in M9, then **the roster step**, `Roster.run_dawn()`: transition
  nights count down (a recruit whose last night ends becomes `active`), then defectors are checked for
  betrayal (§10 "As built (M10)"), then the betrayal warnings for the next dawn are set. Its lines (names,
  never numbers) join the report's `roster_lines`, after the fallback line. Then the night advances, the
  plan (assignee included) is cleared and the autosave is written, as before.
- **Accepted limitation:** `night_cycle.gd` is now about 520 lines.

**As built (M11)** (M11 plan F4, F5). Dawn's work moved out of `NightCycle.run_dawn` into **`DawnProcessor`**
(`systems/operations/dawn_processor.gd`, `RefCounted`), which gets every manager it uses passed in:
`Headquarters`, `Roster`, `Factions`, `GameState`, the operation registry and the autosave call. `NightCycle`
keeps the phase, the clock, the plan and the records, builds one per dawn and calls `resolve()`, then its own
night advance, then `autosave()`. **Dawn's order:**
- **1–2.** The assignment, then the playable operation, both resolved from one `WorldView` taken before
  anything applies. Then each outcome, in that order: its `Headquarters` changes, then its consequence through
  `GameState`, which queues the bundle's political parts with `Factions`. **M9's step 7 work moves here,**
  before the politics, so an outcome's political effects apply at the same dawn.
- **2b.** `Factions.run_dawn`: the queue, oldest first; each bundle's effects, then its harm.
- **3.** Attribution: attacks recorded on an **earlier** night are investigated (GDD §12.4.4).
- **4.** The family turn (GDD §12.4.5).
- **5.** Recovery, then crises.
- **6.** The Civilian Harm band (a rise records `civilian_harm_rose`), then rumours. Reputation levels need no
  step of their own: they are read from the values. Then `Factions` applies the fired events' story
  consequences and records the choice tags through `GameState`, so a harm band rise reaches recruit loyalty
  before 6b.
- **6b.** The roster's dawn (M10: transitions, then betrayal).
- **7.** The report: `DawnReport.political_lines` (attribution, events, recovery and crises, the harm band, a
  rumour; words only) sit between the operations and the roster lines. Then `NightCycle` advances the night,
  begins dusk, clears the plan, autosaves and sends `dawn_reported`.

Without `Factions` (some unit tests) 2b–6 are skipped. The queue is cleared before step 6's consequences
apply, so anything they queue waits for the next dawn (the lint keeps political parts out of events'
consequences). `dawn_order_test.gd` pins the order.
- **Accepted limitation (the M10 debt, carried forward):** `night_cycle.gd` is still about 508 lines, over the
  ~300 guideline, after dawn's work left it.

### 8.4 Player-driven dialogue and quests `[PROPOSED]`; the dialogue foundation built in M5
**The requirement** is GDD §8A (B-1 to B-10), established by the owner on 2026-11-01. This section is the
architecture for it. M5 built the dialogue foundation, M7 the quest and item parts and M10 the recruit parts (below); the
political parts are still proposed.
- **What it extends:** §5.1 (data), §6 (saves), §8.1–8.3 (dialogue, quests, operations) and §10.1 (the
  pure rules).
- **What it adds:** **no new autoload** beyond those already planned in §7 (`Quests` arrived in M7 as
  planned), and no new dependency beyond the dialogue addon adopted in §8.1.

**What is built (M5, M7), and where each deferred piece goes** (M5 plan D2, D3; M7 plan D1–D5):

| Part | Built in M5 | Built in M7 | Still deferred, and to where |
|---|---|---|---|
| Conditions | Flag set, a named NPC's attitude, a choice tag recorded (§5.1 "As built") | Item held (Q-20); a quest's status, approach or outcome (`Quests`) | Recruit state and loyalty band → **M10, built** (`RECRUIT_STATE_IN`, `LOYALTY_BAND_IN`). Intelligence tier on a family → **M11, built** (`INTEL_TIER_IN`; approved by the owner, 2026-11-03). Seraphina's relationship state → designed in M10 (§10), built in M16 |
| Story effects | Set or clear a flag, set an attitude, record a choice tag | Give or take an item (Q-20); quest: start, complete an objective, record the approach or outcome, fail | Recruit-state effects → **M10, built** (`SET_RECRUIT_STATE`: met, candidate, refused). Money effects stay excluded (Q-53) |
| `ConsequenceData` | `id` and `story_effects` | Unchanged; shared by quests through `csq_…` ids (D4) | `political_effects`, `reputation_tags` and `civilian_harm` → **M11, built** as `political_effects` and `harm`, queued for dawn; no `reputation_tags` (reputation is an effect) |
| Pure rules | `WorldView`, `ConditionEvaluator`, `ConsequenceApplier` (`core/state/`) | `QuestRules`, `ConsequenceRunner`; `WorldView` reads items and quests; the applier sends quest effects to the `QuestBook` | `ConsequenceApplier` returning political effects for the night's queue → **M11, built differently:** `ConsequenceRunner` queues each bundle with `Factions` through the `StoryContext` (§8.4.3 "As built (M11)"); choice tags reach `LoyaltyRules` through `GameState.choice_recorded` (**M10, built**); Seraphina's record → M16 |
| State (§8.4.2) | Flags, items, attitudes, the choice record and the night in `GameState`, with the save section | Quest state in `Quests`, with the `quests` save section (version 2, §6.4) | Recruit state and consent → **M10, built** (`roster`, version 5); political state → **M11, built** (`factions`, version 6) |
| Dialogue | Dialogue Manager behind `StoryBridge` and `DialogueSession`; the dialogue box; responses with approaches; hidden unavailable responses; the lint | Four more bridge methods (§8.1); evidence unlocks responses through `has_item` | **The evidence cue** for options unlocked by evidence (GDD §8A.2 "may"): not built; not needed for M7's "Done when" |
| Quest data | Nothing | `QuestData`, `ObjectiveData`, `ApproachData`, `QuestRegistry`, `QuestStatus`; `ItemData`, `ItemRegistry` (§5.1, §5.3) | `ItemData.icon` (item art), `ItemData.leverage_against` (not built in M11: leverage on a key figure is `COMPROMISE_FIGURE`) |

Reason for the split: each type arrives with the system that owns its state, so it can be tested for
real; nothing in M5 could set quest, recruit or intelligence state, and nothing before M7 could set quest
or item state through content.

**Goals** (B-9):
- data-driven, with reusable conditions and consequences;
- persistent through the existing checkpoint saves;
- deterministic;
- testable with GdUnit4;
- small.

#### 8.4.1 Data model

| Class | Key fields | Notes |
|---|---|---|
| `ConditionData` (existing, §5.1) | **New types, approved under Q-53:**<br>• a named NPC's attitude<br>• recruit state or loyalty band<br>• a quest's status, approach or outcome<br>• a choice tag recorded<br>• intelligence tier on a family<br>• has item (**available since M7:** Q-20 decided; `ITEM_HELD`)<br><br>**Deferred:** Seraphina's relationship state (until her M10 state design) | Still a closed list, still not a scripting language. Conditions may read internal values; text never shows them (Q-51) |
| `StoryEffectData` (new, closed list, Q-53) | One of:<br>• set or clear a story flag<br>• set a named NPC's attitude<br>• record a choice tag<br>• quest: start, complete an objective, record the approach or outcome, fail<br>• recruit state: met, candidate, refused (under the existing recruitment rules)<br>• give or take an item (**available since M7:** Q-20 decided; `GIVE_ITEM`, `TAKE_ITEM`)<br><br>**Excluded:** change money (for now); any informed-consent effect | Applied immediately to `GameState`, `Quests` and `Roster`. **Informed consent is never a consequence:** only the recruitment flow records it, after the candidate's explicit consent (Q-10, Q-53) |
| `ConsequenceData` (new) | `id` (`csq_…`); `story_effects: Array[StoryEffectData]`; `political_effects: Array[EffectData]`; `reputation_tags`; `civilian_harm` (the same authored shape as in `OutcomeData`) | **One reusable bundle**, shared by dialogue responses, quest approaches and operation outcomes. `OutcomeData` keeps `result`, `exposure` and `attribution`, and holds a `ConsequenceData` instead of its own effect list |
| `QuestData` (extended, §5.1) | `start_conditions`; `objectives`; `approaches: Array[ApproachData]`; `convergence_objective`; `on_complete` and `on_fail: ConsequenceData` (**as built: `csq_…` ids**, M7 plan D4); `fail_conditions` | Template fields 3, 5, 8, 14 and 15 become data. The narrative fields stay in the design note. **Built in M7** with `outcomes`, `title`, `summary` and `main_story` too (§5.1 "As built (M7)") |
| `ApproachData` (new) | `id` (for example `&"bribe"`); `verb` (Talk, Sneak, Investigate, Fight); `available_if: Array[ConditionData]`; `objectives: Array[StringName]`; `consequence` (as built: a `csq_…` id) | At least one approach in every main-story quest has no conditions (the quest lint checks it). **Built in M7** |
| Dialogue content | Conversation → nodes (speaker id, lines) → responses (text, `approach`, conditions, consequence id, next node) | The file format depends on the runner (§8.4.4) |

- **As built (M10):** the recruit condition and effect types above are built (§5.1 "As built (M10)").
  `SET_RECRUIT_STATE` goes to `Roster.set_state_from_story()` under the recruitment rules: unknown → met,
  candidate or refused; met → candidate or refused; candidate → refused; refused → candidate (persuaded
  later, by authored story); never backwards, and nothing once recruited. Anything else is reported and
  skipped. The bridge gained `recruit_state_is(recruit, state)` and `loyalty_band_is(recruit, band)` (bands
  only, false for a recruit never met): nine reads and `apply()`. **No effect type or bridge method reaches
  recruiting, consent or turning**; `tests/m10/vocab_consent_guard_test.gd` proves it by name (§10 "As
  built (M10)").
- **As built (M11):** the intelligence-tier condition (`INTEL_TIER_IN`, §5.1 "As built (M11)"; awaiting the
  owner's review, 2026-11-03) and the
  bridge's `intel_tier_is(family, tier)`: ten reads and `apply()`. It is the only political state dialogue
  reads (Q-53). **A reputation level is not a dialogue condition:** GDD §8A.2 lists it as an unlock source,
  but Q-53 approved none, and M11 built none. Political effects and harm in a response's consequence are
  queued and change nothing until dawn.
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
| Recruit state, loyalty, informed consent, a failed turning, transition nights, the betrayal warning | `Roster` (**built in M10**) | `roster` (version 5) |
| Seraphina's relationship state and violation record | Its own small state (§10, designed in M10, built in M16) | Its own section, with a version bump, in M16 |
| Political state | `Factions` (**built in M11**) | `factions` (version 6) |

Additions to the §6.2 format. `attitudes` and `choices` went into version 1 (M5, M6); the `quests`
section arrived in M7 as **version 2**, with the first real migration (§6.3, §6.4). As built,
`objectives` is a **sorted list** of the completed objective ids (the plan first showed a dictionary of
booleans), and only quests that aren't inactive are written:

```json
"game_state": { "attitudes": { "char_ex_dockworker": "fearful" },
                "choices": [ { "tag": "threatened_innocent", "source": "quest_ex_draven_warehouse", "night": 9 } ] },
"quests": { "quest_ex_draven_warehouse": { "status": "completed", "objectives": [ "obj_ex_find_shipment_record" ],
                                           "approach": "sneak", "outcome": "frightened_witness" } }
```

**As built (M7):** flags, items and attitudes live in `GameState`'s `StoryState`; quest status, completed
objectives, approach and outcome in the `Quests` autoload's `QuestBook` (§7, §8.2). Money is not built
(M9). The quest book's queue of pending follow-ups is never saved: it is emptied within the change that
filled it (§8.4.3).

**Queued political effects never need saving:**
- Saves happen only at checkpoints (§6.2).
- Dawn applies the night's queue (§8.3, step 2) before the autosave, so a dusk save always has an empty
  queue.
- A chapter-start checkpoint applies the queue the same way. Where no dawn runs yet (the prologue, early
  Act I), that checkpoint applies it. This needs confirming when M15 is planned.

**As built (M11): the queue is saved after all** (the `factions` section's `queue`, §6.2). A consequence
applied at dusk (a conversation at the HQ) or during the night waits for the next dawn, and a save can come
between: a save point at dusk, or the study's save point at night (M9 plan D17). Dropping the queue would
lose those effects, so it is saved as consequence ids, resolved again at dawn. The chapter-start question
above still stands for M15.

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
  tie-break (§10.1). **As built (M11): there is no seed;** the tie-break is deterministic (§10.1).
- **Logging:** debug builds log every consequence with its source id, as they do for loyalty and
  politics.

**As built (M5):** `WorldView`, `ConditionEvaluator` and `ConsequenceApplier` are static, pure classes in
`core/state/`, not `systems/factions/` (§10.1 places `ConditionEvaluator` there; it lives with the state
it reads; the political types are added to it in M11). `WorldView` is built from `GameState` only, and
tests build one with `WorldView.of(…)`. `ConsequenceApplier.apply(consequence, state, source)` returns
nothing until M11.

**Difference from the first bullet above:** dialogue does not ask `ConditionEvaluator`. The runner
evaluates a file's conditions itself, and the bridge's three queries read `GameState` directly
(`has_flag`, `get_attitude`, `has_choice`). They mean the same as `FLAG_SET`, `ATTITUDE_IN` with one
value, and `CHOICE_RECORDED`. `ConditionEvaluator` serves `PresenceCondition` and, later, quests and
events. Consequences do go through `ConsequenceApplier`, by way of `GameState.apply_consequence`.

**As built (M7)** (M7 plan D1, D3):
- **The bridge's four M7 queries** read `GameState.has_item` and `Quests` directly too, and mean the same
  as `ITEM_HELD`, and `QUEST_STATUS_IN`, `QUEST_APPROACH_IN` and `QUEST_OUTCOME_IN` with one value.
  `ConditionEvaluator` now also serves quests (start, availability and fail conditions).
- **`WorldView`** holds copies of flags, attitudes, choice tags, **held items** and **every quest that
  isn't inactive** (status, approach, outcome). New reads: `has_item(id)`, `quest_status(id)` (`inactive`
  for a quest never started or unknown), `quest_approach(id)` and `quest_outcome(id)` (`&""` when none).
  - `WorldView.from_state(state, quests: QuestBook = null)`: with no book, every quest reads as inactive.
  - **`WorldView.of(flags, attitudes, choice_tags, items := [], quests := {})`** for tests: `quests` maps a
    quest id to `{"status", "approach", "outcome"}`, each optional (a missing status reads as inactive).
    The first three arguments are M5's, so M5 tests are unchanged.
- **`ConditionEvaluator`** gains the four types (§5.1 "As built (M7)") and `any_met(conditions, view)`
  (an empty list is not met).
- **`ConsequenceApplier.apply(consequence, state, source, book: QuestBook = null)`** and
  `apply_effects(effects, label, state, source, book)`: story and item effects go to the `StoryState`,
  quest effects to the `QuestBook`, which queues any follow-ups. `START_QUEST` builds its view at that
  moment, so the effects before it in the same bundle count. Without a book, quest effects are reported
  and skipped.
- **`ConsequenceRunner`** (`core/state/consequence_runner.gd`, new, pure) is the order `GameState` applies
  every change in (`run_consequence`, `run_effects`):
  1. **the effects,** in order, through `ConsequenceApplier`;
  2. **the follow-ups** the book queued (a completed quest's approach `consequence`, then its
     `on_complete`; a failed quest's `on_fail`), oldest first, each looked up in the consequence registry
     and applied with the source the book gave it (`<quest_id>/approach`, `/completed` or `/failed`). What
     they queue in turn is the next round;
  3. **when nothing is queued, a fail pass:** every active quest's `fail_conditions` against a **fresh**
     `WorldView` of the state as it is now. A quest that fails queues its `on_fail`, which runs as in
     step 2. **Whenever a pass failed anything,** with or without an `on_fail`, another pass follows with a
     new view, so a quest whose fail condition reads another quest's failure sees it. It stops when a pass
     changes nothing (code review W1, fixed: before, the check re-ran only after an `on_fail`, with one
     stale view; a three-quest failure cascade test pins it).
  - **Every chain ends,** because completed and failed are final: each quest makes at most one final
    transition, so no change can need more than 2 rounds per quest. **`ConsequenceRunner.round_limit(book)`
    = 2 × the quests in the registry + 2.** Reaching it is reported as a bug in the quest rules, not a content
    cycle, and whatever is still queued is dropped. (It replaced a fixed cap of 8 rounds, which could only
    cut legitimate chains short; a 12-quest chain test pins it.) An unknown follow-up id is reported and
    skipped.
  - **Signals once per manager:** the runner sends nothing. `GameState` compares revisions around the
    whole run and sends `GameState.changed` once if story state changed, and has `Quests` send `changed`
    once if quest state did (`Quests.notify_changed()`).
  - Debug builds print each follow-up as `[consequence] <id> from <source>`.
- **`QuestRules`** (§8.2 "As built") works out the required objectives, completion, the available
  approaches and failure. Convergence is the convergence objective being one of the required objectives
  on every path.

**As built (M11)** (M11 plan F5):
- **`StoryContext`** (`core/state/story_context.gd`, `RefCounted`) holds the managers a story change reaches
  besides the `StoryState` and the quest book: the `Roster` and `Factions`, either of which may be null.
  `GameState` builds one per change (`story_context()`) and passes it to `ConsequenceRunner`,
  `ConsequenceApplier` and `WorldView`; tests pass their own. **It replaces the scattered lookups**
  (`WorldView.find_roster()` and the runner's own): nothing on the story path searches the tree for a manager
  any more, which clears that M10 limitation (§10).
- **Political effects are queued, not returned:** `ConsequenceRunner` queues every bundle it runs (the one
  that started the change and each follow-up) with `Factions`, through `StoryContext.queue_political`, just
  before its story effects apply, so the queue keeps their order. `Factions` keeps only bundles with
  political effects or harm and applies them at the next dawn (§8.3); nothing political applies on the story
  path. A raw effect list (`apply_effects`) is not a bundle and queues nothing.
- **`WorldView`** also copies Adrian's intelligence tier on each family (limited when there is none). It
  copies no other political state.
- An `Inspectable`'s consequence may have no political effects or harm: they would stack on every use
  (`tests/m5/lead_inspectable_content_test.gd`).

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
6. **It works on Godot 4.7.2.**

**M5 spike results (Dialogue Manager v4.1.0, 2026-11-02).** All eleven criteria pass on this document's
wording. Evidence and logs: `.claude/plans/m5-dialogue-spike.md` (agent A2).

| Criterion | Result | How |
|---|---|---|
| §8.1-1 One conversation with a choice | Pass | Driven headless; `choose(i)` continues it |
| §8.1-2 A condition on a `GameState` flag | Pass | Through `story.has_flag`, in a line condition and a `[if … /]` response condition |
| §8.1-3 A mutation that sets a flag | Pass | `do story.apply("csq_…")` |
| §8.1-4 A portrait | Pass | Speakers are character ids; the session resolves name and portrait |
| §8.1-5 A custom box can drive it | Pass | No example balloon is used; our box and the tests drive the session |
| 1. Only a narrow bridge | Pass, with configuration | The bridge is passed per conversation. The default runner **can** call any autoload (`do GameState.set_flag(…)` worked), so the session installs `DialogueManager.validate_member_access`, allowing only the bridge's four methods; with it, the same call is refused and changes nothing |
| 2. A lint test | Pass | `tests/m5/dialogue_lint.gd` compiles each file with the addon's own compiler; all 23 planted violations in a fixture are reported |
| 3. No random line selection | Pass | The lint bans `%`, `[[a\|b]]` and `roll_dice`, the only users of the runner's RNG |
| 4. Headless, choosing by index | Pass | Every conversation test |
| 5. Each response carries its approach | Pass | `[#approach=…]` tags, read into `DialogueResponseView.approach` |
| 6. Works on Godot 4.7.2 | Pass, with **two known issues** (below) | Imports and runs; validator clean; game runs and test runs print no errors |

**Criterion 6, known issues** (both recorded in §13):
- **(a) Editor leak noise.** Every `--import` and every editor shutdown prints **4 `ERROR` lines and 1
  `WARNING`** about leaks at exit (RID allocations, ObjectDB instances, resources still in use, two
  PagedAllocator lines). The cause is the addon's editor code (static caches, and the plugin loading
  every global class for autocomplete). They are printed after the import has finished. It is known
  noise, like GdUnit4's "Remote Debugger" lines; game runs and test runs are clean. The project without
  the addon prints none. The risk: the lines can hide a real import error from a reader who skims.
- **(b) A run-time reference cycle in v4.1.0.** `get_line()` stores the resource inside its own line data,
  so every conversation logged "2 resources still in use at exit". Upstream issue #1334, fixed by PR #1303
  in v4.2.0. **Worked around** by `DialogueSession._unlink()`, which removes the key when a conversation
  closes. **Remove the workaround on upgrade.**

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
- **Branch reachability through the debug menu,** per act (Roadmap M15–M17).

**As built (M5):** `tests/m5/`, 138 cases after QA and the review fixes (counts below are at integration unless noted).
- **`state_conditions_test`** (12): table tests for `FLAG_SET`, `ATTITUDE_IN` and `CHOICE_RECORDED`, each
  passing and failing, with `negate`; types don't read each other's state; `all_met`; every invalid
  condition fails loudly and is never met; `WorldView` is a copy.
- **`state_effects_test`** (14): each of the four story effects, passing and invalid; effects apply in
  order; an invalid effect doesn't stop the others; the same consequence on the same state gives the same
  result; the authored consequence is never changed.
- **`state_game_state_test`** (18): every `GameState` accessor; `changed` sent once and only on a real
  change; loud failures; `apply_consequence`; `reset`; the save section's shape, a JSON round trip, and
  loading that skips bad entries and keeps the rest.
- **`state_registries_test`** (6): lookups and duplicate reporting for the three registry classes.
- **`dialogue_bridge_test`** (5): the four bridge methods, and the run-time filter allowing only them.
- **`dialogue_conversation_test`** (10): the demo scenario end to end, headless, choosing by index:
  three approaches without the letter and four with it; the two reassuring responses leave the same
  state; the threat leaves fear and records `threatened_innocent`; every path calls the Ferryman; the
  attitude changes the next line; speakers resolve; the same choices give the same conversation; every
  line is under 140 characters.
- **`dialogue_lint_test`** (7), with the lint itself in `tests/m5/dialogue_lint.gd`: every dialogue file
  passes; every consequence names registered ids; no registry lists an id twice;
  `test_imported_dialogue_matches_its_source` (the stale-import guard); the lint reports every planted
  violation in `fixtures/dialogue_lint_violations.dialogue.txt`.
- **`ui_dialogue_box_test`** (12): opening on the signal, the typewriter, completing then advancing,
  responses after the line, selection without wrapping, the opening press ignored, input never reaching
  the world, late session steps dropped, both signals always sent, and the box's rectangle never
  changing.
- **`world_*_test`** (26): `NpcHook` and `Npc` (the scene, the three-argument signal, warnings, the
  greybox size and colours, the player colliding with an NPC); `PresenceCondition` (hide, restore, live
  changes, waiting for the parent, leaving and re-entering the tree); `Inspectable` consequences (every
  use, the source id); the Interactor's dialogue block, and an absent NPC that can be talked to once it
  appears.
- `tests/m5/ui_capture.tscn` is a capture scene for screenshots of the box, not a test.

After the code review: the stale-import guard compares whole compiled lines; `dialogue_guard_test` runs a
fixture that calls `GameState` directly through a real `DialogueSession` and proves the run-time filter
refuses it (the session sets `ignore_missing_state_values`, so a refusal is a `push_error` in every build, not
a debug-only assert); the lint also catches tab-separated inline code, `[wait=<expression>]` and responses
over 80 characters; the determinism test varies the addon's random seed; `ui_dialogue_box_test` (16) covers
one step per stick push; `lead_inspectable_content_test` rejects inspectable consequences that record a
choice.
- **QA:** `qa_scenario_test` (11) proves M5's "Done when" in the real main scene with injected key events;
  `qa_npc_content_test` (8) lints NPC placement with the player's real collision mask, with a planted
  fixture (M5 plan §5). Deferred with their systems: `ConsequenceApplier` returning political effects and feeding `LoyaltyRules` (M11; M10 feeds it through `choice_recorded` instead); quest
path tests and the quest lint (M7, **built**: below); consent recorded only by the recruitment flow (M10, **built**: §10;
the M5 lint already rejects consent in dialogue and consequences).

**As built (M7):** `tests/m7/`, 25 suites and 233 test functions at the final verification (730 cases in
the whole suite). Fixtures in `tests/m7/fixtures/`: fixture quests and registries
(`quest_fixtures.gd`, `save_quest_fixture.gd`, `ui_quest_fixtures.gd`), fakes of `Quests` and of the effect
target, a fixture dialogue, and the three genuine M6 saves.
- **Table tests,** each type with cases that pass and cases that must not:
  - `integration_conditions_test`: `ITEM_HELD`, `QUEST_STATUS_IN`, `QUEST_APPROACH_IN`,
    `QUEST_OUTCOME_IN` (negated too; invalid ones fail loudly), `any_met`, and `WorldView`'s copies;
  - `integration_effects_test`: `GIVE_ITEM`, `TAKE_ITEM` and the five quest effects on a real `QuestBook`;
  - `quest_book_test`: every rule of §8.2 "As built", where a refused case must report exactly the expected
    warning or error and change neither the revision nor the save section.
- **The single entry point** (`integration_apply_test`): effects reach both managers; follow-ups run after
  the bundle in the book's order with its sources; the fail passes after every change, including a
  three-quest failure cascade; a 12-quest chain runs within `round_limit`; each manager's `changed` is sent
  once; without `Quests`, quest effects are reported and skipped. `integration_reset_test`:
  `GameState.reset()` resets quests too, and a load keeps the quests whichever order the sections apply in. `quest_manager_test` covers the autoload, `integration_presence_test` `PresenceCondition` on
  `Quests.changed`, and `integration_dialogue_test` the four new bridge methods in a real conversation.
- **Quest path tests,** one per approach (template field 17):
  - with fixture quests (`quest_path_test`): both approaches to the shared convergence objective, a switch
    of approach midway, and **failure followed by an authored recovery** (the demo quest has no failure
    path);
  - with the real content (`content_quest_talk_test`, `content_quest_investigate_test`): from a new game,
    the real inspectables' consequences and real `DialogueSession`s choosing by index; each asserts
    convergence, completion, the design note's field-10 state and the later line, which differs between the
    two. The Talk test also does a save-data round trip. `content_quest_edges_test` covers the edges (clues
    in any order, each response's conditions, both approaches prepared, repeated inspections after
    completion, the witness's Level 1 variants).
- **Content lint** (`content_quest_lint.gd`, run by `content_quest_lint_test` over the real registries,
  every location's `PresenceCondition`s and every dialogue file, then over planted problems): no duplicate
  quest, item, objective, approach or outcome ids, and quest, item and objective ids carry their prefix
  (`quest_`, `item_`, `obj_`); every item has a name and a description; every reference resolves (an
  approach's objectives, the convergence objective, verbs, `on_complete`, `on_fail`, approach
  consequences, and every condition and effect naming an item, quest, objective, approach or outcome,
  including bridge calls in dialogue); every main-story quest has a convergence objective (declared, not
  optional, in no approach) and an approach with no conditions; every item is given by some consequence
  and read by some condition or dialogue. The M5 dialogue lint (`tests/m5/dialogue_lint.gd`, its ids now in
  `dialogue_lint_ids.gd`) checks the new bridge methods' arity and ids.
- **`tests/m5/lead_inspectable_content_test`** now allows only **repeatable** effects in an inspectable's
  consequence: flags, attitudes, items and starting a quest. Recording a choice, completing an objective,
  recording an approach or outcome and failing a quest are refused. It also requires at least the three
  demo clue consequences, so a scan that misses one fails (code review).
- **Saves:** `quest_save_test` (the section's shape, a JSON round trip, bad sections refused, determinism),
  `save_quests_test` (every status survives a real save and load; a refused section refuses the load with
  nothing changed; every section checked before any is applied), `save_migration_1_to_2_test`,
  `save_genuine_m6_test` (§6.4). The M6 suites were updated for version 2.
- **Senses, journal and debug:** `senses_enhanced_test`, `senses_highlight_test` (the rim, its pulse and
  particles, and its hiding while a character covers the clue), `senses_reveal_test`, `ui_journal_test`,
  `ui_input_map_test`, `debug_quests_and_items_test` (template field 17: every approach and outcome
  reachable from the debug menu). `tests/m7/ui_capture.tscn` is a capture scene for screenshots, not a test.
- **QA** (real `main.tscn`, injected keys through `tests/m7/qa_driver_m7.gd`):
  - `qa_quest_scenario_test` (9): the start; Talk and Investigate start to finish; the Senses-only page
    hidden and untargetable while Senses is off; the evidence response only while both items are held; all
    four approach × outcome later lines; Senses off on a location change, refused in menus and dialogue,
    and the UI never dimmed (2,560 prompt pixels identical); the journal paused, in order, with no numbers;
    physical Tab opening and closing it from free play and after dialogue and menus; the debug quest
    controls; re-reading the letter after completion raises no warning or error and changes nothing;
  - `qa_migration_scenario_test` (4): the three genuine M6 saves in the real load menu (READY "Study" rows,
    loaded intact, bytes unchanged; after a save, version 2 with the originals byte-identical as `.bak`), and
    three hand-placed invalid version-2 files shown as "Damaged — can't be loaded" with `ERR_INVALID_DATA`
    and nothing changed;
  - **the M7 restart test** (`tests/m7/qa_restart/run_restart_test.py`): two real game processes. The first
    plays the quest to a mid-point, saves at the study and quits through the menu; a fresh one loads and
    checks 22 things, then finishes the quest and checks the later line;
  - captures: `tests/m7/qa_capture.tscn` (12 screenshots in `reports/m7/qa/screens/`) and
    `ui_capture.tscn`, with `RIM_CHECK` and `PIXEL_CHECK`;
  - 15 mutations in an isolated copy, 14 caught; the survivor (removing `release_focus()` in
    `DebugMenu.close()`) is equivalent, because `visible = false` already drops focus.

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
- **As built (M8):** the guard is **an enemy from the start, not an NPC** (layer `enemy`): it extends the
  enemy scene with the sight cone and the alert states, and fights as the enemy it already is ("Enemies and
  guards", below).
- NPC changes across the story are expressed with `PresenceCondition` and dialogue conditions, so one
  location scene serves every chapter.

**As built in M5** (`actors/npcs/npc.gd`, `npc.tscn`; M5 plan D8, D12):
```
Npc (CharacterBody2D, npc.gd)        layer 3 `npc`, mask 1 `world`; origin at the feet
├─ FeetShape (CollisionShape2D)      10×6 px capsule at the feet, like the player's
├─ NpcHook (Area2D, layer 7)         verb "Talk"; 16×12 px talk shape
└─ PresenceCondition (optional)      §4.3
@export character: CharacterData
@export dialogue: Resource            a .dialogue file
@export dialogue_start: String        a title in it; empty = the file's first
@export behaviour: IDLE               WANDER and PATROL come with the milestone that needs them
@export head_colour, body_colour      greybox colours, from the palette
```
- **No sprite.** The figure is a **greybox drawn in code** (`_draw()`): whole-pixel rectangles, 12×32 px
  like Adrian's body, a Night 1 (`#0B0E1A`) outline, a Stone 2 head and a Stone 4 body by default. It is
  not art, has no image file, and is never presented as art: no NPC art is approved, and placeholder art
  files need the owner's request. `@tool`, so it shows in the editor.
- **`_ready`** copies `character.id`, `dialogue` and `dialogue_start` into the `NpcHook`. No hook is an
  error; no character is a warning, and the hook then sends nothing.
- **Talking:** `NpcHook` → `EventBus.npc_talk_requested(character_id, dialogue, start)` → the dialogue
  box opens itself (below) → `dialogue_started` blocks the player → `dialogue_ended` releases it.
- **Demo NPCs** (placed by `tools/world/build_demo.gd` in `loc_demo_yard`; demo ids, not canon): the
  Lamplighter (always present) and the Ferryman (body Night 6, present only while
  `flag_demo_ferryman_called` is set).

### Dialogue box
**As built in M5** (`ui/dialogue/dialogue_box.gd`, `.tscn`; under `Main/UI`; Art Bible §9; M5 plan D9–D12):
- **Opens itself** on `EventBus.npc_talk_requested`, like the inspect notice, runs a `DialogueSession`,
  and sends `dialogue_started` and `dialogue_ended` (always both, even for a conversation that ends at
  once). A second request while open is ignored. `is_open()` is public.
- **Fixed size, never resizes:** 608×96 body at the bottom of the view with a 16 px margin, plus 18 px
  name and key-hint tabs above it; a 64×64 portrait in a 66×66 frame; six 15 px text rows. A step with
  `n` responses gives the line `6 − n` rows, decided when the step opens, so nothing reflows while it
  types. At most four responses (GDD §8A.2 offers two to four); more is reported and the first four are
  shown.
- **Text speed:** `characters_per_second`, default 40, an export. `interact` completes the line, then
  advances or chooses. No player setting until the options menu (M18).
- **Responses** appear once the line is complete. `move_up` / `move_down` move the selection, **without
  wrapping**, so a double press never lands on the far end of a list that can't be undone. The selected
  response has a `>` cursor and brighter text, so it doesn't rely on colour alone. Nothing shows a
  response's approach.
- **Portrait:** the speaker's `CharacterData.portrait`; an empty frame when there is none (no NPC has one).
- **Input:** the press that opens the box doesn't advance it; every press the box reads is marked handled,
  so it never reaches the world; presses while a session call is pending are dropped; a step that
  returns after the box closed is dropped.
- **No public `close()`.** Only the session's end closes it; nothing closes a conversation from outside
  (a known limitation, M5 plan §5).

### Menus
**As built in M6** (`ui/menus/`, `ui/debug/`; under `Main/UI`; Art Bible §9; M6 plan D7, D8, D14):
- **Pause menu** (`PauseMenu`): `pause` opens it. Items: Resume, Load (opens the load menu), Quit (after
  a confirmation). **It pauses the tree** while open.
  - It won't open during another menu, a conversation, an inspect notice, a transition, or a save or
    load. It tracks the others through their `EventBus` signals.
  - Esc is bound to both `pause` and `cancel`, so one press must never close something and also open the
    pause menu. Every menu consumes its presses, and the pause menu won't open in a frame in which
    anything that blocks it closed.
- **Load menu** (`LoadMenu`, inside the pause menu): the autosave, then slots 1–3. `READY` and `BACKUP`
  rows can be chosen; the others only say so. Choosing one unpauses the tree (the fade must run) and
  calls `SaveManager.load_slot`. A started load closes the load and pause menus; a refused one re-pauses
  and shows the reason in words.
- **Save menu** (`SaveMenu`): opens on `EventBus.save_point_used` with slots 1–3 (the save point has
  already written the autosave). An empty slot saves at once; any other asks "Overwrite Slot n?" with
  what it holds. It answers "Saved." or "Couldn't save." with the reason. **It doesn't pause the tree;**
  the player's `&"menu_save"` block stops the player, as for dialogue.
- **Shared** (`SlotMenu`, `SlotRow`, `ConfirmBox`, `MenuInput`, `MenuStyle`):
  - fixed sizes; nothing moves or resizes with its text, and long text ends with an ellipsis;
  - a slot row reads "Slot 1  Study  0:25  2026-11-02 21:04" (place, play time h:mm, local date). A
    backup adds a second line;
  - the `move_up` / `move_down` / `interact` actions plus `cancel` (or `pause`) for back. One press or
    one stick push moves one row; the selection doesn't wrap. The press that opened a menu is ignored;
  - a confirmation opens on Cancel, so a quick second press never confirms;
  - each menu sends `menu_opened(id)` / `menu_closed(id)` once each (ids `pause`, `save`, `load`,
    `debug`);
  - the key hint follows the last device ("[E] Choose  [Esc] Back", "(A) Choose  (B) Back");
  - UI words through `tr()`. SaveManager errors are shown in words (`SlotMenu.error_text`).
- **Debug menu** (`DebugMenu`; debug builds only, freed in `_ready` in a release build): `debug_menu` (F1)
  toggles it; Esc closes it. A fixed 608×328 panel; every list scrolls inside it. **Since M7 it has two
  pages**, chosen by the "World" and "Quests" buttons in the title row (M7 plan D9):
  - **World**, three columns:
    - **Flags:** every id in the flag registry with its state; a press toggles it through `GameState`;
    - **Jump to:** every spawn point of every registered location; a press closes the menu and calls
      `SceneRouter.go_to`;
    - **Items** (`DebugItems`): **M7:** one button per item in the item registry, "[x] id" when held and
      "[-] id" when not; a press gives or takes it (`GameState.add_item` / `remove_item`). Held ids the
      registry doesn't know (an old save, a renamed id) are listed after them, marked "(unregistered)", and
      a press removes them. Only with no registry, or an empty one, does it fall back to M6's typed id.
  - **Quests** (`DebugQuestSection`): every registered quest, in registry order, with its id, status,
    recorded approach and outcome, then buttons that each apply **one story effect** through
    `GameState.apply_effects([...], &"debug")`, so they obey the quest rules exactly as content does:
    Start and Fail; one per objective ("[x]" once done); one per approach and per declared outcome ("[x]"
    on the recorded one). Every approach and outcome is reachable from it (quest template field 17). There
    is no reset: completed and failed are final, here too.
  - **Combat** (M8): a third page, chosen by a "Combat" button (§9 "Combat feedback and debug tools").
  - **Night** (M9; `DebugNightSection`): the phase, night and seconds left, with buttons for a full clock,
    just before first light (95 s), nearly dawn (5 s) and "force dawn"; money, the reserve and notoriety
    **as numbers** (debug only) with set buttons; the Map room toggled without paying; and the HQ screen
    timer ("HQ screens 42 s of 300 s (14%)", §11).

  It refuses to open during a transition (and closes when one starts), a conversation, an inspect notice
  or another menu. It doesn't pause the tree. No save-anywhere. Godot's own buttons and text field with
  a palette theme (`DebugTheme`); while the text field has focus, Backspace edits it instead of closing the menu.

**As built in M12** (`ui/menus/`; M12 plan G1, G5; Art Bible §9):
- **Pause menu:** a fourth row. Items, top to bottom: **Resume, Load, Audio, Quit** (Audio opens the audio
  settings; an order with Audio after Quit was rejected, §13). The box grew from 208×96 to
  **208×112**. `pause` or `cancel` inside the audio settings goes back one step to the pause menu; closing
  the pause menu closes them too.
- **Audio settings** (`AudioSettingsScreen`, menu id `audio`, a child of the pause menu, so it runs while the
  tree is paused): a fixed **240×128** box, centred, in the M6 menu style. Five rows: Master, Music, Ambience,
  Effects (the SFX bus), each with a ten-step bar (an 82×7 Night 1 track, a fill 8 px per step) and its
  percentage, then Mute ("On"/"Off"). Up and down choose a row (no wrap); `move_left` / `move_right` step a
  volume by 10%, clamped to 0–100%, or switch Mute; `interact` on Mute switches it. One step per press or
  stick push. **Every change applies at once** (`Audio.set_volume`, `set_muted`); the settings are written
  (`Audio.save_settings`) **when the screen closes, and only if something differs from when it opened**;
  never when it is freed or leaves the tree (§6.6). Nothing moves or resizes: only the fills' lengths change,
  in whole pixels. The hint names the left/right binding and Back for the last device.
- **UI sounds** (`UiSounds`, `ui/menus/ui_sounds.gd`): one small helper every menu uses, so they sound alike.
  It plays only `sfx_ui_move`, `sfx_ui_confirm`, `sfx_ui_back` and `sfx_ui_open` through `Audio.play_sfx`
  and never changes what a menu does. Move only when the menu's cursor really changed (a press at the edge of
  a list, or one that only scrolls, is silent); confirm on `interact`, back on `cancel`/`pause`, open when a
  screen opens; **one UI sound per frame, the first wins** (choosing an entry that opens a screen plays
  confirm only). Used by the pause, audio settings, save and load menus (`SlotMenu`), the journal, every HQ
  screen (`HqScreen`), the dialogue box's responses and the debug menu. There is no debug Audio page.

### HQ screens
**As built in M9** (`ui/hq/`, under `Main/UI`; M9 plan D5, D10, D12, D16). Three menus sharing `HqScreen`:
each sends `menu_opened(id)` / `menu_closed(id)` once, so the player is blocked and the night clock held;
none pauses the tree; input as the M6 menus, plus `move_left` / `move_right`. Fixed sizes; nothing moves.
No dates or times (Q-18).
- **Operations board** (`OperationsBoard`, menu id `operations_board`; opened by
  `EventBus.operations_board_requested`): a fixed 600×340 box of notes (`HqNote`, 280×83), two columns that
  scroll inside their own areas, not a spreadsheet (GDD §1A.5). At dusk, "Tonight" lists the playable
  operations (title, template and place, briefing) and "Assign your contacts" the assignments (title, the
  expected result in words: "Favourable", "Uncertain" or "Poor", briefing); `interact` plans a note or clears
  it, marked "Planned". At night it shows tonight's plan, read-only. Money and the reserve are numbers;
  notoriety is never shown.
- **Build prompt** (`FacilityPrompt`, `facility_prompt`; opened by `EventBus.facility_slot_used`): a fixed
  288×160 box with the facility's name, description, cost and the money held, then "Build" and "Not now".
  It opens on "Not now". Building happens at dusk only; otherwise, or when it is built or not affordable,
  it says why and spends nothing.
- **Dawn report** (`DawnReportScreen`, `dawn_report`; opened by `NightCycle.dawn_reported`): a fixed 400×280
  box whose lines scroll: "Dawn ends night 3." (or "the opening night"), "The sun forced you back to the HQ."
  after a forced retreat, each entry's title, result in words and report text, the money and reserve
  changes as signed numbers, **notoriety's change in words only** (risen, fallen, unchanged), and a line if
  the autosave failed. `interact`, `cancel` or `pause` closes it, at dusk.
- **The HQ in the world** (`world/components/`): `OperationsBoardStation` (verb "Plan" at dusk, "Look"
  otherwise), `FacilitySlot` (verb "Build" at dusk while not built, otherwise "Inspect" with an inspect
  notice), `FacilityVisual` (the greybox map table, shown and solid only once the Map room is built) and
  `HqBed`. `loc_demo_hq` (`tools/world/build_demo_hq.gd`, a door in the yard's back wall) also holds a save
  point with its `rest` spawn, the dawn checkpoint.

**As built in M10** (`ui/hq/`; M10 plan E2–E6, E8). Two more menus on `HqScreen`, the same rules. Loyalty is
only ever a **band word** on these screens, never a number (Q-17, GDD §1A.5); `RosterWords` holds the words.
- **Roster panel** (`RosterPanel`, menu id `roster_panel`; opened by `EventBus.roster_requested`): a fixed
  304×340 box, a scrolling column of `HqNote`s, one per known recruit in registry order: the name, kind and
  role ("Human, scholar"), the state in words, the band word, and when an action applies but can't be taken
  now, the Roster's reason. The mark shows the action: "Recruit" (a candidate) or "Turn" (a recruited human
  who can be turned). `interact` opens the recruitment flow screen for it; the panel never calls the
  Roster's changing methods.
- **Recruitment flow screen** (`RecruitmentFlowScreen`, `recruitment_flow`): a fixed 400×300 box; it
  holds one `RecruitmentFlow`, made fresh at each opening, and never changes the Roster itself. Recruiting:
  "Recruit" / "Not now". Turning, **only in this order**: the full disclosure with "Ask them" / "Not now";
  the answer (declined: only "Close"); only after a yes, the cost (the Blood reserve, as numbers: a
  resource) and the risk text with "Turn" / "Not now"; the result. Every opening starts at the disclosure
  and asks again (consent must be current, §10). It opens on the safe choice. No random result (Q-21).
- **The board's "Who goes" row** (`OperationsBoardAssignee`): while an assignment is planned, "Your
  contacts" or a recruit by name and band word; at dusk `interact` plans the next option and the expected
  result updates. **The dawn report** adds the roster's lines (names, no numbers) before the resource changes.
- **In the world:** `RosterStation` (verb "Roster") at the HQ's roster desk, and the demo recruit's NPC
  (`char_demo_recruit`, `content/dialogue/demo_recruit.dialogue`). **The debug menu's Roster page**
  (`DebugRosterSection`, debug builds only) shows each recruit's state, loyalty **as a number**, band,
  consent, a failed turning and the nights left, and sets the state and loyalty through the Roster's debug
  setters; consent and a failed turning are shown, never set, and it can't put a recruit in transitioning
  or active except from those states (W1, §10).

**As built in M11** (`ui/hq/`; M11 plan F10). One more menu on `HqScreen`, the same rules; **no political
number, bar or meter** on any of them (Q-51, GDD §1A.5).
- **Politics screen** (`PoliticsScreen`, menu id `politics`; opened by `EventBus.politics_requested`, only at
  the HQ): a fixed 400×280 box whose column scrolls inside it. Per family, in a fixed order: its name and
  Adrian's intelligence in words, then `Factions.assessment()`'s phrases, or "Nothing certain is known."
  `move_left` / `move_right` jump between families. It changes nothing.
- **The dawn report** adds the political lines after the entries, before the roster's lines.
- **In the world:** `MapTable` (verb "Study") at the politics table, a greybox table of letters in the HQ's
  south-east corner; not the Map room's `FacilityVisual`. **The debug menu's Factions page**
  (`DebugFactionsSection`) is §10.1's.

### Journal
**As built in M7** (`ui/journal/journal.gd`, `journal_view.gd`, `journal.tscn`; under `Main/UI`; Art Bible §9;
M7 plan D8). It reads `Quests` state and `QuestData` and `ItemData` text, nothing more (§8.2):
- **Opens** on `journal` (J, Tab, gamepad Back) only while the player is free: no menu, conversation,
  inspect notice or transition up (tracked through the `EventBus`, as the pause menu does), and never in
  the frame one of them closed. Menu id `journal`: it sends `menu_opened` / `menu_closed`, so the
  Interactor blocks the player with `&"menu_journal"`. **It pauses the tree** while open. `journal`,
  `cancel` or `pause` closes it; the opening press is ignored.
- **A fixed 560×288 box, centred,** in the M6 menu style; nothing in it resizes:
  - **left, the quests:** Active, then Completed, then Failed, each in registry order (inactive quests
    aren't listed; "Nothing yet." when none is). Up and down choose one, with a `>` cursor and brighter
    text;
  - **right, the chosen quest:** its title, status word, summary and objectives ("[x]" done, "[-]" not;
    "[ ]" collapsed in the placeholder font; "(optional)" marked), then **the items held** (name, then the description indented), or "Nothing
    held.". `interact` (or right) moves into this pane, where up and down scroll it; `interact` (or left)
    goes back.
- **Words only** (GDD §1A, §12.4.8): no numbers, no approach names, no percentages. Content text goes
  through `tr()` like the UI words. It refreshes on `Quests.changed` and `GameState.changed` while open.
- **Which objectives are listed** (`JournalView.shows_objective`; code review W2, fixed: the journal listed
  the untaken route's objectives):
  - common objectives (in no approach) and every done objective: always;
  - while the quest is active and no approach is recorded: every route's open objectives too (the
    player's options; no route is named);
  - once an approach is recorded: only that route's open objectives;
  - on a completed or failed quest: only common, recorded-route and done objectives.
- **Items the item registry doesn't know** are left out (the debug menu still lists them).
- `quests`, `quest_registry`, `item_registry` and `transition_check` are injectable for tests.
- **Rebuilt in M14** as a 600×320 box with five tabs (§9 "The UX redesign (M14)").

### Enhanced Senses
**As built in M7** (`systems/abilities/enhanced_senses.gd`, `enhanced_senses.gdshader`, `senses_rim.gd`; the
`Main/EnhancedSenses` node; M7 plan D6; GDD §9; Art Bible §8.3):
- **The investigation mode.** `senses` (Q, gamepad Y) toggles it while the player is free: no
  conversation, inspect notice or menu up, no transition, and not in the frame one of them closed.
  **Free for now** (Blood costs arrive in M8; built, below) and **available from the start** (the story unlock is M15
  content).
- **Turns itself off:** at once on a location change (the screen is black then), and with its fade when a
  menu or a conversation opens. `EventBus.senses_changed(active)` is sent once per change. It fades in and
  out over `fade_seconds` (0.25 s), and processes while the tree is paused, so a fade started by a menu
  completes.
- **The look is the approved M3 one, ported from `tests/art_scene/`** with the same uniforms, defaults and
  maths (Art Bible §8.3):
  - the world dims and cools toward the Night ramp through a full-screen shader on canvas layer 5, which
    reads what is drawn below it, so the UI (layer 10) and the fade (layer 20) are never dimmed;
  - every registered clue (`SensesHighlight`, `SensesReveal`, §4.3) gets a 1 px crimson rim built from its
    own alpha and a few 1×1 crimson particles, on canvas layer 6, which follows the camera.
- **The rim never covers a person** (lead, M7): a clue's rim and particles are hidden while a character's
  body overlaps the clue's drawn pixels (their bounding box). Characters are the `CollisionObject2D`s on
  the `player` or `npc` physics layer that are in the tree and visible (an absent NPC has its layers
  zeroed and is hidden); each one's body is `character_body`, 12×32 above its feet. Plain rectangles, so
  the result is the same on every run. QA found that walking up to the demo's torn page covers it, so its
  rim hides as Adrian reaches it: accepted, by design (his body is drawn over it).
- **Rims read the visual once:** a `Prop` (its atlas cell) or a `Sprite2D` (texture, region, frame, flips).
  A sprite that later changes frame keeps the first frame's rim, and a sprite added after the clue's
  parent was ready gets none.

**As built in M8** (M8 plan D6; review fixes):
- **Blood cost:** 1 Blood per second while on (`blood_per_second`). `SensesDrain` accumulates the time, so
  fractions carry over, also across quick toggles, and only whole Blood is spent through `Vitals`. No drain
  while the tree is paused. It **can't be turned on at 0 Blood** and **turns itself off** (fading) when
  Blood reaches 0. Still available from the start (story unlock M15).
  **Superseded in M14 (owner, addendum 2, plan §4B F2):** Senses cost no Blood, have no drain and no time limit.
  They turn on at 0 Blood and stay on until toggled off; only a context end (dialogue, a menu, a location
  change, death) switches them off. `SensesDrain` is no longer used in play (the file remains, unreferenced,
  pending deletion).
- **Combat tells** (GDD §9 "shows enemy weak points and attack tells"): with Senses on, an enemy's
  **wind-up** and a **staggered** (feedable) enemy get the approved crimson rim, without particles, through
  `add_highlight` / `remove_highlight`. No new look. The wind-up has its own tell without Senses, so nothing
  required depends on them (Art Bible §4.3).
- **The occlusion exception** (M8 review W2): `add_highlight(component, visuals, with_particles,
  occluded_by_characters := true)`. Enemies pass `false`, so a tell's rim **stays visible while Adrian
  overlaps the enemy**: a tell exists to be seen at striking range, where he always stands close. **Clues
  keep the M7 rule** (a clue's rim is never drawn over a person). Enemies are on the `enemy` layer, not
  `player` or `npc`, so they never hide a clue's rim.
- **Death** (M8 review): Senses turn off on `player_died` and can't be turned on again until
  `player_respawned`, so nothing drains Blood while Adrian is down.
- **Extended in M14** (enemies through walls, rim kinds, trails, hidden entrances, lines): §9 "The UX redesign (M14)".

### Player
`actors/player/player.tscn`, a `CharacterBody2D` with an enum state machine
(`IDLE, MOVE, DASH, ATTACK, ABILITY, FEED, HURT, DEAD, INTERACTING`) and child components for
interaction, combat and abilities. Input goes through named input actions only, never physical keys, so
controller support (GDD Q-27) and rebinding work.

Proposed input actions: `move_up`, `move_down`, `move_left`, `move_right`, `interact`, `attack`, `dash`,
`ability_1`–`ability_3`, `senses`, `feed`, `journal`, `pause`. **As built (M8):** named actions
`blood_bolt` and `shadow_step` instead of `ability_1`–`3` (below).

**As built in M4** (`actors/player/`; GDD Q-27 decided: keyboard and gamepad from M4):
- **Body:** `player.tscn`, a `CharacterBody2D` on layer 2 `player`, mask 1 `world` (from M5 also 3
  `npc`), top-down motion. The origin is at the feet; the collision is a 10×6 px capsule at the feet.
- **States:** only `IDLE`, `MOVE` and `INTERACTING`. `INTERACTING` means input is blocked for any
  reason. The rest of the list above waits for its milestone.
- **Input blocks are per reason:** `block_input(reason)` / `unblock_input(reason)`. Control returns only
  when every reason is released, so a transition (`&"transition"`), the inspect notice (`&"inspect"`),
  (M5) a conversation (`&"dialogue"`) and (M6) each open menu (`&"menu_<id>"`) cannot release each
  other's block.
- **Input map** (`project.godot`): `move_*` on WASD (physical key codes), the arrow keys, the left stick
  and the d-pad, dead zone 0.25; `interact` on E, Space, Enter and gamepad A, dead zone 0.5.
  - **M6 added** (physical key codes, dead zone 0.5): `pause` on Esc and gamepad Start; `cancel` on Esc,
    Backspace and gamepad B; `debug_menu` on F1 (keyboard only).
  - **M7 added** (physical key codes, dead zone 0.5): `senses` on Q and gamepad Y; `journal` on J, Tab and
    gamepad Back. None of their keys or buttons is bound to another project action
    (`tests/m7/ui_input_map_test.gd`); Tab is also Godot's built-in `ui_focus_next`, which only moves focus
    between controls.
  - Hints shorten long key names: "[Esc]", "[Bksp]" (`InputGlyphs.SHORT_KEY_NAMES`).
- **`PlayerMotion`** (`player_motion.gd`, pure, unit-tested):
  - a radial stick dead zone, taken from the input map and rescaled so movement starts at zero;
  - 8 directions, diagonals normalised;
  - acceleration 750 px/s² and deceleration 1120 px/s²: top speed (56 px/s) in 0.075 s and a stop in
    0.05 s (about 1.4 px of slide), A1's response times kept at the lead's speed;
  - **4-direction facing with a 15° hysteresis band** (a 30° keep zone around each diagonal), so the
    sprite doesn't flicker on diagonals.
- **Walk speed 56 px/s**, the speed of the owner-approved M3 scene. A skate-free speed for this walk
  cycle would be 30 px/s (9 px stride, 2 steps per 0.6 s); that crosses the screen in about 21 s and
  plays sluggishly. At 56 the planted feet slide a little; a longer stride or a run cycle would fix it.
  It is an export, to be tuned in the full-game review.
- **Sprite:** `adrian_frames.tres` from the approved M3 sheets; idle 6 fps, walk 10 fps. The x offset
  depends on facing (down and up −16, right −15, left −17 px; y −32) so the body stays centred when
  turning. Left is the right row with `flip_h`, so its baked-in lighting is mirrored (a known
  limitation).
- **Interaction:** the `Interactor` child (§4.3).
- **Prompt** (`ui/prompt/`): a fixed 128×20 panel showing "[E] Open" or "(A) Open" for the last input
  device.
  - Keyboard means a key, a mouse button, or mouse movement of at least 2 px. Gamepad means a button,
    or a stick past 0.5.
  - Key labels follow the keyboard layout (US names when headless). Gamepad buttons use Xbox names,
    also on other pads.
- **Inspect notice** (`ui/notice/`): a fixed 400×88 panel, three lines plus a Next/Close hint, ellipsis
  on overflow. The press that opens it cannot also advance it.
- **UI text:** the default font with anti-aliasing off, only palette colours in the panels, and UI words
  through `tr()`. The font is a placeholder until a licensed pixel font is chosen.

**As built in M8** (`actors/player/`, `systems/abilities/`, `core/main/respawn.gd`; M8 plan D4–D7, D10,
D14). Every number is an export or a constant to tune at the full-game review.
- **States:** `IDLE`, `MOVE`, `INTERACTING`, then (appended, so M4's values stay) `DASH`, `ATTACK`,
  `ABILITY`, `FEED`, `HURT`, `DEAD`. A `TRANSITIONS` table lists the allowed changes: any live state can be
  blocked (`INTERACTING`) or die; `HURT` can't interrupt a dash; `DEAD` leaves only to `IDLE`, by `revive()`.
- **Components** (children of the player): `Health` (100), `Hurtbox` (hit by `enemy_hit`, flashes the
  sprite), `Melee` with its `Hitbox`, `Dash`, `BloodBolt`, `ShadowStep`, `Feeding`. Pure rules:
  `MeleeCombo`, `DashRules`, `PlayerAim`, `ShadowStepRules`, `FeedTargeting`, `SensesDrain`,
  `AbilityCooldown` (unit-tested headless).
- **One action per frame**, in this order: dash (also out of a swing, which it cancels), attack (buffered
  during a swing), Blood Bolt, Shadow Step, feeding. Apart from those two, an action starts only from
  `IDLE` or `MOVE`.
- **Aim:** the held movement direction snapped to 8 ways, otherwise the facing. An action turns him to face
  it at once.

| Item | As built |
|---|---|
| Combo | 3 swings on `attack`: 10, 10, 20 damage; knockback 90 px/s, the heavy third 180 px/s. Startup, active and recovery: 0.05 + 0.10 + 0.13 s for swings 1 and 2, 0.09 + 0.12 + 0.22 s for the third. A 14×18 px hitbox in front of the body. A press during a swing is buffered for 0.25 s; the chain resets 0.4 s after a swing ends |
| Hit-stop | Only on hits **Adrian lands** (melee or bolt): 0.05 s, 0.08 s for a heavy hit. `Engine.time_scale` drops to 5% of its value, timed in real time; a second hit only extends it; it ends at once when a menu opens or the tree pauses (§9 "Combat feedback") |
| Dash | 36 px in 0.18 s, invulnerable throughout (`&"dash"`), through enemies but not walls or NPCs, 0.5 s cooldown from its end, no stamina |
| Blood Bolt | 20 Blood, 25 damage, heavy, knockback 160 px/s, 180 px/s, 160 px range, 0.4 s cooldown, 0.15 s in `ABILITY`. A single-target `Hitbox` added to the location, so a location change frees it; a ray along each frame's path stops it at walls |
| Shadow Step | 25 Blood, up to 48 px, instant. The feet are cast against walls only; it ends on a whole pixel (`floor(v + 0.5)`) clear of walls, NPCs and enemies, stepping back a pixel at a time; with no spot at least 4 px away, nothing happens and nothing is spent. 0.15 s invulnerable on arrival, 1.0 s cooldown, 0.1 s in `ABILITY` |
| Feeding | Hold `feed`: the nearest available `Feedable` within 20 px of his feet (ties: smaller y, then x). 0.8 s, both standing still. Cancelled by a release, a hit, the target becoming unavailable or out of reach, or an input block (unnoticed, §4.3). Finishing gives the target's Blood (40) and Health (25) and defeats it |
| Hurt | Knockback from the hit, slowing at 1120 px/s², and 0.2 s hitstun. A hit cancels a swing and a feeding |

- **Not targetable while blocked** (D14): any input block other than `&"dead"` holds Health's
  `&"blocked"` invulnerability. `is_targetable()` (alive, no block) is the one check enemies make.
- **Death:** at 0 Health, `DEAD`, the input block `&"dead"`, and `EventBus.player_died`. He keeps his idle
  pose with a Night 6 tint (no death frames exist).
- **Respawn** (`Respawn`, made by `main.gd`): after 1.0 s of game time (not while paused) it sends him to
  `SaveManager.get_last_checkpoint()`, or to Main's start without one. `SceneRouter.go_to(..., on_faded)`
  revives him (full Health, `IDLE`, the block released) while the screen is black; `player_respawned`
  follows when the fade-in ends. Nothing is reloaded: story state, quests and Blood are kept; it is never a
  game over. **Fallbacks, so he is never stuck:** a busy router is waited for (up to 600 frames); a refused
  checkpoint falls back to the start; a trip abandoned before the fade is tried again; after three failed
  trips he is revived where he lies (with a warning). A load that finishes while he is dead revives him
  and drops the trip. **Resting at a save point and every finished load restore full Health** (§6.2).
- **Animation:** walk in `MOVE` and `DASH`, idle otherwise; attacks, dash, bolt and Shadow Step are
  code-drawn palette shapes (Art Bible §7). **A pause or menu cancels a running swing or dash** (harmless;
  the input block interrupts actions).

**Input actions added in M8** (`project.godot`, physical key codes, dead zone 0.5). None shares a key or
button with another project action (checked by reading `project.godot`; there is no M8 input-map test):

| Action | Keyboard | Gamepad |
|---|---|---|
| `attack` | K | X (button 2) |
| `dash` | L, Shift | RT (axis 5) |
| `blood_bolt` | I | RB (button 10) |
| `shadow_step` | O | LB (button 9) |
| `feed` (hold) | F | LT (axis 4) |

Named actions rather than `ability_1`–`3`: the set is fixed and small (GDD §9), and named actions give
readable hints. Rebinding waits for M18. **No physical controller has been tested.**

**Changed in M14** (§9 "The UX redesign (M14)"): `shadow_step` and its O/LB bindings are **removed**; `dash` keeps
its id and keys but is Blood Veil (the player sees "Blood Veil"); **`predatory_grasp`** (O, LB button 9) and
**`blood_frenzy`** (U, R3 button 8) are added. The `Dash` and `ShadowStep` nodes, `DashRules` and `ShadowStepRules`
are gone; the `DASH` state stays (Blood Veil's travel), so its value and every reader are unchanged.

**As built (M13): how feeding looks** (`actors/player/feeding_embrace.gd`, `FeedingEmbrace`, a child of the
player; M13 plan H6; Q-37). Presentation only: feeding's rules, timing, Blood, Health and signals stay
`FeedingAbility`'s and `Feedable`'s. When a feeding starts, Adrian's sprite (not his body, collision or reach)
draws in, in whole pixels, until it stands `EMBRACE_GAP` 6 px from the target's feet, over 0.15 s. At the bite
the target's `Sprite` is tinted Crimson 5 (`#E04A5A`) on `self_modulate` for 0.1 s, so the hit flash's
material doesn't fight it. It ends with the feeding (`fed`, `feeding_cancelled`, the target leaving or no longer
being fed): the sprite returns at once. No particles; a fed enemy lies down like any defeated one, with no blood.

### Enemies and guards
**As built in M8** (`actors/enemies/`; M8 plan D11, D12, D14; demo and non-canon: human greybox figures
with no family or name, D1):
- **`Enemy`** (`brawler.tscn`): a `CharacterBody2D` on `enemy`, origin at the feet, with `Health` (50),
  `Hurtbox`, `AttackHitbox` (`enemy_hit`, 15 damage, knockback 140 px/s), `Feedable` and the greybox
  `Sprite` and `Telegraph`. Its decisions are in the pure `EnemyBrain` (table-tested); the node perceives,
  feeds the brain and applies the result. `EnemyVisuals` and `EnemyLook` draw it.
- **Brain states:** `IDLE`, `CHASE`, `WIND_UP`, `ATTACK`, `RECOVER`, `HURT`, `STAGGERED`, `DEFEATED`,
  `RETURN`, with a transition table.

| Item | As built (exports) |
|---|---|
| Move | 40 px/s, straight at the player or home. **No pathfinding:** it slides along walls |
| Aggro | Within 96 px with a clear ray, feet to feet, against `world`. Leash 200 px from home, then `RETURN` |
| Attack | Within 18 px: a **0.55 s wind-up** (a raised-arm pose plus a 1 px outline of the strike area), a 0.1 s strike as one swing toward the player along one of four ways, then 0.6 s recovery (the punish window) |
| Hit reactions | A light hit pushes it (slowing at 900 px/s²) and wakes it, but doesn't stop a wind-up. A heavy hit gives 0.25 s of hitstun and interrupts anything but a stagger |
| Stagger | The first hit that leaves 15 Health or less: 2.5 s, no attacks, feedable |
| Defeat | At 0 Health or fed on: a lying pose; body, hurtbox and hitbox off; out of every group; `defeated` once. Down until its location reloads (nothing is saved) |
| Unaware | Until its first aggro, hit or engage: feedable from close by. With 96 px aggro it practically always notices Adrian first, so only the guard's takedown is a real stealth feed |

- **Groups:** `enemies`; `enemies_engaged` from aggro (or an alarm) until defeated or back home (D13).
- **While the player isn't targetable** (D14): no aggro, a running wind-up is abandoned with no hit, and a
  strike is cut short. **While being fed on** the brain is frozen.
- **`Guard`** (`guard.tscn`) **inherits** the brawler's scene and script, one level only, because the
  contract puts `patrol_points`, `get_alert()` and `alert_changed` on its root and in a fight it *is* the
  brawler. The stealth parts are components (`SightCone`, `AlertGlyph`) and pure rules (`GuardAlert`,
  `PatrolRoute`); `Enemy` exposes small hooks.
  - **Patrol:** `patrol_points` (in the location's coordinates) in order, looping, 28 px/s, 0.6 s at each.
  - **Seeing** needs Adrian targetable, his feet inside the cone (72 px, ±35°, along its facing; an area on
    `sight`, checked against his current position) **and** a clear ray. The brawler's range aggro is off.
  - **Alert** (`GuardAlert`): `UNAWARE` → seen → `SUSPICIOUS` (it stops and faces where he was seen;
    suspicion fills over 1.0 s in sight and drains out of sight; 3.0 s unseen returns it to patrol) →
    `ALARMED` on full suspicion, a hit, a feeding it noticed, or being seen within 24 px.
  - **The alarm** engages the guard and every other enemy within `alarm_radius` (default 160 px), measured
    from where the guard is then. Its leash home becomes that spot; back home after the fight, it calms to
    `SUSPICIOUS`, then patrols.
  - **The stealth takedown:** an `UNAWARE` guard can be fed on from behind (Adrian on the far side of its
    facing); staggered, from anywhere. Leaving the location ends the encounter (Q-19's escape).
- **Exports to keep stable** (the demo builder sets them; renaming one fails the build): `feed_consequence`
  on both, `patrol_points`, `start_facing` and `alarm_radius` on the guard, `leash_range` on the brawler,
  and (M9 review W1) `defeat_consequence` (on `Enemy`, applied only on a combat death; set on the corridor
  guard).
- **Demo content** (D16; `tools/world/build_demo_combat.gd`): `loc_demo_arena` (640×368, two brawlers,
  two pillars, a crate pile) and `loc_demo_corridor` (1280×368, a guard patrolling between two points
  with pillars for cover, and a brawler past the east end), reached by two doors in the yard's back wall,
  clear of the M4 route. **Content tuning** (M8 review W3): the corridor guard's `alarm_radius` is 448 and
  its brawler's `leash_range` 480, because the alarm is measured from wherever the guard is on its patrol;
  the defaults stay 160 and 200. Both locations store these as **instance overrides**: re-run the builder
  if the defaults change. Feeding on any demo enemy applies `csq_demo_fed_on_enemy`, which sets
  `flag_demo_fed_on_enemy` and nothing else.

**As built (M13): sprite frames** (M13 plan H7). `Enemy` (so `Guard`) and `Npc` gained an optional `frames`
export (`SpriteFrames`, set by the world builder); `Npc` also gained `start_facing` (`Guard` already had one).
Null keeps the greybox figure exactly as before, so the demo and its tests are unchanged.
- **`ActorFrames`** (`actors/common/actor_frames.gd`, `RefCounted`) plays a SpriteFrames on the existing
  `Sprite2D`, as Adrian's are laid out: `idle_<row>` and `walk_<row>`, rows `down`, `up`, `right`, left the right
  row mirrored, with 15° hysteresis around the diagonals. A Sprite2D, not an `AnimatedSprite2D`, so the Senses
  rim, the hit flash and the enemy's node layout are unchanged.
- **Poses** (`EnemyVisuals`): a pose animation `<pose>_<row>` or `<pose>` is used when present. The slice
  enemies' react sheets give row-less `staggered`, `defeated` and `wind_up`, drawn facing right and mirrored by
  the last side facing. A missing pose is drawn from the facing row's first idle frame, in whole pixels:
  wind-up rises 2 px, strike lunges 2 px, stagger sinks 3 px, defeated lies a quarter turn. The telegraph is the
  same either way.
- **The Senses rim per frame:** `SensesRim` reads a texture once, so when the frame changes during a tell,
  `EnemyVisuals` registers the tell again on the new frame and keeps its pulse phase.
- The figures in the hold (the five captives and Bram, hidden once freed) are plain `AnimatedSprite2D`s
  (`build_slice_warehouse.gd`), not `Npc`s; the conversation there is the grate's hook. Ida is an `Npc`.

**M14** added the interrupt and pull API, `grasp_resistance`, `absent_when_flag`, the feeding amounts, stances and
the awareness ring (§9 "The UX redesign (M14)").

### HUD
**As built in M8** (`ui/hud/`, `Main/UI/Hud`; M8 plan D15; Art Bible §9): a fixed **122×36** panel at
(8, 8) with two rows, the words "Health" and "Blood", each with a bar (a 64×5 fill in a 66×7 track). **Bars,
never numbers**; only the fill length changes, in whole pixels, and any value above 0 shows at least 1 px.
Health follows `EventBus.player_health_changed`, Blood `Vitals.blood_changed` [SUPERSEDED in M14: the HUD shows Health
only; plan §4C G3, UI2]. **Hidden while any menu is
open** (counted per menu id). Health and Blood are combat resources, not political or moral state.

**As built in M9** (M9 plan D16): the panel is now **122×51** with a third row, the night, following
`NightCycle`: the phase in words ("Dusk", "Night", "First light" from first light until dawn, "Dawn") and,
only while the clock runs, the night left as a 50×5 bar. No clock time and no numbers (Q-18); the opening
night reads "Night" with no bar. At first light a notice, "First light. Get back to the HQ.", shows at the
top centre for 4 s; it sits outside `UI/Hud/Box` and hides when the night ends.

**M14** added the objective tracker, the ability bar, the pick-up toast and the hint card as their own `UI` nodes
(§9 "The UX redesign (M14)"); the 122×51 panel is unchanged, and the first-light notice moved down, under the
tracker.

### Combat feedback and debug tools
**As built in M8** (`systems/combat/fx/`, `core/camera/`; M8 plan D13, D15). Code-drawn greybox only:
- **`CombatFeedback`** (in `Main`) follows `EventBus.hit_landed`: a hit flash of the hurtbox's
  `flash_visual` (0.08 s; its material is swapped and restored), hit-stop on hits Adrian lands, whole-pixel
  screen shake (2 px for 0.2 s on hits to Adrian, 1 px for 0.12 s on heavy hits he lands) and a few 1×1
  sparks. Flash and hit-stop are timed in real time and the node runs while paused, so a flash always
  finishes; hit-stop ends at once when a menu opens or the tree pauses, restoring the time scale it replaced.
- **Screen shake** (`ScreenShake`, pure; `WorldCamera.shake`): added after the pixel snap, so the camera
  still sits on whole pixels; shakes never stack. `shake_enabled` is the debug menu's toggle until the
  options menu (M18).
- **Debug builds only:** `HitboxOverlay` (off by default) draws active hitboxes and hurtboxes, and
  `CombatClockCounter` runs the session's `CombatClock` (§11). The debug menu's third page, **Combat**,
  shows the clock ("Combat 42 s of 300 s (14%)"), Blood with its number and buttons for 0, 50 and full,
  Health with "Health full", "Health -25" (never below 1) and an invulnerability toggle (reason
  `&"debug"`), and the shake and overlay toggles.

### Audio (M12)
**As built in M12** (`systems/audio/`, `content/audio/`; M12 plan G1–G7; direction: GDD §1A.3a, Art Bible
§14). Two halves: the **`Audio` autoload** (§7) plays ids and knows nothing about gameplay; the
**`AudioDirector`** node in `Main` decides what plays when. Every number below is a constant the lead set
**`[PROPOSED]`**, to be tuned by ear at M14; every volume in the content is `[PROPOSED]` too (Art Bible §14.7).

- **Buses** (`default_bus_layout.tres`): Master, with Music, Ambience and SFX sending to it. UI sounds use
  SFX. A volume of 0.0 mutes its bus; Mute mutes Master (§6.6).
- **Music never overlaps** (owner, M12; `MusicFader`, pure, stepped in tests): **one** music player. A change
  fades the playing track all the way to silence (`MUSIC_FADE_OUT` 1.2 s), and only then loads the new one and
  fades it in (`MUSIC_FADE_IN` 1.8 s): the track changes only at gain 0. **Entering combat uses the fast pair**
  (0.4 s out, 0.6 s in): faster, never a cut. Asking for the playing or the waiting track does nothing; asking
  again for a track that is fading out turns it back up from where it is. A new track starts from its
  beginning. A track that doesn't loop (`mus_dawn`) ends in silence and sends `music_finished`; the director
  doesn't react to it, so after the dawn piece (about 54 s) the report stays silent until it closes.
- **Ambience layers** (`AmbienceMixer`): one player per wanted loop. A change fades the layers no longer
  wanted out and the new ones in over `AMBIENCE_FADE` (1.5 s); layers may overlap; a layer wanted before and
  after is untouched. Ambience always loops (its player restarts on `finished`, whatever the import says).
- **Effects** (`SfxPool`): a fixed pool of **8 non-positional** players (UI and other flat sounds) and **16
  positional** `AudioStreamPlayer2D`s (fading out about one screen width, 640 px, from the listener). A sound
  is positional when its `SoundData` says so and the caller gives a position. Past the pool, the oldest voice
  of that kind is taken over. Per id: **round robin** over its streams and pitch steps (no randomness),
  **`max_voices`** (a new one past it is skipped) and **`min_interval_ms`** (the same id sooner is skipped),
  both timed on **the pool's own clock**, moved by `advance()`, never the wall clock. A voice ends after its
  stream's length divided by its pitch.
- **Ducking:** while ducked, Music and Ambience play **−8 dB** (`DUCK_DB`) quieter, sliding over **0.3 s**
  (`DUCK_FADE`); effects never duck. The director ducks while **any conversation or any menu** is open (every
  `menu_opened` id: pause, audio, save, load, journal, debug, the HQ screens), **except the dawn report**,
  whose music is its point. The inspect notice doesn't duck.
- **Pause:** `Audio` runs while the tree is paused, so music, ambience, ducking and non-positional effects
  (menu sounds) go on under the pause menu. The positional players sit under a pausable node, so the world's
  sounds pause with the world, their remaining time too. The `AudioDirector` pauses with the tree, so the
  combat hold doesn't run down while paused.
- **Which music** (`MusicRules`, pure, table-tested), in priority order: **(1)** the dawn report is open
  (`NightCycle.dawn_reported` until `menu_closed(dawn_report)`) → `mus_dawn`; **(2)** combat: any enemy in
  `Enemy.ENGAGED_GROUP` (`enemies_engaged`), and for **3 s** (`COMBAT_RELEASE_SECONDS`) after the last one
  leaves it → `mus_combat` (fast fades in; the normal fades out, so calm returns gently); **(3)** the
  location's music, or silence if it has none. First light and leaving the HQ are effects, not music changes.
- **Locations** (`SceneRouter.location_changed`): the location's `LocationAudioData` gives the music, the
  ambience layers and the footstep surface. A location without one plays nothing (a warning). A location
  change drops any combat hold, so combat music never follows Adrian through a door. The demo's six profiles
  are in Art Bible §14.7.
- **Footsteps** (`FootstepCadence`, pure): a step every stride walked, the stride being the walk speed × 0.3 s
  (one footfall of the 10 fps walk cycle; 16.8 px at 56 px/s), the first one half a stride after starting;
  **none while standing still or walking into a wall** (no distance, no step) and none across a jump of more
  than 16 px (a placement). Only in `Player.State.MOVE`, on the location's surface (stone or wood). The dash
  cue plays on entering `DASH` (M12; since M14 Blood Veil's cue comes from `BloodVeil.veiled`, and `DASH` has none).
- **No gameplay script was changed for audio** (plan G1). The director connects to signals that already exist:
  autoload signals when it enters the tree, and actors as they enter it (`SceneTree.node_added`, through
  `AudioActorCues.attach`; each node once, however often it re-enters). Its dependencies (`audio`, `router`,
  `night_cycle`, `game_state`, `headquarters`, `loading_check`, `player`) are injectable for tests;
  unset, they are the autoloads and the `player` group. It changes no game state.
- **Loads are quiet:** the cues derived from state changes (leaving the HQ, the forced retreat, pick-ups,
  building) don't play while `SaveManager.is_busy()`, so restoring a save never sounds like playing it.

**The event → sound map** and each cue's **visual counterpart** (owner, M12: essential gameplay information
never depends on audio alone; captions come in M18). Positional cues play at the position given.

| Event (source) | Sound id | Visual counterpart |
|---|---|---|
| A location's music and ambience (`SceneRouter.location_changed`) | its profile's | The location itself (mood only) |
| Enemies engaged, plus the 3 s hold (`enemies_engaged`) | `mus_combat` | The enemies, their poses and alert glyphs (mood only) |
| The dawn report open (`NightCycle.dawn_reported`) | `mus_dawn` | The dawn report (`ui/hq/dawn_report.gd`) |
| Walking in `MOVE` (the director watches Adrian) | `sfx_step_stone` / `sfx_step_wood` | The walk animation (`actors/player/player_animator.gd`) |
| Blood Veil (`BloodVeil.veiled`, at the destination; M14, replaces `sfx_dash` and `sfx_shadow_step`) | `sfx_blood_veil` | The dissolve and reform frames, the mist puffs (`systems/abilities/veil_mist.gd`), the cooldown ring, the ability bar |
| A swing (`PlayerMelee.swing_started`); the combo's third step | `sfx_swing_light`; `sfx_swing_heavy` + `sfx_vox_effort` | The code-drawn swing (`actors/player/player_melee.gd`) |
| A hit (`EventBus.hit_landed`): a bolt (`DamageInfo.BOLT`), otherwise melee | `sfx_blood_bolt_hit` / `sfx_hit` | Hit flash, sparks, hit-stop, shake (`systems/combat/fx/combat_feedback.gd`, `hit_flash.gd`, `hit_sparks.gd`) |
| Adrian hurt (his `Health.damaged`, not the killing hit) | `sfx_player_hurt` + `sfx_vox_hurt` | Crimson hit flash, shake, the HUD's Health bar (`ui/hud/hud.gd`) |
| Adrian dies (`EventBus.player_died`) | `sfx_player_death` | The Night 6 tint (`player_animator.gd`), then the respawn fade |
| An enemy hurt (its `Health.damaged`, not the killing hit) | `sfx_enemy_hurt` | Its hit flash |
| An enemy killed in combat (its `Health.died`; a fed-on enemy is quiet) | `sfx_enemy_death` | The lying pose (`actors/enemies/enemy_look.gd`, `enemy_visuals.gd`) |
| **An enemy's wind-up** (`Enemy.state_changed` to `WIND_UP`) | **`sfx_enemy_windup`** (no other id uses its files: the audio lint) | **The raised-arm pose and the 1 px strike outline** (`actors/enemies/strike_telegraph.gd`), plus the Senses rim |
| A guard's alert rising (`Guard.alert_changed`; calming is quiet) | `sfx_guard_suspicious` / `sfx_guard_alarmed` | The "?" / "!" glyph (`actors/enemies/alert_glyph.gd`) and the sight cone (`sight_cone.gd`) |
| Blood Bolt cast (`BloodBoltAbility.cast`) | `sfx_blood_bolt_cast` | The projectile (`systems/abilities/blood_bolt_projectile.gd`), the HUD's Blood bar |
| A Blood Bolt breaks a wind-up or strike (`Enemy.interrupted` with source `blood_bolt`; M14) | `sfx_bolt_interrupt` (at the enemy) | The enemy's flinch (`interrupted_<row>` frames, `enemy_visuals.gd`), the bolt's impact |
| Blood Frenzy begins / ends (`BloodFrenzy.activated` / `ended`, not when interrupted by death, a door or a load; M14) | `sfx_frenzy_start` / `sfx_frenzy_end` | The ground ring (`frenzy_on.png` / `frenzy_off.png`), the aura, the ability bar's timer |
| Predatory Grasp (`PredatoryGrasp.grasped`, at Adrian; the enemy's `pulled`, at the enemy; M14) | `sfx_grasp_reach`; `sfx_grasp_pull`, or `sfx_grasp_resist` when it moved 0 px | The tendril, claw and bind (`predatory_grasp.gd`), the enemy's flinch |
| A refused ability press (any node's AbilityStatus `use_refused`; M14) | `sfx_ability_refused` (non-positional) | The slot's shake and the reason's word (`ui/hud/ability_bar.gd`) |
| Dialogue text typing (`TypingTicks`, from `ui/dialogue/dialogue_box.gd`; M14; off with the "Text sounds" setting) | `sfx_text_tick` | The text itself (mood only) |
| Feeding begins (`Feedable.feeding_started`) | `sfx_feed` | Both stand still; on finishing, the HUD's Blood bar fills and the target lies down |
| Enhanced Senses on / off (`EventBus.senses_changed`) | `sfx_senses_on` / `sfx_senses_off` | The dimming shader and rims (`systems/abilities/enhanced_senses.gd`) |
| An interaction (`Interactable.interacted`, not a door, inspectable or save point) | `sfx_interact` | Whatever it opens (a facility slot's prompt or notice) |
| A door used **and a transition starting in the same frame** (`SceneRouter.transition_started`) | `sfx_door` | The fade (`ui/transition/screen_fade.gd`) |
| An inspect notice (`EventBus.inspect_requested`; not when an interaction already clicked that frame) | `sfx_inspect` | The notice (`ui/notice/inspect_notice.gd`) |
| A save point used (`EventBus.save_point_used`) | `sfx_save` | The save menu (`ui/menus/save_menu.gd`) |
| A new item held (a `GameState.changed` whose items gained one; not during a load) | `sfx_pickup` | The notice or line that gave it, and the journal's items (`ui/journal/journal.gd`) |
| A new facility built (a `Headquarters.changed` whose facilities gained one; not during a load) | `sfx_build` | The facility appears (`world/components/facility_visual.gd`) |
| Leaving the HQ at dusk (phase dusk → night; not during a load) | `sfx_night_begin` | The HUD's night row: "Night" and its bar (`ui/hud/hud.gd`) |
| First light (`NightCycle.first_light`) | `sfx_first_light` | The HUD notice "First light. Get back to the HQ." and the phase word (`ui/hud/hud.gd`) |
| The forced retreat begins (the night clock reaches 0 at night away from the HQ, `clock_changed`; once a night) | `sfx_forced_retreat` | The fade home and the dawn report's "The sun forced you back to the HQ." (`ui/hq/dawn_report.gd`) |
| Menus (`UiSounds`) | `sfx_ui_move`, `sfx_ui_confirm`, `sfx_ui_back`, `sfx_ui_open` | The menu's cursor and screens (§9 "Menus") |

**Known limitations** (M12 is not accepted by the owner yet): no captions (M18); `audio_manager.gd`
(320 lines), `build_m12_audio.gd` (336) and the audio lint (350) are a little over the ~300 guideline, and
`debug_menu.gd` grew to about 391; the visual counterparts above are recorded here from the code, and no M12
unit test checks them (QA's real-game scenarios are in plan §5); Claude cannot listen, so every choice of file and every volume waits for the owner's ear at M14 (Art
Bible §14.7).

### The vertical slice (M13)
**As built** (M13 plan H1, H2, H8, H10; `[PROPOSED]` content, reviewed by the owner at M14).

**The title screen** (`ui/title/title_screen.gd`, `TitleScreen`) is `run/main_scene`: the game's name, then
New Game, Continue and Quit in a fixed 144×74 panel. Keyboard and gamepad through `MenuInput`; `cancel`/`pause`
move the cursor to Quit; UI sounds through `UiSounds`; it plays `mus_hq`. Continue is dimmed and skipped when
no save can be loaded, so the layout never changes. New Game asks first when any save exists, damaged ones
included ("Your saves stay, but the autosave will be replaced.").

**New Game** (`ui/title/game_start.gd`, `GameStart.begin_new_game`), before Main exists:
1. `reset_to_fresh_start`: `GameState.reset()` (every manager's `reset()`, §7), then
   `SaveManager.clear_last_checkpoint()` and `SaveManager.reset_playtime()`, then `SliceEndCard.reset_session()`.
   Saves on disk are never touched.
2. `GameState.set_night(start_night)`, then, with `start_at_dusk`, dusk: a `night_cycle` section (phase dusk,
   the clock full and stopped, nothing planned, no records) passed through `NightCycle.validate_save_data` and
   `load_save_data`, so New Game needs no new `NightCycle` API. If it is refused, the opening night is kept and
   an error is logged.
3. `opening_consequence` through `GameState.apply_consequence` (source `new_game`), last, so it is recorded on
   the new game's night.
4. `make_main`: a `main.tscn` instance with `start_location`/`start_spawn` overridden, the end card added, made
   the current scene with `change_scene_to_node`.

**Continue** loads the newest `READY` or `BACKUP` slot of any slot, the autosave included
(`GameStart.newest_of`; ties keep the earlier slot). Main gets `start_slot` and loads it instead of its start
trip. If `SaveManager.load_slot` refuses it (the file vanished or is damaged), `start_slot_refused` calls
`GameStart.return_to_title`: back to the title with "That save could not be loaded.", never the demo street.

**The title's settings and saves rule** (Main's M12 rule, §6.6). Only as the scene the game started with does the
title point `Audio` at `user://settings.cfg` and read it (never write it), and only when no path is set yet;
Main, swapped in later, finds the path set and leaves it. A title a test instances never touches the real file.
It reads save slots or starts a game only as the started scene, or while `SaveManager.save_dir` begins with
`user://test_saves/` (`may_use_saves`). Without an injected `scene_switcher` it changes scene only when it is
itself the current scene.

**`NewGameData`** (`core/main/new_game_data.gd`; content `content/story/new_game.tres`; never changed at run
time). As authored: `start_location` `loc_demo_hq`, `start_spawn` `rest`, `start_night` 1, `start_at_dusk` true,
`opening_consequence` `csq_slice_new_game` (sets `flag_slice_active` and `flag_slice_work_pending`), `end_flag`
`flag_slice_dawn_passed`, and the end card's `end_title` and `end_lines`. If the file is missing, New Game uses
Main's defaults with no opening consequence and warns once.

**The end-of-slice card** (`ui/title/slice_end_card.gd`, `SliceEndCard`, menu id `slice_end`). It opens when the
dawn report closes (`menu_closed` with `DawnReportScreen.MENU_ID`) while `end_flag` is set. "Continue playing"
(first; also `cancel`/`pause`) closes it at dusk; "Return to title" changes to the title scene. It pauses the
tree and sends `menu_opened`/`menu_closed`, so the clock holds and input is blocked like any menu. **Once per
session** (a static flag, memory only): New Game and Continue each reset it, so a continued game past the end
flag shows the card again at its next dawn report (by design). A fixed 400×240 box.

**Input tokens in inspect lines** (plan H10, D9). `InspectNotice` passes each page through
`InputGlyphs.fill_action_tokens(text, device)`: `{action_name}` (an InputMap action name, lower case,
`[a-z0-9_]+`) becomes that action's binding for the last-used device, "[F]" or "(A)", and changes with the
device. A token that names no action, or has no binding for the device, stays as written, with one warning per
token. Adrian's notebook in the HQ uses `{interact}`, `{attack}`, `{dash}`, `{senses}`, `{feed}`,
`{blood_bolt}`, `{shadow_step}` (M14: `{shadow_step}` replaced by `{predatory_grasp}` and `{blood_frenzy}`, plus
`{journal}` and `{pause}`; `{dash}` reads as Blood Veil). The dialogue box does not fill tokens; since M14 the hint
cards and the toast do.

**Export** (plan H8). `export_presets.cfg` holds one preset, "Windows Desktop" (`all_resources`), exported to
`builds/windows/BloodAndSovereignty.exe` and `.pck` (`/builds/` is git-ignored). It excludes `tests/`, `tools/`,
`addons/gdUnit4/`, `docs/`, `reports/`, `art_source/`, `builds/`, every `*.cs` file and the three Dialogue
Manager scenes that use them (`ExampleBalloon.tscn`, `SmallExampleBalloon.tscn`, `DialogueLabel.tscn`); with
the addon's C# files included the export reported 19 errors (plan §5). `tools/build/export_windows.ps1` runs the
headless `--export-release` with `$env:GODOT_BIN` (or `-Godot`), logs to `export.log` beside the output, and
prints the file sizes or the failure. **The exported game shares the project's user folder** (the owner's saves
and `settings.cfg`), so it is never launched from the project: QA runs it only from a renamed project copy,
whose build gets its own user folder.

**Guards** (`tests/m13/flow_title_settings_guard_test.gd`, beside the M12 guard): a title instanced by a test
leaves `Audio.settings_path` as it was; without a switcher it starts nothing; outside a test save folder it reads
no slot and starts nothing; no file under `tests/` or `tools/` naming the title uses the started-scene calls; no
runner (`.py`, `.ps1`, `.cmd`, `.bat`, `.sh`) launches `--path` without `--scene` or names the title, except the
export script on its `--export-release` lines; no script outside `ui/title/` changes scene to the title; the
title, `GameStart` and the end card never save settings; the main scene is the title.

**Known limitations:** `title_screen.gd` (372 lines), `build_slice.gd` (472) and `build_m13_slice.gd` (369) are
over the ~300 guideline. Loud or quiet is read only from the quay guards' `defeat_consequence` (plan H10, D4):
an alarm followed by a feed or an escape counts as sneak.

### The UX redesign (M14)
**As built** (M14 plan E1–E13, §4A, §5; the owner's R1–R20 of 2026-11-07; design in GDD §1A.3a, §8, §9, §12.4.8
"As built (M14)"). Every number is an export or constant, `[PROPOSED]`; every new asset is `candidate`. **Not accepted by
the owner yet.** No new save section and no `SAVE_VERSION` change [SUPERSEDED by addendum 3: version 7, below]: hint, visited and "stays down" state are registered
story flags.

**Guidance** (`systems/guidance/`; plan E2–E5):
- **`GuidanceDirector`** (a node in `Main`, beside the `AudioDirector`) listens only to signals that already exist, so
  no gameplay script calls it. It sets the **objective tracker**'s line on any quest, story or night change
  (`GuidanceSteps.tracker_line`, pure: at dusk the board, then the planned operation and its place; otherwise the
  active quest's next step, else tonight's operation, else "Return to the HQ…"). It pushes a **pick-up toast** for each
  item newly held (a `GameState` snapshot diff; not while `SaveManager.is_busy()`), then sends `item_gained` or
  `document_gained`. It offers **hints** on an event in `EVENTS` or a `HintZone`'s `entered(hint_id)`. On each
  `location_changed` it sets `flag_visited_<location_id>` when that flag is registered.
- **Gated to the slice:** guidance changes story state (hint and visited flags) only while `gate_flag`
  (`flag_slice_active`) is held, so the demo and its tests are unchanged.
- **A hint shows** when the gate flag is held, its `flag_hint_…` is not set, it isn't already waiting, the "Hints"
  setting is on (`[guide] hints`, read from the file each time, §6.6) and its conditions hold. It is recorded as seen
  through `GameState`'s flag API when the card really shows it (`GuidanceCard.displayed`). `GuidanceAbilityWatch`
  reads only `AbilityStatus` and turns it into `enemy_grasped`, `frenzy_started` and `blood_below_cost`.
- **`HintZone`** (`world/components/hint_zone.gd`): an `Area2D` on `trigger` that sends `entered(hint_id)` when the
  player walks in; it knows nothing about hints. The slice builders place ten.
- **`GuidanceCard`** (`ui/notice/`): the toast (top right, 4 s) and the hint card (left, under the HUD, 7 s). One entry
  at a time, timed in unpaused play, with 0.25 s fades; never takes input or pauses; hidden, with its time held, while a menu or a
  conversation is up; fills `{action}` tokens for the last-used device; fixed size, long text clipped.
- **`ObjectiveTracker`** (`ui/hud/`): a fixed 494×21 panel right of the HUD panel; a new line fades out and in over
  0.2 s (opacity only); hidden while empty and under menus, conversations and inspect notices.
- **The journal** (`ui/journal/journal.gd`): a fixed 600×320 box, five tabs chosen with left and right: Objectives
  (`JournalView` plus the next step and tonight's operation), Notes and Pocket (`JournalItemsView`: `DOCUMENT` items,
  read in full; `EVIDENCE`/`KEY` items with description, `purpose`, `found_at`), Abilities and Map. The last two are
  **`JournalPageHost`**s (584×266): each loads its page scene once (`ui/hud/ability_page.tscn`,
  `ui/map/gravenholm_map.tscn`), calls `open_for(&"journal")` or `show_page(device)` when the tab shows, and while the
  player is "in" the page hands it the arrows and `interact` through `handle_action(action) -> bool`.
- **The operations board** (`ui/hq/operations_board.gd`) shows a fixed paragraph on what planning does
  (`PLANNING_EXPLAINED` at dusk, `PLAN_EXPLAINED` after); the planning rules are unchanged.
- **The interaction rule** (E7; `tests/m14/world_interaction_lint_test.gd`): in each of the slice's story states, every
  offered interactable in the HQ, the quay and the warehouse has a visible result (a line, a conversation that opens on
  a line, a registered door target, a save spawn, a known HQ screen), and no two offered interactables share a point
  of use. **`Interactable.used_verb` / `used_when`** swap the verb (for example "Read again") once the conditions hold,
  re-checked on every `GameState` change.

**Abilities** (`systems/abilities/`, children of `player.tscn`; plan §4A, E1, E12, E13):
- **The `AbilityStatus` contract** (`ability_status.gd`, `RefCounted`): each ability is a node in the group
  `player_ability` with `get_status() -> AbilityStatus` (cheap, called every frame), the signal
  `use_refused(reason)` and a `hud_order` export. A status carries `id`, `display_name`, `action`, `blood_cost`,
  `drain`, `cooldown_total`/`cooldown_left`, `active`/`active_left`, `unavailable_reason` (`blood`, `cooldown`,
  `blocked`, `no_target`, `busy`, or empty) and `summary`. The bar, the journal page, the guidance and the refused
  sound read only this.
- **The six nodes**, in bar order: `Feeding` (0), `EnhancedSenses` (1, in `Main`), `BloodVeil` (2), `BloodBolt` (3),
  `PredatoryGrasp` (4), `BloodFrenzy` (5). **Removed:** `Dash`, `ShadowStep`, `DashRules`, `ShadowStepRules`,
  `ShadowFlicker`, `PlayerDash`, the `shadow_step` action; `tests/m14/combat_shadow_step_gone_test.gd` fails on any
  of them or on "Shadow Step" named in game files outside comments.
- **One action per frame** (`Player._read_combat_input`), in this order: Blood Veil (also out of a swing; a buffered
  press counts), attack, Blood Bolt, Predatory Grasp, feeding. Frenzy is a buff: a press toggles it in any state that
  reads input. A press of Bolt, Grasp or Feed while hurt, feeding, veiled or recovering is refused as `busy`.
- **Blood Veil** (`BloodVeil` on `BloodVeilRules`, pure): the destination is the M8 teleport's rule (the feet cast
  against walls only, then back a pixel at a time to a free whole-pixel spot at least 4 px away; none: `blocked`). The
  travel lasts 0.22 s for the full 72 px (shorter for less, never under 0.1 s), eased out; DASH state throughout;
  invulnerable (`&"blood_veil"`) as mist and for 0.1 s after the reform; 15 Blood; the 1.6 s cooldown starts at the
  reform and is drawn as a ring at the feet that pulses when ready. **The buffer:** a press that can't start (Adrian
  busy, the cooldown's last 0.15 s) is kept for 0.15 s and refused only if it expires unused; a press that can never
  start in time is refused at once. Signals `veiled(from, to)` and `reformed(at)`.
- **Blood Frenzy** (`BloodFrenzy` on `BloodFrenzyRules`, pure): needs the whole 30 Blood to start; pays it a whole
  point at a time in step with the 6 s run; ends on expiry, a second press, no Blood to pay, or `interrupt()` (death,
  respawn, load, door); the 8 s cooldown starts at every end. `PlayerMelee` reads `rules` for 1.35× swing speed and
  1.2× damage (rounded half up). It holds while input is blocked. Nothing is saved. Signals `activated`, `ended(reason)`.
- **Predatory Grasp**: `GraspTargeting` (pure) orders the enemies within 96 px and 50° of the aim, nearest first
  (ties by y, x, index); the node takes the first with a clear line (`Enemy.has_line_of_sight`). 15 Blood, 4 s
  cooldown, then the tendril grows for 0.12 s and calls `pull_toward` to a point 12 px in front of Adrian. A hit or
  death before then lets go (Blood spent). Signal `grasped(target, moved)`.
- **Feeding** (`feeding.gd`, `feedable.gd`): `Feedable.blood_gain` / `health_gain` per target (defaults 40 / 25);
  after `finish()` `was_fed()` is true for good, whatever its owner sets `available` to. Its status is available only
  with an open target in reach (else `no_target`, shown as waiting, not dimmed).
- **Blood Bolt**: unchanged numbers; each frame before the hurtboxes take their hits, the projectile calls
  `Enemy.interrupt(&"blood_bolt")` on the first enemy it overlaps that is winding up or striking. A2's flight and
  impact sheets replace the code-drawn diamond; a three-pixel aim line shows while an enemy is in the fight.
- **The ability bar** (`ui/hud/ability_bar.gd`, `ability_bar_slot.gd`): bottom left, up to six fixed 38×42 slots,
  rebuilt only when the group changes; keys for the last-used device; refusals shake the slot and show the reason's
  word for 1 s; hidden under menus, conversations and notices. **`AbilityPage`** (`ui/hud/ability_page.gd`): a fixed
  584×266 grid of cards and a "How they combine" line, hosted by the journal.

**Enemies** (`actors/enemies/`; plan E10, §4A):
- **API** (the contract Bolt and Grasp use): `interrupt(source) -> bool` cuts a wind-up or strike short (HURT, no
  strike) and flinches; `pull_toward(point, max_distance) -> float` moves the feet toward `point` along a path cast
  against `world`, on whole pixels, over 0.15 s, by `PULL_SHARE[grasp_resistance]` (1.0, 0.5, 0.0), then the grasp's
  reaction (light: staggered for `grasp_stagger_seconds` 1.2; medium: interrupted; heavy: a flinch) and returns the
  distance. Signals `interrupted(source)`, `pulled(moved)`.
- **Exports the builder sets** (renaming one fails the build, as since M8): `absent_when_flag` (held when the enemy
  enters the tree: it is freed at once and never thinks, joins `enemies` or stays feedable; a flag set while the scene
  runs changes nothing), `feed_blood_gain`, `feed_health_gain` (-1 keeps the `Feedable` default) and
  `grasp_resistance` (0 light, 1 medium, 2 heavy; `brawler.tscn` 1, `guard.tscn` 0). The slice: quay guards 35 / 20 and
  `flag_slice_quay_guard_a_down`/`_b_down`; hold keepers 45 / 30 and `flag_slice_keeper_west_down`/`_east_down`, each
  set by both the feed and the defeat consequence.
- **`EnemyStance`** (pure, table-tested): CALM, SUSPICIOUS (a guard's suspicion, or `RETURN`), ALERT (any fighting
  state, or alarmed), with `COLOURS` Night 7 / Candle 4 / Crimson 4, the alert glyph and the animations to try
  (`patrol`/`look`, `suspicious`, `run`/`alert`, falling back to M13's `walk`/`idle`). `EnemyVisuals` plays them and the
  flinch (`interrupted_<row>`). Presentation only: perception is unchanged.
- **`AwarenessRing`**: a brawler's dotted ring at `aggro_range` in its stance colour, with the glyph; fully shown
  when Adrian is within 24 px of its edge, gone 96 px out; hidden in the fight.
- **`TakedownCue`** (`actors/player/takedown_cue.gd`): the target is exactly `FeedingAbility.find_target`'s, and only
  an unaware one (a staggered target gets none), only while Adrian is in IDLE or MOVE. The enemy gets a rim
  (`EnemyVisuals.set_takedown`), A2's glint 36 px above its feet and the prompt with the feed key 60 px above.
  **`EventBus.takedown_available(enemy)`** is sent once per opportunity.

**Enhanced Senses** (plan E12; `enhanced_senses.gd` and the world components):
- **Enemies through walls:** `SensesFigures` outlines every enemy within `enemy_radius` (128 px) of Adrian's feet, in
  its stance colour, fading over the last 16 px, as a **`SensesSilhouette`**: a mirror of the sprite's current frame on
  the rim layer drawn as the 1 px inner edge (`senses_silhouette.gdshader`). Characters registered with
  `add_figure` (a `SensesHighlight` of kind KEY on a `CharacterBody2D`) are outlined the same way.
- **Rim kinds** (`SensesRim.Kind`): `CLUE` (evidence; Crimson 4→5 with particles, as since M7) and `KEY` (an
  interactable that matters; Candle 5→6, no particles), set by `SensesHighlight.kind`.
- **`SensesTrail`**: `points`, `spacing`, `style` (`DROPS` or `DRAG`), drawn in Crimson 4 and 3 on the rim layer in a
  fixed pattern, hidden under a character's body; a `PresenceCondition` child gates it.
- **`SensesReveal` options:** `stays_found`, `find_radius` (48), `found_flag`, `found_consequence`: once sensed it
  stays shown and usable with Senses off; with a flag, across saves.
- **`SensesNote`**: `senses_note` (at most 48 characters, no digits), `conditions` (the closed list; the first note
  whose conditions hold shows), `radius`, `offset`; drawn in Bone 2 on the rim layer. The lint is
  `tests/m14/senses_note_lint_test.gd`. The slice has 13, written in `tools/world/slice_texts.gd` `SENSES_NOTES`.

**The map** (`ui/map/**`, `content/world/gravenholm_map.tres`; plan E8): `MapKnowledge` (pure; reads state only
through callables) gives a district's holder as CONFIRMED (its `confirm_flag`, or `Factions.intel_tier` reliable or
excellent), RUMOURED (limited, and `rumoured` or `rumour_flag`) or UNKNOWN, the line in words, the known and visited
places, and the mission lines (`missions_from`: the first open objective of an active quest through
`objective_places`, and the planned operation at its location's place). `MapCanvas` draws it at 1:1 from A3's
illustration, district mask, icon atlas and overlay tiles (greybox shapes without them). `GravenholmMap` is a fixed
576×244 control (the 400×224 map, an info column, a legend) with the host contract `open_for(context)`,
`handle_action(action)`, `selection_changed`, `move_hint(device)`. **`MapScreen`** (an `HqScreen`, menu id `map`, a fixed
592×296 box) opens on `EventBus.map_requested`, only at the HQ; `interact` opens the politics screen over it. Nothing on
the map changes game state, and no number, attribute or relation is read (Q-51).

**Audio** (plan E9; §9 "Audio (M12)" table above): `amb_room` is now Ylmir's rain loop (the ticking clock's file and its
ledger row are deleted); the HQ plays `amb_fire` + `amb_room`, the study and the warehouse `amb_room` (the warehouse also
`amb_harbour`). **`amb_fire` plays only while a fire is visible:** the `AudioDirector` keeps it in the layers only while a
visible node of `AudioIds.FIRE_SOURCE_GROUP` (`audio_fire_source`) is in the current location, re-checked every frame;
a `FireplaceFire` joins that group as it enters the tree. **`TypingTicks`** (pure): only letters and digits count; the
first one ticks, then one per 3, never sooner than 60 ms after the last; nothing after `stop()`; `Audio` skips
`sfx_text_tick` while "Text sounds" is off. **Ids:** removed `sfx_dash`, `sfx_shadow_step`; added `sfx_blood_veil`
(Ogrebane's teleport, Shadow Step's old sound), `sfx_text_tick`, `sfx_frenzy_start`, `sfx_frenzy_end`,
`sfx_grasp_reach`, `sfx_grasp_pull`, `sfx_grasp_resist`, `sfx_bolt_interrupt`, `sfx_ability_refused`, all from packs
already in use.

**World components** (`world/`; plan E6, E7, E11):
- **`StoryExit`** (a `PresenceCondition`): on arrival it acts at once; when its conditions stop holding in play it waits
  for no conversation to be open, then plays `mode` WALK (the `Npc` walks `walk_path` with its hook off and its body not
  solid, fades out over `vanish_seconds`) or FADE (input held as `&"story_exit"`, a fade to Night 1 on layer 20, the
  `reveal` / `conceal` nodes swapped behind it, then `after_dialogue` at `after_title`). The Factor has two: the back
  stair (`flag_slice_factor_deceived`, WALK) and his death (`flag_slice_factor_dead`, FADE, the aftermath).
- **`FacilityVisual.shown_until_built`**: nodes shown until the facility is built (the HQ's build site, which replaced
  the flat 40×14 slot mark the owner called the "black mat").
- **`FireplaceFire`** (`world/props/fireplace_fire.gd`): A1's 6-frame 64×64 sheet at 10 fps as two sprites in step (one
  through `prop_glow.gdshader`), and a `PointLight2D` whose energy follows each frame's fire pixels within 8%; nothing
  random. `Sorted/FireplaceFire` in `loc_demo_hq`.
- **`MapTable`** sends `map_requested` (verb "Study").

**The world builder is all or nothing** (`tools/world/build_demo.gd`): a `Logger` counts every error the engine
reports during the build (a script error in a layout, a `push_error`, a failed load); on any, every file it wrote is
put back as it was, every file it created is removed, and it prints `BUILD_DEMO FAILED` and exits 1. `--dry-run` builds
in memory and writes nothing; `--fault=<stage>` (dry runs only: `resources`, `hq`, `docks`, `warehouse`) causes a
deliberate error to prove the guard (`tests/m14/world_builder_guard_test.gd`). M14 found the old builder printing OK
after a script error had cut a location short.

**Hidden, silent runs** (`tools/qa/hidden_run.py`; owner's data-safety rule): every non-headless run goes through it.
It starts Godot on the hidden desktop `BasHidden` (never switched to), always with `--audio-driver Dummy` (another
driver is refused), in a kill-on-close job with a hard timeout; input only as posted key messages to the game's window,
pictures only by `PrintWindow`; if any window of the run becomes the foreground window, the run is killed and fails.
**The child's `APPDATA` is always a sandbox** (a temporary folder per run, deleted afterwards unless `--keep-sandbox`;
an explicit `--env APPDATA=<dir>` is kept), so `user://` is never the real user folder even if a harness forgets to
redirect `SaveManager`; `run.user_dir` is `user://` while the run lives. **Refused (exit 2, nothing launched):** an exe
under `builds/windows`, the editor or project manager, an `APPDATA` equal to or above the real one, a bare scene or
resource argument, more than one `--scene`/`-s`/`--script`, and a run that starts neither a `res://tests/` or
`res://tools/` scene nor an exported build (an exe with its `.pck`). `--self-test` prints `HIDDEN_RUN_SELF_TEST PASS`.
Windows only; keys carry no modifier state; no mouse input. (The tool was still changing during this documentation
pass: its docstring is authoritative.)

**Known limitations:** scripts over the ~300 guideline: `enemy.gd` (516), `journal.gd` (493), `player.gd` (365),
`enhanced_senses.gd` (351), `audio_settings_screen.gd` (350), `guidance_director.gd` (335), `enemy_visuals.gd` (328),
`map_canvas.gd` (327), `blood_veil.gd` (315), `gravenholm_map.gd` (309), `ability_bar_slot.gd` (301), and the builders
(`build_demo.gd` 905, `build_slice_docks.gd` 679, `build_slice.gd` 669). Shadow Step's planned non-combat uses (now Blood
Veil's) are not built. `tools/qa/__pycache__/` is not git-ignored. No physical controller has been tested.

---

**As built: addendum 2** (M14 plan §4B, F1–F10; owner, 2026-11-08). Not accepted by the owner yet. There is no new save
section and no `SAVE_VERSION` change; new state lives in registered story flags.

**UI and style**
- **Visual hierarchy:** `PixelUi` carries the rules for every screen:
  - `Role` (PRIMARY, BODY, SECONDARY, OPTIONAL, STORY, INTERACTIVE, WARNING, COMPLETED, UNAVAILABLE, VAMPIRIC), set with `role_color` and `style_role`;
  - the type scale (`FONT_TITLE`, `FONT_HEADING`, `FONT_BODY`, `FONT_SMALL`);
  - `shade()`, a 1 px Night 1 shadow for text drawn over the world;
  - `card_style()`, a borderless card at 86% opacity.

  Screens style text by role, never by raw colour. Modal menus keep their frame; anything drawn over the world during play has no border.
- **HUD:**
  - Health and Blood are icon-led thin bars (`hud_icons.gd`). A gain pulses the bar and its icon for 0.7 s, with no numbers.
  - The night row is a crescent, the phase word and a 2 px bar.
  - The HUD is also hidden in dialogue.
  - The objective tracker is one right-aligned line. A new line shows for 3 s under "New objective", then settles.
- **Ability bar:** 24×35 slots. A Blood cost shows only when `blood_cost > 0`. The border shows only while an ability is active, refused or flagging a feeding opening.
- **Hint queue** (`guidance_card.gd`, `GuidanceDirector`; QA B2):
  - One card at a time, at most 2 waiting; when a third arrives, the oldest waiting one is dropped.
  - A card stays up 5 s.
  - A hint that has waited 8 s of unpaused play is dropped. That time keeps counting through dialogue.
  - A hint is re-checked just before it shows (hints on, its gate, not yet seen, its conditions).
  - A location change drops hints from elsewhere.
  - A dropped hint is never marked seen.
- **After the slice ends** (QA B4): the tracker reads `GuidanceDirector.FREE_ROAM` instead of hiding.
- **Overflow checks:** `tests/m14/fixtures/ui_overflow.gd` (`problems(root, view, tolerance)`) checks every screen on the 640×360 canvas. The window size only changes the integer scale.

**Journal** (F7): each tab places the same two scroll panes differently (`journal_layout.gd`).
- **Objectives:** a mission sheet built from `GuidanceSteps`.
- **Notes:** an index plus the full sheet. A note is marked read with `flag_read_<item_id>`, written only when that flag is registered.
- **Pocket:** tiles, with an icon per kind drawn by code (`journal_icon.gd`).
- **Abilities:** a card per ability. While the journal is open, every `AbilityStatus` reports BUSY because input is blocked, so the page shows what Adrian will find when he closes it.

**Map** (F6):
- A 400×224 plate and a district mask, drawn from text pixel maps (`art_source/map/draw_gravenholm.py`; superseded 2026-11-11 by `compose_gravenholm.py`, §4F).
- `map_overlay.gd` draws knowledge at run time:
  - confirmed: a 2 px two-tone ribbon in the house colours plus a wash;
  - contested: the ribbon alternates every 3 px;
  - rumoured: a broken ribbon plus a hatch;
  - unknown: faded.

  Water is never washed.
- One mission ring, on the current destination: the planned operation, else the first open objective that has a place on the map. Home is never ringed.
- Selection works by mouse (`select_at`), keyboard and gamepad. The info column scrolls with `map_info_scroll_up` / `map_info_scroll_down` (Page Up/Down, right stick).
- Intelligence appears in words, and only once the holder is named.

**Abilities** (F2, F4, F9):
- **Blood Veil:** `blood_cost` 0, cooldown 2.5 s; the press buffer is kept.
- **Enhanced Senses:** no cost and no drain. It turns on at 0 Blood and is switched off only by the player or when its context ends (dialogue, a menu, a location change, death). `SensesDrain` is unreferenced.
- **Feeding:** a single press commits to `feed_seconds` 0.6. A hit or an input block cancels it; releasing the key doesn't. Press to control measures 0.633 s.
  - Grab pose (draw-in 0.08 s), the bite flash with flecks, crimson motes streaming in (`feed_motes.gd`), and a gain ring at the end.
- **Claw combo:** `adrian_claw.png`, 9 frames (anticipation, rake, follow-through per row). The trail is three parallel streaks at chest height. A landed hit adds a rake mark and flecks (`claw_impact.gd`). An enemy flinches on every hit it survives. `MeleeCombo` timing, damage and knockback are unchanged and pinned.
- **Guard's cone:** hidden while he is being fed on, and shown again if the feed is cancelled.

**World** (F5, F8):
- **Interactor:** it offers a prompt, and acts on `interact`, only while Adrian is free (no input block; idle or walking) and only for visible objects.
- **StoryExit:** the captives (Bram last) and Ida walk out to the canal hatch and fade there (QA B3). Leaving the location mid-walk ends it quietly.
- **Townsfolk on the quay:** a lamplighter, a fishwife and two dockhands off shift. Each is an Npc with a line and no Feedable or Hurtbox.
- **Warehouse crew:** a tallyman and a loader, guards with feeding amounts and their own down flags (`absent_when_flag`). Each is a fight of its own, outside the keepers' notice.
- **No quay lookout:** the yard guards' alarm would pull a lookout into the gate fight.
- **New hints:** the bench, first light (an event), the roster, Build and the chart table / reports.

**As built: addendum 3 and the Blood decision** (M14 plan §4C, G1–G12; owner, 2026-11-08). Not accepted by the owner
yet.

**Saves and Blood (G3)**
- **Version 7.** `_migrate_6_to_7` drops `vitals` and records the slice quest's new first step,
  `obj_slice_hear_hanne`, as done in a save that already has the quest going.
- **No Vitals manager.** The `Vitals` autoload, `systems/combat/vitals_manager.gd` and the debug Blood controls are
  gone.
- **`AbilityStatus` has no Blood fields:** `blood_cost`, `drain` and `REASON_BLOOD` are removed.
- **Feeding restores Health only:** `Feedable.blood_gain` and `Enemy.feed_blood_gain` are removed.
- **The HQ's Blood reserve (`Headquarters`) is unchanged.** Turning, the restock operation and the dawn report use it.
- **A version-6 file with a malformed `vitals` section now loads:** the section is dropped before validation.

**The removed abilities (G2)**
- Blood Bolt, Predatory Grasp and Blood Frenzy are gone, with everything attached to them: their scripts, nodes,
  input actions (`blood_bolt`, `predatory_grasp`, `blood_frenzy`), AudioIds and content, VFX and frenzy sprites, and
  their ledger rows.
- The Enemy API they used is gone too: `interrupt`, `pull_toward`, `grasp_resistance`, and the `pulled` and
  `interrupted` signals.
- Everything deleted is archived in `R:\repos\bas-archive\m14-removed-abilities\`. Git holds only M1–M3.

**The three abilities (G4)**
- **Blood Veil:** 0.3 s of travel. A mist ribbon, burst and reform are drawn by `veil_trail.gd`, with its own sound.
  The cooldown is 2.5 s.
- **Enhanced Senses:**
  - Turning it on sends a ripple out from Adrian (`senses_pulse.gd`). The dimming and reveals spread with the ripple.
  - **It persists:** menus and dialogue only suspend its overlay, and it stays on across location changes.
  - Only the player's toggle, death or a load turn it off.
- **Feeding:** one press runs a 0.85 s drink (three gulps, the target paling) and a 0.25 s release (press to control is
  about 1.14 s).
  - A hit during the drink gives nothing; a hit during the release keeps the gain.
  - `finished(target, health)`.

**Enemy awareness (G8)**
- **States:** a guard's alert adds INVESTIGATING (appended to the enum) to UNAWARE, SUSPICIOUS and ALARMED, plus a
  timed **cautious** patrol: 75% speed, a cone 15° wider, faster suspicion.
- **Bodies:** a downed or fed-on enemy stays as a body until the location reloads. A guard sees it only in his cone
  with line of sight.
- **Partners:** paired guards (`patrol_pair`) check on a partner they haven't seen for 20 s.
- **Noises** (`enemy_noise.gd`) reach: a hit 96 px, a body falling 80 px, a cancelled feed 128 px; a wall halves each.
  A completed feed is silent.
- **The call:** a guard who finds a body whistles. Guards within 160 px (80 px through a wall) investigate. The call
  never relays.
- **Brawlers** (the hold keepers) don't investigate.
- **Files:** `guard_awareness.gd`, `guard_search.gd`.

**UI (G6, G9, G10, G12)**
- **HUD:** Health only; there is no objective line.
- **ObjectiveTracker** draws nothing. On a real change, never on a first read or a load, it sends one "New
  objective" notice.
- **Notices** (`guidance_card.gd`):
  - Time on screen is 2 s plus 1 s per 15 characters, from 4 s to 12 s.
  - One notice at a time across the cards.
  - They wait out a fight and any conversation.
  - Critical notices (first light) show in a fight.
  - `dismiss_notice` (X / RB) dismisses a notice.
  - Fight hints are "moments" (`HintData.moment_seconds`, default 3.5 s): shown at once, dropped once stale (QA B1).
- **The operations board:** a cork surface with pinned choice cards (selected, planned, unavailable), and a dossier
  read from tagged briefing lines (`Why:`, `Known:`, `Risk:`, `Changes:`). The "Seal the plan" control confirms.
- **The dawn report:** sections in order, from the night through to what's next. `DawnReport.politics` is a
  `PoliticsReport` so the report can group them.

**The notebook and reading (G1, G5)**
- **The journal is a paper notebook** drawn by code at run time (`ui/journal/notebook_frame.gd`, `ui/document/`).
  `PaperInk` maps the `PixelUi` roles to inks, each with a contrast of 4.6:1 or more.
- **One `DocumentPage`** serves both Notes and the world reader (`DocumentReader`, a `document` menu). Text is
  paginated, never clipped.
- **The world's document objects:** `Inspectable.document`, or the first DOCUMENT item its consequence gives, opens
  the reader. Other objects keep the inspect notice.
- **Read marks** are `flag_read_<item>`, set after 1 s on show or a page turned.
- **The map** pins Adrian's place, or his district, never an undiscovered place. The pin follows `location_changed`,
  and the map opens on it.

**Narrative (G7, G11):** content only, in `content/dialogue/slice_*`, the quest and the operations; see the quest notes
in `docs/quests/`.
- The warehouse operation is gated by `flag_slice_briefing_pending`. Hanne's scene clears it, and so does freeing the
  captives.
- The irreversible choices have clarification beats.


**As built: addendum 4** (M14 plan §4D, H1–H10; owner, 2026-11-11). **Verified on 2026-11-11 (M14 plan §5: full regression 2,202 cases,
`qa4_living_test` 11/11, review findings fixed); not accepted by the owner.** This is a pointer, not a full as-built section: the decisions and contracts are in
the [M14 plan §4D](../.claude/plans/m14-ux-redesign.md#4d-addendum-4-living-characters-personality-reactivity-town-identity-owner-2026-11-11)
and the §13 row of 2026-11-11. In short:
- **No new save section and no `SAVE_VERSION` change** (still 7). Talk counts use the existing StoryState counter
  `talks_<character id>`; recency is not saved; witnessing and memory that must survive a load are story flags.
- **`StoryBridge`** gains `talks_with` and `talked_recently` (methods 12 and 13; read-only).
- **Presence and routines:** `actors/npcs/npc.gd`, `world/components/npc_routine.gd`, `npc_talk_memory.gd`,
  `npc_witness.gd`, `npc_entrance_trigger.gd` (the Factor's entrance, once per story state), `door.gd`.
- **Expressions:** `CharacterData.expressions` with seven names; a line tagged `[#face=<name>]`; the dialogue lint
  enforces the names.
- **The Blood reserve:** `systems/headquarters/reserve_use.gd` (`ReserveUse.in_play`) hides it where nothing can use it;
  `Roster.can_turn_someone`. Its future is the owner's decision ([ISS-022](project/ISSUES.md#3-m14-open-product-items)).
- **Stagger and feeding audio:** `actors/enemies/enemy_stagger_look.gd`; feeding split into four cues on their own signals.
- **Tests:** `tests/m14/living_*`, `story_memory_test.gd`, `identity_*`, `stagger_look_test.gd`,
  `ability3_feed_audio_test.gd`, `lead_reserve_use_test.gd`, `qa4_*`.
- **Open items:** [ISSUES.md §3](project/ISSUES.md#3-m14-open-product-items) (among them the shared dockhand id,
  ISS-028). Status: [milestone register](project/MILESTONES.md#m14-scope-review-hands-on-evaluation-and-redesign).

**As built: the game-world map** (M14 plan §4F; owner's second map brief, 2026-11-11). **Implemented; QA pending;
not accepted by the owner.**
- **What changed:** the owner rejected the §4E plate's art (a city plan). The plate is now an illustrated game-world
  map from `art_source/map/compose_gravenholm.py`, which replaces `draw_gravenholm.py`. It is deterministic and uses
  the standard library only, with the same `--data` sync.
- **What stayed:** the renderer, the layers, the knowledge rules and the APIs.
- **The one renderer change:** the district names are pale capitals with a dark outline on a soft dark plaque
  (`MapCanvas.LABEL_*`). The owner found the ink-on-halo names unreadable on the green plate.
- **The water contract is unchanged:** Night 6 and 7 are water only.

> **Superseded (2026-11-11, by §4F), for the plate's art and the label plaques only:** the §4E block below.

**As built: the illustrated map** (M14 plan §4E; owner's map brief, 2026-11-11). **Implemented; QA in progress; not
accepted by the owner.** The pipeline is unchanged: a generated plate (`illustration`), the hidden district mask
(`mask`, for territory and clicks) and `content/world/gravenholm_map.tres`. The plate is now an illustrated whole town,
from `art_source/map/draw_gravenholm.py` (deterministic). The map's layers, bottom to top:
1. The plate.
2. `MapOverlay`: dotted district boundaries, and a faint family band only for holders Adrian knows. No wash.
3. The district name labels, on soft plaques.
4. The new `MapMarks` child of `MapCanvas`, drawn after the labels so the pin is truly last: places, then the
   destination ring (an oval fitted to the footprint), then the seals, the selection and Adrian's pin.

`MapMarks.place_kind`:
- home → candle;
- drawn on the plate → no mark, still selectable;
- visited, public, known through `flag_slice_active`, or known through a `flag_visited_*` flag that is set → inked;
- otherwise → dotted;
- unknown → nothing.

`MapCanvas` adds hover and the test seams `get_layer_image`, `label_rect` and `inked_districts`. No data field
changed. The overlay detects water by plate colour (Night 6/7 only on water; a plate rule recorded in the Art Bible).
Tests: `tests/m14/map2_*` and the existing `map_*` suites.

**As built: gameplay fun and engagement** (M14 plan §4G; owner's fun brief, 2026-11-11). **Implemented; QA and review
pending; not accepted.** No new autoload. Save version stays 7: every addition is an optional key, and a version-7
save made before this work loads with defaults.

- **Contracts** (added by the lead before the agents started):
  - `QuestData.kind` (`STORY`/`LEAD`, plus `lead_heard`, `lead_why`, `lead_where`, `outcome_words`, `is_lead()`);
  - `ObjectiveData.map_place`;
  - `Roster.informant_*` (plus `informant_posts`, `_risk`, `_purpose`, `_place`);
  - `Factions.district_holder`, `district_note`, `districts()`;
  - `Headquarters.safehouses`, `is_safehouse`, `safehouse_districts`, `safehouse_note`;
  - world content layers: `tools/world/build_slice.gd` `LAYERS`/`apply_layers`, with
    `tools/world/layers/{investigation,city}_layer.gd` and an optional `hq_people_layer.gd`.
- **Combat (F1):**
  - `DamageInfo.outcome` (set by the target before `EventBus.hit_landed`);
  - `Hurtbox.evaded(info)`, sent once per swing for an invulnerable target;
  - `EnemyFallLook`;
  - `Enemy.fell(drained)` and `get_down_kind()`;
  - `ImpactBurst`, drawn by code;
  - `SensesMark`, with its subclasses `SensesFootprints`, `Disturbance`, `Suspicious`, `Threat`, `Detail` and
    `Lead`; `SensesRim.Kind` gains `SUSPICIOUS`, `DISTURBANCE` and `LEAD`;
  - five synthesised cues, wired through `AudioActorCues`. Gameplay still makes no audio calls.
- **Investigation (F4):**
  - `NightEventPresence`, a `PresenceCondition` for an exact night;
  - `GuardWariness`, using story counters `wary_<district>_night_<n>` and `_kinds_<n>`;
  - `Guard.district`, `rush_speed`, `replaces_flag`, `from_night`;
  - `GuardAlert.Cause.VIOLENCE`, not saved;
  - `JournalLeadView`.
  - The rumour `consequence` and `min_night` (in `RumourData`, by F5) are applied once on the first showing; the
    night shown is saved.
- **City (F5):**
  - `CityContent` (`content/factions/city_content.tres`) and `CityRules.choose`, which runs at the end of
    `Factions.run_dawn` and is kept until outranked;
  - `InformantRules`;
  - save keys: the roster entry's optional `informant`, and the factions section's optional `districts`;
  - dawn step 6a (informants), which records `RECORD_INTEL`;
  - safehouses are worked out live from story conditions and never saved.
- **The roster and the map (F3):**
  - `MapFilters`, whose state lasts for the session and is never saved;
  - `MapSources`;
  - `MapKnowledge` gains leads, informants, safehouses, holders and notes;
  - `MapMarks.LAYERS` is now places, destination, leads, seals, people, selection, here;
  - `RosterPanel` uses `RosterCard` (an `HqNote`), `RosterDossier` and `RosterInformants`.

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
  - **The design (M10 plan E13; `[PROPOSED]`, built in M16 with her content):**
    - **Owner:** a small `Relationship` state of its own, outside the Roster, saved as its own section (a
      version bump then).
    - **State:** one of the GDD §7A.3 states (strangers, allies, trusted, romance, committed, strained,
      ruptured, separated). It changes **only** through authored story beats, applied as story effects
      from content.
    - **The choice tags:** they never move the state on their own. They are read by those beats' conditions
      and by her dialogue, the same tags the loyalty rules read (`GameState.choice_recorded`, the choice
      record).
    - **The violation record:** a list of entries, each with the hard line (one of the four, §7A.6), the
      authored severity (serious or grave), context tags, who was hurt, the night, and whether amends were
      completed. Authored scenes read it to judge a repeat by severity and context; nothing counts entries.
    - **Q-36 guard:** no path sets `separated` before the romance began in Act III.
    - **The deferred Q-53 Seraphina conditions:** settled as **one** condition type, `RELATIONSHIP_IN`
      (her state is one of `values`), plus reading the violation record only through authored flags that
      the violation's own consequence sets. They are added to the closed list when her state is built, not
      in M10.
- **Informed consent is enforced in data, not only in writing** (Q-10). A recruit can be turned only if
  their state records informed consent, which only the recruitment flow sets, after the candidate's
  explicit consent (Q-53); no consequence bundle or dialogue approach can set it. The turn action does not exist
  without it, and **no code path turns an unwilling character**.
- **A failed turning** (Q-09, GDD §10.5) is recorded on the recruit's state (**built in M10**:
  `turning_failed`, below). The turn action refuses a candidate whose turning has failed, and a failed
  turning never kills: no code path sets a recruit dead on a failed turning (Q-16).
- `[DECIDED]` (Q-60, owner, 2026-11-02; GDD §10.3) **Betrayal.** The Roster's betrayed state is reachable
  only for defectors, and only through authored conditions, evaluated without randomness: no roll, no
  hidden probability, and a low loyalty band alone never triggers it. Betrayal removes the recruit from
  the active roster and records the betrayed state. **No code path kills a recruit through betrayal**
  (Q-16). There is no return rule in code: a betrayed recruit comes back only through an authored
  storyline. Family-side effects go through the dawn processing (§8.3) once it exists (M11).
- Standing transitions are validated (for example *Allied* cannot jump straight to *At war* without a
  story flag), so invalid states fail loudly in debug builds.

**As built (M10)** (`systems/roster/`; M10 plan E1–E12 and the lead decisions in §13). The sketch above was
the plan: the Roster holds one plain dictionary entry per known recruit (`state`, `loyalty`, `consent`,
`turning_failed`, `nights_left`, `lost_reason`, `warned`); `RecruitState` is a constants class, not an
object; there is no `set_state`, `change_loyalty` or `assign` (states change through the paths below,
loyalty through the choice tags, assignments through `NightCycle.plan_assignee`). Only the Roster changes
its state; the rules are pure classes.
- **States** (GDD §10.3): a recruit becomes known (met or later) at its `start_loyalty`. Dialogue may set
  only met, candidate and refused (§8.4.1); the recruitment flow sets recruited; a turning sets
  transitioning; dawn sets active and betrayed. Human allies and defectors stay `recruited`; turned recruits
  end `active`. **Nothing sets a recruit dead** (Q-16), and nothing makes a recruit leave yet (proposed,
  not in M10).
- **Loyalty** (GDD §10.4): 0–100, clamped. `LoyaltyRules` (pure) sums every row of the table whose value
  the recruit holds and whose tag was recorded. On every `GameState.choice_recorded`, every recruit from met
  to active reacts (not unknown or lost). Debug builds log each change with its rows, tag and source. Shown
  only as bands (Q-17). The demo table: `honesty` −15 on `broke_deal` (a manipulation tag, GDD §12.7
  "breaking deals") and +10 on `kept_word`; `protects_humans` −10 on `threatened_innocent`.
- **Informed consent** (Q-10, Q-53; the fixed point):
  - **`RecruitmentFlow`** (`recruitment_flow.gd`) is the only code that recruits, records consent or turns.
    The Roster's `recruit`, `record_consent`, `withdraw_consent` and `turn` refuse every caller but a flow
    that is passing that very call (`is_acting`), and report the refusal.
  - **Disclosure first:** `disclosure(id)` gives the established description ("the hunger, the sunlight,
    the risk, the war they are joining"), Q-09's failed-turning outcome in plain words (or, when one of
    the recruit's `turning_fails_if` already holds, that this turning will fail: the known result is told,
    not called uncertain; owner's closure fix) and the recruit's `turning_risk_text`. Only then may `ask_consent(id)` ask; asking uses up the disclosure. The candidate
    agrees only if their authored `consent_conditions` hold.
  - **`ConsentRecord`:** only after a yes does the flow make one; `record_consent` accepts it only from the
    flow that issued it, for that recruit, made after that disclosure, unused, and only for a recruited,
    never-failed HUMAN who can be turned whose consent conditions still hold.
  - **Consent must be current** (lead decision): every turning goes disclosure → ask → turn in one flow.
    Asking again is always allowed; a yes replaces the earlier consent, and **a declined ask withdraws it**.
    `turn` refuses unless this flow's own ask got a yes, and the turning, success or failure, uses up that
    agreement. A consent left from an earlier flow, or from before a declined ask, never turns anyone.
  - **The lints:** no story effect type or bridge method records consent, recruits or turns, and the scripts
    dialogue and consequences run through never name those methods (`tests/m10/vocab_consent_guard_test.gd`);
    the dialogue lint still rejects consent in dialogue; a saved consent outside the rules is refused on load
    (§6.3).
- **Turning** (`TurningRules`, pure; GDD §10.5, Q-09): needs a HUMAN who can be turned, recruited, never
  failed, with consent, at dusk, at the HQ (`loc_demo_hq`), and the HQ's Blood reserve at least
  `TURNING_COST` (30, a demo number), **paid either way**. **The result is authored, never random** (Q-21):
  any `turning_fails_if` condition met fails it; the risk text is shown before they are asked. This reading
  of "not guaranteed" without randomness is a lead design proposal, `[PROPOSED]` (Q-09 with Q-21). A failure
  leaves them `recruited`, human, alive, with `turning_failed` set: never turnable again. When a
  `turning_fails_if` condition already holds, the disclosure says the turning will fail.
- **Transition** (Q-09): a success makes them `transitioning` for `TRANSITION_NIGHTS` (3) dawns, then
  `active`. A transitioning recruit can't be assigned.
- **Betrayal** (`BetrayalRules`, pure; Q-60): only a DEFECTOR, recruited or active, with non-empty
  `betrayal_conditions` that all hold at dawn, **and already `warned`**: wavering at an earlier dawn (lead
  decision W3). So the band is always seen before a betrayal (Q-60's warning signs). The dawn checks
  betrayal first, then sets `warned` for every recruited or active defector who is wavering now; a warning
  no longer true is cleared on every change. A betrayer becomes `lost` / `betrayed` and its
  `betrayal_consequence` (story effects only) is applied. One view serves every defector at a dawn, so one
  betrayal can't set off another. No return rule in code; never kills. **No defector exists in M10's
  content** (Q-60: no demo betrayal).
- **The recruit lint** (`tests/m10/content_recruit_lint_test.gd`): ids, characters, values and start
  loyalty; only a HUMAN can be turned, and a turnable one has its risk text; a HUMAN has no betrayal
  conditions or consequence; **a defector's betrayal conditions include a `LOYALTY_BAND_IN` on itself
  listing only `wavering`, plus at least one condition that is not negated and not about loyalty bands or
  its own state** (W2); every condition and consequence resolves; loyalty rows name registered tags and held
  values, are non-zero and not repeated.
- **Debug** (W1): `debug_set_state` refuses any state the save check would refuse, and puts a recruit in
  transitioning or active only from those states (only a turning through the flow makes transitioning).
- **Demo content** (non-canon, greybox): `recruit_demo_recruit` (`char_demo_recruit`), a HUMAN scholar
  who can be turned, consenting while steady or devoted, with no `turning_fails_if`. Its conversation meets
  them, asks about a promised debt (`kept_word` or `broke_deal`) and makes them a candidate.
- **Accepted limitations:** `roster_manager.gd` is about 570 lines (over the ~300 guideline); `WorldView`
  and `ConsequenceRunner` look up the `Roster` autoload when no roster is passed (**cleared in M11** by
  `StoryContext`, §8.4.3); `choice_recorded` fires one change late for the quest fail checks (§7).

### 10.1 The family simulation and reputation
GDD §12.4–12.6. This was the intended shape; M11 built it with the differences in "As built (M11)" below.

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

**As built (M11)** (`systems/factions/`; M11 plan F2–F9; the numbers are in `Politics`, the lead's tuning
marked `[PROPOSED]`, §13; the owner's decisions of 2026-11-03 are marked as such):
- **State:** one `PoliticsState` (`RefCounted`, plain values; its contract is at the top of
  `politics_state.gd`). Per family: the attributes, standing, head (state, nights left, generation), crises
  (dawns left, 0 = until lifted), disruptions, informant, double agent, the night of the last intelligence
  operation, recent blows (for paralysis) and the last slow-recovery night. The six relations by sorted pair
  key. Per key figure: present, compromised or vacant, the vacancy's nights, the last replacement type, what
  the killing took and whether it was compromised. Reputation values; Civilian Harm and the last band
  reported; attacks waiting to be investigated; the night each event fired and each rumour showed.
  `PoliticsState.start(content)` makes a new game's. **Not in it:** notoriety (`Headquarters`, decided by the owner on
  2026-11-03), war modifiers (M17), a seed.
- **The rules,** pure and static; each changes only the state it is given:

  | Class | Does |
  |---|---|
  | `PoliticalEffectApplier` | The planned `EffectApplier`: applies `PoliticalEffectData`, clamping attributes to 0–5 and recording each real loss as a blow; a bad effect is reported and skipped. `REMOVE_FIGURE` and `REMOVE_HEAD` (GDD §12.4.4) live here. **No standing transition is validated,** unlike the §10 sketch: `SET_STANDING` sets any standing, and only `Attribution.worsened()` moves one step at a time |
  | `PoliticalConditionEvaluator` | The planned political `ConditionEvaluator`: `PoliticalConditionData` against the state and a `PoliticsDawnInput` (night, notoriety, the Map room, a `WorldView`). Story conditions stay with the M5 `ConditionEvaluator` on that `WorldView` |
  | `Attribution` | `record()` (from `RECORD_ATTACK`) and `investigate()` (dawn step 3): GDD §12.4.4 "As built (M11)". **A waiting attack is traced when victim Intelligence + exposure ≥ `Politics.TRACE_THRESHOLD`** (6, `[PROPOSED]` tuning); exposure is alarms, witnesses and evidence (0–5), so more is easier to trace (**Q-61, option B, decided by the owner on 2026-11-03**) |
  | `FamilyTurn` | `eligible()`, `pick()` (at most two, one per family; events forced by the debug menu first) and `fire()`. **The tie-break is priority, then least recently fired (never fired first), then id. No seed** (decided by the owner on 2026-11-03) |
  | `Recovery` | Gives disruptions back, fills vacancies with the replacement type, ends successions after 3 dawns, and runs the slow recovery every 3 dawns |
  | `Crises` | Timed crises, paralysis and the threshold crises (GDD §12.4.6 "As built (M11)"), and **`invariant_problems()`, the Q-46 check**: all four families with five attributes in 0–5, a head slot and a standing; all six relations; an entry for every key figure. The rule tests assert it, and the balance run (QA, plan §1) is to assert it after every night; no rule removes a family. **Decided by the owner on 2026-11-03:** paralysis at losses of 4 (`PARALYSIS_BLOWS`) within 2 nights; a rule-placed civil war ends when the family's succession ends; Draven starts isolated (the literal GDD relations; monitor its balance, and change its starting position only on evidence and a separate design decision) |
  | `ReputationRules` | Adds to a reputation and reads its level (whispered from 3, known from 6). No `reputation_tags`: `ADD_REPUTATION` and harm feed it |
  | `CivilianHarmRules` | The weight, the total, the Butcher by intent, `targeted_innocent` for deliberate harm and leverage, and the band at dawn (a rise: a line and `civilian_harm_rose`) |
  | `IntelAssessment` | The tier, and the authored phrases for it (GDD §12.4.8 "As built (M11)"): the only way release UI reads politics |
  | `PoliticsDawn` | Dawn steps 2b–6 in order (§8.3), returning a `PoliticsReport`: the lines, the fired events, and the consequences and choice tags `Factions` then applies through `GameState`. Crisis and recovery lines only at reliable intelligence or better on that family (decided by the owner on 2026-11-03) |
  | `FactionsSection` | The save section's shape and its strict check (§6.3) |

- **Not built:** `WarResolver` and war modifiers (the finale, M17).
- **Determinism:** no randomness and no clock anywhere. The same state, content and input give the same state
  and the same report. With no seed, reloading and replaying a night gives the same dawn, and nothing can be
  rerolled (Q-21).
- **Logging:** debug builds log each queued bundle, each direct change with its reason, and a summary per
  dawn (`[factions] …`), not each effect.
- **The content lint** (`tests/m11/content_factions_lint_test.gd`, with planted problems): exactly the four
  families with every attribute; all six starting relations; id prefixes and uniqueness; key figures with at
  least three approaches in the operation registry; an event in every category, whose consequence has no
  political parts; a phrase for every value; the fields each effect and condition type uses; leverage only
  when deliberate; and no digit in any player-facing political text (Q-51).
- **The debug Factions page** (`DebugFactionsSection`, debug builds only): the raw numbers, with controls for
  attributes, standing, removing a head, relations, reputation, three harm presets, removing a figure and
  forcing an event at the next dawn, all through `Factions`' debug API.
- **Demo content** (greybox, non-canon; GDD §12.5 "As built (M11)"): the four families with GDD
  §12.4.1–12.4.2's proposed profiles, one test key figure, six events, eleven rumours, the phrases, and six
  assignments. No operation targets innocents or uses them as leverage (`content_demo_politics_test.gd`).
- **Accepted limitations** (lead; M11 is not accepted by the owner yet): `factions_section.gd` (about 490
  lines), the factions lint (about 476) and `debug_menu.gd` (about 377) are over the ~300 guideline; the
  political dawn-report lines (attribution, crises, recovery, the harm band) are hard-coded in the rule
  classes, not content, against §12's localisation note; informants and double agents exist only as state an
  effect sets (no content sets them); the test figure's replacement reuses the original's vulnerability text (its approaches open again once `fe_demo_draven_names_lieutenant` fires).

**As built (M13)** (M13 plan H5, H10; `[PROPOSED]`, reviewed at M14; design:
`docs/quests/quest_slice_factors_books.md`). No new effect, condition or operation type, bridge method or template.
- **The builder:** `tools/content/build_m13_slice.gd`, called by `build_m11_content.gd`, so one run writes all
  political content. It writes the key figure, events and rumours into `politics_content.tres`, every
  `csq_slice_*` bundle (story-only ones too) and the three `op_slice_*` operations. Slice titles carry no
  "(greybox)" and no player-facing text holds a digit.
- **Demo gating (D7):** the opening consequence sets `flag_slice_active`. The M11 builder appends "not
  `flag_slice_active`" (`demo_gate()`) to every M11 demo operation's requirements and every demo event's and
  rumour's story conditions; the M9 demo operations carry the same gate by hand. The slice operations require
  the flag. The demo never sets it, so the demo is unchanged.
- **The key figure** `kf_slice_factor` ("the Factor of House Sable"): Sable, supports Resources 2, replacement
  after 4 nights; approaches `op_slice_warehouse` (T2 Infiltration, objective `rescue`, `loc_slice_docks`;
  success means the quest is completed, progress means the captives are free) and two fail-forward T5
  assignments, `op_slice_factor_squeeze` (blackmail, difficulty 3, needs the ledger) and
  `op_slice_factor_removal` (eliminate, difficulty 4). Both need the captives free and no outcome recorded.
  Notoriety +5 on the warehouse's success and partial, whatever the method (D3). The M11 test lieutenant stays
  in the content for the demo; its approaches are gated off in the slice.
- **Events** (priority 10, above every demo event): one Sable event per method,
  `fe_slice_sable_squeezes_quay` (blackmail, figure compromised), `fe_slice_sable_strikes_draven` (frame, not
  seen; Draven Military disrupted 1 for 2 nights), `fe_slice_sable_doubts_frame` (frame, seen),
  `fe_slice_sable_prices_killer` (eliminate, figure vacant); and `fe_slice_quiet_morning`, a shared event
  (priority 1, once only) for a slice dawn nothing else marked. Each applies `csq_slice_dawn_marker`, which sets
  `flag_slice_dawn_passed` and clears `flag_slice_work_pending`, so every slice dawn ends the slice.
- **Rumours** (priority 60, above every demo rumour; 50 would tie with one; cooldown 3): `rm_slice_new_master`,
  `rm_slice_handed_knives` (Architect), `rm_slice_locked_door` (Ghost), `rm_slice_through_the_guards`
  (Butcher), each needing its method's outcome and that reputation at whispered or known.
- **Count pins (H9; plan §5):** the tests' content counts moved with the slice: operations 11 → 14, key
  figures 1 → 2, M5 NPCs 3 → 8.

---

## 11. Testing and verification

| Layer | How | When |
|---|---|---|
| Scripts parse and scenes load | `tests/tools/validate_project.gd`, run headless: loads every script and scene outside `addons/` and **exits 1 if Godot reports any error**. Verified in M2 against a broken script and a scene with a missing dependency. `--import` alone is not enough: it exits 0 on parse errors | Every change |
| Art pipeline tools (`tools/art/`) | GdUnit4 suites in `tests/art/` build their images in memory. Every checker rule and conversion step has a passing case and a deliberately invalid case. A guard test fails if the committed palette swatch drifts from the `.gpl` file | Every change to the tools or the palette |
| Art in a real scene (M3) | `tests/art_scene/` (disposable) captures each location in normal and Enhanced Senses states and measures readability with `ArtReadability` (Art Bible §4.3); `--perf` reports GPU time. Assets are checked with `check_asset.gd` and the ledgers with `check_ledgers.gd` | Every new or changed asset; before any asset is approved |
| M4 world foundation | GdUnit4 suites in `tests/m4/`: `player_*` (motion, dead zone, facing, the input map), `camera_*` (`PixelCamera` maths, `WorldCamera` order and bounds), `router_*` (transitions, triggers, errors) and `interaction_*` (targeting, the Interactor, prompt and notice), with fixtures in `tests/m4/fixtures/`. QA's `qa_*` suites add a **content lint** over the real registry (targets resolve, no spawn inside an exit, spawns clear of walls and inside bounds, free floor within reach of every Interactable, everything reachable on foot, plus a fixture that proves the lint catches 14 planted problems) and real-content scene tests (collision, door and edge-exit round trips including the lowest walkable row, inspect blocking, joypad stick and button). `tests/m4_playthrough/` is a **scripted playthrough** of the main scene with keyboard and gamepad events injected. Every new test was shown to fail by breaking the code on purpose | Every change to the player, camera, router, interaction or a location |
| M5 dialogue and game state | GdUnit4 suites in `tests/m5/` (§8.4.5 "As built"): `state_*` (condition and story-effect table tests, `GameState` and its save section, the registries), `dialogue_*` (the bridge and its run-time filter, the demo conversation driven headless by index, the **dialogue lint** with a fixture of 23 planted violations, and the stale-import guard `test_imported_dialogue_matches_its_source`), `ui_dialogue_box_test` and `world_*` (NPC, `PresenceCondition`, `Inspectable` consequences, the Interactor's dialogue block). QA's `qa_*` suites and the M5 "Done when" scenario in the real main scene are added when QA finishes. The M4 playthrough still runs unchanged with the NPCs in the yard | Every change to story state, dialogue, the dialogue box, NPCs or dialogue content. After editing a `.dialogue` file, run `--import` first |
| M6 save, load and debug tools | GdUnit4 suites in `tests/m6/`: `save_*` (the round trip of every manager and the checkpoint through the real `SceneRouter`, state applied while the screen is black, play time, the signals and `ERR_BUSY`; a crash before each step of a save; 35 damaged, hostile or newer files; migrations with a test-only `1 → 2` step on a hand-edited version-1 file), `lead_router_on_faded_test`, `ui_*` (the pause, load and save menus with a fake `SaveManager`, and the input map; `ui_capture.tscn` for screenshots), `world_*` (`SavePoint`, the menu blocks, the study's save point and the no-spawn-in-reach rule over every real location) and `debug_menu_test`. Saves go to `SaveManager.save_dir` under `user://test_saves/<suite>/`, never `user://saves/`. QA's `qa_scenario_test` drives the real `main.tscn` with injected input (save point, save, overwrite, pause, load, blocks, the debug menu, corruption rows in the real load menu); `tests/m6/qa_restart/run_restart_test.py` proves save, quit, restart and load with **two real game processes**. 494 cases in all at M6 | Every change to saving, loading, the menus, a save point or the save format |
| M7 quests, evidence and investigation | GdUnit4 suites in `tests/m7/` (§8.4.5 "As built (M7)"): `quest_*` (the `QuestBook` rule tables, the `Quests` autoload, path tests with fixture quests including failure and recovery, the `quests` save section), `integration_*` (the M7 condition and effect table tests, the single entry point with follow-ups, the fail check, the depth cap and one signal per manager, `PresenceCondition` on `Quests.changed`, the new bridge methods in a real conversation), `content_*` (**quest path tests for both approaches with the real content**, edge cases, and the **quest and item content lint**), `save_*` (version 2 round trips, sections checked before any is applied, the real `1 → 2` migration, and **three genuine M6 saves**), `senses_*` (Enhanced Senses, the rim and its occlusion, `SensesReveal`), `ui_*` (the journal and the input map; `ui_capture.tscn` for screenshots) and `debug_quests_and_items_test`. The M5 and M6 suites were updated (the dialogue lint for the new methods and ids, the inspectable rule, the save suites for version 2). QA's `qa_quest_scenario_test` and `qa_migration_scenario_test` drive the real `main.tscn` with injected keys (both approaches, Senses, the journal, the debug quest controls, the genuine M6 saves and invalid version-2 files in the real load menu); `tests/m7/qa_restart/run_restart_test.py` proves a quest mid-way survives save, quit, restart and load with **two real game processes**. 730 cases in all at M7 | Every change to quests, items, Enhanced Senses, the journal, the debug menu's quest page, quest or item content, or the save format |
| M8 combat core and light stealth | GdUnit4 suites in `tests/m8/`: `combat_*` (`Health`, `Hitbox` and `Hurtbox` one hit per swing, `Feedable`), `vitals_test`, `save_*` (the `vitals` section, the real `2 → 3` migration, **four genuine M7 saves**, the last checkpoint), `respawn_test` (with a fake router, and once through the real one), `player_*` (the pure rules: aim, combo, dash; the state machine, death, blocks), `ability_*` and `feed_test` (Blood Bolt, Shadow Step, the Senses drain, feeding and its unnoticed cancel), `enemy_*` and `guard_*` (the `EnemyBrain` and `GuardAlert` rule tables, the brawler and guard scenes, the greybox looks), `fx_*` (flash, hit-stop, sparks, the whole-pixel shake, the hitbox overlay), `ui_hud_test` and `debug_*` (the clock and the Combat page; `ui_capture.tscn` for screenshots), and `content_combat_locations_test` (the arena, the corridor and the yard's doors). The M4–M7 suites that assumed version 2 or no enemy layer were updated: the M5 NPC lint's flood ignores the `enemy` layer, and the M4 playthrough masks the HUD panel like the prompt (`hud_rect`), after which its camera numbers equal M4's. QA's `qa_*` suites drive the real `main.tscn` (the arena and corridor "Done when", the abilities, gamepad events); the real-game QA record, including QA's two-process restart test, is in the M8 plan §5 | Every change to combat, abilities, enemies, the HUD, combat feedback, the combat locations or the save format |
| M9 the night cycle and the HQ | GdUnit4 suites in `tests/m9/`: `operation_*` (the `OperationResolver` tables: success, partial and failure for both kinds), `night_*` (`NightClock`, `NightCycle` with fake routers and a fake HQ: phases, holds, the plan, the forced retreat, the save section), `dawn_*` (`DawnResolution` and dawn's order), `headquarters_test` and `save_*` (the `headquarters` section, the real `3 → 4` migration, **four genuine M8 saves**), `respawn_dawn_test`, `content_*` (the operation and facility lint, with planted problems, and the demo operations), `world_*` (the HQ components and location, the guard's defeat consequence), `ui_*` and `debug_*` (the board, build prompt, dawn report, HUD night row, `main.tscn` wiring, the Night page and HQ screen timer). QA's `qa_*` suites and two-process restart test drive the real `main.tscn`. Numbers: plan §6 | Every change to operations, the night cycle, the HQ, its screens, the HUD or the save format |
| M10 recruitment and loyalty | GdUnit4 suites in `tests/m10/` (risk-based, CLAUDE.md "Testing policy"): `roster_*` (the `LoyaltyRules`, `TurningRules` and `BetrayalRules` tables, the `Roster` autoload, **consent**: forged, reused, stale and declined consent refused, and the `roster` save section), `save_migration_4_to_5_test` (the real `4 → 5` migration and **three genuine M9 saves**), `night_assignee_test` (the assignee, its clearing and fallback, the roster's dawn step), `vocab_*` (the new condition and effect tables, the bridge methods, and **`vocab_consent_guard_test`**: no effect type or bridge method reaches recruiting, consent or turning), `content_*` (the demo recruit and the **recruit lint**, with planted problems), `ui_*` (the roster panel, the recruitment flow screen, the board's "Who goes" row, the dawn report's roster lines, the debug Roster page, `main.tscn` wiring). QA's `qa_*` suites and two-process restart test (`tests/m10/qa_restart/`) drive the real `main.tscn`. Numbers: plan §4 | Every change to the Roster, recruitment, consent, turning, loyalty, recruit content, the roster screens or the save format |
| M11 the family simulation | GdUnit4 suites in `tests/m11/` (risk-based, CLAUDE.md "Testing policy"): `rules_*` (table tests for the effects, conditions, attribution, the family turn, recovery and crises, Civilian Harm and reputation, intelligence, and the whole political dawn, with the Q-46 invariant), `foundation_*` (the `Factions` autoload, `StoryContext`), `dawn_order_test` (the §8.3 order through `DawnProcessor` with the real autoloads), `save_*` (the `factions` section and its refusals, the real `5 → 6` migration and **four genuine M10 saves**), `content_*` (the demo politics content and the **factions content lint**, with planted problems), `ui_*` (the politics screen, its wiring, the dawn report's political lines, the debug Factions page; `ui_capture.tscn` for screenshots). The M5–M10 suites the version bump and the `StoryContext` refactor touched were updated. QA's `qa_*` suites, the **headless balance run** (all-violent, all-political and mixed, 60 nights) and the two-process restart test (`tests/m11/qa_restart/`) are built in M11's verification. Numbers: plan §4 | Every change to the family simulation, its content, the politics screens, the dawn or the save format |
| M12 audio | GdUnit4 suites in `tests/m12/` (risk-based, CLAUDE.md "Testing policy"). Headless, where the dummy audio driver makes no sound, so they check **what was requested** through the `Audio` node's state and signals, with time stepped, never waited for: `core_*` (music fades never overlapping, the fast pair, a track that ends; ambience layers and ducking, while paused too; effects' round robin, `max_voices`, `min_interval_ms` on the pool's clock, unknown ids; settings and the real `AudioServer` buses, damaged and missing files), `director_*` (`MusicRules` and `FootstepCadence` tables; the director with a recording `Audio` and stand-ins: locations, music states, ducking, footsteps, the night and world cues, loads; actor cues on the real player, brawler and guard scenes; the director in the real `main.tscn`; and **`director_settings_guard_test`**: no test or harness can write the real settings file, §6.6), `content_*` (the **audio lint**, with planted problems, and over the real content: every id resolves, loops as required, the wind-up's files used by no other id, every location profiled, every audio file in the ledger, placeholders only under `assets/placeholder/`, no AI method, credits current) and `ui_*` (the audio settings screen and UI sounds on representative menus). Settings files only under `user://test_settings/`. QA's `qa_*` suites and the two-process restart test (`tests/m12/qa_restart/`, settings under `user://test_settings/qa_m12_restart/`) drive the real game. Numbers: plan §5 | Every change to audio code, audio content, the ledgers' audio rows, the audio settings screen or a menu's UI sounds |
| Pure logic (resolvers, loyalty rules, save migration, standing transitions) | Unit tests with **GdUnit4 6.2.2** (chosen by the owner in M2; `addons/gdUnit4/`). Test suites are `*_test.gd` files under `tests/` extending `GdUnitTestSuite`. Headless runs need `--ignoreHeadlessMode`. Exit code 0 means pass, 100 means fail | Every change to that logic |
| Save round trip | Test: build state, save, reset, load, compare | Every change to saved state |
| Dialogue and quests (§8.4.5) | GdUnit4: table tests for conditions and story effects, a quest path test per approach, and a content lint (ids resolve, an unconditional approach in every main-story quest, no consent on Intimidating or Deceptive responses, dialogue files call only the bridge) | From M5 (dialogue: built, see the M5 row) and M7 (quests: built, see the M7 row); every change to dialogue or quest content |
| Gameplay | Manual play in the editor against a checklist per milestone [SUPERSEDED: from M4 the owner defers hands-on play to the full-game review ([ADR-0006](decisions/ADR-0006-acceptance-on-automated-evidence.md)); real-game QA drives the game through `qa_*` suites, and since M14 every run is headless or hidden and silent ([ADR-0016](decisions/ADR-0016-hidden-and-silent-qa-runs.md))] | End of each milestone |
| Story states | **Debug menu** (debug builds only): set flags, jump to chapters, change loyalty and standing, add items; later also family attributes, relations and reputation, and forcing a family event. **As built in M6** (§9 "Menus"): toggle any registered flag, jump to any registered location and spawn point, add or remove an item by typed id; F1. **M7:** items from the item registry, and a Quests page (start, complete an objective, record an approach or outcome, fail) applied through `GameState.apply_effects`. **M8:** a Combat page (Blood, Health, invulnerability, screen shake, the hitbox overlay, the combat clock). **M10:** a Roster page (state and loyalty; consent never set, §9 "HQ screens"). **M11:** a Factions page (the raw political numbers and controls, forcing a family event; §10.1 "As built (M11)") | Built in M6; jumping to chapters waits for chapters (M15); loyalty built in M10; standing, attributes, relations, reputation and family events built in M11. Essential for testing a branching story |
| Family simulation | Table-driven unit tests for `FamilyTurn`, `Attribution`, `Recovery` and `ReputationRules`; a **headless balance run** that plays 40+ simulated nights with scripted strategies (all-violent, all-political, mixed) and reports values that run away, such as every family at 0 or no family ever recovering. It also asserts that **no family is ever eliminated before the finale**. **As built (M11):** the table tests are `tests/m11/rules_*` (with `Crises.invariant_problems()` for Q-46); the balance run plays 60 nights (plan §1) and is QA's | M11, and after every change to events or numbers |
| Combat and HQ time share | A debug-build timer records time in combat, and time on HQ **planning and administrative report screens** (the operations board, assignments, roster and politics panels, the dawn report), against total play time each session. **Not counted as HQ time:** narrative conversations, character interactions and walking around the HQ. Playtests check the 25–35% combat target (GDD §9) and the soft target of about 15% or less of HQ time (GDD §1A.5). **Combat part built in M8** (`CombatClock`, §9 "Combat feedback and debug tools"): combat time is real, unpaused time while any enemy is in `enemies_engaged`; shown on the debug menu's Combat page; not saved. **HQ part built in M9** (`HqScreenClock`, in `Main`): real, unpaused time while the operations board, the build prompt or the dawn report is open, against the session's unpaused play time; shown on the debug menu's Night page; not saved. **Since M10 and M11** the roster panel, the recruitment flow and the politics screen count too | From M8 (combat: built) and M9 (HQ: built); reviewed at the M14 scope gate |

"It compiles" is not "it works". A feature counts as verified only when it has been run in Godot and the
checklist item has been observed. [Since M14 "run in Godot" means a headless or hidden and silent run. The M13 and M14
suites (`tests/m13/`, `tests/m14/`) have no rows above; the current testing policy and suite inventory are in
[TESTING_POLICY.md](governance/TESTING_POLICY.md).]

The exact commands are in `CLAUDE.md` ("Commands") [now [COMMANDS.md](governance/COMMANDS.md)]. GdUnit4's officially listed compatibility stops at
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
| 2026-11-01 | **M2: camera follows in whole pixels; no `Camera2D` position smoothing; custom smoothing rounds with `floor(v + 0.5)`** | **Decided by the owner**; implemented in M4, which must also validate it visually with real assets [Visual validation deferred to the full-game review by the owner, 2026-11-01 (M4 acceptance); ISS-060] | Built-in smoothing plus snapping shook the player by 1 px up to 236 times in 3.5 s; the whole-pixel follow measured clean (§2.2) |
| 2026-11-01 | **M4 built** (player movement and world foundation; plan `.claude/plans/m4-world-foundation.md`, D1–D14). The rows below record its decisions | Built; verified by automated tests and a scripted playthrough. **Accepted by the owner on 2026-11-01**; the visual check with real art in motion (§2.2), physical-controller testing and the movement-feel assessment are deferred to the full-game review | Roadmap M4 |
| 2026-11-01 | **M4 D1:** controller support at launch (GDD Q-27): keyboard and gamepad from M4 | Decided (owner's M4 brief) | Owner instruction |
| 2026-11-01 | **M4 D2, revised: autoloads `EventBus` and `SceneRouter`.** The plan first added `SceneRouter` only; `EventBus` (signals only) was added because objects in whichever location is loaded must reach the UI, the cross-system case in §7. No `GameState` or save yet | Done (lead) | §7 usage rules; principle 1 |
| 2026-11-01 | **M4 D3–D5:** the persistent `Main` scene (§4.1), locations on the §4.2 template, and an explicit `LocationRegistry` | Done | §4.1, §4.2, §5.3 |
| 2026-11-01 | **M4 D6:** 8-direction movement with acceleration, deceleration and a radial dead zone from the input map; 4-direction facing with a 15° hysteresis band; left = right mirrored | Done | Roadmap M4; the M3 sheets have three rows |
| 2026-11-01 | **M4: walk speed 56 px/s**, the owner-approved M3 scene's speed. Skate-free would be 30 px/s, which plays sluggishly; at 56 the feet slide a little. An export, tuned in the owner's play check | Decided by the lead; reversible | §9 "Player" |
| 2026-11-01 | **M4: input blocks per reason** (`block_input` / `unblock_input`) | Done (lead) | A transition and the inspect notice must not release each other's block |
| 2026-11-01 | **M4 D7: camera as built** (§2.2 "As built"): `PixelCamera` plus `WorldCamera`; **the smoothed value is clamped**, not only the output; updated in `_physics_process` at priority 1000, after the player's move | Done; the update order is reasoned, not measured; **visual check deferred to the full-game review** | Keeps the whole-pixel-lag property at edges; `_process` would shake on high-refresh displays |
| 2026-11-01 | **M4 D8: interaction**: `Interactable` plus `Door`, `Inspectable`, `NpcHook`; **24 px reach** from the feet to the origin; front first, then nearest, then y, x, order | Done (lead: reach and rule) | One tile and a half reaches a desk's side and a diagonal tile, not across a room (§4.3) |
| 2026-11-01 | **M4 D9: exits**: doors are interactables; edge `Exit` areas on `trigger`, player only. **Transition order and timings:** validate first, block input, fade out 0.25 s, swap, place, camera bounds, follow, snap, fade in 0.3 s (0.6 s on the first arrival), unblock; a second `go_to` is ignored | Done (lead) | An error leaves the state untouched; fades end on a later frame, so an `Exit` never swaps inside a physics callback (§4.2) |
| 2026-11-01 | **M4 D10:** the prompt shows the last input device's key or button, as text | Done | No glyph art yet |
| 2026-11-01 | **M4 D11:** `NpcHook` is an interface with tests only; no NPC is placed | Done | No approved NPC art; placeholders need the owner's request |
| 2026-11-01 | **M4 D12–D13:** inspect text in a minimal notice; demo locations `loc_demo_…` in `world/locations/demo/` | Done | Dialogue is M5; no story content in M4 |
| 2026-11-01 | **M4 D14:** the M2 and M3 test scenes (`tests/tech_trial/`, `tests/art_scene/`) are kept until a milestone needs them gone | Decided (owner, 2026-11-01) | The owner tied deletion to "when the relevant future milestone requires it" |
| 2026-11-01 | **M4 environment:** a `window_glow` light preset (lamp colour, energy 0.4, about 38 px) under lit street windows (Art Bible §11.2); the canal edge tile collides only on its lower (water) half; invisible edge blockers where a walkable area ends; spawns 28 px from doors, outside reach, never inside exits | Done (lead); window glow stays `[PROPOSED]` in the Art Bible; not art-approved | Lit windows read as lit; the coping is walkable; the player can't leave the map; arriving never re-triggers a door or exit |
| 2026-11-01 | **M4: `tools/world/build_demo.gd` kept** as the generator of the demo TileSets, props, lighting presets, locations and registry. It overwrites them; once a scene is edited in the editor, the scene is the source of truth | Done (lead) | Tile layouts can be reviewed as data; a `.tscn` tile layout cannot |
| 2026-11-02 | **M5 built** (dialogue and game state; plan `.claude/plans/m5-dialogue-and-game-state.md`, D1–D14). The rows below record its decisions | Built and verified; **accepted by the owner on 2026-11-02** (337/337 tests, real-game QA, validator, code review; plan §5). Visual and feel checks deferred to the full-game review | Roadmap M5 |
| 2026-11-02 | **M5 D1: Dialogue Manager v4.1.0 adopted** (Nathan Hoad, MIT; `addons/dialogue_manager/`, SHA-256 verified; its `DialogueManager` autoload after `SceneRouter`; editor plugin enabled). Judged against all eleven criteria (§8.1, §8.4.4): all pass on the TDD's wording | **Decided** (lead, under the owner-approved spike procedure in §8.1 and Roadmap M5) | **Reason for the dependency** (principle 4): writing volume is the largest content cost, and plain-text dialogue is far quicker to write, review and diff than nested `.tres`; the in-house runner would cost the most writing time to remove log noise. Safety comes from our side: the bridge, the run-time filter and the lint |
| 2026-11-02 | **M5, known issue (a): editor leak noise.** Every `--import` and editor shutdown prints 4 `ERROR` lines and 1 `WARNING` about leaks at exit, from the addon's editor code. Treated as known noise, like GdUnit4's "Remote Debugger" lines | Accepted (lead); documented in CLAUDE.md "Commands" | Game and test runs are clean; the lines come after the import has finished. Re-check at the v4.2.x re-spike |
| 2026-11-02 | **M5, known issue (b): v4.1.0 reference cycle** (upstream #1334, fixed by PR #1303 in v4.2.0), worked around by `DialogueSession._unlink()` | Workaround in place; **remove it on upgrade** | Without it, every conversation logs "resources still in use at exit" |
| 2026-11-02 | **M5: never use the addon's self-update;** turn its editor update check off per machine (`check_for_updates=false` in `%APPDATA%\Godot\app_userdata\Blood & Sovereignty\dialogue_manager_user_config.json`). **Re-spike v4.2.x** once it is at least two weeks old | Decided (lead) | Self-update bypasses the pinned, verified version; the check is a network call with no project setting |
| 2026-11-02 | **M5: dialogue restricted to the bridge.** The addon lets dialogue call any autoload by default; `DialogueSession` installs `DialogueManager.validate_member_access`, allowing only `StoryBridge`'s four methods, and the lint rejects anything else statically. `UPDATE_TRANSLATION_TEMPLATES_AUTOMATICALLY=false` stops the addon writing to `project.godot` on import | Done | §8.4.4 criterion 1; a denied call is reported and does nothing |
| 2026-11-02 | **M5 D2–D3: only the types whose state `GameState` owns.** Conditions: flag, attitude, choice tag. Effects: set or clear a flag, set an attitude, record a choice tag. `ConsequenceData` holds `id` and `story_effects`. Quest types move to M7, recruit state and loyalty band to M10, intelligence tier and the political consequence fields to M11 | Done; Roadmap M7, M10, M11 updated | Don't build ahead; nothing in M5 could set or test that state for real |
| 2026-11-02 | **M5 D4–D6: `GameState` as built** (§7): flags, counters, items (ids only), attitudes, the choice record, `night` (0 until M9); save methods built now; a `changed` signal on `GameState` itself; **one entry point** for consequences, `apply_consequence(id, source)`, used by dialogue and `Inspectable`; debug builds log each application. Attitudes are `StringName`s from the closed list, `neutral` by default; others fail loudly | Done | One writer of story state keeps it testable and traceable (§8.4.3) |
| 2026-11-02 | **M5: the night lives in `game_state.night`;** `checkpoint.night` is dropped from §6.2 | Decided (lead); **confirmed in M6** (2026-11-02): the checkpoint has no night, and the slot summary reads `game_state.night` | One source for the night; the save menu can read it from `game_state` |
| 2026-11-02 | **M5 D7: content registries** for characters, consequences, story flags and choice tags (§5.3) | Done | The lint resolves every id in a dialogue file or consequence |
| 2026-11-02 | **M5 D8–D9: talking.** `npc_talk_requested(character_id, dialogue, start)` replaces M4's one-argument signal; the dialogue box opens itself and sends `dialogue_started` / `dialogue_ended`; the Interactor blocks input with reason `&"dialogue"` between them | Done | Same pattern as the inspect notice; the M4 signal had no listener |
| 2026-11-02 | **M5 D10–D11: the box.** Unavailable responses are hidden, not greyed out; no approach labels or colours; no evidence cue yet. Text speed 40 characters per second, an export; no player setting until M18 | Done | GDD §8A.2: an option is offered because Adrian has something; no evidence exists yet |
| 2026-11-02 | **M5 D12–D13: greybox NPCs drawn in code**, no image files; an empty portrait frame for characters without a portrait; demo content with `demo` ids, not canon | Done | No NPC art is approved; placeholder art files need the owner's request |
| 2026-11-02 | **M5 D14, as built: an `Inspectable` may apply a consequence on every use** (the plan said "once") | Done (lead) | Every use goes through `apply_consequence`; re-applying a set flag changes nothing. Such a consequence may not record a choice (it would repeat); a content test enforces it (after the code review) |
| 2026-11-02 | **M5: `PresenceCondition` hides, never frees;** absent bodies get layer and mask 0, absent Interactables are disabled with their layer kept. **Physics layer 3 `npc`** used for NPC bodies; the player's mask is now 1 and 3 | Done | A Godot 4.7.2 gotcha (§4.3): an Interactable zeroed in the frame the player entered was never seen again by the Interactor |
| 2026-11-02 | **M6 built** (save, load and debug tools; plan `.claude/plans/m6-save-load-and-debug.md`, D1–D14). The rows below record its decisions | Built and verified; **accepted by the owner on 2026-11-02** on 494/494 automated tests, the two-process restart test, real-game QA with corruption and recovery in the real menus, the independent review (0 critical, both warnings fixed) and a clean validator and release ledger (plan §5). Physical-controller testing and all visual and feel review are deferred to the full-game review | Roadmap M6 |
| 2026-11-02 | **M6 D1: `SaveManager` autoload**, after `GameState` and before `SceneRouter`; a fixed, ordered `MANAGERS` list (today `game_state` → `GameState`); the envelope `save_version`, `game_version`, `saved_at` (UTC), `playtime_seconds`, `checkpoint {location_id, spawn_id}`, then one section per manager. No sections for systems that don't exist | Done | §6.2, §6.3, §7; don't build ahead |
| 2026-11-02 | **M6 D2, as built: atomic writes that never rename onto an existing file.** Write `.tmp` and read it back; move a good current file to `.bak` (deleting the older `.bak` first), or delete a damaged one; then move the `.tmp` into place. Three manual slots plus the autosave | Done | **Finding (Godot 4.7.2, Windows, A1's scratch test):** `DirAccess.rename` onto an existing file deletes the target first; if the move then fails, the target is gone. So "rename over the real file" (§6.1, before M6) could lose the last save. Pinned by an engine test in `save_atomic_test.gd` |
| 2026-11-02 | **M6 D3: reading never trusts the file:** 1 MiB limit, JSON only, typed envelope, a checkpoint that exists, all before anything is touched; a failed load changes nothing; a damaged latest save with a valid backup is offered as "backup" and says so; newer versions are refused | Done | §6.1, §6.5. A save may come from anywhere; an older save must never pass silently as the newest |
| 2026-11-02 | **M6 D4: migrations are a mechanism, proven with a test-only migration.** `SaveMigrations` runs an `n → n+1` chain; the game's chain is empty at version 1, the first format there has ever been. The Roadmap's "hand-edited old-version file migrated by a tested migration" is met by a test-only `1 → 2` step on a hand-edited version-1 fixture, loaded through the real load path. **The first real migration is written with the first real format change** | Decided (lead); routine and reversible. **Outcome (M7):** the first real migration, `1 → 2`, came with the `quests` section; the test-only step became `2 → 3` (M7 D5, §6.4) | No older format exists; a fake one would be dead code. The test proves detection, chaining, the result, and that a failing step changes nothing (§6.4) |
| 2026-11-02 | **M6 D5: a load applies its state while the screen is black.** `SceneRouter.go_to` gained an optional `on_faded` callback, run after the fade-out and before the new location enters the tree | Done (lead) | `PresenceCondition` and every other reader see the loaded state when the location appears (§6.3) |
| 2026-11-02 | **M6 D6, D12, D13: a `SavePoint` stands in for the checkpoints** (verb "Rest", in the demo study with its own spawn `rest`): it autosaves, then opens the save menu. The HQ (M9) and chapter starts (M14) will call `SaveManager` the same way. New content rule: no spawn point within reach of an interactable | Done | Saving stays checkpoint-only (§6.2) |
| 2026-11-02 | **M6 D7: pause, load and save menus;** new actions `pause` (Esc, Start), `cancel` (Esc, Backspace, B); menu input blocks `&"menu_<id>"` through `EventBus.menu_opened` / `menu_closed`. The pause menu pauses the tree; the save menu and dialogue only block the player | Done | §9 "Menus". One reason per block, as in M4 and M5 |
| 2026-11-02 | **M6 D8, D14: the debug menu** (debug builds only; `debug_menu`, F1): toggle flags, jump to any location and spawn, add or remove items by typed id. Freed at start-up in release builds. It refuses to open during a transition, dialogue, inspect notice or another menu. No save-anywhere | Done | §11 "Story states"; no item registry until Q-20 (M7). **Outcome (M7):** the item column reads the item registry, and a Quests page was added (M7 D9) |
| 2026-11-02 | **M6 D9–D11:** location names for save slots in `LocationRegistry.names` (written by the generator); play time counted while the tree isn't paused, saved as whole seconds; **the night is saved only in `game_state.night`** and not shown in the load menu (0 until M9) | Done | Closes the M5 "confirm" note (§6.2) |
| 2026-11-02 | **M7 built** (quests, evidence and investigation; plan `.claude/plans/m7-quests-evidence-investigation.md`, Q-20 and D1–D10). The rows below record its decisions | Built and verified; **accepted by the owner on 2026-11-02** on automated evidence: 730/730 tests, validator 251 checked and 0 failed, `check_ledgers --release` valid, both restart tests (M6 and M7) pass, the M4 playthrough's camera numbers identical to M4; real-game QA with simulated input (13 scenario tests); mutation testing in isolated copies (about 200 deliberate breaks, all caught except one equivalent mutant); the independent review (0 critical, all 3 warnings fixed). Plan §6. The genuine M6 save fixtures and the M6-to-M7 migration tests are kept as permanent backward-compatibility evidence. Visual, feel and physical-controller review are deferred to the full-game review | Roadmap M7 |
| 2026-11-02 | **Q-20 (inventory scope) resolved:** evidence and key items only, each held or not; no quantities, loot, crafting, equipment, consumables or item use; gained and lost only through authored effects (`GIVE_ITEM`, `TAKE_ITEM`), read by `ITEM_HELD` and the bridge's `has_item`. Money stays part of the proposal, built with the HQ (M9); money effects stay excluded (Q-53) | **Decided by the lead under the owner's M7 delegation;** confirmed by the owner on 2026-11-02 (row below; GDD §17, §18) | Every approved document already assumed it (§5.1 `ItemData.kind`, §7, GDD §8.4, §12, Q-53); it unlocks the item conditions and effects Q-53 deferred |
| 2026-11-02 | **Q-20 confirmed by the owner,** unchanged: evidence and key items only, held or not; no quantities, loot, crafting, equipment, consumables or item use; items change only through `GIVE_ITEM` and `TAKE_ITEM`; money stays deferred to M9 (HQ) and money effects stay excluded. No inventory mechanics are added | **Decided by the owner** | Closes the confirmation flagged at the M7 handoff (GDD §17, §18) |
| 2026-11-02 | **The Dialogue Manager editor update check is off on this machine:** the lead set `"check_for_updates": false` in `%APPDATA%\Godot\app_userdata\Blood & Sovereignty\dialogue_manager_user_config.json`, with the editor closed; only that key changed, and the change was verified | Done (lead) | Closes M7 QA's S3 finding. The setting stays per machine (§8.1): every other machine still needs it |
| 2026-11-02 | **M7 D1: two runtime owners, one entry point.** A new `Quests` autoload (order 3, after `GameState`) owns a `QuestBook`; `GameState.apply_consequence` stays the only way content changes state and applies quest effects to the book. A pure `ConsequenceRunner` fixes the order: the effects, then follow-up rounds (approach consequence and `on_complete`, or `on_fail`), then fail passes until one changes nothing, within `round_limit` (2 per quest + 2; the review replaced a fixed cap of 8); each manager sends `changed` once. `GameState.apply_effects` applies a raw list the same way (debug menu, tests). No new consequence system | Done (lead) | One writer of state keeps it testable and traceable (§7, §8.4.3) |
| 2026-11-02 | **M7 D2: quest rules** (§8.2 "As built"), with two lead decisions made during the build: **a quest that declares approaches completes only once an approach is recorded** and its required objectives are done; **starting an already-started quest is a silent no-op** (debug builds print a line). Completed and failed are final; recovery is authored content | Done (lead) | Without the first, an approach's consequence could be skipped silently; the second lets an inspectable re-apply a bundle that starts a quest |
| 2026-11-02 | **M7 D3: the closed-list types are exactly Q-53's quest types plus Q-20's item types:** conditions `ITEM_HELD`, `QUEST_STATUS_IN`, `QUEST_APPROACH_IN`, `QUEST_OUTCOME_IN`; effects `GIVE_ITEM`, `TAKE_ITEM`, `START_QUEST`, `COMPLETE_OBJECTIVE`, `RECORD_APPROACH`, `RECORD_OUTCOME`, `FAIL_QUEST`, appended to the enums. **No objective-done condition.** The bridge has eight methods (`has_item`, `quest_status_is`, `quest_approach_is`, `quest_outcome_is` added) | Done | Q-53 approved these and no others; adding a type needs the owner's approval (CLAUDE.md) |
| 2026-11-02 | **M7 D4: references by id.** `on_complete`, `on_fail` and `ApproachData.consequence` are `csq_…` ids resolved through the consequence registry; the quest lint checks they resolve | Done (lead) | As dialogue does; §8.4.1 had said `ConsequenceData` |
| 2026-11-02 | **M7 D5: save version 2 and the first real migration.** `MANAGERS` gains `quests` → `/root/Quests`; `SAVE_VERSION` 2. `1 → 2` adds an empty `quests` section and changes nothing else; a stray `quests` key in a version-1 file is replaced, not refused. **Every manager's `validate_save_data` runs before anything is applied** (`SaveSections`); a refusal is `ERR_INVALID_DATA`. Tested against **three genuine M6 saves** written by the unchanged M6 build (`tests/m7/fixtures/m6_genuine_*.json`), which load intact | Done | Closes M6 D4's "the first real migration is written with the first real format change" (§6.4). Version 1 ignored unknown keys, so replacing one loads the save exactly as M6 did |
| 2026-11-02 | **M7 D6: Enhanced Senses** as an investigation mode: `senses` (Q, gamepad Y) toggles it; free (no Blood until M8) and available from the start (story unlock M14 [old numbering: now M15]); the approved M3 look ported unchanged from `tests/art_scene/`; `EventBus.senses_changed(active)`; `SensesHighlight` rims a visible clue, `SensesReveal` makes a clue exist only under Senses. **Lead decision during the build:** a clue's rim and particles hide while a character (the `player` or `npc` physics layers) covers it. The M3 warm glint on every interactable without Senses is not ported | Done | Art Bible §8.3. The rim sits above the whole world, so it would otherwise be drawn over a person standing on the clue |
| 2026-11-02 | **M7 D7: Senses never hold the only way to required information.** The Senses-only clue belongs to the Investigate approach; Talk reaches the same information through an NPC | Done | Art Bible §4.3; quest template field 6 |
| 2026-11-02 | **M7 D8: the journal** (`journal`: J, Tab, gamepad Back; menu id `journal`): pauses the tree; fixed 560×288; quests in Active, Completed and Failed sections in registry order; objectives done or not, optional marked; the items held. Words only: no numbers, no approach labels | Done | GDD §1A, §12.4.8; TDD §8.2 "reads `Quests` state and `QuestData` text" |
| 2026-11-02 | **M7 D9: the debug menu** takes items from the item registry and gains a Quests page whose controls apply one effect each through `GameState.apply_effects`, so every approach and outcome is reachable | Done | Quest template field 17 |
| 2026-11-02 | **M7 D10: the demo quest `quest_demo_broken_seal` is non-canon greybox content** (`demo` ids, the M5 cast and locations); its design notes are the first in `docs/quests/`, a folder the quest template had planned for M12. It has no failure path; fixture quests prove failure and recovery | Done | M7's "Done when" needs a design note; failure is proven where it fits naturally |
| 2026-11-02 | **M7: an inspectable's consequence may use only repeatable effects:** flags, attitudes, items and starting a quest (`tests/m5/lead_inspectable_content_test.gd`). Recording a choice, completing an objective, recording an approach or outcome and failing a quest are refused | Done (lead); extends M5 D14 | An inspectable applies its consequence on every use |
| 2026-11-02 | **M7 review W1: fail passes until nothing changes, and a round limit from the rules.** Each fail pass uses a fresh `WorldView`, and another pass follows whenever one failed anything (before, only after an `on_fail`, with one stale view). The fixed cap of 8 rounds became `ConsequenceRunner.round_limit(book)` = 2 × the quests + 2; reaching it is reported as a bug in the quest rules | Done (A2); tests that fail without the fix (a three-quest cascade, a 12-quest chain) | Completed and failed are final, so every chain ends within 2 rounds per quest; a fixed cap could only cut legitimate chains |
| 2026-11-02 | **M7 review W2: the journal lists only the objectives the player can still act on** (`JournalView.shows_objective`): common and done ones always; every route's open ones while no approach is recorded; only the recorded route's once one is; on a completed or failed quest, only common, recorded-route and done ones. The not-done mark is `[-]` | Done (A4); a test fails without the fix | It listed the untaken route's objectives; `[ ]` collapsed in the placeholder font |
| 2026-11-02 | **M7 review W3: `GameState.reset()` resets `Quests` too,** so it means a new story state. `load_save_data` clears only `GameState`'s own state, so the load order stays safe | **Decided by the lead**; done (A2), tested in both orders (`integration_reset_test`) | A future New Game would otherwise have kept the old quests |
| 2026-11-02 | **M7 review, accepted:** `RECORD_APPROACH` doesn't check `available_if` (dialogue conditions are the gate); a refused current save is deleted on the next save in that slot (the M6 rule; reachable only by renaming ids without a migration, which is forbidden); `can_start`, `available_approaches` and `any_met` are unused in the game; the rim's per-frame cost; fail conditions aren't re-checked after the debug setters or a load; files over 300 lines (`game_state.gd` 350, `save_manager.gd` about 359, `debug_menu.gd` 322, `journal.gd` 307, `build_demo.gd` 744) | Accepted (lead) | Recorded in plan §6 |
| 2026-11-02 | **M8 built** (combat core and light stealth; plan `.claude/plans/m8-combat-core-and-light-stealth.md`, D1–D16, plus Shadow Step from the owner's M8 brief). The rows below record its decisions | **Accepted by the owner on 2026-11-02** on 1,034/1,034 tests, real-game QA, the restart test, mutation testing and the independent review (plan §5). Visual, feel, physical-controller and readability review are deferred to the full-game review | Roadmap M8 |
| 2026-11-02 | **M8 D1: no vampire rules.** One kind of damage (`DamageInfo.kind` is only how a hit was delivered); human greybox enemies with no family; no sunlight, fire or special deaths | Done | Q-09 stays open (owner); M8 depends on none of it (Q-09 decided 2026-11-02, after M8) |
| 2026-11-02 | **M8 D2: components, no combat manager.** `Health`, `Hitbox`, `Hurtbox`, `DamageInfo`, `CombatLayers`, `Feedable` (§4.3). A hurtbox checks its overlaps every physics frame and takes one hit per swing; each hit goes to `Health`, then `hit_received` and `EventBus.hit_landed`. Lead additions at integration: `Feedable.retire()` and `Health.debug_set_current()` | Done (lead) | §7 "CombatManager: not needed"; presentation follows the bus |
| 2026-11-02 | **M8 D3: layers.** The player body masks `world`, `npc`, `enemy`; enemies mask `world`, `player`, `enemy`; `player_hit` and `enemy_hit` separate the teams; the sight cone is on `sight` and line of sight is a ray against `world` (§4.4) | Done | No friendly fire; walls are the only thing that blocks sight |
| 2026-11-02 | **M8 D4: named input actions** `attack`, `dash`, `blood_bolt`, `shadow_step`, `feed` (§9 "Player") instead of `ability_1`–`3` | Done | A small fixed set, readable hints; rebinding is M18 |
| 2026-11-02 | **M8 D5: player combat numbers** (§9 "Player"). As built: the swing timings chosen within the plan's numbers (0.28 s light swings, 0.43 s heavy); **hit-stop only on hits Adrian lands**; the dash keeps ignoring enemies after it ends until his feet are clear of them | Done | Exports, tuned at the full-game review |
| 2026-11-02 | **M8 D6: abilities.** Blood Bolt and Shadow Step cost Blood; Enhanced Senses costs 1 Blood per second, can't start at 0 and turns off at 0; with Senses on, an enemy's wind-up and stagger get the approved rim; all available from the start until story unlocks (M14) | Done [SUPERSEDED by OB-2026-11-08 Blood decision and addendum 3 (§13 row 2026-11-08; M14 plan §4C G2–G3)] | GDD §9; nothing required depends on Senses |
| 2026-11-02 | **M8 D7: feeding.** Hold `feed` for 0.8 s on the nearest available `Feedable` within 20 px; +40 Blood, +25 Health, the target defeated; its `consequence` goes through `GameState.apply_consequence`. The demo records a flag only | Done [SUPERSEDED: one press since addendum 2; Health only since the Blood decision (M14 plan §4B F4, §4C G3)] | GDD §12.7: the moral side is authored per target. Which tag feeding on a hostile human records is a story decision (GDD §9) |
| 2026-11-02 | **M8 D8: the `Vitals` autoload** (order 4, after `Quests`, before `SaveManager`) holds Adrian's Blood; `GameState.reset()` resets it. Not the HQ's Blood reserve, which stays planned for `GameState` (M9) | Done (lead) [SUPERSEDED by OB-2026-11-08 Blood decision and addendum 3 (§13 row 2026-11-08; M14 plan §4C G2–G3)] | Long-lived player state, not story state (§7) |
| 2026-11-02 | **M8 D9: save version 3.** `MANAGERS` gains `vitals`; `2 → 3` adds `{"blood": 100}` and changes nothing else; tested on **four genuine M7 saves** (`tests/m8/fixtures/m7_genuine_*.json`). Health is not saved (full at every checkpoint); nothing about a fight is saved | Done [SUPERSEDED in part: version 7 drops `vitals` (§13 row 2026-11-08)] | §6.2–§6.4. The genuine M6 and M7 fixtures stay as backward-compatibility evidence |
| 2026-11-02 | **M8 D10: death and respawn** at the last checkpoint (`SaveManager.get_last_checkpoint()`, or the start), revived while the screen is black, nothing reloaded, never a game over. As built: the fallbacks (wait for a busy router, fall back to the start, retry an abandoned trip, revive in place after three failures) and a load finishing while dead reviving him | Done | §9 "Player". He can never be left lying with no way back |
| 2026-11-02 | **M8 D11: one enemy archetype**, the brawler, with a readable 0.55 s wind-up, a stagger at 15 Health and the pure `EnemyBrain` | Done | GDD §9: variety from behaviour variants later, not new mechanics |
| 2026-11-02 | **M8 D12: the guard,** an enemy with a fixed patrol, a 72 px ±35° cone plus line of sight, `GuardAlert`'s three states, an alarm that engages enemies within `alarm_radius`, and a takedown from behind. As built: **by inheritance from the brawler** (one level; the stealth parts are components and pure rules) | Done (A3) | Q-19 light stealth; the contract puts its API on the root, and in a fight it is the brawler |
| 2026-11-02 | **M8 D13: engagement and the combat clock.** `enemies_engaged` from aggro until defeated or home; a debug-only clock counts combat seconds of unpaused real time, not saved | Done | §11 "Combat and HQ time share" |
| 2026-11-02 | **M8 D14: not targetable while blocked.** Any input block but `&"dead"` makes Adrian invulnerable; enemies don't aggro, attack or keep a wind-up; `Player.is_targetable()` is the one check | Done | No hits during a menu, a conversation or a transition |
| 2026-11-02 | **M8 D15: greybox presentation.** Code-drawn palette shapes, no image files; hit flash, hit-stop, whole-pixel shake, 1×1 sparks; no damage numbers; a fixed 122×36 HUD with bars and words, hidden under menus; a debug hitbox overlay and a shake toggle until M18 | Done | Art Bible §7, §8.3, §9; nothing art-approved |
| 2026-11-02 | **M8 D16: two demo locations,** `loc_demo_arena` and `loc_demo_corridor`, built by `tools/world/build_demo_combat.gd` from `build_demo.gd`, reached by two doors in the yard's back wall; one demo consequence. As built: the builder **keeps the bytes of an output whose text is unchanged** apart from node ids, so the street and study stay byte-identical | Done | The M4 playthrough route is untouched |
| 2026-11-02 | **M8 integration (lead):** the M5 NPC lint's flood ignores the `enemy` layer (enemies aren't NPCs); the M4 playthrough masks the HUD panel like the prompt (`hud_rect`), after which its camera numbers equal M4's and M7's | Done (lead) | Both suites measured something the new HUD and enemies changed, not a regression |
| 2026-11-02 | **M8 review W1: an interrupted feeding is "unnoticed"** when an input block (a menu, the pause or the journal, a conversation, a transition) cuts it: `Feedable.cancel(noticed)`, `last_cancel_noticed()`. Pausing during a stealth takedown no longer alarms the guard | Done | Independent review: 0 critical, 3 warnings, all fixed |
| 2026-11-02 | **M8 review W2: enemy tell rims ignore character occlusion.** `EnhancedSenses.add_highlight(..., occluded_by_characters := true)`; enemies pass `false`, so a wind-up or stagger rim stays visible while Adrian overlaps the enemy. An explicit exception to the M7 rule, which still holds for clues | Done | A tell must be seen at striking range, where Adrian always stands close |
| 2026-11-02 | **M8 review W3: corridor tuning.** The corridor guard's `alarm_radius` is 448 and its brawler's `leash_range` 480 (instance overrides); the defaults stay 160 and 200 | Done | The alarm is measured from wherever the guard is on its patrol, so the defaults didn't reach the brawler |
| 2026-11-02 | **M8 review: Enhanced Senses off from Adrian's death until he respawns** (blocked on `player_died`, released on `player_respawned`) | Done | No Senses and no Blood drain while he is down |
| 2026-11-02 | **M8 known limitations, accepted:** no physical controller tested; greybox only; a pause or menu cancels a running swing or dash; an unaware brawler is feedable but practically always notices first; loading while dead revives Adrian at `load_finished`, after the fade-in (about 0.3 s seen in the defeated look); the corridor stores the guard's and brawler's tuning as instance overrides; no enemy pathfinding; the translucent cone blends off-palette pixels; scripts over about 300 lines (`enemy.gd`, `save_manager.gd`, `debug_menu.gd`, `player.gd`); no screen-shake option until M18 | Recorded | Roadmap M8 lists them with what was deferred |
| 2026-11-02 | **Q-09, Q-16 (deaths), Q-18 and Q-21 decided by the owner** (GDD §17), as they affect the architecture: M9 may use the sunlight rule (lethal over minutes, not seconds) as the cause of the dawn deadline; no calendar, so the night progression has no dates or calendar-dependent systems; operation failures are authored consequences, never a hidden random failure. M10's turn action must refuse a candidate whose turning failed, and a failed turning never kills; recruits die only in story-flagged missions and the finale (§10). Betrayal was decided later the same day (the Q-60 row below) | Decided (owner); M9, M10 not built | GDD §8.2, §8.4, §10.5; Narrative Bible §2 |
| 2026-11-02 | **M9 built** (the night cycle and the HQ; plan `.claude/plans/m9-night-cycle-and-hq.md`, D1–D17). The rows below record its decisions | Built and verified; ready to close only after QA and mutation testing finish. **Accepted by the owner on 2026-11-02** | §3, §5, §6, §7, §8.3, §9, §11 "As built (M9)" |
| 2026-11-02 | **M9 D1: the vampire rules M9 uses** (Q-09). Sunlight is the dawn deadline: a night clock, a first-light warning and a forced retreat to the HQ, never damage, death or a game over. Sleeping through the day is why the night ends at the HQ's bed. The HQ's Blood reserve is one undifferentiated amount and **never refills Adrian** (only feeding does, M8); its sources and the human/animal distinction wait for the recruits (M10 onward). Turning, transition, death, ageing and folklore are not used | Done; design proposed | GDD §8.2, §11; the rules are the owner's, their use here is a proposal |
| 2026-11-02 | **M9 D2–D4: phases and the clock.** Dusk, night, dawn (never saved); a new game starts in the opening night (night 0, clock stopped); 480 s per night, first light at 90 s left; leaving the HQ at dusk begins the night, sleeping at the HQ's bed ends it; operations are reached on foot | Done | No deadline in a night that had no dusk; M4–M8 start where they did |
| 2026-11-02 | **M9 D3 addition (lead): inspect notices hold the night clock**, like dialogues and menus | Done | A notice is read like a dialogue, so it holds the clock the same way (lead) |
| 2026-11-02 | **M9 D7: a deterministic resolver.** Playable results from authored conditions (failure, success, progress, else failure); assignments by score = rating + intel + band modifier against the difficulty. No randomness | Done | Q-21 rules out hidden random failure; the board shows the expected result in words |
| 2026-11-02 | **M9 D9: two new autoloads, `Headquarters` (5) and `NightCycle` (6),** between `Vitals` and `SaveManager`. **A deviation from §7's plan,** which put money and the Blood reserve in `GameState` and notoriety in `Factions` (M11) | Done | Faction resources and the night cycle aren't story state: like `Vitals` (M8), each gets its own small autoload and save section, and M5's `StoryState` stays unchanged. M11 decides whether notoriety moves to `Factions` (with a migration) |
| 2026-11-02 | **M9 D13: save version 4.** `MANAGERS` gains `headquarters` and `night_cycle`; `3 → 4` writes literals (a new game's HQ, the opening night) and changes nothing else; tested on **four genuine M8 saves** (`tests/m9/fixtures/m8_genuine_*`) | Done | §6.4; the same pattern as M7 and M8 |
| 2026-11-02 | **M9 review W1: an enemy's `defeat_consequence`** (`actors/enemies/enemy.gd`), applied through `GameState.apply_consequence` only on a combat death, never on feeding. The corridor guard's is `csq_demo_guard_defeated` (sets `flag_demo_guard_taken_down` only; builder constant `GUARD_DEFEAT_CONSEQUENCE` in `tools/world/build_demo_combat.gd`); feeding on it records `csq_demo_guard_taken_down` (that flag and `flag_demo_fed_on_enemy`) | Done | Beating the guard in combat also completes `op_demo_quiet_guard`; the eliminate objective doesn't demand feeding |
| 2026-11-02 | **M9 review W2: a one-off operation leaves the board only after a success,** or while one of its failure conditions holds. A partial result or a plain failure keeps it available; the broken seal's partial pays nothing, so it can recur | Done | Fail forward (Q-21): a one-off operation is never lost to a failure that changed nothing |
| 2026-11-02 | **M9 review I1, I2: deaths and the clock.** A death during the forced retreat's trip waits for the respawn, then retreats again (or dawns at the HQ if he respawned there); Health back above 0 without a respawn (the debug menu) releases the clock's dead hold | Done | The night always ends, and never stays held by a stale death |
| 2026-11-02 | **M9 known limitations, accepted:** `night_cycle.gd` is about 430 lines (about 280 of code; the forced retreat's state machine could become its own class); after 3 refused trips to the HQ, dawn runs where Adrian stands and the next door he uses begins the night (practically unreachable); the save checks don't compare sections with each other | Accepted (lead) | Recorded for the full-game review |
| 2026-11-02 | **Q-60 decided by the owner** (GDD §17): option A, defectors only, with return rule (ii). For M10's `Roster`: the betrayed state is reachable only for defectors, only through authored conditions evaluated without randomness; low loyalty alone never triggers it; no code path kills a recruit through betrayal (Q-16); no return rule in code (§10) | Decided (owner); M10 not built | GDD §10.3; Narrative Bible F-52 |
| 2026-11-02 | **M10 built** (recruitment and loyalty; plan `.claude/plans/m10-recruitment-and-loyalty.md`, E1–E13). The rows below record its decisions | **Complete, accepted by the owner on 2026-11-02** after two closure fixes (rows below) | §3, §5, §6, §7, §8.3, §8.4, §9, §10, §11 "As built (M10)" |
| 2026-11-02 | **M10 E1–E4: kinds, states, loyalty.** `RecruitData.Kind` HUMAN or DEFECTOR; the GDD §10.3 states as strings, never dead (Q-16); loyalty 0–100 in three bands (wavering below 34, steady below 67, devoted from 67), shown only as bands (Q-17); loyalty changes only by the authored rule table on `GameState.choice_recorded`, for every recruit from met to active | Done; numbers proposed | GDD §10.3, §10.4; one tag record feeds every recruit's own values |
| 2026-11-02 | **M10 E5 and lead decision: informed consent through `RecruitmentFlow` only, and consent must be current.** Disclosure → ask → turn in one flow; a `ConsentRecord` the Roster accepts only from the flow that issued it, after that disclosure, once; a later declined ask withdraws earlier consent; a turning uses up the agreement. No story effect, bridge method, dialogue or consequence reaches it (`tests/m10/vocab_consent_guard_test.gd`, the dialogue lint) | Done (lead) | The Q-10 fixed point: a consent given once, long ago, must not turn someone who would now say no |
| 2026-11-02 | **M10 E6: the turning result is authored, never random** (`turning_fails_if`). Cost 30 from the HQ's Blood reserve, paid either way; dusk at the HQ only; 3 transition nights | **`[PROPOSED]`** (lead reading of Q-09 with Q-21); numbers demo values | Q-09 says a turning is not guaranteed, Q-21 rules out hidden randomness; the risk is authored and shown first |
| 2026-11-02 | **M10 E7 and review W2, W3: betrayal.** Only a recruited or active DEFECTOR whose authored `betrayal_conditions` all hold, **and who was already wavering at an earlier dawn** (the saved `warned`, W3); the lint requires a wavering band on itself plus a non-negated condition that isn't about its own state or a band (W2). No defector in M10's content | Done (lead) | Q-60: warning signs first, never low loyalty alone; W3 makes the band visible for at least one dusk before any betrayal |
| 2026-11-02 | **M10 E8–E10: assignee, dawn, saves.** The plan gains `assignee` ("your contacts" or an assignable recruit); a planned assignee who can no longer go is cleared at once; the roster's dawn step runs after the outcomes, before the autosave; **save version 5** (`roster`, `plan.assignee`), `4 → 5` writes literals, tested on **three genuine M9 saves** (`tests/m10/fixtures/m9_genuine_*`) | Done | §6.4 rules; the board and dawn agree on who goes |
| 2026-11-02 | **M10: `Roster` is autoload 6, before `NightCycle`.** **A deviation from §7's plan,** which put it after `NightCycle` | Done | `NightCycle` connects to `Roster.changed` in `_ready()`; `MANAGERS` loads `roster` before `night_cycle` |
| 2026-11-02 | **M10 review fixes:** the debug menu can't put a recruit in transitioning or active except from those states (W1); a recruit never met has no band; `PresenceCondition` also re-checks on `Roster.changed` | Done | Debug tools must not bypass the consent path; an unknown recruit has no loyalty yet |
| 2026-11-02 | **M10 known limitations, accepted:** `roster_manager.gd` (about 570 lines) and `night_cycle.gd` (about 520) are over the ~300 guideline; `WorldView` and `ConsequenceRunner` look up the `Roster` autoload when no roster is passed; `choice_recorded` fires after the quest fail checks, so a quest failing on a loyalty band updates one change late (no content does it) | Accepted (lead); **carried forward by the owner** as technical debt (2026-11-02): the script sizes, the direct `Roster` autoload coupling and the missing real-game failed-turning and betrayal scenarios are reassessed only when those systems are next modified | The lead judged each small and unreached by the current content; recorded so a later milestone can revisit them |
| 2026-11-02 | **M10 closure fixes (owner):** (1) when a `turning_fails_if` condition already holds, the disclosure says "As things stand, this turning will fail" instead of "not certain"; the disclosure → ask → turn order and the authored result are unchanged. (2) An assignment's report text names whoever went through `{who}` (`DawnReport.WHO`, `assignee_name`): the recruit's name, or "Your contacts"; the three demo assignments now use it, and their briefings say "Whoever goes". The operation lint rejects "your contacts" in an assignment's report text and `{who}` in a playable operation's | Done | The player is told the known result before consenting; the report credits the actual actor |
| 2026-11-02 | **M11 built** (the family simulation and the manipulation loop; plan `.claude/plans/m11-family-simulation.md`, F1–F10). The rows below record its decisions | **Built and verified; not accepted by the owner yet** (numbers: plan §4) [SUPERSEDED by the 2026-11-03 rows below: owner accepted and closed M11 on 2026-11-03 ([OB](owner-briefs/OB-2026-11-03-m11-closure-handoff-reviewed-and-accepted-m11-is-formally-cl.md))] | §3, §5, §6, §7, §8.3, §8.4, §10.1, §11 "As built (M11)" |
| 2026-11-02 | **M11 F1: the canon boundary.** The four families and their names are established; their starting attributes and relations are GDD §12.4.1–12.4.2's proposed profiles. Every event, rumour, phrase, key figure and operation M11 adds is greybox and non-canon (ids `*_demo_*`; titles the player sees end "(greybox)"). Heads have no identity: a state and a generation count | Done (lead) | No new canon; Q-14 and Q-50 stay open |
| 2026-11-02 | **M11 F2: state and saves.** `Factions` (autoload 8, after `NightCycle`, as §7 planned) holds a `PoliticsState` and the night's queue; content is one `PoliticsContent`. **Notoriety stays in `Headquarters`** (`Factions` reads it), settling §6.2's open question. **Save version 6**: `5 → 6` writes the literal `factions: {}` (a new game's world); the queue is saved; tested on **four genuine M10 saves** (`tests/m11/fixtures/m10_genuine_*`) | Done (lead) | No migration of an accepted section; a consequence queued before a save must survive it (§8.4.2) |
| 2026-11-02 | **M11 F3: the political vocabulary.** Two closed lists of its own, `PoliticalEffectData` (14 types) and `PoliticalConditionData` (13), plus `HarmEventData`; `ConsequenceData` gains `political_effects` and `harm`; `ConditionData` gains only `INTEL_TIER_IN` (with the bridge's `intel_tier_is`). **Attribution rides on `RECORD_ATTACK`**, so `OutcomeData` is unchanged | Done (lead); the types follow GDD §12.4.5's and §5.1's planned lists | Closed lists, not a scripting language (GDD §12.8); dialogue reads only the tier (Q-53) |
| 2026-11-02 | **M11 F4, F5: the dawn order and explicit dependencies.** Dawn's work moves into `DawnProcessor`, which gets the HQ, Roster, Factions, GameState, the operation registry and the autosave passed in; outcomes apply before the politics; the political steps (2b–6) run before the roster's dawn (6b), so harm reaches loyalty before the betrayal check (§8.3). `StoryContext` replaces the story path's autoload lookups (§8.4.3) | Done (lead) | Fixes the M10 coupling debt for the paths M11 touched; nothing else redesigned |
| 2026-11-02 | **M11 F6: no randomness; the family turn's tie-break is priority, then least recently fired, then id.** **Replaces** the seeded tie-break of GDD §12.4.5 and §10.1 (and the planned `rng_seed`) | Done (lead) | Q-21 and the owner's rule of no hidden probability: the same state gives the same dawn, and nothing can be rerolled |
| 2026-11-02 | **M11 F7: attribution.** Adrian: standing worsens one step at once; framed: the victim's relation with the framed family worsens one step at once and the attack waits; unknown: it waits. At a later dawn each waiting attack is checked once: Intelligence ≥ exposure → the truth comes out (standing worsens one step); otherwise dropped | **`[PROPOSED]`**; the meaning of "exposure" is for the owner to confirm (GDD §12.4.4: its wording reads opposite to its rule; the build follows the rule) | Deterministic, so players can learn it |
| 2026-11-02 | **M11 F8: assassination, recovery and crises.** Supports −1 or −2 and Stability −1 for a key figure, vacancy 3 nights (−1 at Resources ≥ 4, +1 at Stability ≤ 1), the replacement type by rule; a head: Stability −2, a 3-dawn succession, a new head; slow recovery every 3 dawns at Resources ≥ 2; fragmented at Military ≤ 1, paralysed by losses of 3 within 2 nights for 2 dawns, civil war at Stability 0 in a succession, isolated with no friendly relation (Draven starts isolated). Attributes clamp to 0–5; no rule removes a family (Q-46) | Done; **numbers `[PROPOSED]`** (lead tuning) | GDD §12.4.4 and §12.4.6 tables; the balance run checks them |
| 2026-11-02 | **M11 F9: Civilian Harm and loyalty.** Weight = severity × intent + circumstance (≥ 1); bands noticed 2, feared 6, infamous 12; a rise records `civilian_harm_rose` (`protects_humans` −10); deliberate harm or leverage records `targeted_innocent` (hard line 2; `protects_humans` −15); the Butcher gains 0, 1 or 2 by intent; reputation whispered from 3, known from 6 | Done; **numbers `[PROPOSED]`** | GDD §12.6, §12.7; Q-57, Q-58: a threat alone is never harm |
| 2026-11-02 | **M11 F10: presentation.** The HQ politics table opens the politics screen: per family the name, the tier in words and `Factions.assessment()` phrases. The dawn report's political lines sit after the operations and before the roster lines; crisis and recovery lines only at reliable intelligence or better. Raw numbers only on the debug Factions page | Done (lead) | Q-51; vague is never wrong, and silence isn't misleading |
| 2026-11-02 | **M11 known limitations** (lead): `factions_section.gd` (about 490 lines), the factions lint (about 476), `debug_menu.gd` (about 377) and `night_cycle.gd` (still about 508, the M10 debt) are over the ~300 guideline; the political report text is hard-coded in the rule classes; informants and double agents exist only as state set by effects; the test figure's replacement has no approaches; `WarResolver` and war modifiers are not built (M16) | Recorded; for review at M11 closure | So the owner's review and a later milestone can revisit them |
| 2026-11-03 | **Owner decisions on M11.** **Q-61, option B:** `exposure` keeps its name (alarms, witnesses, evidence; 0–5) and more of it is easier to trace: a waiting attack is traced when victim Intelligence + exposure ≥ `Politics.TRACE_THRESHOLD` (6; Intelligence 5 still misses exposure 0, Intelligence 0 never traces). Demo exposures: careful frame 3 and sloppy frame 4 on Draven (Intelligence 2: hidden, traced), clean ambush 3 on Draven (hidden), Morvane head strike 3 (Intelligence 3, lowered to 2 by `fe_demo_morvane_contenders` on the strike's dawn: 5, unsolved). Exposure is capped at `Politics.EXPOSURE_MAX` (5); the applier and the lint refuse more. **Lead decisions approved:** (a) the family turn's tie-break: priority, least recently fired, id, no seeded random number (F6); (b) notoriety stays in `Headquarters` (F2); (c) crisis and recovery lines in the dawn report only at reliable intelligence or better (F10); (d) Draven starts isolated (literal GDD relations): monitor Draven's balance in future development, and don't change its starting position without evidence and a separate design decision; (e) paralysis at losses of 4 within 2 nights (`PARALYSIS_BLOWS` 4, after the review's change from 3); (f) a rule-placed civil war ends when the family's succession ends. **Not yet approved:** the 14 political effect types, 13 political condition types and `INTEL_TIER_IN` (F3), awaiting the owner's review | **Decided by the owner** (a–f, Q-61); `TRACE_THRESHOLD` 6 is `[PROPOSED]` tuning | Supersedes the open parts of the F2, F6, F7, F8 and F10 rows above, which stay as written; GDD §12.4.4, §17 |
| 2026-11-03 | **Owner approval of M11's API and closure.** Approved: `INTEL_TIER_IN`; all 14 political effect types (including those M11 content doesn't use yet: `SET_CRISIS`, `CLEAR_CRISIS`, `SET_INFORMANT`, `SET_DOUBLE_AGENT`, for established future mechanics); 11 political condition types (`ATTRIBUTE_AT_LEAST`, `RELATION_IN`, `STANDING_IN`, `REPUTATION_LEVEL_IN`, `HARM_BAND_IN`, `CRISIS_ACTIVE`, `FIGURE_STATE_IN`, `FIGURE_REPLACEMENT_IN`, `HEAD_STATE_IN`, `NOTORIETY_AT_LEAST`, `UNSOLVED_ATTACK_ON`). **Removed:** `ATTRIBUTE_AT_MOST` (a negated `ATTRIBUTE_AT_LEAST` one higher; the two demo events were rewritten that way) and `NIGHT_AT_LEAST` (unused; authored story flags). `HEAD_STATE_IN` and `CRISIS_ACTIVE` both stay (leadership and crisis are distinct). **Q-61 confirmed:** traced when victim Intelligence + exposure ≥ 6, exposure 0–5, threshold 6, the corrected demo values and boundary tests kept. **M11 complete and accepted** | Decided (owner) | No new types without the owner's approval |
| 2026-11-03 | **M12 built** (audio and sound design foundation; plan `.claude/plans/m12-audio-foundation.md`, G1–G7). The rows below record its decisions | **Built; in verification; not accepted by the owner yet** (numbers: plan §5) [SUPERSEDED: owner approved M12 for closure on 2026-11-04 ([OB](owner-briefs/OB-2026-11-04-m12-handoff-reviewed-i-approve-m12-for-closure.md)); no acceptance row was added at the time] | §3, §4.1, §5, §6.6, §7, §9 "Menus" and "Audio (M12)", §11 |
| 2026-11-03 | **M12 G1: architecture.** The `Audio` autoload (11, after `SceneRouter`; saves nothing) plays ids only; the `AudioDirector` node in `Main` decides what plays when, from signals that already exist (`SceneRouter`, `NightCycle`, `GameState`, `Headquarters`, `EventBus`, and actors' own signals connected as they enter the tree), so no gameplay script was changed for audio. Menus play UI sounds through one helper, `UiSounds` | Done (lead) | Few autoloads; components over a manager; the director is testable with stand-ins |
| 2026-11-03 | **M12 G2: content.** One `AudioContent` (`content/audio/audio_content.tres`) with `SoundData`, `MusicTrackData`, `AmbienceData` and `LocationAudioData`, keyed by the closed id list in `AudioIds`, written by `tools/content/build_m12_audio.gd`. Variation by round robin over streams and pitch steps; no randomness | Done (lead) | Like `PoliticsContent`; the lint checks every id resolves (Q-21: no hidden randomness) |
| 2026-11-03 | **M12 G3: locations.** Every registered location has a profile (mood, music, ambience, surface): the HQ `home`; the street, yard, arena and corridor `town`; the study `interior`. **No demo location is `uncanny`:** the arena and the corridor are danger places but ordinary streets, so they stay calm until combat. `mus_uncanny` and `amb_uncanny` exist for later supernatural places | Done (lead and agent R); **`[PROPOSED]`** | Owner's cozy direction: no constant ominous drones in ordinary places (Art Bible §14.2) |
| 2026-11-03 | **M12 G4: music states** (`MusicRules`): dawn report > combat (any enemy engaged, held 3 s after the last) > the location's music. Entering combat uses fast fades (0.4 s out, 0.6 s in); every other change 1.2 s out, then 1.8 s in, never overlapping. Dialogue and menus duck Music and Ambience by −8 dB over 0.3 s; the dawn report doesn't. First light and leaving the HQ are effects, not music changes | Done; **numbers `[PROPOSED]`** (lead tuning) | Owner: no abrupt changes, never two tracks at once; calm returns after danger |
| 2026-11-03 | **M12 G5: settings.** `AudioSettings` in a `ConfigFile` at `user://settings.cfg`, per machine, separate from saves; four volumes 0–1 and Mute; damaged or missing files fall back to defaults and are reported. Nothing reads or writes it unless `Audio.settings_path` is set; tests always use `user://test_settings/` | Done (lead) | §6.6; tests must never touch the player's real file, as with saves |
| 2026-11-03 | **M12 G6: assets.** Downloads only from sources with a verifiable licence page and no account; CC0 first, then CC BY with credit. Each file: a ledger row (`candidate` until the owner approves), licence proof in `art_source/audio_licences/`, credits in `assets/CREDITS.md` (generated). One procedural placeholder (`amb_gaslamp`, `assets/placeholder/audio/`). Claude chose every file from its page's description, instrumentation and tags without listening | Done (agent R); every file awaits the owner's approval | Owner's audio permission (CLAUDE.md "Assets"); the art ledgers' discipline |
| 2026-11-03 | **M12 G7: verification.** Headless tests check what is requested (the dummy driver makes no sound): routing, buses, non-overlapping fades, round robin, settings, the director's event map, the audio lint; real-game QA records the requests | Done (lead); QA in verification | Nothing can be heard headless; what can be checked is what was asked for |
| 2026-11-03 | **M12 as built, details the plan left open:** (a) **the door sound plays only when a transition starts in the same frame** as the door's interaction, so a refused door, an edge exit, a respawn, a load or the forced retreat makes no door sound; (b) **an enemy's death sound comes from its `Health.died`**, so only a combat death sounds and a fed-on enemy is quiet apart from feeding; (c) **the feeding cue plays at `Feedable.feeding_started`**, as the bite begins; (d) **the forced retreat is read from the night clock** (0 at night away from the HQ, once a night), since `NightCycle` sends no signal of its own for it; (e) **pick-ups and builds are read from `GameState` and `Headquarters` diffs** (a newly held item, a newly built facility), as no item or facility signal exists; (f) **no state-derived cue plays during a load** (`SaveManager.is_busy()`); (g) **Music defaults to 0.8**, the other buses 1.0, so gameplay cues stay readable over the score; (h) **settings are saved only on a net change** when the audio screen closes, never when it is freed; (i) **the pause menu reads Resume, Load, Audio, Quit;** an order with Audio after Quit was rejected | Done (lead) | Each keeps gameplay scripts unchanged (G1) and avoids false or duplicate cues |
| 2026-11-03 | **M12 known limitations:** no captions (M18); MP3 loops may have small gaps at the seam (the music is MP3 as published); one placeholder (the gas lamp); every third-party file is `candidate`, so **`check_ledgers --release` fails until the owner approves them, by design**; Claude can't listen, so the files, the mix and the loops await the owner's ear at M14 (Art Bible §14.7); `audio_manager.gd` (320), the builder (336) and the audio lint (350) are a little over the ~300 guideline; the visual counterparts (§9 "Audio (M12)") are not checked by an M12 unit test | Recorded; for review at M12 closure | So the owner's review and M14 can revisit them |
| 2026-11-04 | **M13 H1: a title screen is the main scene.** New Game resets every manager to a fresh process's state, applies `NewGameData` (`content/story/new_game.tres`) and makes a `main.tscn` instance with an overridden start the current scene; Continue loads the newest save through `Main.start_slot`, and a refused load returns to the title. `main.tscn`'s defaults are unchanged | Done (lead, agent E) | A first-time player needs New Game, Continue and Quit; overriding an instance's exports leaves every test and harness unchanged |
| 2026-11-04 | **M13: the title's settings and saves rule.** The title reads the real `user://settings.cfg` only as the started scene with no path set (Main's M12 rule), and reads slots or starts a game only as the started scene or with a `user://test_saves/` folder; `tests/m13/flow_title_settings_guard_test.gd` guards it | Done (agent E) | The title replaced Main as the started scene, so it inherits the duty to keep tests off the owner's settings and saves |
| 2026-11-04 | **M13 H2: New Game begins at dusk, night 1, through `NightCycle`'s validated section load**; `NIGHT_SECONDS` 960 and `FIRST_LIGHT_SECONDS` 120 (`[PROPOSED]`, for M14). The `night_cycle` section accepts `seconds_left` 0–99,999 and `NightCycle` clamps it to the night on load; the `3 → 4` migration keeps its `480` literal | Done (lead, agent E) | The slice needs planning at dusk and 10–15 minutes of free play; a later, shorter night must not break saves; dusk uses `NightCycle`'s existing load, and the save version stays 6 |
| 2026-11-04 | **M13: the end-of-slice card** appears when a dawn report closes with `NewGameData.end_flag` set, once per session (memory only; New Game and Continue reset it) | Done (agent E) | The design's in-world end note stays; the card makes the end unmissable (H10, D10) |
| 2026-11-04 | **M13 D9: `{action_name}` tokens in inspect lines**, filled by `InputGlyphs.fill_action_tokens` for the last-used device | Done (agent E) | Key names in notes stay right on any device; a small UI addition, no new mechanic |
| 2026-11-04 | **M13 H7: optional `frames` on `Enemy`/`Guard`/`Npc`** (and `start_facing` on `Npc`), played on the existing `Sprite2D` by `ActorFrames`; poses from react rows (`staggered`, `defeated`, `wind_up`) or drawn from the idle frame; the Senses rim re-registered on frame changes during a tell. **Feeding presentation** (`FeedingEmbrace`, Q-37): a 6 px draw-in over 0.15 s and a Crimson 5 tint for 0.1 s | Done (agent V) | Unset frames keep the greybox, so the demo and its tests are unchanged; a Sprite2D keeps the rim and hit flash working |
| 2026-11-04 | **M13 H3, H4: world.** `PropAtlas` lets a prop draw from another atlas (null: the M3 atlas); `SensesRim` reads a prop's own atlas; `build_slice*.gd` are sub-builders of `build_demo.gd`; the HQ is re-skinned with every station and node name kept, `from_quay` added, and demo pieces gated by negated `flag_slice_active`, the bed's Sleep by `flag_slice_work_pending`. Builders avoid `const` typed collections of packed arrays (a Godot 4.7.2 crash) | Done (agent W) | `NightCycle.HQ_LOCATION` and the M9–M12 tests point at `loc_demo_hq`; gating keeps the demo unchanged |
| 2026-11-04 | **M13 H5, H10: content.** `build_m13_slice.gd`, called by the M11 builder: `kf_slice_factor` with three approach operations, four Sable events and a shared fallback (priority 10 and 1), four rumours (priority 60), every `csq_slice_*` bundle; every demo operation, event and rumour gated by "not `flag_slice_active`" | Done (agent C) | One run writes all political content; the slice's dawn shows only slice content; no new effect or condition type |
| 2026-11-04 | **M13 H8: export.** `export_presets.cfg` "Windows Desktop" and `tools/build/export_windows.ps1`; tests, tools, gdUnit4, docs, reports, art sources, builds and the Dialogue Manager's C# files excluded; output under `builds/` (ignored). **The exported game shares the project's user folder, so QA runs it only from a renamed project copy** | Done (agent E) | The roadmap requires a Windows build; the owner's saves and settings live in that folder |
| 2026-11-07 | **M14 built** (the UX redesign; plan `.claude/plans/m14-ux-redesign.md`, E1–E13, §4A). The rows below record its decisions | **Built; in verification; not accepted by the owner yet** | §3, §4.4, §5.1, §6.6, §7, §9 "The UX redesign (M14)" |
| 2026-11-07 | **M14 E1: Blood Veil replaces the dash and Shadow Step.** One `BloodVeil` node with pure `BloodVeilRules`, on the existing `dash` action and `DASH` state (ids kept so nothing that reads them changes); the `shadow_step` action, both nodes and their four classes removed, guarded by `tests/m14/combat_shadow_step_gone_test.gd`. 15 Blood (the owner's addendum), 1.6 s cooldown, a 0.15 s press buffer | Done (agents B, B2); **numbers `[PROPOSED]`** | The owner asked for Blood Veil instead of the dash (R18); Shadow Step duplicated it; the old dash was chainable about every 0.7 s |
| 2026-11-07 | **M14 §4A: the `AbilityStatus` contract** (group `player_ability`, `get_status()`, `use_refused(reason)`, `hud_order`) instead of an `AbilityData` resource; Blood Frenzy and Predatory Grasp as new nodes with pure rules; numbers stay exports | Done (lead's contract; agents B2, G2) [SUPERSEDED in part: Frenzy and Grasp removed and `AbilityStatus` lost its Blood fields (§13 row 2026-11-08)] | The bar, the journal, the guidance and audio read one small interface, never an ability's internals; six fixed abilities still don't need a resource |
| 2026-11-07 | **M14 §4A: the enemy API** `interrupt(source)`, `pull_toward(point, max_distance)`, `grasp_resistance`, and the builder-set exports `absent_when_flag`, `feed_blood_gain`, `feed_health_gain`; `Feedable` pays once (`was_fed`) | Done (agent B; lead's contract) [SUPERSEDED in part: `interrupt`, `pull_toward`, `grasp_resistance` and `feed_blood_gain` removed (M14 plan §4C; TDD §9 addendum 3)] | Bolt and Grasp act on enemies through a stable surface; no feeding loop (the owner's addendum) without saving enemy state: a registered flag per enemy |
| 2026-11-07 | **M14 E2–E4: guidance as a director, not calls from gameplay.** `GuidanceDirector` in `Main` derives the tracker, toasts, hints and visited flags from existing signals and state diffs; hints are `HintData` content with registered `flag_hint_*` flags; guidance writes state only while `flag_slice_active` is held | Done (agent G) | The `AudioDirector`'s pattern (M12 G1); no new save section; the demo and its tests unchanged |
| 2026-11-07 | **M14 E3: `ItemData` gains `purpose`, `body`, `found_at` and the kind `DOCUMENT`** (appended); reading a document grants it, so it lands in Notes | Done (agents G, C) | Still binary possession (Q-20); an appended enum value keeps every stored kind |
| 2026-11-07 | **M14 E4, E9: per-machine switches beside the audio settings** ("Text sounds" in `[audio]`; "Hints" in `[guide]` through `MachineSettings`) | Done (agent U) | One settings file, one screen, the M12 test-path guard covers both |
| 2026-11-07 | **M14 E8: the map's content is `MapData` (`content/world/gravenholm_map.tres`) and its rules the pure `MapKnowledge`**, reading only `Factions.intel_tier` and story flags | Done (agent M) | Q-51: holders are authored data shown only as confirmed, rumoured or unknown |
| 2026-11-07 | **M14 E9: no ticking clock;** `amb_fire` only while a `FireplaceFire` (group `audio_fire_source`) is visible; `TypingTicks` rate-limits the typing tick | Done (agent U) | The owner (R6–R8): a sound corresponds to something that exists; pleasant, never on every letter |
| 2026-11-07 | **M14 (lead, pass 2): the world builder is all or nothing** (a `Logger` catches any error; files restored; `--dry-run`, `--fault`) | Done (agent W) | M14 found the old builder reporting OK after a script error had saved a half-built scene |
| 2026-11-07 | **M14: `tools/qa/hidden_run.py`** for every non-headless run (hidden desktop, Dummy audio, posted input, `PrintWindow`, kill-on-close job, a sandbox `APPDATA` for every run, refusals) | Done (agent H) | The owner's mandatory data-safety rule: never a visible window or a sound on the owner's desktop, never the production export or the real user folder |
| 2026-11-08 | **M14 §4C (owner's addendum 3 and Blood decision): save version 7.** The `Vitals` autoload and the `vitals` section are removed; `6 → 7` drops `vitals` (a malformed one no longer blocks a load) and records `obj_slice_hear_hanne` as done in a save with the slice quest going. `AbilityStatus` loses its Blood fields; Bolt, Grasp and Frenzy and their Enemy API are removed (archived outside the project). The HQ's Blood reserve is kept. Also: guard awareness (INVESTIGATING appended to the alert enum; bodies, partners, noises, calls), the notebook and document reader (no new save state: read marks are registered flags), notices with reading time, deferral and `dismiss_notice` | Owner decisions; implementation by the lead's team; plan §4C |
| 2026-11-11 | **M14 §4D (owner's addendum 4).** (1) Expressions: `CharacterData.expressions` with seven names (neutral, warm, angry, afraid, sly, grim, startled); a line tagged `[#face=<name>]` shows that portrait and falls back to the base; the dialogue lint enforces the names. (2) Conversation memory: `story.talks_with` and `story.talked_recently` (bridge methods 12 and 13; read-only, nothing about recruiting). Counts use the existing StoryState counter `talks_<character id>`; recency is not saved. Memory that must survive a load is a flag set by a consequence. No new save section. (3) Witnessing: NPCs set `flag_seen_fight_<character id>` and `flag_seen_body_<character id>` only for what they could perceive. (4) `ReserveUse.in_play` decides whether the HQ screens show the Blood reserve; `Roster.can_turn_someone`. (5) Enemy stagger look (`enemy_stagger_look.gd`, whole-pixel row shifts); feeding split into four cues on their own signals. Record: M14 plan §4D and §5 | Built; in verification |
| 2026-11-01 | **Development aids:** six agents in `.claude/agents/` and Godot 4.7 notes in `docs/engine-reference/godot/`, adapted from Claude Code Game Studios (MIT; `.claude/agents/THIRD_PARTY_NOTICE.md`). The installed engine and the project validator win where the notes disagree | Done (lead) | Development tooling, not a game dependency; nothing ships |
| 2026-11-01 | **M3-T1: art-pipeline tooling in GDScript** under `tools/art/`. `ArtPalette` loads the `.gpl` master palette; `ArtConvert` handles background removal, area and nearest resizing, palette mapping without dithering, hard alpha and outline; `ArtCheck` covers size, grid, palette, black and white, alpha and feet baseline. Thin command-line wrappers run headless with `-s`. No external dependencies; tested with GdUnit4. `tools/` is excluded from export presets when they are created (M12) | Done; approved by the owner 2026-11-01 (area sampling preferred, nearest kept as an alternative; no rendering or camera changes) | "Godot-native first": no Python or other runtime to install, testable with the existing GdUnit4 setup |
| 2026-11-01 | **Release builds include only `release-approved` assets.** Placeholders, and assets made for the project that are still awaiting approval (whatever their production method), are excluded. A headless ledger check compares every file under `assets/` with `assets/ASSET_LICENSES.md`; in release mode it fails if any referenced asset is not `release-approved`. The export preset also excludes `assets/placeholder/` | Proposed: the ledger check is built in M3, the export filter when the preset is created (M12) [Old numbering: "M12" here is the current M13; the export presets were created in M13 (H8). Note: `export_presets.cfg` does not exclude `assets/placeholder/` (ISS-056)] | Owner AI-art policy (Art Bible §10) |
| 2026-11-01 | **Ledger check built (M3 Phase 4):** `ArtLedger` and `tools/art/check_ledgers.gd`. Normal mode: coverage, valid and unique rows, a provenance entry with a matching method. `--release`: every file under `assets/` (except `assets/placeholder/`) and every asset referenced by game content must be `release-approved` with a recorded final approval. Method `ai-pixel-map` added at M3 closure (D11) | Done; approved by the owner 2026-11-01 | Makes the release rule above executable |
| 2026-11-01 | **M3 art is authored as text pixel maps** (`art_source/**/*.txt`, rendered by `tools/art/render_pixel_map.gd`, `ArtPixelMap`). Colours are palette names, so off-palette pixels cannot exist; every pixel is diffable | Done; approved by the owner 2026-11-01 | Converting generated references did not survive 32 px (E1a); no external tool is needed |
| 2026-11-01 | **Greyscale readability metric** (`ArtReadability`): edge luma difference ≥ 16 on ≥ 80% of object boundary pairs, measured on real 1× captures (Art Bible §4.3). `check_asset` gained `pixel_scale` and `frames` rules | Done; approved by the owner 2026-11-01 | Turns the Art Bible's greyscale test into a number |
| 2026-11-01 | **Smooth light falloff** for `PointLight2D` (Art Bible §8.1). No rendering or camera settings changed in M3 | Decided by Claude as routine, reversible; approved with M3 on 2026-11-01 | Both pass readability; stepped draws ring targets across characters |
| 2026-11-01 | **M2: GdUnit4 6.2.2** as the test framework (addon, vendored in `addons/gdUnit4/`, editor plugin not enabled) | Decided by the owner | Reason for the dependency: assertions, test discovery, headless runner and JUnit/HTML reports that would otherwise be hand-built. Verified on 4.7.2 in M2. GUT 9.7.1 was the alternative considered |
| 2026-11-01 | **M2: `tests/tools/validate_project.gd`** as the headless validation step | Decided | `--import` and a null check on `load()` both miss parse errors; the validator counts engine errors through a `Logger` |
| 2026-11-01 | **M2:** the nine collision layers named in `project.godot` (§4.4) | Done | Code and scenes use names, not numbers |
| 2026-11-01 | 640×360, integer scaling, nearest filter | Proposed [SUPERSEDED by the M2 rows and the M3 art work: 640×360 is in use (§2)] | Pixel-perfect at common resolutions; confirm in the M3 art test |
| 2026-11-01 | Forward+ renderer | Proposed [SUPERSEDED by the owner's decision, 2026-11-01 (Forward+ decided by the owner; see the 2026-11-01 owner rows at the top of this log)] | Default; compare with Compatibility in M2 |
| 2026-11-01 | JSON saves at checkpoints only | Proposed. **Outcome (2026-11-02): built in M6** as JSON at checkpoints only, with a save point standing in for the HQ and chapter starts; the atomic write was changed so it never renames onto an existing file (see the M6 rows above and §6) | Security, readability, migration, and avoiding mid-scene serialisation |
| 2026-11-01 | Dialogue Manager addon | Proposed, pending M5 spike. **Outcome (2026-11-02): adopted**, v4.1.0, after the M5 spike passed all eleven criteria (see the M5 rows above and §8.1) | Dialogue is core; a custom system is a time sink |
| 2026-11-01 | No CombatManager or NPCManager autoloads | Proposed. **Outcome (2026-11-02): M8 built combat on components with no combat manager;** the only M8 autoload, `Vitals`, holds Adrian's Blood and no combat logic [`Vitals` was removed in M14; there is still no combat or NPC manager autoload] | Components and scene data cover these |
| 2026-11-01 | Explicit content registries | Proposed [Status update 2026-11-11 (D4): built from M5 (`core/content/*_registry.gd`)] | Avoid export-only folder-listing bugs |
| 2026-11-01 | Family simulation as authored events plus pure rules, resolved only at dawn, deterministic with a saved seed | Proposed. **Outcome (2026-11-02): built in M11** as authored events plus pure rules, resolved only at dawn, **with no seed**: the tie-break is deterministic (M11 F6 above) | Owner direction: lightweight, no real-time or grand-strategy simulation |
| 2026-11-01 | Closed sets of condition and effect types, not a scripting language | Proposed [Status update 2026-11-11 (D4): built in M5 (`ConditionData`, `StoryEffectData`) and M11 (14 political effect and 11 condition types, owner-approved 2026-11-03)] | Keeps the political layer data-driven without becoming an engine within the engine |
| 2026-11-01 | Five mission templates for all political and aggressive operations | Proposed [Status update 2026-11-11 (D4): built in M9 (`OperationData.Template`, T1–T5)] | Owner direction: reuse existing mission mechanics |
| 2026-11-01 | Reputation and Civilian Harm as internal values, read only through qualitative levels and bands | Proposed (owner decisions Q-43, Q-48) [Status update 2026-11-11 (D4): built in M11 (§10.1)] | No player-facing meters; content depends on levels, not numbers |
| 2026-11-01 | Replacement type chosen by rule from family state, not randomly | Proposed (owner decision Q-41) [Status update 2026-11-11 (D4): built in M11 (§10.1)] | Deterministic and testable; lets the player plan successions |
| 2026-11-01 | Turning gated on a recorded informed-consent state; no code path turns an unwilling character | Decided (owner decision Q-10) | Makes the core ideological line impossible to break by accident in code or content |
| 2026-11-01 | Seraphina's hard-line crossings stored as a violation record, not a counter | Proposed (owner decision Q-49) [Status update 2026-11-11 (D4): not built; Seraphina's state is M16] | Authored scenes need severity and context to judge a repeat; a counter would make it a two-strike rule |
| 2026-11-01 | Civilian Harm weight = severity × intent, adjusted by authored circumstances | Proposed (owner confirmation of Q-48) [Status update 2026-11-11 (D4): built in M11 (`systems/factions/civilian_harm_rules.gd`)] | Proportional consequences while staying deterministic and testable |
| 2026-11-01 | Political state reaches release UI only through `IntelAssessment` phrases; raw numbers are debug-only | Decided (owner decision Q-51) | No numerical strategy dashboard; numbers stay internal for the simulation, balancing, tests and the war |
| 2026-11-01 | **Player-driven dialogue and quests** (§8.4): one reusable `ConsequenceData` shared by dialogue, quests and operations; local story effects applied at once, political effects queued for dawn; NPC attitudes and the choice record in `GameState`; approaches and convergence in `QuestData`; pure `ConditionEvaluator`, `ConsequenceApplier` and `QuestRules`; no new autoload | Proposed (owner requirement, GDD §8A); the condition and effect vocabulary is decided (Q-53, 2026-11-01). **Built so far:** the dialogue foundation (M5) and the quest and item parts (M7; see the M5 and M7 rows); the recruit and political parts are still proposed [Status update 2026-11-11 (D4): the recruit parts were built in M10 and the political parts in M11] | Data-driven, deterministic and testable, without a scripting language, and within the dawn-only rule for political change |
| 2026-11-01 | Dialogue Manager kept as the first choice **for lines and flow only**, behind a `StoryBridge` limited to the closed condition types and consequence ids, enforced by a lint test; a minimal in-house runner is the fallback | Proposed, pending the M5 spike (acceptance criteria revised, §8.4.4). **Outcome (2026-11-02): built as described** in M5: the bridge is `story` with four methods, restricted at run time by the session and statically by the lint (§8.1 "As built") | Its plain-text format saves the most writing time. Its unrestricted expressions would bypass the closed lists |

# M4 plan: player movement and world foundation

Status: **authorised by the owner on 2026-11-01 for autonomous completion** (one consolidated handoff;
no commit without separate authorisation). Roadmap M4; TDD §2.2, §4, §7, §9 ("Player").

## 1. Goal
A playable top-down foundation: Adrian moves in 8 directions with keyboard or controller, collides with
the world, walks between connected locations through doors and edge exits, and can interact with objects.
The camera follows on whole pixels within location bounds. Built from the approved M3 assets.

## 2. Decisions (routine; recorded here and in the TDD decision log)

| # | Decision | Why |
|---|---|---|
| D1 | **Q-27 decided: controller support at launch, yes.** The owner's M4 brief requires keyboard and gamepad | Owner instruction, 2026-11-01 |
| D2 | **Revised in §5: `EventBus` was added too.** Original: **Autoloads added in M4: `SceneRouter` only** (TDD §7, order 7). No `EventBus`, `GameState` or save yet | TDD principle 1; don't build ahead |
| D3 | **Persistent `Main` scene** (`core/main/main.tscn`, the project's main scene): `WorldRoot`, `UI` (layer 10), `Transition` (layer 20), per TDD §4.1 | TDD §4.1 |
| D4 | **Locations are `.tscn` scenes on the TDD §4.2 template** (`location.gd` with `location_id`, bounds, `SpawnPoints`, `Exits`). Tile layers use `TileSet` resources built from the approved M3 atlases; wall tiles carry collision on the `world` layer | TDD §4.2, §4.4 |
| D5 | **`LocationRegistry`** resource maps `loc_…` ids to scene paths (explicit list, TDD §5.3) | TDD §4.2, §5.3 |
| D6 | **Movement:** 8 directions, normalised diagonals, short acceleration and deceleration, radial dead zone on the stick; **4-direction facing** (down, up, right; left = right mirrored) with hysteresis on diagonals so the sprite doesn't flicker | Roadmap M4; Art Bible §7, M3 sheets |
| D7 | **Camera:** a pure `PixelCamera` maths class (whole-pixel smoothing `px(target) − px(target − s)`, `px(v) = floor(v + 0.5)`) plus a thin node. Clamped to the location bounds; a location smaller than the viewport is centred. Snaps on arrival, never smooths across a transition. `position_smoothing_enabled` stays off | TDD §2.2 camera rules (approved) |
| D8 | **Interaction:** an `Interactable` component (Area2D, `interact` layer, `interacted(actor)` signal, a prompt verb) plus small behaviour scripts: `Door`, `Inspectable`, `NpcHook`. The player's `Interactor` picks one target: in range, facing first, then nearest, with a deterministic tie-break | TDD §4.3 |
| D9 | **Exits:** doors are interactables; street edges use `Exit` areas on the `trigger` layer that fire on entry. Both call `SceneRouter.go_to(location_id, spawn_id)`. Spawn markers carry a facing | TDD §4.2 |
| D10 | **Prompts reflect the last input device** (keyboard or gamepad), as text, until a pixel font and glyphs exist | Owner brief; no new art |
| D11 | **NPC hooks are interfaces and tests only.** No NPC art is approved and placeholder art needs the owner's request (CLAUDE.md), so no NPC is placed in the demo. `NpcHook` emits `EventBus.npc_talk_requested(character_id)` for M5 to connect | Scope; asset rules |
| D12 | **Inspect text** is shown in a minimal notice panel. The lines are demo text, not canon, and are not dialogue | Dialogue is M5 |
| D13 | **The demo locations** live in `world/locations/demo/` with `loc_demo_…` ids: they use the real template and real art, but are not story content | Scope: no main-story content |
| D14 | **M2 and M3 test scenes stay** (`tests/tech_trial/`, `tests/art_scene/`). The owner set their deletion for "when the relevant future milestone requires it"; M4 does not | Owner, 2026-11-01 |

## 3. Out of scope
Dialogue, quests, saves (M6), NPC behaviour or art, combat, dash, abilities, Enhanced Senses as a
mechanic, the town map, story content.

## 4. Verification
- **GdUnit4:**
  - pure maths: movement and dead zone, facing, the camera;
  - the input map;
  - a registry and content lint: every door and exit targets a registered location and an existing spawn;
  - scene tests: collision stops the player at a wall and at furniture; interaction fires; door and exit transitions place the player at the spawn.
- **In Godot:**
  - a scripted playthrough of the main scene, with keyboard and gamepad events injected;
  - fixed-timestep frame captures with a per-frame position log;
  - a jitter analysis based on the M2 method;
  - screenshots at 1×, and the window at 2× and 3×;
  - a GIF of the route.
- **Regression:**
  - the validator, all existing tests and `check_ledgers --release`;
  - the M3 art scene still runs;
  - `project.godot` rendering settings unchanged.
- **The owner's visual check** of the camera with real art in motion (TDD §2.2) stays the owner's: the
  handoff provides the recordings.

## 5. Record
**Status (2026-11-01): complete, accepted by the owner** on the implementation, automated tests,
scripted playthrough, validator and code review. Not committed. **Deferred to the full-game review**
(owner): the visual check with real art in motion (TDD §2.2), physical-controller testing, and the final
movement-feel assessment. `window_glow` stays `[PROPOSED]`, not art-approved.

**D2 revised (2026-11-01):** M4 also adds the `EventBus` autoload (TDD §7, order 1), with signals only.
Inspect text and the interaction prompt must reach the UI from objects inside whichever location is
loaded, which is exactly the cross-system broadcast the TDD reserves EventBus for.

### 5.1 What was built
| Area | As built | Where it is documented |
|---|---|---|
| Autoloads | `EventBus` (4 signals) and `SceneRouter`, in that order | TDD §7 |
| `Main` | `core/main/main.tscn`, the main scene; starts at `loc_demo_street` / `start` from black | TDD §4.1 |
| Transitions | Validate first, then block input, fade out 0.25 s, swap, place, camera, fade in 0.3 s (0.6 s first arrival), unblock. A second `go_to` is ignored; an error changes nothing | TDD §4.2 |
| Player | 8 directions, accel 750 / decel 1120 px/s² (0.075 s to 56 px/s, 0.05 s to stop), radial dead zone from the input map, 4-direction facing with a 15° hysteresis band, per-reason input blocks, per-facing sprite offset, physical WASD codes plus arrows, stick and d-pad | TDD §9 "Player" |
| Camera | `PixelCamera` plus `WorldCamera`; the smoothed value is clamped; physics update at priority 1000 | TDD §2.2 "As built" |
| Interaction | `Interactable`, `Door`, `Exit`, `Inspectable`, `NpcHook`; 24 px reach; front, then nearest, then y, x, order | TDD §4.3 |
| UI | 128×20 prompt by last input device; 400×88 inspect notice; default font without anti-aliasing; words through `tr()` | TDD §9 "Player" |
| Environment | Generated by `tools/world/build_demo.gd`: TileSets, the prop scene, lighting presets (plus `window_glow`), edge blockers, three locations, the registry | TDD §4.2, §4.4; Art Bible §11.2 |
| Tests | GdUnit4 `tests/m4/` (`player_*`, `camera_*`, `router_*`, `interaction_*`, fixtures); QA's `qa_*` suites and `tests/m4_playthrough/` | TDD §11 |

**Verification reported at integration (lead):** 180 GdUnit4 cases pass; every new test was shown to
fail by breaking the code on purpose; the validator is clean; `check_ledgers --release` is valid. QA's
results and the playthrough are added when QA finishes.

**Final verification (lead, after QA and the code review):**
- **GdUnit4:** 199 cases pass (180 from the streams, 16 from QA, 3 added by the lead for review and QA
  findings); each new test shown to fail. Validator clean (93 files); `check_ledgers --release` valid.
- **Playthrough** (2,843 frames, keyboard then gamepad, RTX 5070 Ti, fixed 60 fps): the camera is on
  whole pixels and equals `px(t) − px(t − s)` in every frame; shimmer mean 0.0005% (no frame over M2's
  threshold); Adrian at his predicted pixel in every frame; no blips; his on-screen reversals equal the
  camera-lag path's own turns. The run is deterministic (a second run matched in all frames). The same
  route completes on the Radeon 610M.
- **Integer scaling:** the real window at 1280×720 and 1920×1080 is exact 2× and 3× blocks (0 non-uniform
  of 230,400).
- **Fixed after QA and review:** edge exits now span the whole walkable edge (they missed the lowest 3 px);
  flat floor props moved to `FloorProps` so they no longer draw over Adrian; the router clears its
  transitioning flag if a transition is abandoned; three tests that couldn't fail now can; acceleration
  retuned to 750/1120 px/s² so the designed response (0.075 s up, 0.05 s stop) holds at 56 px/s.

### 5.2 Deviations from the plan
- **D2:** `EventBus` added (above).
- **Walk speed 56 px/s** (lead decision). It is the speed of the owner-approved M3 scene. A skate-free
  speed for this walk cycle is 30 px/s (9 px stride, 2 steps per 0.6 s); that crosses the screen in
  about 21 s and plays sluggishly. It is an export, to be tuned in the full-game review.
- **Lead decisions beyond the plan** (TDD §13): input blocks per reason; the 24 px reach and targeting
  rule; clamping the smoothed camera value; the camera's physics update order; the transition order and
  timings; the `window_glow` preset; the canal edge colliding on its lower half; edge blockers; spawns
  outside reach; keeping the generator.

### 5.3 Known limitations
- **Mirrored lighting:** left is the right row with `flip_h`, so its baked-in light comes from the other
  side (also an M3 future-work item).
- **Feet slide at 56 px/s.** A longer-stride walk or a run cycle would fix it.
- **No physical-controller test.** No pad was connected (`Input.get_connected_joypads()` was empty);
  gamepad input is tested with injected events only.
- **No NPC placed.** `NpcHook` has an interface and tests only (D11).
- **Placeholder font:** the default font without anti-aliasing, until a licensed pixel font is chosen.
- **The camera's high-refresh update order is reasoned, not measured.** No 144 Hz recording was made.
- **The view size must stay even** for a whole-pixel camera centre to put the view edges on whole pixels.
- **Xbox button names on every pad**, including PlayStation pads.
- **The owner's visual check is deferred to the full-game review** (TDD §2.2): no jitter, shimmer or
  player shake with Adrian walking through a lit location. So are physical-controller testing and the
  final movement-feel assessment.

## 6. Interface contract and ownership (lead, 2026-11-01)
Every file below exists as a **contract stub** and validates. The owner replaces the body. **Keep the
public surface** (class names, signals, exported fields, method signatures). If it must change, don't
change it: report why, and the lead changes it. **Never edit a file another stream owns.**

| Contract file | Public surface | Owner |
|---|---|---|
| `core/autoload/event_bus.gd` (autoload, 1st) | `interaction_prompt_changed(verb)` (empty = hide), `inspect_requested(lines)`, `inspect_closed`, `npc_talk_requested(character_id)` | lead (fixed) |
| `world/components/interactable.gd` `Interactable` | Area2D on layer 7; `verb`, `enabled`, `can_interact()`, `interact(actor)`, `interacted(actor)`, override `_on_interacted()` | lead (fixed) |
| `world/location/location.gd` `Location` | `location_id`, `bounds: Rect2i`, `get_spawn(id)`, `get_sorted_root()` | lead (fixed) |
| `world/location/spawn_point.gd` `SpawnPoint` | Marker2D, node name = spawn id, `facing` | lead (fixed) |
| `world/location/location_registry.gd` `LocationRegistry` | `scenes`, `has_location()`, `scene_path()` | lead (fixed) |
| `actors/player/player.gd`, `player.tscn` `Player` | `facing`, `place_at(feet, facing)`, `block_input(reason)`, `unblock_input(reason)`, `is_input_enabled()`; the scene keeps a child named `Interactor` (script `interactor.gd`) | A1 player |
| `core/camera/world_camera.gd` `WorldCamera` | Camera2D; `follow(target)`, `set_bounds(rect)`, `snap_to_target()` | A2 camera |
| `core/autoload/scene_router.gd` (autoload, 2nd) | `setup(world_root, player, camera, fade)`, `go_to(location_id, spawn_id)`, `is_transitioning()`, `current_location()`, signals `location_changed`, `transition_started`, `transition_finished`; `REGISTRY_PATH` | A3 world systems |
| `core/main/main.gd`, `main.tscn` | `start_location`, `start_spawn`; nodes World/WorldRoot, UI (layer 10), Transition (layer 20)/ScreenFade | A3 world systems |
| `ui/transition/screen_fade.gd` `ScreenFade` | ColorRect; awaitable `fade_out(duration)`, `fade_in(duration)` | A3 world systems |
| `world/components/door.gd` `Door`, `exit.gd` `Exit` | `target_location`, `target_spawn` | A3 world systems |
| `actors/player/interactor.gd` `Interactor` | Area2D; `target`, `target_changed(target)`; builds its own collision shape in code | A4 interaction |
| `world/components/inspectable.gd` `Inspectable`, `npc_hook.gd` `NpcHook` | `lines`; `character_id` | A4 interaction |

**New files each stream owns:**
- **A1 player** (`gameplay-programmer`): `actors/player/**` except `interactor.gd`; the **input map in `project.godot`** (the only stream that edits it); `tests/m4/player_*_test.gd`.
- **A2 camera** (`godot-gdscript-specialist`): `core/camera/**`; `tests/m4/camera_*_test.gd`.
- **A3 world systems** (`godot-specialist`): `core/autoload/scene_router.gd`, `core/main/**`, `ui/transition/**`, `world/components/door.gd`, `exit.gd`; `tests/m4/router_*_test.gd`.
- **A4 interaction** (`ui-programmer`): `actors/player/interactor.gd`, `world/components/inspectable.gd`, `npc_hook.gd`, `ui/prompt/**`, `ui/notice/**`; `tests/m4/interaction_*_test.gd`. The UI scenes are self-contained (they listen to `EventBus`); **the lead adds them to `main.tscn`** at integration.
- **A7 demo environment** (`technical-artist`): `world/tilesets/**`, `world/props/**`, `world/lighting/**`, `world/locations/demo/**`, `content/locations/location_registry.tres`.
- **Phase 2:** A5 QA (`qa-tester`) writes the kept integration and scene tests, the content lint and the playthrough harness (`tests/m4/**` except the per-stream unit-test files, plus `tests/m4_playthrough/**`). A6 docs (the TDD, roadmap, CLAUDE.md, GDD Q-27 and this plan). Then `code-reviewer`.

**Shared facts:**
- Physics layers (TDD §4.4): 1 `world`, 2 `player`, 7 `interact`, 8 `trigger`.
- Location ids: `loc_demo_street` (spawn `start`), `loc_demo_study` (interior, by a door), `loc_demo_yard` (by an edge exit).
- The player is added under the location's `Sorted` node, with its origin at the feet.
- Spawn points must never sit inside an exit area.
- Input actions: `move_up`, `move_down`, `move_left`, `move_right`, `interact`. Player input is blocked by reason: `&"transition"` (SceneRouter) and `&"inspect"` (Interactor, until `EventBus.inspect_closed`).

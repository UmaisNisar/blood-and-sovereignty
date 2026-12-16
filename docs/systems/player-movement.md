# Player movement
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §9](../GAME_DESIGN_DOCUMENT.md#9-combat-direction) (movement row);
[TDD §9 "Player"](../TECHNICAL_DESIGN_DOCUMENT.md#player); [TDD §4.4 collision layers](../TECHNICAL_DESIGN_DOCUMENT.md#44-collision-layers-decided-named-in-m2-first-used-in-m4);
[AB §5 character sprites](../ART_BIBLE.md#5-character-sprite-guidelines); Q-27 (keyboard and gamepad from M4).
Decisions: Q-ids in the [decision register](../decisions/README.md); [ADR-0005](../decisions/ADR-0005-components-over-managers.md), [ADR-0006](../decisions/ADR-0006-acceptance-on-automated-evidence.md).

## Purpose
Moves Adrian through a location with keyboard or gamepad, and is the state machine that every other player
action (attack, Blood Veil, feeding, interaction) runs inside.

## Player-facing behaviour (as implemented now)
- 8-way movement, 4-direction facing and sprites. Keyboard WASD or arrows; gamepad left stick or D-pad.
- Top speed 56 px/s, reached in about 0.075 s (acceleration 750 px/s²); stops in about 0.05 s (deceleration
  1,120 px/s²). Diagonals are normalised, so every direction has the same top speed.
- Stick dead zone 0.25 (radial, rescaled so movement starts at zero just outside it), read from the input map.
- Facing changes only when input turns more than 15° past the 45° half-way line (hysteresis); actions (a swing, a
  veil, a feed) turn him at once.
- Control is removed while anything holds an input block (a transition, an inspect notice, a conversation, a menu,
  a staged exit, the Factor's entrance beat, death). He stops at once, shows the idle pose and is invulnerable while
  any block other than death is held.
- Walk and idle animations by facing; the action figures (claw, veil, feed) take over while those run.

## Rules and constraints
- Input only through named actions (`move_*` and the rest); never raw keys (Q-27; [TDD §9 "Player"](../TECHNICAL_DESIGN_DOCUMENT.md#player)).
- Origin at the feet, so y-sorting works by feet ([AB §5.1](../ART_BIBLE.md#51-proportions-proposed)).
- Pixel-art camera and whole-pixel rules: [TDD §2.2](../TECHNICAL_DESIGN_DOCUMENT.md#22-camera-jitter-and-pixel-snapping-m2-2026-11-01).
- 56 px/s is a lead decision tuned by eye (M4 plan); the feet slide a little at that speed (documented in
  `player.gd`).

## Implementation
- `actors/player/player.gd` (`Player`, group `player`): states IDLE, MOVE, INTERACTING, DASH (Blood Veil), ATTACK,
  ABILITY (unreachable since M14, kept for stable ids), FEED, HURT, DEAD; the `TRANSITIONS` table; `block_input` /
  `unblock_input` by reason; `place_at` (used by SceneRouter); `revive`; `is_targetable`.
- `actors/player/player_motion.gd` (`PlayerMotion`, pure): dead zone, velocity, facing hysteresis.
- `actors/player/player_animator.gd`, `player_aim.gd` (aim = held direction, else facing).
- `actors/player/player.tscn`: `CharacterBody2D` on layer 2 `player`, mask 13 (world, npc, enemy); a 10×6 feet
  capsule; children `Sprite`, `Interactor`, `Health`, `Hurtbox`, `Melee`, `BloodVeil`, `Feeding`, `FeedingEmbrace`,
  `TakedownCue`.
- `actors/player/adrian_frames.tres` (idle, walk, claw, veil, feed rows).
- Input map: `project.godot` `[input]` (`move_up/down/left/right`; dead zone 0.25).
- Signals: `EventBus.player_health_changed`, `EventBus.player_died`.

## Dependencies and interactions
Interaction ([exploration-and-the-town.md](exploration-and-the-town.md)), [combat.md](combat.md),
[blood-veil.md](blood-veil.md), [blood-feeding.md](blood-feeding.md), [health.md](health.md); SceneRouter places
him on arrival; [input-and-controllers.md](input-and-controllers.md) owns the full input map.

## Status
Implemented and **Verified** in M4 (owner accepted 2026-11-01) and extended in M8 (owner accepted 2026-11-02; RM
M8 evidence: 1,034/1,034 tests and real-game QA with simulated keyboard and gamepad). The M14 changes to the state
machine (DASH is now Blood Veil, ABILITY unreachable) are **Verified** (M14 plan §5, addendum 3 final QA recorded 2026-11-11: the 12 acceptance points in `qa3_*`, full regression 2,202 cases). Not owner accepted (M14 in progress).

## Known limitations
- Movement feel (56 px/s), physical controller testing and the camera's visual check are deferred to the
  full-game review (RM M4, M8; ISS-060, ISS-061, ISS-062).
- The feet slide slightly at 56 px/s; a longer stride or run cycle would fix it (`player.gd` comment).
- Enemies and NPCs have no pathfinding; Adrian's movement is unaffected.
- `State.ABILITY` is unreachable since M14 and kept for the enum's stability (ISS-036).

## Tests
- `tests/m4/player_motion_test.gd` (dead zone, speed, facing), `player_input_map_test.gd` (bindings).
- `tests/m8/player_rules_test.gd` (state transitions), `player_combat_test.gd`, `ui_input_map_test.gd`.
- `tests/m14/world2_interactor_test.gd` (interaction only while free).

## Planned or proposed
- A run cycle or longer stride (not planned to a milestone).
- Rebinding and the options menu: M18 ([AB §9](../ART_BIBLE.md#9-ui-visual-direction)).

## History
- M4: movement, facing and input blocks. M8: combat states and the dash. M14: DASH became Blood Veil; the ABILITY
  state (Blood Bolt, Grasp, Frenzy) became unreachable ([blood-veil.md](blood-veil.md), [combat.md](combat.md)).

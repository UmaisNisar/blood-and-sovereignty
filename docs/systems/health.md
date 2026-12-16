# Health
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §9](../GAME_DESIGN_DOCUMENT.md#9-combat-direction) (Health rows; "As built (M8)"); [GDD §18](../GAME_DESIGN_DOCUMENT.md#18-decision-log)
(addendum 3: no Blood meter); [TDD §4.3 reusable components](../TECHNICAL_DESIGN_DOCUMENT.md#43-reusable-components-proposed-interactable-built-in-m4-presencecondition-in-m5-savepoint-in-m6-senseshighlight-and-sensesreveal-in-m7-the-combat-components-in-m8),
[TDD §9 "Player"](../TECHNICAL_DESIGN_DOCUMENT.md#player), ["HUD"](../TECHNICAL_DESIGN_DOCUMENT.md#hud); M8 plan D2, D9, D14; M14 plan §4C G3.
Decisions: Q-ids in the [decision register](../decisions/README.md); [ADR-0021](../decisions/ADR-0021-remove-combat-blood-meter.md), [ADR-0009](../decisions/ADR-0009-save-architecture-and-migrations.md).

## Purpose
Adrian's only survival resource since the Blood meter was removed (M14 addendum 3). The same component gives every
enemy its hit points.

## Player-facing behaviour (as implemented now)
- Adrian has 100 Health. It is shown as a bar with a heart icon at the top left of the HUD, never as a number.
- **Loses Health** only from hits (an enemy strike: 15). Nothing drains it over time.
- **Gains Health** only by feeding (the target's amount; see [blood-feeding.md](blood-feeding.md)). There is no
  passive regeneration anywhere.
- **Full again** after: resting at a save point, dawn, a finished load, and a respawn after death.
- A restore makes the bar and the heart brighten and settle; since M14 addendum 4 (H5) the heart also beats crimson
  twice, in step with the feeding restore sound.
- **Invulnerable** while any reason holds: Blood Veil (as mist and 0.1 s after), or any input block other than
  death (a conversation, a menu, a transition, an inspect notice, a staged exit).
- At 0 Health Adrian dies once and respawns ([combat.md](combat.md)); nothing more is taken until he is restored.

## Rules and constraints
- Health is **not saved**: Adrian is at full Health at every checkpoint (M8 plan D9; [save-and-load.md](save-and-load.md)).
- No Blood meter and no replacement resource (owner, addendum 3 G3).
- Bars, never numbers, on the HUD (M14 addendum 2 F1; GDD §9).
- Invulnerability is held per reason; damage resumes only when every reason is released (`health.gd`).

## Implementation
- `systems/combat/health.gd` (`Health`): `maximum` (export; 100 for Adrian, 50 for the brawler and guard),
  `take_damage`, `heal`, `restore_full`, `set_invulnerable(reason, on)`; signals `changed`, `damaged`, `died`.
- `actors/player/player.gd` (`revive`, the `blocked` invulnerability reason, `EventBus.player_health_changed`).
- (M14 §4G F1) `systems/combat/hurtbox.gd` sends `evaded(info)` once per swing when a live swing reaches a Health that
  is invulnerable; the swing is still not taken (it can land once the invulnerability ends). Blood Veil uses it to show
  a dodged blow ([blood-veil.md](blood-veil.md)); Health itself is unchanged.
- `core/main/respawn.gd` (restores on `save_point_used`, `NightCycle.dawn_reported`, `SaveManager.load_finished`;
  revives after death).
- `systems/abilities/feeding.gd` (heals), `systems/abilities/blood_veil.gd` (reason `blood_veil`).
- HUD: `ui/hud/hud.gd` (Health only since addendum 3).
- Debug: `ui/debug/debug_combat_section.gd` (set and restore Health).

## Dependencies and interactions
[combat.md](combat.md), [blood-feeding.md](blood-feeding.md), [blood-veil.md](blood-veil.md),
[night-cycle-and-dawn-report.md](night-cycle-and-dawn-report.md) (dawn restores), [save-and-load.md](save-and-load.md),
[ui-and-hud.md](ui-and-hud.md).

## Status
- The Health component, restores and invulnerability: **Verified** in M8 (owner accepted 2026-11-02; RM M8
  evidence). The dawn restore came with M9 (owner accepted 2026-11-02).
- Health-only HUD (addendum 3 G3): **Verified** (M14 plan §5, addendum 3 final QA recorded 2026-11-11: the 12 acceptance points in `qa3_*`, full regression 2,202 cases).
- The heart's restore beat (addendum 4 H5): **Verified** (M14 plan §5, "Record: addendum 4 built, reviewed and verified", 2026-11-11: `qa4_living_test` 11/11, full regression 2,202 cases). Not owner accepted (M14 in progress).

## Known limitations
- `core/main/respawn.gd`'s header still says "story state, quests and Blood are kept" (Blood meter removed; listed
  in the D2 intake).
- GDD §9 still has "No passive regeneration outside the HQ and feeding" and the M8 Health row; no current Health
  design section exists (audit A M8).

## Tests
- `tests/m8/combat_health_test.gd` (damage, heal, invulnerability reasons), `respawn_test.gd` (death, restores),
  `qa_death_test.gd`, `ui_hud_test.gd`.
- `tests/m14/ui_hud_test.gd` (minimal HUD), `blood_removal_test.gd`.

## Planned or proposed
- "The HQ is where Health regenerates" (GDD §9, `[PROPOSED]`): not built; sleeping at the HQ ends the night, and
  dawn restores Health.

## History
- M8: Health beside Adrian's Blood meter (`Vitals`). M14 addendum 3 removed the Blood meter, its HUD bar and its save
  section (save version 7); feeding restores Health only.

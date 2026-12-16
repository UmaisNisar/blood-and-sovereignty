# Blood Veil
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §9](../GAME_DESIGN_DOCUMENT.md#9-combat-direction) (M14 blocks; "Why Blood Veil absorbed Shadow Step");
[GDD §18](../GAME_DESIGN_DOCUMENT.md#18-decision-log) (addenda 2 and 3); [TDD §9 "The UX redesign (M14)"](../TECHNICAL_DESIGN_DOCUMENT.md#the-ux-redesign-m14);
[AB §11.4](../ART_BIBLE.md#114-as-built-m14-the-redesigns-art); M14 plan E1, §4B F2, §4C G2–G4.
Decisions: Q-ids in the [decision register](../decisions/README.md); [ADR-0018](../decisions/ADR-0018-blood-veil-absorbs-dash-and-shadow-step.md), [ADR-0020](../decisions/ADR-0020-three-abilities-all-free.md), [ADR-0017](../decisions/ADR-0017-six-ability-test-set.md).

## Purpose
Adrian's movement ability: he dissolves into crimson-black mist, travels a short way through people and reforms.
It replaced the M8 dash and absorbed Shadow Step (owner R18, M14).

## Player-facing behaviour (as implemented now)
- **Input:** the `dash` action (Shift or L; gamepad RT). The player sees "Blood Veil"; the action id stays `dash`.
- **Travel:** 72 px over 0.3 s in the held direction (8 ways), else his facing. The destination is found by casting
  the feet against walls; it always ends on free floor (shorter if a wall is near; a press with less than 4 px of
  room is refused).
- **Through people, never walls:** as mist the body collides only with the world; after reforming it ignores
  enemies and NPCs until his feet are clear of them.
- **Invulnerable** while mist and for 0.1 s after reforming.
- **Free, with a cooldown** of 2.5 s from the reform, shown as a ring at his feet that fills, then pulses once when
  ready. No Blood cost (Adrian has no Blood meter).
- **Responsive:** a press up to 0.15 s early (the end of the cooldown, or during another action) is kept and used.
  It can start out of a swing, which it cancels. It can't start while feeding, hurt or blocked.
- **Look and sound:** dissolve frames, a boiling cloud, reform frames; mist puffs every 20 px of the path and a
  stream of black-and-crimson motes that gather into the reform. One synthesised sound per veil (`sfx_blood_veil`).
- A refused press (a wall, a long cooldown) shakes its ability-bar slot and names the reason.
- **The defensive window, seen (M14 §4G F1):** an enemy's live strike that reaches him while the veil protects him
  (the travel or the 0.1 s grace) visibly parts the mist at his chest (crimson motes flung out either side of the blow,
  gone in 0.24 s) and `BloodVeil.evaded` goes out, once per strike. Before, a dodged blow left no sign. The values,
  controls and cost are unchanged. The evade's sound (`veil_evade.wav`) plays as `VEIL_EVADE` (AudioActorCues, on `evaded`).

## Rules and constraints
- Exactly three abilities in the slice: Blood Veil, Enhanced Senses, Feeding (owner, addendum 3, G2).
- No Blood meter and no costs (owner Blood decision, 2026-11-08, G3).
- The values are `[PROPOSED]` (M14 plan §4C G4).
- The `dash` action id and the player's DASH state keep their names so other systems' ids stay stable
  (`player.gd`).
- The AbilityStatus contract (group `player_ability`, `get_status()`, `use_refused`) feeds the ability bar
  (M14 plan E13).

## Implementation
- `systems/abilities/blood_veil.gd` (`BloodVeil`, child `BloodVeil` of the player), `blood_veil_rules.gd`
  (`BloodVeilRules`, pure: destination, cooldown, buffer), `veil_mist.gd`, `veil_trail.gd`,
  `ability_cooldown.gd`, `ability_status.gd`.
- `actors/player/player.gd` (DASH state; veil reads the aim); `adrian_frames.tres` (`veil_dissolve_<row>`,
  `veil_reform_<row>`).
- Invulnerability reason `blood_veil` on `systems/combat/health.gd`.
- Signals: `BloodVeil.veiled(from, to)`, `reformed(at)`, `use_refused(reason)`, (§4G F1) `evaded(at)`, fed by
  `Hurtbox.evaded`; `BloodVeil.is_shielding()`; the effect is `ImpactBurst` EVADE (`systems/combat/fx/impact_burst.gd`).
- Audio: `AudioIds.BLOOD_VEIL`, `tools/audio/make_m14_ability_sounds.gd`.
- Input: `project.godot` `dash`.

## Dependencies and interactions
[player-movement.md](player-movement.md), [combat.md](combat.md), [health.md](health.md),
[ui-and-hud.md](ui-and-hud.md) (ability bar), [journal-and-documents.md](journal-and-documents.md) (Abilities page),
[stealth.md](stealth.md) (it does not hide him from a cone).

## Status
Implemented (M14). Addendum 2 (free, 2.5 s cooldown) passed QA pass 2 (M14 `qa_*` 29/29, `RESTART_TEST_M14 PASS`,
M14 plan §5). The addendum 3 feel changes (0.3 s mist travel, trail, sound) are
**Verified** (M14 plan §5, addendum 3 final QA recorded 2026-11-11: the 12 acceptance points in `qa3_*`, full regression 2,202 cases); `ability3_veil_test`. Not owner accepted (M14 in progress).

## Known limitations
- The synthesised veil sound has not been listened to by the owner (ISS-032).
- The hint zone that teaches it keeps the node name `HintGrasp` and id `hint_grasp` (accepted; ISS-035).
- AB §7's animation table still lists "Dash | 3" frames (audit A S27).

## Tests
- `tests/m14/combat_veil_rules_test.gd` (destination, cooldown, buffer), `combat_veil_scene_test.gd` (i-frames
  under a real hit), `ability3_veil_test.gd` (G4 feel), `combat2_free_abilities_test.gd`,
  `combat_shadow_step_gone_test.gd`, `ability_status_test.gd`, `qa_abilities_test.gd`, (§4G F1) `fun_veil_evade_test.gd`
  (3/3: one evade per strike, the same strike lands after the grace, other invulnerability is not the veil's).

## Planned or proposed
- Shadow Step's planned non-combat uses (barred gates, gaps in sneak sections) now belong to Blood Veil; not built
  (GDD §9).
- How and when Adrian gains his abilities stays open (M15–M17); all three are available from the start of the
  slice for testing (`content/story/new_game.tres` end text).

## History
- M8: a dash (36 px in 0.18 s, 0.5 s cooldown) and Shadow Step (25 Blood, 48 px). M14 E1: Blood Veil, 72 px over
  0.22 s, 15 Blood, 1.6 s cooldown. Addendum 2 (F2): free, 2.5 s. Addendum 3 (G4): 0.3 s mist travel.

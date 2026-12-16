# Enemies and perception
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code; M14 §4G F4 additions).
Sources: [GDD §9](../GAME_DESIGN_DOCUMENT.md#9-combat-direction) (enemies, "Enemies as built" M8/M13/M14);
[GDD §8.4](../GAME_DESIGN_DOCUMENT.md#84-mission-types); [TDD §9 "Enemies and guards"](../TECHNICAL_DESIGN_DOCUMENT.md#enemies-and-guards);
[AB §7](../ART_BIBLE.md#7-animation-requirements), [AB §11.3](../ART_BIBLE.md#113-as-built-m13-the-vertical-slices-art),
[AB §11.4](../ART_BIBLE.md#114-as-built-m14-the-redesigns-art); Q-19, Q-44; M14 plan E10, §4C G8, §4D H6.
Decisions: Q-ids in the [decision register](../decisions/README.md); [ADR-0005](../decisions/ADR-0005-components-over-managers.md).

## Purpose
The opposition in fights and stealth: two archetypes built from shared components, readable through one stance
language, perceiving only what they could.

## Player-facing behaviour (as implemented now)
- **The brawler** (a human melee fighter): Health 50, walks at 40 px/s (Adrian 56). It notices Adrian within 96 px
  in any direction with line of sight, chases, winds up when within 18 px (0.55 s, a raised-arm pose plus a 1 px
  outline of the strike area), strikes once in one of four directions (15 damage, 0.1 s), then recovers for 0.6 s
  (the punish window). It gives up beyond 200 px from home and walks back. It is aware for good once it has
  aggroed or been hit.
- **The guard:** the brawler in a fight, with a stealth front-end: a patrol, a sight cone and alert states
  ([stealth.md](stealth.md)). Its range aggro is off; only its alert engages it.
- **Hit reactions:** every survived hit flinches it; a heavy hit interrupts (0.25 s hitstun); at 15 Health or less
  it staggers once for 2.5 s and can be fed on ([combat.md](combat.md)). The stagger reads in the body (H6): a
  knock-back and lean, a reeling sway on buckled knees, a recovery; a stagger sound.
  (M14 §4G F1) A framed flinch also recoils 1 px away from the blow; the four hits read apart ([combat.md](combat.md)).
- **The opening** (M14 §4G F1; the 0.6 s RECOVER after its strike): it holds the spent strike, thrown 2 px and leaned
  2 px into it, a pixel low, easing back upright over the window; with Senses on it carries the crimson tell. The
  wind-up's last 0.15 s turns its outline crimson with corner brackets, and the strike shows a slash across the area.
- **What a guard perceives** (M14 §4G adds the last two): Adrian in its cone, comrades' bodies, a missing patrol partner,
  noises, a comrade's call, **a comrade it sees fighting or being fed on**, and, on entering, **its district's wariness**
  from earlier nights ([stealth.md](stealth.md)).
- **Stance** drives every cue the same way for both archetypes: calm (Night 7, no glyph), suspicious (Candle 4,
  "?"), investigating ("??", guards only), alert (Crimson 4, "!"). Shown by posture, the guard's cone, the brawler's
  dotted awareness ring, the glyph, and the Senses outline.
- **Defeated** (0 Health or fed on): it lies where it fell, out of the fight, until the location reloads; guards can
  find the body. **Two falls (M14 §4G F1, `EnemyFallLook`):** killed, it is thrown along the killing blow (about
  0.2 s), lands with a dust puff and a thud and lies still, head along the blow; drained by a feed, it sags where it
  stood (about 0.42 s), lies with its head toward Adrian, drained of colour and breathing (incapacitated, not dead), silently.
  `Enemy.fell(drained)` marks the landing; `Enemy.get_down_kind()` returns `DOWN_DEAD`, `DOWN_DRAINED` or
  `DOWN_NONE` (a hook for the guards: which body they found). It stays gone after Adrian leaves and returns (its down flag). A checkpoint load puts enemies back
  as they were at that save.
- **While fed on** it freezes; nothing runs until the feed ends.
- **The slice's enemies** (Sable hirelings, human, `[PROPOSED]` characters, art `candidate`):
  - the quay yard: two quay guards on a paired patrol, crossing in opposite directions; a cone or a hit alarms both;
  - the warehouse hold: two hold keepers (brawlers) before the captives' pen, on every path;
  - the warehouse floor: the tallyman (standing) and the loader (a short beat), guards with a 72 px alarm reach.
- **The demo** (non-canon greybox): brawlers in the arena, a guard and a brawler in the corridor.
- Enemies are placed by design and never spawn.

## Rules and constraints
- Never omniscient: line of sight is a ray between the feet against `world` only (M8 plan D3; G8).
- Nothing about enemies is saved except their down flags (M8 plan D9; M14 anti-farming).
- No extra combat mechanics: variety from behaviours, environments and encounters (Q-44).
- Every number is an export, `[PROPOSED]`, tuned at the full-game review (GDD §9 "As built (M8)").

## Implementation
- `actors/enemies/enemy.gd` (`Enemy`, `brawler.tscn`): perception, movement, strike hitbox, noises, defeat,
  `absent_when_flag`, `feed_*` exports; groups `enemies`, `enemy_bodies`, `enemies_engaged`.
- `enemy_brain.gd` (`EnemyBrain`, pure: IDLE, CHASE, WIND_UP, ATTACK, RECOVER, HURT, STAGGERED, DEFEATED, RETURN).
- `guard.gd` (`Guard`, `guard.tscn` inherits `brawler.tscn`) and the stealth parts listed in [stealth.md](stealth.md);
  `guard_awareness.gd` `violence_in_view`, `GuardAwareness.VIOLENT_STATES`; `guard_wariness.gd` (§4G).
- Presentation: `enemy_visuals.gd` (§4G F1: `OPEN`, the falls), `enemy_look.gd` (greybox), `enemy_stance.gd`,
  `enemy_stagger_look.gd` (H6), `enemy_fall_look.gd` (§4G F1), `awareness_ring.gd`, `alert_glyph.gd`,
  `strike_telegraph.gd`; frames `sable_*_frames.tres`.
- Placement: `tools/world/build_slice_docks.gd`, `build_slice_warehouse.gd`, `build_demo_combat.gd`.
- Signals: `Enemy.defeated`, `state_changed`, (§4G F1) `fell(drained)`; `EventBus.hit_landed` (its `DamageInfo.outcome`
  set by the enemy).
- Audio: `AudioIds.ENEMY_STAGGER` and the guard cues; (§4G F1) `ENEMY_STRIKE` on ATTACK, `ENEMY_FALL` on a death's
  landing, `HIT_HEAVY` for heavy, staggering and killing hits.

## Dependencies and interactions
[combat.md](combat.md), [stealth.md](stealth.md), [blood-feeding.md](blood-feeding.md),
[enhanced-senses.md](enhanced-senses.md), [npcs-and-routines.md](npcs-and-routines.md) (NPCs see bodies in
`enemy_bodies`), [quests-and-objectives.md](quests-and-objectives.md) (defeat and feed consequences).

## Status
- Brawler, guard, brain, stagger rule, defeat: **Verified** in M8 (owner accepted 2026-11-02; RM M8).
- Slice enemies with art (M13): Verified (RM M13 "built and verified"); M13 owner acceptance is recorded in the KB
  plan §6 (owner statement 2026-11-11).
- Stances, rings, flinches, down flags (M14 addenda 1–2): Implemented; QA pass 2 recorded (M14 plan §5).
- Awareness (addendum 3 G8): **Verified** (M14 plan §5, addendum 3 final QA recorded 2026-11-11: the 12 acceptance points in `qa3_*`, full regression 2,202 cases).
- Stagger presentation (addendum 4 H6): **Verified** (M14 plan §5, "Record: addendum 4 built, reviewed and verified", 2026-11-11: `qa4_living_test` 11/11, full regression 2,202 cases); `stagger_look_test`. The stagger cases in `tests/m8/enemy_brawler_test.gd` and
  `tests/m13/visuals_character_frames_test.gd` were stale tests, fixed in that run. Not owner accepted (M14 in progress).

- Witnessed violence and district wariness (M14 §4G, F4): **Implemented**; `fun_explore_patrols_test.gd`.
- The opening, the telegraph's last moment and slash, the recoil and the two falls (M14 §4G, F1): **Implemented**;
  `fun_combat_reactions_test.gd`, `fun_combat_outcomes_test.gd` ([combat.md](combat.md)). Not owner accepted.

## Known limitations
- No pathfinding: enemies walk straight and slide along walls (RM M8; ISS-084).
- The corridor stores tuning as instance overrides; re-run the demo builder if defaults change (RM M8).
- `enemy.gd` and `enemy_visuals.gd` are over the 300-line aim (accepted; ISS-077).
- Arms-out stagger frames: open art problem (ISS-029).
- One kind of damage; no vampire, creature or boss enemies.

## Tests
- `tests/m8/enemy_brain_test.gd`, `enemy_brawler_test.gd`, `enemy_look_test.gd`, `guard_*_test.gd`, `qa_arena_test.gd`.
- `tests/m13/visuals_character_frames_test.gd`.
- `tests/m14/combat_enemy_api_test.gd`, `combat_enemy_visuals_test.gd`, `combat_enemy_absence_test.gd`,
  `stagger_look_test.gd`, `aware_*_test.gd`, `world_builder_guard_test.gd`,
  `fun_explore_patrols_test.gd` (§4G), `fun_combat_reactions_test.gd`, `fun_combat_outcomes_test.gd` (§4G F1).

## Planned or proposed
- About five archetypes (human guard, armed watchman, vampire enforcer, Morvane creature, Sable cutthroat), three or
  four bosses, and one behaviour per family (GDD §9, `[PROPOSED]`). Not built.

## History
- M8: greybox brawler and guard. M13: Sable art and drawn wind-up, stagger and defeat poses. M14: stance language
  (E10), awareness (G8), stagger body language (H6); `feed_blood_gain` removed with the Blood meter (G3).

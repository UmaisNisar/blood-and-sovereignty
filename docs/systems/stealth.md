# Stealth
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code; M14 §4G F4 additions).
Sources: [GDD §8.4](../GAME_DESIGN_DOCUMENT.md#84-mission-types) (light stealth); [GDD §17 resolved](../GAME_DESIGN_DOCUMENT.md#resolved-questions)
Q-19 (amended by owner instruction, M14 addendum 3, 2026-11-08); [GDD §18](../GAME_DESIGN_DOCUMENT.md#18-decision-log)
(addendum 3 row); [TDD §9 "Enemies and guards"](../TECHNICAL_DESIGN_DOCUMENT.md#enemies-and-guards);
[AB §11.4](../ART_BIBLE.md#114-as-built-m14-the-redesigns-art) (cone, glyphs); M14 plan §4C G8.
Decisions: Q-ids in the [decision register](../decisions/README.md); [ADR-0005](../decisions/ADR-0005-components-over-managers.md).

## Purpose
Light stealth: Adrian can pass or take down guards unseen, and being seen turns the scene into a fight or an
escape, never a reload (Q-19). Guards perceive only what they could perceive.

## Player-facing behaviour (as implemented now)
- **Guards** patrol fixed routes (28 px/s, 0.6 s pause at each point). Each has a visible sight cone, 72 px long and
  35° each side of its facing. Seeing Adrian needs him inside the cone **and** a clear line against walls, and him
  targetable (alive and not in a conversation, menu or transition).
- **Alert states** (glyph above the head, and the cone's colour; never colour alone):
  - **Unaware** (no glyph, Night 7 cone): patrolling.
  - **Suspicious** ("?", Candle 4): a glimpse fills suspicion over 1.0 s while he stays in sight (the wedge fills to
    show it); out of sight it drains, and after 3.0 s unseen the guard calms. A stimulus (below) makes it stop and
    turn toward the point for 0.8 s.
  - **Investigating** ("??", Candle 3): it walks to the point (32 px/s) and searches (looks ahead, each side and
    behind, 0.9 s each), then returns to patrol **cautious** for 20 s: 0.75× speed, a cone 15° wider, and a glimpse
    fills suspicion faster (0.6× the time).
  - **Alarmed** ("!", Crimson 4): suspicion full, a hit, a feeding it noticed, or Adrian seen within 24 px. It
    engages, and every enemy within 160 px joins the fight. After the fight it walks home and calms (cautious).
- **What guards notice besides Adrian** (M14 addendum 3, G8): a comrade's body in the cone with a clear line; a patrol
  partner not seen for 20 s (checked at a patrol point); a noise in earshot; a comrade's call. A guard that finds a
  body calls out: guards within 160 px (half that through a wall) investigate the body too. News alone never
  alarms; only seeing Adrian, a hit or a noticed feed does.
- **Witnessed violence** (M14 §4G, F4): a comrade the guard can see (cone and clear ray) fighting or being fed on is a
  VIOLENCE stimulus at the comrade, stronger than any news and weaker than seeing Adrian: a short "?" (0.25 s), then
  "??" and it hurries there (48 px/s) and searches. It learns where the comrade is, never where Adrian is; only seeing
  him there, a hit or a noticed feed alarms it.
- **District wariness** (M14 §4G, F4): every Sable guard on the quay and in the warehouse belongs to Lowtown. Each
  disturbance a guard perceives (an alarm, a body found, violence witnessed; each kind once a night) is remembered for
  the next two nights. On entering, the guards take the level from the nights before (never from tonight): one
  disturbance, **uneasy** (suspicion fills in 0.8 of the time, the cone 5° wider each side); two or more, **watchful**
  (0.6 of the time, 10° wider, a missing partner noticed after 14 s, and every 4.5 s of walking the guard stops and
  glances behind it for 0.9 s, so following one to take it from behind is harder). Quiet nights let it die down. The
  journal says it in words under "On the quay"; nothing shows a number (Q-51).
- **Replacement lookouts** (lead's decision, M14 §4G, F4; `[PROPOSED]`): from night 2, Sable posts a lookout (the guard
  archetype, `sable_lookout_frames`) on the beat of each quay guard that went down, with the same patrol, pair and alarm
  reach, its own down flag (`flag_slice_lookout_a_down`/`_b_down`) and Lowtown's wariness. Guard exports
  `replaces_flag` and `from_night`; a replacement not yet due is absent like a downed enemy. Never the same night: a
  guard records the night it went down (story counter `down_night_<its down flag>`), and the replacement comes only on
  a later night (review S4).
- **Keeping apart** (QA, M14 §4G): a guard chasing or walking home keeps `keep_apart` (18 px) from comrades, so a
  pair never stacks into one figure or falls on one spot (bodies alone close to about 6 px).
- **Noises:** a hit carries 96 px, a body falling in a fight 80 px, a cancelled feed's cry 128 px; a wall between
  halves the reach. A finished feed is silent, so a clean takedown stays quiet.
- **The stealth takedown:** an unaware or investigating guard can be fed on from behind (Adrian on the far side of
  its facing). A suspicious or alarmed guard is watching. A cue marks the target: a crimson rim, a glint above its
  head and "[F] Feed" ([blood-feeding.md](blood-feeding.md)).
- **Hold keepers** (brawlers) don't patrol or listen: they notice Adrian within 96 px in any direction with line of
  sight, shown by a dotted ring on the floor that fades in as he approaches.
- Sounds for suspicious, alarmed, investigating and the call (synthesised, `candidate`).

## Rules and constraints
- Never omniscient: every stimulus carries only a point the guard could perceive (G8; `guard_alert.gd`).
- No light/shadow visibility and no body hiding (Q-19; not changed by addendum 3).
- An alarm is a fight or an escape, never a reload (Q-19, Q-21 fail forward).
- Nothing about a fight is saved: a reloaded guard knows nothing (`guard_awareness.gd`). Only the district's wariness
  outlives a visit: three pairs of story counters per district, by the map's district id (`wary_dist_lowtown_night_<n>`,
  `wary_dist_lowtown_kinds_<n>`), additive, so a version-7 save loads calm (M14 §4G). They were briefly
  `wary_lowtown_*` during M14 §4G development (review S4); no save made before 2026-11-11 has either, so no migration.
- Wariness never changes tonight's patrols: the level is read when the place is entered and comes only from earlier
  nights (deterministic; no dawn step).

## Implementation
- `actors/enemies/guard.gd` (`Guard extends Enemy`; `guard.tscn`), `guard_alert.gd` (`GuardAlert`, pure: states
  UNAWARE, SUSPICIOUS, ALARMED, INVESTIGATING; causes NOISE < PARTNER < CALL < BODY < SIGHTING),
  `guard_awareness.gd` (bodies, partner; §4G violence), `guard_wariness.gd` (`GuardWariness`, pure rules, words and
  the counters; §4G), `guard_search.gd`, `enemy_noise.gd` (`EnemyNoise`), `sight_cone.gd`
  (layer 9 `sight`), `alert_glyph.gd`, `awareness_ring.gd`, `patrol_route.gd`, `enemy_stance.gd`.
- `actors/player/takedown_cue.gd`; `Enemy.BODY_GROUP` (`enemy_bodies`).
- Signals: `Guard.alert_changed`, `discovered`, `called_out`; `EventBus.takedown_available`.
- The district: Guard exports `district` (empty: none, the demo), and the "Wariness (M14 §4G)" group (scales, extra
  degrees, glance timing, watchful partner time) and `rush_speed`; `tools/world/layers/investigation_layer.gd` sets
  `district` on every slice guard.
- Placement and tuning: `tools/world/build_slice_docks.gd` (two quay guards, patrol pair `sable_quay_yard`),
  `build_slice_warehouse.gd` (tallyman and loader, alarm radius 72 px), `build_demo_combat.gd` (demo corridor).
- Audio ids: `GUARD_SUSPICIOUS`, `GUARD_ALARMED`, `GUARD_INVESTIGATE`, `GUARD_CALL` (`systems/audio/audio_ids.gd`).

## Dependencies and interactions
[enemies-and-perception.md](enemies-and-perception.md) (the guard is the brawler in a fight), [combat.md](combat.md),
[blood-feeding.md](blood-feeding.md), [enhanced-senses.md](enhanced-senses.md) (enemies outlined through walls),
[blood-veil.md](blood-veil.md), [npcs-and-routines.md](npcs-and-routines.md) (townsfolk witness separately).

## Status
- Patrols, cone, line of sight, the M8 three alert states, alarm and takedown: **Verified** in M8 (owner accepted
  2026-11-02; RM M8 evidence).
- Investigating state, bodies, partners, noises, calls, cautious state (M14 addendum 3, G8): **Verified** (M14 plan §5, addendum 3 final QA recorded 2026-11-11: the 12 acceptance points in `qa3_*`, full regression 2,202 cases);
  `aware_*` suites. The 42 integration failures were stale tests (ISS-010). Not owner accepted (M14 in progress).

- Witnessed violence and district wariness (M14 §4G, F4): **Implemented**; `tests/m14/fun_explore_patrols_test.gd`
  (10 cases, mutation-checked). Not verified by QA or in the real game yet; not owner accepted.

## Known limitations
- No Draven watch patrol: watchmen are humans of the law (Civilian Harm), so it waits for the owner's decision (M14 §4G).
- The night-4 coal lad has no sprite (no child frames exist): he stays behind the boarded door, a voice and a heartbeat. The warden reuses the freed older man's frames; the collector the Sable crew's.
- The translucent cone blends off-palette pixels (for the art review; ISS-065).
- An unaware brawler can in principle be fed on, but with its 96 px all-round notice it practically always notices
  Adrian first (RM M8; ISS-084).
- Enemies walk straight and slide along walls (no pathfinding; RM M8).
- The awareness numbers are `[PROPOSED]` tuning (ISS-042).

## Tests
- `tests/m8/guard_alert_test.gd`, `guard_scene_test.gd`, `qa_corridor_test.gd`.
- `tests/m14/aware_rules_test.gd` (G8 rules), `aware_scene_test.gd`, `aware_slice_test.gd`, `aware_audio_test.gd`,
  `combat_takedown_test.gd`, `lead_guard_cone_feed_test.gd` (cone hidden while fed on), `qa_stealth_test.gd`,
  `fun_explore_patrols_test.gd` (§4G).

## Planned or proposed
- Family-specific behaviours (Veyr's guards raise the watch, Sable strike from hiding; GDD §9, `[PROPOSED]`).
- Sneak and puzzle content using Blood Veil's planned non-combat uses (barred gates, gaps). Not built.

## History
- Q-19 (2026-11-02): three alert states, "no noise system, no body hiding". Amended by the owner's addendum 3
  (2026-11-08): bodies, missing partners and noises, and the investigating state. GDD §8.4's text predates the
  amendment (ISS-090).

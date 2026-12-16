# Combat
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §9](../GAME_DESIGN_DOCUMENT.md#9-combat-direction) (pillar, Q-44, the "As built" blocks);
[TDD §9 "Player"](../TECHNICAL_DESIGN_DOCUMENT.md#player), ["Enemies and guards"](../TECHNICAL_DESIGN_DOCUMENT.md#enemies-and-guards),
["Combat feedback and debug tools"](../TECHNICAL_DESIGN_DOCUMENT.md#combat-feedback-and-debug-tools),
["The UX redesign (M14)"](../TECHNICAL_DESIGN_DOCUMENT.md#the-ux-redesign-m14); [AB §7](../ART_BIBLE.md#7-animation-requirements),
[AB §11.4](../ART_BIBLE.md#114-as-built-m14-the-redesigns-art); Q-44, Q-09, Q-37; M14 plan §4B F9, §4D H6.
Decisions: Q-ids in the [decision register](../decisions/README.md); [ADR-0005](../decisions/ADR-0005-components-over-managers.md), [ADR-0006](../decisions/ADR-0006-acceptance-on-automated-evidence.md), [ADR-0018](../decisions/ADR-0018-blood-veil-absorbs-dash-and-shadow-step.md), [ADR-0020](../decisions/ADR-0020-three-abilities-all-free.md), [ADR-0021](../decisions/ADR-0021-remove-combat-blood-meter.md).

## Purpose
Hybrid action combat: present and satisfying, never dominant (Q-44). Adrian fights with a three-hit claw combo,
supported by [Blood Veil](blood-veil.md) and [feeding](blood-feeding.md).

## Player-facing behaviour (as implemented now)
- **Attack** (K / gamepad X): a three-hit chain, 10, 10 and 20 damage; the third is heavy. Each swing has a startup,
  an active window and a recovery (0.05/0.10/0.13 s; the heavy third 0.09/0.12/0.22 s). A press during a swing is
  buffered for 0.25 s; the chain resets 0.4 s after a swing ends. Knockback 90 px/s (light), 180 px/s (heavy).
- **The claw attack** (M14 F9; presentation only): claw frames by the swing's phase (anticipation, rake,
  follow-through), the second swing mirrored (the other hand), and three parallel claw streaks, Bone for light
  swings and Crimson for the heavy third. Synthesised claw and impact sounds.
- **Hit feedback:** hit flash (0.08 s), hit-stop on hits Adrian lands (0.05 s; heavy 0.08 s), whole-pixel shake
  when Adrian is hit (2 px, 0.2 s) and on a heavy hit (1 px), sparks and claw flecks. Every survived hit makes the
  enemy flinch; a heavy hit interrupts anything but a stagger (hitstun 0.25 s).
- **Stagger:** the first hit that leaves an enemy at 15 Health or less staggers it for 2.5 s (once). A staggered enemy
  ignores hit reactions and is open to feeding. Since M14 addendum 4 (H6) the body shows it: an impact knock-back
  and lean, a reeling sway on buckled knees, and a recovery in the last 0.45 s; plus a stagger sound. It never
  falls: lying down means death or a finished feed.
- **Enemy attack:** a 0.55 s wind-up with a raised-arm pose and a 1 px outline of the strike area, a 0.1 s strike
  (15 damage, one of four directions), then a 0.6 s punish window.
- **M14 §4G F1, how each moment reads** (timings, damage and the stagger rule unchanged):
  - **The four hits differ** by what they did (`DamageInfo.outcome`, set by the enemy): an ordinary hit flinches it
    (the rake, sparks, a 1 px recoil away from Adrian, framed or not); a heavy hit interrupts it (crimson rake, 1 px
    shake); **the staggering hit** stops time 0.1 s, shakes 1 px and bursts a broken crimson ring; **the killing hit**
    stops time 0.12 s, shakes 2 px, throws five flecks and four crimson streaks, the longest flying on along the blow.
    The rake, flecks and bursts sit on the struck side (4 px toward Adrian) and fly away from him.
  - **The telegraph:** in the wind-up's last 0.15 s the outline turns Crimson 5 with closing corner brackets (the
    moment to veil or step out); the strike shows a 1 px Bone 3 slash across the area (its contact). The telegraph now
    draws above the characters (Adrian's figure used to hide part of it).
  - **The opening** (the 0.6 s punish window): the enemy holds its spent strike, thrown 2 px and leaned 2 px into it, a
    pixel low, easing back upright over the window; with Senses on it carries the crimson tell, like a wind-up.
  - **Going down, two ways:** killed, it is thrown along the killing blow (0.2 s: reels, buckles, drops with a 1 px
    bounce and a Stone 4 dust puff) and lies still, head along the blow; drained by a feed, it sags where it stood
    (0.42 s), folds toward Adrian, lies drained of colour (a pale Stone and Bone palette swap, readable at 1×; QA S3) and breathes (a 1 px rise every 2.2 s): incapacitated, not dead.
    `Enemy.fell(drained)` marks the landing; `Enemy.get_down_kind()` tells a guard which body it found.
- **Getting hit:** 0.2 s hitstun with knockback; a hit cancels a swing and a feed's drink. During Blood Veil he is
  invulnerable and the travel can't be interrupted.
- **Death and respawn:** at 0 Health Adrian falls; after 1 s he returns to the last checkpoint (else the start)
  through a fade, at full Health. Nothing is reloaded: story and quest state are kept. Never a game over.
- Fights are placed by design; enemies never spawn.

## Rules and constraints
- Combat is mandatory but not dominant; no extra combat mechanics (Q-44, GDD §9).
- One damage type; no vampire rule is assumed by combat (Q-09; GDD §9).
- Restrained presentation: no gore (Q-37).
- An enemy fed on or killed stays down after leaving and returning (its down flag); a checkpoint load restores
  them as saved (M14 plan §5, "no feeding loop").
- Gameplay code makes no audio calls; the AudioDirector listens to signals (TDD §9 "Audio (M12)").

## Implementation
- Player: `actors/player/player_melee.gd` (`PlayerMelee`, hitbox, trail), `melee_combo.gd` (`MeleeCombo`, pure
  timing), `player.gd` (HURT, DEAD).
- Shared: `systems/combat/health.gd`, `hitbox.gd`, `hurtbox.gd`, `damage_info.gd`, `combat_layers.gd`
  (layers 5 `player_hit`, 6 `enemy_hit`).
- Feedback: `systems/combat/fx/combat_feedback.gd`, `hit_stop.gd`, `hit_flash.gd`, `hit_sparks.gd`,
  `claw_impact.gd`, (§4G F1) `impact_burst.gd` (stagger ring, kill streaks, dust, veil evade, feed break); debug:
  `combat_clock.gd`, `hitbox_overlay.gd`.
- §4G F1: `DamageInfo.outcome` (`flinch`, `hurt`, `stagger`, `kill`); `Hurtbox.evaded` (a live swing reaching an
  invulnerable target, once per swing); `actors/enemies/enemy_fall_look.gd` (`EnemyFallLook`, pure: the two falls);
  `EnemyVisuals.OPEN`; `StrikeTelegraph.time_left`, `show_slash`.
- Enemies: `actors/enemies/enemy.gd`, `enemy_brain.gd`, `enemy_stagger_look.gd`, `enemy_visuals.gd`,
  `strike_telegraph.gd` ([enemies-and-perception.md](enemies-and-perception.md)).
- Respawn: `core/main/respawn.gd` (`Respawn`, made by `core/main/main.gd`).
- Signals: `EventBus.hit_landed`, `player_died`, `player_respawned`; `Enemy.defeated`.
- Audio: `systems/audio/audio_ids.gd` (`ENEMY_STAGGER`, claw and hit cues), `tools/audio/make_m14_combat_sounds.gd`.

## Dependencies and interactions
[health.md](health.md), [enemies-and-perception.md](enemies-and-perception.md), [stealth.md](stealth.md) (hits and
falls are noises guards hear), [npcs-and-routines.md](npcs-and-routines.md) (NPCs witness blows and bodies),
[save-and-load.md](save-and-load.md) (checkpoints), [ui-and-hud.md](ui-and-hud.md) (Health bar).

## Status
- Combo, Health, hit feedback, enemy brain, death and respawn: **Verified** in M8 (owner accepted 2026-11-02; RM M8:
  1,034/1,034 tests, 24 real-game QA scenarios, restart test, mutation testing). Timing and damage were pinned
  unchanged in M14 (`combat2_claw_test`).
- Claw presentation and flinches (M14 addendum 2): Implemented; QA pass 2 recorded 29/29 M14 `qa_*`, and the
  2,202-case full regression of 2026-11-11 passed (M14 plan §5).
- §4G F1 readability (outcomes, telegraph last moment and slash, the opening, the two falls): **Implemented**
  2026-11-11 (F1): `fun_combat_outcomes_test` 3/3, `fun_combat_reactions_test` 4/4; hidden-run capture
  `tests/m14/fun_combat_capture.tscn` (15 shots, looked at). Not yet through QA; not owner accepted. The new sounds
  (`hit_heavy`, `enemy_fall`, `enemy_strike`) play as `HIT_HEAVY`, `ENEMY_FALL` (a death only) and `ENEMY_STRIKE` (AudioActorCues).
- Stagger presentation and sound (M14 addendum 4, H6): **Verified** (M14 plan §5, "Record: addendum 4 built, reviewed and verified", 2026-11-11: `qa4_living_test` 11/11, full regression 2,202 cases); `stagger_look_test`. Not owner accepted (M14 in progress).

## Known limitations
- "A playtester other than the developer finds the combat readable" is deferred to the full-game review; no
  physical controller tested (RM M8; ISS-064, ISS-061).
- A pause or menu cancels a running swing (accepted, RM M8).
- Loading while dead shows the defeated look for about 0.3 s (accepted, RM M8; ISS-084).
- Arms-out stagger frames remain an open art problem; the stagger reads through a code-driven lean (ISS-029).
- Synthesised M14 combat sounds have not been listened to by the owner (M14 plan §5; ISS-032).
- Every M14 number is `[PROPOSED]` tuning; feel is the owner's judgement (ISS-042).

## Tests
- `tests/m8/player_combat_test.gd`, `combat_health_test.gd`, `combat_hitbox_test.gd`, `fx_*_test.gd`,
  `enemy_brain_test.gd`, `enemy_brawler_test.gd`, `respawn_test.gd`, `qa_arena_test.gd`, `qa_death_test.gd`.
- `tests/m14/combat2_claw_test.gd` (claw frames, trail, timing pinned), `combat_enemy_visuals_test.gd`,
  `stagger_look_test.gd` (H6 pose timeline), `combat_enemy_absence_test.gd` (down flags).
- §4G F1: `tests/m14/fun_combat_outcomes_test.gd` (the four outcomes, hit-stop order, bursts on the struck side),
  `fun_combat_reactions_test.gd` (the two falls, pure and in the scene; the telegraph's last moment, slash and the
  opening). Five older tests now wait for the fall before checking the lying pose (`enemy_brawler_test`,
  `visuals_enemy_frames_test` ×2, `visuals_character_frames_test`, `visuals_feeding_embrace_test`, `stagger_look_test`
  ×2), and `combat2_claw_test` places the rake on the struck side.

## Planned or proposed
- About five enemy archetypes, three or four bosses, family fighting behaviours, encounter types (GDD §9,
  `[PROPOSED]`; M15–M17). Not built.
- A screen-shake option in the options menu (M18).

## History
- M8 built the combo with a greybox slash arc, the dash, Blood Bolt and Shadow Step. M14 replaced the dash and
  Shadow Step with [Blood Veil](blood-veil.md), added and then removed Blood Frenzy and Predatory Grasp, and removed
  Blood Bolt and Adrian's Blood meter (owner, addendum 3, 2026-11-08). The GDD §9 six-ability table is the record of
  the earlier state.
- M14 §4G F1 (2026-11-11): the four outcomes, the telegraph's last moment and slash, the opening and the two falls (a
  death had dropped straight to the lying frame, the same one a finished feed used).

# Blood feeding
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §9](../GAME_DESIGN_DOCUMENT.md#9-combat-direction) ("Feeding as built", M13 and M14 blocks);
[GDD §12.7](../GAME_DESIGN_DOCUMENT.md#127-moral-and-interpersonal-weight); [TDD §9 "Player"](../TECHNICAL_DESIGN_DOCUMENT.md#player),
["The UX redesign (M14)"](../TECHNICAL_DESIGN_DOCUMENT.md#the-ux-redesign-m14); [NB §2 vampire society](../NARRATIVE_BIBLE.md#2-vampire-society);
Q-09, Q-37, Q-59; M14 plan §4A E12, §4B F4–F5, §4C G3–G4, §4D H5.
Decisions: Q-ids in the [decision register](../decisions/README.md); [ADR-0020](../decisions/ADR-0020-three-abilities-all-free.md), [ADR-0021](../decisions/ADR-0021-remove-combat-blood-meter.md).

## Purpose
The vampire's defining act in play: Adrian seizes an open enemy and drinks, restoring Health. It is the stealth
takedown and the reward for staggering an enemy in a fight.

## Player-facing behaviour (as implemented now)
- **One press** of `feed` (F; gamepad LT) beside an open target. Releasing the button changes nothing. A press
  during a swing is kept for 0.4 s and taken when the swing ends.
- **Open targets:** an enemy that is staggered (from any side), or unaware: a guard only from behind, and only while
  unaware or investigating. The nearest open target within 20 px of Adrian's feet is taken; that same target gets
  the takedown cue ("[F] Feed", a crimson rim and a glint) when it is unaware.
- **Timing:** the drink lasts 0.85 s, then a 0.25 s release: about 1.1 s from the press to control. At the drink's
  end the target is finished (it lies down, defeated) and Adrian gains Health. Adrian is exposed throughout: a hit
  during the drink cancels it and he gains nothing; a hit during the release only cuts the release short.
- **Health gain by target:** quay guard 20, hold keeper 30, the warehouse tallyman and loader 20; the demo enemies
  keep the default 25. **Once per target**: a fed target can never be fed on again, and it stays down when Adrian
  comes back (its down flag).
- **Refusals:** no open target in reach ("No target"), or Adrian busy (hurt, veiled, already feeding).
- **What it looks like** (Q-37, mature but restrained): the grab (claws out), a snap draw-in, the bite with a 1 px
  shake and a brief Crimson 5 flash on the target, crimson motes drawn into Adrian's chest, a gulp pulse in which
  the target jolts and grows paler, then the release (upright, eyes lit crimson) while a ring of motes gathers into
  him (the visible Health cue). No gore and nothing left on the ground.
- **What it sounds like** (M14 addendum 4, H5): a seize, a bite, a gulp on each gulp frame and a restore cue,
  synthesised and restrained.
- **M14 §4G F1, the victim and the interruption** (timing, gains and targets unchanged):
  - **In context:** a staggered fighter seized mid-fight struggles in the grip (its gulp jolts alternate sides); a
    target taken unaware from behind goes still (one-sided jolts).
  - **Interrupted:** a blow on Adrian after the bite snaps the drawn-in stream (two crimson strands whip away from the
    neck, gone in 0.22 s) as his figure snaps back; `FeedingEmbrace.broken`. A cancel nobody notices (a menu, a
    conversation) and a blow before the bite stay quiet.
  - **Afterwards:** the victim sags where it stood, folds toward Adrian and lies drained of colour (QA S3: a pale on-palette swap
    to Stone and Bone, `EnemyFallLook.drained_image`, readable at game size), breathing: incapacitated, not dead. A combat death looks different (thrown along the blow, dust, still).
- **Who reacts:** a target being fed on freezes; a guard's cone hides. A cancel the target notices raises the alarm
  and carries a 128 px cry to other guards; a cancel caused by a menu, conversation or transition is not noticed.
  A finished feed is silent.
- Townsfolk can't be fed on: they have no feeding component and no prompt.

## Rules and constraints
- Feeding restores **Health only**; there is no Blood meter (owner, addendum 3 G3).
- No cost; limited by its length, its targets (open hostiles, once each) and Adrian's exposure (addendum 2 F2).
- Feeding on a hostile human records no moral choice tag; feeding on innocents (`fed_on_innocent`) stays the moral
  concern (Q-59). The slice's enemies record only their down flag.
- No civilian feeding in the slice; a willing donor is the owner's decision (M14 plan §4B F5).
- Restrained presentation, no gore (Q-37).
- Vampires require human blood (Q-09; NB §2 F-48 to F-51).

## Implementation
- `systems/abilities/feeding.gd` (`FeedingAbility`, child `Feeding` of the player; AbilityStatus),
  `feed_targeting.gd` (`FeedTargeting`, pure nearest-in-reach rule), `systems/combat/feedable.gd` (`Feedable`, a
  child of each enemy; `health_gain`, `consequence`, once-only).
- `actors/player/feeding_embrace.gd` (`FeedingEmbrace`, the presentation; signals `bitten`, `gulped`),
  `takedown_cue.gd`, `player.gd` (FEED state); `systems/combat/fx/feed_motes.gd`.
- Enemy side: `actors/enemies/enemy.gd` (`feed_consequence`, `feed_health_gain`, `absent_when_flag`), `guard.gd`
  (`is_behind`).
- Values per enemy: `tools/world/build_slice_docks.gd` (`GUARD_FEED_HEALTH`), `build_slice_warehouse.gd`
  (`KEEPER_FEED_HEALTH`, `CREW_FEED_HEALTH`).
- Signals: `FeedingAbility.finished`, `released`, `use_refused`; `Feedable.feeding_started`, `feeding_cancelled`,
  `fed`; `EventBus.takedown_available`.
- Audio: `AudioIds.FEED`, `FEED_BITE`, `FEED_GULP`, `FEED_RESTORE`; `tools/audio/make_m14_feed_sounds.gd`.

## Dependencies and interactions
[health.md](health.md), [combat.md](combat.md) (stagger opens a target), [stealth.md](stealth.md) (the takedown),
[enemies-and-perception.md](enemies-and-perception.md), [ui-and-hud.md](ui-and-hud.md) (the Feed slot blinks when
an opening appears), [headquarters.md](headquarters.md) (the HQ Blood reserve is separate and never refilled by
feeding).

## Status
- Feeding core (targets, once-only, consequences): **Verified** in M8 (RM M8 evidence) and M14 addendum 2 QA pass 2
  (M14 plan §5; the feed-once mutant killed).
- One press, 1.1 s drink and release, Health only (addendum 3, G3–G4): **Verified** (M14 plan §5, addendum 3 final QA recorded 2026-11-11: the 12 acceptance points in `qa3_*`, full regression 2,202 cases); `ability3_feed_test`.
- §4G F1 (struggle, the break, the drained body): **Implemented** 2026-11-11 (F1): `fun_feed_reactions_test` 3/3;
  capture `tests/m14/fun_combat_capture.tscn` (`fun_drained_*`, `fun_bodies_*`, `fun_feed_*`). The break's sound
  (`feed_break.wav`) plays as `FEED_BREAK` (AudioActorCues, on `broken`). Not owner accepted.
- Feeding audio (addendum 4, H5): **Verified** (M14 plan §5, "Record: addendum 4 built, reviewed and verified", 2026-11-11: `qa4_living_test` 11/11, full regression 2,202 cases); `ability3_feed_audio_test`. Not owner accepted (M14 in progress).

## Known limitations
- Whether the tallyman and loader should be feedable is an open owner decision (ISS-023).
- A willing donor: owner's decision, not taken (ISS-024).
- Whether a fed-on hostile survives is not stated in canon; §4G F1 **presents** the finished feed as incapacitated
  (pale, breathing) to tell it from a death, as the owner's brief asks. Claude decided (delegated), reversible: the
  breath is one constant (`EnemyFallLook.BREATH_SECONDS`); listed for the owner in the §4G F1 report.
- `tests/m14/qa2_feed_test.gd` expected the removed hints (ISS-019).
- The synthesised feed sounds have not been listened to by the owner (ISS-032).

## Tests
- `tests/m8/feed_test.gd`, `combat_feedable_test.gd`.
- `tests/m14/ability_feed_test.gd`, `ability3_feed_test.gd` (G4 timing, release), `ability3_feed_audio_test.gd`
  (H5 cue timing), `combat2_feed_test.gd`, `combat_takedown_test.gd`, `lead_guard_cone_feed_test.gd`,
  `qa2_feed_test.gd`, (§4G F1) `fun_feed_reactions_test.gd`.

## Planned or proposed
- Feeding on innocents and its consequences (`fed_on_innocent`) in story content: designed in GDD §12.7, not in the
  slice.
- Animal blood and a donor (Q-09 established that animal blood sustains but weakens): no gameplay built.

## History
- M8: hold `feed` 0.8 s; +40 Blood, +25 Health. M13: the embrace and flash (Q-37). M14 addendum 2: one press, 0.6 s,
  Blood and Health by enemy type. Addendum 3: Health only, about 1.1 s. Addendum 4: the feeding audio. The GDD §9
  M8 and M14 tables are the record.

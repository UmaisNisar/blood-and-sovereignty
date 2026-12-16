# Audio
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [Art Bible §14](../ART_BIBLE.md#14-audio-direction) ([§14.7 as built](../ART_BIBLE.md#147-as-built-m12)),
[GDD §1A.3a](../GAME_DESIGN_DOCUMENT.md#1a3a-emotional-identity),
[TDD §9 "Audio (M12)"](../TECHNICAL_DESIGN_DOCUMENT.md#audio-m12), [TDD §6.6](../TECHNICAL_DESIGN_DOCUMENT.md#66-player-settings-as-built-in-m12),
[M12 plan](../../.claude/plans/m12-audio-foundation.md) G1–G7; [M14 plan](../../.claude/plans/m14-ux-redesign.md) E9, F4, G4, G8, H5, H6;
Q-24, Q-25 ([GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions));
[OB-2026-11-04 Q-24, Q-25 and M12](../owner-briefs/OB-2026-11-04-owner-decisions-q-24-q-25-and-m12-authorization.md).

## Purpose
Music, ambience and sound effects that carry the cozy-gothic identity, driven by events the game already sends,
with every gameplay cue also shown visually.

## Player-facing behaviour (as implemented now)
- **Music by place**, one track at a time (fade out fully, then in): HQ, town, interior, uncanny, plus combat music
  (fast fade in, held 3 s after the last engaged enemy) and a short dawn piece while the dawn report is open.
- **Ambience** layers per location (harbour, rain, gas lamp and others); the fire crackle plays only while a fire is
  visible (M14 E9). No ticking clock (owner, M14 R6).
- **Effects:** footsteps per surface (stone, wood), combat, Blood Veil, Senses, feeding (seize, bite, gulp,
  restore; M14 H5), guard awareness and stagger (G8, H6), doors, pick-ups, saving, building, night start, first
  light, the forced retreat, UI moves. A soft **typing tick** while dialogue types (M14 E9).
- **Ducking:** music and ambience dip while a dialogue or menu is open (not the dawn report).
- **Settings** (pause menu → Settings): Master, Music, Ambience, Effects (10% steps), Text sounds, Mute, and Hints.
  Kept per machine in `user://settings.cfg`, never in a save; written on close only if something changed.

## Rules and constraints
- The `Audio` autoload plays **ids only**; the `AudioDirector` (in Main) decides what plays from existing signals;
  gameplay scripts make no audio calls; menus use `UiSounds` (M12 G1).
- Ids come from the closed list in `AudioIds`; a new id is added there, then given content. **No randomness** (round
  robin over streams and pitch steps).
- Essential gameplay information never depends on audio alone.
- **Sourcing (owner, 2026-11-03):** free audio under CC0, CC-BY or OGA-BY only, licence verified on the asset's own
  page, provenance recorded; **no AI-generated audio** without a separate owner decision; **no dialogue voice
  acting** (Q-25). Third-party audio enters as `candidate` until the owner's listening review.
- Tests set `Audio.settings_path` under `user://test_settings/`; only the launched title or Main reads the real file
  (`tests/m12/director_settings_guard_test.gd`, `tests/m13/flow_title_settings_guard_test.gd`).

## Implementation
- Autoload `Audio`: `systems/audio/audio_manager.gd` (buses, `MusicFader`, `AmbienceMixer`, `SfxPool`, ducking,
  settings; time through `advance(delta)` for tests).
- `audio_director.gd` (node in `core/main/main.tscn`), `audio_world_cues.gd`, `audio_actor_cues.gd`,
  `music_rules.gd`, `footstep_cadence.gd`, `typing_ticks.gd`, `audio_settings.gd`, `machine_settings.gd` (per-machine
  `[guide] hints` and other keys), `audio_ids.gd`, data classes (`audio_content.gd`, `sound_data.gd`,
  `music_track_data.gd`, `ambience_data.gd`, `location_audio_data.gd`).
- Content: `content/audio/audio_content.tres`, written by `tools/content/build_m12_audio.gd`. Files under
  `assets/audio/` (music, ambience, sfx); licence proof in `art_source/audio_licences/`; credits `assets/CREDITS.md`
  (`tools/audio/make_credits.gd`). Buses: `default_bus_layout.tres`.
- Generators: `tools/audio/make_placeholder_sounds.gd` (M12 gas-lamp placeholder), `make_m14_ability_sounds.gd`,
  `make_m14_awareness_sounds.gd`, `make_m14_combat_sounds.gd`, `make_m14_feed_sounds.gd` (deterministic synthesis,
  hashes in `assets/PROVENANCE.md`).
- UI: `ui/menus/audio_settings_screen.gd`, `ui/menus/ui_sounds.gd`.

## Dependencies and interactions
- The director listens to `SceneRouter`, `NightCycle`, `GameState`, `Headquarters`, `EventBus` and actors' own
  signals. The title and Main point `Audio` at the real settings file only when launched as the game.

## Status
- Implemented M12; Owner accepted 2026-11-04 (1,601 cases, 0 failures; [M12 plan §5](../../.claude/plans/m12-audio-foundation.md)).
  Accepting M12 did not approve the individual files.
- M14 additions (E9 fire, typing, settings; F4, G4, G8, H5, H6 synthesised cues): Verified by automated and
  real-game QA (`qa4_living_test` covers H5 and H6; [M14 record, 2026-11-11](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11)). Verified means the cues fire as specified; **no sound has
  been listened to**. M14 not owner accepted yet.
- Assets: all 26 `assets/audio` ledger rows are `candidate`; one `placeholder` (the gas lamp). `check_ledgers
  --release` fails by design until the owner approves them.

## Known limitations
- The owner's listening review hasn't happened; Claude chose and synthesised every sound without listening
  (audit B K16, K33).
- **No owner ruling on code-synthesised audio** against the "no AI-generated audio" rule; the M14 rows are recorded
  as `procedural` with `uncertain: review` on some (audit B G15, K18).
- Old swishes and the fast heartbeat remain on disk unused (K33). MP3 loop seams and script sizes (`audio_manager.gd`
  about 386 lines, the builder and lint over 300) carry forward (M12 plan §5; K8).

## Tests
- `tests/m12/core_*` (music, ambience, ducking, effects, settings), `director_*` (rules, events, actor cues, Main
  integration, settings guard), `content_audio_lint_test.gd` and `content_audio_real_test.gd` (the audio lint on the
  real content), `ui_*`, `qa_*`, restart `tests/m12/qa_restart/` (settings survive a restart).
- `tests/m14/audio_*`, `aware_audio_test.gd`, `ability3_feed_audio_test.gd`.

## Planned or proposed
- The owner's listening review (M14 gate); replacing any file needs a reason. Audio polish is part of M18.

## History
- M12 built the foundation (2026-11-03/04). M14 removed the dash, Bolt, Frenzy and Grasp cues (§4C G2) and added the
  synthesised sets.

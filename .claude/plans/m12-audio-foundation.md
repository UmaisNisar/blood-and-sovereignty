# M12: Audio and sound design foundation

Status: **complete and accepted by the owner (2026-11-04)**; the individual audio assets stay `candidate` until the
owner's listening review at M14. Authorized by the owner on 2026-11-03 (revised roadmap: M12 audio,
M13 vertical slice, M14 the owner's hands-on review). Not committed. Testing follows CLAUDE.md "Testing policy".
M13 is not started.

## 1. Scope (owner-approved)
- A central `Audio` autoload and four buses (Master, Music, Ambience, SFX).
- Music management with fades that never overlap two tracks and never cut abruptly.
- Environmental ambience per location, changing with location transitions.
- Environmental and gameplay sounds: footsteps (stone, wood), doors, interaction, inspection, pick-ups, save,
  build, UI navigation.
- Combat and vampire-ability sounds; **enemy wind-up cues, distinct and readable**; guard alert cues;
  non-verbal vocalisations (Q-25).
- HQ and night/dawn transitions: leaving the HQ, first light, the forced retreat, the dawn report.
- Audio settings: four volume sliders and mute, stored per machine, separate from saves.
- Asset licensing, provenance, licence proof and credits integration.
- Automated validation and focused real-game QA.
- **Owner requirements:** no abrupt music changes or overlapping tracks; wind-up cues distinguishable;
  essential gameplay information never depends on audio alone; captions deferred to M18; not the full
  soundtrack or every final sound.

**Not in M12:** captions (M18); voice acting (Q-25: none); AI-generated audio (excluded); the full soundtrack;
advanced spatial mixing; new gameplay.

## 2. Direction (Q-24, Q-25, and the owner's cozy-atmosphere direction, 2026-11-03)
Gothic dark fantasy that is also cozy, comforting, beautiful and relaxing. Restrained gothic chamber music
(strings, piano, organ, subtle low drones). The HQ warm and safe (gentle music, fire, room tone). Streets
inviting (gentle piano and strings, rain, wind, harbour, distant bells, gas lamps; **no constant ominous
drones**). Interiors warm and intimate (fire, clocks, wooden floors). Unsettling textures **only** in
supernatural places, as an intentional contrast. Combat tense and energetic, then calm returns. One cohesive
identity: never mix unrelated styles to fill gaps. Gothic is not depressing; cozy is not childish.

## 3. Decisions (lead)
- **G1, architecture:** `Audio` autoload (after `SceneRouter`; it saves nothing) plays ids only; the
  **`AudioDirector`** node in `Main` decides what plays when, by listening to signals that already exist
  (`SceneRouter.location_changed`, `NightCycle.phase_changed`, `first_light`, `dawn_reported`, `EventBus`
  combat, senses, dialogue and menu signals, enemy `state_changed`, guard `alert_changed`, the player's melee
  and abilities, `Feedable`, `Health`) and by watching the player's state for footsteps and the dash. It
  connects to actors as they enter the tree (groups / `node_added`), so gameplay scripts are not edited for
  audio. Menus play UI sounds through one small helper.
- **G2, content:** one `AudioContent` (`content/audio/audio_content.tres`) with `SoundData`,
  `MusicTrackData`, `AmbienceData` and `LocationAudioData`, all keyed by the closed id list in
  `AudioIds`. Round robin over variations, no randomness.
- **G3, locations:** every location in the registry has a `LocationAudioData` (mood, music, ambience,
  surface). The HQ is `home`; the street and yard `town`; the study `interior`; `uncanny` only where the place
  is supernatural (the demo has none that clearly is; the arena and the corridor are danger places but
  ordinary, so they stay `town`/`interior`-calm until combat starts — the content agent decides and says why).
- **G4, music states** (pure `MusicRules`): the dawn report → `mus_dawn`; enemies engaged → `mus_combat`
  (fast fades), held for a short release after the last enemy disengages, then back; otherwise the
  location's music. Dialogue and menus duck Music and Ambience. First light and leaving the HQ are effects
  cues, not music changes.
- **G5, settings:** `AudioSettings` (ConfigFile) at `user://settings.cfg` for the real game (Main sets it);
  tests always use `user://test_settings/<suite>.cfg`. Nothing reads or writes settings unless a path is set.
  Volumes 0–1 per bus, mute; damaged or missing files fall back to defaults and are reported.
- **G6, assets:** downloads only from sources with a verifiable licence page and no account needed; CC0
  first, then CC-BY / OGA-BY with credit. Each file: a ledger row (`candidate` until the owner approves),
  archived licence proof under `art_source/audio_licences/`, credits for CC-BY / OGA-BY. Gaps are filled
  with **procedural placeholders** made by a project tool (`assets/placeholder/audio/`, `procedural` in
  PROVENANCE, never presented as production audio). Claude can't listen: choices are made from the source's
  description, instrumentation and tags, and the owner judges the sound at M14.
- **G7, verification:** headless tests check what was requested (the dummy audio driver makes no sound):
  routing, buses, fades never overlapping, round robin, settings, the director's mapping from events to ids,
  the audio lint (every id resolves, every file licensed, every location profiled), and real-game QA through
  simulated input recording the requests. Every cue with gameplay meaning has a visual counterpart (checked).

## 4. Ownership (no overlaps)
| Agent | Owns |
|---|---|
| **P, audio core** | `systems/audio/audio_manager.gd` (implements the lead's API), `audio_settings.gd` (new), any internal helpers in `systems/audio/` except the director's; `default_bus_layout.tres` and its `project.godot` setting; tests `tests/m12/core_*` |
| **Q, director and gameplay hooks** | `systems/audio/audio_director.gd`, `music_rules.gd` (new), `core/main/main.gd` and `main.tscn` (the director node; Main sets `Audio.settings_path` and loads settings in the real game), any minimal hook a gameplay script truly needs (report each); tests `tests/m12/director_*` and the guard test that no test touches the real settings file |
| **R, assets and pipeline** | `assets/audio/**`, `assets/placeholder/audio/**`, `assets/ASSET_LICENSES.md`, `assets/PROVENANCE.md`, `art_source/audio_licences/`, `content/audio/audio_content.tres` (+ a builder in `tools/content/`), `tools/audio/` (procedural placeholder generator, checks), the ledger checker if it needs audio support (`tools/art/art_ledger.gd`), the audio credits file and its check; tests `tests/m12/content_*` (the audio lint) |
| **S, UI** | `ui/menus/audio_settings_screen.*` (new), `ui/menus/pause_menu.*` (an Audio entry), UI sounds in the menus, the HQ screens, the dialogue box, the journal and the debug menu (through one helper), an optional debug Audio page, `ui/debug/debug_menu.*`; tests `tests/m12/ui_*` |
| **Lead** | Contracts (`AudioIds`, the data classes, `AudioContent`, the `Audio` API, the autoload line), this plan, integration, docs, CLAUDE.md |
| **QA (end)** | `tests/m12/qa_*`, real-game scenarios, selective mutation in an isolated copy |

## 5. Record (lead, 2026-11-04)
- **Built:** the Audio autoload (one music player, fade out then in; ambience layers; 8 + 16 effect pools; duck
  -8 dB; settings per machine), the AudioDirector (signals only; no gameplay script edited), MusicRules (dawn >
  combat with a 3 s release > location; the location's music returns when the dawn sting ends), the settings
  screen (Resume, Load, Audio, Quit; four volumes and mute; saves only on a net change), UI sounds in every
  menu, real licensed content for every id (MacLeod chamber music via Commons CC BY 3.0, Kenney CC0, Work With
  Sounds CC BY 4.0, a few OpenGameArt CC0/CC BY items; one procedural placeholder: the gas lamp), ledgers,
  licence proof, credits, the audio lint.
- **Review:** 0 critical, 2 warnings fixed (ad-hoc runs must redirect the audio settings too; the guard test
  redirects saves), info fixed (dawn silence after the sting, senses-off only on the player's own toggle or Blood
  running dry, the save cue only on a successful autosave, no confirm sound on a volume row, a warning when
  settings can't be written, non-looping tracks fade out at their end, the exit leak from sounds still playing
  at quit). Accepted: the feeding cue isn't stopped on a cancelled feed; a station's click and a screen's open
  sound can share a frame; a window closed with the audio screen open loses unsaved changes.
- **QA (real game, simulated keyboard and gamepad):** every scenario passed: six locations, no overlap or cut
  over 3,000+ sampled frames, footsteps per surface, combat with the wind-up cue one frame from its visible
  telegraph, the guard cues with their glyphs, abilities, ducking, night and dawn, the settings screen, UI
  sounds, every gameplay cue's visual counterpart, the real-launch settings path (in a renamed copy), the M12
  two-process restart test and the M6-M11 restart tests.
- **Final regression:** 1,601 cases, 0 failures (reports/m12_final); validator 583 checked, 0 failed; check_ledgers valid (--release lists the candidate audio and the one placeholder, by design).
- **Mutation:** 22 mutants in the renamed copy BaS M12 Mutants (kept), all caught; one (nested menus keeping
  the duck) needed a new QA check; the wind-up unit test was tightened.
- **Limitations:** nothing was heard (headless; the owner listens at M14); the mix volumes are starting values;
  candidate audio awaits the owner's approval, so check_ledgers --release fails by design; mus_dawn is 54 s,
  longer than "short"; MP3 loop gaps possible; audio_manager.gd ~371 and the builder and lint over ~300 lines;
  captions in M18.


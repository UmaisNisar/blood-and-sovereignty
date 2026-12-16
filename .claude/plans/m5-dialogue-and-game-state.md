# M5: Dialogue and game state

Roadmap M5; GDD §8A (B-1 to B-10); TDD §5, §7, §8.1, §8.4, §9. Authorised by the owner on 2026-11-01
(M4 acceptance message): complete M5 autonomously with the multi-agent workflow, then one consolidated
handoff. Do not commit. Do not start M6.

## 1. Done when (Roadmap M5)
1. Talking to a test NPC offers a choice; one answer sets a flag; the flag changes that NPC's next line
   **and** makes a second NPC appear.
2. The addon-or-custom decision is in the TDD log, judged against TDD §8.1's five criteria and §8.4.4's six.
3. The test NPC offers three responses with different approaches, one of them unlocked only by a story
   flag or a recorded choice tag.
4. Two responses share one `ConsequenceData`.
5. The chosen response leaves a different NPC attitude, which changes a later line.
6. Table tests cover every new condition and story-effect type (a passing and a failing case each), and
   the dialogue lint passes.

Plus the standing bar: the validator, every existing test, `check_ledgers --release`, the M3 art scene and
the M4 playthrough still pass; docs in sync.

## 2. Decisions (lead, 2026-11-01)
Routine decisions within the approved design (CLAUDE.md workflow item 2). Each is cheap to reverse.

- **D1. Runner spike.** Dialogue Manager **v4.1.0** (Nathan Hoad, MIT, released 2026-09-04, "for Godot
  4.7"), not v4.2.0 (released 2026-10-30, two days old). Evaluated against all eleven criteria
  (TDD §8.1 and §8.4.4) before anything depends on it. All pass: adopt, record in TDD §13 with the
  reason (CLAUDE.md "Avoid unnecessary dependencies"). Any fails: the in-house runner (TDD §8.4.4,
  option C). The owner approved this procedure in TDD §8.1/§8.4.4 and Roadmap M5; it is the planned
  evaluation, not a new dependency decision, but the handoff flags it.
- **D2. Types built now: the ones whose state `GameState` owns.** Conditions: a story flag, a named NPC's
  attitude, a recorded choice tag. Effects: set or clear a flag, set an attitude, record a choice tag.
  The other Q-53 types arrive with their state's owner: quest status, approach and outcome conditions
  and quest effects with `Quests` (M7); recruit state and loyalty band conditions and recruit-state
  effects with `Roster` (M10); intelligence tier with `Factions` (M11). Reason: CLAUDE.md "do not build
  ahead of the current milestone"; nothing in M5 could set or test that state for real; and the M5
  "Done when" needs only flags, attitudes and choice tags. Roadmap M7, M10 and M11 gain the moved items.
- **D3. `ConsequenceData` in M5 holds `id` and `story_effects`.** `political_effects`,
  `reputation_tags` and `civilian_harm` (TDD §8.4.1) are added with `Factions` and the dawn queue
  (M11); M5 has neither `EffectData` nor a queue. `ConsequenceApplier` returns nothing until then.
- **D4. `GameState` in M5:** flags, counters, items (an id set; no `ItemData`, no UI, no dialogue item
  conditions until Q-20), attitudes, the choice record, and `night` (0 until M9). Money, Blood and
  chapter wait for their milestones. Implements `to_save_data()`/`load_save_data()` now (TDD §6.3), so
  M6 only wires it. A `changed` signal on `GameState` itself (direct, not the bus: its listeners know
  they depend on story state).
- **D5. Attitudes are `StringName`s** from the closed list in `Attitude` (`hostile`, `fearful`,
  `suspicious`, `neutral`, `cooperative`, `trusting`), saved as strings. A named NPC with no recorded
  attitude reads as `neutral`. Setting an id outside the list fails loudly.
- **D6. One entry point for consequences:** `GameState.apply_consequence(id, source)`. It finds the bundle
  in the consequence registry and applies it through `ConsequenceApplier`. The dialogue `StoryBridge`
  and an `Inspectable` both call it, so nothing else writes story state. Debug builds log every
  application with its source id (TDD §8.4.3).
- **D7. Content registries** (TDD §5.3): characters, consequences, story flags and choice tags. Flags
  and tags get id registries so the lint can catch a typo in a dialogue file or a consequence.
- **D8. NPC talk signal carries the conversation:** `EventBus.npc_talk_requested(character_id,
  dialogue, start)` replaces the M4 one-argument signal (nothing listened to it; the M4 test is
  updated). The NPC holds `dialogue` and `dialogue_start` (TDD §9) and hands them to its `NpcHook`.
- **D9. The dialogue box opens itself** on `npc_talk_requested`, like the inspect notice, and sends
  `EventBus.dialogue_started(character_id)` / `dialogue_ended(character_id)`. The `Interactor` blocks the
  player with reason `&"dialogue"` between the two.
- **D10. Unavailable responses are hidden,** not greyed out (GDD §8A.2: an option is offered because
  Adrian has something; nothing marks options good or bad). No approach labels or colours. The
  evidence cue of §8A.2 ("may show") is not built in M5: no evidence exists yet.
- **D11. Text speed** is characters per second, default 40, exported on the box; `interact` finishes
  the line, then advances. A player-facing setting waits for the options menu (M18).
- **D12. Greybox NPCs drawn in code** (a palette-coloured silhouette from `_draw()`), not image files:
  no NPC art is approved, and CLAUDE.md forbids placeholder art files unless the owner asks. Clearly
  greybox, never presented as art. Portrait slot: Adrian's approved portrait when Adrian speaks; an
  empty frame otherwise (no NPC portraits exist). The box layout never changes size.
- **D13. Demo content is not canon.** Two greybox test characters in the demo yard and one discovery in
  the study, all with `demo` ids, written in Adrian's voice (Narrative Bible §4, §8) but establishing
  nothing. Lines under 140 characters, two or three per beat.
- **D14. An `Inspectable` may apply a consequence** (`consequence` export, applied once when used): the
  M5 stand-in for "discovered information" (GDD §8A.2: until Q-20, a story flag records a discovery).
  - **Corrected 2026-11-02 (as built):** the consequence applies on **every** use, not once. Each use
    goes through `GameState.apply_consequence`, and re-applying a set flag changes nothing. A
    `RECORD_CHOICE` effect would be recorded again on each use, so **an Inspectable's consequence may not
    record a choice**, enforced by `tests/m5/lead_inspectable_content_test.gd` over every real location
    (lead, after the code review). See §5.2.

## 3. The demo scenario (shared facts)
- **Locations:** the M4 demo. NPCs stand in the yard (`loc_demo_yard`); the letter is in the study.
- **Characters:** `char_demo_lamplighter` ("Lamplighter", always present) and `char_demo_ferryman`
  ("Ferryman", present only when `flag_demo_ferryman_called` is set).
- **Flags:** `flag_demo_read_letter` (reading the study letter), `flag_demo_ferryman_called`.
- **Choice tags:** `threatened_innocent` (GDD Q-57).
- **Consequences:**
  - `csq_demo_read_letter`: set `flag_demo_read_letter`.
  - `csq_demo_lamplighter_reassured`: attitude `cooperative`. **Shared by two responses** (empathetic
    and diplomatic).
  - `csq_demo_lamplighter_threatened`: attitude `fearful`; record `threatened_innocent`.
  - `csq_demo_ferryman_called`: set `flag_demo_ferryman_called`.
- **The Lamplighter's first conversation** offers three responses with different approaches:
  empathetic and diplomatic (both `csq_demo_lamplighter_reassured`), intimidating
  (`csq_demo_lamplighter_threatened`), plus an **investigative** response shown only with
  `flag_demo_read_letter`. Whichever is chosen, the conversation ends with the Lamplighter sending for
  the Ferryman (`csq_demo_ferryman_called`), so the Ferryman appears in the yard at once.
- **Talking again:** the Lamplighter's line depends on the attitude (cooperative or fearful) and on the
  flag (no repeat of the first conversation).
- **Approach ids:** `diplomatic`, `intimidating`, `deceptive`, `investigative`, `empathetic`, `sarcastic`
  (GDD §8A.2; `sarcastic` stands for "sarcastic or confrontational").

## 4. Interface contract and ownership
The lead writes every contract file as a stub that validates. **Keep the public surface** (class names,
signals, exports, method signatures). If it must change, don't change it: report why, and the lead
changes it. **Never edit a file another stream owns.**

| Contract file | Public surface | Owner |
|---|---|---|
| `core/autoload/event_bus.gd` | adds `npc_talk_requested(character_id, dialogue, start)` (replaces the M4 signature), `dialogue_started(character_id)`, `dialogue_ended(character_id)` | lead (fixed) |
| `core/autoload/game_state.gd` (autoload `GameState`, 2nd, before `SceneRouter`) | see the stub | A1 state |
| `core/state/*.gd` | `Attitude`, `ConditionData`, `StoryEffectData`, `ConsequenceData`, `WorldView`, `ConditionEvaluator`, `ConsequenceApplier`, `StoryState` | A1 state |
| `core/content/*.gd` | `CharacterData`, `CharacterRegistry`, `ConsequenceRegistry`, `IdRegistry` | A1 state |
| `systems/dialogue/story_bridge.gd` `StoryBridge` | `has_flag(id)`, `attitude_is(character, attitude)`, `has_choice(tag)`, `apply(consequence_id)` (the **only** calls dialogue files may make) | A2 dialogue |
| `systems/dialogue/dialogue_session.gd` `DialogueSession`, `dialogue_step.gd` `DialogueStep`, `DialogueResponseView` | see the stubs; the UI uses only these | A2 dialogue |
| `ui/dialogue/dialogue_box.gd`, `.tscn` `DialogueBox` | opens on `npc_talk_requested`; `is_open()`; sends `dialogue_started`/`dialogue_ended` | A3 UI |
| `actors/npcs/npc.gd`, `npc.tscn` `Npc`; `world/components/presence_condition.gd` `PresenceCondition` | see the stubs | A4 world |

**Files each stream owns:**
- **A1 state** (`godot-gdscript-specialist`): `core/autoload/game_state.gd`, `core/state/**`,
  `core/content/**`; the `[autoload]` section of `project.godot` (adds `GameState` between `EventBus`
  and `SceneRouter`); `tests/m5/state_*_test.gd`.
- **A2 dialogue** (`godot-specialist`): the spike (scratch work in the session scratchpad only), then
  `addons/dialogue_manager/**` if adopted, `systems/dialogue/**`, `content/dialogue/**`,
  `content/characters/**`, `content/consequences/**`, `content/story/**` (the flag and tag registries),
  any addon settings in `project.godot` (only its own keys), `tests/m5/dialogue_*_test.gd`, and the spike
  report `.claude/plans/m5-dialogue-spike.md`.
- **A3 UI** (`ui-programmer`): `ui/dialogue/**`; `tests/m5/ui_*_test.gd`. The lead adds the box to
  `main.tscn`.
- **A4 world** (`gameplay-programmer`): `actors/npcs/**`, `world/components/presence_condition.gd`,
  `world/components/npc_hook.gd`, `world/components/inspectable.gd`, `actors/player/interactor.gd` (the
  dialogue block), `tools/world/build_demo.gd` and the scenes it regenerates, the M4 test that uses
  `npc_talk_requested`; `tests/m5/world_*_test.gd`.
- **Phase 2:** A5 QA (`qa-tester`): `tests/m5/qa_*`, the M5 "Done when" scenario test in the real main
  scene, the M4 playthrough re-run, screenshots. A6 docs: the TDD, Roadmap, GDD, CLAUDE.md and this
  plan's record. Then `code-reviewer`.

**Shared facts:** physics layers as in M4. Input actions: `move_*`, `interact` only (choices use
`move_up`/`move_down` and `interact`). Input blocks: `&"transition"`, `&"inspect"`, `&"dialogue"`.
Validator rules: typed declarations, no warnings. Ids in §3.

## 5. Record
**Status (2026-11-02): complete, accepted by the owner** on the reported implementation, 337/337 tests,
the real-game QA, the validator and the code review. Not committed. **Deferred to the full-game review**
(owner): the physical-controller test; NPC readability and final NPC art; NPC portraits and the final font; the
dialogue box's position and other presentation refinements; and the final gameplay-feel and presentation
review. No M5 visual is art-approved.

**Final verification (lead, 2026-11-02, after every fix, with no agent editing):**
- **GdUnit4:** the full suite passes, **337/337** (138 of them in `tests/m5/`).
- **Validator:** 137 checked, 0 failed. **`check_ledgers --release`:** valid.
- **`--import`:** exit 0; prints only the addon's 4 ERROR and 1 WARNING exit-leak lines (known noise, TDD §8.4.4).
- **M4 playthrough** with the NPCs in the yard: 2,843 frames, exit 0. Jitter analysis identical to M4: camera
  on whole pixels and on the px rule in 2,843/2,843 frames, shimmer frames 0, figure at its predicted pixel
  360/360 in both stretches, 0 blips, 0 frames differing from a normal run.
- **M3 art scene:** runs, 0 errors. **UI capture:** 0 errors. `project.godot`: no rendering settings changed.
- **Dialogue Manager spike:** all eleven criteria pass on the TDD's wording (`.claude/plans/m5-dialogue-spike.md`;
  summary in TDD §8.4.4).

**QA (A5, `qa-tester`):** every "Done when" item proven in the real main scene with injected key events
(`tests/m5/qa_scenario_test.gd`, 11 tests): three approaches without the letter and a fourth after reading it
through the real door; every path sets the Ferryman flag; the Ferryman appears at once, solid and talkable;
the Lamplighter's repeat line differs for cooperative, fearful and neutral; the Ferryman's line differs after
a threat; empathetic and diplomatic leave identical save data; the player is blocked and released; the
opening press, movement, doors, exits and inspecting are inert mid-conversation; a JSON save round trip
restores the Ferryman and the lines. `tests/m5/qa_npc_content_test.gd` (8 tests) lints NPC placement with the
player's real mask. Screenshots: `reports/m5/qa/` (11 shots) and `reports/m5/ui/`. Findings:
- S3, fixed: the investigative response overflowed its 497 px row (578 px). Content shortened; the lint now caps
  responses at 80 characters and QA's pixel test guards it.
- S4, open: the box covers the screen from about y 231; an NPC standing low in a location can be hidden behind
  the box during its own conversation. Nothing checks this yet.
- S4, open: greybox readability (the Lamplighter's body reads near-white under the lamp; the Ferryman's head
  blends into the wall). Expected for greybox (D12).
- S4, fixed by the lead: the UI capture harness added a second box, which logged an error per shot.

**Code review (`code-reviewer`): 0 critical, 3 warnings, 5 info.** All warnings fixed, each with a test shown
to fail without the fix:
- W1 the stale-import test compared only text: now compares whole compiled lines (A2).
- W2 nothing ran dialogue through the real runner with the guard: `dialogue_guard_test.gd` with a fixture that
  calls `GameState` directly (A2). The session now also sets `ignore_missing_state_values`, so a refused call
  is a `push_error` in every build instead of a debug-only assert.
- W3 one stick push ran the selection to the last response: edge-triggered selection (A3).
- Info fixed: the lint now catches tab-separated inline code and `[wait=<expression>]` (A2); the determinism
  test now varies the addon's seed (A2); saves reject infinite, non-whole, out-of-range and negative numbers
  (A1); inspectable consequences may not record choices, by content test (lead, D14).
- Info accepted: `tools/world/build_demo.gd` is 655 lines (a generator; most of it M4).

**Process note:** parallel QA break-testing briefly edited files other agents were fixing (two windows of about
2 minutes each) and made concurrent full-suite runs fail spuriously. The lead checked the final files by hash and
content, then ran the final verification with no agent running. Next milestone: break-test only after the
implementation streams have finished.

### 5.1 What was built
| Area | As built | Where it is documented |
|---|---|---|
| Autoloads | `EventBus` (+3 M5 signals), `GameState` (new, 2nd), `SceneRouter`, `DialogueManager` (the addon's, 4th) | TDD §7 |
| Story state | `GameState` over one `StoryState`: flags, counters, items (ids), attitudes, the choice record, `night` (0); `changed` signal; `apply_consequence(id, source)`; save section built | TDD §6.2, §7 |
| Content types | `ConditionData` (3 types), `StoryEffectData` (4 types), `ConsequenceData` (`id`, `story_effects`), `CharacterData`, `Attitude` | TDD §5.1 |
| Pure rules | `WorldView`, `ConditionEvaluator`, `ConsequenceApplier` in `core/state/` | TDD §8.4.3 |
| Registries | Characters, consequences (bundles as sub-resources), flags, choice tags | TDD §5.3 |
| Dialogue | Dialogue Manager v4.1.0 behind `StoryBridge` (`story`, four methods) and `DialogueSession`; run-time member-access filter; the lint | TDD §8.1, §8.4.4 |
| Dialogue box | 608×96 body plus 18 px tabs, 64×64 portrait slot, 6 rows; typewriter at 40 cps; non-wrapping `>` selection; hidden unavailable responses | TDD §9 "Dialogue box"; Art Bible §9 |
| World | `Npc` (greybox drawn in code, layer 3), `NpcHook` with dialogue, `PresenceCondition`, `Inspectable.consequence`, the Interactor's `&"dialogue"` block; the player's mask 1 and 3 | TDD §4.3, §4.4, §9 |
| Demo content | `demo_yard.dialogue`; Lamplighter and Ferryman in `loc_demo_yard`; the study letter sets `flag_demo_read_letter`; placed by `tools/world/build_demo.gd` | §3; TDD §9 |
| Tests | `tests/m5/`: `state_*`, `dialogue_*` (with `dialogue_lint.gd` and a violations fixture), `ui_dialogue_box_test`, `world_*`; `ui_capture.tscn` for screenshots | TDD §8.4.5, §11 |

### 5.2 Decisions as built, and deviations from §2
- **D1:** adopted, v4.1.0. All eleven criteria pass on the TDD's wording. Criterion 6 ("works on Godot
  4.7.2") has two known issues: (a) editor leak noise on every `--import` and editor shutdown (4 ERROR
  lines, 1 WARNING); (b) the v4.1.0 reference cycle (upstream #1334), worked around by
  `DialogueSession._unlink()`. The stricter wording "imports with no errors" came from the lead's brief,
  not the TDD. Re-spike v4.2.x once it is two weeks old.
- **D1, beyond the plan:** the default runner can call any autoload, so `DialogueSession` installs
  `DialogueManager.validate_member_access` (only the bridge's four methods). The bridge is named `story`
  in dialogue files. `UPDATE_TRANSLATION_TEMPLATES_AUTOMATICALLY=false` keeps the addon from writing to
  `project.godot`. Never use the addon's self-update; its update check is turned off per machine.
- **D2, D3:** as planned. Roadmap M7, M10 and M11 list the moved types.
- **D4:** as planned. **The night's save location is resolved:** `game_state.night` is authoritative and
  TDD §6.2's `checkpoint.night` is dropped. M6 confirms.
- **D5–D13:** as planned.
- **D14 changed:** the consequence applies on **every** use, not once (see the dated note in §2).
- **Physics:** NPC bodies use layer 3 `npc`, and the player's mask is now 1 and 3 (§4 said "as in M4").
- **`PresenceCondition` (A4 finding):** an Interactable whose `collision_layer` was set to 0 and restored
  in the frame the player entered was never seen again by the Interactor. So absence disables
  Interactables (`enabled = false`) and leaves their layer; bodies get layer and mask 0. It hides, never
  frees. Recorded as a gotcha in TDD §4.3.
- **Dialogue conditions don't use `ConditionEvaluator`** (TDD §8.4.3 said the runner would ask it): the
  runner evaluates the bridge queries, which read `GameState` directly. `ConditionEvaluator` serves
  `PresenceCondition`.

### 5.3 Known limitations
- **Addon editor leak noise:** every `--import` and editor shutdown prints 4 ERROR lines and 1 WARNING
  (CLAUDE.md "Commands"). They can hide a real import error from a reader who skims.
- **The v4.1.0 cycle workaround** (`DialogueSession._unlink()`) stays until the upgrade.
- **Stale imports:** after editing a `.dialogue` file, skipping `--import` silently runs the old text;
  `test_imported_dialogue_matches_its_source` catches it. A file with compile errors still imports with
  exit 0.
- **The editor's update check is on by default,** per machine, with no project setting.
- **No evidence cue** for options unlocked by evidence (D10); no evidence exists yet.
- **No player text-speed setting** until M18.
- **The box has no public `close()`,** and nothing closes a conversation from outside. An NPC that
  disappears mid-conversation isn't handled; it doesn't happen in M5.
- **At most four responses** are shown; more is reported and the rest are dropped.
- **Inspectable consequences can't record choices** (D14 as built): one would repeat on every use. A
  content test rejects it; a real need for a once-only discovery would need saved per-object state.
- **Greybox NPCs,** drawn in code, not art. **No NPC portraits:** an empty frame.
- **Placeholder font:** the default font without anti-aliasing, as in M4.
- **No physical-controller test,** deferred to the full-game review as for M4.
- **Quest, recruit and intelligence types are deferred** (D2) to M7, M10 and M11; so are
  `ConsequenceData`'s political fields (D3).
- **`night` is 0 until M9.**

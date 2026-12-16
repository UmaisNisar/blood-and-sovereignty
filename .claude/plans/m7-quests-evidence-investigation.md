# M7: Quests, evidence and investigation

Roadmap M7; GDD §8A (B-1 to B-10), §8.4 (verbs), §9 (Enhanced Senses); TDD §5, §6, §7, §8.2, §8.4; the
quest and dialogue templates; Art Bible §4.3 and §8.3. Authorised by the owner on 2026-11-02 (M6
acceptance message): complete M7 autonomously with the multi-agent workflow, then one consolidated
handoff. Do not commit. Do not start M8.

## 1. Scope (Roadmap M7, as written)
- **Includes:**
  - the `Quests` autoload and `QuestData`;
  - evidence and key items;
  - a minimal journal;
  - Enhanced Senses as an investigation mode (highlights clues);
  - explicit content registries.
- **Branching quests** (GDD §8A; TDD §8.4):
  - quest approaches, a convergence objective, failure and recovery, recorded approaches and outcomes,
    quest path tests and the content lint;
  - moved from M5: the quest status, approach and outcome conditions, and the quest story effects (start,
    complete an objective, record the approach or outcome, fail), with their table tests and bridge methods.
- **From M6:** the `quests` save section is the first real format change: add `Quests` to
  `SaveManager.MANAGERS`, set `SAVE_VERSION` to 2, and write and test the first real migration.
- **Done when:**
  1. A greybox investigation quest works from start to finish: find three clues (one visible only with
     Enhanced Senses), use the evidence in a dialogue to unlock an option, complete the quest, and have
     it survive save and load.
  2. The greybox quest has a design note in the quest-design template.
  3. It offers two approaches that converge on the same objective.
  4. Each approach leaves different state, which a later line reads.
  5. A quest path test runs both approaches.
  6. Real version-1 (M6) saves load after migration with nothing lost.
- **Not in M7:**
  - side quests, optional operations, or any story content beyond the non-canon greybox demo (B-10, Q-56);
  - money (it arrives with the HQ, M9, and money effects stay excluded under Q-53);
  - recruit and political consequences (M10, M11);
  - Blood costs for Senses (Blood arrives in M8);
  - the evidence cue on dialogue responses (GDD §8A.2 "may"; not needed for "Done when").

## 2. Q-20 (inventory scope): resolved here
Q-20 is open in GDD §17 with the proposal "Evidence and key items + money only; no loot or crafting",
needed by M7. The owner's M7 brief authorises settling it if that is consistent with the approved design.

**It is consistent, and every approved document already assumes it:**
- TDD §5.1: `ItemData.kind` is EVIDENCE or KEY.
- TDD §7: "Inventory is only evidence and key items (GDD Q-20)".
- GDD §8.4: Investigate uses evidence items.
- GDD §12: evidence and leverage are political tools, delivered through Adrian, not menus (§1A).
- Q-53: item conditions and effects are approved, waiting only on Q-20; money effects are excluded.
- GDD §12.8: no management drift.

**Decision (lead, 2026-11-02, under the owner's delegation; flagged in the handoff for confirmation, and
confirmed by the owner on 2026-11-02, unchanged):**
- The inventory holds **evidence and key items only**. Each item is held or not held: no quantities,
  loot, crafting, equipment, consumables or item use.
- Items are gained and lost **only through authored story effects** (`GIVE_ITEM`, `TAKE_ITEM`) and read
  by the `ITEM_HELD` condition.
- **Money** stays part of the proposal, as a stored resource. It is built with the HQ (M9); no money
  field, and no money effect (Q-53).
- The player sees items in the journal as words: a name and a short description. There are no icons
  until item art exists, and no numbers.
- `ItemData.leverage_against` (TDD §5.1) waits for the families (M11).

## 3. Decisions (lead, 2026-11-02)
- **D1. Two runtime owners, one entry point.**
  - `Quests` (new autoload, TDD §7 order 3) owns a `QuestBook`: the plain quest state plus the quest rules.
  - `GameState.apply_consequence(id, source)` stays the **only** way content changes story state (M5 D6).
    It applies story effects to its own `StoryState` and quest effects to `Quests.book()`, then applies
    any queued follow-ups (`on_complete`, the recorded approach's consequence, `on_fail`) with a depth
    cap, then checks fail conditions, then sends each manager's `changed` once.
  - No new consequence system: quests reuse `ConsequenceData`, `StoryEffectData` and `ConditionData`.
  - **As built (A7 from the code, 2026-11-02):** the order lives in a new pure class,
    `core/state/consequence_runner.gd` (`ConsequenceRunner.run_consequence` / `run_effects`), which
    `GameState._run` calls; `GameState` compares revisions around it and sends each manager's `changed`
    once (`Quests.notify_changed()`). `apply_effects(effects, source)` labels its effects "effects from
    <source>" in errors.
  - **After the review (W1, fixed, 2026-11-02):** fail passes run once nothing is queued, each with a fresh
    `WorldView`, and repeat whenever a pass failed anything, until one changes nothing (before, the check
    re-ran only after an `on_fail`, with one stale view). The fixed cap of `MAX_ROUNDS` = 8 became
    `ConsequenceRunner.round_limit(book)` = 2 × the quests in the registry + 2: completed and failed are
    final, so no change needs more, and reaching it is reported as a bug in the quest rules.
- **D2. Quest rules:**
  - **Start:** `START_QUEST` starts an inactive quest only if its start conditions hold. Otherwise it is
    logged as a warning and changes nothing.
  - **Objectives:** `COMPLETE_OBJECTIVE` acts on active quests only. A completed objective stays complete.
  - **Completion:** an active quest completes when all its **required** objectives are done:
    - every non-optional objective that belongs to no approach (this always includes the convergence
      objective);
    - plus the non-optional objectives of the **recorded** approach.

    On completion, the recorded approach's `consequence` is applied, then `on_complete`.
  - **Approaches:** `RECORD_APPROACH` may replace an earlier recorded approach while the quest is active:
    the player may switch. Only the final approach's consequence is applied, at completion.
  - **As built (lead, 2026-11-02, after A1's report):** a quest that declares approaches completes only
    once an approach is recorded as well. If the last required objective comes first, the quest waits,
    and `RECORD_APPROACH` then completes it. Otherwise an approach consequence could be skipped silently.
    Quests with no approaches are unchanged.
  - **As built (lead, 2026-11-02):** starting an already-started quest (active, completed or failed) is a
    **silent no-op**, not a warning; debug builds print a line. Inspectables re-apply their consequence on
    every use, so a bundle that starts a quest must be repeatable. Unmet start conditions are still a
    warning.
  - **As built (A7 from the code, 2026-11-02):** `RECORD_OUTCOME` works on any quest that has started
    (active, completed or failed), not only active ones, and a second outcome replaces the first. An
    objective, approach or status rule that is broken is a `push_error` (not a warning) and changes
    nothing.
  - **Failure:** `FAIL_QUEST`, or any `fail_conditions` holding after a consequence, fails an active quest
    and applies `on_fail`. Completed and failed are final.
  - **Recovery** is authored content (GDD §8A.4: "always reachable"): an `on_fail` that starts a follow-up
    quest or unlocks an approach. No reset mechanism. Q-21 (fail-forward) stays open for operations (M9).
  - **Outcomes:** `RECORD_OUTCOME` records one of the quest's declared `outcomes`.
- **D3. New closed-list types, exactly Q-53's** (now unlocked by Q-20 for items):
  - conditions: `ITEM_HELD`, `QUEST_STATUS_IN`, `QUEST_APPROACH_IN`, `QUEST_OUTCOME_IN`;
  - effects: `GIVE_ITEM`, `TAKE_ITEM`, `START_QUEST`, `COMPLETE_OBJECTIVE`, `RECORD_APPROACH`,
    `RECORD_OUTCOME`, `FAIL_QUEST`.

  No objective-done condition: Q-53 didn't approve one. Content reads progress through flags or the
  approach or outcome. Bridge methods: `has_item`, `quest_status_is`, `quest_approach_is`,
  `quest_outcome_is`.
  - **As built (A7 from the code, 2026-11-02):** as planned. `ConditionEvaluator` also gained `any_met`
    (used only by its tests; `QuestRules.should_fail` loops itself). `WorldView.of()` gained two optional
    arguments, `items` and `quests`, after M5's three.
- **D4. References by id.** `on_complete`, `on_fail` and `ApproachData.consequence` are `csq_…` ids
  resolved through the consequence registry, as dialogue does; the TDD's table said `ConsequenceData`.
  The lint checks that they resolve.
- **D5. Saves.**
  - **Version 2** adds the `quests` section:
    `{quest_id: {status, objectives: [ids], approach, outcome}}`, holding only quests that aren't inactive.
  - **Migration `1 → 2`:** adds an empty `quests` section and changes nothing else. A version-1 save
    becomes a version-2 save with every flag, attitude, choice, item, counter, the night, the checkpoint
    and the play time intact.
  - **Validation before anything is applied:** `Quests.validate_save_data()` is called by `SaveManager`
    first. An unknown quest, objective, approach or outcome id, or a bad status, refuses the load with
    nothing changed. Renaming a content id after saves exist needs a migration (TDD §5.2).
  - **Fixtures:** three genuine version-1 saves, written by the unchanged M6 build before any M7 change,
    in `tests/m7/fixtures/m6_genuine_*.json`.
  - **As built (A7 from the code, 2026-11-02):**
    - the check is general, not `Quests`-specific: `core/save/save_sections.gd` asks **every** manager in
      `MANAGERS` that has `validate_save_data(data) -> String` before any section is applied (today only
      `Quests` has one); a refusal, or anything but a `String` back, is `ERR_INVALID_DATA`;
    - **a `quests` key in a version-1 file is replaced, not refused** (lead): version 1 never wrote one
      and ignored it as an unknown key;
    - an `inactive` entry that holds nothing is accepted and loads as nothing; duplicate objective ids are
      refused;
    - M6's test-only `1 → 2` reshaping became a `2 → 3` step chained after the real one
      (`tests/m6/save_migration_test.gd`); the TDD had said the real migration would be tested against a
      file in `tests/m6/fixtures/`, and it is tested against the genuine saves in `tests/m7/fixtures/`.
- **D6. Enhanced Senses** (investigation mode):
  - toggled by a new `senses` action;
  - free for now (Blood arrives in M8);
  - available from the start (the story unlock, Act I night one, is content for M14).
  - **The look is the one approved in M3** (Art Bible §8.3 "as built"): the world desaturates and dims
    toward the Night ramp, and clues get a 1 px crimson rim pulsing Crimson 4 to 5.
  - Ported from the disposable `tests/art_scene/` into game code. `EventBus.senses_changed(active)`.
  - A `SensesReveal` component makes a clue exist (visible and interactable) only while Senses is on.
  - **As built (A7 from the code, 2026-11-02):**
    - a second component, `SensesHighlight` (`world/components/senses_highlight.gd`), rims visible clues;
      `SensesReveal` extends it. The rims are drawn by `SensesRim` (`systems/abilities/senses_rim.gd`) on
      the `EnhancedSenses` node's layer 6, above the shader's layer 5 and below the UI;
    - **a clue's rim and particles hide while a character covers it** (lead): any visible
      `CollisionObject2D` on the `player` or `npc` physics layer, with a 12×32 body over its feet,
      overlapping the clue's drawn pixels;
    - **the M3 warm glint on every interactable without Senses is not ported;** only clues with a Senses
      component are rimmed;
    - `senses` is Q and gamepad Y. It is refused while a menu, a conversation, an inspect notice or a
      transition is up (and in the frame one closed); Senses turns off at once on a location change and,
      fading, when a menu or a conversation opens. A `SensesReveal` clue keeps collision layers alone, so
      it has no solid body.
- **D7. Senses never hold the only way to required information** (Art Bible §4.3; quest template field 6).
  The Senses-only clue belongs to one approach (Investigate); the other approach (Talk) reaches the same
  information through an NPC. That is also what makes the two approaches play differently.
- **D8. Journal:**
  - opened with a new `journal` action, menu id `journal`;
  - pauses the tree like the pause menu; fixed size, words only;
  - lists active, completed and failed quests in registry order: title, summary, objectives done or not,
    optional objectives marked;
  - lists the items held, with their name and description;
  - no numbers, no approach labels.
  - **As built (A7 from the code, 2026-11-02):** `journal` is J, Tab and gamepad Back; `journal`, `cancel` or
    `pause` closes it. The quests are grouped in Active, Completed and Failed sections, each in registry
    order. A fixed 560×288 box: quest list 168×236, details 360×236, 15 px rows, 3 px scroll bars whose
    space is always reserved. Held items the item registry doesn't know are left out.
  - **After the review (W2, fixed, 2026-11-02):** objectives follow `JournalView.shows_objective`: common
    and done ones always; every route's open ones while the quest is active with no approach recorded; only
    the recorded route's once one is; on a completed or failed quest only common, recorded-route and done
    ones. The not-done mark is `[-]` (QA: `[ ]` collapsed in the placeholder font).
- **D9. The debug menu** takes items from the item registry, and gains quest controls (start, complete
  objective, record approach or outcome, fail) through `GameState.apply_effects`, so every outcome is
  reachable from it (template field 17).
  - **As built (A7 from the code, 2026-11-02):** two pages, World (flags, jump, items) and Quests, chosen
    by buttons in the title row; the panel stays 608×328. Held items the registry doesn't know are listed
    as "(unregistered)" and can be removed; the typed-id field appears only with no item registry or an
    empty one. There is no quest reset: the controls obey the quest rules, so completed and failed stay
    final.
- **D10. The demo quest is non-canon greybox content** (D13 of M5): `demo` ids, the M5 characters,
  letter and locations, written in Adrian's voice, establishing nothing.
  - Its design note uses the quest template, in `docs/quests/`. The template proposed creating that
    folder at M12; M7's "Done when" needs it now.
  - It fails and recovers only if that fits naturally; failure and recovery are proven by fixture
    quests in the path tests.
  - **As built (A7 from the code, 2026-11-02):** as planned, `quest_demo_broken_seal` with
    `docs/quests/quest_demo_broken_seal.md` and `dlg_demo_ferryman_letter.md`; no failure path. The design
    note's "logged as a warning" for a repeated start was corrected to the silent no-op after QA and the
    review, and the torn page is described as lying by the desk, not under it.

## 4. Interface contract and ownership
The lead wrote the contracts below; they validate. **Keep the public surface.** If it must change, don't
change it: report why, and the lead changes it. **Never edit a file another stream owns.**

| Contract | Public surface | Owner |
|---|---|---|
| `core/state/condition_data.gd`, `story_effect_data.gd` | the new enum values (D3) | lead (fixed) |
| `core/content/item_data.gd`, `item_registry.gd` | `ItemData` (`id`, `display_name`, `kind`, `description`), `ItemRegistry` (`PATH`, `has`, `find`) | lead (fixed) |
| `systems/quests/quest_data.gd`, `objective_data.gd`, `approach_data.gd`, `quest_registry.gd`, `quest_status.gd` | data and constants as written | lead (fixed) |
| `systems/quests/quest_book.gd` `QuestBook` | the stub's API | A1 |
| `systems/quests/quest_manager.gd` (autoload `Quests`, after `GameState`) | the stub's API | A1 |
| `core/autoload/event_bus.gd` | adds `senses_changed(active)` | lead (fixed) |
| `systems/dialogue/story_bridge.gd` | `METHODS` plus the 4 new methods | A2 |
| `core/autoload/game_state.gd` | adds `apply_effects(effects, source)`; `apply_consequence` and `world_view` gain quests | A2 |

**Files each stream owns:**
- **A1 quests core** (`godot-gdscript-specialist`): `systems/quests/quest_book.gd`, `quest_manager.gd`, any
  new `systems/quests/*` helper (for example `quest_rules.gd`, `quest_state.gd`); `tests/m7/quest_*`.
- **A2 integration** (`godot-specialist`):
  - `core/state/condition_evaluator.gd`, `consequence_applier.gd`, `world_view.gd`, `story_state.gd`;
  - `core/autoload/game_state.gd`;
  - `systems/dialogue/*`;
  - `world/components/presence_condition.gd` (re-check on `Quests.changed` too);
  - the dialogue lint `tests/m5/dialogue_lint.gd` and its M5 tests (extend them to the new methods and ids:
    items, quests, objectives, approaches, outcomes);
  - `tests/m7/integration_*`.
- **A3 save** (`godot-gdscript-specialist`):
  - `core/autoload/save_manager.gd`, `core/save/*`;
  - the M6 `tests/m6/save_*` (update them for version 2);
  - `tests/m7/save_*`, `tests/m7/fixtures/save_*` (the lead's `m6_genuine_*.json` are read-only inputs).
- **A4 Senses, journal and debug** (`ui-programmer`):
  - `systems/abilities/enhanced_senses.gd` and its shader, `world/components/senses_reveal.gd`;
  - `ui/journal/**`, `ui/debug/**`;
  - the `senses` and `journal` actions in `project.godot`'s input map;
  - `tests/m7/ui_*`, `senses_*`, `debug_*`.
  - The lead adds the Senses node and the journal to `main.tscn`.
- **A5 content and world** (`gameplay-programmer`):
  - `docs/quests/quest_demo_*.md` (the design note);
  - `content/quests/**`, `content/items/**`;
  - `content/consequences/consequence_registry.tres`, `content/story/*` (new ids);
  - `content/dialogue/**`;
  - `tools/world/build_demo.gd` and the scenes it regenerates (the clues, one with `SensesReveal`);
  - `tests/m7/content_*` (the quest path tests for both approaches, with real content).
- **Phase 2, after integration:** A6 QA (`qa-tester`): `tests/m7/qa_*`, real-game scenarios, the restart
  test extended to quests, migration in the real game. A7 docs. The independent reviewer.

## 5. Parallel-work rules (owner; the same as M6)
- **Deliberate breakage only in an isolated copy** of the project (`robocopy ... /MIR /XD .godot reports
  .git`; rename the copy's `config/name` so its `user://` is separate; `--import`; break, run and restore
  there). Never in the real tree.
- In the real tree, an agent runs only its own suites until the lead says the tree is integrated. Content
  that doesn't exist yet is coded against the contracts.
- QA starts only after implementation and integration are finished. Fixes go back to the owning agent.
- The lead verifies the final files after every agent has stopped, then runs the validator and the full
  suite independently.
- **Never touch `user://saves/`** (the owner's own saves are there) or any user-data folder other than
  `user://test_saves/<suite>/`, which a test deletes when it is done.

**Shared facts:**
- Statuses: `inactive`, `active`, `completed`, `failed` (`QuestStatus`).
- Verbs: `talk`, `sneak`, `investigate`, `fight` (`QuestData.VERBS`).
- Menu ids: `pause`, `save`, `load`, `debug`, `journal`.
- Input blocks as M6.
- New input actions: `senses`, `journal`.
- Validator: typed declarations, no warnings.

## 6. Record
Written by A7 (documentation) on 2026-11-02, from the code as built. **QA and the independent review were
still running;** the lead fills in their placeholders below.

**Status (2026-11-02): complete, accepted by the owner** on automated evidence: 730/730 tests, both
restart tests, real-game QA with simulated input, mutation testing, the independent review (0 critical,
all 3 warnings fixed) and a clean validator and release ledger. Not committed. Q-20 was decided by the
lead under the owner's M7 delegation and **confirmed by the owner** on 2026-11-02 (§2; GDD §17). Visual,
feel and physical-controller review stay deferred to the full-game review.

**Acceptance (owner, 2026-11-02):**
- Accepted on automated evidence; the owner does not playtest individual milestones. Manual visual
  review, feel and physical-controller testing stay deferred to the full-game review.
- Evidence: 730/730 GdUnit4 tests; validator 251 checked, 0 failed; `check_ledgers --release` valid; both
  restart tests pass; the M4 playthrough's camera numbers identical to M4; 13 real-game scenario tests
  with simulated input (`qa_quest_scenario_test.gd` 9, `qa_migration_scenario_test.gd` 4); mutation
  testing in isolated copies, about 200 deliberate breaks, all caught except one equivalent mutant; the
  independent review, 0 critical and 3 warnings, all fixed.
- **Kept as permanent backward-compatibility evidence:** the genuine M6 save fixtures
  (`tests/m7/fixtures/m6_genuine_*.json`) and the M6-to-M7 migration tests.
- The dialogue addon's update check is now off on this machine (QA's S3 finding below; §6.3).
- Every known limitation in §6.3 stands.

**Lead's integration results:**
- **Integrated full suite:** 708/708.
- **Validator:** 243 checked, 0 failed. **`check_ledgers --release`:** valid.
- **M6 restart test** (`python tests/m6/qa_restart/run_restart_test.py`): passes.
- `tests/m7/` had 22 suites with 211 test functions from A1–A5 at integration, before QA's and the fixes'.

**Final verification (lead, 2026-11-02, after every fix, with no agent running):**
- **GdUnit4:** the full suite passes, **730/730** (`tests/m7/`: 25 suites, 233 test functions).
- **Validator:** 251 checked, 0 failed. **`check_ledgers --release`:** valid. **`--import`:** exit 0, only the
  dialogue addon's 5 known noise lines.
- **Restart tests:** M6 `RESTART_TEST PASS`; **M7** (`python tests/m7/qa_restart/run_restart_test.py`)
  `RESTART_TEST_M7 PASS: save phase exit 0, load phase exit 0`.
- **M4 playthrough:** 2,843 frames; jitter identical to M4 (camera on the px rule 2,843/2,843, 0 shimmer
  frames, figure at its predicted pixel 360/360 in both stretches, 0 blips, 0 frames differing between runs).
- **M3 art scene:** 0 errors. **Captures** (`tests/m7/qa_capture.tscn`, `tests/m7/ui_capture.tscn -- --capture=<dir>`):
  exit 0, `RIM_CHECK` and `PIXEL_CHECK` ok.
- The owner's `user://saves/autosave.json` is untouched; `user://test_saves/` is empty.

**"Done when", item by item:**
1. **A greybox investigation quest from start to finish** (`quest_demo_broken_seal`): three clues (the
   study letter, the street notebook, and the torn page by the study desk that exists only under Enhanced
   Senses); the notebook and the page unlock the Ferryman's evidence response through `has_item`; the
   quest completes at the convergence objective. Automated end to end with the real content in
   `tests/m7/content_quest_investigate_test.gd`. **Surviving save and load:** a save-data round trip of
   the completed state in `content_quest_talk_test.gd`, and every quest status through the real
   `SaveManager` in `save_quests_test.gd`. **In the real game:** QA played Talk and Investigate start to
   finish (`qa_quest_scenario_test.gd`), and the M7 restart test saves the quest mid-way, quits, and loads it
   in a fresh process, then finishes it and checks the later line.
2. **A design note in the quest template:** `docs/quests/quest_demo_broken_seal.md`, with the dialogue note
   `docs/quests/dlg_demo_ferryman_letter.md`.
3. **Two approaches that converge:** `talk` and `investigate`, both ending at `obj_demo_settle` with the
   Ferryman. Neither has conditions; Senses belong to Investigate only (D7).
4. **Different state, read by a later line:** the recorded approach and outcome, the flags and the items
   held differ; `ferryman_after` reads the approach (first line) and the outcome (second line).
5. **A quest path test runs both approaches:** `content_quest_talk_test.gd` and
   `content_quest_investigate_test.gd` with the real content; `quest_path_test.gd` with fixture quests
   (both approaches, a switch midway, failure and recovery).
6. **Real version-1 (M6) saves load after migration with nothing lost:** the three genuine M6 saves in
   `tests/m7/fixtures/m6_genuine_*.json` load through the real `load_slot` (`save_genuine_m6_test.gd`):
   everything in `game_state`, the checkpoint and the play time are restored, every quest is inactive, and
   the next save writes version 2 and keeps the version-1 file as the backup.

**QA (A6, `qa-tester`):** `tests/m7/qa_quest_scenario_test.gd` (9) and `qa_migration_scenario_test.gd`
(4), on the real `main.tscn` with injected keys (`qa_driver_m7.gd`).
- **Proven in the real game:** the start; Talk and Investigate start to finish; the Senses-only page hidden
  and untargetable while Senses is off; the evidence response only while both items are held; all four
  approach × outcome later lines; Senses off on a location change, refused in menus and dialogue, and the
  UI not dimmed (2,560 prompt pixels identical); the journal paused, in order, with no numbers; physical Tab
  opening and closing the journal from free play and after dialogue and menus; the debug quest controls;
  re-reading the letter after completion raises no warning or error and changes nothing.
- **The restart test** (`tests/m7/qa_restart/`): a quest mid-way, saved at the study and quit through the
  menu; a fresh process loads and checks 22 things, then finishes the quest and checks the later line.
- **Migration in the real menu:** the three genuine M6 saves show as READY "Study" rows, load intact and keep
  their bytes; after a save, version 2, with the originals byte-identical as `.bak`. Three hand-placed
  invalid version-2 files show "Damaged — can't be loaded" with `ERR_INVALID_DATA` and nothing changed.
- 12 screenshots in `reports/m7/qa/screens/`. **Mutations:** 14 of 15 caught; the survivor (removing
  `release_focus()` in `DebugMenu.close()`) is equivalent, because `visible = false` already drops focus.
- **Findings:**
  - S3, fixed: the journal listed the untaken route's objectives (also the review's W2);
  - S4, fixed: the torn page was described as "under the desk" while it lies by it;
  - S4, fixed: the "[ ]" mark collapsed in the font; it is now `[-]`;
  - S4, fixed: the design note's "logs a warning" for a repeated start;
  - S4, accepted: a well-formed but refused save is labelled "Damaged" (the M6 wording);
  - S4, accepted: walking up to the torn page covers it, so its rim hides (by design: the body is drawn over
    it);
  - **S3, fixed on 2026-11-02 (lead):** `%APPDATA%\Godot\app_userdata\Blood & Sovereignty\dialogue_manager_user_config.json`
    had `check_for_updates: true`; CLAUDE.md asks for false. It is a per-machine setting outside the
    repository. The lead set it to `false` with the editor closed; only that key changed, and the change
    was verified.
- **Observation:** in the demo, switching approach mid-quest is reachable only through the debug menu,
  because dialogue records the approach at the convergence beat.

**Independent review (`code-reviewer`): 0 critical, 3 warnings, 11 info.** Every warning was fixed, each with
a test shown to fail without the fix (in isolated copies):
- **W1, fail conditions:** they were re-checked only after an `on_fail`, with one stale snapshot.
  `ConsequenceRunner` now runs fail passes with a fresh `WorldView` until one changes nothing (A2; a
  three-quest failure cascade test). **The cap:** the fixed `MAX_ROUNDS` = 8 could only cut legitimate
  chains; it is now `ConsequenceRunner.round_limit(book)` = 2 × the quests in the registry + 2, because
  completed and failed are final, and hitting it is reported as a bug in the quest rules (A2; a 12-quest
  chain test).
- **W2, journal:** it listed the untaken route's objectives. New rule, `JournalView.shows_objective`: common
  and done objectives always; while active with no approach recorded, every route's open objectives (the
  player's options, no route named); once an approach is recorded, only that route's open objectives;
  completed or failed quests show only common, recorded-route and done objectives. Not-done mark `[-]`, done
  `[x]` (A4).
- **W3, `GameState.reset()` didn't reset quests.** Decision (lead): `reset()` now resets `Quests` too, so it
  means a new story state. `load_save_data` clears only `GameState`'s own state, so the load order is safe
  (A2; `tests/m7/integration_reset_test.gd`, both orders).
- **Info fixed:** starting an already-started quest is a silent no-op; inspectable consequences use
  repeatable effects only; the inspectable rule requires all three clue consequences; the design note's
  wording.
- **Info accepted:** `RECORD_APPROACH` doesn't check `available_if` (dialogue conditions are the gate;
  `Quests.available_approaches()` is for UI); a refused current save is deleted on the next save in that
  slot (the M6 rule; reachable only by renaming ids without a migration, which is forbidden); API unused in
  the game (`can_start`, `available_approaches`, `any_met`); the rim's per-frame cost; fail conditions aren't
  re-checked after the debug setters or a load; file sizes (below).

### 6.1 What was built
| Area | As built | Where it is documented |
|---|---|---|
| Autoloads | `EventBus` (+`senses_changed`), `GameState` (`apply_effects`; quest effects through `Quests`), **`Quests`** (new, 3rd), `SaveManager` (`MANAGERS` + `quests`, version 2), `SceneRouter`, `DialogueManager` | TDD §7 |
| Quest core | `systems/quests/`: `QuestData`, `ObjectiveData`, `ApproachData`, `QuestRegistry`, `QuestStatus`, `QuestProgress`, `QuestRules`, `QuestBook`, `QuestSaveSection`, `quest_manager.gd` | TDD §5.1, §5.3, §8.2 |
| Items | `core/content/item_data.gd`, `item_registry.gd`; three demo evidence items in `content/items/` | TDD §5.1, §5.3; GDD §17 Q-20 |
| State rules | `ConditionData` +4 types, `StoryEffectData` +7 types, `ConditionEvaluator`, `ConsequenceApplier`, new `ConsequenceRunner`, `WorldView` (items, quests; `of()` gained `items` and `quests`) | TDD §5.1, §8.4.3 |
| Dialogue | `StoryBridge` with eight methods; the dialogue lint (ids split into `dialogue_lint_ids.gd`); the demo conversation extended with the quest | TDD §8.1 |
| World | `PresenceCondition` re-checks on `Quests.changed`; `SensesHighlight`, `SensesReveal`; the clues placed by `tools/world/build_demo.gd` | TDD §4.3 |
| Saves | Version 2; `SaveMigrations._migrate_1_to_2`; `SaveSections` (every manager's check before any apply); the genuine M6 fixtures | TDD §6 |
| Enhanced Senses | `systems/abilities/enhanced_senses.gd`, its shader (the M3 one, unchanged), `senses_rim.gd`; `Main/EnhancedSenses`; action `senses` (Q, Y) | TDD §9 "Enhanced Senses"; Art Bible §8.3 |
| Journal | `ui/journal/` (`Journal`, `JournalView`); `Main/UI/Journal`; action `journal` (J, Tab, Back) | TDD §9 "Journal"; Art Bible §9 |
| Debug menu | The item registry column (`DebugItems`), the Quests page (`DebugQuestSection`), shared `DebugLists` | TDD §9 "Menus" |
| Content | `quest_demo_broken_seal` (two approaches, two outcomes, three objectives), its consequences, flags and dialogue; design notes in `docs/quests/` | `docs/quests/quest_demo_broken_seal.md` |
| Tests | `tests/m7/`: `quest_*`, `integration_*` (with `integration_reset_test`), `content_*` (path tests and the quest lint), `save_*`, `senses_*`, `ui_*`, `debug_quests_and_items_test`, QA's `qa_*` and `qa_restart/`; fixtures; `ui_capture.tscn`, `qa_capture.tscn`. M5 and M6 suites updated | TDD §8.4.5, §11 |

### 6.2 Decisions as built, and deviations from §3
- **Q-20:** as in §2. Recorded in GDD §17 and §18; confirmed by the owner on 2026-11-02.
- **D1:** as planned, with the order in a new pure `ConsequenceRunner`; after the review, fail passes until
  nothing changes and a round limit derived from the rules (dated notes in §3).
- **`GameState.reset()` resets `Quests` too** (lead, after review W3).
- **D2 changed in two places** (lead): a quest with approaches completes only once an approach is
  recorded; starting an already-started quest is a silent no-op. `RECORD_OUTCOME` also works on completed
  and failed quests (dated notes in §3).
- **D3:** as planned.
- **D4:** as planned.
- **D5:** as planned, with the check generalised to every manager (`SaveSections`) and a stray `quests` key
  in a version-1 file replaced, not refused (dated note in §3).
- **D6:** as planned, plus `SensesHighlight` for visible clues and the rim occlusion rule (lead); the M3
  warm glint is not ported.
- **D7:** as planned.
- **D8:** as planned, with the quests grouped by status; after the review, only the objectives the player
  can still act on are listed (W2), and the not-done mark is `[-]`.
- **D9:** as planned, on two pages.
- **D10:** as planned. The demo has no failure path.
- **New content rule (lead):** an inspectable's consequence may use only repeatable effects (flags,
  attitudes, items, starting a quest), enforced by `tests/m5/lead_inspectable_content_test.gd`.

### 6.3 Known limitations
- **The evidence cue on dialogue responses isn't built** (GDD §8A.2 "may"; not needed for "Done when").
- **Senses has no Blood cost** (M8) **and no story unlock** (M14): it is free and available from the start.
- **The M3 warm glint on every interactable without Senses isn't ported;** only clues with
  `SensesHighlight` (or `SensesReveal`) are rimmed.
- **Rims read the visual once:** a sprite that later changes frame keeps the first frame's rim, and a
  sprite added after the clue's parent was ready gets none. The occlusion check uses one fixed body
  rectangle (12×32) for every character and the clue's bounding box.
- **A Senses-only clue can't have a solid body** (`SensesReveal` leaves collision alone).
- **The journal leaves out held items the registry doesn't know;** the debug menu lists them as
  "(unregistered)". Item ids in effects aren't checked at run time, only by the lint.
- **The demo quest has no failure path;** fixture quests prove failure and recovery.
- **No quest reset** anywhere, the debug menu included: completed and failed are final.
- **`RECORD_APPROACH` doesn't check `available_if`** (review, accepted): dialogue conditions are the gate. In
  the demo, a switch of approach midway is reachable only through the debug menu.
- **Fail conditions aren't re-checked** after the debug menu's direct setters or a load (review, accepted).
- **Unused in the game:** `Quests.can_start`, `Quests.available_approaches`, `ConditionEvaluator.any_met`
  (review, accepted).
- **The rim costs a little every frame** while Senses is on (review, accepted).
- **Walking up to the torn page covers it,** so its rim hides as Adrian reaches it (QA, accepted by design).
- **A well-formed but refused save is labelled "Damaged"** in the load menu (QA, accepted: the M6 wording),
  and is deleted on the next save in that slot (the M6 rule).
- **The dialogue addon's update check is per machine** (outside the repository). It was on on this
  machine (`check_for_updates: true`) and was turned off by the lead on 2026-11-02; every other machine
  still needs it set (CLAUDE.md, TDD §8.1).
- **`SaveEnvelope`'s header comment** still shows `"save_version": 1` and only `game_state` (a code
  comment; the TDD has the version-2 shape).
- **Scripts over the 300-line guideline** (review, accepted): `game_state.gd` (350), `save_manager.gd`
  (about 359), `debug_menu.gd` (322), `journal.gd` (307), `build_demo.gd` (744).
- **Deferred to the full-game review:** visual, feel and physical-controller review. Senses use the
  M3-approved look with no new art; the journal is greybox presentation with the placeholder font.

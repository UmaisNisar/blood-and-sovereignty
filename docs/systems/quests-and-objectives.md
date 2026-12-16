# Quests and objectives
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code; M14 §4G F4 leads).
Sources: [GDD §8A.3](../GAME_DESIGN_DOCUMENT.md#8a3-three-levels-of-branching), [§8A.4](../GAME_DESIGN_DOCUMENT.md#8a4-branch-converge-remember),
[§8.4 mission types](../GAME_DESIGN_DOCUMENT.md#84-mission-types); [TDD §8.2](../TECHNICAL_DESIGN_DOCUMENT.md#82-quests-proposed),
[§8.4.1–8.4.3](../TECHNICAL_DESIGN_DOCUMENT.md#841-data-model); `docs/templates/QUEST_DESIGN_TEMPLATE.md`;
`docs/quests/quest_slice_factors_books.md`, `quest_demo_broken_seal.md`; Q-21 (fail forward); M14 plan E2, E5,
§4C G9–G10.
Decisions: Q-ids in the [decision register](../decisions/README.md).

## Purpose
Authored quests that branch by approach and converge, recording what differs as state, and tell the player what
to do next without a permanent on-screen objective.

## Player-facing behaviour (as implemented now)
- **Quests** start, complete or fail only through authored story effects (in dialogue, inspectables, operations).
  Completed and failed are final; recovery is authored content, never a reset.
- **Objectives** are completed only by explicit effects; optional ones never block completion. A quest with
  approaches completes when every required objective is done **and** an approach is recorded; the recorded
  approach's objectives are required too. Outcomes record how it ended.
- **No persistent objective on screen** (G9): when the next step really changes, a "New objective" notice shows at
  the top right for a time scaled to its length, then fades. It is deferred during menus, conversations, inspect
  notices and fights, never repeats a line already announced, and a load doesn't announce. A New Game announces its
  first objective once.
- **The next step** is the first open required objective of the active main-story quest (else the first open
  optional one); at dusk, planning tonight's operation comes first; with the work done and the clock running,
  "Return to the HQ and rest before first light".
- **Leads in the journal** (M14 §4G): the ledger lists missions first, then leads under "Leads", "Leads followed" and
  "Leads gone cold"; a lead's page shows a status word, its next step, what Adrian heard, why it matters, where to
  look, what he has found and, once closed, how it ended. Nothing about a lead shows before it starts. The ledger ends
  with the quay's mood ("On the quay", from the district's wariness) when it isn't calm. Each lead objective names its
  map place (`ObjectiveData.map_place`), which the map reads ([map.md](map.md)).
- **The journal's Objectives page** shows the chosen quest as a case sheet: status, progress marks, the next step,
  main and optional objectives told apart, purpose, and tonight's operation; and every case by status
  ([journal-and-documents.md](journal-and-documents.md)).
- **The map** rings the place of the first open objective it points to ([map.md](map.md)).
- **In the game now:**
  - *The Factor's Books* (`quest_slice_factors_books`, the slice): hear Hanne; read the contact's letter
    (optional); free the captives; find the real ledger; hear Ida (optional); deal with the Factor (the
    convergence). Approaches `sneak` and `fight`; outcomes `blackmail`, `frame`, `eliminate`.
  - **Leads** (M14 §4G, F4; `[PROPOSED]`): *The grey cart* (`quest_lead_grey_cart`; outcomes `watched`, `broken`),
    *The watchman's coin* (`quest_lead_watch_coin`; `leverage`, `exposed`), *The boat with no name*
    (`quest_lead_nameless_boat`, nights 2+; `exposed`, `cut_loose`). Kind `lead`, not main story, no approaches: each
    completes when its decision objective is done, in the bundle that records its outcome
    ([investigation-and-evidence.md](investigation-and-evidence.md)).
  - *The Broken Seal* (`quest_demo_broken_seal`, demo, non-canon): approaches `talk` and `investigate`; outcomes
    `word_given`, `warned_off`.

## Rules and constraints
- Quest state changes only through story effects applied by `GameState.apply_consequence` (TDD §8.4.2).
- Main-story quests need a convergence objective and an unconditional approach (the content lint).
- Approach verbs: talk, sneak, investigate, fight (GDD §8.4; `QuestData.VERBS`).
- Fail forward: failures produce authored consequences, not dead ends (Q-21).
- Words only; no numbers (GDD §1A; `guidance_steps.gd`).
- Deterministic: authored order in, authored order out (`quest_rules.gd`).
- Ids are stable once saves exist (TDD §5.2).

## Implementation
- Autoload `Quests` (`systems/quests/quest_manager.gd`), `quest_book.gd` (`QuestBook`), `quest_rules.gd`
  (`QuestRules`, pure), `quest_status.gd`, `quest_progress.gd`, `quest_save_section.gd` (the `quests` save section).
- Leads (M14 §4G): `QuestData.kind` (`STORY`, `LEAD`), `is_lead()`, `lead_heard`, `lead_why`, `lead_where`,
  `outcome_words`; `ObjectiveData.map_place`; `ui/journal/journal_lead_view.gd`. Night events' presence:
  `systems/quests/night_event_presence.gd` ([exploration-and-the-town.md](exploration-and-the-town.md)).
- Data: `quest_data.gd`, `objective_data.gd`, `approach_data.gd`, `quest_registry.gd`; content in
  `content/quests/`.
- Effects and conditions: `core/state/story_effect_data.gd` (START_QUEST, COMPLETE_OBJECTIVE, RECORD_APPROACH,
  RECORD_OUTCOME, FAIL_QUEST), `condition_data.gd`, `consequence_applier.gd`, `world_view.gd`.
- Next step and notice: `systems/guidance/guidance_steps.gd`, `guidance_director.gd`, `ui/hud/objective_tracker.gd`
  (draws nothing; sends the notice), `ui/notice/guidance_card.gd`.
- Signals: `Quests.changed`.

## Dependencies and interactions
[dialogue-and-conversation-state.md](dialogue-and-conversation-state.md) (`quest_*_is` conditions),
[investigation-and-evidence.md](investigation-and-evidence.md), [operations.md](operations.md) (tonight's
operation), [night-cycle-and-dawn-report.md](night-cycle-and-dawn-report.md), [save-and-load.md](save-and-load.md),
[ui-and-hud.md](ui-and-hud.md) (notices).

## Status
- Quest system, rules, save section: **Verified** in M7 (owner accepted 2026-11-02; RM M7, 730/730 tests).
- The slice quest: Verified in M13 (RM M13 "built and verified"); M14 content changes (Hanne's objective, G7) are
  Implemented.
- The fading objective notice (G9–G10): Implemented; the review's New Game fix has a test with its mutant killed
  (M14 plan §5); **Verified** (M14 plan §5, addendum 3 final QA recorded 2026-11-11: the 12 acceptance points in `qa3_*`, full regression 2,202 cases).

- Leads (M14 §4G, F4): **Implemented**; `tests/m14/fun_explore_leads_test.gd`. Not verified by QA; not owner accepted.

## Known limitations
- `GuidanceSteps.active_quest` falls back to any active quest when no main-story one is active, so once the slice's
  quest is done an open lead becomes the HUD's next step (M14 §4G F4 report: a decision for the lead).
- The quay door is not gated: the player can leave the HQ without planning (ISS-020); the empty board doesn't point to Hanne (ISS-021).
- GDD §8 still describes a one-line objective tracker at the top of the screen (audit A C9, S19; ISS-092).
- A version-6 save gets `obj_slice_hear_hanne` marked done by the 6→7 migration, proven on made-up data only
  (ISS-012).

## Tests
- `tests/m7/quest_book_test.gd`, `quest_manager_test.gd`, `quest_path_test.gd`, `quest_save_test.gd`,
  `content_quest_*_test.gd` (lint, talk, investigate, edges), `qa_quest_scenario_test.gd`.
- `tests/m13/` slice QA suites; `tests/m14/screens_notice_test.gd`, `lead_guidance_steps_test.gd`,
  `guide_journal_test.gd`, `qa_opening_test.gd`, `story_motive_test.gd`, `lead_migration_hanne_test.gd`,
  `fun_explore_leads_test.gd` (§4G).

## Planned or proposed
- Act I–III quests, key-figure approaches and personal quests (GDD §13, §7A.2): M15–M17. Not built.

## History
- M7: quests, objectives, approaches, the journal list. M13: the slice quest. M14: a one-line tracker (E2), then no
  persistent objective (addendum 3, G9); Hanne's briefing became the first objective (G7).

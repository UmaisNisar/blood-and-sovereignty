# Investigation and evidence
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code; M14 §4G F4 leads).
Sources: [GDD §2 pillars](../GAME_DESIGN_DOCUMENT.md#2-core-pillars), [§6 Adrian Vale](../GAME_DESIGN_DOCUMENT.md#6-adrian-vale-protagonist)
(the journalist), [§8.4](../GAME_DESIGN_DOCUMENT.md#84-mission-types), [§8A.4](../GAME_DESIGN_DOCUMENT.md#8a4-branch-converge-remember),
[§12.4.8](../GAME_DESIGN_DOCUMENT.md#1248-what-the-player-sees-intelligence-assessments-q-51); [TDD §8.4.2](../TECHNICAL_DESIGN_DOCUMENT.md#842-where-state-lives);
`docs/quests/quest_slice_factors_books.md`, `slice_world_hooks.md`; Q-20 (amended, M14 addendum 3), Q-51; M7 plan;
M14 plan E3, E12.
Decisions: Q-ids in the [decision register](../decisions/README.md).

## Purpose
Adrian the journalist finds things out: clues in the world, evidence he keeps, and what he learns opens dialogue
choices and quest approaches. There is no separate deduction mechanic; investigation is built from Senses,
inspectables, items, flags and conditions.

## Player-facing behaviour (as implemented now)
- **Looking:** `interact` on an inspectable shows its text in an inspect notice, or opens a document on the document
  page. Using it may apply a consequence: set a flag, give an item, complete an objective.
- **Seeing more:** [Enhanced Senses](enhanced-senses.md) rims evidence in crimson and key objects in Candle 5, shows
  blood trails and drag marks, reveals clues that exist only under Senses, and adds short gated lines.
- **Keeping evidence:** evidence and key items go to the journal's Pocket with what each is, why it matters and where
  it was found; documents go to Notes ([pocket-items.md](pocket-items.md), [journal-and-documents.md](journal-and-documents.md)).
- **Using what he knows:** dialogue responses and quest approaches appear only when their conditions hold (an item
  held, a flag set, a quest state). Hidden, not greyed.
- **In the slice:** the tally slip by the Sable gate (six people "written down like cargo"); the drag marks from
  the gate to the canal hatch (visible, and stronger under Senses), which find the hatch; the Factor's shelved fair
  copies against the true ledger under his pay desk ("use Senses, or ask the clerk"); a page copied from the ledger;
  Clara's casebook page pinned inside it; the contact's letter at the HQ desk.
- **Leads** (M14 §4G, F4; owner brief OB-2026-11-11 gameplay fun §5; all `[PROPOSED]`): a rumour Adrian hears or a
  thing he notices becomes a lead (a quest of kind `lead`), which the journal keeps apart from missions with what he
  heard, why it matters, where to look and what would move it on. Each is worked through witnesses, places, a
  document or object, and Senses, and ends with a decision whose result comes at dawn through existing political
  effects. A decision is offered only once the steps that reveal it are done.
  - *The grey cart* (night 1+): Sable's cart in the guarded yard (look; under Senses, chalk on its axle, a cross per
    trip and a bell, sensed by a mark); its runs on the warehouse loading bay's tally board; the freed dockhands at the
    Anchor's door (they heard bells before the sacks came off). Confirmed, then **watched** (reliable intelligence on
    Sable) or **broken** (Sable's resources disrupted for two nights).
  - *The watchman's coin* (night 1+): listening at the Anchor's lit window (Draven's watchman paid by a Sable man);
    under Senses, a pewter Sable tag in the watch box's roster box (`item_lead_watch_tag`, evidence); Sable's wages
    book in the warehouse counting room's cabinet ("The box, east quay. A tag a week."). Then
    **leverage** (keep it: intelligence on Draven, Architect +1) or **exposed** (hang it for his sergeant: Sable's
    intelligence disrupted for three nights).
  - *The boat with no name* (nights 2+): the boat moored off the Sable gate (look; under Senses, rings never used,
    sensed by a mark); the freed dockhands (the boat they were promised), or Bram's count of the quay's boats (F5's
    `flag_contact_bram_counts`). Disproved, it is Sable's snare: **exposed**
    (the quay laughs at it: Sable's influence disrupted, Architect +1) or **cut loose** (Sable's resources disrupted,
    Ghost +1; the boat is gone from the quay).
  - Starts: each lead's own first look or witness; the boat lead also from F5's dawn rumour `rm_slice_nameless_boat`
    (its consequence `csq_lead_boat_tip`, start only).
- **In the demo** (non-canon): *The Broken Seal* has a `talk` and an `investigate` approach (a letter, a notebook, a
  torn page).

## Rules and constraints
- Disclosure: nothing tells Adrian what he hasn't learned; Senses lines and the map are gated by conditions, and
  political knowledge is read only as intelligence tiers, in words (Q-51).
- Items: binary possession, gained and lost only through authored effects (Q-20); M14 added the DOCUMENT kind
  (Q-20 amended by owner instruction, addendum 3).
- Discoveries are story state (flags, items), applied through `GameState.apply_consequence`; an inspectable
  reapplies on every use, idempotently (M5 plan D14).
- Evidence differs by approach; quests converge (GDD §8A.4).

## Implementation
- `world/components/inspectable.gd` (`lines`, `consequence`, the document path), `interactable.gd` (`used_when`
  verb change, for example "Read again").
- Senses: `world/components/senses_highlight.gd` (CLUE, KEY), `senses_reveal.gd`, `senses_trail.gd`,
  `senses_note.gd`; `systems/abilities/enhanced_senses.gd`.
- State: `core/state/story_state.gd` (flags, items, counters), `condition_data.gd` (ITEM_HELD, FLAG_SET, …),
  `consequence_runner.gd`, `consequence_applier.gd`; autoload `GameState`.
- Leads (M14 §4G): `content/quests/quest_lead_*.tres` (QuestData kind `lead`, `lead_heard`, `lead_why`, `lead_where`,
  `outcome_words`), `content/consequences/csq_lead_*.tres`, `content/dialogue/slice_leads.dialogue`, placed by
  `tools/world/layers/investigation_layer.gd` (NpcHooks; the Senses-only ones under SensesReveal); the journal's lead
  page `ui/journal/journal_lead_view.gd`. Flags: `flag_lead_<id>_<step or outcome>`.
- Content: `content/items/item_slice_*.tres`, `content/consequences/`, `content/story/flag_registry.tres`;
  placement in `tools/world/build_slice_docks.gd`, `build_slice_warehouse.gd`, `build_demo.gd`; strings in
  `tools/world/slice_texts.gd`.
- UI: `ui/notice/inspect_notice.gd`, `ui/document/document_reader.gd`.

## Dependencies and interactions
[enhanced-senses.md](enhanced-senses.md), [pocket-items.md](pocket-items.md), [journal-and-documents.md](journal-and-documents.md),
[quests-and-objectives.md](quests-and-objectives.md), [dialogue-and-conversation-state.md](dialogue-and-conversation-state.md),
[family-simulation.md](family-simulation.md) (intelligence tiers), [map.md](map.md).

## Status
- Inspectables, items, conditions, Senses clues and the demo investigate approach: **Verified** in M7 (owner
  accepted 2026-11-02; RM M7).
- Slice evidence: Verified in M13 (RM M13). `purpose` and `found_at`, documents, Senses kinds, trails and notes
  (M14): Implemented; QA pass 2 recorded (M14 plan §5); the addendum 3
  changes are **Verified** (M14 plan §5, addendum 3 final QA recorded 2026-11-11: the 12 acceptance points in `qa3_*`, full regression 2,202 cases).

- Leads (M14 §4G, F4): **Implemented**; `tests/m14/fun_explore_leads_test.gd` (8 cases), `fun_explore_events_test.gd`
  (the leads' world pieces); mutation-checked. Not verified by QA or in the real game yet; not owner accepted.

## Known limitations
- Senses marks (QA S2, F1's components): the cart's chalk and the boat's rings are SensesSuspicious marks whose
  `sensed_consequence` completes the step; boots to the cart (footprints, while the cart lead is open), the roster box's
  tag (suspicious, once the watchman is heard), the forced canal hatch (once found), the yard's and the hold's threat,
  the way the captives left, two details, and a lead mark on each warehouse step and the boat while its lead is open.
  The tag itself stays a SensesReveal hook (a hidden thing to take). `fun_senses_mark_lint_test`: 13 marks, 0 problems.
- No dedicated investigation design section exists in the GDD (audit A M11; the coverage map rates it "Plan + slice
  Cur").
- Inspect notice pages are cut off beyond about three short lines (`inspectable.gd`).

## Tests
- `tests/m5/world_inspectable_test.gd`, `lead_inspectable_content_test.gd`; `tests/m7/content_quest_investigate_test.gd`,
  `integration_conditions_test.gd`, `senses_*_test.gd`.
- `tests/m14/qa_documents_test.gd`, `senses_note_lint_test.gd`, `senses_world_test.gd`, `qa3_senses_docs_test.gd`,
  `qa_warehouse_test.gd`, `story_motive_test.gd`,
  `fun_explore_leads_test.gd` (§4G).

## Planned or proposed
- Eavesdropping and hidden passages through Senses, and investigation missions in Acts I–III (GDD §8.4, §9
  proposed). Not built.

## History
- M5: inspectables setting flags (the stand-in for discoveries). M7: items (Q-20), quests, Senses clues. M13: the
  slice's evidence. M14: documents, item purpose, Senses kinds, trails and lines.

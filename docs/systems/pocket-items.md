# Pocket items
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §17 resolved](../GAME_DESIGN_DOCUMENT.md#resolved-questions) Q-20 (amended by owner instruction, M14 addendum 3,
2026-11-08: the DOCUMENT kind); [GDD §8](../GAME_DESIGN_DOCUMENT.md#8-gameplay-loops) (M14 journal text);
[TDD §5.1](../TECHNICAL_DESIGN_DOCUMENT.md#51-authored-content-custom-resources), [§5.2 ids](../TECHNICAL_DESIGN_DOCUMENT.md#52-ids),
["Journal"](../TECHNICAL_DESIGN_DOCUMENT.md#journal); `docs/quests/slice_world_hooks.md`; M7 plan; M14 plan E3, §4B F7, §4C G5.
Decisions: Q-ids in the [decision register](../decisions/README.md).

## Purpose
What Adrian carries: evidence and keys that open dialogue and quest paths, and documents he can reread. Not an
inventory game.

## Player-facing behaviour (as implemented now)
- **Gaining an item** happens only through the story: reading, searching, a conversation, an operation. A notice at
  the top right names it and why it matters, for a reading time scaled to its length; it waits while a menu,
  conversation or fight is up, and `dismiss_notice` (X; gamepad RB) clears it.
- **Three kinds:**
  - **Evidence:** proof Adrian has found (the tally slip, the Factor's true ledger).
  - **Key:** something that opens a way. No key item exists in the current content.
  - **Document:** a text he has read (the contact's letter, his notebook, the copied ledger page, Clara's casebook
    page). Documents live in the journal's Notes, not the Pocket ([journal-and-documents.md](journal-and-documents.md)).
- **The Pocket** (the journal's third tab) lists every held evidence and key item in story order, each with an inked
  icon by kind; the chosen one's label gives what it is, why it matters and where it was found.
- Items are held or not: no quantities, loot, crafting, equipment, consumables or using items on things.
- Items change what Adrian can say and do: dialogue responses and quest approaches can require an item.
- **In the content now:** slice evidence `item_slice_tally_slip`, `item_slice_ledger`; slice documents
  `item_slice_contact_note`, `item_slice_notebook`, `item_slice_ledger_entry`, `item_slice_casebook_page`; demo
  evidence `item_demo_letter`, `item_demo_notebook`, `item_demo_torn_page` (non-canon).

## Rules and constraints
- Evidence and key items only, binary possession, gained and lost only through GIVE_ITEM and TAKE_ITEM, read by
  ITEM_HELD (Q-20). The DOCUMENT kind amends Q-20 (owner instruction, addendum 3; KB plan §6).
- The `Kind` enum is stored as numbers: append only, never reorder (`item_data.gd`).
- Ids `item_…` are stable once saves exist (TDD §5.2). Authored resources are never mutated at runtime (TDD §5.4).

## Implementation
- `core/content/item_data.gd` (`ItemData`: `id`, `display_name`, `kind` EVIDENCE/KEY/DOCUMENT, `description`,
  `purpose`, `body`, `found_at`), `core/content/item_registry.gd`; `content/items/` (`item_registry.tres`).
- Possession: `core/state/story_state.gd` (items), autoload `GameState` (`has_item`), effects GIVE_ITEM / TAKE_ITEM
  (`core/state/story_effect_data.gd`), condition ITEM_HELD; bridge `story.has_item`.
- UI: `ui/journal/journal_items_view.gd` (Pocket and Notes), `journal_icon.gd`; the notice card
  `ui/notice/guidance_card.gd` (`pickup_toast.tscn`) pushed by `systems/guidance/guidance_director.gd`.
- Debug: the debug menu's quests-and-items page (`ui/debug/`).

## Dependencies and interactions
[investigation-and-evidence.md](investigation-and-evidence.md), [journal-and-documents.md](journal-and-documents.md),
[dialogue-and-conversation-state.md](dialogue-and-conversation-state.md), [quests-and-objectives.md](quests-and-objectives.md),
[save-and-load.md](save-and-load.md) (items save with the story), [ui-and-hud.md](ui-and-hud.md) (notices).

## Status
- Items, conditions and effects: **Verified** in M7 (owner accepted 2026-11-02; RM M7).
- `purpose`, `found_at`, `body`, the DOCUMENT kind, the Pocket register (M14 E3, addendum 2): Implemented; QA pass 2
  recorded (M14 plan §5).
- The timed, deferrable, dismissable notice (addendum 3, G10): **Verified** (M14 plan §5, addendum 3 final QA recorded 2026-11-11: the 12 acceptance points in `qa3_*`, full regression 2,202 cases).

## Known limitations
- GDD §17's Q-20 row still reads "Evidence and key items only" with no amendment text yet (ISS-091; D1 owns the fix).
- The KEY kind is unused by content.

## Tests
- `tests/m7/debug_quests_and_items_test.gd`, `integration_effects_test.gd`, `state_*` suites in `tests/m5/`.
- `tests/m14/journal_tabs_test.gd`, `journal_notes_test.gd`, `qa_documents_test.gd`, `screens_notice_test.gd`,
  `ui_hints_test.gd`.

## Planned or proposed
- Nothing beyond Q-20 is planned; any wider inventory would need an owner decision.

## History
- M7: evidence and key items (Q-20). M14: why it matters and where found (E3), documents and Notes, the notebook
  Pocket (G5), the fading notice (G10).

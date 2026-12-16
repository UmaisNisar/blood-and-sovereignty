# Journal and documents
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §8](../GAME_DESIGN_DOCUMENT.md#8-gameplay-loops) (M14 journal text, partly stale), [GDD §18](../GAME_DESIGN_DOCUMENT.md#18-decision-log)
(addendum 3: "a notebook journal and one document reader"); [TDD §9 "Journal"](../TECHNICAL_DESIGN_DOCUMENT.md#journal),
["The UX redesign (M14)"](../TECHNICAL_DESIGN_DOCUMENT.md#the-ux-redesign-m14); [AB §9](../ART_BIBLE.md#9-ui-visual-direction),
[AB §11.4](../ART_BIBLE.md#114-as-built-m14-the-redesigns-art); Q-20, Q-51; M14 plan E2–E3, §4B F7, F10, §4C G5.
Decisions: Q-ids in the [decision register](../decisions/README.md); [ADR-0020](../decisions/ADR-0020-three-abilities-all-free.md).

## Purpose
Adrian's own field notebook: everything he must remember (cases, documents, evidence, his abilities, the map) in
one place, and one way to read a document whether found in the world or reopened later.

## Player-facing behaviour (as implemented now)
- **Open** with `journal` (J or Tab; gamepad Back) when nothing else holds the player (no menu, conversation,
  inspect notice or transition). It pauses the game. `journal`, `cancel` or `pause` closes it; in a reading pane
  `cancel` steps back first.
- **The notebook:** a leather-bound notebook lying open, 600×320, centred, never resizing; aged paper, ink by role,
  sparse red-ink marks; five paper tabs along the top (left and right choose; a subtle page turn); the key line on
  the cover. Long text scrolls inside its page.
- **Objectives:** the chosen case written out (status, progress, next step, main and optional objectives, purpose,
  tonight's operation) on the left page; every case by status on the right ([quests-and-objectives.md](quests-and-objectives.md)).
- **Notes:** an index of every document Adrian has read, new ones ringed in red ink; choosing one pins it on the
  document page on the right, with no "Read" step. `interact` turns its pages when it has more than one. A note
  counts as read after 1 s on show or once a page is turned.
- **Pocket:** the register of evidence and keys, with icons and the chosen one's label ([pocket-items.md](pocket-items.md)).
- **Abilities:** one entry per ability (Blood Veil and Enhanced Senses on the left page, Feeding on the right): icon,
  name, key or button for the device in use, what it does, its cooldown, and what Adrian will find on closing the
  journal (Ready, Recovering, Needs a target …). No costs.
- **Map:** hosts the map of Gravenholm ([map.md](map.md)); `interact` hands it the arrows until `cancel`.
- **Reading in the world** (G5): using a document object opens its real text on the same paper page over a dimmed
  world. `interact` turns to the next page and on the last puts it down; the arrows turn pages either way;
  `cancel`, `pause` or `journal` put it down. The key line names only what a key does now ("Next page", "Put down").
  It pauses the game. Reading it in the world marks it read in Notes. The object's verb becomes "Read again" once the
  document is held.
- Words only: no numbers about families or politics.

## Rules and constraints
- One document presentation for the world and Notes (G5); the HQ desk letter is a recorded exception (it is read
  through dialogue; M14 plan §5).
- No nested menus and no "Read" prompt when there is nothing new (G5).
- Read marks are story flags `flag_read_<item_id>`, set only when registered (no new save section).
- Fixed size, text wraps or scrolls and never clips, keyboard and gamepad on every screen (F10).
- Disclosure (Q-51).

## Implementation
- `ui/journal/journal.gd` (menu id `journal`), `journal.tscn`, `journal_layout.gd` (a spread per tab),
  `journal_view.gd` (Objectives), `journal_items_view.gd` (Notes and Pocket), `journal_page_host.gd` (hosts the
  ability page and the map), `notebook_frame.gd`, `journal_icon.gd`, `journal_note_reading.gd`, `journal_sources.gd`.
- `ui/hud/ability_page.gd` (the Abilities section).
- `ui/document/document_reader.gd` (menu id `document`, group for Inspectables), `document_page.gd`, `paper_art.gd`,
  `paper_ink.gd`.
- `world/components/inspectable.gd` (document path), `interactable.gd` (`used_when`).
- Art: drawn in code (`ui/document/paper_art.gd`, `ui/journal/notebook_frame.gd`, `journal_icon.gd`); no image files
  under `assets/ui/` for the journal.
- Signals: `EventBus.menu_opened`, `menu_closed`; `Quests.changed`, `GameState.changed`.

## Dependencies and interactions
[quests-and-objectives.md](quests-and-objectives.md), [pocket-items.md](pocket-items.md), [map.md](map.md),
[blood-veil.md](blood-veil.md), [enhanced-senses.md](enhanced-senses.md), [blood-feeding.md](blood-feeding.md)
(AbilityStatus), [ui-and-hud.md](ui-and-hud.md), [audio.md](audio.md) (UiSounds).

## Status
- The M7 journal (quests, items): **Verified** in M7 (RM M7).
- Five-tab journal, read marks, ability cards (addendum 2): Implemented; QA pass 2 recorded (M14 plan §5).
- The notebook and the document reader (addendum 3, G5): **Verified** (M14 plan §5, addendum 3 final QA recorded 2026-11-11: the 12 acceptance points in `qa3_*`, full regression 2,202 cases).

## Known limitations
- `journal.gd` (525 lines), `journal_view.gd` and `ability_page.gd` are over the 300-line aim (ISS-034).
- An addendum-2-era save has no read flags: every note shows as new (accepted; ISS-037).
- The HQ desk letter is read through dialogue, not the document page (accepted; ISS-038).
- GDD §8 (journal "five tabs" with Blood costs and the "Blood too low" hint) predates addendum 3 (audit A S19; ISS-092).

## Tests
- `tests/m7/ui_journal_test.gd`.
- `tests/m14/journal_tabs_test.gd`, `journal_notes_test.gd`, `journal_abilities_test.gd`, `notebook_journal_test.gd`,
  `notebook_document_test.gd`, `notebook_map_test.gd`, `lead_world_read_marks_test.gd`, `qa_documents_test.gd`,
  `qa2_journal_map_test.gd`, `ui_overflow_test.gd`, `abilitybar_page_test.gd`.

## Planned or proposed
- Recruit, relationship and family pages for the full game: not designed beyond the existing HQ screens.

## History
- M7: a journal of quests and items. M14 E2–E3: five tabs, Notes and Pocket. Addendum 2: per-tab layouts. Addendum 3:
  the notebook and the single document reader.

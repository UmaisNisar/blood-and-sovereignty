# Enhanced Senses
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §9](../GAME_DESIGN_DOCUMENT.md#9-combat-direction) (ability rows, M14 blocks); [GDD §2 pillars](../GAME_DESIGN_DOCUMENT.md#2-core-pillars);
[TDD §9 "Enhanced Senses"](../TECHNICAL_DESIGN_DOCUMENT.md#enhanced-senses), ["The UX redesign (M14)"](../TECHNICAL_DESIGN_DOCUMENT.md#the-ux-redesign-m14);
[AB §8.3](../ART_BIBLE.md#83-effects-and-post-processing) (the approved M3 look); Q-51 (disclosure); M14 plan E12, §4B F2,
§4C G4.
Decisions: Q-ids in the [decision register](../decisions/README.md); [ADR-0020](../decisions/ADR-0020-three-abilities-all-free.md), [ADR-0021](../decisions/ADR-0021-remove-combat-blood-meter.md).

## Purpose
Adrian's investigation mode. It shows clues, trails, hidden ways and nearby enemies, and adds short sensed lines,
serving investigation, stealth and combat.

## Player-facing behaviour (as implemented now)
- **Toggle** with `senses` (Q; gamepad Y) while Adrian is free (no conversation, inspect notice, menu or
  transition). No cost, no drain, no time limit: it stays on until toggled off.
- **Activation:** a ripple spreads from Adrian's feet; the world dims and cools toward the Night ramp (the approved
  M3 look), fading in and out over 0.25 s. The UI is never dimmed.
- **Stays on** through location changes (it fades back after the transition). A menu or conversation only
  suspends the look, which returns when it closes. It turns off only on the player's toggle, Adrian's death or a
  load. An inspect notice neither suspends nor toggles it.
- **What it shows:**
  - evidence clues get a 1 px crimson rim and a few crimson particles;
  - interactables that matter to the story (a quest object, a document, the ledger drawer, the Factor) get a
    Candle 5 rim and no particles;
  - important characters are outlined live;
  - clues that exist only under Senses (hidden entrances, the canal hatch before it is found) appear and become
    usable; once found through the story they stay found;
  - blood drops and drag marks along authored trails;
  - enemies within 128 px are outlined through walls in their stance colour (fading over the last 16 px);
  - short gated lines about a character or object ("Fear on his breath.") when Adrian is close.
- A rim or mark is never drawn over a character's body.
  - (M14 §4G F1) **investigation marks**, one component per kind, each gated by conditions and by nearness:
    footprints, disturbances (scuffs, forced latches, dropped items), suspicious objects, nearby threats, environmental
    details with a line, and marks that bear on an active lead ("For content layers" below). None is placed in the
    built locations by F1; F4 places them.
- In combat, a wind-up, the opening after a strike (§4G F1) and a staggered enemy also get the crimson rim. Nothing required depends on Senses: the
  wind-up has its own visible tell.
- Sounds on and off (`sfx_senses_on`, `sfx_senses_off`).

- **Reach (M14 §4G F1, QA S4):** Senses is local. Clue rims (`SensesHighlight`, `SensesReveal`), Senses-only clues and
  trail marks show only within 128 px of Adrian's feet (`EnhancedSenses.clue_reach`, the enemy outlines' radius;
  `reach` per component, 0 = no limit), measured from what the clue shows. A Senses-only clue stays until he is 12 px
  past its reach. A trail draws only its marks within reach, so it starts from the near end and unrolls as he follows
  it. Once found (`stays_found`), a clue shows wherever he is. Character outlines and combat tells are not limited.
  Before, they showed anywhere on screen: the quay's drag trail and the gold rim of the canal hatch read from about
  350 px. No range had been set for them (M7 and M14 E12 give none).

## Rules and constraints
- Free and indefinite (owner, addendum 2 F2; addendum 3 G3 removed the Blood meter).
- A sensed line never tells Adrian what he hasn't learned: gate it with conditions (Q-51; the lint).
- Deterministic: trails are laid in a fixed pattern, no randomness (project rule).
- Clue rims are drawn on CanvasLayer 6 (above the dimmed world, below the UI); the dimming shader is layer 5
  ([TDD §9 "Enhanced Senses"](../TECHNICAL_DESIGN_DOCUMENT.md#enhanced-senses)).

## Implementation
- `systems/abilities/enhanced_senses.gd` (`EnhancedSenses`, one node in `core/main/main.tscn`, group
  `enhanced_senses`), `enhanced_senses.gdshader`, `senses_pulse.gd`, `senses_rim.gd` (kinds), `senses_figures.gd`
  (enemy outlines), `senses_silhouette.gd` and its shader.
- World components: `world/components/senses_highlight.gd` (CLUE or KEY), `senses_reveal.gd` (Senses-only clues),
  `senses_trail.gd`, `senses_note.gd`; (§4G F1) `senses_mark.gd` (`SensesMark`, the base) and `senses_footprints.gd`,
  `senses_disturbance.gd`, `senses_suspicious.gd`, `senses_threat.gd`, `senses_detail.gd`, `senses_lead.gd`.
- Signals: `EventBus.senses_changed`; listens to `player_died`, `player_respawned`, `SaveManager.load_finished`.
- Content: the notes and trails are placed by `tools/world/build_slice_docks.gd`, `build_slice_warehouse.gd`; text in
  `tools/world/slice_texts.gd`.
- Audio ids: `SENSES_ON`, `SENSES_OFF`.

## For content layers (M14 §4G F1; the investigation marks)
Status: **Implemented** (2026-11-11, F1); verified by `tests/m14/fun_senses_marks_test.gd` and the hidden-run capture
`tests/m14/fun_senses_capture.tscn` (demo placements only). F4 places them in the world (`tools/world/layers/investigation_layer.gd`).

One component per kind, each a `Node2D` you add as a **child of what it marks** (or on its own at a spot), all built on
`SensesMark` (`world/components/senses_mark.gd`). Shared exports and rules:

| Export | Meaning |
|---|---|
| `conditions: Array[ConditionData]` | All must hold (the closed list, GameState's world view; re-checked on `GameState.changed` and `Quests.changed`). Gate **everything that depends on a discovery** (Q-51) |
| `radius` (96 px) | Adrian's feet within this of the node, or nothing shows. 0 = no limit (avoid: Senses is local, so a mark never reveals a place from afar) |
| `senses_line`, `line_radius` (40) | Optional line above the mark, SensesNote style: short (at most 48 characters), **no digits** |
| `sense_radius` (40), `sensed_flag`, `sensed_consequence` | The first frame it shows within `sense_radius`: signal `sensed`, and `sensed_consequence` (`csq_…`, which should set the registered `sensed_flag`) applied **once** ever. The hook for "sensing this advances a lead" |

Shown only while Senses is on, the node is visible in the tree (a `PresenceCondition` can hide it), the conditions hold
and Adrian is near. Drawn on the Senses rim layer, whole palette pixels, never over a character, fading with Senses.
Deterministic. Senses itself is unchanged (toggle, zero cost, behaviour).

| Kind (script) | Exports | Shows |
|---|---|---|
| **Footprints** (`senses_footprints.gd`, `SensesFootprints`) | `points` (the walk, node space, in walking order), `stride` (7 px), `fading` | Alternating prints with a toe pointing the way walked; newest Bone 2, older Bone 1, the oldest third Stone 4 when `fading` |
| **Disturbance** (`senses_disturbance.gd`, `SensesDisturbance`) | `style`: `SCUFF` (+ `along`), `FORCED`, `DROPPED` | Scrape streaks; a jagged pry scratch + the parent rimmed pale (DISTURBANCE); a dropped item (the parent) rimmed pale with a blinking glint |
| **Suspicious object** (`senses_suspicious.gd`, `SensesSuspicious`) | `glyph_lift` (26) | The parent rimmed amber (SUSPICIOUS) and a pixel "?" above it |
| **Nearby threat** (`senses_threat.gd`, `SensesThreat`) | `extent` (ellipse half-sizes, 12×6) | A creeping dashed crimson ring on the ground and a small "!" (the place; enemies are already outlined) |
| **Environmental detail** (`senses_detail.gd`, `SensesDetail`) | `air`: `COLD`, `WARM`, `SCENT`; **`senses_line` required** | Wisps rising from the spot (Night 7, Candle 4, Bone 1) under its line |
| **Advances a lead** (`senses_lead.gd`, `SensesLead`) | `lead_quest` (required), `pip_lift` (28) | Only while `lead_quest` is **active**, on top of `conditions`: the parent rimmed Bone 3→Crimson 5 (LEAD) and a diamond pip. No quest named: never shows |

Placement notes:
- Put the node at the object's base (its origin is the anchor for the glyph, pip and line).
- Rims read the parent's `Prop`s and `Sprite2D`s once, when the mark first shows (as `SensesHighlight`).
- New rim kinds in `SensesRim.Kind` (appended): `SUSPICIOUS`, `DISTURBANCE`, `LEAD`. `SensesHighlight.kind` can use them
  too, but a `SensesHighlight` has no conditions: use the marks for anything gated.
- Blood traces stay `SensesTrail` (drops, drag marks); hidden ways stay `SensesReveal`.
- The lint `tests/m14/fun_senses_mark_lint_test.gd` checks every mark in the built locations: lines short and
  digit-free, conditions valid, a `SensesLead` names a registered quest, a `SensesDetail` has a line, `sensed_flag`
  registered and paired with its consequence.

## Dependencies and interactions
[investigation-and-evidence.md](investigation-and-evidence.md), [stealth.md](stealth.md),
[enemies-and-perception.md](enemies-and-perception.md), [exploration-and-the-town.md](exploration-and-the-town.md)
(PresenceCondition and SensesReveal both gate visibility), [ui-and-hud.md](ui-and-hud.md) (ability bar).

## Status
- The M7 investigation mode (dimming, rims, reveals): **Verified** in M7 (owner accepted 2026-11-02; RM M7, 730/730
  tests) and M8 combat tells (RM M8).
- Free and indefinite (addendum 2), enemy outlines, kinds, trails and notes (E12): Implemented; QA pass 2 recorded
  29/29 M14 `qa_*` (M14 plan §5).
- Persistence through menus and doors, and the activation ripple (addendum 3 G4): **Verified** (M14 plan §5, addendum 3 final QA recorded 2026-11-11: the 12 acceptance points in `qa3_*`, full regression 2,202 cases);
  `ability3_senses_test`, `qa3_senses_docs`.

- The investigation marks (§4G F1): **Implemented** 2026-11-11 (F1): `fun_senses_marks_test` 4/4,
  `fun_senses_mark_lint_test` 3/3 (0 marks placed when it ran); demo capture `tests/m14/fun_senses_capture.tscn` (off,
  on before the lead, on with the lead active and the gate open, close to the detail). Not owner accepted.

## Known limitations
- The Senses contrast is thin in places (M3 future work; ISS-066).
- The GDD §9 M14 table still says Senses ends with "dialogue, a menu, a location change" (superseded by the G4 lead
  decision; listed in the D2 intake).

## Tests
- `tests/m7/senses_enhanced_test.gd`, `senses_highlight_test.gd`, `senses_reveal_test.gd`.
- `tests/m14/ability3_senses_test.gd` (G4 persistence, ripple), `senses_enemies_status_test.gd`,
  `senses_note_test.gd`, `senses_note_lint_test.gd` (every note: a line, no digit, length, valid conditions),
  `senses_world_test.gd`, `qa3_senses_docs_test.gd`, (§4G F1) `fun_senses_marks_test.gd`, `fun_senses_mark_lint_test.gd`,
  `fun_senses_reach_test.gd` (QA S4: reveal, rim and trail reach).

## Planned or proposed
- Eavesdropping targets and weak points (GDD §9 proposed ability table). Not built.
- How and when Adrian gains Senses in the full game stays open (M15–M17).

## History
- M7: the investigation mode, free. M8: 1 Blood per second, combat tells. M14 addendum 2: free again, no drain.
  Addendum 3: persists through menus and doors; the activation ripple.

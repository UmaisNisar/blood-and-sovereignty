# Slice world hooks: the ids each world node needs (M13)
Authority: design note for this quest or conversation (GDD §8A). The built content in `content/` is the truth about what exists; the Narrative Bible wins on canon. Status: proposal (`[PROPOSED]` content awaiting the owner's review). Last reviewed: 2026-11-11 (header only, D4).

For agent W (world). Written by agent C (content) from `quest_slice_factors_books.md` "World nodes" and the three
dialogue notes. Every id below is (or will be, in this same change) registered by C; nothing here is a new type.
`[PROPOSED]` like the rest of the slice. Paths are `res://`.

Conventions:
- **Dialogue files:** `content/dialogue/slice_hq.dialogue`, `content/dialogue/slice_docks.dialogue`,
  `content/dialogue/slice_warehouse.dialogue`. An `NpcHook`/`Npc` sets `dialogue` to the file and
  `dialogue_start` to the title below.
- **Conditions** are `ConditionData` (all must hold, as `PresenceCondition` does). Shorthand:
  `FLAG x` = `FLAG_SET x`; `NOT FLAG x` = the same with `negate = true`; `HELD x` = `ITEM_HELD x`;
  `RECRUIT recruit_slice_ida IN [...]` = `RECRUIT_STATE_IN`.
- **Inspectable lines** are one notice page per entry. They use input-action tokens (`{interact}`, `{attack}`, …:
  an InputMap action's name in braces, filled by `InputGlyphs.fill_action_tokens`, agent E). The action names are
  the project's: `interact`, `attack`, `dash` (Blood Veil since M14), `senses`, `feed`, `blood_bolt`, `journal`, `pause`,
  `move_up`/`move_down`/`move_left`/`move_right`, and since plan 4A `blood_frenzy` and `predatory_grasp`. `shadow_step` is
  removed in M14 (plan E1): never use it.
- An Inspectable's consequence repeats on every use; the ones listed here are repeat-safe
  (`tests/m5/lead_inspectable_content_test.gd`).

## Flags W gates on

| Flag | Set by | Meaning |
|---|---|---|
| `flag_slice_active` | `csq_slice_new_game` (New Game's opening consequence) | The slice is being played. The demo never sets it. |
| `flag_slice_work_pending` | `csq_slice_new_game`; **cleared** by `csq_slice_captives_freed` and by every dawn marker (`csq_slice_dawn_marker`, `csq_slice_night_partial`) | The night's work is not done yet. **For the HQ bed:** `NOT FLAG flag_slice_work_pending` keeps the bed in the demo (never set) and hides it in the slice until the captives are out or a dawn has passed (H3: "can't sleep the slice away"). Added because `PresenceCondition` is AND-only, so "demo, or slice with the work done" needs one flag. |
| `flag_slice_found_hatch` | drag marks (Inspectable), Hanne | The canal hatch door is usable. |
| `flag_slice_keeper_west_down`, `flag_slice_keeper_east_down` | the two keepers | Both down: the grate opens. |
| `flag_slice_captives_freed` | Bram's conversation | The hold is empty; Bram is on the quay. |
| `flag_slice_ida_told` | Ida | The pay desk opens without Senses. |
| `flag_slice_ida_left` | Ida (turned away) | Ida is gone from the hold. |
| `flag_slice_factor_deceived` | Factor (the frame lie) | The Factor has left by the back stair. |
| `flag_slice_factor_dead` | Factor (eliminate), or the removal assignment | The office shows the aftermath. |
| `flag_slice_dawn_passed` | every `op_slice_warehouse` outcome, every slice Sable event, and a calm fallback event when nothing else set it | The end note and Clara's page appear at the HQ. |

## HQ (`loc_demo_hq`)

| Node | Component | Settings | PresenceCondition |
|---|---|---|---|
| The contact's packet (desk) | `NpcHook`, verb `"Read"` | `character_id = char_slice_contact`, `slice_hq.dialogue`, start `contact_packet` | `FLAG flag_slice_active` |
| Adrian's notebook (desk) | `Inspectable`, verb `"Read"` | lines: `Texts.NOTEBOOK_LINES`; **M14: consequence `csq_slice_notebook_read`** (gives the `DOCUMENT` `item_slice_notebook`, so it stays in Notes; repeat-safe) | `FLAG flag_slice_active` |
| Ida by the stove | `Npc` | `char_slice_ida`, `slice_hq.dialogue`, start `ida_dusk` | `RECRUIT recruit_slice_ida IN [candidate, recruited, active]` |
| The end note (desk, where the packet lay) | `Inspectable`, verb `"Read"` | lines: **End note** below; no consequence | `FLAG flag_slice_dawn_passed` |
| Clara's page (prop beside the note) | prop, optionally an `Inspectable`, verb `"Read"` | lines: **Clara's page** below; no consequence | `FLAG flag_slice_dawn_passed`, `HELD item_slice_casebook_page` |
| Door to the quay | `Door` | to `loc_slice_docks` / `from_hq`; this side's spawn `from_quay` | `FLAG flag_slice_active` (your call) |
| HQ bed | `HqBed` | – | `NOT FLAG flag_slice_work_pending` |
| Demo recruit NPC, yard door, other demo-only pieces | – | – | `NOT FLAG flag_slice_active` |

The board (`OperationsBoardStation`) needs nothing: `op_slice_warehouse` requires `flag_slice_active`, and every demo
operation and assignment requires `NOT FLAG flag_slice_active`.

## Lowtown quay (`loc_slice_docks`)

| Node | Component | Settings | PresenceCondition |
|---|---|---|---|
| Hanne at her lamp | `Npc` | `char_slice_hanne`, `slice_docks.dialogue`, start `hanne` (it becomes the reunion once the captives are free) | none (always) |
| Bram at Hanne's lamp | `Npc` | `char_slice_bram`, `slice_docks.dialogue`, start `reunion` | `FLAG flag_slice_captives_freed` |
| The tally slip (by the Sable gate) | `Inspectable`, verb `"Pick up"` | lines: **Tally slip** below; consequence `csq_slice_tally_slip` | `NOT HELD item_slice_tally_slip` (optional) |
| Drag marks (quay rim to the canal) | `Inspectable` under `SensesReveal`, verb `"Look"` | lines: **Drag marks** below; consequence `csq_slice_found_hatch` | none |
| Draven's watch box | `NpcHook`, verb `"Search"` | `character_id = char_adrian`, `slice_docks.dialogue`, start `watch_box` | none |
| Seamen's mission bench | `SavePoint` | spawn `rest` | none |
| Door to the HQ | `Door` | to `loc_demo_hq` / `from_quay`; this side's spawn `from_hq` | none |
| Warehouse front door | `Door` | to `loc_slice_warehouse` / `front`; this side's spawn `warehouse_front` | none |
| Canal hatch | `Door` | to `loc_slice_warehouse` / `hatch`; this side's spawn `warehouse_hatch` | `FLAG flag_slice_found_hatch` |
| Sable quay guard A (`QuayGuard`, guard archetype) | `Guard` | **M14:** `feed_consequence = csq_slice_quay_guard_a_fed`, `defeat_consequence = csq_slice_quay_guard_a_fought`, `absent_when_flag = flag_slice_quay_guard_a_down` | none |
| Sable quay guard B (`QuayGuard2`, guard archetype) | `Guard` | **M14:** `feed_consequence = csq_slice_quay_guard_b_fed`, `defeat_consequence = csq_slice_quay_guard_b_fought`, `absent_when_flag = flag_slice_quay_guard_b_down` | none |

**Enemies stay down (M14, anti-farming, `Enemy.absent_when_flag`):** each quay guard has its own flag, set by its feed
consequence (no moral tag, Q-59; no fight) and by its defeat consequence (which also sets `flag_slice_quay_fight`, so the
fight is still recorded only on a combat death, D4). The keepers already set their own flag on both feed and defeat.
`csq_slice_quay_guard_fought` stays registered (the M13 content driver uses it) but no world node needs it once W switches
the guards to the per-guard bundles.

## The warehouse (`loc_slice_warehouse`)

| Node | Component | Settings | PresenceCondition |
|---|---|---|---|
| Hold keeper, west (brawler archetype) | enemy | `feed_consequence` and `defeat_consequence` both `csq_slice_keeper_west_down`; **M14:** `absent_when_flag = flag_slice_keeper_west_down` | none |
| Hold keeper, east (brawler archetype) | enemy | `feed_consequence` and `defeat_consequence` both `csq_slice_keeper_east_down`; **M14:** `absent_when_flag = flag_slice_keeper_east_down` | none |
| The grate | `NpcHook`, verb `"Open"` | `character_id = char_slice_bram`, `slice_warehouse.dialogue`, start `hold` | `FLAG flag_slice_keeper_west_down`, `FLAG flag_slice_keeper_east_down`, `NOT FLAG flag_slice_captives_freed` |
| Bram in the hold (behind the grate) | `Npc` (or a prop) | if an `Npc`: `char_slice_bram`, `slice_warehouse.dialogue`, start `hold` | `NOT FLAG flag_slice_captives_freed` |
| The five other captives | non-talking NPCs / props | – | `NOT FLAG flag_slice_captives_freed` |
| Ida in the corner | `Npc` | `char_slice_ida`, `slice_warehouse.dialogue`, start `ida` (before the captives are out she says one line and waits) | `RECRUIT recruit_slice_ida IN [unknown, met]`, `NOT FLAG flag_slice_ida_left` |
| Fair-copy ledgers (counting-room shelves) | `Inspectable`, verb `"Read"` | lines: **Decoy ledgers** below; no consequence | none |
| Pay desk, Senses route | `NpcHook` under `SensesReveal`, verb `"Search"` | `character_id = char_adrian`, `slice_warehouse.dialogue`, start `pay_desk` | none |
| Pay desk, Ida's tip | `NpcHook`, verb `"Search"` | the same | `FLAG flag_slice_ida_told` |
| The Factor (office) | `Npc` | `char_slice_factor`, `slice_warehouse.dialogue`, start `factor` (it goes to `factor_after` once blackmailed) | `NOT FLAG flag_slice_factor_dead`, `NOT FLAG flag_slice_factor_deceived`; **M14: his exit is shown, see "The Factor after his conversation"** |
| Office aftermath (chair on its side, spilled ink) | props + `Inspectable`, verb `"Look"` | lines: **Aftermath** below; no consequence | `FLAG flag_slice_factor_dead` |
| Front door | `Door` | to `loc_slice_docks` / `warehouse_front`; this side's spawn `front` | none |
| Canal hatch (inside) | `Door` | to `loc_slice_docks` / `warehouse_hatch`; this side's spawn `hatch` | none |

## Inspectable lines

Since M14 the text lives in `tools/world/slice_texts.gd` (agent W extracted it; agent C owns the words): `NOTEBOOK_LINES`,
`END_NOTE_LINES`, `TAVERN_LINES`, `NOTICES_LINES`, `TALLY_SLIP_LINES`, `DRAG_MARKS_LINES`, `LEDGERS_LINES`,
`AFTERMATH_LINES`. That file is the source; this document no longer repeats the lines. Clara's page prop at the HQ
reads `item_slice_casebook_page`'s `body` (or its own two lines, if W keeps them in `slice_texts.gd`). The end card's
lines are `content/story/new_game.tres` (`end_title`, `end_lines`).

## Documents, carried things and "Read again" (M14, plan E3 and E7; R12, R13)

Readable papers are `DOCUMENT` items (the journal's Notes: full `body`); things Adrian carries as proof or leverage are
`EVIDENCE` (the Pocket: what it is, why it matters, where it was found). Every one has `purpose` and `found_at`.

| Item | Kind | Given by | Where it is in the world |
|---|---|---|---|
| The quay contact's letter, `item_slice_contact_note` | DOCUMENT | `csq_slice_intel_read` (the packet's first read) | The packet on the HQ desk (re-reading plays a short version) |
| Adrian's notebook, `item_slice_notebook` (new; every page in one body) | DOCUMENT | `csq_slice_notebook_read` (new; the notebook Inspectable's consequence) | The notebook on the HQ desk |
| The tally slip, `item_slice_tally_slip` | EVIDENCE | `csq_slice_tally_slip` | By the Sable gate (the pick-up hides it) |
| The Factor's true ledger, `item_slice_ledger` | EVIDENCE | `csq_slice_ledger_found` | The pay desk (taken again by the frame) |
| A page copied from the ledger, `item_slice_ledger_entry` (new) | DOCUMENT | `csq_slice_ledger_found` (with the ledger) | Nowhere: Adrian's copy, so the entry stays readable after the frame takes the book |
| Clara's casebook page, `item_slice_casebook_page` | DOCUMENT | `csq_slice_ledger_found` | The pay desk; the prop on the HQ desk after the dawn |

The notebook's `body` holds `{action}` tokens; the journal fills them (`JournalItemsView.build_details`).

## Hint zones (M14, plan E4)

`content/hints/` holds 19 hints (`hint_registry.tres`). The ZONE hints need a `HintZone` (agent W) with `hint_id` set:

| `hint_id` | Place it | Its own conditions (the director checks them) |
|---|---|---|
| `hint_move` | HQ, around the `rest` spawn (first thing the player stands in) | slice active |
| `hint_board` | HQ, in front of the operations board | slice active |
| `hint_senses` | Quay, a few steps from the HQ door, before the drag marks | slice active |
| `hint_hatch` | Quay, by the canal hatch | slice active, `flag_slice_found_hatch` |
| `hint_grasp` | Quay, the edge of the gate yard (the quay guards are light: Grasp pulls them all the way) | slice active, captives not freed |
| `hint_hold` (Blood Frenzy) | Warehouse, the way into the hold from the aisles and from the hatch (two keepers: the hard fight) | slice active, captives not freed |
| `hint_grate` | Warehouse, in front of the grate | slice active, both keeper flags, captives not freed |
| `hint_ledger` | Warehouse, the counting-room doorway | slice active, `item_slice_casebook_page` not held |
| `hint_factor` | Warehouse, the office doorway | slice active, Factor neither dead nor deceived |
| `hint_sleep` | HQ, around the `from_quay` spawn | slice active, `flag_slice_work_pending` not set, `flag_slice_dawn_passed` not set |

The EVENT hints use `GuidanceDirector.EVENTS` (agent G): `document_gained` (`hint_journal`), `item_gained`
(`hint_first_item`), `guard_seen` (`hint_guard_seen`), `takedown_opportunity` (`hint_takedown`), `engaged` (`hint_combat`),
`enemy_staggered` (`hint_staggered`), `enemy_wind_up` (`hint_blood_bolt`: Bolt breaks it, or Veil goes through it),
`enemy_grasped` (`hint_grasped`: feed now), `blood_below_cost` (`hint_blood_low`: feeding brings Blood back). First light has
no hint: the HUD's first-light notice already says it. Every hint's seen flag (`flag_hint_<id>`) and every
`flag_visited_<location_id>` is registered in `content/story/flag_registry.tres`.

**One hint per ability (plan 4A):** feeding `hint_takedown`, `hint_staggered`, `hint_grasped`; Blood Veil and Blood Bolt
`hint_blood_bolt` (at the wind-up); Enhanced Senses `hint_senses`; Blood Frenzy `hint_hold` (the hold's zone, before the hard
fight); Predatory Grasp `hint_grasp`. **W: `hint_blood_bolt` is an EVENT hint now; remove the warehouse's `HintBloodBolt`
zone** (the hint lint rejects a zone naming a non-zone hint).

## Senses notes (plan 4A/E12; B3's `SensesNote`)

The source is `tools/world/slice_texts.gd`, `SENSES_NOTES`: per note its location, target node, text (at most 48
characters, no digits) and conditions. W places one `SensesNote` child per entry (radius 40, offset (0, -40)), in the
table's order, because the first note on a target whose conditions hold is the one shown. Summary:

| Location / target | Line | Gate |
|---|---|---|
| docks / `Hanne` | Her heart is quiet now. Someone came home. | `flag_slice_captives_freed` |
| docks / `Hanne` | Her pulse jumps each time she looks east. | none |
| docks / `QuayGuard`, `QuayGuard2` | Bored and cold. He never looks at the water. | none |
| docks / `WatchBox` | Cold for hours. Nobody has sat in here tonight. | none |
| docks / `CanalHatch` | Wet rungs, scuffed bright. Someone uses this. | none |
| warehouse / `Pen` | Seven heartbeats. One keeps apart from the rest. | captives not freed |
| warehouse / `Bram` | The steadiest heart in here. They watch him. | captives not freed |
| warehouse / `Ida` | Ink worn deep into her fingers. A clerk's hands. | none |
| warehouse / `InspectLedgers` | Not a thumbprint on them. Nobody reads these. | none |
| warehouse / `PayDesk` | One drawer is shallower than it should be. | `item_slice_casebook_page` not held |
| warehouse / `Factor` | Still no heartbeat. His pen hasn't moved. | outcome `blackmail` |
| warehouse / `Factor` | No heartbeat. Only the scratch of his pen. | none |

No line names anyone Adrian hasn't heard named ("Someone came home", not Bram).

## The Factor after his conversation (M14, R10; for agent W)

**Cause of the "vanish" (found by agent C):**
1. The Factor's `Npc` carries a `PresenceCondition` with `NOT FLAG flag_slice_factor_dead` and `NOT FLAG
   flag_slice_factor_deceived` (`tools/world/build_slice_warehouse.gd`, the office). `PresenceCondition.refresh()` runs on
   every `GameState.changed` and hides its parent at once (`world/components/presence_condition.gd`). The frame lie
   (`csq_slice_factor_deceived`) and the kill (`csq_slice_eliminate`) set those flags inside the conversation, so he blinked
   out of existence as the box closed, with nothing on screen to say why.
2. In the M13 text, the first two responses ("You can't afford me", the tally slip) led to the decision with no way out.
   Without the ledger the only response there was "No figure, Factor", so a player who only wanted to talk was forced into
   killing him and he vanished. **Fixed in the dialogue (C):** the decision now always offers "Not tonight.", which goes to
   `factor_leave` (he stays at his desk: "As you like. I'll be here. I always am.").

Blackmail sets neither flag (`csq_slice_blackmail`: outcome, objective, attitude only), so he already stays at his desk.
Walking away sets nothing either.

**What W wires (content is done):**

| Path | Flag | On screen (this visit) | On a later load |
|---|---|---|---|
| Blackmail | none | He stays at his desk. Talking again plays `factor_after`. | Same |
| Walk away (`factor_leave`) | none | He stays at his desk. | Same |
| Frame lie | `flag_slice_factor_deceived` (applied **after** his last line and Adrian's next-step line, so the box is closing) | After the box closes he turns, walks to the office's **back stair** (add one: a stair head or door in the office wall away from the counting-room doorway), and fades out there (about half a second). Only then is he hidden. His collision is off while he walks so he never blocks Adrian. | Absent, no animation |
| Eliminate | `flag_slice_factor_dead` (applied after his last line) | Input held; the screen fades to black (about 0.6 s); while black the Factor is hidden and the aftermath props show; fade back in; then play `slice_warehouse.dialogue`, title **`factor_aftermath`** (Adrian: "It's done. He never once raised his voice." / "Sable will come looking by morning. Home now. First light won't wait."). | Aftermath present, Factor absent, no fade, no lines |
| Removal assignment (dawn) | `flag_slice_factor_dead` via `csq_slice_removal_by_contacts` | Off screen at dawn: no fade, no lines | Aftermath present |

Suggested shape: drop the `deceived` condition from his `PresenceCondition` and give him a small leave component that reacts to
the flag only while the warehouse is the current location and the dialogue has ended; for eliminate, a director that reacts
to `flag_slice_factor_dead` being set during the visit. A save can't be made inside the warehouse, so "this visit" vs "a
later load" is simply whether the flag changed while the location was loaded.

## Operations and the board (for reference)
- `op_slice_warehouse` (T2, location `loc_slice_docks`, requires `flag_slice_active`): its start consequence starts
  the quest; success = the quest completed; partial = `flag_slice_captives_freed`.
- `op_slice_factor_squeeze`, `op_slice_factor_removal` (T5): appear after a dawn with the captives free and no
  outcome recorded.

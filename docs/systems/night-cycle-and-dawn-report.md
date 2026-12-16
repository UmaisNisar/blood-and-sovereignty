# Night cycle and dawn report
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §8.2](../GAME_DESIGN_DOCUMENT.md#82-the-night-cycle-proposed),
[TDD §8.3](../TECHNICAL_DESIGN_DOCUMENT.md#83-operations-and-the-night-cycle-proposed),
[M9 plan](../../.claude/plans/m9-night-cycle-and-hq.md) D2–D8, D11, D12, D16; [M13 plan](../../.claude/plans/m13-vertical-slice.md) H2;
[M14 plan §4C](../../.claude/plans/m14-ux-redesign.md) G12; Q-09, Q-18, Q-21, Q-51
([GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions)).

## Purpose
The rhythm of play: dusk at the HQ (plan), night in Gravenholm (act), dawn back at the HQ (resolve, report, autosave).

## Player-facing behaviour (as implemented now)
- **Phases:** dusk → night → dawn → next dusk. A save holds dusk or night, never dawn.
- **The night clock** starts when Adrian leaves the HQ at dusk: 960 counted seconds; **first light** when 120 remain
  (a HUD notice and a cue). The HUD shows the phase word and the night left as a thin bar, never a number.
- The clock is **held** while the tree is paused, a dialogue or menu is open, an inspect notice is up, the router is
  transitioning, or Adrian is dead.
- At zero away from the HQ, a **forced retreat** takes Adrian home with partial results; never damage, death or a
  game over (Q-09, Q-21). At the HQ, dawn starts in place.
- **The dawn report** (fixed 440×300 box, scrolls inside): the night; "Important" (failed autosave, harm rise);
  tonight's operations and results; Blame and consequences; The families; Rumours; Your people; The HQ (money and
  reserve as signed numbers, notoriety in words; the reserve only when in play, [HQ](headquarters.md)); Next.
  Sections without lines are left out. `interact`, `cancel` or `pause` closes it at dusk.
- After dawn the game **autosaves** (slot 0) once the next dusk has begun.

### As built (M14 §4G, F5): the town and the informants at dawn
Built under [M14 plan §4G](../../.claude/plans/m14-ux-redesign.md#4g-gameplay-fun-and-engagement-owner-2026-11-11). Two sections join the report when they have lines: **The town** (after "The families": how the
districts changed, `DawnReport.town_lines`) and **Your informants** (after "Rumours": their reports and shelter lines).
An informant's warning or exposure goes under **Important**. The dawn's order gains step 6a (the informants, after the
political dawn and before the roster's dawn), and the districts are chosen last inside `Factions.run_dawn`. Nights 2+
are the slice's free-play continuation: the informants, the town and the contacts keep changing there.
M14 QA (S2): dawn clears the plan **before** dusk begins, so the guidance tracker never announces last night's operation as tonight's (`tests/m14/fun_city_dusk_plan_test.gd`). The M9 and M10 restart harnesses read the report through the QA driver's `dawn_lines()` (the result word has its own line since addendum 3).

## Rules and constraints
- **No calendar:** only the night number; no dates, times or weekdays (Q-18).
- **No randomness** in dawn results (Q-21); political lines are words, never numbers (Q-51).
- `NIGHT_SECONDS` 960 and `FIRST_LIGHT_SECONDS` 120 are a `[PROPOSED]` tuning (M13 H2) reviewed at M14; loads clamp
  the clock, so changing them needs no migration.
- The HQ is `NightCycle.HQ_LOCATION` (`loc_demo_hq`), spawn `HQ_SPAWN` (`rest`).

## Implementation
- Autoload `NightCycle`: `systems/operations/night_cycle.gd` (phase, clock, plan, records, `run_dawn`, forced
  retreat with up to 3 trips); save section `night_cycle` (`night_cycle_section.gd`; since version 4, assignee
  since version 5).
- Pure classes: `night_clock.gd`, `night_phase.gd`, `dawn_resolution.gd`, `operation_resolver.gd`;
  `dawn_processor.gd` (dawn's order: assignment, playable operation, then `Factions.run_dawn`, then the roster's dawn;
  then the autosave); `dawn_report.gd` (plain data, not saved).
- UI: `ui/hq/dawn_report.gd`; HUD night row in `ui/hud/hud.gd`; debug Night page `ui/debug/debug_night_section.gd`.
- Audio: `AudioWorldCues` plays the night start, first light and forced retreat; the `AudioDirector` plays the dawn
  piece while the report is open ([audio](audio.md)).

## Dependencies and interactions
- Uses `Headquarters`, `Roster`, `Factions`, `GameState`, `SaveManager` (autosave) and `SceneRouter` (retreat). Holds
  follow `EventBus` (`menu_opened`, `dialogue_started`, `player_died` and others).

## Status
- Implemented M9; Owner accepted 2026-11-02 (1,208 cases; 28/28 mutants; [M9 plan §6](../../.claude/plans/m9-night-cycle-and-hq.md)).
- M13 960/120 tuning: Implemented; M13 implementation owner accepted 2026-11-04. M14 G12 narrative report:
  Verified ([M14 record, 2026-11-11](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11): addendum 3 final QA and the 2202-case regression); M14 not owner accepted yet.

## Known limitations
- `night_cycle.gd` is about 512 lines, carried-forward debt (audit B K1).
- M9's save and money paths were not mutation-tested (22 mutants not run; accepted risk, K22).
- The night length is a proposal awaiting the owner's M14 judgement.

## Tests
- `tests/m9/night_clock_test.gd`, `night_cycle_test.gd`, `night_retreat_router_test.gd`, `night_save_test.gd`,
  `dawn_resolution_test.gd`, `respawn_dawn_test.gd`, `ui_dawn_report_test.gd`, `ui_hud_night_test.gd`,
  `debug_night_page_test.gd`, `qa_*` (loop, outcomes, phase rules, retreat, hold leak), restart `tests/m9/qa_restart/`.
- `tests/m11/dawn_order_test.gd`; `tests/m13/qa_night_test.gd`, `content_slice_dawn_test.gd`; M14 screens suites.
- M14 §4G (F5): `tests/m14/fun_city_dawn_test.gd` (the sections and their order); `tests/m14/qa3_world_test.gd`'s heading
  order includes the two sections.

## Planned or proposed
- Night-length tuning at M14. Story-driven nights for Acts I–III (M15–M17) are not built.

## History
- M9: 480 s night, 90 s warning. M13 H2: 960 and 120. M14 G12: the report became a narrative hierarchy.

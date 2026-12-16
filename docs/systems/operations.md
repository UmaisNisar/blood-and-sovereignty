# Operations
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §12.2](../GAME_DESIGN_DOCUMENT.md#122-operations-political-and-aggressive),
[GDD §1A.5](../GAME_DESIGN_DOCUMENT.md#1a5-presentation-guidelines-for-political-systems),
[TDD §8.3](../TECHNICAL_DESIGN_DOCUMENT.md#83-operations-and-the-night-cycle-proposed),
[TDD §9 "HQ screens"](../TECHNICAL_DESIGN_DOCUMENT.md#hq-screens), [M9 plan](../../.claude/plans/m9-night-cycle-and-hq.md) D5–D8,
[M14 plan §4C](../../.claude/plans/m14-ux-redesign.md) G6, G7; Q-21, Q-42, Q-53 ([GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions)).

## Purpose
The night's plan: what Adrian plays himself tonight and what his contacts or a recruit do off-screen, resolved at
dawn with authored, deterministic results.

## Player-facing behaviour (as implemented now)
- At dusk the **operations board** (HQ) shows information written on a dark cork board and choices as pinned paper
  cards: tonight's playable approaches, then work for contacts (assignments), then "Who goes" when an assignment is
  planned. The right side is the **dossier** of the selected card (what, why, what Adrian knows, risks, what it
  changes). A crimson seal ("Seal the plan") confirms (M14 G6).
- An assignment shows its **expected result in words** before the player commits.
- The slice offers the warehouse (`op_slice_warehouse`, T2 infiltration) only after Hanne's scene (M14 G7), and two
  assignments against the Factor (`op_slice_factor_squeeze`, `op_slice_factor_removal`, T5).
- Results appear in the [dawn report](night-cycle-and-dawn-report.md).

### As built (M14 §4G, F5): city opportunities
Owner instructed by [OB-2026-11-11 gameplay fun](../owner-briefs/OB-2026-11-11-blood-sovereignty-gameplay-fun-and-engagement-implementation.md) §6–§7; built under [M14 plan §4G](../../.claude/plans/m14-ux-redesign.md#4g-gameplay-fun-and-engagement-owner-2026-11-11). Content `[PROPOSED]`; ids `op_city_*`, `csq_city_*` (not
`slice_`, so the M13 suites that pin the builder's `slice_` content stay as they were; each needs `flag_slice_active`).
- **Count Sable's lighters** (`op_city_count_lighters`, T5, difficulty 3): offered once Bram has offered his count and
  the mission is Adrian's. Success records intelligence on Sable and `flag_contact_bram_canal` ("the trade has moved").
- **Pay the quay's debts** (`op_city_settle_debts`, T5, difficulty 1): offered after the blackmail's dawn; costs money;
  sets `flag_contact_quay_debts_paid`, which turns the quay at the next dawn (the contact writes again).
- **Keep watch on the Sable gate** (`op_city_watch_gate`, T5, difficulty 2, repeatable; M14 QA): offered from the dusk of night 2 on every slice path, so the board is never empty after the slice's night; success records intelligence on Sable (which in turn lets the eliminate path see the new Factor arrive).
- **Lean on the bought watchman** (`op_city_watchman_talks`, T5, difficulty 2): opened by F4's watch-coin lead outcome
  (`flag_lead_watch_coin_leverage`: Adrian kept the watchman's Sable tag). Success records intelligence on Sable and on
  Draven (the Garrison Quarter then reads as confirmed on the map); failure raises notoriety.

## Rules and constraints
- Every operation uses one of the **five templates** (T1 investigation, T2 infiltration, T3 meeting, T4 assault,
  T5 assignment); no operation has its own mechanics (GDD §12.2, §12.8).
- **No randomness** in results; fail forward (Q-21). A playable operation: failure conditions win, then success,
  then progress (partial); nothing met is a failure. An assignment: rating + intel + loyalty-band modifier against
  `difficulty`; one short is partial.
- Outcomes change HQ resources only at dawn (Q-53).
- No operation targets innocents or uses them as leverage (Q-42).
- Non-repeatable operations leave the board on success or while a failure condition holds.

## Implementation
- Data: `systems/operations/operation_data.gd` (templates, conditions, outcomes), `outcome_data.gd`,
  `operation_registry.gd`, `operation_result.gd`; content `content/operations/` (`operation_registry.tres`; 11
  `op_demo_*`, 3 `op_slice_*`).
- Rules: `operation_resolver.gd` (pure, static), `dawn_resolution.gd`.
- Planning state lives in `NightCycle` (`plan`, `plan_assignee`, `available_operations`, `expectation`).
- UI: `ui/hq/operations_board.gd` (about 536 lines), `operation_card.gd`, `operations_board_dossier.gd`,
  `operations_board_seal.gd`, `operations_board_assignee.gd`; surface `assets/ui/hq/board_surface.png`
  (`tools/art/make_board_surface.gd`).

## Dependencies and interactions
- `NightCycle` owns the plan and runs dawn; `Roster` supplies assignees; `Headquarters` the Map room's intel bonus;
  `GameState.world_view()` evaluates availability and results; consequences go through `GameState` (their political
  parts queue with `Factions`).

## Status
- Implemented M9; Owner accepted 2026-11-02. Assignees M10 (accepted 2026-11-02). Slice operations M13 (implementation
  accepted 2026-11-04). M14 G6 board and G7 gating: Verified (addendum 3 final QA, `qa3_board_map` among the 13 passing
  cases, and the 2202-case regression: [M14 record, 2026-11-11](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11)); the empty board now names the next objective (QA S3). M14 not owner
  accepted yet.

## Known limitations
- The quay door is not gated: the player can leave without planning (M14 open items, audit B K25). The empty
  board's missing pointer is fixed (QA S3, M14 record 2026-11-11).
- `operations_board.gd` is over 300 lines (M14 script-size list, K10).

## Tests
- `tests/m9/operation_resolver_test.gd`, `dawn_resolution_test.gd`, `content_operation_lint_test.gd` (operation and
  facility lint), `content_demo_operations_test.gd`, `ui_operations_board_test.gd`, `qa_outcomes_test.gd`.
- `tests/m10/ui_board_assignee_test.gd`, `night_assignee_test.gd`; `tests/m14/guide_board_test.gd`,
  `qa3_board_map_test.gd`.
- M14 §4G (F5): `tests/m14/fun_city_safehouse_test.gd`, `fun_city_lint_test.gd`; `tests/m9/content_operation_lint_test.gd`
  now counts 16 operations.

## Planned or proposed
- Main-story operations beyond the slice (M15–M17). The economic operator and its approaches are `[PROPOSED]` (Q-50).

## History
- M9: a greybox board of notes (`HqNote`, which the roster panel still uses). M14 G6 replaced the board's notes with
  the cork surface, cards, dossier and seal.

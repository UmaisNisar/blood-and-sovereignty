# Family simulation (politics)
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §12.4](../GAME_DESIGN_DOCUMENT.md#124-the-family-simulation) (§12.4.1–12.4.8),
[GDD §12.8](../GAME_DESIGN_DOCUMENT.md#128-scope-guardrails),
[TDD §10.1](../TECHNICAL_DESIGN_DOCUMENT.md#101-the-family-simulation-and-reputation),
[M11 plan](../../.claude/plans/m11-family-simulation.md) F1–F10; Q-14, Q-43, Q-46, Q-48, Q-50, Q-51, Q-61
([GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions));
[OB M11 API approval](../owner-briefs/OB-2026-11-03-final-m11-api-approval-and-closure-authorization.md).

## Purpose
A lightweight model of the four vampire families (attributes, relations, standing toward Adrian, key figures,
crises, reputation, Civilian Harm) that changes only at dawn and is read by the player only as words.

## Player-facing behaviour (as implemented now)
- The **politics screen** (HQ map table) shows, per family, its name, Adrian's intelligence tier in words (limited,
  reliable, excellent) and what he knows as assessment lines. No numbers, bars or meters.
- The **dawn report** groups the political dawn under "Blame and consequences", "The families" and "Rumours"
  ([night cycle](night-cycle-and-dawn-report.md)).
- Dialogue can branch on the intelligence tier (`story.intel_tier_is`).
- The slice's political content is Sable's economic operator (`kf_slice_factor`), three approach operations, four
  Sable events, four rumours; all `[PROPOSED]` for the owner's M14 review. The M11 demo content is greybox and
  non-canon.

### As built (M14 §4G, F5): territory changes at dawn
Owner instructed by [OB-2026-11-11 gameplay fun](../owner-briefs/OB-2026-11-11-blood-sovereignty-gameplay-fun-and-engagement-implementation.md) §6; built under [M14 plan §4G](../../.claude/plans/m14-ux-redesign.md#4g-gameplay-fun-and-engagement-owner-2026-11-11). All content `[PROPOSED]`.
- **Districts change at dawn, never mid-night.** At the end of each `Factions.run_dawn` the authored
  `DistrictChangeData` (in `content/factions/city_content.tres`) is chosen again per district: the highest priority whose
  story and political conditions hold. A district keeps its change until a higher-priority one becomes eligible, so what
  Adrian has learned is not forgotten when his intelligence lapses. The map reads `Factions.district_holder(district)`
  (a family, or empty while the authored holder stands) and `district_note(district)` (a line, or empty).
- **The dawn report's "The town"** gives a change's `report_text` once, at the dawn it is chosen.
- **The knowledge filter (Q-51):** story conditions are what Adrian did, saw or was told; a change that reads political
  state must also require reliable or better intelligence on that family (`INTEL_TIER_IN`; `tests/m14/fun_city_lint_test.gd`
  refuses one that doesn't). Example: after the Factor's death the quay reads "hunted" until Adrian has reliable
  intelligence on Sable when the new Factor arrives.
- **Slice content:** seven Lowtown changes (the empty hold; blackmail's squeeze, and the paid debts; the burned watch box;
  the doubted frame; the hunt; the new Factor) and one for the Garrison Quarter (Draven blames Sable). **No district
  changes hands in the slice** (Lowtown is Sable's seat); the holder field is built and tested on fixture content only.
- **Lead and night-event outcomes are told at dawn** (M14 QA S3): `DawnNoticeData` (`CityContent.notices`) gives a one-time line in "The town" at the first dawn after one of F4's three leads or three night events is decided (twelve lines, one per outcome); the section's optional `told` key keeps them from repeating.
- **A rumour can start a lead** (lead's request for F4): `RumourData.consequence` (story effects only; the factions
  lint checks it) is applied the first time the rumour is ever shown, never again (not on a later showing, a load or a
  reopened report: `rumour_nights` is saved); `RumourData.min_night` holds a rumour back until that night's dawn.
  `rm_slice_nameless_boat` starts F4's boat lead (`csq_lead_boat_tip`) from the dawn of night 2 (New Game is night 1),
  unless that lead is already active, completed or failed. Tests: `tests/m14/fun_city_rumour_test.gd`.
- **No new political effect or condition type.** The district rule is a new authored dawn mechanic recorded here
  (the brief covers it); informants reuse `RECORD_INTEL` (see [recruitment](recruitment-and-loyalty.md)).

## Rules and constraints
- Political effects and harm are **queued** by `GameState` and applied only at `Factions.run_dawn` (debug and tests
  apply directly). **No randomness anywhere**, not even a seeded tie-break (M11 F6; owner leads a–f, 2026-11-03).
- Closed API, owner approved 2026-11-03: `INTEL_TIER_IN`, **14 political effect types**, **11 political condition
  types** (counted in `political_effect_data.gd`, `political_condition_data.gd`). A new type needs the owner.
- No player-facing digit in political text; raw values only on the debug Factions page (Q-51, Q-43, Q-48).
- No family is eliminated before the finale (Q-46). Heads have no identity (Q-14); key figures unnamed except the
  slice's drafted operator (Q-50).
- Exposure: an attack is traced when victim Intelligence + exposure ≥ 6, exposure 0–5 (Q-61 option B).
- No operation targets innocents or uses them as leverage; a threat alone is a tag, never harm (GDD §12.2).

## Implementation
- Autoload `Factions`: `systems/factions/faction_manager.gd` (state, queue, `assessment()`, `intel_tier()`,
  `run_dawn()`), save section `factions` (`factions_section.gd`, since version 6).
- Pure rules in `systems/factions/`: `politics.gd` (vocabulary and proposed numbers), `politics_state.gd`,
  `politics_dawn.gd`, `family_turn.gd`, `attribution.gd`, `recovery.gd`, `crises.gd`, `reputation_rules.gd`,
  `civilian_harm_rules.gd`, `intel_assessment.gd`, `political_effect_applier.gd`, `political_condition_evaluator.gd`,
  `politics_report.gd`.
- Content: `content/factions/politics_content.tres`, written by `tools/content/build_m11_content.gd`, which calls
  `build_m13_slice.gd` ([content pipelines](content-pipelines.md)).
- UI: `ui/hq/politics_screen.gd`, `ui/debug/debug_factions_section.gd`; the map's knowledge overlay reads tiers.
- M14 §4G (F5): `systems/factions/city_content.gd` (`CityContent`), `district_change_data.gd`, `city_rules.gd`
  (`CityRules.choose`, `town_lines`, `holds`); `Factions.city`, `districts()`, `district_holder`, `district_note`; the
  section's optional `districts` key (`FactionsSection.with_districts`, `read_districts`), written only when a district has
  changed, so version-7 saves without it load with none. `PoliticsReport.town_lines` (not in `all_lines()`).

## Dependencies and interactions
- Reads `Headquarters` (notoriety, Map room) and `GameState` (night, world view, choice tags). Called from
  `NightCycle`'s dawn through `DawnProcessor` (step 2b–6) after the night's operation outcomes.
- Fired family events apply story consequences and choice tags through `GameState`, so a harm rise reaches recruit
  loyalty before the roster's dawn.

## Status
- Implemented M11; Owner accepted 2026-11-03 ([M11 plan §5](../../.claude/plans/m11-family-simulation.md)). Verified
  then: 1,467 cases, 1,465 passed (two flaky M8 timing cases, audit B K23); balance run; restart test.
- Slice content (M13): Implemented; M13 implementation owner accepted 2026-11-04; content stays subject to M14 review.

## Known limitations
- Informants and double agents are state only; `SET_STANDING` is unvalidated; the replacement figure reuses the
  vulnerability text; no `WarResolver` (audit B K12).
- Political dawn-report text is hard-coded in rule classes (K11). Script sizes: `factions_section.gd` about 509 lines
  (K5).
- Monitor Draven's balance; change it only on evidence and a design decision (owner; K13).
- Proposed numbers in `politics.gd` are revisited at the full-game review.

## Tests
- `tests/m11/rules_*` (effects, conditions, attribution, family turn, recovery, crises, harm, reputation, intel,
  whole dawn with the Q-46 invariant), `foundation_*`, `dawn_order_test.gd`, `balance_run_test.gd` (40+ nights),
  `save_factions_test.gd`, `save_migration_5_to_6_test.gd` (genuine M10 saves), `content_factions_lint_test.gd`,
  `ui_*`, `qa_*`, restart `tests/m11/qa_restart/`.
- Slice: `tests/m13/content_slice_politics_test.gd`, `content_slice_dawn_test.gd`.
- M14 §4G (F5): `tests/m14/fun_city_dawn_test.gd` (dawn-only changes, one line each, knowledge, kept changes, the
  holder), `fun_city_lint_test.gd` (the city lint), `fun_city_save_test.gd` (genuine pre-change version-7 saves).

## Planned or proposed
- The eight key figures' identities (Q-50), family heads (Q-14), escalation and the final war (GDD §12.4.7, §14) are
  not built. `TRACE_THRESHOLD` is `[PROPOSED]` (TDD §13, 2026-11-03).

## History
- M11 (2026-11-02/03): built and accepted. M13: slice content. M14 addendum 3 G12: report grouped by kind.

# Recruitment and loyalty
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §10](../GAME_DESIGN_DOCUMENT.md#10-recruitment-system) (§10.3 states, §10.4 loyalty,
[§10.5 turning](../GAME_DESIGN_DOCUMENT.md#105-turning-proposed)),
[TDD §10](../TECHNICAL_DESIGN_DOCUMENT.md#10-faction-and-recruitment-architecture),
[M10 plan](../../.claude/plans/m10-recruitment-and-loyalty.md) E1–E13; Q-09, Q-10, Q-16, Q-17, Q-53, Q-60
([GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions)); [Q-60 brief](../../.claude/plans/q60-recruit-betrayal-decision-brief.md).

## Purpose
Adrian builds his faction by convincing people to join, with informed consent before any turning. Loyalty follows
his choices; only defectors can betray.

## Player-facing behaviour (as implemented now)
- The **roster** at the HQ (M14 §4G, F3: dossiers; it was the M10 list popup). Never a number (Q-17).
  - **Left:** each known person as a card with their face, name, kind and role, and state in words.
  - **Right:** the selected person's **dossier**: their portrait, who they are, then three sections:
    - **Now:** what they are doing: listening in a district, out on tonight's assignment, or their state.
    - **Standing:** the loyalty band in a sentence, with what they care about (their values).
    - **Lately:** the turning in words ("a few more nights yet"), consent given, and the Roster's own line on their
      informant work.
  - **Actions:**
    - "Recruit" (a candidate) or "Turn" (a recruited human who can be turned), unchanged, through the flow screen.
    - "Listen in a district" for someone who has joined, which opens a chooser. It lists the map's five districts,
      closed ones marked "Closed" with the Roster's reason. An open one shows the post's purpose and risk before
      posting. "Bring them home" recalls them.
  - **Input:** Up and Down choose the person, Left and Right the action, `interact` takes it or says why it can't be
    taken now, and `cancel` closes the chooser, then the roster. Keyboard and gamepad.
  - **Portraits:** each character's own bust; the unseen quay contact's letter; or a faceless hooded shape.
- The **recruitment flow screen** recruits a candidate after a short confirm, or turns a recruit in a fixed order:
  full disclosure (hunger, sunlight, risk, the war, the failed-turning outcome, the recruit's own risk) → ask →
  turn. It opens on the safe choice.
- A turning happens at dusk at the HQ and costs 30 from the HQ's [Blood reserve](headquarters.md), paid either way.
  Its result is authored (`turning_fails_if`), never random. A turned recruit transitions for 3 dawns.
- Assignments: a recruited or active recruit can be the assignee of tonight's assignment ("Who goes" on the board).
- In the current slice, Ida (`recruit_slice_ida`) can be recruited but not turned (`can_be_turned` false); the demo
  recruit can be turned.

### As built (M14 §4G, F5): informants
Owner instructed by [OB-2026-11-11 gameplay fun](../owner-briefs/OB-2026-11-11-blood-sovereignty-gameplay-fun-and-engagement-implementation.md) §6 ("informant assignments"); built under [M14 plan §4G](../../.claude/plans/m14-ux-redesign.md#4g-gameplay-fun-and-engagement-owner-2026-11-11); GDD §11 ("intel network: informants
placed in districts"). Content `[PROPOSED]`. F3's dossier is the screen for it.
- **A standing assignment:** a recruited or active recruit is posted to a district (`Roster.assign_informant(id,
  district)`; an empty district recalls them) and listens there until recalled or exposed. Nothing to do each night.
  While posted they are not offered for the board's assignment (`assignable()`), and posting a planned assignee takes
  them off the plan.
- **What they give, at every dawn:** a report in their own voice (the highest-priority eligible `InformantReportData` not
  yet heard; Ida's are ledger words, from memory, never on paper), and an intelligence operation against the post's family
  (`RECORD_INTEL`: Adrian's intelligence on Sable is reliable from that dawn and for a few nights after). A report can
  open a lead or an operation through a story flag (Ida's canal report sets `flag_contact_ida_canal`).
- **Reports point somewhere** (M14 QA): Ida's reports name something Adrian can act on: Bram's count, paying the quay's debts, the dark boat (her canal report starts F4's boat lead), the watchman at the Anchor, the grey cart's chalk, or a warning to keep his people off the quay. Only the plain fallback repeats.
- **Suitability:** the post's open conditions (the slice's Lowtown quay: the slice, and Adrian has been there) and its
  suited roles (broker, infiltrator, scholar). `informant_problem(id, district)` says why not, in words.
- **Risk, fair and said first:** `informant_risk(id, district)` gives the risk before posting. A post's dangers are
  authored (Lowtown: Sable hunting the Factor's killer while the post is vacant; Sable knowing Adrian struck it, standing
  watchful or worse). The first dawn a danger holds, the informant is **warned** (the report's "Important") and keeps
  listening; at a later dawn it still holds they are **exposed**: they come home unhurt, and the post is closed to them
  for `InformantRules.EXPOSED_NIGHTS` (3) nights. Never death, injury, loyalty loss or a tag (Q-16). A safehouse in the
  district **shelters** them instead (said once) and they keep listening. The warning belongs to the danger in that
  district, not to the posting (review S3, design b): an informant recalled or moved while warned is **lying low** there,
  and the district is closed to them until a dawn has passed with them away (`informant_problem` and the dossier say so
  in words). Sent back after that, they are warned again, then exposed.
- **What the player sees:** `informant_status(id)` (the dossier line: listening, reporting, warned, sheltered, or seen and
  home) and the dawn report ("Your informants"; warnings and exposures under "Important").

## Rules and constraints
- **Consent only through `RecruitmentFlow`**, and it must be current: a declined ask withdraws earlier consent; a
  turning uses up the agreement (M10 lead decision; Q-10).
- **No story effect or bridge method reaches recruiting, consent or turning.** Dialogue and consequences may set
  only met, candidate and refused (Q-53).
- A failed turning never kills; the candidate stays human and can never be turned again (Q-09). Nothing sets a
  recruit dead (Q-16).
- Only defectors betray, only through authored `betrayal_conditions`, and only after a dawn at which they were
  already wavering (`warned`); betrayal never kills (Q-60).
- Loyalty is shown only as a band (Q-17).

## Implementation
- Autoload `Roster`: `systems/roster/roster_manager.gd` (state, `changed`, `TURNING_COST` 30, `TRANSITION_NIGHTS` 3,
  `can_turn_someone()`), save section `roster` (`roster_section.gd`, since version 5).
- `recruitment_flow.gd` (the only path to `recruit`, `record_consent`, `turn`), `recruit_state.gd` (states and bands:
  steady from 34, devoted from 67, proposed numbers), `loyalty_rules.gd`, `loyalty_rule_table.gd`,
  `turning_rules.gd`, `betrayal_rules.gd`, `recruit_data.gd`, `recruit_registry.gd`.
- Content: `content/roster/` (`recruit_registry.tres`, `loyalty_rules.tres`, recruits).
- UI: `ui/hq/roster_panel.gd`, `roster_panel_words.gd`, `recruitment_flow_screen.gd`, `operations_board_assignee.gd`.
  M14 §4G (F3): `roster_panel_card.gd` (`RosterCard`, an `HqNote`, so the M10 note contract and the QA drivers
  hold), `roster_panel_dossier.gd` (`RosterDossier`), `roster_panel_informants.gd` (`RosterInformants`: the
  informant contract read for the UI). The stand-in portraits are `RosterPanel.stand_in_portraits` and `no_likeness`
  in `roster_panel.tscn`. The panel calls only `Roster.assign_informant` (once the player chose) and the flow screen.
- M14 §4G (F5): `systems/roster/informant_rules.gd` (`InformantRules`: problem, danger, risk, status, the dawn step,
  the record's save check); `Roster` contract `informant_district`, `informant_problem`, `assign_informant`,
  `informant_status`, plus `informant_posts`, `informant_risk`, `informant_purpose`, `informant_place` and
  `run_informant_dawn` (DawnProcessor step 6a). Saved as the roster entry's optional `informant` key (written only once
  posted; version-7 saves without it load as never posted). Content: `content/factions/city_content.tres` (posts,
  dangers, reports).

## Dependencies and interactions
- Reads `Headquarters` (reserve), `NightCycle` (phase, location), `GameState` (`choice_recorded` drives loyalty).
- `NightCycle`'s dawn runs the roster's dawn (transitions, then betrayal) after the political dawn
  ([night cycle](night-cycle-and-dawn-report.md)). The dawn report lists roster changes in words.
- The story bridge reads `recruit_state_is` and `loyalty_band_is` only.

## Status
- Implemented M10; Owner accepted 2026-11-02 after two closure fixes ([M10 plan §5](../../.claude/plans/m10-recruitment-and-loyalty.md)).
- Verified: M10 QA and review records (plan §4); the M10 full-regression count is not recorded in the docs
  (audit B K40). M14 added `can_turn_someone()` for H8: Verified ([M14 record, 2026-11-11](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11)); not owner accepted yet.

## Known limitations
- Carried-forward debt (owner): `roster_manager.gd` about 580 lines; direct `Roster` coupling in `WorldView` and
  `ConsequenceRunner`; no real-game scenario for a failed turning or a betrayal (audit B K2–K4).
- Turning cost, transition length and band thresholds are demo numbers, tuned at the full-game review.
- Whether the HQ Blood reserve stays as the turning cost is an open owner decision (M14 H8; audit B K26).
- M14 §4G (F5): `roster_manager.gd` grew to about 750 lines with the informant API (its rules are in `InformantRules`);
  carried-forward size debt. Only Lowtown has a post, and only Ida can take it in the slice.

## Tests
- `tests/m10/roster_*` (rule tables, consent: forged, reused, stale, declined), `vocab_consent_guard_test.gd` (fails
  on any new effect type or bridge method until reviewed), `content_recruit_lint_test.gd`,
  `save_migration_4_to_5_test.gd` (three genuine M9 saves), `ui_*`, `qa_*`, restart `tests/m10/qa_restart/`.
- M14 §4G (F3): `tests/m14/fun_ux_roster_test.gd`: the dossier in words with no number, the portraits and
  stand-ins, the chooser with the Roster's reasons, purpose and risk, posting and recalling through
  `assign_informant`, keyboard and gamepad, and fixed sizes. It uses a fake Roster with the contract. M10's
  `ui_roster_panel_test.gd` changed only its box size (304×340 to 592×322).
- M14 §4G (F5): `tests/m14/fun_city_informants_test.gd` (reports over nights, intelligence, warning then exposure,
  recall, shelter, a lost recruit), `fun_city_save_test.gd`, `fun_city_lint_test.gd`.

## Planned or proposed
- Recruit types and the full roster ([GDD §10.1–10.2](../GAME_DESIGN_DOCUMENT.md#10-recruitment-system)) are `[PROPOSED]`;
  only the demo recruit and Ida exist. Story-flagged recruit deaths (Q-16) are not built.

- M14 §4G (F3): `roster_panel.gd` is about 560 lines, over the 300-line aim, after the dossier and the chooser. The
  informant reads and the dossier view are already split out.
- M14 §4G (F3): the identity lines (`RosterWords.IDENTITIES`) are `[PROPOSED]` wording drawn from the characters'
  descriptions. A character without one gets their role's line.

## History
- M10 (2026-11-02): built. M10 E6 authored turning result and cost 30 recorded as `[PROPOSED]` in TDD §13.

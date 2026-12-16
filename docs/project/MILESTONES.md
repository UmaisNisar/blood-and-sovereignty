# Milestone register

Authority: the canonical index of each milestone's status, acceptance and closure, with links to its evidence. It
does not replace the sources: the [Roadmap](../ROADMAP.md) holds the sequence, scope and "Done when"; the plans in
`.claude/plans/` hold the decisions and records; the [owner briefs](../owner-briefs/README.md) hold the acceptances.
On any disagreement the source wins and this register is fixed.
Status: current. Last reviewed: 2026-11-11.
Sources: [Roadmap](../ROADMAP.md), the milestone plans, the owner briefs,
[audit B §3](../../.claude/plans/kb-audit-b.md#3-milestone-inventory), [ISSUES.md](ISSUES.md).

## Rules
- **Implementation completion is never owner acceptance.** Implemented, Verified and Owner accepted are separate
  facts with separate evidence ([AUTHORITY.md §4](../governance/AUTHORITY.md#4-status-and-provenance-words)).
- **Milestone status:** Planned · In progress · Implemented · Verified · Handed off · Owner accepted · Closed. This
  register uses **Closed** where the owner's own words close the milestone ("closed", "approved for closure",
  "formally closed"), and **Owner accepted** where the owner accepted it without those words.
- **Accepted on automated evidence:** from M4 the owner does not play individual milestones. Acceptance rests on the
  reported tests, real-game QA, validator and review; visual, feel and controller checks are deferred to the
  full-game review ([ISS-060](ISSUES.md#6-deferred-to-the-full-game-review-owner-m4-onwards) to ISS-064). It is
  still an owner acceptance.
- **Dates.** The project documents use the local date. Owner brief ids use the UTC date the brief was received, so
  an evening brief can carry the next day's date (for example M4: accepted 2026-11-01 local, brief
  `OB-2026-11-02-…`, received 04:55 UTC). Both are given where they differ. "Not stated" means no evidence.
- **Handoffs** were consolidated reports in the Claude Code session. They are not archived as files; each plan's
  record section holds what the handoff reported.

## Summary

| M | Name | Implementation | Milestone status | Owner acceptance (date; provenance) |
|---|---|---|---|---|
| M1 | Design foundation and project setup | Verified | Owner accepted | Date not stated; [roadmap brief 2026-11-03](../owner-briefs/OB-2026-11-03-one-important-roadmap-clarification-before-proceeding-our-de.md) ("M1–M9: Complete and accepted"); KB brief 2026-11-11 |
| M2 | Engine setup and technical spike | Verified | Owner accepted | 2026-11-01; [OB-2026-11-01-m2](../owner-briefs/OB-2026-11-01-m2-is-officially-approved-and-complete.md) |
| M3 | Art direction test and asset pipeline | Verified | Closed | 2026-11-01 local (brief received 2026-11-02 UTC); [OB-2026-11-02 M3 review](../owner-briefs/OB-2026-11-02-chatgpt-has-completed-the-consolidated-m3-review.md) |
| M4 | Player movement and world foundation | Verified | Owner accepted | 2026-11-01 local; [OB-2026-11-02-m4](../owner-briefs/OB-2026-11-02-m4-acceptance-decision.md); on automated evidence |
| M5 | Dialogue and game state | Verified | Owner accepted | 2026-11-02; [OB-2026-11-02-m5](../owner-briefs/OB-2026-11-02-m5-acceptance-and-m6-handoff-saving-system.md); automated evidence |
| M6 | Save, load and debug tools | Verified | Owner accepted | 2026-11-02; [OB-2026-11-02-m6](../owner-briefs/OB-2026-11-02-m6-acceptance-and-m7-handoff-quest-system.md); automated evidence |
| M7 | Quests, evidence and investigation | Verified | Owner accepted | 2026-11-02; [OB-2026-11-02-m7](../owner-briefs/OB-2026-11-02-m7-acceptance-and-m8-handoff-combat-system.md); automated evidence |
| M8 | Combat core and light stealth | Verified | Owner accepted | 2026-11-02; [OB-2026-11-02-m8](../owner-briefs/OB-2026-11-02-m8-acceptance-decision.md); automated evidence; playtester check deferred |
| M9 | The night cycle and the HQ | Verified | Closed | 2026-11-02; [OB-2026-11-02 M9 closed](../owner-briefs/OB-2026-11-02-excellent-m9-is-formally-closed-and-accepted.md) |
| M10 | Recruitment and loyalty | Verified | Closed | 2026-11-02 local (briefs 2026-11-03 UTC); [approval subject to fixes](../owner-briefs/OB-2026-11-03-m10-handoff-reviewed-i-approve-m10-for-closure-subject-to-tw.md), [closed](../owner-briefs/OB-2026-11-03-authorization-m11-vampire-family-simulation.md) |
| M11 | The family simulation and the manipulation loop | Verified | Closed | 2026-11-03; [OB-2026-11-03 M11 closed](../owner-briefs/OB-2026-11-03-m11-closure-handoff-reviewed-and-accepted-m11-is-formally-cl.md) |
| M12 | Audio and sound design foundation | Verified | Closed | 2026-11-04; [OB-2026-11-04-m12](../owner-briefs/OB-2026-11-04-m12-handoff-reviewed-i-approve-m12-for-closure.md); individual audio files not approved |
| M13 | Vertical slice | Verified | Owner accepted (implementation) | 2026-11-04; [OB-2026-11-04-m13](../owner-briefs/OB-2026-11-04-m13-reviewed-i-accept-the-m13-implementation-and-its-reporte.md); creative content subject to M14; confirmed by the KB brief 2026-11-11 |
| **M14** | **Scope review, hands-on evaluation and redesign** | **In progress** (addenda 1–4 and the §4F map verified; the §4G fun work in progress, 2026-11-11) | **In progress** | **Not accepted.** Consolidated handoff not yet sent |
| M15 | Main story: Act I | Not started | Planned | — (must not start before the owner approves the improved slice) |
| M16 | Main story: Act II | Not started | Planned | — |
| M17 | Main story: Act III (and the finale) | Not started | Planned | — |
| M18 | Main story integration, polish and release preparation | Not started | Planned | — |
| M18A | Optional content | Not started | Planned (deferred) | — (starts only after M15–M17 play end to end and the M14 review is complete) |

The KB brief ([OB-2026-11-11](../owner-briefs/OB-2026-11-11-blood-sovereignty-project-knowledge-base-and-governance-fram.md)
§7) states: "M1–M13 are completed and accepted according to the existing roadmap. M14 is currently in progress."

## Old-to-new numbering

The owner revised the sequence on 2026-11-03
([OB-2026-11-03 roadmap clarification](../owner-briefs/OB-2026-11-03-one-important-roadmap-clarification-before-proceeding-our-de.md)).
Text written before that date keeps the old numbers ([ISS-094](ISSUES.md#8-design-and-documentation-reconciliation));
read them through this table.

| Old number (before 2026-11-03) | Current |
|---|---|
| M1–M11 | unchanged |
| old M12, vertical slice | **M13** |
| old M13, slice review and scope gate | **M14** |
| old M14, prologue and Act I | **M15** |
| old M15, Act II | **M16** |
| old M16, Act III, and old M17, finale | **M17** |
| old M17A, optional content | **M18A** |
| old M18, polish, audio, accessibility, and old M19, release | **M18** (except the audio foundation, now **M12**) |

## Records

Each record lists: objective · scope · dependencies · acceptance criteria · owner decisions needed · implementation
status · verification evidence · known limitations · handoff · acceptance and closure.

### M1: Design foundation and project setup
- **Objective and scope:** the GDD, TDD, Narrative Bible, Art Bible, Roadmap and `CLAUDE.md`; an empty Godot 4.7
  skeleton with folders, `project.godot`, git configuration and the licence ledger.
  [Roadmap M1](../ROADMAP.md#m1-design-foundation-and-project-setup--this-milestone).
- **Dependencies:** none.
- **Acceptance criteria:** the owner reviewed the documents and answered or deferred the questions blocking M2–M3
  (Roadmap "Done when").
- **Owner decisions:** the 2026-11-01 briefs settled the genre, romance, Q-41–Q-48 and others (decision register).
- **Implementation:** Verified (the documents exist; commit `a13ec2b`, 2026-11-01).
- **Evidence:** the documents themselves; no plan file.
- **Known limitations:** the original headers ("Version 0.1 … draft for owner review") outlived M1; now marked
  in the TDD and Roadmap.
- **Handoff:** not archived.
- **Acceptance and closure:** Owner accepted. Date not stated. Provenance: `CLAUDE.md` ("complete and approved by
  the owner"); the owner's roadmap brief of 2026-11-03 ("M1–M9: Complete and accepted"); the KB brief.

### M2: Engine setup and technical spike
- **Objective and scope:** prove the technical foundations: Godot 4.7.2, renderer, pixel snapping, camera rules,
  test framework, collision layers, a headless validator. [Roadmap M2](../ROADMAP.md#m2-engine-setup-and-technical-spike).
- **Dependencies:** M1.
- **Acceptance criteria:** Roadmap M2 "Done when".
- **Owner decisions:** Forward+ ([OB-2026-11-01 Forward+](../owner-briefs/OB-2026-11-01-i-approve-forward-as-the-project-s-renderer-record-it-as-the.md));
  the camera and snapping rules; GdUnit4 6.2.2.
- **Implementation:** Verified.
- **Evidence:** [TDD §2.1](../TECHNICAL_DESIGN_DOCUMENT.md#21-m2-technical-trial-results-2026-11-01),
  [§2.2](../TECHNICAL_DESIGN_DOCUMENT.md#22-camera-jitter-and-pixel-snapping-m2-2026-11-01); `tests/project_settings_test.gd`;
  `tests/tech_trial/`; commit `a13ec2b`.
- **Known limitations:** Compatibility measurement on the integrated GPU optional; the camera's visual check moved
  to the full-game review (ISS-060); disposable trial kept (ISS-067).
- **Handoff:** not archived. No plan file (the record is the TDD §2 and the Roadmap).
- **Acceptance and closure:** Owner accepted, 2026-11-01, "officially approved and complete"
  ([OB-2026-11-01-m2](../owner-briefs/OB-2026-11-01-m2-is-officially-approved-and-complete.md)).

### M3: Art direction test and asset pipeline decision
- **Objective and scope:** a repeatable $0 art pipeline and an honest answer on how far it carries the Art Bible's
  look; the test scene. [Roadmap M3](../ROADMAP.md#m3-art-direction-test-and-asset-pipeline-decision-can-run-alongside-m4m8).
- **Dependencies:** M2; Q-05, Q-22, Q-26.
- **Acceptance criteria:** [M3 plan §7A](../../.claude/plans/m3-art-direction.md#7a-m3-definition-of-done-measurable).
- **Owner decisions:** D3, the $0 strategy, the AI-art policy, E1a option B, D11 (`ai-pixel-map`); D12 has no
  recorded status (ISS-055).
- **Implementation:** Verified. Outcome **Mixed**.
- **Evidence:** [M3 plan §11](../../.claude/plans/m3-art-direction.md#11-m3-execution-record-2026-11-01);
  `assets/PROVENANCE.md` rendering records; commits `6086b19`, `8603188`.
- **Known limitations:** [M3 plan §11.5](../../.claude/plans/m3-art-direction.md#115-limitations); ISS-066.
- **Handoff:** consolidated review, relayed through ChatGPT (not archived).
- **Acceptance and closure:** Closed, 2026-11-01 local. "M3 visual approval: GRANTED. M3 is approved for closure"
  ([OB-2026-11-02 M3 review](../owner-briefs/OB-2026-11-02-chatgpt-has-completed-the-consolidated-m3-review.md));
  commit authorised by [OB-2026-11-02 M3 closure](../owner-briefs/OB-2026-11-02-chatgpt-has-approved-the-m3-closure-and-authorizes-the-m3-co.md).

### M4: Player movement and world foundation
- **Objective and scope:** the persistent `Main` scene, locations, `SceneRouter`, 8-way movement, the whole-pixel
  camera, interaction, keyboard and controller input. [Roadmap M4](../ROADMAP.md#m4-player-movement-and-world-foundation).
- **Dependencies:** M2, M3 art; Q-27.
- **Acceptance criteria:** Roadmap M4 "Done when"; the owner's eye check was deferred.
- **Owner decisions:** Q-27 (keyboard and gamepad from M4); no separate exploration milestone.
- **Implementation:** Verified.
- **Evidence:** [M4 plan §5](../../.claude/plans/m4-world-foundation.md#5-record); TDD §13 (M4 rows); `tests/m4/`,
  `tests/m4_playthrough/`.
- **Known limitations:** [M4 plan §5.3](../../.claude/plans/m4-world-foundation.md#53-known-limitations); ISS-060–ISS-062.
- **Handoff:** not archived.
- **Acceptance and closure:** Owner accepted on automated evidence, 2026-11-01 local
  ([OB-2026-11-02-m4](../owner-briefs/OB-2026-11-02-m4-acceptance-decision.md), 04:55 UTC). Visual acceptance,
  physical controller and movement feel deferred to the full-game review.

### M5: Dialogue and game state
- **Objective and scope:** `GameState`, the dialogue runner behind `StoryBridge`, conditions and consequences,
  NPC attitudes and the choice record. [Roadmap M5](../ROADMAP.md#m5-dialogue-and-game-state).
- **Dependencies:** M4; Q-53, Q-54, Q-55; the dialogue spike.
- **Acceptance criteria:** [M5 plan §1](../../.claude/plans/m5-dialogue-and-game-state.md#1-done-when-roadmap-m5).
- **Owner decisions:** keep Dialogue Manager v4.1.0; re-spike at v4.2.x (ISS-070).
- **Implementation:** Verified. 337/337 tests.
- **Evidence:** [M5 plan §5](../../.claude/plans/m5-dialogue-and-game-state.md#5-record);
  [dialogue spike](../../.claude/plans/m5-dialogue-spike.md); `tests/m5/`.
- **Known limitations:** [M5 plan §5.3](../../.claude/plans/m5-dialogue-and-game-state.md#53-known-limitations);
  ISS-063, ISS-070.
- **Handoff:** not archived.
- **Acceptance and closure:** Owner accepted, 2026-11-02, on 337/337 tests, real-game QA, the validator and review
  ([OB-2026-11-02-m5](../owner-briefs/OB-2026-11-02-m5-acceptance-and-m6-handoff-saving-system.md)).

### M6: Save, load and debug tools
- **Objective and scope:** `SaveManager` (JSON, atomic writes, versioning, checkpoints), menus, corruption handling,
  debug tools. [Roadmap M6](../ROADMAP.md#m6-save-load-and-debug-tools).
- **Dependencies:** M5.
- **Acceptance criteria:** [M6 plan §1](../../.claude/plans/m6-save-load-and-debug.md#1-scope-roadmap-m6-as-written).
- **Owner decisions:** the parallel-work rules ([M6 plan §4](../../.claude/plans/m6-save-load-and-debug.md#4-parallel-work-rules-owner-after-m5s-process-issue)).
- **Implementation:** Verified. 494/494 tests, the two-process restart test.
- **Evidence:** [M6 plan §5](../../.claude/plans/m6-save-load-and-debug.md#5-record); `tests/m6/`, `tests/m6/qa_restart/`.
- **Known limitations:** [M6 plan §5.3](../../.claude/plans/m6-save-load-and-debug.md#53-known-limitations); ISS-072.
- **Handoff:** not archived.
- **Acceptance and closure:** Owner accepted, 2026-11-02
  ([OB-2026-11-02-m6](../owner-briefs/OB-2026-11-02-m6-acceptance-and-m7-handoff-quest-system.md)).

### M7: Quests, evidence and investigation
- **Objective and scope:** quests, evidence items, Enhanced Senses for investigation, the first save migration.
  [Roadmap M7](../ROADMAP.md#m7-quests-evidence-and-investigation).
- **Dependencies:** M6; Q-20.
- **Acceptance criteria:** [M7 plan §1](../../.claude/plans/m7-quests-evidence-investigation.md#1-scope-roadmap-m7-as-written).
- **Owner decisions:** Q-20 confirmed by the owner the same day.
- **Implementation:** Verified. 730/730 tests; genuine M6 fixtures.
- **Evidence:** [M7 plan §6](../../.claude/plans/m7-quests-evidence-investigation.md#6-record); `tests/m7/`.
- **Known limitations:** [M7 plan §6.3](../../.claude/plans/m7-quests-evidence-investigation.md#63-known-limitations); ISS-072.
- **Handoff:** not archived.
- **Acceptance and closure:** Owner accepted, 2026-11-02
  ([OB-2026-11-02-m7](../owner-briefs/OB-2026-11-02-m7-acceptance-and-m8-handoff-combat-system.md)).

### M8: Combat core and light stealth
- **Objective and scope:** health and hit components, the combo, abilities, feeding, one brawler, one guard with
  light stealth. [Roadmap M8](../ROADMAP.md#m8-combat-core-and-light-stealth). Much of its ability and Blood design was
  superseded in M14 (save version 7, no `Vitals`).
- **Dependencies:** M7; Q-19, Q-44.
- **Acceptance criteria:** Roadmap M8 "Done when", including a playtester readability check (deferred, ISS-064).
- **Owner decisions:** Q-19 (light stealth); Q-09 kept open at the time.
- **Implementation:** Verified. 1,034/1,034 tests, restart test, mutation testing.
- **Evidence:** [M8 plan §5](../../.claude/plans/m8-combat-core-and-light-stealth.md#5-record-lead-2026-11-02); `tests/m8/`.
- **Known limitations:** [M8 plan §6](../../.claude/plans/m8-combat-core-and-light-stealth.md#6-known-limitations-and-deferred-work);
  ISS-064, ISS-065, ISS-084.
- **Handoff:** not archived.
- **Acceptance and closure:** Owner accepted, 2026-11-02
  ([OB-2026-11-02-m8](../owner-briefs/OB-2026-11-02-m8-acceptance-decision.md)).

### M9: The night cycle and the HQ
- **Objective and scope:** dusk, night and dawn; the HQ; the operations board and resolver; money, the Blood reserve
  and notoriety; a facility; the dawn autosave. [Roadmap M9](../ROADMAP.md#m9-the-night-cycle-and-the-hq).
- **Dependencies:** M8; Q-09, Q-16, Q-18, Q-21.
- **Acceptance criteria:** Roadmap M9 "Done when".
- **Owner decisions:** [OB-2026-11-02 Q-09 and M9 authorisation](../owner-briefs/OB-2026-11-02-q-09-q-16-q-18-q-21-decisions-m9-authorization.md);
  the [testing-efficiency directive](../owner-briefs/OB-2026-11-02-immediate-testing-efficiency-directive-effective-now.md).
- **Implementation:** Verified. 1,208/1,208 tests; 28/28 mutants caught, 22 not run.
- **Evidence:** [M9 plan §6](../../.claude/plans/m9-night-cycle-and-hq.md#6-record-lead-2026-11-02); `tests/m9/`.
- **Known limitations:** ISS-016, ISS-073, ISS-082.
- **Handoff:** not archived.
- **Acceptance and closure:** Closed, 2026-11-02
  ([acceptance](../owner-briefs/OB-2026-11-02-m9-acceptance-autosave-preservation-and-q-60-handoff.md),
  [mutation results](../owner-briefs/OB-2026-11-02-m9-mutation-testing-results-reviewed-and-accepted.md),
  [formally closed](../owner-briefs/OB-2026-11-02-excellent-m9-is-formally-closed-and-accepted.md)).

### M10: Recruitment and loyalty
- **Objective and scope:** recruits, loyalty, informed consent, turning, transition, the betrayal warning, assigning
  recruits to operations. [Roadmap M10](../ROADMAP.md#m10-recruitment-and-loyalty).
- **Dependencies:** M9; Q-09, Q-10, Q-16, Q-60.
- **Acceptance criteria:** Roadmap M10 "Done when"; the owner's two closure fixes.
- **Owner decisions:** [Q-60](../owner-briefs/OB-2026-11-02-q-60-owner-decision-recruit-betrayal.md).
- **Implementation:** Verified. Focused verification of the closure fixes (302 cases in `tests/m9` and `tests/m10`);
  the full-regression count is not in the docs (ISS-014).
- **Evidence:** [M10 plan §4–§5](../../.claude/plans/m10-recruitment-and-loyalty.md#4-record-lead-2026-11-02); `tests/m10/`.
- **Known limitations:** ISS-074–ISS-076, ISS-083.
- **Handoff:** not archived.
- **Acceptance and closure:** Closed. Approved for closure subject to two fixes
  ([OB-2026-11-03, 03:08 UTC](../owner-briefs/OB-2026-11-03-m10-handoff-reviewed-i-approve-m10-for-closure-subject-to-tw.md));
  "M10 is formally accepted and closed"
  ([OB-2026-11-03 M11 authorisation](../owner-briefs/OB-2026-11-03-authorization-m11-vampire-family-simulation.md)).
  The docs date it 2026-11-02 (local).

### M11: The family simulation and the manipulation loop
- **Objective and scope:** `Factions`, the political effects and conditions, dawn processing, attribution,
  intelligence tiers, crises. [Roadmap M11](../ROADMAP.md#m11-the-family-simulation-and-the-manipulation-loop).
- **Dependencies:** M10; Q-41–Q-48, Q-51, Q-61.
- **Acceptance criteria:** Roadmap M11 "Done when".
- **Owner decisions:** [consolidated decisions](../owner-briefs/OB-2026-11-03-m11-consolidated-owner-decisions.md),
  [API approval](../owner-briefs/OB-2026-11-03-final-m11-api-approval-and-closure-authorization.md).
- **Implementation:** Verified. 1,467 cases, 1,465 passed (two M8 timing flakes, ISS-015).
- **Evidence:** [M11 plan §4–§5](../../.claude/plans/m11-family-simulation.md#4-record-lead-2026-11-02); `tests/m11/`.
- **Known limitations:** ISS-077–ISS-081.
- **Handoff:** not archived.
- **Acceptance and closure:** Closed, 2026-11-03
  ([OB-2026-11-03 M11 closed](../owner-briefs/OB-2026-11-03-m11-closure-handoff-reviewed-and-accepted-m11-is-formally-cl.md)).
  The TDD log row that still said "not accepted" is now marked superseded.

### M12: Audio and sound design foundation
- **Objective and scope:** the `Audio` autoload, buses and settings, ambience, music, effects, the $0 audio pipeline.
  [Roadmap M12](../ROADMAP.md#m12-audio-and-sound-design-foundation).
- **Dependencies:** M11; Q-24, Q-25 ([OB-2026-11-04](../owner-briefs/OB-2026-11-04-owner-decisions-q-24-q-25-and-m12-authorization.md)).
- **Acceptance criteria:** Roadmap M12; the owner's roadmap brief of 2026-11-03.
- **Owner decisions:** third-party audio stays `candidate` until the listening review (ISS-047).
- **Implementation:** Verified. 1,601 cases, 0 failures; 22 mutants caught.
- **Evidence:** [M12 plan §5](../../.claude/plans/m12-audio-foundation.md#5-record-lead-2026-11-04); `tests/m12/`.
- **Known limitations:** ISS-047, ISS-051, ISS-085.
- **Handoff:** not archived.
- **Acceptance and closure:** Closed, 2026-11-04: "I approve M12 for closure … M12 is closed"; accepting M12 does
  not approve individual audio files
  ([OB-2026-11-04-m12](../owner-briefs/OB-2026-11-04-m12-handoff-reviewed-i-approve-m12-for-closure.md)).

### M13: Vertical slice
- **Objective and scope:** one night in the Lowtown Docks integrating narrative, combat, recruitment, politics,
  visuals and audio. [Roadmap M13](../ROADMAP.md#m13-vertical-slice);
  [quest note](../quests/quest_slice_factors_books.md).
- **Dependencies:** M3–M12; Q-04, Q-37, Q-50 (delegated draft), Q-59, no prologue
  ([OB-2026-11-04 five decisions](../owner-briefs/OB-2026-11-04-all-five-decisions.md)).
- **Acceptance criteria:** Roadmap M13 "Done when". The first-time-player test was deferred to M14 (ISS-045).
- **Owner decisions:** the Factor and all new art are `[PROPOSED]` / `candidate` for the M14 review (ISS-039, ISS-048).
- **Implementation:** Verified. 1,724 cases, 0 failures (`reports/m13_final2`); 20 mutants caught; the isolated
  owner-review build verified.
- **Evidence:** [M13 plan §5](../../.claude/plans/m13-vertical-slice.md#5-record); `tests/m13/`;
  `R:\repos\bas-review-sandbox\evidence\verify_20261104\`.
- **Known limitations:** ISS-086–ISS-088.
- **Handoff:** not archived; the owner-review build handoff followed the acceptance.
- **Acceptance and closure:** Owner accepted (implementation), 2026-11-04: "I accept the M13 implementation and its
  reported verification results. The milestone's creative content, art and Factor character remain subject to M14
  review" ([OB-2026-11-04-m13](../owner-briefs/OB-2026-11-04-m13-reviewed-i-accept-the-m13-implementation-and-its-reporte.md)).
  Confirmed by the KB brief, 2026-11-11. The older "not accepted by the owner yet" lines in the M13 plan header and the
  Roadmap M13 section are superseded (the Roadmap line is now marked).

### M14: Scope review, hands-on evaluation and redesign
- **Objective:** the owner's hands-on evaluation of the slice and the redesign it asks for, before main-story
  production. "Make the game intuitive, atmospheric, visually cohesive and enjoyable without requiring the player
  to guess what to do." [Roadmap M14](../ROADMAP.md#m14-scope-review-hands-on-evaluation-and-redesign);
  [M14 plan](../../.claude/plans/m14-ux-redesign.md).
- **Scope:** the owner's base brief and four addenda, plus two related owner briefs:

  | Part | Owner brief | Plan | Implementation | Verification |
  |---|---|---|---|---|
  | Base: the owner's 20 observations (R1–R20) | [OB-2026-11-08 M14 feedback](../owner-briefs/OB-2026-11-08-m14-owner-feedback-ux-redesign-and-vertical-slice-improvemen.md) (2026-11-07 local) | §2–§4, E1–E11 | Verified | QA pass 1 stopped early when addendum 2 arrived; covered by the final full regression |
  | Addendum 1: Adrian's vampire ability set | [OB-2026-11-08 ability addendum](../owner-briefs/OB-2026-11-08-m14-addendum-adrian-s-vampire-ability-set.md) | §4A | Implemented, then largely superseded by addenda 2–3 and the Blood decision | — |
  | Addendum 2: HUD, ability controls, journal, map, polish | [OB-2026-11-08 addendum 2](../owner-briefs/OB-2026-11-08-m14-addendum-2-hud-ability-controls-journal-map-and-gameplay.md) | §4B, F1–F10 | Verified | Independent review (no S1/S2; fixes tested); QA pass 2 (stopped early for addendum 3) |
  | Addendum 3: world awareness, three abilities, notebook, board, motive, notices, dialogue intent, dawn report | [OB-2026-11-08 addendum 3](../owner-briefs/OB-2026-11-08-m14-addendum-3-world-awareness-ability-refinement-journal-na.md) | §4C, G1–G12 | Verified | The 42 integration failures were all stale tests, fixed (ISS-010); the 12 points pass in `tests/m14/qa3_*` (13 cases); independent review (no S1/S2) |
  | The Blood decision (no Blood meter) | [OB-2026-11-08 Blood decision](../owner-briefs/OB-2026-11-08-m14-design-decision-i-want-to-remove-the-blood-resource-mete.md) | §4C G3 | Verified (save version 7) | `tests/m14/blood_removal_test.gd`; the exe smoke test loaded a version-6 save and re-saved it as version 7 |
  | Addendum 4: living characters, personality, reactivity, town identity | [OB-2026-11-11 addendum 4](../owner-briefs/OB-2026-11-11-m14-addendum-4-living-characters-cinematic-personality-world.md) | §4D, H1–H10 | Verified | `tests/m14/qa4_living_test.gd` 11/11 (H1, H3–H7); review: one S2 and two S4, all fixed; three mutants killed ([record](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11)) |
  | The map: illustrated (§4E), then a game-world map (§4F) | [OB map brief](../owner-briefs/OB-2026-11-11-the-current-gravenholm-map-is-visually-unsatisfactory-i-want.md); [OB map rejection](../owner-briefs/OB-2026-11-11-i-am-rejecting-the-latest-map-redesign-it-is-an-improvem.md) | §4E, §4F | Verified (§4F) | 12 map suites 61/61; review findings fixed; exe map check (ISS-127) |
  | Gameplay fun and engagement (13 items, three layers) | [OB fun brief](../owner-briefs/OB-2026-11-11-blood-sovereignty-gameplay-fun-and-engagement-implementation.md) | §4G, F1–F5 | In progress | [REQUIREMENTS.md §10](REQUIREMENTS.md#10-gameplay-fun-and-engagement-m14-4g) |
  | Process: agent and token efficiency | [OB-2026-11-08 efficiency](../owner-briefs/OB-2026-11-08-m14-process-improvement-token-and-agent-efficiency.md) | §4C, §4D teams | Applied | — |
- **Dependencies:** M13 accepted; the owner-review build; the data-safety rules (hidden and silent runs, isolated
  profiles, no production exe).
- **Acceptance criteria:** the owner's 14 criteria (base brief §8), the 12 points (addendum 3 §12), addendum 2's
  mandatory interaction criterion, addendum 4's QA list, and the Roadmap's M14 "Done when" (five questions,
  playtests, time-to-build). Traced in [REQUIREMENTS.md §9](REQUIREMENTS.md#9-owner-approved-ux-decisions-m14).
- **Owner decisions needed:** the Blood reserve (ISS-022), feedable tallyman and loader (ISS-023), a willing donor
  (ISS-024), expression budgets (ISS-026), synthesised-audio classification (ISS-033), the proposed characters and
  canon (ISS-039–ISS-041), tuning and feel (ISS-042), the final ability set (ISS-099), commit authorisation (ISS-001).
- **Implementation status:** Verified (all four addenda), 2026-11-11: full regression 2,202 cases (5 stale tests
  fixed, re-run 29/29); validator 839/0; ledgers valid (non-release); `qa4_living_test` 11/11; the exe smoke test passed
  (09:19 build, including a version-6 save); the owner-review build re-exported at 10:05 and verified in a sandbox
  ([M14 plan §5](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11)). Verified is not accepted.
- **Verification evidence:** [M14 plan §5](../../.claude/plans/m14-ux-redesign.md#5-record); TDD §9
  ["The UX redesign (M14)"](../TECHNICAL_DESIGN_DOCUMENT.md#the-ux-redesign-m14) and its addendum blocks; `tests/m14/`
  (including `qa_*`, `qa2_*`, `qa3_*`, `qa4_*` and `qa_restart/`).
- **Known limitations:** ISS-012, ISS-020–ISS-042, ISS-045–ISS-049, ISS-104–ISS-106 (the handoff's open list), ISS-108, ISS-125.
- **Open gates (all needed before acceptance):** the consolidated handoff (ISS-049); the owner's
  hands-on evaluation of the improved slice; the listening review (ISS-047); the first-time-player test by an
  unfamiliar person (ISS-045); playtests and the "Done when" questions (ISS-046); asset approvals (ISS-048).
- **Handoff:** not yet sent.
- **Acceptance and closure:** **Verified. Not accepted by the owner.** "M14 must remain a genuine owner-evaluation
  and redesign checkpoint. It is not complete until its implementation, verification and owner-review requirements
  are satisfied" (KB brief §7). **Act I must not begin before the owner approves the improved slice** (M14 brief §10;
  addenda 2–4; KB brief §7).

### M15–M17: Main story, Acts I–III
- **Objective and scope:** each act playable start to finish before the next; M17 includes the finale.
  [Roadmap Phase 4](../ROADMAP.md#phase-4-main-story-production).
- **Dependencies:** M14 accepted and the owner's approval of the improved slice; the open Q-xx per act
  ([ISSUES.md §9](ISSUES.md#9-open-q-xx-questions-linked-not-copied)); ISS-095, ISS-097–ISS-099.
- **Acceptance criteria:** Roadmap Phase 4 "Done when (each act)".
- **Implementation:** Not started. **Milestone status:** Planned. No plan files.

### M18: Main story integration, polish and release preparation
- **Scope:** [Roadmap M18](../ROADMAP.md#m18-main-story-integration-polish-and-release-preparation): the three acts as
  one game, the full audio pass, options, accessibility, release builds with only `release-approved` assets, the
  Steam content survey.
- **Dependencies:** M15–M17; Q-23, Q-52; ISS-048, ISS-050.
- **Implementation:** Not started. **Milestone status:** Planned.

### M18A: Optional content
- **Scope:** [Roadmap M18A](../ROADMAP.md#m18a-optional-content-q-56-decided-2026-11-01-only-after-the-main-story-plays-from-start-to-finish).
- **Dependencies:** M15–M17 playable end to end and the M14 review complete (Q-56; the owner's roadmap brief).
- **Implementation:** Not started. **Milestone status:** Planned, deferred.

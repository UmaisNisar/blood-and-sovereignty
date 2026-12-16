<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-03-authorization-m11-vampire-family-simulation. Received: 2026-11-03T03:18:22.418Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# Authorization: M11 — Vampire Family Simulation

M10 is formally accepted and closed. I authorize you to begin and complete the full M11 milestone.

Use the existing Roadmap and TDD as the source of truth. Follow the five-stage M11 scope proposed in the M10 closure handoff.

## 1. Autonomous execution

Complete all five stages in sequence without requesting routine approval between stages.

You have authority to make ordinary technical and implementation decisions within the approved scope.

Do not expand M11 into a grand-strategy or management simulation. The objective is a lightweight, deterministic political simulation that makes Gravenholm and its four vampire families feel politically alive.

Escalate only consequential creative/canon decisions, irreversible or risky actions, spending, major architectural changes outside the approved scope, or decisions that materially change established game design.

## 2. Parallel agents

Use multiple agents/subagents where they provide meaningful speed or independent verification.

- **Coordinator:** owns M11, task allocation, integration and milestone completion.
- **Implementation agents:** work independently on clearly separated systems and files.
- **QA agent:** owns focused tests, integration testing and real-game QA.
- **Documentation agent:** updates the GDD, TDD, decision log, Roadmap, CLAUDE.md and relevant templates.
- **Independent reviewer:** checks architecture, correctness, deterministic behaviour, save integrity, edge cases and regressions.

Avoid overlapping file ownership, duplicate test suites and redundant reviews. The coordinator owns final integration and consolidated reporting.

## 3. M11 implementation stages

### Stage 1 — Foundation
- Implement the `Factions` state.
- Introduce save version 6.
- Test migration using genuine M10 saves captured before M11 changes.
- Implement the dawn processing order defined in TDD §8.3.
- Ensure political consequences are queued and applied at dawn.
- Add the approved condition that reads the player's intelligence level.
- Reassess the technical debt in `night_cycle.gd` and direct roster autoload coupling.

**Architecture requirement:** Extract dawn-processing responsibilities from `night_cycle.gd` where this improves separation of concerns. Prefer explicit dependencies for roster and faction state where practical. Keep this refactoring targeted; do not redesign unrelated systems.

### Stage 2 — Political simulation
- Implement deterministic `FamilyTurn` processing.
- Start with approximately six authored test events.
- Implement event attribution.
- Implement one test key figure with at least three distinct approaches.
- Implement assassination tiers, leadership replacement and succession crises.
- Ensure the four families remain relevant through the simulation.
- Keep test families and figures explicitly greybox and non-canon.

### Stage 3 — Reputation and Civilian Harm
- Implement the approved reputation and Civilian Harm interactions.
- Connect Civilian Harm changes to recruit loyalty using M10's established loyalty rules.
- Preserve the established distinctions between actual harm, deliberate use of innocents as leverage, and threats without harm or leverage.
- Preserve Seraphina's established hard lines.
- Do not introduce a visible morality meter.

### Stage 4 — Presentation
- Implement the politics map/table.
- Present intelligence using the established three qualitative levels of detail.
- Integrate political rumours into the dawn report.
- Add appropriate debug controls.
- Keep raw family simulation attributes hidden from the player.

### Stage 5 — Balance and verification
Run a deterministic headless balance simulation over a meaningful number of nights and representative event sequences.

Verify:
- No unintended family elimination.
- Attributes remain within their intended ranges.
- No runaway feedback loops.
- Succession and leadership replacement behave consistently.
- Political consequences resolve in the correct dawn order.
- Repeated identical inputs produce identical results.
- Save/load and migration preserve simulation state.

Do not create excessive complexity or hundreds of unnecessary simulation events.

## 4. Established testing policy — mandatory

Testing must provide confidence without becoming a separate project.

Use the five verification levels:

1. Fast focused unit tests, static analysis and validators during development.
2. Integration tests for changed system interactions, dawn processing and save/load/migration.
3. Real-game QA for critical gameplay scenarios using simulated input.
4. Selective risk-based mutation testing only for critical new logic. No exhaustive mutation campaign.
5. One complete automated regression run at milestone completion.

Reuse accepted M1–M10 evidence. Do not redundantly retest unchanged systems.

Do not weaken or remove tests or acceptance criteria to improve metrics. Report intentionally untested areas honestly.

Mutation testing must happen after implementation settles, in an isolated copy. Never allow mutation work to interfere with normal development or user saves.

The QA agent owns executable tests and real-game QA. The independent reviewer should focus on correctness, architecture, integrity and missing edge cases rather than duplicating QA.

## 5. Canon and scope restrictions

- All new family and key-figure test content must be explicitly marked greybox/non-canon.
- Do not invent permanent family leaders, key-figure identities, backstories or other narrative canon.
- Do not introduce random betrayal or hidden probability systems.
- Preserve Q-60: only defectors can betray through authored conditions, with warning signs first; betrayal never kills and return requires an explicitly authored storyline.
- Preserve all previously approved vampire rules, recruitment rules, dialogue architecture and story decisions.
- Do not implement the M12 vertical slice, audio system or main-story acts.
- Do not begin optional side quests.
- Do not commit anything.

## 6. User save protection

The user's actual Godot save directory must never be used for development, automated tests, probes, simulations or QA.

Use isolated test save directories for all game runs. Do not open, overwrite, restore, rename or delete the user's real saves or backups.

## 7. Documentation and completion

Update relevant documentation throughout implementation:
- GDD
- TDD
- Decision log
- Roadmap
- CLAUDE.md
- Relevant system and content templates

Preserve existing decisions and record any new technical decisions accurately.

At the end, provide one consolidated M11 handoff containing:

1. Summary of all five stages.
2. Systems and files delivered.
3. Architecture decisions and any debt carried forward.
4. Test totals and validator results.
5. Real-game QA scenarios and results.
6. Save migration and restart-test evidence.
7. Selective mutation-testing results.
8. Independent review findings and their resolution.
9. Remaining limitations and untested areas.
10. Confirmation that nothing was committed and M12 has not started.

Do not ask me to play or manually inspect intermediate builds. I will review the actual game when the planned full-game/vertical-slice review takes place.

**Begin M11 now and work autonomously through its completion.**

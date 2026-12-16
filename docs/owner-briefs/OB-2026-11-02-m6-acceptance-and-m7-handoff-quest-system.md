<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-02-m6-acceptance-and-m7-handoff-quest-system. Received: 2026-11-02T14:06:07.099Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# M6 Acceptance and M7 Handoff — Quest System

M6 is accepted.

I have reviewed the handoff and accept M6 based on its implementation, 494/494 automated tests, two-process restart test, real-game QA, corruption testing, independent review and clean validation.

M5 and M6 are now accepted. Manual visual review, gameplay feel and physical-controller testing remain deferred until the complete game is built.

## Part 1 — Close M6

1. Ensure M6 is marked complete in the Roadmap with its acceptance evidence.
2. Preserve the two-process restart test and corruption/recovery test results.
3. Keep all known limitations documented.
4. Preserve the current save architecture and migration mechanism.
5. Do not delete the user's autosave or other personal game data.
6. Do not delete the test-copy folders unless explicitly authorized.
7. Do not commit anything.

The first real save-format migration is expected when M7 introduces quest persistence. Treat backward compatibility with existing M6 saves as a requirement.

## Part 2 — Begin M7: Quest System

Before implementation, inspect the actual Roadmap and all relevant documentation to establish the precise M7 scope and acceptance criteria.

Read:
- `CLAUDE.md`
- Roadmap
- Game Design Document
- Technical Design Document
- Narrative Bible
- Quest and dialogue templates
- Existing GameState implementation
- Dialogue Manager integration and consequence bridge
- SaveManager and migration architecture
- Existing content registries and tests
- Open design questions, especially Q-20

Do not invent a new architecture when an existing approved design already covers the requirement.

### Critical prerequisite: Q-20

Q-20 must be resolved before implementing M7's evidence and item-condition functionality.

Inspect the existing question, surrounding documentation and any prior decisions.

- If the answer is already documented, implement that decision.
- If it remains unresolved, determine whether it can be settled consistently with the approved design.
- Do not invent item or inventory behavior that would constrain later systems without authorization.
- Escalate only if a genuinely consequential design decision cannot be resolved from existing documentation.

The quest system must integrate with the approved dialogue condition/effect architecture. Do not create a competing consequence system.

## Part 3 — Mandatory multi-agent execution

Use multiple Claude Code agents/subagents working in parallel to accelerate implementation.

The coordinator owns milestone execution, architecture, shared contracts, integration and final validation.

Delegate independent workstreams, adapting the team to the actual workload:

**Agent 1 — Quest architecture**
- Quest definitions and runtime state.
- Quest lifecycle and status transitions.
- Quest registry and validation.
- Reusable quest infrastructure.

**Agent 2 — Objectives and progression**
- Objective tracking.
- Completion and failure conditions.
- Prerequisites and dependencies.
- Multi-step progression.
- Objective state persistence.

**Agent 3 — Dialogue and consequence integration**
- Quest conditions and effects.
- Branching approaches.
- Dialogue-driven progression.
- Recorded choices and persistent consequences.
- Integration through the existing dialogue bridge.

**Agent 4 — Save integration**
- Quest-state serialization.
- M6 save-format migration.
- Backward compatibility.
- Corruption and migration testing.

**Agent 5 — QA and independent testing**
- Unit tests.
- Integration tests.
- Real-game quest scenarios.
- Branching and persistence tests.
- Migration and regression testing.

**Agent 6 — Documentation**
- TDD.
- Roadmap.
- GDD.
- Narrative Bible and quest templates where appropriate.
- CLAUDE.md and implementation plan.

Use an independent code reviewer for architecture, integration, regressions and quality.

### Parallel-work rules

- Establish interfaces and shared contracts before parallel implementation.
- Assign explicit file ownership.
- Avoid multiple agents editing the same files.
- Do not let QA deliberately break files while implementation is still underway.
- Finish implementation and integration before mutation testing.
- Run destructive tests in isolated project copies.
- Verify final integrated files after all agents finish.
- The coordinator independently runs the complete test suite and validator.

Use as many agents as useful, but avoid unnecessary coordination overhead.

## Part 4 — Quest design requirements

Follow the approved player-driven dialogue and branching quest architecture.

The system should support:
- Quest definitions and runtime instances.
- Quest prerequisites and availability.
- Multiple objectives and progression.
- Quest completion and failure.
- Persistent quest states.
- Quest approaches and outcomes.
- Dialogue-driven quest progression.
- Item/evidence conditions where approved by Q-20.
- Consequence bundles.
- Persistent choice tags.
- Save/load restoration.
- Reusable content definitions and validation.

### Player agency

Player choices must be meaningful from the beginning of quest design.

Support the approved three levels of variation:

1. Dialogue variations.
2. Different approaches to completing a quest.
3. Major narrative branches where explicitly authored.

Use branching approaches with convergence where appropriate. Do not duplicate entire quests unnecessarily.

Choices may affect:
- Available information.
- Quest approaches.
- NPC attitudes.
- Allies and enemies.
- Recruitment opportunities when that system exists.
- Political consequences when that system exists.
- Later dialogue and story outcomes.

Only implement consequences that are explicitly authored. Do not add hidden random outcomes, generic morality scores or automatic consequences based merely on dialogue tone.

Keep the existing architecture's distinction between immediate story effects and political effects applied at dawn.

### Main-story-first scope

This milestone builds the quest infrastructure needed for the main story.

Do not start producing optional side quests.

The main story, essential recruitment and operations advancing the central conflict belong to the main-story scope. Optional operations remain deferred until the main story is playable end-to-end and the M13 scope review has taken place.

Build a reusable quest system without prematurely implementing the entire narrative.

Do not invent canon, character identities, story outcomes or unresolved narrative decisions.

## Part 5 — Save-system integration

M7 introduces the first real save-format evolution.

Requirements:
- Add quest persistence to the existing save format.
- Implement a real version-to-version migration from M6 saves.
- Preserve existing player state, story flags, choices, attitudes, checkpoint and play time.
- Test migration using genuine M6-format fixtures.
- Test both successful and invalid migrations.
- Do not silently discard existing progress.
- Validate all quest data before applying it to runtime state.
- Preserve the existing atomic-save and backup-recovery behavior.

Do not add speculative fields for future systems that do not yet exist.

## Part 6 — Testing and quality

Test:
- Quest creation and availability.
- Prerequisites.
- Objective progression.
- Completion and failure.
- Multiple quest approaches.
- Branching and convergence.
- Dialogue integration.
- Evidence/item conditions according to Q-20.
- Consequence bundles.
- Persistent choice records.
- Save/load restoration.
- M6-to-M7 migration.
- Invalid or corrupted quest data.
- Existing M3–M6 regression scenarios.

Include real-game QA using the actual main scene and simulated input.

Tests should prove that the implemented behavior works, not merely that code paths execute. Use deliberate mutation testing in isolated copies once implementation has settled.

## Part 7 — Autonomy and scope control

Complete the entire M7 milestone autonomously.

Make routine technical decisions independently.

Do not ask me to inspect intermediate builds, screenshots or individual features.

Manual playtesting and visual review remain deferred until the complete game is built.

Escalate only:
- Consequential unresolved canon or narrative decisions.
- Major architectural changes.
- New external dependencies.
- Paid tools or spending.
- Irreversible or risky actions.
- Decisions outside the approved scope.

Do not commit anything without separate authorization.

Do not start M8.

## Part 8 — Final consolidated handoff

When M7 is complete, provide one consolidated report containing:

- Completed deliverables.
- Agent assignments and contributions.
- Quest architecture and runtime model.
- Quest progression and branching capabilities.
- Dialogue and consequence integration.
- Q-20 resolution and implementation.
- M6-to-M7 save migration details.
- Backward compatibility results.
- Automated test results.
- Real-game QA results.
- Mutation testing results.
- Independent review findings and resolutions.
- Validator and release-ledger results.
- Files created and modified.
- Known limitations and deferred work.
- Confirmation that optional side quests were not prematurely developed.
- Confirmation that M7 acceptance criteria are satisfied.
- Recommendation on whether M7 is ready to close.

**The objective is to establish a robust, reusable, player-driven quest system that supports the main story without prematurely building optional content or future game systems.**

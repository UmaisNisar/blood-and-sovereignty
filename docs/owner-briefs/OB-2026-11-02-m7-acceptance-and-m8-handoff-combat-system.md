<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-02-m7-acceptance-and-m8-handoff-combat-system. Received: 2026-11-02T15:51:42.766Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# M7 Acceptance and M8 Handoff — Combat System

M7 is accepted.

Q-20 is now explicitly confirmed by the owner. Update every relevant document from "decided by the lead, for the owner's confirmation" to the project's established/approved decision status.

## Part 1 — Close M7

1. Mark M7 complete in the Roadmap.
2. Record the 730/730 test results and real-game QA evidence.
3. Preserve the genuine M6 save fixtures and M6-to-M7 migration tests.
4. Preserve all known limitations and deferred visual-review items.
5. Record Q-20 as confirmed:

   - Evidence and key items only.
   - Binary possession: held or not held.
   - No quantities, loot, crafting, equipment, consumables or item use.
   - Items change only through authored consequences.
   - Money remains deferred to M9 (HQ).
   - Money effects remain excluded.

6. Ensure Q-20 is consistent across the TDD, GDD, Q-53, inventory documentation, quest templates and other references.
7. Do not introduce additional inventory mechanics.
8. Do not commit anything.

## Part 2 — Dialogue Manager housekeeping

The owner requested that the Dialogue Manager update check be disabled.

With the Godot editor closed, update:

`%APPDATA%\Godot\app_userdata\Blood & Sovereignty\dialogue_manager_user_config.json`

Set:

`"check_for_updates": false`

Verify that the setting is saved correctly.

Do not modify other settings unnecessarily.

Do not delete any of the listed test-copy user-data folders. Their deletion was optional, not authorized.

## Part 3 — Begin M8: Combat System

Proceed directly to M8.

Before implementation, inspect the actual Roadmap and project documentation to establish the exact M8 scope and acceptance criteria.

Read:
- `CLAUDE.md`
- Roadmap
- Game Design Document
- Technical Design Document
- Art Bible
- Narrative Bible
- Existing player movement and animation architecture
- Existing camera and world systems
- GameState and consequence architecture
- SaveManager and migration system
- Enhanced Senses implementation
- Input and controller architecture
- Existing tests and milestone plans

Do not invent a different combat design if an approved design already exists.

## Part 4 — Combat design boundaries

The approved game design calls for accessible, skill-based real-time combat.

The intended combat foundation includes:
- Basic melee attacks.
- Dash/evasion.
- Blood projectile.
- Shadow ability.
- Enhanced Senses integration.
- Feeding and health.
- A small, controlled ability set (approximately 4 abilities, with 5–6 as the maximum).

Combat should be meaningful without dominating the experience.

The overall target is approximately 25–35% combat gameplay time.

Combat must support the broader identity of Blood & Sovereignty: a gothic action-adventure RPG with exploration, political intrigue, player-driven dialogue and a central romance narrative.

Do not turn the game into a combat-heavy action game or introduce unnecessary complexity.

### Important boundaries

- Do not build a large enemy roster prematurely.
- Do not introduce elaborate equipment, loot or crafting systems.
- Do not introduce a skill-tree system unless the approved documentation explicitly requires it.
- Do not add money or inventory mechanics beyond Q-20.
- Do not introduce a generic morality or alignment system.
- Do not implement recruitment or faction simulation prematurely.
- Do not invent story canon or abilities that conflict with the established design.

Preserve responsive movement and the pixel-perfect camera.

Combat should integrate naturally with the existing world, interaction and game-state architecture.

## Part 5 — Mandatory multi-agent execution

Use multiple Claude Code agents/subagents working in parallel.

The coordinator owns architecture, shared interfaces, task allocation, integration and final validation.

Delegate independent workstreams, adapting them to the actual M8 scope:

**Agent 1 — Combat architecture**
- Combat state and core architecture.
- Damage and health interfaces.
- Combat event handling.
- Reusable combat components.

**Agent 2 — Player attacks and abilities**
- Basic melee.
- Dash/evasion.
- Blood projectile.
- Shadow ability.
- Enhanced Senses integration, where required.

**Agent 3 — Enemies and AI**
- Enemy state machines.
- Detection and aggro.
- Enemy attacks.
- Damage responses and defeat behavior.
- Appropriate enemy variations within M8 scope.

**Agent 4 — Combat presentation**
- Combat animations and feedback.
- Hit detection visualization.
- Damage indicators and effects.
- UI elements required by the approved design.
- Use approved assets where available; do not silently approve new artwork.

**Agent 5 — QA**
- Combat unit and integration tests.
- Hit detection and damage tests.
- Ability behavior.
- Enemy AI scenarios.
- Real-game combat scenarios.
- Regression and performance tests.

**Agent 6 — Documentation**
- TDD.
- Roadmap.
- GDD.
- Art Bible.
- CLAUDE.md and implementation plan.

Use an independent reviewer for integration, architecture, regressions and quality.

### Parallel execution rules

- Establish shared interfaces before parallel implementation.
- Assign explicit file ownership.
- Avoid simultaneous edits to shared files.
- Finish implementation and integration before destructive mutation testing.
- Run mutation testing only in isolated project copies after implementation has settled.
- Verify final integrated files after all agents finish.
- The coordinator independently runs the complete test suite and validator.

Use as many agents as genuinely useful without creating unnecessary coordination overhead.

## Part 6 — Save and game-state integration

Combat introduces additional runtime state, including health and potentially Blood resources.

Inspect the approved design to determine exactly what must persist.

Do not assume every transient combat value belongs in a save file.

If M8 requires a save-format change:
- Implement a proper versioned migration.
- Preserve all existing M7 data.
- Test genuine previous-version fixtures.
- Test migration failure and corrupted data.
- Validate all sections before applying any state.
- Preserve atomic saves and backup recovery.

Do not introduce speculative fields for future systems.

## Part 7 — Testing and acceptance

Test all implemented mechanics in the actual game.

Include:
- Melee hit detection.
- Damage application.
- Enemy health and defeat.
- Player damage and health.
- Dash/evasion behavior.
- Blood projectile behavior.
- Shadow ability behavior.
- Enhanced Senses interactions.
- Feeding and Blood/health behavior according to the approved design.
- Enemy detection and combat states.
- Combat boundaries and collision.
- Input responsiveness.
- Controller simulation.
- Save/load integration, if applicable.
- Regression tests for M3–M7.

Test both successful and failure scenarios.

Use real-game QA with simulated input. Do not rely on static code inspection alone.

Run deliberate mutation testing in isolated copies once implementation has settled.

Do not claim physical-controller testing unless an actual controller was connected.

## Part 8 — Autonomy and full-game review

Complete M8 autonomously.

I will not manually inspect individual milestone builds or playtest intermediate systems. Manual visual review, movement feel and physical-controller testing remain deferred until the complete game is built.

Make routine technical and implementation decisions independently.

Escalate only:
- Consequential unresolved design or canon decisions.
- Major architectural changes.
- New external dependencies.
- Spending or paid tools.
- Irreversible or risky actions.
- Decisions outside the approved scope.

Do not interrupt development for routine approvals or progress updates.

Do not commit anything without separate authorization.

Do not start M9.

## Part 9 — Final consolidated handoff

When M8 is complete, provide one consolidated report containing:

- Completed deliverables.
- Agent assignments and contributions.
- Combat architecture.
- Implemented abilities and mechanics.
- Enemy behavior and AI.
- Health and Blood resource behavior.
- Save integration and migrations, if applicable.
- Automated test results.
- Real-game QA results.
- Mutation testing results.
- Independent review findings and resolutions.
- Validator and release-ledger results.
- Files created and modified.
- Known limitations and deferred work.
- Confirmation that M8 acceptance criteria are satisfied.
- Recommendation on whether M8 is ready to close.

**The objective is to deliver a compact, responsive and reusable combat foundation that supports the game's action-adventure identity without allowing combat complexity to overwhelm exploration, narrative and political gameplay.**

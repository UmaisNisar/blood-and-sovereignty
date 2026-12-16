<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-11-blood-sovereignty-project-knowledge-base-and-governance-fram. Received: 2026-11-11T14:42:43.451Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# Blood & Sovereignty — Project Knowledge Base and Governance Framework

I want you to establish a comprehensive, maintainable knowledge base and governance framework for the entire Blood & Sovereignty project.

This is a foundational project-management and knowledge-management initiative.

We have accumulated substantial work across M1–M14, including:
- Game design and narrative canon.
- Worldbuilding and character definitions.
- Vampire rules and supernatural abilities.
- Gameplay systems and architecture.
- Combat, stealth, recruitment and faction simulation.
- Dialogue, quests and investigation.
- Audio and visual direction.
- Art production and asset licensing.
- UI/UX decisions.
- Save architecture and data integrity.
- Testing and quality assurance.
- Milestone plans, handoffs and owner decisions.
- Development workflow and agent governance.

I want all this knowledge organized, authoritative, searchable and maintainable.

**The objective is to make Claude and future developers capable of understanding the project accurately without relying on conversation history or repeatedly rediscovering established decisions.**

Do not start by creating hundreds of empty documentation files. First audit what exists, understand the project and design the knowledge structure around the actual information.

---

# 1. Establish a single source of truth

Create a clearly defined documentation hierarchy.

The hierarchy must distinguish:

1. Owner-approved decisions and canon.
2. Current approved game design.
3. Current technical architecture.
4. Implemented and verified behaviour.
5. Milestone plans and acceptance criteria.
6. Proposals awaiting owner approval.
7. Historical decisions and superseded designs.
8. Known limitations and unresolved questions.

Every document must make its authority and status clear.

When two documents disagree, Claude must know which one takes precedence and how to resolve the discrepancy.

Do not silently treat an old proposal as an approved decision.

Do not allow a newer implementation document to accidentally overwrite established narrative canon.

Create an explicit precedence policy.

---

# 2. Create the knowledge base

Organize documentation into logical domains.

Use the existing repository structure where sensible. Avoid unnecessary restructuring.

The knowledge base should cover at least the following.

## A. Project foundation

- Game overview and identity.
- Genre and design pillars.
- Target platform.
- Visual and audio identity.
- Scope and intended experience.
- Core gameplay loop.
- Design inspirations and boundaries.
- Budget and licensing constraints.
- Long-term development vision.

## B. Narrative and world canon

- Gravenholm history and geography.
- Setting and historical era.
- Vampire families and their identities.
- Vampire rules and limitations.
- Protagonist: Adrian Vale.
- Clara and her narrative significance.
- Seraphina and relationship rules.
- Supporting characters.
- Main-story structure.
- Narrative themes.
- Dialogue principles.
- Established character relationships.
- Permanent and reversible story decisions.

Clearly distinguish established canon from proposed characters, events and narrative content.

## C. Gameplay design

Document the intended behaviour and current implementation of:

- Player movement.
- Combat.
- Stealth.
- Blood Veil.
- Enhanced Senses.
- Blood Feeding.
- Health and resource systems.
- Enemy behaviour and perception.
- NPC behaviour and routines.
- Dialogue and conversation state.
- Quests and objectives.
- Investigation and evidence.
- Journal and documents.
- Pocket items.
- World exploration.
- Map and territorial intelligence.
- Headquarters.
- Recruitment and loyalty.
- Vampire family simulation.
- Operations and political manipulation.
- Night cycle and dawn reports.
- Save/load and progression.

For each system, document:
- Purpose.
- Player-facing behaviour.
- Rules and constraints.
- Technical implementation.
- Dependencies.
- Interactions with other systems.
- Current status.
- Known limitations.
- Relevant tests.
- Future design considerations.

Do not describe planned functionality as implemented functionality.

## D. Technical architecture

Document:
- Godot version and configuration.
- Project structure.
- Autoloads and responsibilities.
- Scene architecture.
- Script ownership and dependencies.
- Game state management.
- Save system and migrations.
- Dialogue integration.
- Audio architecture.
- Input and controller support.
- UI architecture.
- Content and data pipelines.
- Asset validation.
- Export and packaging.
- Testing architecture.

Include diagrams where they materially help explain dependencies and data flows.

Do not duplicate entire source files into documentation. Document interfaces, responsibilities and architectural decisions.

## E. Art and presentation

Document:
- Pixel-art standards.
- Resolution and grid.
- Palette.
- Asset production pipeline.
- Character design.
- Environment design.
- Animation requirements.
- Visual effects.
- Lighting.
- UI design language.
- Typography.
- Map design.
- Audio direction.
- Asset licensing and provenance.
- Candidate and approved asset status.

Preserve the established cozy-gothic direction and the larger vision of Gravenholm as a beautiful, inhabited European town.

## F. Testing and quality

Document the established five-level testing policy:

1. Fast checks.
2. Integration testing.
3. Real-game QA.
4. Selective risk-based mutation testing.
5. Full regression.

Include:
- Test ownership.
- QA expectations.
- Save-data isolation.
- Exported-build verification.
- Controller and keyboard testing.
- Known limitations.
- Regression evidence.
- Rules against weakening tests.
- Rules against redundant testing.

Preserve accepted evidence for unchanged systems rather than requiring repeated full audits.

---

# 3. Create an Architecture Decision Record system

Introduce an ADR system for significant technical and design decisions.

Every important decision should have:

- Unique ID.
- Title.
- Date.
- Status.
- Context and problem.
- Decision.
- Rationale.
- Alternatives considered.
- Consequences and trade-offs.
- Affected systems.
- Related requirements.
- Superseding decision, if applicable.

Statuses should distinguish:
- Proposed.
- Accepted.
- Rejected.
- Superseded.
- Deferred.

Include existing significant owner-approved decisions in the system where they can be reliably reconstructed from repository documentation and decision records.

Do not invent dates, approval status or rationale when evidence is missing.

Preserve existing decision identifiers such as Q-04, Q-24, Q-25 and other established identifiers. Do not renumber them.

Historical decisions should remain accessible even when superseded.

---

# 4. Establish owner decision governance

I am the final authority on creative direction and major project decisions.

Claude is responsible for implementation, technical execution, testing, integration and documentation.

Establish explicit decision categories.

## Category 1 — Owner approval required

Examples:
- Changes to established story canon.
- Character deaths, identities and relationships.
- Major narrative outcomes.
- Fundamental vampire rules.
- Changes to the game's genre or identity.
- Major scope changes.
- New paid dependencies or spending.
- Changes to the established $0 budget.
- Irreversible or risky data operations.
- Major architecture changes with significant long-term consequences.
- Changes to owner-approved creative decisions.

These require explicit approval.

## Category 2 — Claude may decide autonomously

Examples:
- Routine bug fixes.
- Internal implementation details.
- Small performance improvements.
- Code organization where architecture is preserved.
- Test improvements.
- UI implementation details within the approved visual direction.
- Animation refinements within approved art standards.
- Documentation improvements.
- Non-canonical content adjustments.

Claude should make reasonable decisions and report them rather than interrupting me for routine approvals.

## Category 3 — Proposal required

For consequential decisions that are not already covered by approved rules:

- Explain the issue.
- Present a recommended solution.
- Explain alternatives and trade-offs.
- Identify affected systems and milestones.
- Wait for owner approval when the decision affects canon, scope or other reserved authority.

Avoid unnecessary approval loops.

---

# 5. Establish change management

Any meaningful change to an established system should have traceability.

Define a process:

1. Identify the requirement or problem.
2. Identify affected systems and documentation.
3. Check existing approved decisions.
4. Assess dependencies and regressions.
5. Determine whether owner approval is required.
6. Implement the change.
7. Test it.
8. Update relevant documentation.
9. Update the decision record if necessary.
10. Report the final state.

Changes must not be documented as complete before implementation and verification.

When requirements change, update the authoritative documents and clearly mark old material as superseded.

Avoid maintaining multiple competing versions of the same design.

---

# 6. Agent governance and development workflow

Formalize the development workflow for Claude Code and its subagents.

## Coordinator

One coordinator owns:
- Milestone execution.
- Task allocation.
- Shared context.
- Integration.
- Conflict resolution.
- Final validation.
- Consolidated reporting.

## Implementation agents

- Work only on assigned responsibilities.
- Receive focused context.
- Have explicit file ownership.
- Avoid editing shared files without coordination.
- Report concise implementation results.

## QA agent

- Owns executable tests and real-game QA.
- Tests the actual exported game where required.
- Reuses accepted evidence for unchanged systems.
- Never accesses real user saves or settings.

## Documentation agent

- Updates affected documentation.
- Maintains decision records.
- Ensures implementation and documentation agree.
- Avoids duplicating existing information.

## Independent reviewer

- Reviews architecture, correctness, security, integrity and regressions.
- Receives relevant implementation context.
- Does not repeat entire audits unnecessarily.

## Efficiency governance

Formalize our existing requirement to avoid excessive agent spawning and duplicated context.

- Use agents only where parallel work is genuinely beneficial.
- Typical target: 5–8 active agents including coordinator and support roles, adjusted to actual complexity.
- Avoid recursive delegation without justification.
- Avoid repeated full-project exploration.
- Share concise findings.
- Control large test logs and reports.
- Do not optimize for agent count, token count or test count.
- Optimize for finished game quality per unit of effort.

---

# 7. Milestone governance

Create a canonical milestone register.

Preserve the approved roadmap:

| Milestone | Scope |
|---|---|
| M1–M9 | Foundations and core gameplay systems |
| M10 | Recruitment and loyalty |
| M11 | Vampire Family Simulation |
| M12 | Audio & Sound Design Foundation |
| M13 | Vertical Slice |
| M14 | Scope Review, Hands-on Evaluation & Redesign |
| M15 | Main Story: Act I |
| M16 | Main Story: Act II |
| M17 | Main Story: Act III |
| M18 | Main Story Integration, Polish & Release Preparation |
| M18A | Optional Content |

M1–M13 are completed and accepted according to the existing roadmap.

M14 is currently in progress.

M14 must remain a genuine owner-evaluation and redesign checkpoint. It is not complete until its implementation, verification and owner-review requirements are satisfied.

Do not begin Act I until I explicitly approve the improved vertical slice.

For every milestone, record:
- Objective.
- Scope.
- Dependencies.
- Acceptance criteria.
- Owner decisions required.
- Implementation status.
- Verification evidence.
- Known limitations.
- Handoff.
- Acceptance and closure status.

Do not confuse implementation completion with owner acceptance.

---

# 8. Requirements traceability

Introduce a lightweight requirements traceability system.

Important requirements should link to:
- Their source decision or owner instruction.
- Relevant design documentation.
- Implementation location.
- Tests.
- Milestone.
- Acceptance status.

This is particularly important for:
- Narrative canon.
- Character relationship rules.
- Vampire mechanics.
- Save integrity.
- Recruitment consent.
- Family simulation.
- Civilian Harm.
- Asset licensing.
- Owner-approved UX decisions.

Do not create a heavyweight enterprise requirements database. Markdown-based traceability is sufficient.

---

# 9. Known issues and unresolved decisions register

Create a central register for:
- Known bugs.
- UX problems.
- Technical debt.
- Artistic concerns.
- Unapproved assets.
- Proposed characters.
- Open creative decisions.
- Deferred features.
- External dependencies.
- Accepted limitations.

Every item should have:
- Unique identifier.
- Description.
- Category.
- Priority.
- Status.
- Affected systems.
- Relevant milestone.
- Owner approval requirement, if any.

Do not close an issue simply because it was documented or assigned.

Distinguish between:
- Open.
- In progress.
- Fixed, awaiting verification.
- Verified.
- Accepted limitation.
- Deferred.
- Rejected.

---

# 10. Project onboarding and Claude operating instructions

Update CLAUDE.md so it becomes the concise entry point to the knowledge base.

It should explain:
- What the project is.
- Where authoritative documentation lives.
- Which documents must be consulted for which tasks.
- The authority hierarchy.
- Owner approval requirements.
- Agent governance.
- Testing rules.
- Data protection.
- Budget and licensing rules.
- Commit restrictions.
- Milestone workflow.

Do not turn CLAUDE.md into a massive encyclopedia.

A new Claude session should be able to understand where to find the relevant information and what rules it must follow.

Create a concise project onboarding guide for a new developer or agent.

It should explain how to navigate the repository and understand the game without reading every document.

---

# 11. Knowledge integrity and validation

The knowledge base itself must be maintained and validated.

Create lightweight automated checks where useful.

Examples:
- Broken internal documentation links.
- Duplicate decision identifiers.
- Invalid milestone references.
- Missing status metadata.
- Unresolved references.
- Conflicting authority declarations.
- Stale documentation where implementation has changed.

Do not introduce unnecessary dependencies or paid services.

Avoid automatically rewriting documentation simply because a validator detects a difference. Report issues for deliberate reconciliation.

The knowledge base must remain useful, not become another project that consumes development time.

---

# 12. Audit and migration requirements

Before implementation:

1. Audit all existing documentation.
2. Inspect existing GDD, TDD, narrative bible, art bible, roadmap, CLAUDE.md, milestone plans, decision records and relevant implementation documentation.
3. Identify duplicated, conflicting, obsolete and missing information.
4. Determine which existing documents should remain authoritative.
5. Design the documentation structure.
6. Prepare a concise migration plan.

Then implement the framework.

Important safeguards:

- Preserve historical records.
- Preserve established decision IDs.
- Do not delete useful documentation.
- Do not invent owner approvals.
- Do not silently reconcile conflicting canon.
- Mark uncertain information explicitly.
- Preserve the current implementation.
- Do not change game behaviour as part of this initiative unless documentation reveals a genuine critical safety or integrity issue requiring owner approval.

The existing knowledge must be reorganized and linked, not casually rewritten from memory.

---

# 13. Final handoff

When complete, provide one consolidated report containing:

1. Knowledge base structure.
2. Governance structure.
3. Source-of-truth hierarchy.
4. ADR system and migrated decisions.
5. Owner approval matrix.
6. Agent operating rules.
7. Milestone register.
8. Requirements traceability approach.
9. Known issues and open decisions register.
10. CLAUDE.md changes.
11. Validation performed.
12. Missing or contradictory information that still requires my decision.

Include the paths to the key entry-point documents.

Do not start another game-development milestone during this work.

Do not commit anything.

Continue to follow all existing save-data protections. Never access real user saves or settings.

Use a small, focused team. This is a documentation and governance task, not a reason to spawn dozens of agents.

**Final objective:** Blood & Sovereignty must have a reliable institutional memory. A new Claude session or developer should be able to understand what the game is, what decisions have been made, what is implemented, what is still proposed, how the project is governed and what work should happen next—without depending on the original conversation history.

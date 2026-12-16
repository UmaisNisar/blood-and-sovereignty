<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-02-m4-player-movement-and-world-foundation. Received: 2026-11-02T03:43:23.615Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# M4 — Player Movement and World Foundation

You are authorized to begin and complete the entire M4 milestone for Blood & Sovereignty.

**Execution requirement: Use multiple Claude Code agents/subagents working in parallel to accelerate development.** Do not perform the entire milestone sequentially when independent work can be delegated.

## 1. Project context

Completed:
- M1: Project foundation and design documentation.
- M2: Godot technical trial.
- M3: Art direction, art pipeline, Adrian sprites, animations, environment assets and test scene.
- Player-driven dialogue and branching quest design has been documented and committed separately.

Git history:
- `8603188` — M3 completion.
- `ae14c42` — Player-driven dialogue and branching quests.

Current branch: `development`.

Before starting, inspect the actual Git state. Do not assume the working tree is clean.

Read:
- `CLAUDE.md`
- `docs/ROADMAP.md`
- `docs/ART_BIBLE.md`
- `docs/TECHNICAL_DESIGN_DOCUMENT.md`
- Relevant GDD sections.
- M2 and M3 technical decisions.
- Existing project structure and tests.

Preserve all approved decisions and existing functionality.

## 2. Mandatory multi-agent execution

Use a coordinator-and-specialist approach.

The coordinator owns milestone execution, architecture decisions, task allocation, integration and final validation.

Delegate independent work to multiple agents:

**Agent 1 — Player movement and animation**
- Eight-direction movement.
- Movement normalization.
- Collision integration.
- Idle/walking animation states.
- Directional sprite selection.

**Agent 2 — Camera**
- Camera following.
- Pixel-perfect positioning.
- Camera boundaries.
- Custom smoothing, if needed.
- Jitter and rendering validation.

**Agent 3 — World and location systems**
- Reusable location scenes.
- Scene transitions.
- Doors and entrances.
- Spawn positions.
- Location boundaries.

**Agent 4 — Interaction system**
- Interaction detection.
- Interaction range.
- Interactable objects.
- Interaction prompts.
- NPC and inspectable-object interfaces.

**Agent 5 — Testing and quality assurance**
- Automated tests.
- Movement and collision testing.
- Transition testing.
- Camera stability checks.
- Regression testing.

**Agent 6 — Documentation**
- M4 documentation.
- Technical design updates.
- Roadmap updates.
- Implementation decisions and known limitations.

Use as many agents as are genuinely useful and available. The above responsibilities can be combined or expanded according to actual workload.

### Parallel execution rules

- Assign explicit file and component ownership.
- Have agents work independently wherever possible.
- Do not let multiple agents modify the same files simultaneously.
- Establish interfaces and integration contracts before parallel implementation.
- The coordinator resolves conflicts and integrates completed work.
- Agents must report their changes and test results.
- The coordinator must independently inspect integrated changes.
- Run the complete test suite after integration, not just individual agent tests.

Do not sacrifice quality for parallelism. Avoid spawning agents for trivial tasks where coordination overhead exceeds the benefit.

## 3. M4 objectives

### A. Player movement

Implement responsive top-down eight-direction movement.

Requirements:
- Equal speed in cardinal and diagonal directions.
- Smooth and predictable input.
- Correct collision with world geometry.
- No walking through walls or obstacles.
- Keyboard and controller support.
- Analog stick dead-zone handling.
- Correct idle and walking animation transitions.
- Directional sprite selection.
- Left-facing presentation that respects the approved art and lighting conventions.

Use the approved Adrian assets from M3.

Do not redesign Adrian or change his approved appearance.

### B. Camera

Implement a camera that follows the player.

Requirements:
- Pixel-perfect positioning.
- No visible jitter.
- Whole-pixel camera positions.
- Respect approved M2 snapping settings.
- No built-in Godot camera smoothing.
- Custom smoothing only if needed and consistent with M2.
- Room/location camera boundaries.
- Test camera movement in environments larger than the viewport.

### C. World foundation

Build reusable systems for:
- World locations.
- Location scenes.
- Scene transitions.
- Connected locations.
- Doors and entrances.
- Exits and return points.
- Player spawn positions.
- Location boundaries.
- Interactable objects.

Avoid hardcoding individual locations and doors into a single script.

### D. Interaction system

Implement a reusable interaction framework.

Support:
- Doors.
- Environmental objects.
- Inspectable objects.
- NPC interaction hooks.
- Interaction range.
- Interaction prompts.
- Keyboard and controller interaction.

Prepare clean interfaces for future dialogue and quest integration.

Do not implement the dialogue or quest systems themselves.

### E. Controller support

Support:
- Keyboard movement.
- Gamepad directional input.
- Analog stick movement.
- Controller interaction.
- Centralized input actions.
- Input-device-aware prompts where practical.

Test actual controller functionality if hardware is available. Do not claim physical controller testing if it was not performed.

## 4. M4 demonstration environment

Create a polished technical demonstration using approved M3 artwork.

Include:
- An outdoor Gravenholm street.
- A connected interior.
- At least two connected locations.
- Doors and transitions.
- Environmental interactables.
- NPC interaction hooks.
- Player collision with walls and furniture.
- Camera following and boundaries.
- Adrian's idle and walking animations.
- Keyboard and controller support.

It should look like an early section of the actual game.

Do not build the complete town or introduce unrelated content.

## 5. Technical standards

- Godot 4.7.2.
- GDScript.
- Existing project architecture.
- Modular, reusable and testable systems.
- No unnecessary dependencies.
- Preserve the 640×360 base resolution.
- Preserve nearest-neighbour filtering and integer scaling.
- Preserve approved lighting and camera decisions.
- No subpixel jitter or animation flicker.

Write automated tests for movement, collision, camera behavior, interactions and transitions where practical.

Use the actual Godot editor/runtime to verify gameplay. Static code inspection alone is insufficient.

Do not weaken existing validators or tests.

## 6. Scope boundaries

Do not implement:
- Dialogue.
- Quest progression.
- Combat.
- Recruitment.
- Faction simulation.
- Main-story missions.
- Side quests.
- Full Gravenholm world content.

Do not resolve unrelated open questions unless M4 genuinely depends on them.

Q-20 remains a pre-M7 dependency.

## 7. Autonomy and workflow

Complete the entire M4 milestone without intermediate ChatGPT reviews.

Make routine technical decisions independently.

Resolve minor ambiguities through existing documentation and approved design principles.

Fix discovered problems instead of interrupting development to report them.

Document important decisions.

Only stop if a genuinely consequential decision cannot be resolved using existing project documentation.

Do not send repeated progress updates or request approval for routine implementation details.

## 8. Definition of done

M4 is complete when:

1. Player movement works correctly.
2. Movement and collision are reliable.
3. Camera behavior is stable and pixel-perfect.
4. Location transitions work.
5. Doors and interactables work.
6. Keyboard and controller input work.
7. Adrian's animations display correctly.
8. The demonstration environment showcases the complete foundation.
9. Automated tests pass.
10. Project validation passes.
11. Existing M3 functionality has no regressions.
12. Documentation and roadmap are synchronized.
13. All changes are integrated and reviewed.

## 9. Final consolidated handoff

When M4 is complete, provide ONE report containing:

- Completed deliverables.
- Agent assignments and contributions.
- Final architecture and technical decisions.
- Screenshots and gameplay recordings.
- Movement and camera results.
- Collision and transition results.
- Keyboard and controller test results.
- Automated test results.
- Project validation results.
- Files created and modified.
- Known limitations.
- Confirmation that M4 scope was respected.
- Recommendation on whether M4 is ready to close.

Do not start M5.

Do not commit anything without separate authorization.

**The objective is to finish a genuinely playable, polished top-down world foundation in one coordinated milestone, using parallel agents to maximize development speed without compromising quality.**

<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-02-begin-m4-player-movement-and-world-foundation. Received: 2026-11-02T03:33:52.360Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# Begin M4 — Player Movement and World Foundation

M1, M2 and M3 are complete. The dialogue and branching quest design is documented and committed separately.

Git history:
- `8603188` — Complete M3.
- `ae14c42` — Document player-driven dialogue and branching quests.

The working tree was clean at the last checkpoint.

You are authorized to begin and complete the entire M4 milestone autonomously.

## 1. First: inspect the project

Before implementation:
- Read `CLAUDE.md`.
- Read `docs/ROADMAP.md`.
- Read `docs/ART_BIBLE.md`.
- Read `docs/TECHNICAL_DESIGN_DOCUMENT.md`.
- Read the M3 art-direction plan and relevant technical decisions.
- Inspect the existing Godot project and asset structure.
- Verify the current Git branch and working tree.

Preserve all approved M3 assets, tooling, tests and architecture.

Do not repeat work that M3 already completed.

## 2. M4 objectives

Implement the foundational player and world systems.

### Player movement
- Responsive top-down 8-direction movement.
- Consistent movement speed in diagonal and cardinal directions.
- Smooth and reliable input handling.
- Proper collision with world geometry.
- No unintended movement through walls or obstacles.
- Support keyboard and controller input.
- Sensible controller dead-zone handling.
- Animation state transitions for idle and walking.
- Correct directional sprite selection, including left-facing presentation.
- Ensure movement feels natural at the project's 640×360 base resolution.

Use Adrian's approved M3 sprites and animations wherever appropriate.

Do not redesign Adrian.

### Camera
- Camera follows the player.
- Respect all approved M2 pixel-snapping and integer-position rules.
- No visible jitter or subpixel movement.
- Camera limits should respect the current room or location boundaries.
- Do not use Godot's built-in camera smoothing.
- Preserve the approved custom smoothing approach if needed.
- Test camera movement in an environment larger than the viewport.

### World foundation
Implement reusable foundations for:
- World locations and scenes.
- Transitioning between connected locations.
- Doors and entrances.
- Exits and return points.
- Interactable objects.
- Basic interaction prompts.
- Interaction range and collision.
- Location boundaries.
- Spawn positions when entering a location.

Keep the systems reusable. Do not hardcode every door, location or interactable into a single script.

### Interaction system
The player should be able to approach an object or NPC and interact using a consistent input.

The initial system should support:
- Doors.
- Basic environmental objects.
- NPC interaction hooks.
- Inspectable objects.

Actual dialogue content and quest consequences belong to their later milestones.

Prepare clean interfaces for future dialogue and quest integration without prematurely implementing those systems.

### Controller support
Support both keyboard and gamepad.

Ensure:
- Movement works with analog sticks and directional input.
- Interaction has a controller binding.
- Input actions are centrally configured.
- UI prompts can reflect the active input device where practical.

## 3. Test environment

Create a proper M4 test environment using the approved M3 assets.

It should demonstrate:
- Player movement in an outdoor street.
- A connected interior.
- At least two connected locations.
- Doors and transitions.
- Interactable objects.
- Camera following and boundaries.
- Collision with walls and furniture.
- Idle and walking animations.
- Keyboard and controller input.

The environment should feel like an early section of Gravenholm, not a generic programmer test room.

However, do not attempt to build the entire town yet.

## 4. Engineering requirements

- Follow existing project conventions.
- Use GDScript and Godot 4.7.2.
- Keep systems modular and testable.
- Avoid unnecessary dependencies.
- Write automated tests for movement, collision, interaction and transitions where practical.
- Test actual gameplay inside Godot, not only isolated scripts.
- Test at native resolution and enlarged integer-scaled resolutions.
- Check for pixel jitter, animation flickering and rendering inconsistencies.
- Preserve all approved rendering and camera settings from M2.
- Do not weaken existing validators or tests to make new functionality pass.

## 5. Scope boundaries

M4 is a technical and gameplay foundation milestone.

Do not:
- Implement the dialogue system.
- Implement the quest system.
- Implement combat.
- Implement recruitment.
- Implement faction simulation.
- Create side quests.
- Build the complete Gravenholm map.
- Start the main-story content.
- Introduce unrelated gameplay mechanics.

The dialogue and branching architecture already documented must remain compatible with future work.

Q-20 must be resolved before M7, not as part of M4 unless a genuine dependency emerges.

## 6. Autonomy

Work through the entire M4 milestone without requesting intermediate ChatGPT reviews.

Make routine technical decisions independently.

Resolve minor ambiguities using approved documentation and existing architecture.

Fix discovered problems rather than repeatedly reporting them.

Document significant decisions and explain any unavoidable compromises.

Only pause for genuinely consequential decisions that cannot be resolved from existing project requirements.

## 7. Completion criteria

M4 is complete when:
- Player movement works reliably.
- Camera behavior is stable and pixel-perfect.
- Collision works correctly.
- Location transitions work.
- Doors and interactables work.
- Keyboard and controller input work.
- Approved character animations display correctly.
- The test environment demonstrates all required functionality.
- Automated tests pass.
- Project validation passes.
- Documentation and roadmap are updated.
- No M3 functionality has regressed.

## 8. Final handoff

When M4 is complete, provide ONE consolidated report containing:

1. Implemented systems.
2. Final architecture and important decisions.
3. Screenshots and gameplay recordings where available.
4. Movement and camera behavior.
5. Keyboard and controller test results.
6. Collision and transition test results.
7. Automated test results.
8. Project validator results.
9. Files created and modified.
10. Known limitations and future work.
11. Confirmation that M4 scope was respected.
12. Recommendation on whether M4 is ready to close.

Do not start M5.

Do not commit anything without separate authorization.

**The objective is to deliver a genuinely playable top-down world foundation that we can build the rest of Blood & Sovereignty on.**

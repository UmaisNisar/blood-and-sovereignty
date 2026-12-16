<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-01-we-are-moving-to-milestone-m2-godot-installation-and-technic. Received: 2026-11-01T19:37:06.884Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

We are moving to **Milestone M2 — Godot Installation and Technical Trial** for Blood & Sovereignty.

Milestone 1 (design documentation and project scaffolding) is complete. All current design decisions are documented. Nothing has been implemented or committed.

Your task is to prepare and validate the development environment and conduct the initial Godot technical trial.

## 1. First: inspect the existing project

Project location:

`R:\repos\blood-and-sovereignty`

Before changing anything:

- Read `CLAUDE.md`.
- Read `docs/ROADMAP.md`.
- Read `docs/TECHNICAL_DESIGN_DOCUMENT.md`.
- Inspect the existing project structure and `project.godot`.
- Check whether Godot is already installed.
- Check the installed version, if available.
- Check whether the project currently opens successfully.

Do not assume the existing project configuration is valid simply because the files exist.

## 2. Godot installation

Our intended version is **Godot 4.7.2**.

First verify that this exact stable release exists and is available from an official Godot source.

If available:
- Guide me through installing it on Windows.
- Prefer the standard official distribution.
- Use the .NET-free standard build because we are using GDScript.
- Avoid unnecessary third-party installers or package managers.
- Make sure the editor and export templates are accounted for separately.

If the requested version is unavailable, do not silently substitute another version. Report the situation and recommend the latest suitable stable release, explaining the compatibility implications.

Do not download or install software without my approval.

## 3. Open and validate the project

Once Godot is installed and I confirm it is ready:

- Open the existing `project.godot`.
- Confirm that Godot recognises the project.
- Identify configuration errors, warnings and missing resources.
- Confirm the project structure is recognised.
- Confirm the project can run a minimal test scene.

Do not mistake successful parsing of `project.godot` for successful project validation.

If changes to the project configuration are required, explain them before making them.

## 4. Technical trial: candlelit environment

Create a small, disposable technical test scene to evaluate our rendering direction.

The scene should contain:
- A dark interior room.
- A few walls and basic environmental geometry.
- One or more candles or other warm light sources.
- Warm light against a dark gothic environment.
- Visible contrast between illuminated and unilluminated areas.
- A camera suitable for our intended top-down perspective.

Test both available rendering methods relevant to our target environment:
- Forward+
- Compatibility

Evaluate:
- 2D lighting quality.
- Shadow quality and limitations.
- Performance considerations.
- Visual consistency.
- Suitability for our intended pixel-art presentation.
- Any important differences that would affect development.

Our intended starting resolution is 640 × 360, with nearest-neighbour filtering and integer scaling.

The goal is not to produce finished art. It is to determine whether Godot can deliver the atmospheric candlelit environments we want.

Use simple placeholder shapes and textures. Do not spend time creating production-quality assets.

Keep this technical trial separate from the eventual game architecture. Do not introduce permanent gameplay systems.

## 5. Unit testing approach

Investigate suitable approaches for testing GDScript projects.

Compare:
- GUT (Godot Unit Test).
- GdUnit4.
- Native/manual testing where appropriate.

Consider:
- Godot version compatibility.
- Ease of use with Claude Code.
- Headless test execution.
- CI suitability.
- Maintenance and dependency overhead.

Recommend one approach and explain why.

Do not install an addon without my approval.

## 6. CLAUDE.md development commands

The commands section in `CLAUDE.md` was previously left empty.

After confirming the actual installation paths and available commands, document the correct commands for:

- Opening the project in the editor.
- Running the project.
- Running headless validation.
- Running automated tests once a framework is selected.

Do not invent paths or commands. Verify them against the installed environment.

## 7. Documentation updates

Update the relevant sections of:
- `docs/TECHNICAL_DESIGN_DOCUMENT.md`
- `docs/ROADMAP.md`
- `docs/GAME_DESIGN_DOCUMENT.md`, only if a genuine design implication is discovered.
- `CLAUDE.md`

Record:
- Godot version.
- Renderer decision, if one can be made.
- Technical trial results.
- Testing framework recommendation.
- Environment requirements.
- Any unresolved technical risks.

Distinguish confirmed findings from recommendations and unresolved decisions.

## 8. Strict scope boundaries

Do NOT:
- Implement gameplay.
- Create player movement or combat.
- Build the actual game world.
- Start recruitment, dialogue or political systems.
- Create production art assets.
- Install addons or dependencies without approval.
- Modify the established narrative canon.
- Commit changes to Git.

The candlelit room is a disposable technical experiment, not the first production environment.

## 9. Final report

When finished, provide:

1. Godot installation status and exact version.
2. Whether the actual project opened successfully.
3. Renderer comparison and recommendation.
4. Screenshots of the candlelit test in both renderers, if possible.
5. Testing framework recommendation.
6. Commands added to `CLAUDE.md`.
7. Files modified.
8. Any outstanding decisions or blockers.
9. Whether M2 is genuinely complete or requires further action from me.

**Important workflow rule:** If an action requires my intervention, such as installing Godot, approving a download or opening the editor, stop and give me clear instructions. Do not pretend the step has been completed.

We are prioritising a reliable foundation over rushing into implementation.

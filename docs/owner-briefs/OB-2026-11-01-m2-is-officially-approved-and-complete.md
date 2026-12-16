<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-01-m2-is-officially-approved-and-complete. Received: 2026-11-01T20:31:20.432Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

M2 is officially approved and complete.

### Approved technical decisions

- Godot 4.7.2.
- Forward+ renderer.
- 2D object pixel snapping enabled.
- Polygon corner snapping disabled.
- No built-in Godot camera smoothing.
- Camera positions must remain aligned to whole pixels.
- Custom camera smoothing must use `floor(v + 0.5)` rounding.
- GdUnit4 6.2.2 for automated testing.

Record the camera rules as approved technical decisions, while retaining the requirement for visual validation during M4 with actual game assets.

### Task 1 — Final M2 documentation

Ensure all M2 decisions and findings are consistently recorded in:
- Technical Design Document
- Roadmap
- Art Bible
- CLAUDE.md

Mark M2 complete everywhere appropriate.

### Task 2 — Git baseline

Prepare the initial project commit.

1. Inspect the current Git status and all changes.
2. Confirm the current branch and repository configuration.
3. Create a `development` branch from the current project state, preserving `main`.
4. Review the complete staged diff before committing.
5. Exclude temporary files, downloaded installers, export templates, recordings, machine-specific paths and unrelated generated files.
6. Include the project scaffolding, documentation, GdUnit4 dependency, validator and relevant automated tests.
7. Ensure the disposable technical trial remains isolated under `tests/tech_trial/`.
8. Run project validation and all five GdUnit4 tests.
9. If everything passes, create the initial commit:

`Initial project foundation and Godot technical validation`

Do not push to any remote repository.

If any unexpected or potentially sensitive files appear, stop and report them rather than committing.

### Task 3 — Prepare M3

Inspect the existing M3 roadmap requirements and prepare a detailed execution plan for the art-direction experiment.

Do not begin M3 yet.

The next milestone should establish a consistent, achievable pixel-art pipeline for Blood & Sovereignty, using Stardew Valley's readability, Eastward's environmental detail and atmospheric lighting, and Children of Morta's character animation and combat presentation as broad visual references.

The M3 experiment should ultimately demonstrate:
- A Gravenholm exterior at night.
- A detailed candlelit interior.
- An animated player character.
- A basic supernatural visual effect.

Do not create these assets yet.

### Final report

Report:
- Documentation changes.
- Git branch created.
- Commit hash, if successfully committed.
- Test and validation results.
- Any excluded files or blockers.
- Proposed M3 execution plan.

Do not push, start M3 or introduce gameplay mechanics.

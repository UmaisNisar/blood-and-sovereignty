<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-01-m3-t1-is-officially-approved-begin-implementation. Received: 2026-11-01T21:39:57.100Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

M3-T1 is officially approved. Begin implementation.

The goal is to build the minimum reusable art-pipeline tooling before generating any artwork.

### Approved scope

**1. Master palette**
- Create `art_source/palette/gravenholm.gpl`.
- Base it on the approved Art Bible §3 colours.
- Create a palette swatch PNG beside it in `art_source/`.
- Update the Art Bible to reflect this location.
- Keep palette colours clearly documented and avoid introducing arbitrary colours.

**2. Reference conversion tool**

Create `tools/art/convert_reference.gd` using Godot-native GDScript.

Requirements:
- Accept an input image and configurable output dimensions.
- Support transparent input images.
- Support optional background-colour removal using an explicitly supplied background colour and tolerance.
- Never guess the background colour silently.
- Provide both nearest-neighbour and area-sampling resize modes.
- Map output colours to the master palette without dithering.
- Preserve hard pixel edges and ensure output alpha values are either fully transparent or fully opaque.
- Optionally generate an outline using a configurable palette colour.
- Generate comparison sheets at 1×, 2× and 4×.
- Keep original input files untouched.
- Produce useful error messages for invalid input.

**3. Asset checker**

Create `tools/art/check_asset.gd`.

Check:
- Expected sprite dimensions.
- Grid alignment.
- Palette membership.
- Pure black and pure white restrictions.
- Alpha values restricted to fully transparent or opaque.
- Configurable feet baseline, supplied through metadata or explicit configuration.
- Meaningful exit codes: zero for valid assets, non-zero for invalid assets.

Do not attempt to infer a sprite's feet baseline automatically.

**4. Automated tests**

Create `tests/art/`.

Use small images generated in memory. Include:
- Valid input tests.
- Invalid dimension tests.
- Invalid palette tests.
- Alpha-edge tests.
- Feet-baseline tests.
- Conversion output tests.
- Background-removal tests.
- Resize-mode tests.

Demonstrate each validation rule failing with deliberately invalid test data and passing with valid data.

Do not leave deliberately broken files in the project.

**5. M2 trial-room integration**

Add an optional `--sprite=<png>` argument to the disposable M2 candle-room trial.

It should display the supplied PNG as the walking figure under the existing lighting.

Important:
- Do not change approved rendering settings.
- Do not modify the established camera behaviour.
- Keep the trial isolated under `tests/tech_trial/`.
- Do not introduce a permanent gameplay feature.

**6. Documentation**

Update:
- TDD with the GDScript tooling decision.
- Art Bible with the palette swatch location and conversion workflow.
- CLAUDE.md with commands for running the converter, checker and tests.
- Any relevant M3 plan details.

### Constraints

- $0 budget.
- No subscriptions or external dependencies.
- Do not generate images.
- Do not download assets.
- Do not contact artists.
- Do not modify `project.godot` or rendering settings.
- Do not begin E1a or E1b.
- Do not commit anything yet.

### Validation

Run:
1. Project validator.
2. All five existing GdUnit4 tests.
3. Every new art-pipeline test.
4. Deliberately invalid test cases to demonstrate failure detection.
5. A real PNG conversion and trial-room rendering test.

Review the complete diff for accidental changes, generated files and scope creep.

### Completion report

Report:
- Files created and modified.
- Tests passed and deliberately failed as expected.
- Example conversion results.
- Whether the trial room successfully displays the supplied sprite.
- Any limitations or known issues.
- Confirmation that all rendering settings remain unchanged.
- Confirmation that no money was spent and no images or external assets were generated or downloaded.

Stop after M3-T1. Wait for my review before proceeding to E1a.

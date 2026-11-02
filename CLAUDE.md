# Blood & Sovereignty: Claude Code instructions

A single-player, top-down 2D **gothic dark-fantasy action-adventure RPG with a central romance**, in
**Godot 4.7 + GDScript**, Windows first. Political intrigue is its differentiator: Adrian dismantles four
vampire families through political manipulation **and** aggressive operations. The four gameplay pillars
are Exploration, Recruitment, Manipulation and Combat. About 4–6 hours.

**Current state:** M1 (design foundation) and M2 (Godot 4.7.2 setup and technical trial) are complete
and approved by the owner. **M3 (art direction test) is complete and approved (2026-11-01)**
(`.claude/plans/m3-art-direction.md`, section 11). All six M3 asset files are `release-approved`, method
`ai-pixel-map`; `check_ledgers --release` passes. Changing an approved asset needs a new approval
(hashes in `assets/PROVENANCE.md`).
Renderer: Forward+. Pixel snapping: 2D transforms on. **No gameplay code exists yet**;
`tests/tech_trial/` and `tests/art_scene/` are disposable experiments, not game code, and are deleted before M4. Check
[docs/ROADMAP.md](docs/ROADMAP.md) for the current milestone before starting any work.

## Collaboration workflow (owner's standing instruction, 2026-11-01; applies to the whole project)

The owner reviews work with ChatGPT. Keep the handoffs between the two few and complete.

1. **Batch related work.** Finish every logically related task in the current approved milestone or
   phase before preparing a handoff. Don't ask for a review after each small step.
2. **Make routine decisions independently.** Implementation, technical and minor design choices are
   yours when they:
   - stay within the approved architecture and design;
   - don't contradict an established decision;
   - don't materially change scope;
   - are cheap to reverse.

   Record each one in the relevant plan or document.
3. **Escalate only these:**
   - a change to established game design or story canon;
   - an architectural decision with significant long-term consequences;
   - spending money, or adding an external dependency;
   - a real risk of losing work or breaking existing functionality;
   - a visual asset that needs the owner's explicit approval;
   - an ambiguity the existing documents cannot reasonably resolve.
4. **One consolidated handoff** when a review is needed. It covers:
   - what was completed and the important decisions made;
   - the files changed;
   - test and validation results;
   - screenshots or comparison sheets where relevant;
   - outstanding issues;
   - the specific decisions that need approval, all together rather than across separate messages.
5. **Checkpoints stay.** Never pass an explicit approval gate silently. Keep doing the work that doesn't
   depend on it. Never commit without explicit authorisation.
6. **Short progress updates.** Don't interrupt implementation with unnecessary status messages.
7. **Development progress over approval cycles** (owner, 2026-11-01). Work autonomously within the
   approved vision, architecture, canon and constraints:
   - complete whole milestones without intermediate reviews, and don't resubmit documentation for
     ChatGPT review;
   - resolve minor ambiguities from established decisions, and record the reasoning;
   - don't ask for approval for reversible, low-risk decisions;
   - keep the approval gates for major creative decisions, irreversible changes, spending and scope
     changes, and commit only when the milestone or task is authorised for commit.

## Read before working

| Before you… | Read |
|---|---|
| Write or change anything story-related (dialogue, characters, quests, lore) | [docs/NARRATIVE_BIBLE.md](docs/NARRATIVE_BIBLE.md), the source of truth for canon |
| Design a quest or an important conversation | [docs/templates/](docs/templates/): required for every main-story quest (GDD §8A) |
| Design or change a gameplay system | [docs/GAME_DESIGN_DOCUMENT.md](docs/GAME_DESIGN_DOCUMENT.md) |
| Write code, add scenes, autoloads, resources or saves | [docs/TECHNICAL_DESIGN_DOCUMENT.md](docs/TECHNICAL_DESIGN_DOCUMENT.md) |
| Touch art, UI visuals, lighting or add any asset | [docs/ART_BIBLE.md](docs/ART_BIBLE.md) |
| Start a task | [docs/ROADMAP.md](docs/ROADMAP.md): is it in the current milestone? |

Read the relevant sections, not just the headings. If a document does not cover what you need, say so
rather than guessing.

## Genre and creative identity

GDD §1A is the definition. Use it when judging any feature or design change:

- **Genre layers, in order:** Action, Adventure, Fantasy, Romance, Political intrigue. The order describes
  the game's identity. It does **not** override established decisions: combat stays mandatory but not
  dominant (about 25–35% of play time), the romance stays central, and the scope limits stay.
- **This is not a strategy, grand-strategy or management game.** Politics is delivered through Adrian:
  places, people, reports, scenes and missions. Do not add spreadsheet-style screens, number-heavy menus
  or long management phases. A new menu-driven management feature needs the owner's approval first.
- **HQ planning and report screens:** keep them to about 15% or less of total play time (GDD §1A.5). It is
  a soft target: if it is exceeded, simplify the interface or remove repetitive steps before cutting
  meaningful content.
- **Do not add mechanics just to fit a genre label.** The identity is achieved through existing systems,
  presentation and content.

## Canon and design rules

- **Respect established canon.** Statements tagged `[ESTABLISHED]` and the facts list (Narrative Bible
  §10) are fixed. Do not contradict them.
- **No major narrative changes without discussion.** Propose them, explain what they affect, and wait
  for the owner's decision.
- **Never silently turn a proposal into canon.** Anything you invent is tagged `[PROPOSED]`. Unresolved
  questions get an `[OPEN Q-xx]` entry in GDD §17. Only the owner promotes something to `[ESTABLISHED]`.
- **If an open question blocks the task** (see the roadmap's "Needs" lines), stop and ask. Do not pick
  an answer to keep moving.
- Do not use *Vampire: The Masquerade* vocabulary or mechanics (Narrative Bible §2 has the list).
- Do not build ahead of the current milestone.
- **Fixed points that code and content must never contradict** (the full list is Narrative Bible §10):
  - Turning requires informed consent. No feature, dialogue or code path lets Adrian turn anyone
    against their will.
  - Seraphina cannot die and is not Adrian's sire. She is never on the roster and never takes orders.
    Her relationship with Adrian always becomes a romance in Act III and cannot be skipped; its
    outcome is the player's, and a happy ending is not guaranteed.
  - No family is eliminated before the finale.
  - Reputation, Civilian Harm, relationships, morality, family attributes and relations between
    families are never shown as player-facing numbers or meters. Release UI reads political state only
    as qualitative intelligence (GDD §12.4.8); raw numbers appear only in debug builds.
  - Accidental harm and deliberately targeting innocents are always treated differently.
  - Seraphina's hard lines are judged by authored scenes using severity and context, never by counting
    strikes.

## Code rules

- **Modular systems.** Follow the architecture in the TDD: few autoloads, components over inheritance,
  scenes do not own long-lived state, pure rules in `RefCounted` classes.
- **Keep scripts focused.** One responsibility each; over about 300 lines is a signal to split.
- **Prefer reusable scenes and resources.** Authored content is `.tres` data under `content/`. Never
  change authored resources at runtime (TDD §5.4).
- **Avoid unnecessary dependencies.** Godot-native first. Any addon needs a reason recorded in the TDD
  decision log before it is added.
- **Never replace working functionality without understanding its dependencies.** Search for every user
  of a script, signal, id or scene before changing or removing it.
- Static typing everywhere (the project warns on untyped declarations).
- Follow the Godot GDScript style guide: `snake_case` files, functions and variables; `PascalCase`
  `class_name`s and node names; `UPPER_CASE` constants; signals named in the past tense; private
  members prefixed `_`; tabs for indentation.
- Content ids are stable `StringName`s with a type prefix (`recruit_…`, `quest_…`, `flag_…`). Renaming
  one after saves exist needs a save migration.
- An autoload script must not declare a `class_name` equal to its autoload name.
- Commit `.uid` files that Godot creates next to scripts and shaders. Never commit `.godot/`.
- Input only through named input actions, never physical keys.
- **Pixel-art rendering (approved M2 decisions, TDD §2 and §2.2):**
  - `snap_2d_transforms_to_pixel` stays on, and `snap_2d_vertices_to_pixel` stays off.
  - The camera only ever sits on whole pixels. Never enable `Camera2D.position_smoothing_enabled`.
  - Custom camera smoothing rounds with `floor(v + 0.5)`, not `round()`.
  - M4 must still validate the camera visually with real game assets in motion.
- **The family simulation stays lightweight** (GDD §12.8): it represents only the four families, their
  heads and key figures, their relations and authored events (never individual vampires or humans);
  world changes happen only at dawn and through mission outcomes; conditions and effects come from closed lists; new operations reuse the five mission
  templates. Adding a new mechanic, condition type or effect type needs the owner's approval first.

## Assets

- **The art, tool and asset budget is $0** (Q-22). Never buy anything, commission anyone, sign up for
  paid tools or services, or make any financial commitment. Do not download assets, contact anyone, or
  create placeholder art unless the owner asks.
- **Art pipeline (Art Bible §4.4, §10, §11):**
  - Art comes from the AI-assisted workflow below, owner-made art, or free third-party assets.
  - Third-party assets need a licence, read on **the asset's own page**, that allows commercial use and
    modification. Prefer CC0.
  - Keep everything cohesive; never mix sources or sets just to fill gaps.
  - Where nothing fits, use greybox or original placeholders under `assets/placeholder/`, flagged in the
    ledger and never presented as production art. Do not force the art direction.
  - Claude does the technical presentation (palette, import, checks, greybox, lighting, weather,
    shaders, effects, scene assembly).
- **AI-assisted art (Art Bible §10, §11.1):**
  - Reference images come from ChatGPT's built-in image generation, run by the owner with "Improve the
    model for everyone" turned off. Never sign up for other services or buy subscriptions.
  - Claude owns the conversion pipeline, image processing, palette validation, asset integration and
    documentation.
  - Generated images are references, never assumed to be production-ready pixel art. They become
    assets only through conversion, hand cleanup and automated checks.
  - Every asset made for the project has an entry in `assets/PROVENANCE.md` with its **actual
    production method**: `generative-ai`, `ai-assisted`, `procedural` or `human-made`. Never classify a
    procedural asset as generative AI by default. Where Steam's classification is unclear, record
    `uncertain: review`; never invent an answer.
  - Nothing made for the project ships until the owner approves it individually.
  - Never use copyrighted game characters, game sprites or other artists' work as generation
    references, and never name artists or games in prompts.
  - Never claim AI output is automatically copyrighted.
  - No AI images in store pages or marketing until Q-52 is decided.
  - AI-assisted programming is not AI-generated player-facing content.
- Every asset under `assets/` needs a row in [assets/ASSET_LICENSES.md](assets/ASSET_LICENSES.md) before
  it is committed. Licensing rules: Art Bible §10.
- Art source files go in `art_source/` (ignored by Godot's importer).

## Verifying work

- **Never claim a feature works without verifying it.** A clean parse is not a working feature.
- Test inside Godot where possible: run the scene, observe the behaviour, check the milestone's
  "Done when" list.
- Say exactly how something was verified: headless check, unit test, or played in the editor. If you
  could not run Godot, say so plainly.
- Pure logic (resolvers, loyalty rules, save migrations) gets unit tests.

### Commands

All verified in M2 (2026-11-01) with **Godot 4.7.2-stable**, from PowerShell in the project root. The
official Godot download is portable and has two executables:

- `Godot_v4.7.2-stable_win64.exe`: the GUI editor or game. It detaches from the terminal, so its output
  is lost. The commands below refer to it as `$env:GODOT_EDITOR`.
- `Godot_v4.7.2-stable_win64_console.exe`: the **same engine with console output**. Use it for anything
  whose output or exit code matters. The commands below refer to it as `$env:GODOT_BIN`, the variable
  GdUnit4's runner also reads.

**Machine-specific values** (where Godot is installed, this machine's GPU indices) live in
`CLAUDE.local.md`, which is git-ignored. Read it first and set both variables in each PowerShell
session. If it is missing, find the Godot 4.7.2 executables and ask the owner before installing anything.

| Task | Command (PowerShell) |
|---|---|
| Open the project in the editor | `& $env:GODOT_EDITOR --path . -e` |
| Re-import assets (after adding or moving files) | `& $env:GODOT_BIN --headless --path . --import`. **Not a validation step:** it exits 0 even on parse errors |
| **Validate the project (headless)** | `& $env:GODOT_BIN --headless --path . -s res://tests/tools/validate_project.gd`. Loads every script and scene outside `addons/`; **exit 1** if Godot reports any error |
| Parse-check one script | `& $env:GODOT_BIN --headless --path . --check-only -s res://path/to/script.gd` |
| **Run the unit tests** | `.\addons\gdUnit4\runtest.cmd --headless -a res://tests --ignoreHeadlessMode` (needs `$env:GODOT_BIN`). Exit 0 means pass, 100 means fail; reports go in `reports/` (git-ignored). Add `-c` to continue after the first failure. Run it from PowerShell; calling the `.cmd` through Git Bash mangles its arguments |
| Run a scene | `& $env:GODOT_BIN --path . --scene res://path/to/scene.tscn`. There is no main scene yet; once one is set, `--path .` alone runs the game |
| Choose renderer or GPU for a run | Add `--rendering-method forward_plus` or `gl_compatibility`, and `--gpu-index <n>` (Forward+ only; this machine's indices are in `CLAUDE.local.md`) |
| **Convert a reference image (M3)** | `& $env:GODOT_BIN --headless --path . -s res://tools/art/convert_reference.gd -- --in=<png> --out=<png> --size=32x32 [--background=#RRGGBB --background-tolerance=N] [--trim] [--resize=area\|nearest] [--outline=#0B0E1A] [--sheet=<png>]`. Exit 0 converted, 1 failed, 2 bad arguments. All options are listed at the top of the script |
| **Check an asset (M3)** | `& $env:GODOT_BIN --headless --path . -s res://tools/art/check_asset.gd -- --in=<png> --size=32x32 [--grid=16] [--baseline=N] [--atlas] [--max-bob=2] [--max-shift=3] [--no-frame-colours] [--no-pixel-scale] [--meta=<json>]`. Exit 0 valid, 1 invalid, 2 bad arguments. Rules: size, grid, palette, pure black or white, alpha, baseline (never inferred), pixel_scale (upscaled art), frames (animation-sheet consistency per row; use `--atlas` for tilesets and prop atlases) |
| **Render a pixel map (M3)** | `& $env:GODOT_BIN --headless --path . -s res://tools/art/render_pixel_map.gd -- --in=<art_source/...txt> --out=<assets/...png>`. Text pixel maps are the source of all M3 art (format at the top of `tools/art/art_pixel_map.gd`) |
| **Check the ledgers (M3)** | `& $env:GODOT_BIN --headless --path . -s res://tools/art/check_ledgers.gd [-- --release]`. Fails when a file under `assets/` has no `ASSET_LICENSES.md` row, a row is stale or invalid, or a project-made asset has no `PROVENANCE.md` entry. `--release` also fails on any file under `assets/` that is not `release-approved` (except `assets/placeholder/`) and on any asset referenced by game content (outside `tests/`, `tools/`, `addons/`) that is not `release-approved` |
| Regenerate the palette swatch | `& $env:GODOT_BIN --headless --path . -s res://tools/art/make_swatch.gd` (after any change to `art_source/palette/gravenholm.gpl`) |
| Run only the art-tool tests | `.\addons\gdUnit4\runtest.cmd --headless -a res://tests/art --ignoreHeadlessMode` |
| M2 trial (disposable) | `... --path . --scene res://tests/tech_trial/candle_room.tscn -- <options>`. For a jitter recording: `--fixed-fps 60` before `--scene`, then `-- --walk --pixel-camera --record=<absolute dir>`. `--snap=off` overrides the project setting. `--sprite=<png>` shows a PNG as the lit figure (feet at its origin; walks with `--walk`). Options are listed at the top of `candle_room.gd` |
| M3 art scene (disposable) | `& $env:GODOT_BIN --path . --scene res://tests/art_scene/art_scene.tscn [-- --location=street\|interior] [--falloff=smooth\|stepped]`. Captures with readability numbers: `--gpu-index 0 --fixed-fps 60` before `--scene`, then `-- --capture=<absolute dir>` (prints READABILITY lines, then CAPTURE_DONE). GPU timing: `-- --perf` (`--gpu-index 1` is the Radeon 610M). Options are listed at the top of `art_scene.gd` |
| Export a Windows build | Export templates are installed (`%APPDATA%\Godot\export_templates\4.7.2.stable\`). There is no export preset until M12; then `--headless --path . --export-release "<preset>" builds\<name>.exe` |

Before claiming a change works, run at least the validator and the unit tests, and say which ones ran.

After adding a script with a `class_name`, run the re-import command once, so Godot registers the class
before the validator or the tests run. The GdUnit4 runner always prints two "Remote Debugger ...
127.0.0.1:0" ERROR lines. They are harmless runner noise (exit code 0); judge a run by its exit code and
"Overall Summary" line.

## Keeping documents current

- **Update documentation when architecture or design decisions change**, in the same piece of work as
  the change: the TDD decision log for technical decisions, the GDD decision log and §17 for design, the
  Narrative Bible change log for story.
- When the owner answers an open question, record the answer where the question lives, re-tag the
  affected statements, and update the roadmap's "Needs" lines.

## Git

- Work on a branch; never commit directly to `main` once the initial commit exists.
- Do not commit or push until the owner has tried the change and asked for it.
- Personal repo: commits use the owner's personal email, already set in the local git config. Never
  change it.
- The working branch is `development`. Do not push to any remote unless the owner asks.

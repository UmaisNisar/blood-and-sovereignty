# Commands

Authority: the command reference for building, checking, testing, exporting and running Blood & Sovereignty (moved
out of CLAUDE.md's "Commands" on 2026-11-11 and corrected against the scripts). The scripts' own header comments win
on any disagreement; fix this file when they do. Status: current. Last reviewed: 2026-11-11.
Rules that govern these commands: [TESTING_POLICY.md](TESTING_POLICY.md). Background:
[test architecture](../systems/test-architecture.md), [content pipelines](../systems/content-pipelines.md),
[export and builds](../systems/export-and-builds.md).

## Setup
Godot **4.7.2-stable**, from PowerShell in the project root. The portable download has two executables:
- `Godot_v4.7.2-stable_win64.exe`: the GUI editor or game; it detaches from the terminal, so its output is lost.
  Below: `$env:GODOT_EDITOR`.
- `Godot_v4.7.2-stable_win64_console.exe`: the same engine with console output. Use it for anything whose output or
  exit code matters. Below: `$env:GODOT_BIN` (GdUnit4's runner reads it too).

**Machine-specific values** (where Godot is installed, GPU indices, backup paths) live only in the git-ignored
`CLAUDE.local.md`. Read it and set both variables in each session. Never copy machine paths into tracked files. If
it is missing, find the 4.7.2 executables and ask the owner before installing anything.

## Safety first
- **Every game run is headless, or hidden and silent through `tools/qa/hidden_run.py`** (owner, M14). No visible
  window, no sound, no focus change on the owner's desktop.
- **Never launch the production export** (`builds/windows/`), never the editor for agents' checks, never the game
  from the project with `--path .` alone: those read the owner's real `user://saves/` and `user://settings.cfg`.
- Tests and harnesses use `user://test_saves/` and `user://test_settings/` only ([TESTING_POLICY §4](TESTING_POLICY.md#4-isolation-and-data-safety-mandatory)).

## Checks
| Task | Command |
|---|---|
| **Validate the project** | `& $env:GODOT_BIN --headless --path . -s res://tests/tools/validate_project.gd`. Loads every script and scene outside `addons/`; **exit 1** on any Godot error |
| Re-import (after adding, moving or renaming files; after a new `class_name`) | `& $env:GODOT_BIN --headless --path . --import`. **Not a validation step:** exits 0 even on parse errors |
| **After editing a dialogue file** | The same `--import` (**required**: until it runs, the game and tests use the old text; `test_imported_dialogue_matches_its_source` catches it), then the dialogue lint `tests/m5/dialogue_lint_test.gd` |
| Parse-check one script | `& $env:GODOT_BIN --headless --path . --check-only -s res://path/to/script.gd` |
| Check the ledgers | `& $env:GODOT_BIN --headless --path . -s res://tools/art/check_ledgers.gd [-- --release]`. Fails on a file under `assets/` with no or a stale `ASSET_LICENSES.md` row, or a project-made asset with no `PROVENANCE.md` entry. `--release` also fails on anything not `release-approved` (outside `assets/placeholder/`): **it fails by design today** |
| **Check the knowledge base** | `python tools/docs/check_kb.py [--root <repo>] [--quiet]`. Read-only; exit 0 clean, 1 findings (staleness is a warning only) |

## Tests
| Task | Command |
|---|---|
| **Whole suite** | `$env:APPDATA = "R:\repos\bas-review-sandbox\appdata_tests"; .\addons\gdUnit4\runtest.cmd --headless -a res://tests --ignoreHeadlessMode -c -rd reports/<dir>` (the sandbox `APPDATA` is mandatory: TESTING_POLICY §4). Exit 0 pass, 100 fail. Run from PowerShell (Git Bash mangles the `.cmd`'s arguments). Includes the headless real-game `qa_*` suites |
| One folder or suite | The same with `-a res://tests/m14` or `-a res://tests/m14/<file>_test.gd` |
| Art-tool tests | `.\addons\gdUnit4\runtest.cmd --headless -a res://tests/art --ignoreHeadlessMode` |
| **Restart tests** (two real processes each; headless; never `--window`) | `python tests/m<N>/qa_restart/run_restart_test.py [--godot <console exe>]` for N = 6 … 14. List, PASS lines and data folders: [TESTING_POLICY §9](TESTING_POLICY.md#9-restart-tests) |

What each restart test does (from the scripts' headers):
- **M6:** set a flag, save at the checkpoint, quit from the pause menu; a fresh process loads and checks state and place.
- **M7:** play the demo quest to a mid-point, save at the study; reload, check quest, items, flags and checkpoint, finish it.
- **M8:** start the M7 quest, fight in the arena, rest and save; reload, check the **current** `save_version` and no
  `vitals` (Adrian's Blood and the Blood Bolt were removed in M14), full Health, quest and checkpoint, fight again.
- **M9:** opening night to dusk, plan an operation and assignment, build the Map room, save at the HQ; reload, check
  version 7, phase, night, money, Blood reserve, notoriety, the Map room and the plan, play to a dawn.
- **M10:** two slots (a consenting recruit planned as assignee; a transitioning recruit); reload, check version 7,
  roster entries and plans, that a loaded consent still opens on the disclosure, play to a dawn.
- **M11:** three scripted nights (an ambush, the Map room, a strike, a queued frame), saved at the HQ; reload, check the
  `factions` section survived (the harness asserts version 7; its header still says 6), replay the night and compare
  the dawn with the unsaved run's.
- **M12:** change the four volumes and Mute through the real settings screen; a fresh process checks the test
  settings file and the buses (never `user://settings.cfg`).
- **M13:** from the title: New Game, the quay, save at the bench, quit; Continue, check bench, quest, flags, items,
  night and clock; finish by sneak and eliminate; check the dawn and the end card.
- **M14:** New Game, the quay, Blood Veil used, save at the quay bench (no `vitals` in the file); Continue, check full
  Health, no cooldown, the bar's three abilities, the Veil usable at once. Always headless.

## Real-game runs (hidden and silent)
| Task | Command |
|---|---|
| **Hidden run** | `python tools/qa/hidden_run.py [--exe <exe>] [--timeout 120] [--env APPDATA=<sandbox>] [--keep-sandbox] [--wait-line <regex>] [--key <action\|VK>[:ms]]... [--capture <png>] [--stop] -- --path . --scene res://tests/<harness>.tscn [-- <harness args>]`. `--exe` defaults to `$env:GODOT_BIN`. Exit 0 ok, 1 failure, 2 refused |
| Hidden-run self-test | `python tools/qa/hidden_run.py --self-test` (prints `HIDDEN_RUN_SELF_TEST PASS`, exit 0) |
| A capture harness | `python tools/qa/hidden_run.py -- --path . --scene res://tests/m14/<name>_capture.tscn` (PNGs to `reports/`) |
| Run a test or tool scene | Only through `hidden_run.py`; it refuses anything that starts neither a `res://tests/` or `res://tools/` scene nor an exported build |
| Renderer or GPU for a run | Add `--rendering-method forward_plus` or `gl_compatibility`, and `--gpu-index <n>` (indices in `CLAUDE.local.md`) |

`hidden_run.py` refuses (exit 2): the production export, the editor or project manager, an `APPDATA` equal to or
above the real one, a bare scene or resource argument, a second `--scene`/`-s`/`--script`. Every run's `APPDATA` is a
sandbox (temporary and deleted unless `--env APPDATA=<dir>` names one, which is kept). Python API (`HiddenRun`) and
limits: the script's header.

**Owner only, never agents:** open the editor (`& $env:GODOT_EDITOR --path . -e`); play the game from the project
(`& $env:GODOT_BIN --path .`, the title, real saves and settings).

## Content builders
| Task | Command |
|---|---|
| **Rebuild the locations** (demo, HQ and slice) | `& $env:GODOT_BIN --headless --path . -s res://tools/world/build_demo.gd [-- --dry-run]`. **All or nothing** since M14: any error restores every file it wrote, prints `BUILD_DEMO FAILED`, exits 1. `--dry-run` writes nothing (`--fault=<stage>` is for its guard test). It **overwrites** the TileSets, prop scene, lighting presets, locations and location registry listed at its top; unchanged outputs keep their bytes. Sub-builders `build_demo_combat.gd`, `build_demo_hq.gd`, `build_slice*.gd`; slice text in `slice_texts.gd`. Once a built scene is edited by hand, the scene is the source of truth |
| **Rebuild the politics content** (M11 and the slice) | `& $env:GODOT_BIN --headless --path . -s res://tools/content/build_m11_content.gd`, then `--import`. Overwrites `content/factions/politics_content.tres`, its `op_demo_*`/`op_slice_*` operations and `csq_demo_*`/`csq_slice_*` bundles (the slice part comes from `build_m13_slice.gd`, which is not run alone). Registries are edited by hand. Then the factions lint and, for operations, the operation lint |
| **Rebuild the audio content** | `--import`, then `& $env:GODOT_BIN --headless --path . -s res://tools/content/build_m12_audio.gd`. If step 1 had to fix a loop flag it stops (exit 1) once: run both again. **Overwrites** `content/audio/audio_content.tres`. Then the audio lint `tests/m12/content_audio_real_test.gd` |

## Audio and art tools
| Task | Command |
|---|---|
| M14 synthesised sounds | `& $env:GODOT_BIN --headless --path . -s res://tools/audio/make_m14_<set>_sounds.gd` with `<set>` = `ability`, `awareness`, `combat` or `feed`; then `--import`, the audio builder and the audio lint. Deterministic (SHA-256 printed, recorded in `assets/PROVENANCE.md`); overwrites its outputs |
| Audio placeholder (M12) | `& $env:GODOT_BIN --headless --path . -s res://tools/audio/make_placeholder_sounds.gd`, then `--import`. Overwrites `assets/placeholder/audio/` |
| Asset credits | `& $env:GODOT_BIN --headless --path . -s res://tools/audio/make_credits.gd` after any `ASSET_LICENSES.md` change (writes `assets/CREDITS.md`; the audio lint fails while it is stale) |
| Render a pixel map | `& $env:GODOT_BIN --headless --path . -s res://tools/art/render_pixel_map.gd -- --in=<art_source/...txt> --out=<assets/...png>` |
| Convert a reference image | `& $env:GODOT_BIN --headless --path . -s res://tools/art/convert_reference.gd -- --in=<png> --out=<png> --size=32x32 [...]`. Exit 0, 1 failed, 2 bad arguments; options at the top of the script |
| Check an asset | `& $env:GODOT_BIN --headless --path . -s res://tools/art/check_asset.gd -- --in=<png> --size=32x32 [--grid=16] [--atlas] [...]`. Exit 0 valid, 1 invalid, 2 bad arguments |
| Palette swatch | `& $env:GODOT_BIN --headless --path . -s res://tools/art/make_swatch.gd` (after changing `art_source/palette/gravenholm.gpl`) |
| Board surface (M14 G6) | `& $env:GODOT_BIN --headless --path . -s res://tools/art/make_board_surface.gd` (deterministic) |

## Export
| Task | Command |
|---|---|
| **Owner-review build** | `.\tools\build\export_owner_review.ps1 [-Godot <console exe>] [-VerifyIn <sandbox dir>] [-TimeoutSeconds 120]`; `-VerifyFailClosed -VerifyIn <sandbox dir>` proves the guard. Output `builds\owner_review\` (exe, pck, `README.txt`). Its data goes only to `%APPDATA%\BloodAndSovereignty_OwnerReview\`. Verification runs are headless with `APPDATA` in the sandbox. **The owner reviews with this build** |
| Production build | `.\tools\build\export_windows.ps1 [-Out <path>] [-Godot <console exe>]`. Output `builds\windows\BloodAndSovereignty.exe` + `.pck` (git-ignored). **Never launched** since M14; the script's header line about a renamed copy is out of date |

## Disposable experiments (not part of the regression)
`tests/tech_trial/` (M2 candle room), `tests/art_scene/` (M3 art scene) and `tests/m4_playthrough/` (M4 scripted
route) are kept until a milestone needs them gone (M4 plan D14). Their scenes open a window: run them only through
`hidden_run.py` (not re-verified since M14). Options are at the top of `candle_room.gd`, `art_scene.gd` and
`playthrough.gd`; `python tests/m4_playthrough/jitter_analyse.py` analyses a playthrough capture.

## Runner noise
- GdUnit4 always prints two "Remote Debugger … 127.0.0.1:0" ERROR lines: harmless; judge a run by its exit code
  and the "Overall Summary" line.
- Every `--import` and editor shutdown prints 4 ERROR lines and 1 WARNING about leaks at exit from the Dialogue
  Manager addon's editor code (TDD §8.4.4): known noise. Any other ERROR line is real.
- Before claiming a change works, run at least the validator and the relevant suites, and say which ran.

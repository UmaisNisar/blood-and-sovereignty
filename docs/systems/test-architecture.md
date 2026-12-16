# Test architecture
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [TDD §11](../TECHNICAL_DESIGN_DOCUMENT.md#11-testing-and-verification),
[TDD §8.4.5](../TECHNICAL_DESIGN_DOCUMENT.md#845-testing-gdunit4); policy in [TESTING_POLICY.md](../governance/TESTING_POLICY.md);
commands in [COMMANDS.md](../governance/COMMANDS.md); [M6 plan §4](../../.claude/plans/m6-save-load-and-debug.md) (parallel-work
rules), [M14 plan §1](../../.claude/plans/m14-ux-redesign.md) (data safety);
[OB testing directive](../owner-briefs/OB-2026-11-02-immediate-testing-efficiency-directive-effective-now.md).

## Purpose
How the project's automated evidence is built: the validator, unit and integration suites, content lints, real-game
QA suites and harnesses, restart tests and genuine save fixtures.

## Player-facing behaviour (as implemented now)
None. Tests and harnesses are excluded from every export.

## Rules and constraints
- **GdUnit4 6.2.2** (owner, M2), in `addons/gdUnit4/`. Suites are `*_test.gd` extending `GdUnitTestSuite`. Exit 0
  pass, 100 fail. Verified on Godot 4.7.2 in M2 (its listed compatibility stops at 4.7.1; re-check on any upgrade).
- Tests use `user://test_saves/` and `user://test_settings/` only, set before anything can save or Main is ready;
  never `user://saves/` or `user://settings.cfg` (guards: `tests/m12/director_settings_guard_test.gd`,
  `tests/m13/flow_title_settings_guard_test.gd`).
- Real-game runs that need a window go through `tools/qa/hidden_run.py` only ([export and builds](export-and-builds.md)).
- Tests instance `core/main/main.tscn` with its defaults; never change those defaults (M13).
- Practice since M12: suites step time themselves (`Audio.advance(delta)`, `AudioDirector.update()`) instead of
  waiting on real time; the M8 arena's real-time waits are the known flaky case.

## Implementation
| Folder | Suites (`*_test.gd`) | Real-game `qa_*` | Restart test | Notes |
|---|---|---|---|---|
| `tests/tools/` | 0 | — | — | `validate_project.gd` (the validator) |
| `tests/` root | 1 | — | — | `project_settings_test.gd` |
| `tests/art/` | 7 | 0 | — | Art tools |
| `tests/m4/` … `tests/m13/` | 12, 16, 14, 25, 27, 28, 21, 23, 17, 25 | 2, 2, 1, 2, 4, 5, 3, 3, 4, 7 | M6–M13 | Per milestone; fixtures in each `fixtures/` |
| `tests/m14/` | 98 | 17 (`qa_*`, `qa2_*`, `qa3_*`, `qa4_*`) | yes | Plus `*_capture.tscn` harnesses for `hidden_run.py` |
| `tests/tech_trial/`, `tests/art_scene/`, `tests/m4_playthrough/` | 0 | — | — | **Disposable** experiments and tools (M4 D14), not in the regression |

Counts as of 2026-11-11: 314 suites in all.
- **Kinds of suite** (by file prefix): pure rule tables (`rules_*`, `*_resolver_*`, `roster_*`); autoload and
  section tests (`save_*`, `night_*`); scene tests with fakes; content lints (`content_*_lint_test.gd`,
  [content pipelines](content-pipelines.md)); guards (`*_guard_test.gd`); UI tests (`ui_*`, `screens_*`); `lead_*`
  (regression tests the lead added with a fix); `qa_*` (real-game scenarios, driving the real title and Main headless
  through `qa_session_mX.gd` and `qa_driver_mX.gd`, with the real registries).
- **Restart tests** (`tests/m<N>/qa_restart/run_restart_test.py` + `restart_harness_*.tscn`): two real Godot processes
  (save phase, then a fresh load phase). M14's is always headless. Each prints `RESTART_TEST[_MX] PASS` and exits 0.
- **Genuine save fixtures:** M6–M10 saves in `tests/m7/`–`tests/m11/fixtures/` ([save and load](save-and-load.md)).
- **Captures:** `tests/m*/*_capture.tscn` (25) write PNGs to `reports/` when run through `hidden_run.py`.
- Reports: `reports/<dir>` (git-ignored), from `runtest.cmd -rd`.

## Dependencies and interactions
- `runtest.cmd` reads `$env:GODOT_BIN` (machine path in `CLAUDE.local.md`). The validator and `--import` run first
  after adding a `class_name` script.

## Status
- Implemented M2–M14; each milestone's suites accepted with it. Last recorded full runs: M12 1,601/0 (2026-11-04),
  M13 1,724/0 (2026-11-04), M14 integration 2,132 cases with 42 failing (2026-11-08): all 42 were stale tests, no product bug, fixed in
  the drivers and suites. **M14 final regression: 2202 cases**, the 5 stale tests fixed and re-run 29/29; validator
  839/0; ledgers valid; `qa3_*` and `qa4_living_test` (11/11) passed ([M14 record, 2026-11-11](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11)). The record doesn't list the restart
  tests or `check_kb` as part of that run.

## Known limitations
- Flaky real-time waits in the M8 arena QA under host suspension (audit B K23).
- The `--window` option of the M6–M13 restart scripts opens a visible window: forbidden since M14 (use headless).
- Headless suites and restart tests run with the real `APPDATA`, so their `user://test_saves/` live inside the normal
  game folder ([testing policy](../governance/TESTING_POLICY.md) §4, open item).
- No real-game scenario for a failed turning or a betrayal (K4). No physical-controller test (K20).
- TDD §11 has no M13 or M14 rows.

## Tests
- This sheet's subject. The validator itself is checked by `tests/m14/` builder guards and by M2's broken-script proof.

## Planned or proposed
- Nothing scheduled beyond keeping each milestone's suites and the regression definition current.

## History
- M2: validator and GdUnit4. M4: `m4_playthrough` (visible window; superseded by `hidden_run.py` captures in M14).
  M6: first restart test. M10: risk-based policy (owner, 2026-11-02). M14: `hidden_run.py`, always-headless restart.

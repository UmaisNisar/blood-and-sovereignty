# Testing policy

Authority: how work on Blood & Sovereignty is verified: the five test levels, who runs what, data isolation,
evidence and the regression definition. It restates the owner's testing instructions (precedence level 1,
[AUTHORITY.md](AUTHORITY.md)); where it adds procedure, the procedure is marked *Claude decided (delegated)*.
Status: current. Last reviewed: 2026-11-11.
Sources (owner instructed unless marked):
- [OB-2026-11-02 testing-efficiency directive](../owner-briefs/OB-2026-11-02-immediate-testing-efficiency-directive-effective-now.md)
  (risk-based testing from M10; mutation priorities; reporting), and
  [OB-2026-11-02 M9 mutation results accepted](../owner-briefs/OB-2026-11-02-m9-mutation-testing-results-reviewed-and-accepted.md);
- [OB-2026-11-02 M9 acceptance and autosave preservation](../owner-briefs/OB-2026-11-02-m9-acceptance-autosave-preservation-and-q-60-handoff.md)
  (the owner's saves; isolated test directories);
- [OB-2026-11-08 M14 feedback](../owner-briefs/OB-2026-11-08-m14-owner-feedback-ux-redesign-and-vertical-slice-improvemen.md)
  and addenda [1](../owner-briefs/OB-2026-11-08-m14-addendum-adrian-s-vampire-ability-set.md),
  [2](../owner-briefs/OB-2026-11-08-m14-addendum-2-hud-ability-controls-journal-map-and-gameplay.md),
  [3](../owner-briefs/OB-2026-11-08-m14-addendum-3-world-awareness-ability-refinement-journal-na.md),
  [4](../owner-briefs/OB-2026-11-11-m14-addendum-4-living-characters-cinematic-personality-world.md) (hidden and silent QA;
  never the production export; keyboard and gamepad; exported-build testing);
- [OB-2026-11-08 token and agent efficiency](../owner-briefs/OB-2026-11-08-m14-process-improvement-token-and-agent-efficiency.md)
  §4 (the five-level summary; reuse accepted evidence);
- [OB-2026-11-11 KB brief](../owner-briefs/OB-2026-11-11-blood-sovereignty-project-knowledge-base-and-governance-fram.md) §F;
- CLAUDE.md "Testing policy", "Verifying work" and "The owner's personal saves"; the parallel-work rules in the
  [M6 plan §4](../../.claude/plans/m6-save-load-and-debug.md) (owner, after M5; date not stated); the
  [M14 plan §1, §4B](../../.claude/plans/m14-ux-redesign.md) "Safety".

Commands for everything below: [COMMANDS.md](COMMANDS.md). Suites and harnesses: [test architecture](../systems/test-architecture.md).

## 1. Principles
- Testing gives **meaningful confidence**; it is not a second development project (owner, 2026-11-02).
- **Never weaken or remove tests or acceptance criteria** to save time or tokens, and never conceal a failure.
- **Never claim something works without verifying it.** A clean parse is not a working feature. Say exactly how it
  was verified (validator, named suites, real-game scenario, exported build); if Godot could not be run, say so.
- Optimise for finished game quality per unit of effort, not for counts of tests, mutants, agents or tokens
  (owner, 2026-11-08).

## 2. The five levels (owner, KB brief §F)

| Level | What | Tools | When |
|---|---|---|---|
| **1. Fast checks** | Scripts parse, scenes load, content is valid, the changed component's unit tests pass | The validator; `--check-only`; focused GdUnit suites of the changed files; the content lints for changed content; `check_ledgers` for changed assets; `tools/docs/check_kb.py` for changed docs | Every change |
| **2. Integration** | The changed system works with the systems it touches | The relevant integration suites (autoload and Main wiring, save round trips, `*_integration_*`, `ui_*_wiring_*`) | Every change to a system's contract or wiring |
| **3. Real-game QA** | The game behaves as a player would see it | `qa_*` suites (the real title and Main, headless, real registries); restart tests; `hidden_run.py` scenarios and captures; the exported owner-review build | Focused scenarios for **every new acceptance criterion**, at milestone completion (and earlier for critical gameplay) |
| **4. Selective risk-based mutation** | The tests catch the important failure modes | Deliberate breakage **in an isolated project copy**, a small representative set | Milestone completion, critical new logic only |
| **5. Full regression** | Nothing else broke | The definition in §8 | **Once** at milestone completion |

**During implementation:** levels 1 and 2 for what changed. Don't rerun the whole historical suite after minor
changes. **At milestone completion:** one full regression (§8), focused real-game scenarios for every new acceptance
criterion, an independent review, and selective mutation.

## 3. Ownership and QA expectations
- **One QA agent owns test execution and evidence** at milestone completion (owner, 2026-11-02 and 2026-11-08). It
  runs the regression, the real-game scenarios and the mutation set, and writes the QA record.
- **Implementers** run levels 1–2 for their own files only. In a shared tree, an agent runs only its own suites until
  the lead says the tree is integrated; QA starts after integration (M6 plan §4).
- **The independent reviewer** looks for correctness, architecture, security, regressions and missed edge cases. It
  gets the requirements, the changed files and the test results, and does **not** repeat QA.
- **The lead** integrates, routes findings to the owning agent one at a time, and checks the final files.
- **Bug fixes** come with a test that fails without the fix (M14 practice: "each fix has a test that fails without it,
  checked by reverting the fix"). The check is a breakage, so it follows §4's isolation rule.
- Mutation priorities: save integrity and migration; player-state transitions; recruitment consent and turning;
  quest progression and consequential branching; resource accounting; security-sensitive validation; other
  high-risk new mechanics. **Don't mutate** UI presentation, static content, trivial accessors, code already well
  covered, or unchanged accepted systems. Stop once the confidence is there.

## 4. Isolation and data safety (mandatory)
- **The owner's data is off limits:** `user://saves/` and `user://settings.cfg` in
  `%APPDATA%\Godot\app_userdata\Blood & Sovereignty\`, and the owner-review profile
  `%APPDATA%\BloodAndSovereignty_OwnerReview\`. Never read, list, write, migrate, restore or delete anything there,
  not even to check timestamps. **If it is unclear who made a save, preserve it; restoring is the owner's decision.**
- **Tests:** set `SaveManager.save_dir` to a folder under `user://test_saves/` **and** `Audio.settings_path` to a
  file under `user://test_settings/` before anything can save or Main is ready; delete what the test made. Guards:
  `tests/m12/director_settings_guard_test.gd`, `tests/m13/flow_title_settings_guard_test.gd`.
- **Every game run that is not headless goes through `tools/qa/hidden_run.py`:** hidden desktop, `--audio-driver
  Dummy`, sandbox `APPDATA`, no focus changes. Never a visible window or sound on the owner's desktop.
- **Never launch the production export** (`builds/windows/`). `hidden_run.py` refuses it.
- **Deliberate breakage and mutation happen only in an isolated, renamed project copy** (its own user folder),
  never in the real tree (M6 plan §4; M9–M13 used copies named "BaS Mx Mutants").
- Ad-hoc headless scripts and probes redirect both paths as tests do, or run through `hidden_run.py`.
- **Headless runs use a sandbox `APPDATA` (owner instructed, 2026-11-11, fun brief §9: "Test saves and application
  data must be isolated outside the normal game data folder"):** every headless Godot run (GdUnit, the validator,
  restart tests, builders, probes) sets `$env:APPDATA = "R:\repos\bas-review-sandbox\appdata_tests"` in the same
  PowerShell command. Godot's whole user folder (`test_saves`, `test_settings`, logs) then lands in the sandbox.
  Verified 2026-11-11 (lead): a run wrote `Godot\app_userdata\Blood & Sovereignty\` inside the sandbox.
  > **Superseded (2026-11-11, by the fun brief §9):** the earlier open item said headless runs used the real
  > `APPDATA` and asked for a decision (ISS-121). Current: the rule above.

## 5. Exported-build verification
- QA of an exported build uses **only the owner-review build** (`tools/build/export_owner_review.ps1`), whose data
  goes to its own folder, run headless or through `hidden_run.py --exe <review exe> --env APPDATA=<sandbox>`.
- After each review export: `-VerifyIn <sandbox>` (starts, names the sandbox's review folder) and, when the guard or
  presets changed, `-VerifyFailClosed`.
- Check the layout on the 640×360 canvas once, and spot-check 1280×720, 1920×1080 and 1366×768 (M14 F10). The owner
  asked for "actual exported gameplay" for critical features (M14 addendum 1): include at least the opening, a fight,
  a save, quit and Continue (as QA pass 2 did on 2026-11-08).

## 6. Keyboard and controller testing
- **Exists:** automated tests with synthetic keyboard and gamepad events for the input map, menus, dialogue, the
  ability bar, the map and notices ([input](../systems/input-and-controllers.md)); real-game QA posts keyboard input
  through `hidden_run.py`. Every screen must work with keyboard and gamepad (M14 F10).
- **Deferred:** a **physical controller** test, the camera's visual check in motion and the movement-feel assessment
  go to the owner's full-game review (owner, M4–M8 acceptances). `hidden_run.py` cannot send gamepad or mouse input,
  so real-game gamepad coverage is synthetic only; say so in every record that touches input.

## 7. Evidence
- **Record** each QA pass in the milestone plan's §Record (or the plan's record section): date; suites and counts;
  every failure with its cause or owner; restart PASS lines; the exported-build check; the mutation scope and why;
  areas intentionally untested; remaining risk. Concise: counts, plus details only for failures. No logs.
- `reports/` is scratch (git-ignored), not a record. The milestone register and the system sheets cite the record.
- **Reuse accepted evidence for unchanged systems** (owner, 2026-11-08): cite the accepting record (plan section and
  date) instead of re-running. A system counts as changed when its files, its content or a contract it depends on
  changed; then levels 1–3 apply to it again. The full regression at milestone end covers the rest.
- **Per-milestone report to the owner** (2026-11-02): the full-suite result; focused integration and real-game
  results; the mutation scope and why; untested areas; review findings; remaining quality risk. Since 2026-11-08 also
  the resource-efficiency summary.

## 8. The full regression (Claude decided (delegated), 2026-11-11, consolidating M10–M14 practice; accepted by the lead 2026-11-11)
Run once at milestone completion, by the QA agent:
1. `--import`, then the validator (exit 0).
2. The whole GdUnit suite: `runtest.cmd --headless -a res://tests --ignoreHeadlessMode -c` (every `*_test.gd` under
   `tests/`, the real-game `qa_*` suites and every lint included). Pass means exit 0.
3. Every restart test, M6 to the current milestone (§9), headless.
4. `check_ledgers` (must pass) and `check_ledgers --release` (report the result; it fails by design while
   `candidate` assets remain).
5. `python tools/docs/check_kb.py` (report its findings).

**Not part of it** (disposable, kept until a milestone needs them gone, M4 plan D14): `tests/tech_trial/`,
`tests/art_scene/`, `tests/m4_playthrough/`. They hold no `*_test.gd`, and their scenes open visible windows, so they
are never run outside `hidden_run.py`.

## 9. Restart tests
Each runs two real Godot processes (save, then a fresh load) and needs `$env:GODOT_BIN`. Run them headless; **never
use the `--window` option** of the M6–M13 scripts (M14 rule).

| Test | Command | PASS line | Data (under `user://`) |
|---|---|---|---|
| M6 | `python tests/m6/qa_restart/run_restart_test.py` | `RESTART_TEST PASS` | `test_saves/qa_restart/` |
| M7 | `python tests/m7/qa_restart/run_restart_test.py` | `RESTART_TEST_M7 PASS` | `test_saves/qa_m7_restart/` |
| M8 | `python tests/m8/qa_restart/run_restart_test.py` | `RESTART_TEST_M8 PASS` | `test_saves/qa_m8_restart/` |
| M9 | `python tests/m9/qa_restart/run_restart_test.py` | `RESTART_TEST_M9 PASS` | `test_saves/qa_m9_restart/` |
| M10 | `python tests/m10/qa_restart/run_restart_test.py` | `RESTART_TEST_M10 PASS` | `test_saves/qa_m10_restart/` |
| M11 | `python tests/m11/qa_restart/run_restart_test.py` | `RESTART_TEST_M11 PASS` | `test_saves/qa_m11_restart/` |
| M12 | `python tests/m12/qa_restart/run_restart_test.py` | `RESTART_TEST_M12 PASS` | `test_saves/qa_m12_restart/`, `test_settings/qa_m12_restart/audio.cfg` |
| M13 | `python tests/m13/qa_restart/run_restart_test.py` | `RESTART_TEST_M13 PASS` | `test_saves/m13_qa/restart/`, `test_settings/m13_qa/restart.cfg` |
| M14 | `python tests/m14/qa_restart/run_restart_test.py` | `RESTART_TEST_M14 PASS` | `test_saves/m14_qa/restart/`, `test_settings/m14_qa/restart.cfg` |

The harnesses assert the **current** save version (7), so a format change updates every harness.

## 10. Rules against redundant work
- Don't rerun the whole historical suite after minor changes; don't let agents rerun identical suites without a
  reason; the reviewer doesn't repeat QA; don't duplicate real-game scenarios across agents.
- Reuse established fixtures, sessions (`qa_session_mX.gd`) and drivers rather than writing new harnesses.
- Prefer concise summaries to long logs; don't generate enormous test output.

## 11. Changes to this policy
Changes that affect the owner's testing instructions or data protections need the owner's approval; procedural
refinements are recorded in [GOVERNANCE.md](GOVERNANCE.md)'s change log with a date and reason.

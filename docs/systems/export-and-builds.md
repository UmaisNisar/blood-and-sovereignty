# Export and builds
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [TDD §9 "The vertical slice (M13)"](../TECHNICAL_DESIGN_DOCUMENT.md#the-vertical-slice-m13),
[TDD §9 "The UX redesign (M14)"](../TECHNICAL_DESIGN_DOCUMENT.md#the-ux-redesign-m14),
[M13 plan](../../.claude/plans/m13-vertical-slice.md) H8 and "owner-review build", [M14 plan §1, §4B](../../.claude/plans/m14-ux-redesign.md);
owner briefs [M14 feedback](../owner-briefs/OB-2026-11-08-m14-owner-feedback-ux-redesign-and-vertical-slice-improvemen.md) §data safety,
[M13 acceptance](../owner-briefs/OB-2026-11-04-m13-reviewed-i-accept-the-m13-implementation-and-its-reporte.md);
commands in [COMMANDS.md](../governance/COMMANDS.md); rules in [TESTING_POLICY.md](../governance/TESTING_POLICY.md).

## Purpose
Produce Windows builds, and give the owner a review build that can never touch the saves and settings of the
normal game folder. Run the game for QA without ever showing a window or playing a sound on the owner's desktop.

## Player-facing behaviour (as implemented now)
- **Production export** ("Windows Desktop"): `builds/windows/BloodAndSovereignty.exe` + `.pck`. It uses the normal
  user folder `%APPDATA%\Godot\app_userdata\Blood & Sovereignty\`. **Never launched for QA** (since M14).
- **Owner-review build** ("Windows Owner Review", feature `owner_review`):
  `builds/owner_review/BloodAndSovereignty_OwnerReview.exe` + `.pck` + `README.txt`. All its data (saves, settings,
  logs, caches) goes to `%APPDATA%\BloodAndSovereignty_OwnerReview\`. If it ever finds itself in another folder, it
  shows an error and quits before reading or writing saves or settings. **The owner reviews with this build.**
- Both start at the title screen. Both exclude `tests/`, `tools/`, gdUnit4, `docs/`, `reports/`, `art_source/`,
  `builds/`, C# files and the Dialogue Manager's example balloons.

## Rules and constraints
- Export only with the scripts below (M13 H8). Godot 4.7.2 export templates are needed.
- **Never launch the production export** (owner, M14 briefs). **Never access the owner's real saves or settings**
  or the owner-review profile (`%APPDATA%\BloodAndSovereignty_OwnerReview`).
- **Every non-headless game run goes through `tools/qa/hidden_run.py`:** hidden Win32 desktop, `--audio-driver
  Dummy`, sandbox `APPDATA`, input by message, capture by `PrintWindow`, kill-on-close job and hard timeout
  (owner, M14: "Automated QA must run hidden and silent").
- Release builds may ship only `release-approved` assets (TDD §13, 2026-11-01); no release filter step exists yet
  beyond `check_ledgers --release`, which fails today by design ([art](art-pipeline-and-licensing.md)).

## Implementation
- `export_presets.cfg`: preset 0 "Windows Desktop", preset 1 "Windows Owner Review" (`custom_features="owner_review"`).
- `project.godot`: `config/use_custom_user_dir.owner_review=true`, `config/custom_user_dir_name.owner_review=
  "BloodAndSovereignty_OwnerReview"` (feature-suffixed, so only that build uses them).
- `tools/build/export_windows.ps1` (production); `tools/build/export_owner_review.ps1` (`-VerifyIn <sandbox>` runs
  the build headless with `APPDATA` in the sandbox and checks the startup line; `-VerifyFailClosed` proves the guard
  quits on a wrong folder); `tools/build/owner_review_README.txt`.
- `core/main/owner_review_guard.gd` (`OwnerReviewGuard`), called by `EventBus._ready` (the first autoload) and the
  title screen; inert without the feature. Compares path strings only; never opens a folder.
- `tools/qa/hidden_run.py`: CLI and Python API (`HiddenRun`); refuses (exit 2) the production export, the editor, the
  real or a parent `APPDATA`, bare scene arguments, a second `--scene`, and any run that starts neither a
  `res://tests/` or `res://tools/` scene nor an exported build. `--self-test` uses
  `tests/m14/fixtures/hidden_run_fixture.tscn`.

## Dependencies and interactions
- The guard runs before any autoload touches `user://`; `SaveManager` and `Audio` touch it only when the title asks.
- QA harnesses write captures to `reports/` (git-ignored) or an absolute folder; `run.user_dir` is the sandbox.

## Status
- Production export: Implemented M13 (implementation accepted 2026-11-04). Owner-review build and `hidden_run.py`:
  Verified in M14: the exe smoke test (title, letter, Hanne leaving, board, quay, bench save, Continue, a version-6
  save loaded and re-saved as version 7) passed on the 09:19 build; the review build was re-exported at 10:05 with
  the review fixes and verified in a sandbox ([M14 record, 2026-11-11](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11)). M14 not owner accepted yet.

## Known limitations
- `tools/build/export_windows.ps1`'s header still says QA runs the production build "in a renamed project copy"
  (M13 H8), superseded by the M14 never-launch rule (audit B #46–47).
- `hidden_run.py` is Windows-only, posts keys without modifier state, and has no mouse or gamepad input.
- The production build shares the normal user folder, so Continue lists the owner's own saves (audit B K36).
- Headless test runs (`runtest.cmd`, restart tests) are not run through `hidden_run.py` and use the real `APPDATA`
  with `user://test_saves/` subfolders (see [testing policy](../governance/TESTING_POLICY.md) §4).

## Tests
- `tests/m13/flow_owner_review_test.gd` (the guard, the presets, the feature-suffixed settings).
- `python tools/qa/hidden_run.py --self-test` (prints `HIDDEN_RUN_SELF_TEST PASS`).
- `export_owner_review.ps1 -VerifyIn` and `-VerifyFailClosed` (scripted checks of a real export).

## Planned or proposed
- Release packaging, Steam builds and a release asset filter (M18).

## History
- M13 H8: production export; QA of it in a renamed project copy. M14: that route was replaced by the owner-review
  build and the hidden runner; the production exe is never launched.

# KB intake: D3 (meta and tech systems, testing policy, commands, validator)

Append-only. One line per item: id · location · finding · suggested register / owner. Items already in audit B §5 or
§7 are not repeated; the D3 sheets cite them by their audit B number (K1–K40, #1–#55) until ISS ids exist.

## Stale text and conflicts
- D3-01 · TDD §11 (L3671–3702) · no M13 or M14 rows; the "Gameplay: manual play in the editor" row and "verified only when it has been run in Godot" conflict with the M14 hidden-and-silent rule and the owner's deferred playtests · ISSUES (doc debt) / D4 (TDD)
- D3-02 · `tools/build/export_windows.ps1` header L6–7 · "QA runs the build only in a renamed project copy (M13 plan H8)"; superseded by the M14 never-launch rule (audit B #46–47 cover CLAUDE.md and P-M13, not the script) · ISSUES (doc debt in code; needs a code-owner edit)
- D3-03 · `systems/audio/audio_world_cues.gd` header L15–16 · Senses turn-off "or Blood running out": Senses is free since M14 §4C G2 · ISSUES (doc debt in code)
- D3-04 · `tests/m9/qa_restart/run_restart_test.py` L1 "(save version 4)", `tests/m11/qa_restart/run_restart_test.py` L1, L7 and `restart_harness_m11.gd` L3, L17 "version 6"; the harnesses assert 7 · extends audit B K39 · ISSUES (doc debt in tests)
- D3-05 · M14 plan §4A L127 · the `[PROPOSED]` input table still lists Bolt I/RB, Grasp O/LB and Frenzy U/R3 keys, not marked superseded by §4C G2 (audit B #14 covers L448–455 only) · lead (plan)
- D3-06 · CLAUDE.md "Verifying work" · "Test inside Godot where possible: run the scene, observe the behaviour" reads as a visible run; conflicts with the M14 hidden-run rule · lead (CLAUDE.md slimming; TESTING_POLICY §1 has the current wording)
- D3-07 · CLAUDE.md L409–412 and L488 · the "renamed project copy" route for ad-hoc runs is superseded for any windowed run by `hidden_run.py` (sandbox APPDATA); still valid for mutation copies · lead (CLAUDE.md)

## Testing and safety gaps
- D3-08 · headless runs (`runtest.cmd`, every `run_restart_test.py`, the builders, the validator) use the real `APPDATA`, so `user://test_saves/`, `user://test_settings/` and Godot's logs land inside `%APPDATA%\Godot\app_userdata\Blood & Sovereignty\`. Consistent with the 2026-11-02 rule (isolated test directories) but not with the M14 plan §4B wording "Never touch %APPDATA%\Godot\app_userdata\Blood & Sovereignty". Candidate fix (unverified): set `APPDATA` to a sandbox for headless runs · ISSUES (needs lead or owner decision); recorded as an open item in TESTING_POLICY §4
- D3-09 · `tests/m6`–`m13/qa_restart/run_restart_test.py` `--window` option · opens a visible window, forbidden since M14; documented as "never use" in COMMANDS and TESTING_POLICY, but the option still exists · ISSUES (test debt)
- D3-10 · `tools/qa/hidden_run.py` · posts keyboard keys only (no gamepad, no mouse, no modifier state), so real-game gamepad coverage is synthetic only; complements audit B K20 (physical controller deferred) · ISSUES (accepted limitation, or test debt)
- D3-11 · export · no release asset filter: `export_presets.cfg` excludes folders but not `candidate` assets; the TDD §13 2026-11-01 row ("the export filter when the preset is created") isn't built; `check_ledgers --release` is the only gate · ISSUES (M18 task) / D4
- D3-12 · disposable folders `tests/tech_trial/`, `tests/art_scene/`, `tests/m4_playthrough/` · their scenes open windows and haven't been run through `hidden_run.py` since M14 · ISSUES (info)
- D3-13 · M14 evidence · a full M14 run (`reports/full_m14d.log`) was in progress on 2026-11-11 at 10:00; the plan's §5 still has no record after the addendum-3 review (audit B K24, G10) · lead (M14 record)

## Decisions to record
- D3-14 · TESTING_POLICY §8 · the full-regression definition (validator, whole suite, every restart test M6→current, both ledger checks, check_kb) is *Claude decided (delegated)*, 2026-11-11, consolidating M10–M14 practice · decision register (D1) or GOVERNANCE change log (lead)
- D3-15 · `tools/docs/check_kb.py` · the header check exempts `docs/engine-reference/**` (third-party engine notes) besides the OB briefs and templates; the milestone check skips `.claude/` (audit A uses M1–M20 as item ids) and refs after a hyphen ("A-M19") · lead (confirm or remove the exemptions)
- D3-16 · CLAUDE.md "Commands", "Testing policy", "Verifying work" · now in `docs/governance/COMMANDS.md` and `TESTING_POLICY.md`; CLAUDE.md should keep the hard rules and link · lead

## Validator findings in other owners' files (run 2026-11-11)
- D3-17 · `docs/ROADMAP.md`, `docs/TECHNICAL_DESIGN_DOCUMENT.md` L1–5 · header: no `Authority:`, `Status: draft…`, no `Last reviewed:` · D4
- D3-18 · `docs/quests/*.md` (7 files) · no `Authority:` / `Status:` / `Last reviewed:` header (they use "Status: [PROPOSED] design note") · D1 or lead
- D3-19 · `docs/project/REQUIREMENTS.md` · 32 Status cells outside the implementation vocabulary ("Decision accepted; Not started", "Owner instructed", "Proposed (open)", "Verified to M13; M14 Implemented"); suggest separate Decision status and Implementation status columns · D4
- D3-20 · `docs/project/REQUIREMENTS.md:38` · broken anchor `../GAME_DESIGN_DOCUMENT.md#122-operations` (heading is `#122-operations-political-and-aggressive`) · D4
- D3-21 · `docs/systems/journal-and-documents.md:53` · cites `assets/ui/journal/`, which doesn't exist · D2

## Debt detail for existing items
- D3-22 · audit B K10 ("fifteen scripts over 300 lines, list not in the docs") · seen in this review: `operations_board.gd` 536, `night_cycle.gd` 512, `factions_section.gd` 509, `guidance_director.gd` 480, `guidance_card.gd` 408, `title_screen.gd` 398, `debug_menu.gd` 391, `audio_manager.gd` 386, `audio_settings_screen.gd` 350, `audio_director.gd` 341, `faction_manager.gd` 345, `roster_manager.gd` 580, `game_state.gd` 417, `save_manager.gd` 408; builders `build_demo.gd` 927, `build_slice.gd` 765, `build_m11_content.gd` 536, `build_m13_slice.gd` 412 · ISSUES (K10)

## Final validator run (2026-11-11, after the other agents' edits)
- D3-23 · `python tools/docs/check_kb.py`: 167 files, 40 findings (header 7: the `docs/quests/` notes, D3-18; links 1: D3-20; vocab 32: D3-19), 0 warnings. D3-17 (ROADMAP and TDD headers) and D3-21 (journal sheet path) no longer reproduce

## Lead update (2026-11-11, after M14 QA)
- D3-24 · D3-13 resolved: the M14 final QA is recorded in the M14 plan §5 "Record: addendum 4 built, reviewed and verified (2026-11-11)" (2202-case regression, `full_m14d.log`); the D3 sheets' M14 parts now say Verified and cite it
- D3-25 · D3-14 settled: the lead accepted the full-regression definition as Claude decided (delegated); still to be logged in the decision register or the GOVERNANCE change log
- D3-26 · D3-08 (test data inside the normal game folder) stays open for the lead's handoff; no code changed
- D3-27 · M14 record vs TESTING_POLICY §8: the record doesn't say whether the restart tests and `check_kb` ran in that regression · lead (record), for the next milestone

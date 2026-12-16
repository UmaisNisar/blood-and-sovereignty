# M5 dialogue runner spike: Dialogue Manager v4.1.0

Agent A2, 2026-11-02. Plan D1; TDD §8.1, §8.4.4. All work ran in a throwaway copy of the project
(`<scratchpad>\a2\spike_project\`), never in the real project.

## Decision: adopted (lead, 2026-11-02)
**Dialogue Manager v4.1.0 is installed** in `addons/dialogue_manager/`. This is option 1 below.

- **The lead's reading of criterion 6:** TDD §8.4.4 criterion 6 is "works on Godot 4.7.2", and that
  passes. The stricter wording "imports with no errors" came from the lead's brief, not from the TDD.
- **Known issues, recorded by the lead in the TDD:**
  - the editor-exit leak lines on `--import`;
  - the run-time reference cycle, worked around by `DialogueSession._unlink()`.
- **Next review:** v4.2.x gets a new spike once it is at least two weeks old.
- **How it was installed:**
  - from the archive verified above, with the SHA-256 checked again before copying;
  - the installed folder is identical to the archive (`diff -r`), 189 files;
  - not through the editor's self-update.
- **`project.godot`** gained only the three entries under "Configuration" below (diff checked).

**Per machine: turn off the update check.** v4.1.0 has no setting for it in its UI or in `project.godot`.
The only switch is the `check_for_updates` key in `user://dialogue_manager_user_config.json`.
- **Where:** on this machine the file is
  `%APPDATA%\Godot\app_userdata\Blood & Sovereignty\dialogue_manager_user_config.json`. The addon creates
  it the first time the editor or `--import` loads the plugin; my headless imports created it on
  2026-11-02 with `"check_for_updates":true`.
- **How:** with the editor closed, set `"check_for_updates":false` in that file. Each machine does this
  once.
- **While it is on,** the editor sends one GET to `https://api.github.com/repos/nathanhoad/godot_dialogue_manager/releases`
  when the plugin's main view loads, and again every 12 hours. I did not check whether headless
  `--import` runs that request.

**Never use the addon's self-update** (its "update" button or download panel). It downloads the latest
release and overwrites `res://addons/dialogue_manager/`, bypassing the pinned, verified version.
Upgrades go through a new spike and a verified archive, like this one.

## Spike finding (before the decision): one criterion only partly passed

Ten of the eleven criteria passed with evidence. **Criterion 6, as worded in the brief ("imports with no
errors"), partly passed.**
- The addon imports and runs correctly on Godot 4.7.2, and the validator stays clean.
- But every `--import` (and every editor shutdown) now prints 4 `ERROR` lines and 1 `WARNING` about
  leaks at exit. The project without the addon prints none.
- v4.1.0 also has a reference cycle that logs `ERROR: 2 resources still in use at exit` after any
  conversation. That one is worked around in our session code.

## Version, source, licence
- **Release:** `v4.1.0` ("v4.1.0 for Godot 4.7"), published 2026-09-04T04:30:30Z. The release has no asset.
- **Download:** `gh release download v4.1.0 -R nathanhoad/godot_dialogue_manager --archive=zip` gave
  `godot_dialogue_manager-4.1.0.zip`, 250,593 bytes, SHA-256
  `48cdc626e01a91dce21bfc905900edf634ba3b93d979663565bbb4388d5afd1a`.
- **Contents:** only `addons/dialogue_manager/`; `plugin.cfg` says version 4.1.0.
- **Licence:** `addons/dialogue_manager/LICENSE` is MIT, "Copyright (c) 2022-present Nathan Hoad and
  Dialogue Manager contributors".

## Security grep (before running anything)
Searched for `OS.execute`, `OS.shell_open`, `OS.create_process`, `HTTPRequest`, `HTTPClient`, `StreamPeer`,
`TCPServer`, `PacketPeer`, `UDPServer`, `WebSocket`, `ENet`, `JavaScriptBridge`, `OS.kill`, and for file
writes. All hits are in **editor-only** code. None is in the runtime runner (`dialogue_manager.gd`).

- **Network (`components/update_button.gd`):** when the editor opens, it sends one GET to
  `https://api.github.com/repos/nathanhoad/godot_dialogue_manager/releases`, then repeats every 12 h.
  - It can be turned off per machine with the user setting `check_for_updates` in
    `user://dialogue_manager_user_config.json`. There is no project setting for it.
- **Self-update (`components/download_update_panel.gd`):** only when the user clicks "update". It
  downloads the new release to `user://temp.zip` and overwrites `res://addons/...`.
  - This would bypass the pinned version. **Never use it.**
- **`OS.shell_open` (`blank_slate.gd`, `main_view.gd`):** opens GitHub, itch.io, Patreon and wishlist
  links in a browser on button clicks.
- **`OS.create_process` (`plugin.gd:128`):** opens a `.dialogue` file in an external editor, only if
  that is configured in both the editor settings and the addon settings.
- **File writes:** all go to `res://` or `user://`:
  - the importer's compiled `.tres` files in `.godot/imported`;
  - dialogue files saved from its editor, find and replace, and generated balloon scenes;
  - CSV and POT exports;
  - `ProjectSettings.save()` for its own settings, **plus `internationalization/locale/translations_pot_files`**
    (see Configuration).
- **Runtime surface:** by default, dialogue expressions can:
  - call any autoload, any property or method of the current scene, Engine singletons and global
    classes;
  - use `load()`;
  - use `using <Autoload>`.

  This is the "default usage does not fit" risk in TDD §8.4.4. It is closed by the lint and by a
  run-time access filter (criterion 1).

## The criteria
Evidence logs are in `<scratchpad>\a2\logs\`. The spike's first raw-runner suite is
`<scratchpad>\a2\evidence\dm_spike_test.gd`. The final suites are `tests/m5/dialogue_*` in the spike copy,
run with `runtest.cmd --headless -a res://tests/m5 --ignoreHeadlessMode -c`: **20 test cases, 0 errors,
0 failures, exit 0.**

| # | Criterion | Result | Evidence |
|---|---|---|---|
| §8.1-1 | One conversation with a choice | **Pass** | `dialogue_conversation_test`: the Lamplighter's first conversation stops at a choice, and `choose(i)` continues it. Before the content existed, the raw-runner suite did the same with `get_next_dialogue_line` |
| §8.1-2 | A condition on a GameState flag, through the bridge | **Pass** | `if story.has_flag("flag_demo_read_letter")` and the response condition `[if story.has_flag(...) /]`. `test_the_letter_unlocks_an_investigative_response`: 3 responses without the flag, 4 with it |
| §8.1-3 | A mutation that sets a flag, through `apply` | **Pass** | `do story.apply("csq_demo_ferryman_called")`. `test_every_first_conversation_ends_by_calling_the_ferryman`: the flag is off before and on after, on all four paths |
| §8.1-4 | A portrait | **Pass** | Speakers are character ids. `test_speakers_resolve_to_names_and_portraits`: `char_adrian` gives "Adrian" and `portrait_adrian.png` (the same object); the Lamplighter gives a null portrait |
| §8.1-5 | A custom box can drive it: headless, no example balloon | **Pass** | Every suite drives the runner with no balloon. The raw-runner suite's `test_no_balloon_created`: the root's children stay EventBus, GameState, SceneRouter, DialogueManager and the test runner |
| §8.4.4-1 | Only a narrow bridge, passed per conversation; no autoload of its own for state | **Pass** (with configuration) | The bridge is passed in `extra_game_states` as `{"story": StoryBridge}`, one per `start()`. The addon has its own `DialogueManager` autoload for the runner, but state access needs none. The default runner **does** reach other autoloads: `do GameState.set_flag(...)` set the flag in `test_unguarded_autoload_call_reaches_gamestate`. So the session installs `validate_member_access`, which allows only `StoryBridge` and its four methods. With it, the same line was refused with an assert and the flag stayed unset (`SPIKE guarded flag set: false`). In the content break test below, the planted `GameState` call was refused at run time too. `dialogue_bridge_test::test_the_runtime_filter_allows_only_the_bridge_methods` |
| §8.4.4-2 | A lint that rejects non-bridge calls and unregistered ids | **Pass** | `tests/m5/dialogue_lint.gd` compiles each file with the addon's own `DMCompiler` and checks every condition and mutation token. `test_the_lint_reports_every_planted_violation`: all 23 planted violations in `fixtures/dialogue_lint_violations.dialogue.txt` are reported, and the real file has none. Break test: disabling the consent check made that test fail ("Not reported: 'csq_record_consent' …") |
| §8.4.4-3 | No random line selection | **Pass** | The runner's RNG (`_rng`) is used only for `%` random lines, `[[a\|b]]`, `roll_dice()` and an id on the C# path. 4.1.0 seeds it with `hash(project name)` (4.2.0 randomises the seed, #1321). The lint bans all three constructs. `test_the_same_choices_give_the_same_conversation` passes |
| §8.4.4-4 | Headless, GdUnit4, choosing by index | **Pass** | All 10 `dialogue_conversation_test` cases use `DialogueSession.choose(index)`, headless |
| §8.4.4-5 | Each response carries its approach | **Pass** | `[#approach=empathetic]` tags arrive in `DialogueResponse.tags`; `get_tag_value("approach")` fills `DialogueResponseView.approach`. Tag-to-approach mapping is tested in `test_first_conversation_offers_three_approaches_without_the_letter`; the lint requires exactly one valid approach per response |
| §8.4.4-6 | Works on Godot 4.7.2: imports with no errors, validator clean | **Partial** | Works: `--import` exits 0 and `demo_yard.dialogue` imports. The validator reports `checked=119 failed=0`. Plain game runs (`--quit-after 120`) print no errors. **But** each `--import` and each editor shutdown prints the lines below; the baseline copy without the addon prints none. Verbose output shows 165 GDScripts, 156 RegEx and others held at exit, including GdUnit4's and our `core/state` scripts. The cause is the addon's editor code: static caches (`DMCache`, a static `Timer`) and the plugin loading every global class for autocomplete. They are reports at exit, after the import has finished, but they add `ERROR` lines to a documented project command. I did not find an upstream statement about them. Separately, **runtime:** `get_line()` stores `data.resource = resource` inside the resource's own line data, so every conversation logs `ERROR: 2 resources still in use at exit`. That is upstream issue #1334, fixed by PR #1303 (merged 2026-09-27), which shipped in v4.2.0 and not in 4.1.0. Reproduced with a 20-line probe, and confirmed that erasing the key removes the error. `DialogueSession._unlink()` does that when a conversation closes; with it, the suites end with no leak lines |

The leak lines in criterion 6:
```
ERROR: 10 RID allocations of type 'PN13RendererDummy14TextureStorage12DummyTextureE' were leaked at exit.
WARNING: 462 ObjectDB instances were leaked at exit (run with `--verbose` for details).
ERROR: 193 resources still in use at exit (run with --verbose for details).
ERROR: Pages in use exist at exit in PagedAllocator: N12VariantPools12BucketMediumE
ERROR: Pages in use exist at exit in PagedAllocator: N12VariantPools11BucketSmallE
```

### Also checked
- **Hidden responses (plan D10): pass, in our layer.** The runner returns every response, each with
  `is_allowed`. `DialogueSession` lists only allowed ones. Raw output without the flag:
  `Letter answer allowed=false`.
  - The lint also requires one unconditional response per choice, so a choice can never be empty.
  - If one is empty anyway, the session ends the conversation with an error.
- **Randomness:** none is used when the file has no `%`, `[[…]]` or `roll_dice`. The lint enforces this.
- **Response condition syntax:** it is `[if … /]`. A plain `[if …]` is silently treated as response
  text: the first raw run showed the text "Letter answer [if story.has_flag(...)]" with the response
  allowed. Use the lint after every edit.
- **Run-time mutation of the imported resource:** besides the cycle, `get_line` writes `id` into the
  cached line data. For anything else, it writes only when the file uses `{{…}}` jumps or tags, which the
  lint bans. The resource is the importer's compiled copy, not an authored `.tres`, but it is still
  shared state.

## Authoring workflow
1. Edit `content/dialogue/*.dialogue`.
   - Speakers are character ids.
   - State is reached only through `story.has_flag/attitude_is/has_choice("…")` and `do story.apply("csq_…")`.
   - Every response ends with `[#approach=<id>]`.
   - A response condition is `[if … /]`.
2. **Run `--import`.** The game and the tests load the importer's compiled copy in `.godot/imported/`.
   - Without a re-import they **silently run the old text**: measured, the probe printed "Calm." after
     the file said "Calm edited." until `--import` ran.
   - `test_imported_dialogue_matches_its_source` fails with "the imported copy is stale; run --import"
     when this is forgotten (break-tested).
   - A fresh clone needs `--import` before tests anyway, as for every other asset.
3. Run `tests/m5/dialogue_lint_test.gd` and `dialogue_conversation_test.gd`.
4. A file with compile errors still "imports" with exit 0: the importer prints `N errors found` and saves
   nothing. The lint reports compile errors.

## Configuration (installed)
- **`project.godot`, only the addon's keys plus the plugin entry:**
  - `[autoload]` `DialogueManager="*res://addons/dialogue_manager/dialogue_manager.gd"`, after `SceneRouter`;
  - `[editor_plugins] enabled=PackedStringArray("res://addons/dialogue_manager/plugin.cfg")`.
    `project.godot` has no `[editor_plugins]` section today, so **GdUnit4 is not currently enabled as an
    editor plugin**. The command-line runner does not need it.
  - `[dialogue_manager] editor/translations/UPDATE_TRANSLATION_TEMPLATES_AUTOMATICALLY=false`. Without it,
    the first `--import` added `[internationalization] locale/translations_pot_files=…` to `project.godot`,
    a key outside the addon's namespace; with it, `project.godot` stayed byte-identical (diff checked).
- **The plugin's own autoload:** enabling the plugin in the editor UI adds it itself through
  `_enable_plugin`. Writing `project.godot` by hand needs the line above.
- **Run time:** `DialogueSession` sets `DialogueManager.validate_member_access` on every `start()`.
- **Per machine:** turn off the update check (see "Decision" at the top).

## Decision options (criterion 6)
1. **Adopt v4.1.0 now.**
   - Keep the session workaround for the cycle (`_unlink`, remove on upgrade).
   - Document the editor-exit leak lines as known noise of `--import`, next to GdUnit's "Remote Debugger"
     lines in CLAUDE.md.
   - Cost: 5 extra `ERROR`/`WARNING` lines on every import, which can hide a real import error from a
     reader who skims. Everything else is ready: the session, lint, content and tests pass in the spike
     copy and copy over unchanged.
2. **Adopt v4.1.0 and backport PR #1303** into `addons/dialogue_manager/dialogue_manager.gd`.
   - Removes the need for `_unlink`.
   - A patched vendored file is a maintenance note, and the editor-exit lines stay.
3. **Wait for v4.2.0 to age**, then repeat the spike on it.
   - It contains #1303 and the randomised seed, which is irrelevant once the lint bans random lines.
   - It is not known whether it fixes the editor-exit leak; #1332 fixes one editor leak.
4. **In-house runner** (TDD §8.4.4 option C): `DialogueData` resources and a pure runner.
   - No dependency, no leaks, no network-capable editor code.
   - Writing in nested `.tres` is the cost TDD §8.4.4 names, and the session, lint and content are
     re-done for the new format.

**Recommendation: option 1.**
- Every functional and safety criterion passes. Both problems are exit-time leak reports with a
  confirmed cause; one is fixed upstream and worked around here.
- The runtime lockdown (lint plus access filter) is tested.
- Option 4 costs the most writing time on the project's largest content cost (GDD §16.2, risk 5) to
  remove log noise.
- Re-evaluate at v4.2.x (option 3) once it has aged, and drop `_unlink` then.

Option 1 was chosen (see "Decision" at the top).

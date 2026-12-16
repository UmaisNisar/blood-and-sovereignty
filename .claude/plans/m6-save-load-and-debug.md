# M6: Save, load and debug tools

Roadmap M6; TDD §6 (save and load), §7 (autoloads), §8.4.2 (what is saved), §11 (the debug menu).
Authorised by the owner on 2026-11-02 (M5 acceptance message): complete M6 autonomously with the
multi-agent workflow, then one consolidated handoff. Do not commit. Do not start M7.

## 1. Scope (Roadmap M6, as written)
- **Includes:** `SaveManager` (JSON, atomic writes, versioning, checkpoint saves); save and load menus; the
  debug menu for debug builds (set and clear flags, jump location, add items).
- **Done when:**
  1. a unit test does a save round trip of every current manager (today: `GameState`, plus the checkpoint);
  2. setting a flag, saving, quitting, restarting and loading restores the flag and the checkpoint
     location. The owner defers manual checks, so this is proven by **two real game processes**: one sets
     the flag, saves at a checkpoint and quits; a second starts fresh, loads and checks;
  3. a hand-edited old-version save file is migrated by a tested migration (D4);
  4. the round trip includes NPC attitudes and the choice record (TDD §8.4.2).
- **Confirm (from M5):** the night is saved only in `game_state.night`.
- **Not in M6:** quest, faction, roster, money, Blood or chapter save sections (their systems don't exist);
  a title screen; an options menu; true pausing of enemies (none exist).

## 2. Decisions (lead, 2026-11-02)
Routine decisions within the approved design (CLAUDE.md workflow item 2). Each is cheap to reverse.

- **D1. `SaveManager` autoload,** after `GameState` and before `SceneRouter` (TDD §7 order). Fixed, ordered
  manager list: `game_state` → `GameState`. The envelope (TDD §6.2): `save_version`, `game_version`
  (`application/config/version`), `saved_at` (UTC, ISO 8601), `playtime_seconds`,
  `checkpoint {location_id, spawn_id}`, then one section per manager. No sections for systems that don't
  exist yet.
- **D2. Files:** `user://saves/slot_1..3.json` (three manual slots) and `autosave.json` (slot 0).
  - **Atomic write with a backup:**
    1. Write `<file>.tmp`, then read it back and parse it.
    2. Move the current file to `<file>.bak`.
    3. Move the `.tmp` into place.
  - **Never lose the last good save:** a crash at any point leaves the previous save as the file or as
    `.bak`.
  - **Leftover `.tmp` files** from an interrupted save are ignored and cleaned up on the next save.
  - **Windows renames** are verified, not assumed.
  - **As built (2026-11-02): the write never renames onto an existing file.** A1's scratch test (Godot
    4.7.2, Windows) found that `DirAccess.rename` onto an existing file deletes the target first, and the
    target stays deleted if the move then fails. So step 2 became: if the current file is a good save (or
    one made by a newer version), delete the old `.bak` and move the current file to `.bak`; if it is
    damaged, delete it instead, so it never pushes out a good backup. Then step 3 moves the `.tmp` into
    an empty place. `SaveFile.write_atomic`; the engine fact is pinned in `save_atomic_test.gd`.
- **D3. Reading and loading never trust the file.**
  - **Before anything is touched:** refuse anything over 1 MiB; parse JSON only (never a Resource, TDD
    §6.1); check the envelope's types; check that the checkpoint's location and spawn exist.
  - **Versions:** a `save_version` above `SAVE_VERSION` is refused as "made by a newer version"; one below
    it is migrated step by step.
  - **Failure:** the load returns an error and **changes nothing** (no partial load).
  - **A damaged latest save with a valid backup** is offered as "backup", saying so to the player. An
    older save is never silently presented as the newest.
  - **Unknown extra keys** are ignored. Bad entries inside the `game_state` section are skipped with an
    error by `GameState.load_save_data` (M5 behaviour, kept): only a hand-edited or corrupted file has them.
  - **As built (2026-11-02):** as planned, plus:
    - the envelope check also requires `saved_at` in the exact UTC format and whole, in-range numbers;
      a leading UTF-8 byte-order mark is accepted;
    - a `save_version` above 2^30 is damage, not "newer";
    - the menu's summary and the load share one reading, so a menu never offers a slot the load would
      refuse;
    - `ERR_BUSY` sends no signal (the call never started); every other result sends `save_finished` or
      `load_finished` once.
- **D4. Migrations: a mechanism, proven with a test-only migration.**
  - No older save format exists: M6 writes the first save there has ever been. Inventing a fake old format
    would add dead code.
  - So `SaveMigrations` runs an ordered chain of steps, `n → n+1`, up to the current version. The game's
    chain is empty at version 1.
  - The "Done when" test injects a `1 → 2` step and loads a **hand-edited version-1 file** through the
    real load path. It proves detection, chaining, the result, and that a failing step changes nothing.
  - The first real migration is written with the first real format change after saves exist.
- **D5. Loading applies state while the screen is black.**
  - `SceneRouter.go_to` gained an optional `on_faded` callback, run after the fade-out and before the new
    location enters the tree.
  - `SaveManager.load_slot` validates first, then calls `go_to(checkpoint, on_faded = apply)`. So
    `PresenceCondition` and every other reader see the loaded state when the location appears.
  - Refused while a transition, save or load is running (`ERR_BUSY`).
- **D6. Checkpoints in M6:** a `SavePoint` Interactable (verb "Rest"), placed in the demo study with its
  own spawn point. Using it:
  - autosaves at that checkpoint;
  - opens the save menu (`EventBus.save_point_used`).

  It stands in until the HQ (M9) and chapter starts (M14), which will call `SaveManager` the same way.
  Saving stays checkpoint-only (TDD §6.2); there is no save-anywhere outside the debug menu.
- **D7. Menus.**
  - **Pause menu** (new action `pause`: Esc, gamepad Start): Resume, Load, Quit (with a confirmation).
    It pauses the tree while open.
  - **Save menu** (from a save point): the three slots, overwrite confirmation, and feedback ("Saved" or
    "Couldn't save").
  - **Load menu** (from the pause menu): the autosave plus three slots, each with its place, play time and
    date. Damaged, backup and too-new states are explained in words.
  - All of them: fixed size, palette, device-aware hints, the `move_*`/`interact` actions plus a new
    `cancel` action (Esc, Backspace, gamepad B). They block the player with `&"menu_<id>"` through
    `EventBus.menu_opened`/`menu_closed`.
  - The pause menu is unavailable during dialogue, inspect and transitions.
  - **As built (2026-11-02):**
    - the pause menu also won't open during another menu or a save or load, nor in a frame in which
      anything that blocks it closed (Esc is bound to both `pause` and `cancel`);
    - inside a menu `pause` also means "back";
    - the save menu asks before overwriting **any** slot that isn't empty (a save, a backup, a damaged or
      a newer file), and every confirmation opens on Cancel;
    - the save menu doesn't pause the tree (only the pause menu does); the load menu unpauses it for the
      load and re-pauses if the load is refused;
    - the menus take no mouse input.
- **D8. Debug menu** (debug builds only; action `debug_menu`, F1; keyboard is enough):
  - toggle any registered story flag;
  - jump to any registered location and spawn point;
  - add or remove an item by typed id (no item registry exists until Q-20, M7).

  It is removed at start-up in release builds (`OS.is_debug_build()`). No save-anywhere.
  - **As built (2026-11-02):** as planned. Flags are toggled with `GameState.set_flag` / `clear_flag`
    (not through consequences, so nothing is added to the choice record). It doesn't pause the tree. It
    uses Godot's own buttons and text field with a palette theme, so the mouse also works in it.
- **D9. Location names** for save slots: `LocationRegistry.names` and `display_name(id)`, written by the
  generator (Street, Study, Yard for the demo).
- **D10. Playtime** counts while the tree is not paused, saved as whole seconds, and restored on load.
  - **As built (2026-11-02):** in real time, not the scaled delta. It counts from engine start: there is
    no New Game reset until a title screen exists.
- **D12. Save point placement (A2, as built):** an invisible `SavePoint` at the front of the study's
  reading chair (100, 86), verb "Rest", with its own spawn `rest` at (100, 116), facing it, just outside
  reach. The desk was already `InspectDesk`.
- **D13. New content rule (A2):** no spawn point within an interactable's reach, so arriving (by door, exit
  or load) never shows a prompt. It is checked over every real location in
  `tests/m6/world_study_save_point_test.gd`, and every existing spawn passes.
- **D14. The debug menu refuses to open** during a transition, a dialogue, an inspect notice or another menu,
  like the pause menu. Esc closes it; Backspace edits its text field (not `cancel` there).
- **D11. Night:** confirmed saved only in `game_state.night`. The load menu shows place, play time and
  date, not the night (it is 0 until M9).

## 3. Interface contract and ownership
The lead wrote each contract file as a stub (or a finished change) that validates. **Keep the public
surface.** If it must change, don't change it: report why, and the lead changes it. **Never edit a file
another stream owns.**

| Contract | Public surface | Owner |
|---|---|---|
| `core/autoload/event_bus.gd` | adds `save_point_used(location_id, spawn_id)`, `menu_opened(menu_id)`, `menu_closed(menu_id)` | lead (fixed) |
| `core/autoload/scene_router.gd` | `go_to(location_id, spawn_id, on_faded := Callable())` (done) | lead (fixed) |
| `world/location/location_registry.gd` | adds `names`, `display_name(id)` (done) | lead (fixed) |
| `core/autoload/save_manager.gd` (autoload `SaveManager`) | `save_finished`, `load_finished`, `SAVE_VERSION`, `AUTOSAVE_SLOT`, `MANUAL_SLOTS`, `MAX_FILE_BYTES`, `save_dir`, `save_checkpoint()`, `autosave()`, `get_summary()`, `load_slot()`, `get_playtime_seconds()`, `is_busy()` | A1 |
| `core/save/save_slot_summary.gd` `SaveSlotSummary` | `Status` (EMPTY, READY, BACKUP, DAMAGED, TOO_NEW) and fields | A1 |
| `world/components/save_point.gd` `SavePoint` | Interactable, verb "Rest", `spawn_id` | A2 |

**Files each stream owns:**
- **A1 save core** (`godot-gdscript-specialist`): `core/autoload/save_manager.gd`, `core/save/**`;
  `tests/m6/save_*`, `tests/m6/fixtures/save_*`.
- **A2 world and debug** (`gameplay-programmer`): `world/components/save_point.gd`, `ui/debug/**`,
  `actors/player/interactor.gd` (the menu blocks), `tools/world/build_demo.gd` and the scenes and registry
  it regenerates (save point and its spawn in the study, location names); `tests/m6/world_*`,
  `tests/m6/debug_*`.
- **A3 menus** (`ui-programmer`): `ui/menus/**`; the `pause`, `cancel` and `debug_menu` actions in
  `project.godot`'s input map (only those); `tests/m6/ui_*`. The lead adds the menus and the debug menu to
  `main.tscn`.
- **Phase 2, after integration:** A4 QA (`qa-tester`): `tests/m6/qa_*`, the two-process restart test, the
  corruption and real-game scenarios, screenshots. A5 docs. The independent reviewer.

## 4. Parallel-work rules (owner, after M5's process issue)
- **Deliberate breakage happens only in an isolated copy of the project,** never in the real tree, in
  every phase. Each agent copies the project into its own scratch folder (without `.godot/`, `reports/` and
  `.git/`), imports it, and breaks and restores files there.
- In the real tree, an agent runs only its own suites until the lead says the tree is integrated.
- QA starts only after implementation and integration are finished. Fixes found by QA or review go back to
  the owning agent, one at a time. Mutation checks of a fix happen in an isolated copy.
- The lead verifies the final files after every agent has stopped, then runs the validator and the full
  suite independently.

**Shared facts:**
- Input blocks: `&"transition"`, `&"inspect"`, `&"dialogue"`, `&"menu_<id>"`.
- Menu ids: `pause`, `save`, `load`, `debug`.
- Test saves live under `user://test_saves/<suite>/` and are deleted by the test that made them. Never
  touch `user://saves/`.
- Validator: typed declarations, no warnings.

## 5. Record
Written by A5 (documentation) on 2026-11-02, from the code as built. **QA and the independent review were
still running;** the lead fills in their placeholders below.

**Status (2026-11-02): complete, accepted by the owner** on 494/494 automated tests, the two-process restart test, real-game QA with corruption and recovery in the real menus, the independent review (0 critical, both warnings fixed) and a clean validator and release ledger. Not committed. Visual, feel and
physical-controller review stay deferred to the full-game review.

**Lead's integration results:**
- **Integrated full suite:** 468/468.
- **Validator:** 179 checked, 0 failed.
- `tests/m6/` had 13 suites with 131 tests before QA's were added (A1 `save_*` 40, A2 `world_*` and
  `debug_menu_test` 42, A3 `ui_*` 46, lead `lead_router_on_faded_test` 3).

**Final verification (lead, 2026-11-02, after every fix, with no agent running):**
- **GdUnit4:** the full suite passes, **494/494** (157 of them in `tests/m6/`).
- **Validator:** 185 checked, 0 failed. **`check_ledgers --release`:** valid. **`--import`:** exit 0, only the
  dialogue addon's known 5 noise lines.
- **Restart test** (`python tests/m6/qa_restart/run_restart_test.py`): `RESTART_TEST PASS`, both processes exit 0.
- **M4 playthrough:** 2,843 frames; jitter identical to M4 (camera on the px rule 2,843/2,843, 0 shimmer
  frames, figure at its predicted pixel 360/360 in both stretches, 0 blips, 0 frames differing between runs).
- **M3 art scene:** 0 errors. **Captures** (`tests/m6/qa_capture.tscn`, `tests/m6/ui_capture.tscn`): exit 0.
- `project.godot`: the `SaveManager` autoload and the `pause`, `cancel`, `debug_menu` actions only; no
  rendering settings changed.

**"Done when", item by item:**
1. Round trip of every current manager and the checkpoint: `tests/m6/save_round_trip_test.gd`.
2. Flag, save, quit, restart, load: **two real game processes** (`tests/m6/qa_restart/`). The first reads
   the letter through the real door and Inspectable, threatens the Lamplighter in the real conversation,
   saves to slot 1 through the menu and quits through Pause, Quit and the confirmation. A fresh process
   starts in the street with a new game's state, loads slot 1 through Pause and Load, and checks both flags,
   the fearful attitude, the `threatened_innocent` choice, the study's `rest` spawn and facing, the play
   time, and that the player has control. Passed.
3. Hand-edited old-version file migrated by a tested migration: `tests/m6/save_migration_test.gd`, with a
   test-only `1 → 2` step (D4).
4. NPC attitudes and the choice record in the round trip: `save_round_trip_test.gd`.

**QA (A4, `qa-tester`):** `tests/m6/qa_scenario_test.gd` (12 tests, real `main.tscn`, injected input): the
save point autosaves and opens the menu; save, overwrite (Cancel by default), pause, load with exact state;
menus block the player and consume input; pause refused during dialogue, inspect and transitions; the debug
menu (flags, jump, items, refused during dialogue, absent with the release check); corruption rows in the
real load menu (truncated, too new, backup, leftover `.tmp`, hand-edited); saving over damaged slots keeps
a good backup. The restart test above. 12 screenshots in `reports/m6/qa/screens/`. 14 mutations, all caught,
in an isolated renamed copy. Findings:
- S3, fixed: a failed autosave at the save point was never shown (also the review's first warning).
- S4, fixed: the overwrite question replaced the save panel with a smaller box; confirmations are now
  overlays on the dimmed, unchanged host panel.
- S4, accepted: dates use today's UTC offset (an hour off across a daylight-saving change).
- Pinned on purpose: saving over a too-new slot keeps the newer file as the `.bak`.

**Independent review (`code-reviewer`): 0 critical, 2 warnings, 11 info.** The save core held on every
data-integrity point (no rename onto an existing file; the last good save survives every failure; older
saves never offered silently; full validation before anything is applied; one `load_finished` on every path;
JSON only). Fixed, each with a test shown to fail without the fix (in isolated copies):
- W1 a failed autosave was discarded: `save_point_used` now carries `autosave_error`; the save menu says
  "Autosave failed. <reason>" (A2, A3, lead's QA test).
- W2 the black-screen test couldn't fail: it now records from `GameState.changed` during the load (A1).
- Info fixed: only the load's own transition finishes it as OK (A1); ids in a save must match `[a-z0-9_]`,
  1–64 characters, which stops NodePath tricks such as `../SpawnPoints/start` (A1, 16 new corruption rows);
  the save path's missing-manager check (A1); power-cut comments corrected, a process crash is covered and a
  power cut is best-effort because GDScript can't fsync (A1); pause, load and save menus clean up when freed
  while open (A3); two mangled line continuations (lead).
- Info accepted: a well-formed but unusable current file (`ERR_INVALID_DATA`) is deleted on the next save
  rather than pushing out a good `.bak`; the registry fallback is written three times; `summary.night` and
  `save_version` are filled but unused; `save_manager.gd` (342 lines) and `debug_menu.gd` (336) are over
  the 300-line signal; `get_summary` instantiates the location scene.

### 5.1 What was built
| Area | As built | Where it is documented |
|---|---|---|
| Autoloads | `EventBus` (+3 M6 signals), `GameState`, `SaveManager` (new, 3rd), `SceneRouter` (`go_to` gained `on_faded`), `DialogueManager` | TDD §7 |
| Save core | `SaveManager` (`MANAGERS`, three slots plus the autosave, play time, the error codes); `core/save/`: `SaveFile` (atomic write with a backup, untrusting read), `SaveEnvelope`, `SaveMigrations` (empty game chain), `SaveCheckpoint`, `SaveSlotSummary` | TDD §6.1–6.5 |
| Loading | Validate and migrate everything first; apply in `on_faded` while the screen is black; `load_finished` after the fade-in | TDD §6.3 |
| World | `SavePoint` (verb "Rest"); the Interactor's `&"menu_<id>"` blocks; the study's save point at the reading chair (100, 86) with spawn `rest` (100, 116); `LocationRegistry.names` (Street, Study, Yard), written by `tools/world/build_demo.gd` | TDD §4.2, §4.3, §6.2 |
| Menus | `PauseMenu` (Resume, Load, Quit; pauses the tree), `LoadMenu`, `SaveMenu`, `ConfirmBox`, shared `SlotMenu`, `SlotRow`, `MenuInput`, `MenuStyle`; all under `Main/UI` | TDD §4.1, §9 "Menus"; Art Bible §9 |
| Debug menu | `DebugMenu` and `DebugTheme` (`ui/debug/`): flags, jump, items; F1; freed in release builds | TDD §9 "Menus", §11 |
| Input | `pause` (Esc, Start), `cancel` (Esc, Backspace, B), `debug_menu` (F1); short key labels "[Esc]", "[Bksp]" | TDD §9 "Player" |
| Tests | `tests/m6/`: `save_*`, `ui_*`, `world_*`, `debug_menu_test`, `lead_router_on_faded_test`; fixtures (save harness, two fixture rooms and registry, the version-1 file, a fake `SaveManager`, menu input); `ui_capture.tscn` for screenshots | TDD §11 |

### 5.2 Decisions as built, and deviations from §2
- **D1:** as planned. The contract's public surface is kept; `SaveManager` also has two test seams,
  `migrations` and `save_file` (`SaveFile.crash_before` simulates a crash before a step).
- **D2 changed:** the write never renames onto an existing file (the Windows finding; see the dated note in
  §2). A crash at any step leaves the previous save or its `.bak` loadable. Saving over a file made by a
  newer version keeps it as the `.bak`.
- **D3:** as planned, with the additions in the dated note (exact `saved_at` format, whole numbers, BOM,
  `save_version` above 2^30 is damage, one shared reading, no signal for `ERR_BUSY`).
- **D4, as planned and recorded plainly:** M6 writes the first save format there has ever been (version 1),
  so no real migration exists. The mechanism is built: `SaveMigrations`, an `n → n+1` chain, empty for the
  game. The Roadmap's "a hand-edited old-version save file is migrated by a tested migration" is met by a
  **test-only** `1 → 2` step on a hand-edited version-1 fixture (`tests/m6/fixtures/save_v1_old_format.json`),
  loaded through the real load path. **The first real migration is written with the first real format
  change** (the `quests` section in M7 is the first one planned).
- **D5:** as planned. If a new `Main` (`setup()`) abandons the trip after the fade-out, the state is
  already applied and the load ends with `ERR_CANT_RESOLVE` (§5.3).
- **D6:** as planned. A failed autosave still opens the save menu, which shows the manual slots.
- **D7:** as planned, with the additions in the dated note (more blockers for the pause menu, confirmation
  for any non-empty slot, confirmations default to Cancel, the save menu doesn't pause).
- **D8:** as planned, with the note: flags are toggled through `GameState`'s setters, not consequences.
- **D9, D11–D14:** as planned. The night is confirmed saved only in `game_state.night` (TDD §6.2, §13 and
  Roadmap M6 updated).
- **D10:** as planned; real time, counted from engine start (§5.3).

### 5.3 Known limitations
- **Play time counts from engine start.** There is no New Game reset until a title screen exists.
- **An abandoned load can leave the loaded state applied:** a new `Main` (`setup()`) during the fade, after
  the fade-out, ends the load with `ERR_CANT_RESOLVE` while the state is already in the managers. Only a
  new `Main` does that.
- **`get_summary` instantiates the location scene** to check the spawn, so it is called once per menu
  opening (and again after a save or a refused load), not every frame.
- **Local dates use today's UTC offset,** so a save made across a daylight-saving change shows an hour off.
- **The debug menu's item ids are free text:** no item registry until Q-20 (M7).
- **Only the pause menu pauses the tree.** The save menu, the debug menu and dialogue only block the player,
  so the world and the play time keep running behind them.
- **No way to delete a save** from the menus. The menus take no mouse input (the debug menu does).
- **Test runs leave an empty `user://test_saves/` folder** (each suite deletes its own subfolder).
- **The generator churns node ids** in every scene it rewrites, so a rebuild shows diffs in unchanged
  scenes.
- **Placeholder font and greybox presentation;** no title screen or options menu.
- **The dialogue addon's import noise,** as before (CLAUDE.md "Commands").
- **Deferred to the full-game review** (owner, 2026-11-02): physical-controller testing and all visual and
  feel review.
- **A power cut during a save is best-effort:** `flush()` is not an fsync, so the read-back and `.bak` make
  it recoverable, not certain. A process crash is fully covered.
- **A well-formed but unusable current save** (for example a renamed location) is deleted on the next save in
  favour of the good `.bak` (review, accepted).
- **Saving over a too-new slot** keeps the newer file as the `.bak`.

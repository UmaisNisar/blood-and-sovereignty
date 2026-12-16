# Save and load
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [TDD §6](../TECHNICAL_DESIGN_DOCUMENT.md#6-save-and-load) (§6.1 format, §6.3 managers,
[§6.4 versioning](../TECHNICAL_DESIGN_DOCUMENT.md#64-versioning-decided-built-in-m6),
[§6.5 corruption](../TECHNICAL_DESIGN_DOCUMENT.md#65-corruption-and-recovery-as-built-in-m6)),
[M6 plan](../../.claude/plans/m6-save-load-and-debug.md) D1–D14, [M14 plan §4C](../../.claude/plans/m14-ux-redesign.md) G3;
owner briefs [OB-2026-11-02 M9 acceptance and autosave preservation](../owner-briefs/OB-2026-11-02-m9-acceptance-autosave-preservation-and-q-60-handoff.md),
[OB-2026-11-08 Blood decision](../owner-briefs/OB-2026-11-08-m14-design-decision-i-want-to-remove-the-blood-resource-mete.md);
[testing policy](../governance/TESTING_POLICY.md) (isolation).

## Purpose
Checkpoint saves that never lose the player's progress: versioned JSON, written atomically, migrated step by step,
and checked completely before anything is applied.

## Player-facing behaviour (as implemented now)
- **Slots:** the autosave (slot 0) and three manual slots (1–3). Saves happen only at checkpoints: a location and a
  spawn point. No save-anywhere.
- **Save points** (the study's chair, the HQ's `rest` point, the slice's quay bench) autosave first, then open the save menu. **Dawn**
  autosaves once the next dusk has begun.
- **Load** from the pause menu's Load, or the title's **Continue** (the newest save of any slot). A slot the load
  would refuse is never offered (summary and load use the same reading).
- **New Game** asks first when any save exists; existing saves stay (the autosave will be replaced).
- Health is never saved: full at every checkpoint. Adrian has no saved Blood (removed in version 7).

## Rules and constraints
- **Saves only through `SaveManager`**; never read or write save files directly (CLAUDE.md "Code rules"; TDD §6).
- A new manager section means: add it to `MANAGERS`, bump `SAVE_VERSION`, add a tested migration (TDD §6.4).
  Renaming a content id after saves exist needs a migration.
- Nothing in a file is trusted: size cap 1 MB, UTF-8, JSON object, version, envelope types, every section through its
  manager's `validate_save_data`, and an existing checkpoint, all before anything changes.
- **The owner's saves and settings are off limits** (owner, 2026-11-02 and every M14 brief): tests and ad-hoc runs use
  `user://test_saves/` and `user://test_settings/` only; if it is unclear who made a save, preserve it, never restore.

## Implementation
- Autoload `SaveManager`: `core/autoload/save_manager.gd`. **`SAVE_VERSION` 7.** `save_dir` defaults to
  `user://saves` (tests point it elsewhere). Signals `save_finished`, `load_finished`; error codes in its header.
- `MANAGERS`, in load order: `game_state` → `GameState`, `quests` → `Quests`, `headquarters` → `Headquarters`,
  `roster` → `Roster`, `night_cycle` → `NightCycle`, `factions` → `Factions`. `Audio` saves nothing.
- `core/save/`: `save_file.gd` (atomic write via `.tmp`, never renames onto an existing file; `.bak` of the previous
  save), `save_envelope.gd`, `save_sections.gd`, `save_checkpoint.gd`, `save_slot_summary.gd`, `save_migrations.gd`.
- **The migration chain** (`SaveMigrations.game_chain()`):

  | Step | Milestone | Change | Genuine fixtures |
  |---|---|---|---|
  | 1 → 2 | M7 D5 | adds `quests` | `tests/m7/fixtures/m6_genuine_*` (3) |
  | 2 → 3 | M8 D9 | adds `vitals` (Adrian's Blood) | `tests/m8/fixtures/m7_genuine_*` (4) |
  | 3 → 4 | M9 D13 | adds `headquarters`, `night_cycle` | `tests/m9/fixtures/m8_genuine_*` (4) |
  | 4 → 5 | M10 E10 | adds `roster`, plan `assignee` | `tests/m10/fixtures/m9_genuine_*` (3) |
  | 5 → 6 | M11 F2 | adds `factions` | `tests/m11/fixtures/m10_genuine_*` (4) |
  | 6 → 7 | M14 §4C G3, G7 | drops `vitals`; marks `obj_slice_hear_hanne` done for active slice quests | none (made-up data) |
- UI: `ui/menus/save_menu.gd`, `load_menu.gd`, `slot_menu.gd`, `slot_row.gd`, `confirm_box.gd`; `ui/title/game_start.gd`
  (`newest_slot`, New Game reset). Respawn: `core/main/respawn.gd`.

## Dependencies and interactions
- `SceneRouter` carries a load to its checkpoint (state applied while the screen is black). Every manager in
  `MANAGERS` implements `to_save_data`, `load_save_data` and optionally `validate_save_data`.
- Audio and hint settings are per machine (`user://settings.cfg`), never in a save ([audio](audio.md)).

## Status
- Implemented M6; Owner accepted 2026-11-02 (494/494 plus the restart test). Each later section and step was accepted
  with its milestone (M7–M11). Version 7: Verified in M14: `blood_removal_test` and
  `lead_migration_hanne_test` mutants killed (2026-11-08); the 2202-case regression and an exe smoke test that loaded
  a version-6 save and re-saved it as version 7 passed ([M14 record, 2026-11-11](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11)). M14 not owner accepted yet.

## Known limitations
- **No genuine version-6 save fixture**: the 6 → 7 Hanne step is proven on made-up data (audit B K29). No genuine
  M11–M13 saves were kept.
- M6/M7 accepted limitations: an abandoned load, the DST offset, no delete-save, a refused save deleted on the next
  save, best-effort fsync (K37).
- Addendum-2-era saves lack visited, read and hint flags (K31). `SaveEnvelope`'s header comment still shows version 1;
  several restart-harness comments still name old versions (K39).
- `save_manager.gd` is over 300 lines (K6).

## Tests
- `tests/m6/save_*` (round trip, crash at each step, 35 hostile files, migration mechanism), `tests/m7/save_*`,
  `tests/m8/save_*`, `tests/m9/save_*`, `tests/m10/save_migration_4_to_5_test.gd`, `tests/m11/save_*`,
  `tests/m14/blood_removal_test.gd` (every genuine fixture through the whole chain), `lead_migration_hanne_test.gd`,
  `qa2_save_compat_test.gd`, `qa4_memory_load_test.gd`.
- Restart tests M6–M14 ([test architecture](test-architecture.md)).

## Planned or proposed
- Nothing scheduled. Any future format change follows TDD §6.4.

## History
- Versions: 1 (M6), 2 (M7), 3 (M8), 4 (M9), 5 (M10), 6 (M11), 7 (M14). Version 3's `vitals` section and the `Vitals`
  autoload are superseded (owner, 2026-11-08).

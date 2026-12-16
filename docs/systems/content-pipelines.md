# Content pipelines (builders, registries, lints)
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [TDD §5](../TECHNICAL_DESIGN_DOCUMENT.md#5-data-architecture) ([§5.3 registries](../TECHNICAL_DESIGN_DOCUMENT.md#53-finding-content-explicit-registries),
§5.4 never mutate authored resources), [TDD §8.1](../TECHNICAL_DESIGN_DOCUMENT.md#81-dialogue-decided-dialogue-manager-v410-adopted-after-the-m5-spike),
[GDD §8A](../GAME_DESIGN_DOCUMENT.md#8a-player-driven-dialogue-and-branching-quests) (design notes before building),
[docs/templates/](../templates/DIALOGUE_DESIGN_TEMPLATE.md); plans [M4](../../.claude/plans/m4-world-foundation.md),
[M11](../../.claude/plans/m11-family-simulation.md) F1, [M12](../../.claude/plans/m12-audio-foundation.md) G2,
[M13](../../.claude/plans/m13-vertical-slice.md) H3–H5, [M14](../../.claude/plans/m14-ux-redesign.md); commands in
[COMMANDS.md](../governance/COMMANDS.md).

## Purpose
Authored content is data (`.tres` under `content/`, dialogue files, built scenes), produced by deterministic
builder scripts where a layout or table can't be reviewed inside the editor, and checked by lints before it ships.

## Player-facing behaviour (as implemented now)
None directly. Everything the player sees in the world, the slice, the operations and the politics comes from
these files.

## Rules and constraints
- Authored resources are read-only at run time (TDD §5.4). Ids are stable `StringName`s with a type prefix
  (`quest_`, `obj_`, `item_`, `flag_`, `csq_`, `op_`, `recruit_`, `loc_`, `kf_`); renaming one after saves exist
  needs a save migration.
- Every id is registered in its registry; content is found only through registries (TDD §5.3).
- **Builders overwrite their outputs.** Once a built file is edited by hand, that file is the source of truth:
  update the builder first or stop using it for that file (`build_demo.gd`, `build_m11_content.gd` headers).
- Since M14 the world builder is **all or nothing**: any error restores every file it wrote and exits 1.
- Slice content uses `slice_` ids and is gated by `flag_slice_active`; demo-only content is gated off it (M13).
- Political text holds no digit (Q-51); slice and greybox content is `[PROPOSED]` / non-canon until the owner says.
- A main-story quest needs a design note in `docs/quests/` before it is built (GDD §8A).
- After editing a dialogue file, run `--import` (otherwise the old text is used) and the dialogue lint.

## Implementation
- **Registries** (`content/`): `characters/character_registry.tres`, `consequences/consequence_registry.tres`,
  `facilities/`, `hints/hint_registry.tres`, `items/item_registry.tres`, `locations/location_registry.tres`,
  `operations/operation_registry.tres`, `quests/quest_registry.tres`, `roster/recruit_registry.tres`,
  `story/flag_registry.tres`, `story/choice_tag_registry.tres`; `story/new_game.tres` (New Game's start).
- **World builder:** `tools/world/build_demo.gd` (the single entry point; `--dry-run`), with
  `build_demo_combat.gd`, `build_demo_hq.gd`, `build_slice.gd`, `build_slice_docks.gd`, `build_slice_warehouse.gd`;
  every player-facing string the slice builders write is in `tools/world/slice_texts.gd`. Writes TileSets, the prop
  scene, lighting presets, locations under `world/locations/` and the location registry. Unchanged outputs keep their
  bytes.
- **Politics builder:** `tools/content/build_m11_content.gd` (calls `build_m13_slice.gd`): `politics_content.tres`,
  `op_demo_*` and `op_slice_*` operations, `csq_demo_*` and `csq_slice_*` bundles.
- **Audio builder:** `tools/content/build_m12_audio.gd` → `content/audio/audio_content.tres` ([audio](audio.md)).
- **Lints and guards** (GdUnit suites):

  | Lint | Checks |
  |---|---|
  | `tests/m5/dialogue_lint_test.gd` (+ `dialogue_guard_test.gd`) | Dialogue calls only the bridge; ids resolve; response tags and lengths |
  | `tests/m7/content_quest_lint_test.gd` | Quests and items |
  | `tests/m9/content_operation_lint_test.gd` | Operations and facilities |
  | `tests/m10/content_recruit_lint_test.gd`, `vocab_consent_guard_test.gd` | Recruits; nothing reaches consent |
  | `tests/m11/content_factions_lint_test.gd` | Politics content, no digits |
  | `tests/m12/content_audio_real_test.gd` (+ `content_audio_lint_test.gd`) | Every audio id resolves; ledgers and credits current |
  | `tests/m14/guide_hint_lint_test.gd`, `senses_note_lint_test.gd` | Hints; Senses notes |
  | `tests/m14/world_interaction_lint_test.gd` | Every slice interactable shows a result in every story state |
  | `tests/m14/world_builder_guard_test.gd` | The builder's all-or-nothing rollback |
  | `tests/m4/qa_content_lint_test.gd`, `tests/m5/lead_inspectable_content_test.gd` | Real registry targets; repeatable inspect effects only |

## Dependencies and interactions
- Builders run headless in Godot and are followed by `--import`. The lints load the real registries. The art and
  audio generators are in [art pipeline](art-pipeline-and-licensing.md) and [audio](audio.md).

## Status
- Implemented incrementally M4–M14; each builder and lint was accepted with its milestone (M14 parts not owner
  accepted yet).
- Verified: the lints run in every full regression; the last one (M14, 2202 cases, the 5 stale tests fixed and
  re-run 29/29; validator 839/0; ledgers valid) is the [M14 record, 2026-11-11](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11).

## Known limitations
- `build_demo.gd` (927 lines), `build_slice.gd` (765), `build_m11_content.gd` (536) and `build_m13_slice.gd` are over
  300 lines (accepted, audit B K7, K9).
- Hand edits to built scenes are not detected; the "scene is the source of truth" rule relies on discipline.

## Tests
- The lint suites above; plus `tests/m13/content_slice_*` and `world_slice_*`, `tests/m14/content_voice_test.gd`.

## Planned or proposed
- Act I content (M15) will add quests, dialogue and locations through the same builders and lints.

## History
- M4 world builder; M5 dialogue lint; M7 quest lint; M9 operation lint; M10 recruit lint; M11 politics builder and
  lint; M12 audio builder and lint; M13 slice builders; M14 rollback, `slice_texts.gd`, hint and interaction lints.

# Input and controllers
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code: `project.godot` `[input]`).
Sources: [TDD §9 "Player"](../TECHNICAL_DESIGN_DOCUMENT.md#player), [M4 plan](../../.claude/plans/m4-world-foundation.md) D1, D6, D10;
[M6 plan](../../.claude/plans/m6-save-load-and-debug.md) D7; [M14 plan](../../.claude/plans/m14-ux-redesign.md) E1, §4C G2;
Q-27 ([GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions)).

## Purpose
One input map for keyboard and gamepad, read only through named actions, with prompts that follow the device the
player last used.

## Player-facing behaviour (as implemented now)
Keyboard bindings are physical keys (position on a QWERTY layout). Gamepad names are Xbox-style.

| Action | Keyboard | Gamepad | Dead zone | What it does |
|---|---|---|---|---|
| `move_up` / `move_down` / `move_left` / `move_right` | W A S D, arrow keys | left stick, D-pad | 0.25 | Walk; menu navigation |
| `interact` | E, Space, Enter | A | 0.5 | Use, talk, confirm |
| `attack` | K | X | 0.5 | Claw combo |
| `dash` (shown as **Blood Veil**) | Shift, L | right trigger | 0.5 | Blood Veil (the id stays `dash`, M14 E1) |
| `senses` | Q | Y | 0.5 | Enhanced Senses on/off |
| `feed` | F | left trigger | 0.5 | Feeding (one press) |
| `journal` | J, Tab | Back | 0.5 | Journal (Notes, Pocket, Map and other tabs) |
| `pause` | Esc | Start | 0.5 | Pause menu |
| `cancel` | Esc, Backspace | B | 0.5 | Back |
| `dismiss_notice` | X | right shoulder (RB) | 0.5 | Dismiss a notice card |
| `map_info_scroll_up` / `_down` | Page Up / Page Down | right stick up / down | 0.5 | Scroll the map's info panel and the board's dossier |
| `debug_menu` | F1 | none | 0.5 | Debug menu (debug builds only) |

- Prompts and the ability bar show the binding for the **last-used device** (`InputGlyphs`); a resting stick's noise
  never flips it. Authored text names keys as `{action}` tokens, rendered for the current device.
- Menus move one step per press or stick push; Esc and Start both mean "back" inside a menu.
- The map also accepts mouse selection (M14 addendum 2). The debug menu uses Godot's built-in `ui_accept` and
  `ui_text_backspace` for its text field.

## Rules and constraints
- **Input only through named input actions, never physical keys in code** (CLAUDE.md "Code rules").
- Keyboard and gamepad from M4 (Q-27, owner 2026-11-01). Every screen works with both (M14 F10).
- Actions live in `project.godot`, not registered at runtime (M14 addendum 2 moved the map scroll actions there).
- Removed (M14): `shadow_step` (E1) and the Bolt, Grasp and Frenzy actions (§4C G2). Rebinding UI: none.

## Implementation
- `project.godot` `[input]` (16 actions above).
- `ui/prompt/input_glyphs.gd` (labels, device detection, `{action}` tokens), `ui/menus/menu_input.gd` (menu presses,
  repeat handling), `ui/prompt/interaction_prompt.gd`, `ui/hud/ability_bar.gd`.
- The player's input: `actors/player/` (movement, `PlayerMelee`, the `Interactor`, which blocks input by reason while
  a menu, dialogue, transition or notice is up).

## Dependencies and interactions
- Every menu and HQ screen uses `MenuInput`; the HUD's ability bar and prompts use `InputGlyphs`. `hidden_run.py`
  posts keyboard keys to the hidden window by action name ([export and builds](export-and-builds.md)).

## Status
- Implemented M4 (owner accepted 2026-11-01 on automated evidence); M14 changes Verified ([M14 record, 2026-11-11](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11)), not owner accepted.
- Verified by automated tests only. **Physical-controller testing is deferred to the full-game review** (owner,
  M4 and M5–M8 acceptances; audit B K20).

## Known limitations
- No physical gamepad has been tested; QA's real-game runs post keyboard input only (`hidden_run.py` has no gamepad
  or mouse input).
- Xbox-style names for every controller family; no glyph icons. No remapping screen.
- Keyboard keys are physical positions: on non-QWERTY layouts the labels follow the position.

## Tests
- `tests/m4/player_input_map_test.gd` (keys, stick, D-pad, dead zones), `tests/m6/ui_input_map_test.gd`,
  `tests/m4/interaction_ui_test.gd`, `tests/m5/ui_dialogue_box_test.gd`, `tests/m14/abilitybar_bar_test.gd`,
  `ability_status_test.gd`, `map_ui_test.gd`, `screens_notice_test.gd` (synthetic gamepad events),
  `tests/m13/flow_action_tokens_test.gd`.

## Planned or proposed
- The physical-controller check at the full-game review; glyph icons and possibly remapping (M18 polish, not planned
  in detail). The M14 plan's earlier input table with Bolt, Grasp and Frenzy keys is superseded by §4C.

## History
- M4: movement and interact. M6: pause, cancel, debug menu. M7: senses. M8: attack, dash, feed, Shadow Step. M14: dash became Blood Veil; Shadow Step, Bolt,
  Grasp and Frenzy actions removed; journal, dismiss and scroll actions added.

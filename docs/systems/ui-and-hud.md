# UI and HUD
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [Art Bible §9](../ART_BIBLE.md#9-ui-visual-direction), [Art Bible §11.4](../ART_BIBLE.md#114-as-built-m14-the-redesigns-art),
[GDD §1A.5](../GAME_DESIGN_DOCUMENT.md#1a5-presentation-guidelines-for-political-systems),
TDD §9 ([HUD](../TECHNICAL_DESIGN_DOCUMENT.md#hud), [Menus](../TECHNICAL_DESIGN_DOCUMENT.md#menus),
[The UX redesign (M14)](../TECHNICAL_DESIGN_DOCUMENT.md#the-ux-redesign-m14)),
[M14 plan](../../.claude/plans/m14-ux-redesign.md) E2–E4, E13, §4B F1, F3, F10, §4C G3, G9, G10;
Q-17, Q-51 ([GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions)).

## Purpose
The screens and overlays that are not the world: HUD, prompts, notices, menus, title and the debug menu. The
journal, map, dialogue box and document reader have their own sheets ([index](README.md)); the HQ screens are in
[headquarters](headquarters.md), [operations](operations.md), [recruitment](recruitment-and-loyalty.md),
[family simulation](family-simulation.md) and [night cycle](night-cycle-and-dawn-report.md).

## Player-facing behaviour (as implemented now)
- **Canvas:** a 640×360 logical view, integer-scaled (1280×720 default window); layouts are checked on that canvas.
- **HUD** (top left, no panel): a heart and the Health bar; a crescent with the night's phase word and the night
  left as a thin bar. Bars, never numbers. A Health restore pulses (feeding). **No Blood meter** (G3).
- **Ability bar** (bottom left): one 24×35 slot per ability (Blood Veil, Senses, Feeding), icon, key for the
  last-used device, cooldown sweep; a refusal shakes the slot and shows a word ("Cooldown", "Blocked", "No target",
  "Not now"). Hidden during menus, conversations and inspect notices.
- **Interaction prompt** (bottom centre): "[E] Inspect" or "(A) Inspect", fixed size, the one candle-coloured element.
- **Notices:** the pick-up toast and "New objective" card (top right) and hint cards (left, under the HUD), one at a
  time, with a reading time from text length; deferred in a fight; hidden under menus and dialogue (G10).
  The inspect notice pages through an object's lines.
- **No persistent objective text over play** (G9): the tracker only announces real changes; the full list is in the
  journal.
- **Menus:** pause (Resume, Load, Settings, Quit), save, load, confirm box, Settings (audio and Hints). Fixed sizes,
  `>` cursor plus brighter text, UI sounds. **Title:** New Game, Continue (dimmed when no save), Quit. **End-of-slice
  card** after the slice's last dawn.
- **Debug menu** (F1, debug builds only): World, Quests, Combat, Night, Roster, Factions pages with raw values.

## Rules and constraints
- Text styles by **role** through `PixelUi` (`style_label`), never raw hex; hierarchy by role colour, size and
  spacing, not borders (M14 §4B contract).
- Nothing moves or resizes: fixed boxes, content scrolls inside; text wraps or scrolls, never clipped (F10).
- Every screen works with keyboard and gamepad; input through named actions ([input](input-and-controllers.md)).
- No player-facing numbers for reputation, harm, loyalty, relationships or family values (Q-17, Q-51); notoriety only
  in words. Raw values only in the debug menu.
- Key names in authored text are `{action}` tokens, never literal keys (M13 H10 D9).

## Implementation
- `ui/prompt/pixel_ui.gd` (roles, type scale 16/12/12/10, shade, card fill), `interaction_prompt.gd`,
  `input_glyphs.gd`.
- `ui/hud/`: `hud.gd`, `ability_bar.gd`, `ability_bar_slot.gd`, `hud_icons.gd`, `objective_tracker.gd`
  (`ability_page*` belongs to the journal).
- `ui/notice/`: `guidance_card.gd` (toast and hint card), `inspect_notice.gd`; driven by
  `systems/guidance/guidance_director.gd` (node in Main), `guidance_steps.gd`, hints in `content/hints/`.
- `ui/menus/`: `pause_menu.gd`, `save_menu.gd`, `load_menu.gd`, `slot_menu.gd`, `confirm_box.gd`,
  `audio_settings_screen.gd`, `menu_input.gd`, `menu_style.gd`, `ui_sounds.gd`.
- `ui/title/`: `title_screen.gd` (`run/main_scene`), `game_start.gd`, `slice_end_card.gd`. `ui/transition/screen_fade.gd`.
- `ui/debug/`: `debug_menu.gd` and its sections.
- Every overlay is a child of Main's `UI` CanvasLayer (`core/main/main.tscn`); the fade is on the `Transition` layer.

## Dependencies and interactions
- Screens announce themselves with `EventBus.menu_opened/closed`; the Interactor blocks input and `NightCycle` holds
  the clock while one is up. The HUD follows `EventBus.player_health_changed` and `NightCycle`; the ability bar reads
  only the `AbilityStatus` contract.

## Status
- Menus and HUD: Implemented M4–M9 (each owner accepted with its milestone). Title: M13 (implementation accepted
  2026-11-04). M14 redesign (F1, F3, F10, G3, G9, G10): Verified (addendum 3 final QA and the 2202-case
  regression, [M14 record, 2026-11-11](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11)); M14 not owner accepted yet. QA pass 2 (2026-11-08) checked the exported build at three window
  sizes with no clipping (before addendum 3).

## Known limitations
- Placeholder font: the engine default rasterised without anti-aliasing until a licensed pixel font is chosen (M3
  future work, audit B K21).
- Gamepad labels use Xbox names for every controller family; no glyph icons.
- Script sizes over 300 lines: `guidance_card.gd` 408, `guidance_director.gd` 480, `title_screen.gd` 398,
  `debug_menu.gd` 391, `audio_settings_screen.gd` 350 (K10 list not in the docs).

## Tests
- `tests/m4/interaction_ui_test.gd`, `tests/m6/ui_*` and `debug_menu_test.gd`, `tests/m9/ui_hud_night_test.gd`,
  `tests/m12/ui_*`, `tests/m13/flow_*`, `tests/m14/ui_*`, `screens_*`, `abilitybar_*`, `guide_*`,
  `lead_guidance_steps_test.gd`, `tests/m14/fixtures/ui_overflow.gd` (text overflow).

## Planned or proposed
- A licensed pixel font and controller glyph icons (M18 polish). Several M14 wordings are `[PROPOSED]`.

## History
- M8 HUD showed Health and Adrian's Blood, M9 added the night row; M14 addendum 2 made it minimal; addendum 3 removed
  Blood and the persistent tracker.

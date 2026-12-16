# Headquarters (HQ)
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §11.1](../GAME_DESIGN_DOCUMENT.md#111-the-headquarters-proposed),
[GDD §1A.5](../GAME_DESIGN_DOCUMENT.md#1a5-presentation-guidelines-for-political-systems),
[TDD §7](../TECHNICAL_DESIGN_DOCUMENT.md#7-autoloads-singletons), [TDD §9 "HQ screens"](../TECHNICAL_DESIGN_DOCUMENT.md#hq-screens),
[M9 plan](../../.claude/plans/m9-night-cycle-and-hq.md) D1, D9, D10, D16; [M14 plan §4D](../../.claude/plans/m14-ux-redesign.md) H8;
Q-18, Q-53 ([GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions)).

## Purpose
Adrian's home and refuge, and the place where the night is planned. It holds the faction's resources (money, the
Blood reserve, notoriety) and the facilities built, and hosts the planning and report screens.

## Player-facing behaviour (as implemented now)
- The HQ is the location `loc_demo_hq`. Its `rest` spawn is the dawn checkpoint; dawn and the forced retreat arrive
  there ([night cycle](night-cycle-and-dawn-report.md)).
- Stations in the room open the HQ screens: the operations board ([operations](operations.md)), the build prompt
  (facility slots), the roster panel ([recruitment](recruitment-and-loyalty.md)), the politics screen at the map table
  ([family simulation](family-simulation.md)), and the dawn report.
- **Money** is shown as a number on the board and the build prompt. **Notoriety** is never a number outside the debug
  menu; the dawn report gives its change in words.
- **The Blood reserve (M14 H8, `ReserveUse`):** an HQ stock (start 20, cap 100) that only a turning spends
  (`Roster.TURNING_COST` 30) and only operation outcomes refill. It is shown (board resources line, roster panel,
  dawn report) **only while it is in play**: it has moved from its start value, a known recruit could still be
  turned, or an operation on offer tonight changes it. In the current slice none of these holds, so the player never
  sees it; the demo keeps it.
- Adrian has **no personal Blood meter**: the reserve never refills him (owner, M14 addendum 3).
- One facility exists: the **Map room** (cost 40, `intel_bonus` 1: every assignment goes a step better). Facilities
  are built at dusk only; the prompt opens on "Not now".

### As built (M14 §4G, F5): safehouses
Owner instructed by [OB-2026-11-11 gameplay fun](../owner-briefs/OB-2026-11-11-blood-sovereignty-gameplay-fun-and-engagement-implementation.md) §6 ("safehouses and contacts"); built under [M14 plan §4G](../../.claude/plans/m14-ux-redesign.md#4g-gameplay-fun-and-engagement-owner-2026-11-11). Content `[PROPOSED]`.
- **The seamen's mission (`place_mission`)** becomes Adrian's safehouse when Hanne Toller opens its back room for him
  (`flag_contact_hanne_mission`, from her favour on the quay on nights 2+; she declines if Adrian threatened the
  captives). `Headquarters.safehouses()`/`is_safehouse(place)` read it live from `SafehouseData` conditions; nothing is
  saved. `safehouse_districts()` and `safehouse_note(place)` are additions for the roster and the map.
- **What it gives:** shelter (an informant on the quay is sheltered instead of exposed), a mission opportunity ("Count
  Sable's lighters" needs it), a conversation at its door (the back room: Bram's count, the town through the wall) and
  the district access an informant needs when Sable is hunting. Never only a map pin.

## Rules and constraints
- Money, the reserve and notoriety change only through operation outcomes applied at dawn, building, a turning,
  the save loader, debug and tests; **never through dialogue or consequences** (Q-53; `headquarters.gd` header).
- Notoriety is internal ([GDD §1A.5](../GAME_DESIGN_DOCUMENT.md#1a5-presentation-guidelines-for-political-systems)).
- No calendar: only the night number (Q-18).
- HQ planning and report screens stay at about 15% of play time or less (soft target, GDD §1A.5); the debug-only
  `HqScreenClock` measures it.
- No replacement resource for Adrian's removed Blood ([OB-2026-11-08 Blood decision](../owner-briefs/OB-2026-11-08-m14-design-decision-i-want-to-remove-the-blood-resource-mete.md)).

## Implementation
- Autoload `Headquarters`: `systems/headquarters/headquarters.gd` (state, `changed` signal, `build_facility`,
  `intel_bonus`, the `headquarters` save section with strict validation).
- `systems/headquarters/reserve_use.gd` (`ReserveUse.in_play`, `changes_reserve`): read by `ui/hq/operations_board.gd`,
  `ui/hq/roster_panel.gd`, `ui/hq/dawn_report.gd`; `Roster.can_turn_someone()` feeds it.
- `systems/headquarters/facility_data.gd`, `facility_registry.gd`; content `content/facilities/`.
- Screens: `ui/hq/hq_screen.gd` (shared menu behaviour; does not pause the tree), `facility_prompt.gd`,
  `hq_screen_clock.gd` (debug builds only), `hq_note.gd`, `hq_text.gd`.
- The room is built by `tools/world/build_demo_hq.gd` (slice pieces from `tools/world/build_slice.gd`).

## Dependencies and interactions
- `NightCycle` applies outcome changes at dawn and checks the phase; `Roster` spends the reserve on a turning;
  `Factions` reads notoriety and the Map room; `SaveManager` saves the `headquarters` section (since version 4).
- `GameState.reset()` resets it. The `AudioDirector` plays `sfx_build` on a new facility.

## Status
- Implemented M9; Owner accepted 2026-11-02 (M9 record, [plan §6](../../.claude/plans/m9-night-cycle-and-hq.md)).
- M14 H8 visibility rule: Verified ([M14 record, 2026-11-11](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11): full regression 2202 cases, the 5 stale tests fixed and re-run 29/29;
  validator 839/0). M14 is not owner accepted yet.

## Known limitations
- **Open owner decision (M14 H8):** keep the reserve for turning with a narrative frame, or replace the turning cost
  with a story requirement and remove the resource (audit B K26).
- Only one facility and one reserve source exist, both demo content (`op_demo_restock_reserve`).
- The GDD §11.1 HQ identity text is partly superseded (audit A §8); see the decision register.

## Tests
- `tests/m9/headquarters_test.gd`, `save_headquarters_test.gd`, `night_headquarters_test.gd`,
  `ui_facility_prompt_test.gd`, `ui_operations_board_test.gd`, `world_hq_*_test.gd`, `debug_hq_screen_clock_test.gd`.
- `tests/m14/lead_reserve_use_test.gd` (H8 visibility).
- Real game: `tests/m9/qa_*`; restart `tests/m9/qa_restart/` (money, reserve, notoriety, the Map room).
- M14 §4G (F5): `tests/m14/fun_city_safehouse_test.gd` (the safehouse, its operation, contacts by choice, the built quay),
  `fun_city_informants_test.gd` (shelter).

## Planned or proposed
- The H8 owner decision above. GDD §11.1 describes further HQ facilities and the HQ as a growing home `[PROPOSED]`;
  none are built.

## History
- M9 (2026-11-02): resources, facilities, screens. M10: turning spends the reserve. M14 §4C: Adrian's own Blood
  (`Vitals`) removed; the reserve kept. M14 §4D H8: reserve hidden when not in play.

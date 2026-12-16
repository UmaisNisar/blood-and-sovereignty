# Autoloads and architecture
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code: `project.godot` `[autoload]`, `core/main/main.tscn`).
Sources: [TDD §1](../TECHNICAL_DESIGN_DOCUMENT.md#1-principles), [TDD §4.1](../TECHNICAL_DESIGN_DOCUMENT.md#41-the-persistent-main-scene-decided-built-in-m4),
[TDD §7](../TECHNICAL_DESIGN_DOCUMENT.md#7-autoloads-singletons) ([EventBus rules](../TECHNICAL_DESIGN_DOCUMENT.md#eventbus-usage-rules)),
[TDD §2](../TECHNICAL_DESIGN_DOCUMENT.md#2-engine-and-project-settings); [M9 plan](../../.claude/plans/m9-night-cycle-and-hq.md) D9
(HQ and night autoloads), [M14 plan §4C](../../.claude/plans/m14-ux-redesign.md) (Vitals removed).

## Purpose
The project's skeleton: which global managers exist, what the persistent main scene holds, and how state and
events flow between them.

## Player-facing behaviour (as implemented now)
The game starts at the title (`ui/title/title_screen.tscn`, `run/main_scene`). New Game or Continue swaps in the
persistent main scene `core/main/main.tscn`, which keeps one location loaded at a time.

## Rules and constraints
- **Few autoloads**; components over inheritance; scenes don't own long-lived state; pure rules in `RefCounted`
  classes (TDD §1; CLAUDE.md "Code rules").
- An autoload script never declares a `class_name` equal to its autoload name.
- `EventBus` carries cross-system broadcasts only; no state (TDD §7 "EventBus usage rules").
- Dialogue reaches state only through `StoryBridge`; consent only through `RecruitmentFlow`; saves only through
  `SaveManager`; audio only through the `AudioDirector` and `UiSounds`.
- Engine: Godot 4.7.2, GDScript, Forward+, 640×360 viewport with integer scaling, 2D transform snapping on
  (owner, M2; TDD §2).

## Implementation
**Autoloads, in load order** (`project.godot`):

| # | Name | Script | Owns | Saved section |
|---|---|---|---|---|
| 1 | `EventBus` | `core/autoload/event_bus.gd` | Signals only; runs `OwnerReviewGuard` first | — |
| 2 | `GameState` | `core/autoload/game_state.gd` | Story state (flags, counters, items, attitudes, choices, night); single entry for consequences | `game_state` |
| 3 | `Quests` | `systems/quests/quest_manager.gd` | The `QuestBook` | `quests` |
| 4 | `Headquarters` | `systems/headquarters/headquarters.gd` | Money, Blood reserve, notoriety, facilities | `headquarters` |
| 5 | `Roster` | `systems/roster/roster_manager.gd` | Recruits, loyalty, consent, turning | `roster` |
| 6 | `NightCycle` | `systems/operations/night_cycle.gd` | Phase, clock, plan, dawn | `night_cycle` |
| 7 | `Factions` | `systems/factions/faction_manager.gd` | Political state and the dawn queue | `factions` |
| 8 | `SaveManager` | `core/autoload/save_manager.gd` | Saving, loading, migration | — |
| 9 | `SceneRouter` | `core/autoload/scene_router.gd` | Location swaps and fades | — |
| 10 | `Audio` | `systems/audio/audio_manager.gd` | Buses, music, ambience, effects, settings | — (per-machine file) |
| 11 | `DialogueManager` | `addons/dialogue_manager/dialogue_manager.gd` | The addon (v4.1.0), behind `StoryBridge` | — |

There is **no `Vitals` autoload** (removed in M14 §4C).

**Main** (`core/main/main.gd`): `World/WorldRoot` (one location), `WorldCamera`, `CombatFeedback`,
`HitboxOverlay`, `CombatClock`, `HqScreenClock`, `AudioDirector`, `GuidanceDirector`, `EnhancedSenses`, the `UI`
CanvasLayer (HUD, ability bar, tracker, notices, prompt, dialogue box, menus, journal, document reader, HQ screens,
map, debug menu), `Transition/ScreenFade`, and the `Respawn` child it creates.

```mermaid
flowchart LR
  DLG[Dialogue files] -->|conditions, apply| SB[StoryBridge]
  SB --> GS[GameState]
  GS --> Q[Quests]
  GS -->|queue political parts| F[Factions]
  NC[NightCycle] -->|dawn: DawnProcessor| HQ[Headquarters]
  NC --> R[Roster]
  NC --> F
  NC -->|autosave| SM[SaveManager]
  RF[RecruitmentFlow] --> R
  R -->|turning cost| HQ
  SM -->|MANAGERS| GS & Q & HQ & R & NC & F
  SM --> SR[SceneRouter]
  EB((EventBus)) -.-> AD[AudioDirector] --> A[Audio]
  EB -.-> GD[GuidanceDirector]
  EB -.-> NC
```

## Dependencies and interactions
- Load-order cycles are avoided by looking some autoloads up by path instead of preloading (for example `GameState`
  reads `NightCycle` and `Roster` by path; `Roster` reads `NightCycle` by path). `GameState.reset()` resets every
  manager.
- Since M11 every story change carries a `StoryContext` (the Roster and Factions) looked up once per change.

## Status
- The structure is Implemented M4–M14. Autoloads added: M4–M5 (`EventBus`, `GameState`, `SceneRouter`,
  `DialogueManager`), M6 `SaveManager`, M7 `Quests`, M9 `Headquarters`, `NightCycle`, M10 `Roster`, M11 `Factions`,
  M12 `Audio`; M8's `Vitals` removed in M14. Each owner accepted with its milestone; M14's changes are Verified ([M14 record, 2026-11-11](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11)) but not owner accepted yet.

## Known limitations
- TDD §7's autoload table and "Built so far" line still list `Vitals` and stop at M12 (audit B #3–5).
- Direct `Roster` coupling in `WorldView` and `ConsequenceRunner` (debt, audit B K3).
- `GameState` (417 lines) and `SaveManager` (408) are over 300 lines (K6, K7).

## Tests
- `tests/tools/validate_project.gd` (every script and scene loads), `tests/project_settings_test.gd`,
  `tests/m13/flow_main_default_test.gd` (Main's defaults), `tests/m4/router_*`, `tests/m6/lead_router_on_faded_test.gd`,
  `tests/m11/foundation_*`.

## Planned or proposed
- No new autoload is planned. TDD §7 lists the original module mapping; anything not built there is `[PROPOSED]`.

## History
- TDD §7 proposed no combat or NPC manager (2026-11-01); M8 added `Vitals` as its only autoload; M9 added
  `Headquarters` and `NightCycle` as a recorded deviation from §7 (D9); M14 removed `Vitals`.

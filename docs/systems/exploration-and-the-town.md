# Exploration and the town
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code; M14 §4G F4 events).
Sources: [GDD §4](../GAME_DESIGN_DOCUMENT.md#4-setting), [§4.1 the town vision](../GAME_DESIGN_DOCUMENT.md#41-the-town-vision-owner-m14-addendum-4-2026-11-11),
[§8.1](../GAME_DESIGN_DOCUMENT.md#81-moment-to-moment); [NB §1 Gravenholm](../NARRATIVE_BIBLE.md#1-gravenholm);
[AB §6](../ART_BIBLE.md#6-environment-asset-guidelines), [§6.1](../ART_BIBLE.md#61-gravenholm-as-a-town-proposed-m14-plan-4d-h9-narrative-bible-1-a-town-not-a-stage);
[TDD §4.2 locations](../TECHNICAL_DESIGN_DOCUMENT.md#42-location-scene-template-decided-built-in-m4), ["The vertical slice (M13)"](../TECHNICAL_DESIGN_DOCUMENT.md#the-vertical-slice-m13);
`docs/quests/quest_slice_factors_books.md`; Q-05, Q-26; M14 plan E4, E11, §4B F8, §4D H9.
Decisions: Q-ids in the [decision register](../decisions/README.md).

## Purpose
Walking Gravenholm at night: compact hand-built locations joined by doors and exits, things to look at and use,
and people going about their lives. The town beyond the slice is a design, not yet a place.

## Player-facing behaviour (as implemented now)
- **Starting:** New Game puts Adrian in his room at the HQ (`loc_demo_hq`, spawn `rest`) at dusk on night 1, applies
  the opening consequence (`csq_slice_new_game`, which sets `flag_slice_active`) and starts the slice.
- **Places in the game:** eight locations. The slice: Adrian's HQ room above the chandler's, the Lowtown quay
  (`loc_slice_docks`) and the Sable warehouse (`loc_slice_warehouse`). The demo (non-canon, reached only without the
  slice flag): street, yard, study, arena, corridor.
- **The quay** (one canal quay, about 1.75 screens wide): the chandler's (the door up to the HQ), the Anchor tavern,
  the crane, Hanne's lamp, the seamen's mission with its bench (the save point), Draven's watch box, a boarded
  house, and the Sable warehouse behind its gate yard; the canal hatch at the east end. Townsfolk work along it.
- **The warehouse:** the loading bay, crate aisles, the hold (the captives' pen, two keepers), the counting room and
  the Factor's office.
- **Moving between places:** doors (`interact`, "Open") and edge exits (walk in). A transition blocks input, fades
  to black, swaps the location, places Adrian at the spawn, snaps the camera and fades in. A failed transition
  leaves the current location as it was.
- **Interacting:** one target at a time within reach shows a prompt with its verb and key ("Talk", "Open",
  "Inspect", "Search", "Read again", "Sleep"). The prompt shows, and `interact` acts, only while Adrian is free
  (not mid-swing, veiled, feeding, hurt or blocked); the key does exactly what the prompt says; hidden things are
  never targets. Keys: E, Space, Enter; gamepad A.
- **Saving:** the mission bench autosaves and opens the save menu ([save-and-load.md](save-and-load.md)). Sleeping in
  the HQ bed ends the night ([night-cycle-and-dawn-report.md](night-cycle-and-dawn-report.md)).
- **Hints:** 21 short hints, shown once when useful (on arrival in a zone or at an event), one at a time
  ([ui-and-hud.md](ui-and-hud.md)).
- **Remembering places:** each arrival sets `flag_visited_<location_id>`, which the map reads.
- **Nights 2+ and authored night events** (M14 §4G, F4; owner brief OB-2026-11-11 gameplay fun §5; `[PROPOSED]`):
  the slice is one night; the nights after are free play on the same quay. One authored event belongs to each of nights
  2 to 4, never repeats once resolved and is simply gone if missed:
  - night 2, **a handcart with its lamp unlit** on the road by the watch box, come to collect from the emptied warehouse: read
    the order (a buyer in the Heights: intelligence on Veyr) or pocket the linchpin (the buyer's man goes home empty:
    Veyr and Sable a step further apart), or leave it;
  - night 3, **Sable's collector** at the fishwife's stall, calling in the quay's debts: strike her name (she is free of
    it) or read his book first (half the quay owes: intelligence on Sable; she pays), or leave it. Not shown if F5's
    operation has settled the quay's debts;
  - night 4, **the mission's coal lad is missing**: the warden asks at the mission door; with Senses Adrian hears the
    lad's heart in the boarded house's doorway; walk him straight home, or first ask what Sable's men asked him (they
    watch the boat off the gate: it starts the boat lead).
  The leads' places are on the quay too ([investigation-and-evidence.md](investigation-and-evidence.md)).
- **The end:** when the dawn report closes after the slice's last dawn, an end card thanks the player; Lowtown stays
  walkable but has no new story.

## Rules and constraints
- The game is played at night; Gravenholm is a fictional 1890s northern European port town (Q-05, Q-26; GDD §4).
- The town is larger than the slice: Lowtown is one district (owner, addendum 4 H9; GDD §4.1).
- Locations are built by deterministic builders, all-or-nothing; builder exports stay stable (TDD §4.2; CLAUDE.md).
- A prompt never promises an action the key wouldn't do (owner F8; the interaction lint).
- Nothing is randomly spawned (GDD §9). Night events are gated by the night number and story flags, never by chance.
- No new locations for nights 2+ (M14 §4G): the HQ, the quay and the warehouse.

## Implementation
- Router: autoload `SceneRouter` (`core/autoload/scene_router.gd`), `content/locations/location_registry.tres`,
  `core/main/main.gd` (`start_location` default `loc_demo_street`, used when Main runs without the title screen).
- New game: `core/main/new_game_data.gd`, `content/story/new_game.tres`, `ui/title/title_screen.gd`,
  `ui/title/slice_end_card.gd`.
- World components: `world/components/door.gd`, `exit.gd`, `interactable.gd`, `inspectable.gd`, `save_point.gd`,
  `hint_zone.gd`, `hq_bed.gd`, `presence_condition.gd`; `world/location/`; scenes `world/locations/slice/*.tscn`,
  `world/locations/demo/*.tscn`.
- Player side: `actors/player/interactor.gd`, `interaction_targeting.gd`; `ui/prompt/interaction_prompt.gd`.
- Builders: `tools/world/build_demo.gd` and its sub-builders (`build_slice.gd`, `build_slice_docks.gd`,
  `build_slice_warehouse.gd`, `build_demo_hq.gd`, `build_demo_combat.gd`), strings in `slice_texts.gd`.
- Night events (M14 §4G): `systems/quests/night_event_presence.gd` (`NightEventPresence`, a PresenceCondition that
  also needs its `night`, and never hides anyone mid-conversation: a choice that resolves the event takes effect when the
  talk closes; review S3), placed by `tools/world/layers/investigation_layer.gd`; text in
  `content/dialogue/slice_night_events.dialogue`; flags `flag_event_<event>_<choice>`; unnamed townsfolk
  `char_slice_collector`, `char_slice_warden`, `char_slice_coal_lad` (`[PROPOSED]`).
- Guidance: `systems/guidance/guidance_director.gd` (visited flags, hints), `content/hints/`.

## Dependencies and interactions
[npcs-and-routines.md](npcs-and-routines.md), [map.md](map.md), [investigation-and-evidence.md](investigation-and-evidence.md),
[headquarters.md](headquarters.md), [save-and-load.md](save-and-load.md), [content-pipelines.md](content-pipelines.md).

## Status
- Locations, router, doors, exits, interaction: **Verified** in M4 (owner accepted 2026-11-01; RM M4).
- The slice's places: Verified in M13 (RM M13). M14 rebuilds (E11 architecture, F5 population) and the interaction
  rule (F8): Implemented; QA pass 2 recorded (M14 plan §5).
- Town vision (H9): **Planned / `[PROPOSED]`** in the GDD, NB and AB; only the map shows the larger town.

- Night events (M14 §4G, F4): **Implemented**; `tests/m14/fun_explore_events_test.gd` (7 cases, mutation-checked).
  Not verified by QA or in the real game yet; not owner accepted.

## Known limitations
- A night event belongs to exactly one night; a player who skips the quay that night never sees it (by design: fail
  forward).
- The quay door is not gated: Adrian can leave the HQ without planning (ISS-020).
- Camera visual check, movement feel and physical controller are deferred to the full-game review (ISS-060, ISS-061, ISS-062).
- No exploration mechanics section in the GDD (audit A M11).
- The town council: GDD §4.1 puts it in the Old Town; the map data and NB §1 put it in the Heights (ISS-097).
- The town vision is design only (ISS-041).

## Tests
- `tests/m4/router_*_test.gd`, `interaction_*_test.gd`, `qa_real_content_test.gd`; `tests/m5/world_interactor_test.gd`.
- `tests/m14/world_interaction_lint_test.gd`, `world2_exits_test.gd`, `world2_interactor_test.gd`, `world2_hints_test.gd`,
  `world2_population_test.gd`, `world_hq_test.gd`, `qa_interactions_test.gd`, `qa_opening_test.gd`,
  `fun_explore_events_test.gd` (§4G).

## Planned or proposed
- **The town vision** (owner direction, addendum 4 H9; the shape is `[PROPOSED]`, GDD §4.1): a larger, lived-in town
  with a central square (market, cafés, shops, people gathering) as a major future location; each district with
  ordinary life (the Old Town's cathedral and newspaper, the Heights' bank and opera, Scholars' Hill's university and
  hospital, the Garrison Quarter, the Lowtown docks and taverns); townsfolk with routines. Not built: the main-story
  milestones (M15–M17) build exploration content.
- Shadow Step's planned non-combat uses through Blood Veil (barred gates, gaps). Not built.

## History
- M4: the greybox demo world. M9: the HQ. M13: the slice's quay and warehouse. M14: rebuilt quay architecture and
  composition, townsfolk, StoryExit, the interaction rule; addendum 4 recorded the town vision.

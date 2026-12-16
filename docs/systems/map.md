# Map
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code; the §4G F3 categories and filters).
Sources: [GDD §12.4.8](../GAME_DESIGN_DOCUMENT.md#1248-what-the-player-sees-intelligence-assessments-q-51) (the map as
intelligence), [§1A.5](../GAME_DESIGN_DOCUMENT.md#1a5-presentation-guidelines-for-political-systems), [§4.1](../GAME_DESIGN_DOCUMENT.md#41-the-town-vision-owner-m14-addendum-4-2026-11-11);
[NB §1](../NARRATIVE_BIBLE.md#1-gravenholm); [AB §11.4](../ART_BIBLE.md#114-as-built-m14-the-redesigns-art) (the map art);
[TDD §9 "The UX redesign (M14)"](../TECHNICAL_DESIGN_DOCUMENT.md#the-ux-redesign-m14); Q-51; M14 plan E8, §4B F6, §4C G1,
§4D H9, §4E (the illustrated map), §4G (F3: leads, your people, safehouses, district changes, filters).
Decisions: Q-ids in the [decision register](../decisions/README.md); [ADR-0015](../decisions/ADR-0015-closed-political-vocabulary.md).

## Purpose
Shows Gravenholm as Adrian knows it: districts, the places he has learned, who he believes holds each district,
where he is, and where the story points him. Words only.

## Player-facing behaviour (as implemented now)
- **Where:** the HQ's chart table (verb "Study"; only at the HQ; `interact` there opens the family reports over the
  map) and the journal's Map tab (on notebook paper, with an inked info card).
- **The plate:** an illustrated game-world map of the town, 400×224 at 1:1, never panned or scaled (§4F).
  - **What it shows:** green ground, woods to the north, the sea to the south and south-east, one river with three
    bridges, Lowtown's narrow canals (the slice's quay runs along one), and a few earth paths between
    destinations.
  - **Buildings** are drawn in elevation with outlines and shadows: large, individually designed landmarks, plus a
    few dozen houses in each district's own style.
  - **The centre** is the great square: the cathedral, the fountain, the market and the cafés, inside the old moat,
    which is now a promenade.
  - **No border or cartouche.**

  The layers above the plate stay quiet so it is never buried. Bottom to top, in the owner's hierarchy:
  1. **District names and boundaries.** The five districts are the Old Town, the Heights, the Lowtown Docks, the
     Garrison Quarter and Scholars' Hill. Each name is small pale capitals with a 1 px dark outline on a soft dark plaque, at a
     calm open patch the plate leaves at its anchor. The owner found dark ink with a pale halo unreadable on the
     green plate (2026-11-11).
     A boundary is a faint dotted ink line, inked solid only while its district is selected or hovered.
  2. **Places,** as small 7×7 diamonds (see below).
  3. **Territory:** a family seal by the district's name, and a faint band of the house's colour just inside the
     district's edge. Never a wash or a hatch.
  4. **The selection and Adrian's pin,** drawn last.

  **The legend is also the filter row** (§4G, F3), one entry per category, each showing its marks:
  - **You:** the pin. It is never hidden.
  - **Missions:** the ring.
  - **Leads:** the tag.
  - **Places:** inked and dotted diamonds.
  - **Territory:** filled and hollow seals.
  - **Your people:** the eye and the safehouse badge.

  Unknown draws nothing, so it has no entry. While an entry has the focus, the info column says what its marks mean
  ("A filled seal: you are sure who holds it. A hollow seal: only a rumour…") and whether they are shown.
- **Filters** (§4G): any category but You can be hidden and shown again.
  - **Moving into the legend:** Down from the lowest target moves the focus into the legend. Left and Right move
    along it, Up goes back to the map, and `interact` (gamepad A) hides or shows the focused category. A click on an
    entry does the same.
  - **The hint:** it says "Hide" or "Show" then. The chart table's "Family reports" waits until the focus is back on
    the map.
  - **What a hidden category does:** it hides its marks, and the places only it would show leave the cursor's
    targets. Hidden Territory also hides the bands (the dotted boundaries stay). Home, Adrian's own place, the
    selection and the pin are never hidden. A selection that becomes hidden moves to its district.
  - **How long it lasts:** while the game runs, shared by the chart table and the journal. It is never saved.
  - **How a hidden entry looks:** its scrap is faded and struck through, and its word is greyed, so the state never
    rests on colour alone.
- **Leads** (§4G): an active quest of kind `QuestData.LEAD` marks the place of its first open objective that the map
  points somewhere.
  - **Where:** the map's `objective_places`, else `ObjectiveData.map_place`.
  - **The mark:** a dark tag with a gold "?", its tail on the place, never the mission ring. A lead never becomes the
    destination.
  - **Knowledge:** the place is known, as heard of (dotted), only while the lead is open.
  - **Info:** the place says "Lead: <the objective>", and its district says "A lead points here."
- **Your people** (§4G): an eye under the district's seal, left of its name, where `Roster.informant_district` puts
  one of his recruits. The district's info says "<Name> listens here for you."
- **Safehouses** (§4G): each `Headquarters.safehouses()` place that is on the map.
  - **Knowledge:** the place is known.
  - **The mark:** a square badge with a lit house instead of its diamond. With Your people hidden, its ordinary
    marker shows instead.
  - **Info:** "Your safehouse."
- **District changes** (§4G): `Factions.district_holder(district)`, when set, replaces the authored holder, still
  only as Adrian knows it:
  - **Confirmed** at reliable or excellent intelligence on the new family.
  - **Else rumoured** when `Factions.district_note(district)` gives him a line.
  - **Else unknown.** The authored rumour and confirm flags speak of the authored holder only, and a new holder holds
    contested ground outright.
  - **The note** is the line after the holder in the district's info.
- **Places:** 23 authored places (for example the cathedral and the great square, the bank, the university, the
  hospital, the HQ, the quay, the Sable warehouse, the Anchor, the mission). A place shows once Adrian knows it:
  always, after its story flag, after he has visited its location, or while a mission sends him there.
  - **Seen** (an inked diamond): visited; public (no story flag needed to know it); known because the slice is on
    (`flag_slice_active`: his own quay, the canal terraces); or known through a `flag_visited_*` flag that is set (the
    Anchor, the mission and the watch box once he has walked the quay). See `MapMarks.place_kind`, the lead's rule
    after the review and QA, 2026-11-11.
  - **Only heard of** (a dotted diamond): known through any other story flag, or only through an open mission and
    not yet visited. Example: the Sable warehouse from New Game until he first enters it.
  - **Home:** a candle diamond.
  - **Unknown:** nothing.

  A landmark the plate draws gets no marker, because the drawing is its mark; it is still selectable.
- **Who holds a district,** as he knows it:
  - **Confirmed** (seen himself, its confirm flag, or reliable or excellent intelligence on that family): a filled
    seal and a continuous band.
  - **Rumoured** (limited intelligence plus a rumour): a hollow seal and a broken band.
  - **Unknown:** no seal and no band.

  Contested ground (Old Town) alternates the house's two tones along the band. The info line puts the state word
  first, so colour is never the only cue, and the details stay in the info column.
- **Missions:** one "go here" mark, the destination: a thin crimson ring on a parchment halo with a pennant. It is an
  oval fitted to a long building such as the quay, and never covers the building or its marker. The info column
  lists the open objective or planned operation at a place.
- **You are here** (G1): a distinct marker on Adrian's current place, else his district; never an undiscovered
  place. The map opens with it selected and the info column says "You are here." It updates on location changes.
- **Selecting:** the arrows move to the nearest target that way; a mouse click picks the known place under it, else
  the district; moving the mouse over a district inks its edge. The info column (right, full height) scrolls with Page Up / Page Down, the right stick or the wheel.
- Never a number, a family attribute, a relation, or a place or family he hasn't learned.

## Rules and constraints
- No numerical family attributes or relations (Q-51); intelligence tiers only, in words (GDD §12.4.8).
- The map shows the larger town: Lowtown is one district (owner, H9; GDD §4.1).
- Reads state only through injected callables; nothing on the map changes game state (`map_knowledge.gd`,
  `map_screen.gd`).

## Implementation
- `ui/map/gravenholm_map.gd` (`GravenholmMap`, 576×244, `open_for(CONTEXT_HQ|CONTEXT_JOURNAL)`, `handle_action`).
- `map_canvas.gd` (`MapCanvas`): draws the plate, the boundary and band layer, the inked edge for the selection or
  hover, and the name Labels; handles clicks and hover.
- `map_overlay.gd` (`MapOverlay`): the mask lookups and the boundary and band image.
- `map_marks.gd` (`MapMarks`, §4E): a child of the canvas kept after the names. Its `plan()` lists, in `LAYERS`
  order, the places, the destination, the seals, the selection and the pin, and the marks draw from that list.
- `map_legend.gd` (the legend and filter row), `map_info.gd`, `map_knowledge.gd` (`MapKnowledge`, pure: holders, known
  places, missions, leads, `locate`), `map_data.gd`, `map_district_data.gd`, `map_place_data.gd`.
- §4G (F3): `map_filters.gd` (`MapFilters`: the categories, what each hides, the legend's explanations) and
  `map_sources.gd` (`MapSources`: reads the injected sources or autoloads into MapKnowledge, including
  `people_from`, `safehouses_from` and `read_changes`).
- `ui/map/map_screen.gd` (menu id `map`, 592×296), `world/components/map_table.gd`.
- Data: `content/world/gravenholm_map.tres`; art `assets/ui/map/` (`gravenholm_map.png`, `gravenholm_districts.png`),
  generated by `art_source/map/compose_gravenholm.py [--preview <dir>] [--data]` (§4F; `candidate`). `--data` syncs the
  anchors, positions and footprints, and refuses to write when one falls outside its own district.
- Inputs: `map_info_scroll_up`, `map_info_scroll_down` (`project.godot`).
- Reads: `Factions.intel_tier`, `district_holder`, `district_note`; `GameState` flags (`flag_visited_*`); `Quests`
  (and `QuestData.kind`, `ObjectiveData.map_place`); `NightCycle`; `Roster.informant_district`;
  `Headquarters.safehouses`; `SceneRouter.location_changed`. Each §4G read is skipped when the source lacks the method.
- Signals: `EventBus.map_requested`, `politics_requested`.

## Dependencies and interactions
[family-simulation.md](family-simulation.md) (tiers), [quests-and-objectives.md](quests-and-objectives.md),
[operations.md](operations.md), [exploration-and-the-town.md](exploration-and-the-town.md) (visited flags),
[journal-and-documents.md](journal-and-documents.md), [headquarters.md](headquarters.md).

## Status
- Map screen at the chart table (M11 politics, M14 E8): Implemented; the M11 family reports are Verified with M11
  (owner accepted 2026-11-03).
- Cartographic redraw, knowledge overlay, selection (addendum 2 F6): Implemented; QA pass 2 recorded (M14 plan §5).
- "You are here" (addendum 3 G1): **Verified** (M14 plan §5, addendum 3 final QA recorded 2026-11-11: the 12 acceptance points in `qa3_*`, full regression 2,202 cases); `qa3_board_map`.
- **The game-world plate (§4F, agent MC; the owner rejected the §4E plate as still a city plan):** **Verified**
  (map suites 61/61, the review's findings fixed, exe map check on the owner-review build); not owner accepted
  (ISS-127).
- Leads, your people, safehouses, district changes and the filters (§4G, F3): **Implemented** (not yet verified by QA);
  `fun_ux_map_test` 13/13 with fakes for the §4G contracts (F5's Roster, Headquarters and Factions methods were stubs
  or in progress while it was built). Not owner accepted.
- The illustrated map's presentation layers (§4E, agent MU): **Implemented** (not yet verified by QA). These are the
  quiet boundaries, the band, the place markers, the marks layer and hover; tests are `map2_hierarchy_test`,
  `map2_interaction_test` and the updated `map_overlay_test`.
- Town-identity places and art (addendum 4 H9): **Verified** (M14 plan §5, "Record: addendum 4 built, reviewed and verified", 2026-11-11: `qa4_living_test` 11/11, full regression 2,202 cases); `identity_map_test`. Not owner accepted (M14 in progress).

## Known limitations
- `gravenholm_map.gd` is over the 300-line aim (ISS-034; about 370 lines after §4G, though its state reading moved to
  `map_sources.gd`), and `map_knowledge.gd` and `map_marks.gd` are just over it. `map_canvas.gd` is under it.
- Lowtown is crowded in the slice: the ring, the pin, the lead tag, a safehouse badge and the seal and eye sit in a
  small area. The filters are the answer when it gets busy. The info column scrolls for Lowtown with every category
  on, as it already did after the warehouse.
- Water inside a district is found by matching the plate's colours (`MapOverlay.NIGHT_6`, `NIGHT_7`), so a plate
  that tints water differently would let the band run over it.
- An addendum-2-era save has no visited flags, so the map may miss a place Adrian visited (accepted; ISS-037).
- The map art is `candidate` (not release-approved; ISS-048).
- District contents differ between documents (audit A C6b, C6c): the map puts the council in the Heights and the
  hospital on Scholars' Hill (ISS-097).

## Tests
- `tests/m14/map_knowledge_test.gd`, `map_content_test.gd`, `map_ui_test.gd`, `map_overlay_test.gd`,
  `map_wiring_test.gd`, `notebook_map_test.gd`, `identity_map_test.gd`, `qa_map_test.gd`, `qa3_board_map_test.gd`,
  `map2_hierarchy_test.gd`, `map2_interaction_test.gd`; §4G: `fun_ux_map_test.gd`. Screenshots come from
  `tests/m14/map_capture.tscn` and `tests/m14/fun_ux_capture.tscn` (§4G: the new marks, the legend's focus, filters),
  through `tools/qa/hidden_run.py` only.

## Planned or proposed
- The central square as a major future location and the rest of the town's places as playable locations (GDD §4.1,
  `[PROPOSED]`). Only drawn and described on the map now.

## History
- M11: the chart table opened the family reports. M14 E8: the interactive map. Addendum 2: redrawn as a town plan.
  Addendum 3: "you are here". Addendum 4: the larger town's places. §4E: the illustrated plate. §4F (owner rejected
  §4E as still a city plan): the game-world plate, with no plaques under the names. The washes, hatches
  and fog were dropped for quiet boundaries, a faint band and small markers, and the marks moved to their own layer
  over the names. §4G (F3): leads, your people, safehouses and dawn district changes; the legend became the filter row.

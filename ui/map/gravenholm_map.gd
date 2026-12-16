class_name GravenholmMap
extends Control
## The interactive map of Gravenholm (M14 plan E8; addendum 2, F6 and F10): an embeddable control, fixed 576×244,
## hosted by the HQ's MapScreen (the chart table) and the journal's Map tab (JournalPageHost).
## Left, the town plan at 1:1 (MapCanvas: 400×224, never panned or scaled) with its legend below; right, the info
## column for the selection (MapInfo), full height, in words only (it scrolls rather than clip, F10). Never a number,
## an attribute, a relation, or a place or family he hasn't learned (Q-51).
## **Where Adrian is** (addendum 3, G1): MapKnowledge.locate places him from the current location
## (`location_source`, SceneRouter's by default): the canvas draws his marker on his place, else his district; the
## map opens with it selected, and the info column says "You are here."; it updates on SceneRouter.location_changed.
## In the journal (CONTEXT_JOURNAL) the map lies in the notebook: the info column is a paper card in ink, the legend
## inked, and the plan has a paper edge and shadow. At the HQ's chart table it keeps its dark column.
##
## Contract for hosts (agent J's journal through JournalPageHost, MapScreen), unchanged by F6:
## - `open_for(context)` (CONTEXT_HQ or CONTEXT_JOURNAL) reads the state again and selects where Adrian is (G1),
##   else the destination (MapKnowledge.destination_from), else the place of the first open objective, else home,
##   else the first district. Call it each time the map is shown.
## - `handle_action(action)` with MenuInput.UP/DOWN or `move_left`/`move_right` moves the selection to the
##   nearest target that way and returns true; anything else returns false (the host handles accept and back).
## - `selection_changed(id)` follows every change; `get_selected()` is the cursor UiSounds can compare.
## - `move_hint(device)`: the "Move" part of the host's key hint.
## The mouse selects too: a click picks the known place under it, else the district (select_at). The info column
## scrolls with the mouse wheel, Page Up / Page Down and the right stick (SCROLL_UP, SCROLL_DOWN), though the
## real content fits every target without it (tests): it is there for longer translations.
## **Filters and the legend** (M14 §4G, F3): Down from the lowest target moves the focus into the legend row
## (MapFilters' categories); there Left and Right move along it, Up goes back to the map, and ACCEPT hides or shows
## the focused category (handle_action returns true, so a host's own ACCEPT, the family reports, waits until the
## focus is back on the map). While an entry has the focus, the info column says what its marks mean. A click on an
## entry toggles it too. A hidden category's places leave the targets, so the cursor never rests on nothing; a
## selection that becomes hidden moves to its district.
## **New categories** (§4G): leads (`QuestData.LEAD`), Adrian's people (`Roster.informant_district`), safehouses
## (`Headquarters.safehouses`) and the dawn's district changes (`Factions.district_holder`, `district_note`), all
## through MapKnowledge's rules.
## Sources default to the autoloads; tests set them before open_for.

signal selection_changed(id: StringName)

const CONTEXT_HQ := &"hq"
const CONTEXT_JOURNAL := &"journal"
const MAP_SIZE := Vector2(576, 244)
const VIEW_SIZE := Vector2i(400, 224)
const INFO_RECT := Rect2(408, 0, 168, 244)
const INFO_WIDTH := 154
const LEGEND_TOP := 228
const DIRECTIONS: Dictionary[StringName, Vector2] = {
	MenuInput.UP: Vector2.UP, MenuInput.DOWN: Vector2.DOWN, &"move_left": Vector2.LEFT, &"move_right": Vector2.RIGHT,
}
const MOVE_WORD := "Move"
## A click this close to a known place (map pixels, from its footprint) picks the place over its district.
const PICK_REACH := 3.0
## The info column's scroll actions (project.godot: Page Up / Page Down and the right stick).
const SCROLL_UP := &"map_info_scroll_up"
const SCROLL_DOWN := &"map_info_scroll_down"
const SCROLL_STEP := 12

## Injected by tests; unset: MapData.PATH.
var data: MapData = null
## Injected by tests; unset: the autoloads of the same names.
var game_state: Node = null
var factions: Node = null
var quests: Node = null
var night_cycle: Node = null
var roster: Node = null
var headquarters: Node = null
## Injected by tests; unset: the quests' and night cycle's registries, else loaded from their PATH.
var quest_registry: QuestRegistry = null
var operation_registry: OperationRegistry = null
## Injected by tests: `func() -> StringName`, the game location Adrian is in. Unset: SceneRouter's current location.
var location_source: Callable = Callable()

var _knowledge: MapKnowledge = null
var _context: StringName = CONTEXT_JOURNAL
var _selected: StringName = &""
var _paper: bool = false
## The legend entry with the focus (§4G), or empty while the focus is on the map.
var _legend_focus: StringName = &""

@onready var _canvas: MapCanvas = $Canvas
@onready var _legend: MapLegend = $Legend
@onready var _scroll: ScrollContainer = $Info/Scroll
@onready var _lines: VBoxContainer = $Info/Scroll/Lines


func _ready() -> void:
	_canvas.pressed.connect(select_at)
	_legend.pressed.connect(_on_legend_pressed)
	var router: Node = get_node_or_null(^"/root/SceneRouter")
	if router != null and router.has_signal(&"location_changed"):
		router.connect(&"location_changed", _on_location_changed)


## The paper card under the info column and the plan's paper edge, in the notebook only.
func _draw() -> void:
	if not _paper:
		return
	var plan := Rect2(Vector2.ZERO, Vector2(VIEW_SIZE))
	draw_rect(Rect2(plan.position + Vector2(2, 2), plan.size + Vector2(1, 1)), Color(PaperArt.NIGHT_1, 0.45))
	draw_rect(plan.grow(1), PaperArt.WOOD_2, false, 1.0)
	var info := INFO_RECT
	draw_rect(Rect2(info.position + Vector2(2, 2), info.size - Vector2(1, 1)), Color(PaperArt.NIGHT_1, 0.45))
	draw_texture(PaperArt.paper(Vector2i(info.size - Vector2(1, 1)), 31, PaperArt.Binding.NONE, true), info.position)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	for pair: Array in [[SCROLL_UP, -SCROLL_STEP], [SCROLL_DOWN, SCROLL_STEP]]:
		if event.is_action_pressed(pair[0], true):
			_scroll.scroll_vertical += int(pair[1])
			get_viewport().set_input_as_handled()
			return


## Reads the state again, picks the default selection and redraws. See the header.
func open_for(context: StringName) -> void:
	_context = context
	_selected = &""
	_legend_focus = &""
	_legend.focus = &""
	_set_paper(context == CONTEXT_JOURNAL)
	refresh()
	select(_default_selection())


## Reads the state again, keeping the selection while it is still on the map.
func refresh() -> void:
	_knowledge = MapSources.read(self)
	var map_data: MapData = _knowledge.data
	_canvas.knowledge = _knowledge
	if not targets().has(_selected):
		var place: MapPlaceData = map_data.find_place(_selected) if map_data != null else null
		_selected = place.district if place != null and targets().has(place.district) else _default_selection()
	_show_selection()
	_legend.refresh()


## Moves the selection (UP, DOWN, `move_left`, `move_right`), or the legend's focus while it has it, where ACCEPT
## toggles the focused filter; false for any other action (the host's own).
func handle_action(action: StringName) -> bool:
	if _knowledge == null:
		return false
	if not _legend_focus.is_empty():
		return _legend_action(action)
	if not DIRECTIONS.has(action):
		return false
	_canvas.hovered = &""  # review S4: a resting mouse's edge must not read as the keyboard/pad selection
	var points: Dictionary[StringName, Vector2] = targets()
	var next: StringName = MapKnowledge.step(points, _selected, DIRECTIONS[action])
	if next == _selected and action == MenuInput.DOWN and points.has(_selected):
		set_legend_focus(_nearest_entry(points[_selected].x))
		return true
	select(next)
	return true


## Selects the district or known, shown place `id` (the focus returns to the map); ignored for anything else.
func select(id: StringName) -> void:
	if _knowledge == null or not targets().has(id):
		return
	var changed: bool = id != _selected or not _legend_focus.is_empty()
	_selected = id
	_legend_focus = &""
	_legend.focus = &""
	_show_selection()
	if changed:
		selection_changed.emit(id)


## Every target the cursor may stop on now: the districts and the known places the filters show.
func targets() -> Dictionary[StringName, Vector2]:
	var points: Dictionary[StringName, Vector2] = {}
	if _knowledge == null:
		return points
	points = _knowledge.targets()
	for place: MapPlaceData in _knowledge.known_places():
		if not MapFilters.place_shown(_knowledge, place):
			points.erase(place.id)
	return points


## Gives the legend entry `category` the focus (empty: back to the map) and says what it means in the info column.
func set_legend_focus(category: StringName) -> void:
	if category == _legend_focus or (not category.is_empty() and not category in MapFilters.CATEGORIES):
		return
	_legend_focus = category
	_legend.focus = category
	_show_selection()
	selection_changed.emit(_selected)


func get_legend_focus() -> StringName:
	return _legend_focus


## Hides or shows `category` and redraws everything that depends on it; false when it can't be hidden.
func toggle_filter(category: StringName) -> bool:
	if not MapFilters.toggle(category):
		return false
	refresh()
	return true


## The host's word for ACCEPT now: "Hide" or "Show" while a legend entry that can be hidden has the focus, else empty
## (the host's own).
func accept_word() -> String:
	return tr(MapFilters.accept_word(_legend_focus)) if not _legend_focus.is_empty() else ""


## What UiSounds compares: the selection and the legend's focus.
func get_cursor() -> String:
	return "%s|%s" % [_selected, _legend_focus]


## Selects what is at map pixel `at` (a click): the known place whose footprint is nearest within PICK_REACH,
## else the district there. Nothing there (the sea, the harbour): the selection stays.
func select_at(at: Vector2i) -> void:
	if _knowledge == null:
		return
	var point: Vector2 = Vector2(at) + Vector2(0.5, 0.5)
	var best: StringName = &""
	var best_distance: float = PICK_REACH
	for place: MapPlaceData in _knowledge.known_places():
		if not MapFilters.place_shown(_knowledge, place):
			continue
		var box: Rect2 = MapCanvas.footprint(place)
		var distance: float = (point - point.clamp(box.position, box.end)).length()
		if distance <= best_distance:
			best = place.id
			best_distance = distance
	if best.is_empty():
		best = _canvas.district_at(at)
	if not best.is_empty():
		select(best)


func get_selected() -> StringName:
	return _selected


func get_context() -> StringName:
	return _context


func get_knowledge() -> MapKnowledge:
	return _knowledge


func get_map_canvas() -> MapCanvas:
	return _canvas


## The info column's lines, top to bottom (tests, captures).
func get_info_lines() -> PackedStringArray:
	var found := PackedStringArray()
	for node: Node in _lines.get_children():
		if not node.is_queued_for_deletion() and node is Label:
			found.append((node as Label).text)
	return found


## The height the info column's lines need, and the height it shows before it scrolls (tests, F10).
func get_info_height() -> float:
	return _lines.get_combined_minimum_size().y


func get_info_view_height() -> float:
	return _scroll.size.y


## How wide the legend row is laid out (tests: it fits under the map).
func get_legend_width() -> float:
	return _legend.get_used_width()


## Every visible label's text: the info column, the legend and the district names (tests: no digit).
func get_texts() -> PackedStringArray:
	var found := PackedStringArray()
	for node: Node in find_children("*", "Label", true, false):
		var label := node as Label
		if not label.is_queued_for_deletion() and label.is_visible_in_tree() and not label.text.is_empty():
			found.append(label.text)
	return found


## "[W] [A] [S] [D] Move", or the gamepad's "(LS) Move".
static func move_hint(device: InputGlyphs.Device) -> String:
	var keys := PackedStringArray()
	for action: StringName in [MenuInput.UP, &"move_left", MenuInput.DOWN, &"move_right"]:
		var binding: String = InputGlyphs.binding_text(action, device)
		if not binding.is_empty() and not binding in keys:
			keys.append(binding)
	keys.append(TranslationServer.translate(MOVE_WORD))
	return " ".join(keys)


func _default_selection() -> StringName:
	if not _knowledge.here().is_empty():
		return _knowledge.here()
	if not _knowledge.destination.is_empty():
		return _knowledge.destination
	for place_id: StringName in _knowledge.missions:  # in objective order, then the plan
		return place_id
	for place: MapPlaceData in _knowledge.known_places():
		if place.home:
			return place.id
	return _knowledge.data.districts[0].id if _knowledge.data != null and not _knowledge.data.districts.is_empty() \
			else &""


func _show_selection() -> void:
	_canvas.selected = _selected
	_canvas.queue_redraw()
	_scroll.scroll_vertical = 0
	if not _legend_focus.is_empty():
		MapInfo.build_legend(_lines, _legend_focus, INFO_WIDTH, _paper)
	else:
		MapInfo.build(_lines, _knowledge, _selected, _factions(), INFO_WIDTH, _paper)


## In the legend: Left and Right move along it, Up returns to the map, ACCEPT toggles; Down stays.
func _legend_action(action: StringName) -> bool:
	var at: int = MapFilters.CATEGORIES.find(_legend_focus)
	match action:
		&"move_left", &"move_right":
			set_legend_focus(MapFilters.CATEGORIES[clampi(at + (-1 if action == &"move_left" else 1), 0,
					MapFilters.CATEGORIES.size() - 1)])
		MenuInput.UP:
			select(_selected)
		MenuInput.ACCEPT:
			toggle_filter(_legend_focus)
			_show_selection()
		MenuInput.DOWN:
			pass
		_:
			return false
	return true


## The legend entry nearest map x `x`.
func _nearest_entry(x: float) -> StringName:
	var best: StringName = MapFilters.CATEGORIES[0]
	var best_distance: float = INF
	for category: StringName in MapFilters.CATEGORIES:
		var distance: float = absf(_legend.entry_rect(category).get_center().x - x)
		if distance < best_distance:
			best = category
			best_distance = distance
	return best


func _on_legend_pressed(category: StringName) -> void:
	set_legend_focus(category)
	toggle_filter(category)
	_show_selection()


## Paper (the notebook) or the chart table's dark column (see the header).
func _set_paper(paper: bool) -> void:
	_paper = paper
	_legend.paper = paper
	(get_node(^"Info") as Panel).self_modulate.a = 0.0 if paper else 1.0
	queue_redraw()


## SceneRouter.location_changed: Adrian's marker follows him while the map is up; otherwise the next open_for reads it.
func _on_location_changed(_location_id: StringName) -> void:
	if _knowledge != null and is_visible_in_tree():
		refresh()


func _factions() -> Node:
	return MapSources.node(self, factions, ^"/root/Factions")

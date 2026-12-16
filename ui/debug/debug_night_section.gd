class_name DebugNightSection
extends Control
## The debug menu's Night page (M9 plan D3, D9, D10, D16; TDD §11). Debug builds only, like the menu. Lines and
## buttons in the page's fixed area, top to bottom:
## - the night: phase, night number, and the clock's seconds left (numbers are fine here), with buttons to
##   set the seconds left (full, just before first light, nearly dawn) and to force dawn now;
## - the HQ: money, the Blood reserve and notoriety as numbers (debug only), each with set buttons;
## - the Map room built or not, toggled without paying (`Headquarters.debug_set_facility`);
## - the HQ screen timer: "HQ screens 42 s of 300 s (14%)" (HqScreenClock), refreshed every frame while
##   shown, like the other lines.
## Every press writes a line to the menu's status label.

const MAP_ROOM := &"facility_map_room"
const CHECKED := "[x] "
const UNCHECKED := "[-] "
## The "just before first light" and "nearly dawn" settings, in seconds left (first light follows 5 s later).
const BEFORE_FIRST_LIGHT := NightCycleScript.FIRST_LIGHT_SECONDS + 5
const NEARLY_DAWN := 5
const MONEY_STEP := 50
const RESERVE_STEP := 10
const NOTORIETY_STEP := 10
const NightCycleScript := preload("res://systems/operations/night_cycle.gd")

## Injected by tests; each unset falls back to the game's: the `NightCycle`, `Headquarters` and `GameState`
## autoloads and the first node in HqScreenClock.GROUP.
var night_cycle: Node = null
var headquarters: Node = null
var game_state: Node = null
var clock: Node = null
## Where a line about the last press goes (the menu's status line); optional.
var status_label: Label = null

var _list: VBoxContainer
var _night_line: Label
var _hq_line: Label
var _clock_line: Label
var _buttons: Dictionary[StringName, Button] = {}


func _ready() -> void:
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_list)
	_night_line = _line()
	var clock_row := _row()
	_button(clock_row, &"seconds_full", "Night full", set_seconds_left.bind(NightCycleScript.NIGHT_SECONDS))
	_button(clock_row, &"seconds_before_first_light", "%d s left" % BEFORE_FIRST_LIGHT,
			set_seconds_left.bind(BEFORE_FIRST_LIGHT))
	_button(clock_row, &"seconds_nearly_dawn", "%d s left" % NEARLY_DAWN, set_seconds_left.bind(NEARLY_DAWN))
	_button(clock_row, &"force_dawn", "Force dawn", force_dawn)
	_gap()
	_hq_line = _line()
	var money_row := _row()
	_button(money_row, &"money_0", "Money 0", set_value.bind(&"set_money", &"get_money", 0))
	_button(money_row, &"money_add", "Money +%d" % MONEY_STEP, add_value.bind(&"set_money", &"get_money", MONEY_STEP))
	_button(money_row, &"reserve_0", "Reserve 0", set_value.bind(&"set_blood_reserve", &"get_blood_reserve", 0))
	_button(money_row, &"reserve_add", "Reserve +%d" % RESERVE_STEP,
			add_value.bind(&"set_blood_reserve", &"get_blood_reserve", RESERVE_STEP))
	_button(money_row, &"notoriety_0", "Notoriety 0", set_value.bind(&"set_notoriety", &"get_notoriety", 0))
	_button(money_row, &"notoriety_add", "Notoriety +%d" % NOTORIETY_STEP,
			add_value.bind(&"set_notoriety", &"get_notoriety", NOTORIETY_STEP))
	var facility_row := _row()
	_button(facility_row, &"map_room", "", toggle_map_room)
	_gap()
	_clock_line = _line()
	refresh()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_refresh_lines()


## Every line and mark, from the state now.
func refresh() -> void:
	if _list == null:
		return
	_refresh_lines()
	var hq := _hq()
	_buttons[&"map_room"].text = (CHECKED if is_map_room_built() else UNCHECKED) + "Map room built"
	for id: StringName in _buttons:
		if id in [&"seconds_full", &"seconds_before_first_light", &"seconds_nearly_dawn", &"force_dawn"]:
			_buttons[id].disabled = _cycle() == null
		else:
			_buttons[id].disabled = hq == null


func night_text() -> String:
	var cycle := _cycle()
	if cycle == null:
		return "Night: no NightCycle"
	var state := _state()
	var night: int = int(state.call(&"get_night")) if state != null else -1
	return "Phase %s, night %d, %d s left of %d (%s)%s" % [String(cycle.call(&"get_phase")), night,
			int(cycle.call(&"get_seconds_left")), NightCycleScript.NIGHT_SECONDS,
			"running" if bool(cycle.call(&"is_clock_running")) else "stopped",
			", first light" if bool(cycle.call(&"is_first_light")) else ""]


func hq_text() -> String:
	var hq := _hq()
	if hq == null:
		return "HQ: no Headquarters"
	return "Money %d, Blood reserve %d, notoriety %d" % [int(hq.call(&"get_money")),
			int(hq.call(&"get_blood_reserve")), int(hq.call(&"get_notoriety"))]


func clock_text() -> String:
	var counter := _clock()
	return String(counter.call(&"describe")) if counter != null else "HQ screen timer: none"


func set_seconds_left(seconds: int) -> void:
	var cycle := _cycle()
	if cycle == null:
		return
	cycle.call(&"debug_set_seconds_left", seconds)
	_status("Seconds left set to %d" % int(cycle.call(&"get_seconds_left")))
	refresh()


func force_dawn() -> void:
	var cycle := _cycle()
	if cycle == null:
		return
	cycle.call(&"debug_force_dawn")
	_status("Dawn forced")
	refresh()


## Calls `setter` on Headquarters with `value` (it clamps), then says what `getter` reads.
func set_value(setter: StringName, getter: StringName, value: int) -> void:
	var hq := _hq()
	if hq == null:
		return
	hq.call(setter, value)
	_status("%s: %d" % [String(getter).trim_prefix("get_").replace("_", " ").capitalize(), int(hq.call(getter))])
	refresh()


func add_value(setter: StringName, getter: StringName, step: int) -> void:
	var hq := _hq()
	if hq != null:
		set_value(setter, getter, int(hq.call(getter)) + step)


func toggle_map_room() -> void:
	var hq := _hq()
	if hq == null:
		return
	var built := not is_map_room_built()
	hq.call(&"debug_set_facility", MAP_ROOM, built)
	_status("Map room " + ("built" if built else "removed"))
	refresh()


func is_map_room_built() -> bool:
	var hq := _hq()
	return hq != null and bool(hq.call(&"has_facility", MAP_ROOM))


func get_button(id: StringName) -> Button:
	return _buttons.get(id) as Button


func get_lines() -> PackedStringArray:
	return PackedStringArray([_night_line.text, _hq_line.text, _clock_line.text])


func _refresh_lines() -> void:
	_night_line.text = night_text()
	_hq_line.text = hq_text()
	_clock_line.text = clock_text()


func _line() -> Label:
	var line := Label.new()
	line.clip_text = true
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	PixelUi.style_label(line, PixelUi.BONE_2)
	_list.add_child(line)
	return line


func _row() -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 2)
	row.add_theme_constant_override(&"v_separation", 1)
	_list.add_child(row)
	return row


func _gap() -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	_list.add_child(gap)


func _button(row: HFlowContainer, id: StringName, text: String, on_pressed: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(on_pressed)
	row.add_child(button)
	_buttons[id] = button


func _status(text: String) -> void:
	if status_label != null:
		status_label.text = text


func _cycle() -> Node:
	return night_cycle if is_instance_valid(night_cycle) else get_node_or_null(^"/root/NightCycle")


func _hq() -> Node:
	return headquarters if is_instance_valid(headquarters) else get_node_or_null(^"/root/Headquarters")


func _state() -> Node:
	return game_state if is_instance_valid(game_state) else get_node_or_null(^"/root/GameState")


func _clock() -> Node:
	if is_instance_valid(clock):
		return clock
	return get_tree().get_first_node_in_group(HqScreenClock.GROUP) if is_inside_tree() else null

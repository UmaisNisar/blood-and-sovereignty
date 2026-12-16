class_name DebugRosterSection
extends Control
## The debug menu's Roster page (M10 plan §3; TDD §11). Debug builds only, like the menu. For each recruit in
## the registry, a line with its id, state, loyalty **as a number** (debug only: release screens show only the
## band), band, consent, whether turning failed and the nights left transitioning; then set controls: the
## state (each press moves to the next state, through `Roster.debug_set_state`) and the loyalty (0, -10, +10,
## 100, through `Roster.debug_set_loyalty`). Consent and a failed turning are shown, never set: only the
## recruitment flow records consent (M10 plan E5). The list scrolls inside the page's fixed area. Every press
## writes a line to the menu's status label.

const LOYALTY_STEP := 10

## Injected by tests. Unset: the `Roster` autoload.
var roster: Node = null
## Injected by tests. Unset: the Roster's, else the one at RecruitRegistry.PATH.
var recruit_registry: RecruitRegistry = null
## Where a line about the last press goes (the menu's status line); optional.
var status_label: Label = null

var _scroll: ScrollContainer
var _list: VBoxContainer
var _lines: Dictionary[StringName, Label] = {}
var _buttons: Dictionary[String, Button] = {}
var _built: bool = false


func _ready() -> void:
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)


## Builds the rows on first use, then reads every recruit's state again.
func refresh() -> void:
	if _list == null:
		return
	if not _built:
		_build()
	for id: StringName in _lines:
		_lines[id].text = recruit_text(id)


func recruit_text(id: StringName) -> String:
	var source := _roster()
	if source == null:
		return "%s: no Roster" % id
	var state := StringName(source.call(&"get_state", id))
	var lost := StringName(source.call(&"lost_reason", id))
	return "%s: %s%s, loyalty %d (%s), consent %s, turning failed %s, nights left %d" % [id, state,
			"" if lost.is_empty() else " (%s)" % lost, int(source.call(&"get_loyalty", id)),
			StringName(source.call(&"loyalty_band", id)), _yes_no(bool(source.call(&"has_consent", id))),
			_yes_no(bool(source.call(&"turning_failed", id))), int(source.call(&"nights_left", id))]


func get_lines() -> PackedStringArray:
	var texts := PackedStringArray()
	for id: StringName in _lines:
		texts.append(_lines[id].text)
	return texts


## The button `kind` (state, loyalty_0, loyalty_down, loyalty_up, loyalty_max) of recruit `id`, or null.
func get_button(id: StringName, kind: String) -> Button:
	return _buttons.get("%s/%s" % [id, kind]) as Button


## Moves the recruit to the next state in RecruitState.ALL (wrapping).
func next_state(id: StringName) -> void:
	var source := _roster()
	if source == null:
		return
	var all: Array[StringName] = RecruitState.ALL
	var next: StringName = all[(all.find(StringName(source.call(&"get_state", id))) + 1) % all.size()]
	source.call(&"debug_set_state", id, next)
	_status("%s: state %s" % [id, StringName(source.call(&"get_state", id))])
	refresh()


func set_loyalty(id: StringName, loyalty: int) -> void:
	var source := _roster()
	if source == null:
		return
	source.call(&"debug_set_loyalty", id, loyalty)
	_status("%s: loyalty %d" % [id, int(source.call(&"get_loyalty", id))])
	refresh()


func add_loyalty(id: StringName, step: int) -> void:
	var source := _roster()
	if source != null:
		set_loyalty(id, int(source.call(&"get_loyalty", id)) + step)


func _build() -> void:
	_built = true
	var registry := _registry()
	if registry == null or registry.recruits.is_empty():
		DebugLists.add_note(_list, "No recruits in the registry.")
		return
	for recruit: RecruitData in registry.recruits:
		if recruit == null:
			continue
		var id: StringName = recruit.id
		var line := Label.new()
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size = Vector2(size.x - JournalView.SCROLL_WIDTH - 4, 0)
		PixelUi.style_label(line, PixelUi.BONE_2)
		_list.add_child(line)
		_lines[id] = line
		var row := HFlowContainer.new()
		row.add_theme_constant_override(&"h_separation", 2)
		_list.add_child(row)
		_button(row, id, "state", "Next state", next_state.bind(id))
		_button(row, id, "loyalty_0", "Loyalty 0", set_loyalty.bind(id, 0))
		_button(row, id, "loyalty_down", "Loyalty -%d" % LOYALTY_STEP, add_loyalty.bind(id, -LOYALTY_STEP))
		_button(row, id, "loyalty_up", "Loyalty +%d" % LOYALTY_STEP, add_loyalty.bind(id, LOYALTY_STEP))
		_button(row, id, "loyalty_max", "Loyalty %d" % RecruitState.MAX_LOYALTY,
				set_loyalty.bind(id, RecruitState.MAX_LOYALTY))
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 4)
		_list.add_child(gap)


func _button(row: HFlowContainer, id: StringName, kind: String, text: String, on_pressed: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(on_pressed)
	button.disabled = _roster() == null
	row.add_child(button)
	_buttons["%s/%s" % [id, kind]] = button


func _registry() -> RecruitRegistry:
	if recruit_registry == null and _roster() != null:
		recruit_registry = _roster().get(&"recruit_registry") as RecruitRegistry
	if recruit_registry == null and ResourceLoader.exists(RecruitRegistry.PATH):
		recruit_registry = load(RecruitRegistry.PATH) as RecruitRegistry
	return recruit_registry


func _roster() -> Node:
	return roster if is_instance_valid(roster) else get_node_or_null(^"/root/Roster")


func _status(text: String) -> void:
	if status_label != null:
		status_label.text = text


static func _yes_no(value: bool) -> String:
	return "yes" if value else "no"

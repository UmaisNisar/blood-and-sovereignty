class_name DebugCombatSection
extends Control
## The debug menu's Combat page (M8 plan D13, D15; TDD §11). Debug builds only, like the menu. Lines and
## buttons in the page's fixed area, top to bottom:
## - the combat clock: "Combat 42 s of 300 s (14%)" (CombatClockCounter), refreshed every frame while shown;
## - the player's Health (group `&"player"`, `get_health()`): restore it, take 25 off (never below 1, so the
##   menu never kills him), and toggle invulnerability under the reason `&"debug"`;
## - feedback: toggle the camera's screen shake and the hitbox overlay.
## Everything it reaches is found when used, so a missing player, camera, overlay or clock shows "none" rather
## than failing. Every press writes a line to the menu's status label.

const INVULNERABLE_REASON := &"debug"
const DRAIN := 25
const CHECKED := "[x] "
const UNCHECKED := "[-] "

## Injected by tests; each unset falls back to the game's: the first node in the
## group `&"player"`; the viewport's current camera; the first in HitboxOverlay.GROUP and CombatClockCounter.GROUP.
var player: Node = null
var camera: Node = null
var overlay: Node = null
var clock: Node = null
## Where a line about the last press goes (the menu's status line); optional.
var status_label: Label = null

var _list: VBoxContainer
var _clock_line: Label
var _health_line: Label
var _buttons: Dictionary[StringName, Button] = {}


func _ready() -> void:
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_list)
	_clock_line = _line()
	_gap()
	_health_line = _line()
	var health_row := _row()
	_button(health_row, &"health_full", "Health full", restore_health)
	_button(health_row, &"health_drain", "Health -%d" % DRAIN, drain_health)
	_button(health_row, &"invulnerable", "", toggle_invulnerable)
	_gap()
	var feedback_row := _row()
	_button(feedback_row, &"shake", "", toggle_shake)
	_button(feedback_row, &"overlay", "", toggle_overlay)
	refresh()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_clock_line.text = clock_text()


## Every line and mark, from the state now.
func refresh() -> void:
	if _list == null:
		return
	_clock_line.text = clock_text()
	var health := get_player_health()
	_health_line.text = "Health %d / %d" % [health.current, health.maximum] if health != null \
			else "Health: no player"
	_buttons[&"invulnerable"].text = _mark(is_invulnerable()) + "Invulnerable"
	_buttons[&"shake"].text = _mark(is_shake_on()) + "Screen shake"
	_buttons[&"overlay"].text = _mark(is_overlay_shown()) + "Hitbox overlay"
	for id: StringName in [&"health_full", &"health_drain", &"invulnerable"]:
		_buttons[id].disabled = health == null
	_buttons[&"shake"].disabled = _camera() == null
	_buttons[&"overlay"].disabled = _overlay() == null


func clock_text() -> String:
	var counter := _clock()
	return String(counter.call(&"describe")) if counter != null else "Combat clock: none"


func restore_health() -> void:
	var health := get_player_health()
	if health == null:
		return
	health.restore_full()
	_status("Health restored")
	refresh()


## Takes DRAIN Health off, never below 1. Set directly (not a hit), so no hurt reaction, no flash and no death,
## and it works while the open menu makes the player invulnerable (M8 plan D14). `Health.changed` is sent, which
## the player forwards to the HUD.
func drain_health() -> void:
	var health := get_player_health()
	if health == null or health.is_dead():
		return
	var value: int = maxi(1, health.current - DRAIN)
	if value == health.current:
		return
	health.debug_set_current(value)
	_status("Health set to %d" % value)
	refresh()


func toggle_invulnerable() -> void:
	var health := get_player_health()
	if health == null:
		return
	var on := not is_invulnerable()
	health.set_invulnerable(INVULNERABLE_REASON, on)
	_status("Invulnerable " + ("on" if on else "off"))
	refresh()


func toggle_shake() -> void:
	var target := _camera()
	if target == null:
		return
	target.set(&"shake_enabled", not is_shake_on())
	_status("Screen shake " + ("on" if is_shake_on() else "off"))
	refresh()


func toggle_overlay() -> void:
	var target := _overlay()
	if target == null:
		return
	target.set(&"shown", not is_overlay_shown())
	_status("Hitbox overlay " + ("on" if is_overlay_shown() else "off"))
	refresh()


func is_invulnerable() -> bool:
	var health := get_player_health()
	return health != null and health.invulnerable_reasons().has(INVULNERABLE_REASON)


func is_shake_on() -> bool:
	var target := _camera()
	return target != null and bool(target.get(&"shake_enabled"))


func is_overlay_shown() -> bool:
	var target := _overlay()
	return target != null and bool(target.get(&"shown"))


## The player's Health, or null (no player yet, or a player without `get_health`).
func get_player_health() -> Health:
	var target := player if is_instance_valid(player) else _first(&"player")
	if target == null or not target.has_method(&"get_health"):
		return null
	return target.call(&"get_health") as Health


func get_button(id: StringName) -> Button:
	return _buttons.get(id) as Button


func get_lines() -> PackedStringArray:
	return PackedStringArray([_clock_line.text, _health_line.text])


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


func _mark(on: bool) -> String:
	return CHECKED if on else UNCHECKED


func _status(text: String) -> void:
	if status_label != null:
		status_label.text = text


func _camera() -> Node:
	var target: Node = camera if is_instance_valid(camera) else null
	if target == null and is_inside_tree():
		target = get_viewport().get_camera_2d()
	return target if target != null and &"shake_enabled" in target else null


func _overlay() -> Node:
	return overlay if is_instance_valid(overlay) else _first(HitboxOverlay.GROUP)


func _clock() -> Node:
	return clock if is_instance_valid(clock) else _first(CombatClockCounter.GROUP)


func _first(group: StringName) -> Node:
	return get_tree().get_first_node_in_group(group) if is_inside_tree() else null

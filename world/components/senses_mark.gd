class_name SensesMark
extends Node2D
## The base of Enhanced Senses' investigation marks (M14 §4G F1; owner brief §4 "Enhanced Senses": "investigation
## clues, blood traces, footprints and disturbances, suspicious objects, nearby threats, environmental details,
## relevant investigative leads"; "information must respect discovery rules"). One component per kind extends it:
## SensesFootprints, SensesDisturbance, SensesSuspicious, SensesThreat, SensesDetail and SensesLead. Content layers
## place them (F4's investigation layer); the API is in docs/systems/enhanced-senses.md, "For content layers".
##
## **What every mark shares:**
## - **Shown only** while Enhanced Senses is on, this node is visible in the tree (a PresenceCondition hides it),
##   every one of `conditions` holds (the closed list, read through GameState's world view and re-checked whenever
##   GameState or Quests changes, as SensesNote does), and Adrian's feet are within `radius` px. Senses is local: a
##   mark never shows from across the map, so it can't reveal a place Adrian hasn't reached.
## - **Drawn** on EnhancedSenses' rim layer (above the dimmed world, below the UI), fading in with Senses, whole
##   pixels of palette colours (Art Bible §8.3: no bloom or blur), never over a character's body (the M7 rule).
##   A kind draws its own pixels (`_marks`) and may rim the parent's sprites in its SensesRim kind (`_rim_kind`).
## - **A sensed line** (`senses_line`, optional): shown above the mark while it shows and Adrian is within
##   `line_radius`, in the SensesNote style. Short, no digits (the SensesNote lint's rules), gated by the same
##   conditions, so it never says what Adrian hasn't learned (Q-51).
## - **Sensed once:** the first frame it shows with Adrian within `sense_radius`, `sensed` goes out and
##   `sensed_consequence` (`csq_…`, setting `sensed_flag`) is applied once; with `sensed_flag` already held it never
##   applies again (it survives saves). This is how a mark can advance a lead (Enhanced Senses helps discover leads,
##   brief §7). Like SensesReveal's `found_consequence`, it applies once, so non-repeatable effects are allowed.
## - **Deterministic:** fixed patterns, no randomness (project rule); its own time drives any pulse.
## Without an EnhancedSenses node (tests, tools) nothing is drawn and nothing breaks.

## The first frame it showed with Adrian within `sense_radius`.
signal sensed

const PLAYER_GROUP := &"player"
const SOURCE := &"senses_mark"
## px the sensed line sits above the mark's origin.
const LINE_LIFT := 30.0

## All must hold for it to show. Empty: always (while Senses is on and Adrian is near).
@export var conditions: Array[ConditionData] = []
## px from this node's origin within which Adrian's senses pick it up. 0: no limit (only for marks a whole location
## may show, such as a threat that is always in plain reach; content must justify it).
@export_range(0.0, 400.0, 1.0) var radius: float = 96.0
## Optional short line (no digits, at most SensesNote.MAX_CHARACTERS), translated when shown.
@export_multiline var senses_line: String = ""
## px within which the line shows.
@export_range(8.0, 160.0, 1.0) var line_radius: float = 40.0
## px within which it counts as sensed (`sensed`, `sensed_consequence`).
@export_range(0.0, 256.0, 1.0) var sense_radius: float = 40.0
## A registered story flag recording that it was sensed; empty: `sensed` once per visit, nothing saved.
@export var sensed_flag: StringName = &""
## Applied once when it is first sensed (should set `sensed_flag`); empty: none.
@export var sensed_consequence: StringName = &""

var _senses: EnhancedSenses = null
var _drawer: Node2D = null
var _label: Label = null
var _allowed: bool = false
var _sensed: bool = false
var _rimmed: bool = false
var _time: float = 0.0


func _ready() -> void:
	_connect()
	refresh()


func _enter_tree() -> void:
	if is_node_ready():
		_connect()
		refresh()


func _exit_tree() -> void:
	if GameState.changed.is_connected(refresh):
		GameState.changed.disconnect(refresh)
	var quests: Node = get_node_or_null(^"/root/Quests")
	if quests != null and quests.is_connected(&"changed", refresh):
		quests.disconnect(&"changed", refresh)
	_set_rim(false)
	if is_instance_valid(_drawer):
		_drawer.queue_free()
	if is_instance_valid(_label):
		_label.queue_free()
	_drawer = null
	_label = null
	_senses = null


## Re-checks the conditions now.
func refresh() -> void:
	_allowed = ConditionEvaluator.all_met(all_conditions(), GameState.world_view())


## The conditions it shows under: `conditions` plus any a kind adds (SensesLead's lead).
func all_conditions() -> Array[ConditionData]:
	return conditions


## Whether its conditions held at the last check.
func is_allowed() -> bool:
	return _allowed


## Whether it is on screen now.
func is_shown() -> bool:
	return is_instance_valid(_drawer) and _drawer.visible


## Whether the sensed line is on screen now.
func is_line_shown() -> bool:
	return is_instance_valid(_label) and _label.visible


## Whether Adrian has sensed it: this visit, or recorded in `sensed_flag`.
func is_sensed() -> bool:
	return _sensed or (sensed_flag != &"" and GameState.has_flag(sensed_flag))


## Whether Senses, the tree, the conditions and Adrian's distance all let it show now.
func should_show() -> bool:
	if not _allowed or not is_visible_in_tree():
		return false
	return radius <= 0.0 or _player_distance() <= radius


## The mark's pixels in this node's space: [Rect2 (whole pixels), Color] pairs, at `time` seconds (tests).
func marks(time: float = 0.0) -> Array[Array]:
	return _marks(time)


func _process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(_senses):
		_senses = EnhancedSenses.find(get_tree())
	var strength: float = _senses.get_strength() if _senses != null else 0.0
	var shown: bool = strength > SensesRim.VISIBLE_STRENGTH and should_show()
	if shown and not is_instance_valid(_drawer):
		_drawer = Node2D.new()
		_drawer.name = "%sMarks" % name
		_drawer.draw.connect(_draw_marks)
		_senses.get_rim_layer().add_child(_drawer)
	_set_rim(shown)
	if is_instance_valid(_drawer):
		_drawer.visible = shown
		if shown:
			_drawer.global_transform = get_global_transform()
			_drawer.modulate = Color(1.0, 1.0, 1.0, strength)
			_drawer.queue_redraw()
	_update_line(shown, strength)
	if shown and not is_sensed() and _player_distance() <= sense_radius:
		mark_sensed()


## Records it as sensed now: `sensed` and, once, `sensed_consequence`.
func mark_sensed() -> void:
	if is_sensed():
		return
	_sensed = true
	if sensed_consequence != &"":
		GameState.apply_consequence(sensed_consequence, SOURCE)
	sensed.emit()


# --- What a kind provides ---------------------------------------------------------------------------------

## The kind's own pixels at `time`: [Rect2, Color] pairs in this node's space.
func _marks(_time_now: float) -> Array[Array]:
	return []


## The SensesRim kind the parent's sprites are rimmed in while it shows; -1: no rim.
func _rim_kind() -> int:
	return -1


# --- Drawing ----------------------------------------------------------------------------------------------

func _draw_marks() -> void:
	var covering: Array[Rect2] = _senses.character_rects() if is_instance_valid(_senses) else [] as Array[Rect2]
	var to_world: Transform2D = get_global_transform()
	for mark: Array in _marks(_time):
		var rect: Rect2 = mark[0]
		var centre: Vector2 = to_world * rect.get_center()
		if covering.any(func(body: Rect2) -> bool: return body.has_point(centre)):
			continue
		_drawer.draw_rect(rect, mark[1] as Color)


func _set_rim(on: bool) -> void:
	var kind: int = _rim_kind()
	if kind < 0 or not is_instance_valid(_senses):
		_rimmed = false
		return
	if on == _rimmed:
		return
	_rimmed = on
	if on:
		_senses.add_highlight(self, _parent_visuals(), false, true, kind as SensesRim.Kind)
	else:
		_senses.remove_highlight(self)


## Whether the parent's sprites carry this mark's rim now.
func is_rimmed() -> bool:
	return _rimmed


## The parent's Props and Sprite2Ds (the parent included), as SensesHighlight reads them.
func _parent_visuals() -> Array[CanvasItem]:
	var found: Array[CanvasItem] = []
	var parent := get_parent()
	if parent == null:
		return found
	var nodes: Array[Node] = [parent]
	nodes.append_array(parent.find_children("*", "", true, false))
	for node: Node in nodes:
		if node != self and (node is Prop or node is Sprite2D) and not is_ancestor_of(node):
			found.append(node as CanvasItem)
	return found


func _update_line(shown: bool, strength: float) -> void:
	var on: bool = shown and not senses_line.strip_edges().is_empty() and _player_distance() <= line_radius
	if on and not is_instance_valid(_label):
		_label = SensesNote.make_label(senses_line, "%sLine" % name)
		_senses.get_rim_layer().add_child(_label)
	if not is_instance_valid(_label):
		return
	_label.visible = on
	if on:
		var at: Vector2 = global_position + Vector2(0.0, -LINE_LIFT) - _label.size / 2.0
		_label.position = Vector2(floorf(at.x + 0.5), floorf(at.y + 0.5))
		_label.modulate = Color(1.0, 1.0, 1.0, strength)


func _player_distance() -> float:
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node2D if is_inside_tree() else null
	return player.global_position.distance_to(global_position) if player != null else INF


func _connect() -> void:
	if not GameState.changed.is_connected(refresh):
		GameState.changed.connect(refresh)
	var quests: Node = get_node_or_null(^"/root/Quests")
	if quests != null and quests.has_signal(&"changed") and not quests.is_connected(&"changed", refresh):
		quests.connect(&"changed", refresh)


## A whole pixel at `at` (floor(v + 0.5), TDD §2.2).
static func px(at: Vector2) -> Vector2:
	return Vector2(floorf(at.x + 0.5), floorf(at.y + 0.5))

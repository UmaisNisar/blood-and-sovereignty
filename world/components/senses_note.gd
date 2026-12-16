class_name SensesNote
extends Node
## A short line Adrian's senses add about an important character or object (M14 plan E12, agent B3): "Fear on
## his breath." It shows above its parent only while Enhanced Senses is on, Adrian's feet are within `radius`
## of the parent, the parent is visible, and every one of `conditions` holds. Agent C writes the lines; the
## world builder places the nodes.
##
## **Disclosure (Q-51, CLAUDE.md):** a note never tells Adrian what he hasn't learned. Gate anything that
## depends on a discovery with `conditions` (the closed list, ConditionData; read through GameState's world view,
## re-checked when GameState or Quests changes, like PresenceCondition). The lint
## (`tests/m14/senses_note_lint_test.gd`) checks every note in the locations: a line, no digit, at most
## MAX_CHARACTERS, valid conditions.
##
## Several notes on one parent: the first whose conditions hold is the one shown (author them in order, the
## most specific first). The label sits on the Senses rim layer (above the dimmed world, below the UI) in Bone 2,
## the dialogue's text colour, fading with Senses; without an EnhancedSenses node nothing is drawn.

const PLAYER_GROUP := &"player"
const MAX_CHARACTERS := 48
const COLOUR := Color("#E8DCC4")
const OUTLINE := Color("#0B0E1A")

## The line (translated when shown). Short, no digits.
@export_multiline var senses_note: String = ""
## All must hold for it to show. Empty: always (while Senses is on and Adrian is close).
@export var conditions: Array[ConditionData] = []
## px from the parent's origin (its feet) within which Adrian hears it.
@export_range(8.0, 160.0, 1.0) var radius: float = 40.0
## Where the line's centre sits, from the parent's origin.
@export var offset: Vector2 = Vector2(0.0, -40.0)

var _senses: EnhancedSenses = null
var _label: Label = null
var _allowed: bool = false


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
	if Quests.changed.is_connected(refresh):
		Quests.changed.disconnect(refresh)
	if is_instance_valid(_label):
		_label.queue_free()
	_label = null


## Re-checks the conditions now.
func refresh() -> void:
	_allowed = ConditionEvaluator.all_met(conditions, GameState.world_view())


## Whether its conditions hold now (the last check).
func is_allowed() -> bool:
	return _allowed


## Whether the line is on screen now.
func is_shown() -> bool:
	return is_instance_valid(_label) and _label.visible


func _process(_delta: float) -> void:
	if not is_instance_valid(_senses):
		_senses = EnhancedSenses.find(get_tree())
	var strength: float = _senses.get_strength() if _senses != null else 0.0
	var shown: bool = strength > SensesRim.VISIBLE_STRENGTH and _should_show()
	if shown and not is_instance_valid(_label):
		_label = _make_label()
		_senses.get_rim_layer().add_child(_label)
	if not is_instance_valid(_label):
		return
	_label.visible = shown
	if shown:
		var at: Vector2 = (get_parent() as Node2D).global_position + offset - _label.size / 2.0
		_label.position = Vector2(floorf(at.x + 0.5), floorf(at.y + 0.5))
		_label.modulate = Color(1.0, 1.0, 1.0, strength)


func _should_show() -> bool:
	var parent := get_parent() as Node2D
	if not _allowed or senses_note.strip_edges().is_empty() or parent == null or not parent.is_visible_in_tree():
		return false
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node2D
	if player == null or player.global_position.distance_to(parent.global_position) > radius:
		return false
	for sibling: Node in parent.get_children():
		if sibling == self:
			break
		if sibling is SensesNote and (sibling as SensesNote).is_allowed():
			return false
	return true


func _make_label() -> Label:
	return make_label(senses_note, "%sNote" % get_parent().name)


## A sensed line's label (M14 §4G F1: shared with the investigation marks, SensesMark): Bone 2 with a Night 1
## outline, centred, ignoring the mouse; `text` is translated.
static func make_label(text: String, node_name: String) -> Label:
	var label := Label.new()
	label.name = node_name
	PixelUi.style_label(label, COLOUR)
	label.add_theme_color_override(&"font_outline_color", OUTLINE)
	label.add_theme_constant_override(&"outline_size", 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = String(TranslationServer.translate(text))
	label.reset_size()
	return label


func _connect() -> void:
	if not GameState.changed.is_connected(refresh):
		GameState.changed.connect(refresh)
	if not Quests.changed.is_connected(refresh):
		Quests.changed.connect(refresh)

class_name Interactor
extends Area2D
## The player's reach (M4 plan D8, §6). A child of the player, named "Interactor", sitting at the feet.
## It watches the `interact` layer, picks one target with `InteractionTargeting`, keeps
## `EventBus.interaction_prompt_changed` up to date, and uses the target when `interact` is pressed.
## It also owns the inspect block: `inspect_requested` blocks the player's input until `inspect_closed`;
## and the dialogue block (M5 plan D9): `dialogue_started` blocks it until `dialogue_ended`; and the menu
## blocks (M6 plan D7): `menu_opened(id)` blocks it with `&"menu_<id>"` until `menu_closed(id)`. Each block
## has its own reason, so none can release another, a different menu's or a transition's.
##
## Range is decided by `InteractionTargeting` on each Interactable's origin, so an Interactable's origin
## must sit at its point of use (a door's threshold, the front of a desk) and its shape must cover it.
##
## M14 (plan F8): the prompt shows, and `interact` acts, only while Adrian is free to act (`can_act()`: no input
## block, and idle or walking). Mid-swing, mid-veil, while feeding or hurt the prompt is hidden and the key does
## nothing, so a prompt never promises an action the press wouldn't do (M13: it stayed up during a feed, and E opened
## a conversation in the middle of one). And only what can be seen is a target: an Interactable in a hidden subtree
## never gets a prompt (the interaction lint, tests/m14/world_interaction_lint_test.gd, keeps the content clean too).

signal target_changed(target: Interactable)

## The input-block reason held while an inspect notice is open (M4 plan §6, shared facts).
const INSPECT_BLOCK := &"inspect"
## The input-block reason held while a conversation is open (M5 plan §4, shared facts).
const DIALOGUE_BLOCK := &"dialogue"
## Each open menu holds `MENU_BLOCK_PREFIX + menu_id` (M6 plan §4, shared facts): `&"menu_pause"`.
const MENU_BLOCK_PREFIX := "menu_"
const INTERACT_ACTION := &"interact"

## The current target, or null.
var target: Interactable = null

## Reach in pixels from the feet to an Interactable's origin. The collision circle is built with this radius.
@export var reach: float = InteractionTargeting.DEFAULT_REACH

var _player: Player
## The verb last sent on the bus, so the prompt is only re-sent when it changes.
var _sent_verb: String = ""


func _ready() -> void:
	_player = get_parent() as Player
	if _player == null:
		push_error("Interactor must be a child of a Player.")
		set_physics_process(false)
		set_process_unhandled_input(false)
		return
	collision_layer = 0
	collision_mask = Interactable.INTERACT_LAYER_BIT
	monitoring = true
	monitorable = false
	_build_shape()
	EventBus.inspect_requested.connect(_on_inspect_requested)
	EventBus.inspect_closed.connect(_on_inspect_closed)
	EventBus.dialogue_started.connect(_on_dialogue_started)
	EventBus.dialogue_ended.connect(_on_dialogue_ended)
	EventBus.menu_opened.connect(_on_menu_opened)
	EventBus.menu_closed.connect(_on_menu_closed)


func _exit_tree() -> void:
	# Leaving the tree (a location swap reparents the player) must not leave a stale prompt on screen.
	if target != null:
		target = null
		target_changed.emit(null)
	_send_verb("")


func _physics_process(_delta: float) -> void:
	refresh_target()


func _unhandled_input(event: InputEvent) -> void:
	if not InputMap.has_action(INTERACT_ACTION):
		return
	if event.is_echo() or not event.is_action_pressed(INTERACT_ACTION):
		return
	if try_interact():
		# The press is spent: whatever it opened (an inspect notice) must not also see it.
		get_viewport().set_input_as_handled()


## Re-picks the target and updates the prompt. Runs every physics frame; public so tests and callers that
## just moved the player can refresh at once.
func refresh_target() -> void:
	var usable: Array[Interactable] = []
	var positions := PackedVector2Array()
	for area: Area2D in get_overlapping_areas():
		var interactable := area as Interactable
		if interactable != null and interactable.can_interact() and interactable.is_visible_in_tree():
			usable.append(interactable)
			positions.append(interactable.global_position)
	var index: int = InteractionTargeting.pick(global_position, _player.facing, positions, reach)
	var new_target: Interactable = usable[index] if index >= 0 else null
	if new_target != target or (target != null and not is_instance_valid(target)):
		target = new_target
		target_changed.emit(target)
	_send_verb(target.verb if target != null and can_act() else "")


## True while the player could use a target now: no input block, and idle or walking (Player.FREE_STATES).
func can_act() -> bool:
	return _player.is_input_enabled() and _player.get_state() in Player.FREE_STATES


## Uses the current target if the player is free to act (`can_act`). Returns true when something was used.
func try_interact() -> bool:
	if target == null or not is_instance_valid(target) or not can_act():
		return false
	if not target.can_interact():
		return false
	target.interact(_player)
	return true


func _build_shape() -> void:
	for child: Node in get_children():
		if child is CollisionShape2D:
			return
	var circle := CircleShape2D.new()
	circle.radius = reach
	var shape := CollisionShape2D.new()
	shape.name = "ReachShape"
	shape.shape = circle
	add_child(shape)


func _send_verb(verb: String) -> void:
	if verb == _sent_verb:
		return
	_sent_verb = verb
	EventBus.interaction_prompt_changed.emit(verb)


func _on_inspect_requested(_lines: PackedStringArray) -> void:
	_player.block_input(INSPECT_BLOCK)
	_send_verb("")


func _on_inspect_closed() -> void:
	_player.unblock_input(INSPECT_BLOCK)


func _on_dialogue_started(_character_id: StringName) -> void:
	_player.block_input(DIALOGUE_BLOCK)
	_send_verb("")


func _on_dialogue_ended(_character_id: StringName) -> void:
	_player.unblock_input(DIALOGUE_BLOCK)


## The input-block reason a menu holds while open.
static func menu_block(menu_id: StringName) -> StringName:
	return StringName(MENU_BLOCK_PREFIX + String(menu_id))


func _on_menu_opened(menu_id: StringName) -> void:
	_player.block_input(menu_block(menu_id))
	_send_verb("")


func _on_menu_closed(menu_id: StringName) -> void:
	_player.unblock_input(menu_block(menu_id))

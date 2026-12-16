class_name SensesReveal
extends SensesHighlight
## A clue that exists only while Enhanced Senses is on (M7 plan D6). While Senses is off its parent is hidden
## and every Interactable in it (the parent included) is disabled; while Senses is on they are shown and
## enabled, and the parent's sprites get the crimson rim (SensesHighlight). It follows
## `EventBus.senses_changed`, so it needs no EnhancedSenses node to work.
##
## Like PresenceCondition, it leaves collision layers alone: a disabled Interactable is skipped by the player's
## Interactor, and zeroing an area's layer in the frame the Interactor enters the tree loses it for good (M5,
## TDD §4.3). A Senses-only clue therefore has no solid body of its own: it would block the player unseen.
##
## With a PresenceCondition (TDD §9): the parent is present only when both allow it. The rule:
## - SensesReveal owns the final state of `visible` (the parent) and `enabled` (its Interactables):
##   shown = Senses on AND every PresenceCondition on the parent or any ancestor is present.
## - PresenceCondition still hides and restores as it always does; whenever story or quest state changes
##   SensesReveal re-applies its rule after it, so a PresenceCondition restoring the values it saved can never
##   show a clue that Senses hasn't revealed. It re-applies at once (correct when it comes after the
##   PresenceCondition in the tree, as it should) and again at the end of the frame (whatever the order).
## - Collision of non-Interactable bodies is PresenceCondition's alone.
##
## **Hidden entrances and mechanisms (M14 plan E12, agent B3):** with `stays_found`, once Adrian has sensed it
## (Senses on and his feet within `find_radius` of the parent) it stays shown and usable with Senses off: a
## latch, a hidden door or a mechanism found once is known. `found_flag` makes that last (a registered story
## flag, read on every check, so it survives saves); `found_consequence` (`csq_…`, which should set that flag) is
## applied once, when it is found. Without a flag, "found" lasts until the location is left. Without
## `stays_found` it is exactly the M7 clue.
##
## **Reach (M14 §4G F1, QA S4; owner brief §4 "do not reveal … locations Adrian has not discovered"):** with Senses on
## it appears only while Adrian is within its reach (SensesHighlight's `reach`, else EnhancedSenses' `clue_reach`, 128 px;
## REACH_SLACK more before it hides again), and its rim likewise. Found (`stays_found`), it shows wherever he is.

const PLAYER_GROUP := &"player"
const SOURCE := &"senses_reveal"
## §4G F1 (QA S4): the reach without an EnhancedSenses node, and the slack before a revealed clue hides again.
const DEFAULT_REACH := 128.0
const REACH_SLACK := 12.0

## Once sensed, it stays shown and usable with Senses off (M14).
@export var stays_found: bool = false
## px from the parent within which Adrian, with Senses on, finds it.
@export_range(0.0, 256.0, 1.0) var find_radius: float = 48.0
## A story flag that records it as found (registered, `flag_…`); empty: found only until the location is left.
@export var found_flag: StringName = &""
## The consequence applied once when it is found (`csq_…`, setting `found_flag`); empty: none.
@export var found_consequence: StringName = &""

var _active: bool = false
var _revealed: bool = false
var _found: bool = false
## §4G F1: Adrian is near enough to sense it (is_near), as of the last check.
var _near: bool = true


func _exit_tree() -> void:
	super._exit_tree()
	for connection: Array in _connections():
		var sent: Signal = connection[0]
		if sent.is_connected(connection[1]):
			sent.disconnect(connection[1])


## Whether Adrian has found it (`stays_found`): this visit, or recorded in `found_flag`.
func is_found() -> bool:
	return _found or (found_flag != &"" and GameState.has_flag(found_flag))


## Whether the parent is shown and its Interactables enabled now.
func is_revealed() -> bool:
	return _revealed


## Applies the rule to the parent now.
func apply() -> void:
	var parent := get_parent()
	if parent == null or not is_inside_tree():
		return
	var shown: bool = ((_active and _near) or (stays_found and is_found())) and _presence_allows(parent)
	_revealed = shown
	if parent is CanvasItem:
		(parent as CanvasItem).visible = shown
	var nodes: Array[Node] = [parent]
	nodes.append_array(parent.find_children("*", "", true, false))
	for node: Node in nodes:
		if node is Interactable:
			(node as Interactable).enabled = shown


func _enter_tree() -> void:
	super._enter_tree()
	if is_node_ready():
		_connect()
		_on_state_changed()


func _on_parent_ready() -> void:
	super._on_parent_ready()
	var senses := EnhancedSenses.find(get_tree())
	_active = senses != null and senses.is_active()
	_connect()
	_on_state_changed()
	_near = is_near()
	apply()


func _process(_delta: float) -> void:
	var near: bool = is_near()
	if near != _near:
		_near = near
		apply()
	if not stays_found or not _active or is_found():
		return
	var parent := get_parent() as Node2D
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node2D
	if parent == null or player == null or not _presence_allows(parent):
		return
	if parent.global_position.distance_to(player.global_position) <= find_radius:
		mark_found()


## M14 §4G F1 (QA S4): whether Adrian is near enough to sense it: within its reach (`reach`, else EnhancedSenses'
## `clue_reach`), and once in, until he is REACH_SLACK px past it (no flicker at the edge). No limit with no Adrian in
## the tree or a reach of 0.
func is_near() -> bool:
	var parent := get_parent() as Node2D
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node2D if is_inside_tree() else null
	if parent == null or player == null:
		return true
	var senses := EnhancedSenses.find(get_tree())
	var limit: float = senses.reach_of(self) if senses != null else (reach if reach >= 0.0 else DEFAULT_REACH)
	if limit <= 0.0:
		return true
	return reach_distance(player.global_position) <= limit + (REACH_SLACK if _near else 0.0)


## px from `feet` (global) to the nearest thing it shows: its Props and Sprite2Ds (a container parent sits at the
## location's origin, QA S4 follow-up), else the parent's own position.
func reach_distance(feet: Vector2) -> float:
	var best: float = INF
	for visual: CanvasItem in visuals():
		if visual is Node2D:
			best = minf(best, (visual as Node2D).global_position.distance_to(feet))
	var parent := get_parent() as Node2D
	if best == INF and parent != null:
		best = parent.global_position.distance_to(feet)
	return best


## Records it as found now (Adrian sensed it): applies `found_consequence` once and re-applies the rule.
func mark_found() -> void:
	if is_found():
		return
	_found = true
	if found_consequence != &"":
		GameState.apply_consequence(found_consequence, SOURCE)
	apply()


func _on_senses_changed(active: bool) -> void:
	_active = active
	apply()


func _on_state_changed() -> void:
	apply()
	apply.call_deferred()


func _connect() -> void:
	for connection: Array in _connections():
		var sent: Signal = connection[0]
		if not sent.is_connected(connection[1]):
			sent.connect(connection[1])


func _connections() -> Array[Array]:
	var list: Array[Array] = [[EventBus.senses_changed, _on_senses_changed],
			[GameState.changed, _on_state_changed]]
	var quests: Node = get_node_or_null(^"/root/Quests")
	if quests != null and quests.has_signal(&"changed"):
		list.append([Signal(quests, &"changed"), _on_state_changed])
	return list


## False when a PresenceCondition on the parent or any ancestor has the subtree absent.
func _presence_allows(parent: Node) -> bool:
	var node: Node = parent
	while node != null:
		for child: Node in node.get_children():
			if child is PresenceCondition and not (child as PresenceCondition).is_present():
				return false
		node = node.get_parent()
	return true

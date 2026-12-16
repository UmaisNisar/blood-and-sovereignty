class_name PresenceCondition
extends Node
## Shows or removes its parent according to story state (TDD §9): one location scene serves every
## chapter. Re-checks when GameState or Quests changes, so a character can appear while the player watches;
## since M10 also when the Roster changes (a recruit's state or band), when the `Roster` autoload exists.
##
## Absent means the parent is hidden, every other CollisionObject2D in it (the parent included) has its
## collision layer and mask set to 0, so nothing bumps into it, and every Interactable in it is disabled
## (`enabled`), so the player's Interactor drops it as a target and can't use it. Present again restores
## the values each one had when it went absent. The parent is hidden rather than freed, so it can come
## back live.
##
## Interactables keep their collision layer on purpose (found in M5, Godot 4.7.2): an area zeroed in the
## same frame the player's Interactor enters the tree (a location swap) was never reported to it again
## once its layer came back, so an NPC that appeared later could not be talked to. `enabled` alone hides
## it from the Interactor, which skips disabled targets.
##
## The first check waits until the parent is ready: a parent's own `_ready` runs after its children's and
## may still set collision up (a Prop adds its footprint body there), which must not escape an absence.
##
## **On foot (M14 addendum 4, H1; owner: "Hanne vanished when the talk ended"):** for an Npc parent with a
## `leave_path`, a change to absent *while the location is live* is walked, never a vanish:
## - its hook is disabled and its body stops being solid at once (`is_present()` is already false: the story has
##   moved on), it waits until no conversation is open, walks `leave_path` to `exit_door`, which opens
##   (Door.open_for_npc, or a bare door prop through Door.set_open), fades out in the doorway over `doorway_seconds`,
##   is absent, and the door closes behind it;
## - with an `arrive_path`, a change to present while live is the same in reverse: in at the open door, a fade in,
##   the door closes, a walk to the path's end; it can be talked to once it stands there.
## The first check (a load, a location entered with the story already moved on) stays instant, as before. A change
## back while a walk plays (the debug menu) settles at once. Paths are in the parent's parent's space (Sorted, at the
## location's origin, so location coordinates). StoryExit (a subclass) keeps its own staging and ignores these.

enum Stage { NONE, WAITING, LEAVING, DOORWAY_OUT, CLOSING, DOORWAY_IN, ARRIVING }

## All must hold for the parent to be present. Empty: always present.
@export var conditions: Array[ConditionData] = []
## H1: the walk to the exit when the parent goes absent during the visit (empty: absent at once, as before).
@export var leave_path: PackedVector2Array
## H1: the walk in from the exit when the parent comes present during the visit; its last point is where it stands.
@export var arrive_path: PackedVector2Array
## H1: the door at the path's exit end: a Door (opened through its `visual`) or a door prop. Empty: none.
@export var exit_door: NodePath
## H1: seconds in the open doorway (the fade), and before the door closes behind.
@export var doorway_seconds: float = 0.5

## What the parent subtree currently shows: false only while the conditions fail.
var _present: bool = true
## The values changed on going absent, to restore on coming back: node -> {property: value}.
var _saved: Dictionary[Node, Dictionary] = {}
## True once the first check ran: later changes happen in play (on foot, when there is a path).
var _first_done: bool = false
var _stage: Stage = Stage.NONE
var _stage_left: float = 0.0
var _open_talks: int = 0
## The parent's body layers held while it walks (x: layer, y: mask).
var _walk_layers: Vector2i = Vector2i.ZERO
## Where the parent stood before walking out: it is put back there once out of sight (an instant return).
var _home: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_process(false)
	var parent := get_parent()
	if parent == null:
		return
	if not parent.is_node_ready():
		await parent.ready
	_connect()
	refresh()


func _enter_tree() -> void:
	# Re-entering the tree (a reparent) doesn't run `_ready` again: reconnect and catch up here.
	if is_node_ready():
		_connect()
		refresh()


func _exit_tree() -> void:
	if GameState.changed.is_connected(refresh):
		GameState.changed.disconnect(refresh)
	if Quests.changed.is_connected(refresh):
		Quests.changed.disconnect(refresh)
	var roster := _roster()
	if roster != null and roster.is_connected(&"changed", refresh):
		roster.disconnect(&"changed", refresh)
	if EventBus.dialogue_started.is_connected(_on_talk_opened):
		EventBus.dialogue_started.disconnect(_on_talk_opened)
		EventBus.dialogue_ended.disconnect(_on_talk_closed)


## Whether the parent is present: the result of the last check (true before the first).
func is_present() -> bool:
	return _present


## True while a walk out or in plays (H1).
func is_staging() -> bool:
	return _stage != Stage.NONE


## Re-checks now and applies the result to the parent.
func refresh() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var present: bool = ConditionEvaluator.all_met(conditions, GameState.world_view())
	var live: bool = _first_done
	_first_done = true
	if present == _present:
		return
	_present = present
	if _stage != Stage.NONE:
		_settle()  # changed back mid-walk: as the story now says, at once
		return
	var npc := parent as Npc
	if live and npc != null and present and not arrive_path.is_empty():
		_restore()
		_arrive(npc)
	elif live and npc != null and not present and npc.visible and not leave_path.is_empty():
		_begin_leaving(npc)
	elif present:
		_restore()
	else:
		_hide(parent)


func _process(delta: float) -> void:
	var npc := get_parent() as Npc
	if npc == null:
		_settle()
		return
	match _stage:
		Stage.WAITING:
			if _open_talks == 0:
				_stage = Stage.LEAVING
				npc.walk_route(leave_path)
		Stage.LEAVING:
			if not npc.is_on_route():
				_open_door(true)
				_stage = Stage.DOORWAY_OUT
				_stage_left = doorway_seconds
		Stage.DOORWAY_OUT:
			_stage_left -= delta
			npc.modulate.a = clampf(_stage_left / maxf(doorway_seconds, 0.001), 0.0, 1.0)
			if _stage_left <= 0.0:
				_gone(npc)
				_stage = Stage.CLOSING
				_stage_left = doorway_seconds * 0.5
		Stage.CLOSING:
			_stage_left -= delta
			if _stage_left <= 0.0:
				_open_door(false)
				_stage = Stage.NONE
				set_process(false)
		Stage.DOORWAY_IN:
			_stage_left -= delta
			npc.modulate.a = 1.0 - clampf(_stage_left / maxf(doorway_seconds, 0.001), 0.0, 1.0)
			if _stage_left <= 0.0:
				npc.modulate.a = 1.0
				_open_door(false)
				npc.walk_route(arrive_path.slice(1))
				_stage = Stage.ARRIVING
		Stage.ARRIVING:
			if not npc.is_on_route():
				_settle()


func _begin_leaving(npc: Npc) -> void:
	_home = npc.position
	_set_walking_body(npc, true)
	_enable_interactables(npc, false)
	_stage = Stage.WAITING
	set_process(true)


func _arrive(npc: Npc) -> void:
	_set_walking_body(npc, true)
	_enable_interactables(npc, false)
	npc.position = arrive_path[0]
	npc.modulate.a = 0.0
	_open_door(true)
	_stage = Stage.DOORWAY_IN
	_stage_left = doorway_seconds
	set_process(true)


## Out of sight through the door: absent with the values it had before the walk (for a later restore).
func _gone(npc: Npc) -> void:
	npc.modulate.a = 1.0
	npc.position = _home
	_set_walking_body(npc, false)
	_enable_interactables(npc, true)
	_hide(npc)


## Ends a walk at once, as the story now stands (a change back mid-walk, the end of an arrival).
func _settle() -> void:
	var npc := get_parent() as Npc
	var was: Stage = _stage
	_stage = Stage.NONE
	set_process(false)
	if was in [Stage.DOORWAY_OUT, Stage.CLOSING, Stage.DOORWAY_IN]:
		_open_door(false)
	if npc == null:
		return
	npc.stop_route()
	npc.modulate.a = 1.0
	if was in [Stage.WAITING, Stage.LEAVING, Stage.DOORWAY_OUT, Stage.DOORWAY_IN, Stage.ARRIVING]:
		_set_walking_body(npc, false)
		_enable_interactables(npc, true)
	if _present:
		_restore()
	elif npc.visible:
		_hide(npc)


func _set_walking_body(npc: Npc, walking: bool) -> void:
	if walking:
		_walk_layers = Vector2i(npc.collision_layer, npc.collision_mask)
		npc.collision_layer = 0
		npc.collision_mask = 0
	elif npc.collision_layer == 0 and npc.collision_mask == 0:
		npc.collision_layer = _walk_layers.x
		npc.collision_mask = _walk_layers.y


static func _enable_interactables(node: Node, on: bool) -> void:
	for each: Node in node.find_children("*", "Interactable", true, false):
		(each as Interactable).enabled = on


func _open_door(open: bool) -> void:
	var door: Node = get_node_or_null(exit_door) if not exit_door.is_empty() else null
	if door is Door:
		if open:
			(door as Door).open_for_npc()
		else:
			(door as Door).close_for_npc()
	elif door is Node2D:
		Door.set_open(door as Node2D, open)


func _connect() -> void:
	if not GameState.changed.is_connected(refresh):
		GameState.changed.connect(refresh)
	if not Quests.changed.is_connected(refresh):
		Quests.changed.connect(refresh)
	var roster := _roster()
	if roster != null and not roster.is_connected(&"changed", refresh):
		roster.connect(&"changed", refresh)
	if (leave_path.size() > 0 or arrive_path.size() > 0) \
			and not EventBus.dialogue_started.is_connected(_on_talk_opened):
		_open_talks = 0
		EventBus.dialogue_started.connect(_on_talk_opened)
		EventBus.dialogue_ended.connect(_on_talk_closed)


## The `Roster` autoload (M10), or null when it doesn't exist (some unit tests) or has no `changed` signal.
## Looked up by path: it has no class_name.
func _roster() -> Node:
	var roster: Node = get_node_or_null(WorldView.ROSTER_PATH) if is_inside_tree() else null
	return roster if roster != null and roster.has_signal(&"changed") else null


func _hide(parent: Node) -> void:
	_saved.clear()
	var nodes: Array[Node] = [parent]
	nodes.append_array(parent.find_children("*", "", true, false))
	for node: Node in nodes:
		if node == self:
			continue
		var saved: Dictionary = {}
		if node == parent and node is CanvasItem:
			saved[&"visible"] = (node as CanvasItem).visible
			(node as CanvasItem).visible = false
		if node is CollisionObject2D and not node is Interactable:
			var body := node as CollisionObject2D
			saved[&"collision_layer"] = body.collision_layer
			saved[&"collision_mask"] = body.collision_mask
			body.collision_layer = 0
			body.collision_mask = 0
		if node is Interactable:
			saved[&"enabled"] = (node as Interactable).enabled
			(node as Interactable).enabled = false
		if not saved.is_empty():
			_saved[node] = saved


func _restore() -> void:
	for key: Variant in _saved.keys():
		if not is_instance_valid(key):
			continue  # freed while absent
		var node := key as Node
		var saved: Dictionary = _saved[node]
		for property: StringName in saved:
			node.set(property, saved[property])
	_saved.clear()


func _on_talk_opened(_character_id: StringName) -> void:
	_open_talks += 1


func _on_talk_closed(_character_id: StringName) -> void:
	_open_talks = maxi(0, _open_talks - 1)

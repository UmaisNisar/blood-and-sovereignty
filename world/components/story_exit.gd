class_name StoryExit
extends PresenceCondition
## M14 (plan E6, R10): a character leaves when the story moves them, on screen, never by a silent vanish. A
## PresenceCondition (its `conditions` say when the parent is present, normally "NOT FLAG <flag>") that stages the
## change when it happens in play:
## - **On arrival** (the first check, a load or a location entered with the story already moved on) it acts at once,
##   exactly like a PresenceCondition: the parent absent, the `reveal` nodes shown, the `conceal` nodes hidden.
## - **In play** (the conditions stop holding while the location is live, normally through a consequence inside a
##   conversation, whose box is still open): it waits until no conversation is open, then plays `mode`:
##   - WALK: the parent (an Npc) walks along `walk_path` (location coordinates) with its walk animation, its hook
##     disabled and its body not solid from the first step, fades out at the last point (the stair, the door) over
##     `vanish_seconds`, and only then is absent.
##   - FADE: input is held and the screen fades to Night 1; behind the black the parent goes absent, `conceal` hides and
##     `reveal` shows; the screen fades back, input returns, then `after_dialogue` (if set) opens at `after_title`, as
##     an NpcHook would (`after_character` is the speaker it is recorded against).
##   Until it has played, `is_present()` stays true (the scene still shows the character).
##   M14 (F8, QA B3): WALK also moves a plain figure (an AnimatedSprite2D, the hold's captives), playing its
##   `walk_<down|up|right>` animation (left mirrors right), and `start_delay` holds the first step back, so a group
##   leaves one at a time.
## The `reveal` and `conceal` nodes take no PresenceCondition of their own: their state for this change is owned
## here (hidden, or shown, with their Interactables disabled or enabled and their bodies' collision restored).
## Coming back present (a debug change) undoes everything at once.
##
## Robustness (M14 review): the animation runs on frames, not tweens, so nothing can kill it half-way; it stops when
## the node leaves the tree. M14 (F8): it waits on this node's own `_frame_passed` (sent from `_process`, so it holds
## while the game is paused), never on the SceneTree's or the EventBus's signals: a location freed mid-walk (Adrian
## takes the hatch while the captives are still walking out) drops the waiting animation instead of resuming it on a
## freed node ("Resumed function after await, but class instance is gone"). Leaving the tree sends it once more with a
## negative delta, which ends every waiting step at once. The input block a FADE holds is released however it ends: when the fade finishes, when
## this node leaves the tree (a load or a location change frees the location mid-fade), or when a transition starts.
## While the game is paused, the animation waits.

enum Mode { WALK, FADE }

## The input-block reason held while a FADE plays.
const BLOCK := &"story_exit"
## Night 1 (Art Bible §5), the colour of the fade, as ScreenFade's.
const NIGHT_1 := Color(11.0 / 255.0, 14.0 / 255.0, 26.0 / 255.0)
## Above the HUD, on the Transition layer (TDD §4.1).
const FADE_LAYER := 20

signal staged
## Sent every unpaused frame while an exit plays (`_process`), and once with -1.0 on leaving the tree.
signal _frame_passed(delta: float)

@export var mode: Mode = Mode.WALK
## WALK: the points walked through, in the location's coordinates.
@export var walk_path: PackedVector2Array = PackedVector2Array()
## WALK: pixels per second (Adrian walks at about 90).
@export var walk_speed: float = 42.0
## FADE: seconds to black, and back.
@export var fade_seconds: float = 0.6
## WALK: seconds to fade out at the end of the path.
@export var vanish_seconds: float = 0.5
## WALK: seconds after the conversation closes before the first step (the parent's prompt is gone already).
@export var start_delay: float = 0.0
## FADE: a conversation played once the screen is back (docs/quests/slice_world_hooks.md). Null: none.
@export var after_dialogue: Resource = null
@export var after_title: String = ""
@export var after_character: StringName = &"char_adrian"
## Nodes shown only once the parent has gone (the aftermath), and nodes that go with it (his chair).
@export var reveal: Array[NodePath] = []
@export var conceal: Array[NodePath] = []

## True from the first check on: later changes are live and get staged.
var _checked: bool = false
var _playing: bool = false
var _talking: int = 0
## node -> {property: value} saved when `reveal`/`conceal` changed them, to undo.
var _staged_saved: Dictionary[Node, Dictionary] = {}
## The player whose input a FADE is holding (BLOCK), until it is released.
var _blocked: Player = null
## True from leaving the tree until entering it again: nothing more is played.
var _leaving: bool = false


func _enter_tree() -> void:
	_leaving = false
	super._enter_tree()


func _exit_tree() -> void:
	_release()
	_leaving = true
	_frame_passed.emit(-1.0)  # ends a playing exit now, while this node still exists
	super._exit_tree()


func _ready() -> void:
	set_process(false)
	EventBus.dialogue_started.connect(_on_dialogue_started)
	EventBus.dialogue_ended.connect(_on_dialogue_ended)
	super()


func _process(delta: float) -> void:
	_frame_passed.emit(delta)


## True while the exit is playing.
func is_playing() -> bool:
	return _playing


func refresh() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var present: bool = ConditionEvaluator.all_met(conditions, GameState.world_view())
	var first: bool = not _checked
	_checked = true
	if first:
		_apply_stage(not present)
		if not present:
			_present = false
			_hide(parent)
		return
	if _playing or present == _present:
		return
	if present:
		_present = true
		_restore()
		_apply_stage(false)
		return
	_play.call_deferred()


func _play() -> void:
	if _playing or not is_inside_tree():
		return
	_playing = true
	set_process(true)
	while _talking > 0 and not _leaving:
		var waited: float = await _frame_passed
		if waited < 0.0:
			break
	if not _leaving:
		if mode == Mode.WALK:
			await _walk()
		else:
			await _fade()
	set_process(false)
	_playing = false


func _walk() -> void:
	var parent := get_parent() as Node2D
	_set_interactables(parent, false)
	var body := parent as CollisionObject2D
	var layers := Vector2i(body.collision_layer, body.collision_mask) if body != null else Vector2i.ZERO
	if body != null:
		body.collision_layer = 0
		body.collision_mask = 0
	if start_delay > 0.0 and not await _animate(start_delay, func(_t: float) -> void: pass):
		return
	var npc := parent as Npc
	var figure := parent as AnimatedSprite2D
	if npc != null:
		npc.walking = true
	for point: Vector2 in walk_path:
		var start: Vector2 = parent.position
		var target: Vector2 = _location_to_parent_space(point)
		var distance: float = start.distance_to(target)
		if distance <= 0.0:
			continue
		if npc != null:
			npc.start_facing = _cardinal(target - start)
		elif figure != null:
			_figure_walk(figure, _cardinal(target - start))
		if not await _animate(distance / maxf(walk_speed, 1.0),
				func(t: float) -> void: parent.position = start.lerp(target, t)):
			return
	if npc != null:
		npc.walking = false
	if not await _animate(vanish_seconds, func(t: float) -> void: parent.modulate.a = 1.0 - t):
		return
	if body != null:  # back as they were, for _hide to save (and a debug restore to bring back)
		body.collision_layer = layers.x
		body.collision_mask = layers.y
	parent.modulate.a = 1.0
	_go_absent()


func _fade() -> void:
	_blocked = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if _blocked != null:
		_blocked.block_input(BLOCK)
	if not SceneRouter.transition_started.is_connected(_release):
		SceneRouter.transition_started.connect(_release)
	var layer := CanvasLayer.new()
	layer.layer = FADE_LAYER
	var rect := ColorRect.new()
	rect.color = Color(NIGHT_1, 0.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	add_child(layer)
	if not await _animate(fade_seconds, func(t: float) -> void: rect.color.a = t):
		return
	_go_absent()
	if not await _animate(fade_seconds, func(t: float) -> void: rect.color.a = 1.0 - t):
		return
	layer.queue_free()
	_release()
	if after_dialogue != null:
		EventBus.npc_talk_requested.emit(after_character, after_dialogue, after_title)


## Calls `apply(t)` with t from 0 to 1 over `seconds` of unpaused frames. False if this node left the tree first.
func _animate(seconds: float, apply: Callable) -> bool:
	var elapsed: float = 0.0
	while elapsed < seconds:
		apply.call(clampf(elapsed / maxf(seconds, 0.001), 0.0, 1.0))
		var delta: float = await _frame_passed
		if delta < 0.0 or _leaving:
			return false
		elapsed += delta
	apply.call(1.0)
	return true


## Gives back the input a FADE holds (idempotent).
func _release() -> void:
	if SceneRouter.transition_started.is_connected(_release):
		SceneRouter.transition_started.disconnect(_release)
	if _blocked != null and is_instance_valid(_blocked):
		_blocked.unblock_input(BLOCK)
	_blocked = null


func _go_absent() -> void:
	_present = false
	_hide(get_parent())
	_apply_stage(true)
	staged.emit()


## `gone`: the reveal nodes shown and the conceal nodes hidden; otherwise the reverse.
func _apply_stage(gone: bool) -> void:
	for path: NodePath in reveal:
		_set_shown(get_node_or_null(path), gone)
	for path: NodePath in conceal:
		_set_shown(get_node_or_null(path), not gone)


func _set_shown(node: Node, shown: bool) -> void:
	if node == null:
		return
	if shown:
		var saved: Dictionary = _staged_saved.get(node, {})
		for key: Variant in saved:
			var each := key as Node
			if is_instance_valid(each):
				for property: StringName in saved[each]:
					each.set(property, saved[each][property])
		_staged_saved.erase(node)
		return
	if _staged_saved.has(node):
		return
	var saved: Dictionary = {}
	var nodes: Array[Node] = [node]
	nodes.append_array(node.find_children("*", "", true, false))
	for each: Node in nodes:
		var values: Dictionary = {}
		if each == node and each is CanvasItem:
			values[&"visible"] = (each as CanvasItem).visible
			(each as CanvasItem).visible = false
		if each is Interactable:
			values[&"enabled"] = (each as Interactable).enabled
			(each as Interactable).enabled = false
		elif each is CollisionObject2D:
			values[&"collision_layer"] = (each as CollisionObject2D).collision_layer
			values[&"collision_mask"] = (each as CollisionObject2D).collision_mask
			(each as CollisionObject2D).collision_layer = 0
			(each as CollisionObject2D).collision_mask = 0
		if not values.is_empty():
			saved[each] = values
	_staged_saved[node] = saved


static func _set_interactables(node: Node, on: bool) -> void:
	var nodes: Array[Node] = [node]
	nodes.append_array(node.find_children("*", "Interactable", true, false))
	for each: Node in nodes:
		if each is Interactable:
			(each as Interactable).enabled = on


## A point in the enclosing Location's coordinates, in the parent's parent's space (where `position` lives).
func _location_to_parent_space(point: Vector2) -> Vector2:
	var parent := get_parent() as Node2D
	var location: Node = parent.get_parent()
	while location != null and not location is Location:
		location = location.get_parent()
	if location == null or not location is Node2D:
		return point
	var global_point: Vector2 = (location as Node2D).to_global(point)
	return (parent.get_parent() as Node2D).to_local(global_point) if parent.get_parent() is Node2D else global_point


## A plain figure walks `facing` with its `walk_<row>` animation, when its frames have one (left mirrors right).
static func _figure_walk(figure: AnimatedSprite2D, facing: Vector2) -> void:
	var row: String = "down" if facing == Vector2.DOWN else ("up" if facing == Vector2.UP else "right")
	var animation := StringName("walk_" + row)
	figure.flip_h = facing == Vector2.LEFT
	if figure.sprite_frames != null and figure.sprite_frames.has_animation(animation):
		figure.play(animation)


static func _cardinal(direction: Vector2) -> Vector2:
	if absf(direction.x) >= absf(direction.y):
		return Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if direction.y > 0.0 else Vector2.UP


func _on_dialogue_started(_character_id: StringName) -> void:
	_talking += 1


func _on_dialogue_ended(_character_id: StringName) -> void:
	_talking = maxi(0, _talking - 1)

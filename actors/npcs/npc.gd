@tool
class_name Npc
extends CharacterBody2D
## A named NPC placed in a location (TDD §9). Talking to it opens `dialogue` through its NpcHook child.
## M5 draws a greybox figure in code (M5 plan D12). Origin at the feet, like the player.
##
## Built from `npc.tscn`: a body on layer 3 `npc` (mask 1 `world`) with a 10×6 px feet capsule like the
## player's, and an `NpcHook` child. An optional `PresenceCondition` child shows or hides it by story
## state. `@tool` only so the figure shows in the editor; nothing else runs there.
##
## The figure is a greybox stand-in, never art: no NPC art is approved, and CLAUDE.md forbids placeholder
## art files unless the owner asks. Whole-pixel rects in palette colours (Art Bible §3), 12×32 px like
## Adrian's body (Art Bible §5.1), drawn upwards from the feet.
##
## **Sprite frames (M13 plan H7):** with `frames` set, the NPC shows that art instead of the greybox figure: a
## `Sprite` child made at run time (never saved in a scene) plays the idle animation in the row of
## `start_facing` (ActorFrames, the rows and names of Adrian's frames), and walk while `walking` is true. In the
## editor it shows the first idle frame. Without frames nothing changes.
##
## **Living presence (M14 addendum 4, H1, H2, H4):**
## - **Walking:** `walk_route(points)` walks it through points in its parent's space at `walk_speed` (the walk
##   animation, facing each leg), then sends `route_finished`; `stop_route()` stops it where it is. Movement sets
##   `position` directly: routes are authored clear of the furniture (tests/m14/living_routes_test.gd checks them
##   against `world`), so the body never needs to slide.
## - **One-shot actions:** `play_action(GESTURE)` or `play_action(STARTLE)` plays the frames' `gesture_<facing>` or
##   `startle_<facing>` once (agent V draws them; plan §4D "NPC animations"); without one, or without frames, the
##   figure hops a few whole pixels instead, so the beat still reads. `action_finished` follows either.
## - **Talking:** when its hook's conversation opens it stops and turns to Adrian (NpcHook `talk_started`).
## Routines (NpcRoutine), reactions (NpcWitness) and leaving on foot (PresenceCondition) drive it through these.

## Only IDLE in M5; WANDER and PATROL arrive with the milestone that needs them (TDD §9). (M14: a light routine is
## an NpcRoutine child, not a behaviour here.)
enum Behaviour { IDLE }

## A route given to walk_route() was walked to its end (not sent when stopped).
signal route_finished
## A play_action() beat ended (its animation, or the hop).
signal action_finished

## The greybox figure, relative to the feet: an outline rect and the fill inside it, for the head and
## the body. 12 px wide, 32 px tall, bottom edge on the origin.
const HEAD_OUTLINE := Rect2i(-4, -32, 8, 9)
const HEAD_FILL := Rect2i(-3, -31, 6, 7)
const BODY_OUTLINE := Rect2i(-6, -23, 12, 23)
const BODY_FILL := Rect2i(-5, -22, 10, 21)
## Night 1, the palette's darkest colour (pure black is not in the palette).
const OUTLINE_COLOUR := Color("#0B0E1A")
## The one-shot actions (plan §4D) and their fallback: up this many whole pixels and back, over HOP_SECONDS.
const GESTURE := &"gesture"
const STARTLE := &"startle"
const HOP_SECONDS := 0.3
const GESTURE_HOP_PIXELS := 1
const STARTLE_HOP_PIXELS := 3
const PLAYER_GROUP := &"player"

@export var character: CharacterData
@export var dialogue: Resource
@export var dialogue_start: String = ""
@export var behaviour: Behaviour = Behaviour.IDLE
## Greybox colours, from the palette: darker head, lighter body. Stone 2 and Stone 4 by default; a second
## NPC in the same place can take another grey or blue-grey so the two can be told apart.
@export var head_colour: Color = Color("#3F424C"):
	set(value):
		head_colour = value
		queue_redraw()
@export var body_colour: Color = Color("#858A94"):
	set(value):
		body_colour = value
		queue_redraw()
## Optional art (M13): idle and walk by facing, like Adrian's. Null: the greybox figure above. Set by the world
## builder.
@export var frames: SpriteFrames = null:
	set(value):
		frames = value
		_refresh_look()
## The way it faces (its row of `frames`; left mirrors right). Only matters with frames.
@export var start_facing: Vector2 = Vector2.DOWN:
	set(value):
		start_facing = value
		if _look != null:
			_look.face(value)  # M14: turning keeps the playing animation (a walk's stride, an action)
			_show_frame()
		else:
			_refresh_look()
## H1, H4: pixels per second on a route (Adrian walks at about 90; townsfolk amble).
@export var walk_speed: float = 36.0

## True while it moves (a route, or a scene such as StoryExit): the framed look plays walk.
var walking: bool = false

var _look: ActorFrames = null
var _sprite: Sprite2D = null
var _route: PackedVector2Array = PackedVector2Array()
var _route_index: int = -1
## The action animation playing (empty: none or the hop) and the seconds left of the beat.
var _action: StringName = &""
var _action_left: float = 0.0
var _hop_pixels: int = 0
var _hop_offset: int = 0


func _ready() -> void:
	_refresh_look()
	if Engine.is_editor_hint():
		return
	var hook := get_hook()
	if hook == null:
		push_error("Npc '%s' has no NpcHook child." % name)
		return
	if character == null:
		push_warning("Npc '%s' has no character." % name)
	else:
		hook.character_id = character.id
	hook.dialogue = dialogue
	hook.dialogue_start = dialogue_start
	hook.counts_as_talk = true  # H3: a finished conversation with a person is a talk (NpcTalkMemory)
	hook.talk_started.connect(_on_talk_started)
	_update_processing()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		set_process(false)
		return
	_step_route(delta)
	_step_action(delta)
	if _look == null:
		_update_processing()  # a greybox figure processes only while it walks or acts (M13: otherwise never)
		return
	_look.play(_action if not _action.is_empty() else _look.resolve(&"walk" if walking else &"idle"))
	_look.advance(delta)
	_show_frame()


func _draw() -> void:
	if _sprite != null and _sprite.texture != null:
		return
	draw_set_transform(Vector2(0, -_hop_offset))
	draw_rect(Rect2(BODY_OUTLINE), OUTLINE_COLOUR)
	draw_rect(Rect2(BODY_FILL), body_colour)
	draw_rect(Rect2(HEAD_OUTLINE), OUTLINE_COLOUR)
	draw_rect(Rect2(HEAD_FILL), head_colour)


## The NpcHook child that the player talks to, or null.
func get_hook() -> NpcHook:
	return get_node_or_null(^"NpcHook") as NpcHook


## The framed look's player (row, animation, frame), or null for the greybox.
func get_look() -> ActorFrames:
	return _look


## The sprite showing the frames, or null for the greybox.
func get_sprite() -> Sprite2D:
	return _sprite


## Walks through `points` (its parent's space) from where it stands, at `walk_speed`. An empty route does nothing.
func walk_route(points: PackedVector2Array) -> void:
	_route = points
	_route_index = 0 if not points.is_empty() else -1
	walking = _route_index >= 0
	_update_processing()


## Stops a route where it is (no `route_finished`).
func stop_route() -> void:
	_route_index = -1
	walking = false


func is_on_route() -> bool:
	return _route_index >= 0


## Turns to `direction` (a zero one keeps the facing).
func face(direction: Vector2) -> void:
	if direction.length() >= 0.01:
		start_facing = direction.normalized()


## Turns towards a global point.
func face_towards(point: Vector2) -> void:
	face(point - global_position)


## Plays the one-shot `kind` (GESTURE or STARTLE): the frames' `<kind>_<facing>` once, else the hop. Returns the
## beat's seconds.
func play_action(kind: StringName) -> float:
	var found: StringName = _look.resolve(kind) if _look != null else &""
	_hop_pixels = 0
	if not found.is_empty():
		_action = found
		_look.stop()  # from its first frame, even when the same action plays again
		_action_left = _length_of(found)
	else:
		_action = &""
		_hop_pixels = STARTLE_HOP_PIXELS if kind == STARTLE else GESTURE_HOP_PIXELS
		_action_left = HOP_SECONDS
	_update_processing()
	return _action_left


## True while an action's beat plays.
func is_acting() -> bool:
	return _action_left > 0.0


## The action animation playing, or empty (none, or the hop).
func get_action() -> StringName:
	return _action


## True while it is here to stay: shown, and no PresenceCondition has it absent or walking off (a StoryExit playing
## included). Routines and reactions stand down otherwise (H1).
func is_staying() -> bool:
	for child: Node in get_children():
		if child is StoryExit and (child as StoryExit).is_playing():
			return false
		if child is PresenceCondition and not (child as PresenceCondition).is_present():
			return false
	return is_visible_in_tree()


## The figure's lift off the ground now (the hop), in whole pixels.
func get_hop_offset() -> int:
	return _hop_offset


## Builds or removes the framed look to match `frames` (in the game and in the editor).
func _refresh_look() -> void:
	queue_redraw()
	if not is_inside_tree():
		return
	if frames == null:
		_look = null
		if _sprite != null:
			_sprite.queue_free()
			_sprite = null
		_update_processing()
		return
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite"
		_sprite.centered = false
		_sprite.offset = -Vector2(16, 32)  # the feet on the origin, as the enemies' figures
		add_child(_sprite)
	_look = ActorFrames.new(frames)
	_look.face(start_facing)
	_look.play(_look.resolve(&"idle"))
	_show_frame()
	_update_processing()


## Processes while it has frames to animate, a route to walk or an action to play; a still greybox figure doesn't
## (M13 plan H7). Never in the editor.
func _update_processing() -> void:
	set_process(not Engine.is_editor_hint() and is_inside_tree()
			and (_look != null or _route_index >= 0 or _action_left > 0.0))


func _step_route(delta: float) -> void:
	if _route_index < 0:
		return
	var target: Vector2 = _route[_route_index]
	var to: Vector2 = target - position
	var step: float = maxf(walk_speed, 1.0) * delta
	if to.length() > step:
		face(to)
		position += to.normalized() * step
		return
	position = target
	_route_index += 1
	if _route_index >= _route.size():
		stop_route()
		route_finished.emit()


func _step_action(delta: float) -> void:
	if _action_left <= 0.0:
		return
	_action_left -= delta
	var lifted: int = _hop_pixels if _action_left > HOP_SECONDS * 0.5 else 0
	if _action_left <= 0.0:
		_action = &""
		_hop_pixels = 0
		lifted = 0
	if lifted != _hop_offset:
		_hop_offset = lifted
		if _sprite != null:
			_sprite.position = Vector2(0, -_hop_offset)
		queue_redraw()
	if _action_left <= 0.0:
		action_finished.emit()


## Seconds `animation` takes once through (its frames' durations at its speed).
func _length_of(animation: StringName) -> float:
	var speed: float = frames.get_animation_speed(animation)
	if speed <= 0.0:
		return HOP_SECONDS
	var total: float = 0.0
	for i: int in frames.get_frame_count(animation):
		total += frames.get_frame_duration(animation, i)
	return total / speed


func _on_talk_started() -> void:
	stop_route()
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node2D
	if player != null:
		face_towards(player.global_position)


func _show_frame() -> void:
	if _sprite == null:
		return
	var shown: Texture2D = _look.texture()
	if shown != _sprite.texture:
		_sprite.texture = shown
		if shown == null:
			queue_redraw()  # frames without an idle animation: the greybox figure stays
	_sprite.flip_h = _look.flip

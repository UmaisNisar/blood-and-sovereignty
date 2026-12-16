class_name NpcEntranceTrigger
extends Area2D
## An entrance scene (M14 addendum 4, H7: "entering his office starts a scene: he notices Adrian, reacts to the
## intrusion, and the talk begins naturally; control returns promptly; once per story state, never replayed wrongly
## after a load"). An area on the `trigger` layer watching the `player` layer, over the way in (the office doorway).
##
## When Adrian walks in and it may fire, it holds Adrian's input for the beat, turns the Npc at `npc_path` to him and plays its gesture
## (Npc.GESTURE: the frames' `gesture_<facing>`, or the hop), and when the beat ends (at least `beat_seconds`) opens
## `title` in `dialogue` through the Npc's own hook (NpcHook.talk: it counts as a talk with him, H3). Input comes back
## when the conversation opens (the dialogue box then holds the player as for any talk) or if anything cuts the beat
## short (a transition, the location freed). The camera is never moved.
##
## **Once per story state:** it never writes state itself. `done_flag` is the flag the scene's own content sets (the
## Factor's: `csq_slice_factor_met`, applied by the first line of `factor_entrance`, sets `flag_slice_factor_met`; the
## lead's contract), so a save holds it and a load from before the scene doesn't. While the beat plays it can't fire
## again.
##
## It may fire only when all hold:
## - `done_flag` is set and not held; `conditions` hold (the builder: not after the outcomes that remove him);
## - the Npc is shown, present by every PresenceCondition on it, not walking off and not already talking;
## - `dialogue` holds `title`, no transition is running and no save is loading.

signal fired

## The input-block reason held during the beat.
const BLOCK := &"npc_entrance"
const PLAYER_GROUP := &"player"

@export var npc_path: NodePath
@export var dialogue: Resource
@export var title: String = ""
@export var done_flag: StringName = &""
@export var conditions: Array[ConditionData] = []
## The least time between his reaction and the first line.
@export var beat_seconds: float = 0.6

var _beat_left: float = -1.0
var _blocked: Player = null


func _ready() -> void:
	set_process(false)
	body_entered.connect(_on_body_entered)
	SceneRouter.transition_started.connect(_release)


func _exit_tree() -> void:
	_release()
	_beat_left = -1.0
	set_process(false)


## True while the beat before the talk plays.
func is_playing() -> bool:
	return _beat_left >= 0.0


## Why it would not fire now (empty: it would).
func refusal() -> String:
	var npc := get_node_or_null(npc_path) as Npc
	if done_flag.is_empty():
		return "no done flag"
	if GameState.has_flag(done_flag):
		return "already played"
	if not ConditionEvaluator.all_met(conditions, GameState.world_view()):
		return "conditions"
	if npc == null or not npc.is_visible_in_tree():
		return "no one there"
	for child: Node in npc.get_children():
		if child is PresenceCondition and (not (child as PresenceCondition).is_present()
				or (child as PresenceCondition).is_staging()):
			return "absent"
		if child is StoryExit and (child as StoryExit).is_playing():
			return "leaving"
	var hook := npc.get_hook()
	if hook == null or hook.is_talking():
		return "no talk"
	if not _has_title():
		return "no title"
	if SceneRouter.is_transitioning() or SaveManager.is_busy():
		return "busy"
	return ""


## Fires now if it may (for Adrian, `player`). False when refused.
func try_fire(player: Node2D) -> bool:
	if is_playing() or not refusal().is_empty():
		return false
	var npc := get_node_or_null(npc_path) as Npc
	_blocked = player as Player
	if _blocked != null:
		_blocked.block_input(BLOCK)
	npc.stop_route()
	if player != null:
		npc.face_towards(player.global_position)
	_beat_left = maxf(npc.play_action(Npc.GESTURE), beat_seconds)
	set_process(true)
	fired.emit()
	return true


func _process(delta: float) -> void:
	if _beat_left < 0.0:
		set_process(false)
		return
	_beat_left -= delta
	if _beat_left > 0.0:
		return
	_beat_left = -1.0
	set_process(false)
	_release()
	var npc := get_node_or_null(npc_path) as Npc
	if npc != null and npc.get_hook() != null:
		npc.get_hook().talk(title, dialogue)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(PLAYER_GROUP):
		try_fire(body)


func _has_title() -> bool:
	if dialogue == null or title.is_empty():
		return false
	var cues: Variant = dialogue.get(&"cues")  # the addon's titles (DialogueResource.cues), as the builder reads them
	return cues is Dictionary and (cues as Dictionary).has(title)


## Gives back the input the beat holds (idempotent).
func _release() -> void:
	if _blocked != null and is_instance_valid(_blocked):
		_blocked.unblock_input(BLOCK)
	_blocked = null

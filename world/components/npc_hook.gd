class_name NpcHook
extends Interactable
## Where an NPC is talked to (M4 plan D11, M5 plan D8). Using it sends
## `EventBus.npc_talk_requested(character_id, dialogue, dialogue_start)`; the dialogue box opens the
## conversation and sends `dialogue_started`, which blocks the player (the Interactor's job).
## An `Npc` sets all three fields from its own exports in `_ready` (TDD §9); the hook can also be used on
## its own. Missing `character_id` or `dialogue` is a content error: it warns and sends nothing, since
## there is no conversation to open.
##
## The verb defaults to "Talk". `verb` is exported by Interactable and can't be redeclared, so the default
## is set in `_init()`: the inspector still shows the base default, and a value set in the scene wins.
##
## M14 addendum 4 (H3, H4, H7): a conversation this hook opened (by use, or by `talk()` from a scene trigger) is
## followed to its end: `talk_started` and `talk_ended` are sent (its Npc stops and faces Adrian, a routine pauses),
## and with `counts_as_talk` its end is recorded in NpcTalkMemory (`talks_<character id>`, H3). An Npc's hook counts;
## an object's (a letter, the watch box) doesn't unless the builder says so (the grate is a talk with Bram).

## This hook's conversation opened, and closed (only conversations it opened itself).
signal talk_started
signal talk_ended

@export var character_id: StringName
## The conversation to open, and where to start in it (M5 plan D8): a title in the dialogue file; empty
## means the file's first.
@export var dialogue: Resource
@export var dialogue_start: String = ""
## H3: a finished conversation here is a talk with `character_id` (NpcTalkMemory). An Npc sets it on its hook.
@export var counts_as_talk: bool = false

## True while this hook's request is being sent (the box answers synchronously with `dialogue_started`).
var _requesting: bool = false
var _in_talk: bool = false


func _init() -> void:
	verb = "Talk"


func _ready() -> void:
	super()
	EventBus.dialogue_started.connect(_on_dialogue_started)
	EventBus.dialogue_ended.connect(_on_dialogue_ended)


## True while a conversation this hook opened is open.
func is_talking() -> bool:
	return _in_talk


## Opens this hook's conversation at `start` (empty: `dialogue_start`), or `other_dialogue` when given (a scene
## trigger's title in another file). False when there is nothing to open.
func talk(start: String = "", other_dialogue: Resource = null) -> bool:
	var opened: Resource = other_dialogue if other_dialogue != null else dialogue
	if character_id == &"":
		push_warning("NpcHook '%s' has no character_id." % name)
		return false
	if opened == null:
		push_warning("NpcHook '%s' (%s) has no dialogue." % [name, character_id])
		return false
	_requesting = true
	EventBus.npc_talk_requested.emit(character_id, opened, start if not start.is_empty() else dialogue_start)
	_requesting = false
	return true


func _on_interacted(_actor: Node2D) -> void:
	talk()


func _on_dialogue_started(id: StringName) -> void:
	if _requesting and id == character_id:
		_in_talk = true
		talk_started.emit()


func _on_dialogue_ended(id: StringName) -> void:
	if not _in_talk or id != character_id:
		return
	_in_talk = false
	if counts_as_talk:
		NpcTalkMemory.record_end(character_id)
	talk_ended.emit()

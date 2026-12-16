class_name Interactable
extends Area2D
## Something the player can use (TDD §4.3). The player's Interactor finds it through the `interact`
## physics layer and calls `interact()`. Behaviours (doors, inspectables, NPC hooks) extend this script and
## override `_on_interacted()`.

signal interacted(actor: Node2D)

## Physics layer 7, `interact` (TDD §4.4).
const INTERACT_LAYER_BIT := 1 << 6

## Shown in the prompt, for example "Open" or "Inspect".
@export var verb: String = "Inspect"
@export var enabled: bool = true
## M14 (plan E7): the verb once `used_when` holds (all of it), for example "Read again" once the document it gives
## is held. Empty (the default): the verb never changes here. Re-checked whenever GameState changes.
@export var used_verb: String = ""
@export var used_when: Array[ConditionData] = []

## The verb set in the scene, shown while `used_when` doesn't hold.
var _first_verb: String = ""


func _ready() -> void:
	collision_layer = INTERACT_LAYER_BIT
	collision_mask = 0
	monitoring = false
	monitorable = true
	if not used_verb.is_empty():
		_first_verb = verb
		GameState.changed.connect(refresh_verb)
		refresh_verb()


## M14: shows `used_verb` while `used_when` holds, the scene's verb otherwise. Does nothing without `used_verb`.
func refresh_verb() -> void:
	if used_verb.is_empty():
		return
	var used: bool = not used_when.is_empty() and ConditionEvaluator.all_met(used_when, GameState.world_view())
	verb = used_verb if used else _first_verb


func can_interact() -> bool:
	return enabled


## Called by the player's Interactor. Does nothing while disabled.
func interact(actor: Node2D) -> void:
	if not can_interact():
		return
	interacted.emit(actor)
	_on_interacted(actor)


## Behaviours override this.
func _on_interacted(_actor: Node2D) -> void:
	pass

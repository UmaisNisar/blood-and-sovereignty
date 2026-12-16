class_name HintZone
extends Area2D
## Where a ZONE hint is shown (M14 plan E4): an area on the `trigger` layer that sends `entered(hint_id)` when the
## player walks in. It knows nothing about hints, flags or settings: the GuidanceDirector (in Main) connects to
## every HintZone that enters the tree and decides whether the hint shows. Its CollisionShape2D is authored in the
## location scene (agent W places them); `hint_id` names a ZONE hint in `content/hints/` (the hint lint checks it).

## Sent when the player's body enters the area.
signal entered(hint_id: StringName)

const GROUP := &"hint_zones"
## Physics layer 8, `trigger`, and layer 2, `player` (as Exit).
const TRIGGER_LAYER_BIT := 1 << 7
const PLAYER_LAYER_BIT := 1 << 1

## `hint_…`: a ZONE hint in the hint registry.
@export var hint_id: StringName


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = TRIGGER_LAYER_BIT
	collision_mask = PLAYER_LAYER_BIT
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Player and not hint_id.is_empty():
		entered.emit(hint_id)

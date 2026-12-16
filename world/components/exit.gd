class_name Exit
extends Area2D
## An edge exit on the `trigger` layer (TDD §4.4): when the player walks into it, SceneRouter sends them
## to `target_spawn` in `target_location`. Each exit's CollisionShape2D is authored in its location scene.

## Physics layer 8, `trigger`.
const TRIGGER_LAYER_BIT := 1 << 7
## Physics layer 2, `player`.
const PLAYER_LAYER_BIT := 1 << 1

@export var target_location: StringName
@export var target_spawn: StringName


func _ready() -> void:
	collision_layer = TRIGGER_LAYER_BIT
	collision_mask = PLAYER_LAYER_BIT
	monitoring = true
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Player and not SceneRouter.is_transitioning():
		SceneRouter.go_to(target_location, target_spawn)

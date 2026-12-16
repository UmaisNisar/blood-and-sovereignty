class_name Hitbox
extends Area2D
## Deals a hit (TDD §4.3; M8 plan D2). An Area2D on its team's hit layer (CombatLayers) that monitors
## nothing: `Hurtbox`es find it. It hits only while active; each activate() starts a new **swing**, and a
## Hurtbox takes at most one hit per swing, however many frames they overlap.
##
## Its CollisionShape2D children are the shapes; the owner positions and rotates the hitbox (a melee arc in
## front of the attacker, a projectile's body). A `single_target` hitbox (a projectile) deactivates itself
## after its first landed hit.

## A Hurtbox took a hit from this swing.
signal landed(hurtbox: Hurtbox, info: DamageInfo)

## CombatLayers.PLAYER_HIT or CombatLayers.ENEMY_HIT.
@export_flags_2d_physics var team_layer: int = CombatLayers.PLAYER_HIT
@export var damage: int = 10
## Knockback speed in px/s.
@export var knockback: float = 120.0
@export var heavy: bool = false
@export var kind: StringName = DamageInfo.MELEE
## Deactivate after the first landed hit (projectiles).
@export var single_target: bool = false

## The attacking actor, copied into each DamageInfo. Defaults to the owner of the scene this hitbox is in.
var source: Node = null

var _active: bool = false
var _swing: int = 0
## Unit vector the hit pushes toward; ZERO means "away from this hitbox's position".
var _direction: Vector2 = Vector2.ZERO


func _ready() -> void:
	collision_layer = team_layer
	collision_mask = 0
	monitoring = false
	monitorable = true
	if source == null:
		source = owner


## Starts a new swing pushing toward `direction` (ZERO: away from the hitbox).
func activate(direction: Vector2 = Vector2.ZERO) -> void:
	_swing += 1
	_direction = direction.normalized() if direction != Vector2.ZERO else Vector2.ZERO
	_active = true


func deactivate() -> void:
	_active = false


func is_active() -> bool:
	return _active


## Increases with every activate(); a Hurtbox remembers the last swing it took per hitbox.
func get_swing() -> int:
	return _swing


## The hit this swing gives a hurtbox at `target_position` (global).
func make_info(target_position: Vector2) -> DamageInfo:
	var direction := _direction
	if direction == Vector2.ZERO:
		direction = target_position - global_position
	var info := DamageInfo.make(damage, direction, knockback, kind, heavy, source)
	info.position = target_position
	return info


## Called by the Hurtbox that accepted this swing's hit.
func notify_landed(hurtbox: Hurtbox, info: DamageInfo) -> void:
	if single_target:
		_active = false
	landed.emit(hurtbox, info)

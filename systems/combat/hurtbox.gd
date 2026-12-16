class_name Hurtbox
extends Area2D
## Receives hits (TDD §4.3; M8 plan D2). An Area2D on no layer that monitors the other team's hit layer
## (CombatLayers). Every physics frame it checks the active `Hitbox`es it overlaps and takes one hit per
## swing from each, so a hit lands whether the swing started before or after the overlap began. A hit goes
## to `health` (nothing while it is dead or invulnerable), then `hit_received` and
## `EventBus.hit_landed` are sent, which presentation (hit flash, hit-stop, shake) follows.

## A hit landed: sent once per accepted swing, after Health took it. Never sent while the Health is dead or
## invulnerable (the swing is then not taken, and can still land once that ends).
signal hit_received(info: DamageInfo)
## M14 §4G F1: a live swing reached it while its Health was invulnerable (Blood Veil's mist, a respawn's grace):
## sent once per swing, and the swing is still not taken. `info` is the hit it would have been.
signal evaded(info: DamageInfo)

## The other team's hit layer: CombatLayers.ENEMY_HIT on the player, PLAYER_HIT on an enemy.
@export_flags_2d_physics var hit_mask: int = CombatLayers.PLAYER_HIT
## The Health this hurtbox damages. Empty: a sibling or parent child named "Health".
@export var health_path: NodePath
## The CanvasItem that flashes when hit (presentation reads it). Empty: no flash.
@export var flash_visual: NodePath

var health: Health = null

## Hitbox instance id → the last swing taken from it.
var _taken: Dictionary[int, int] = {}
## Hitbox instance id → the last swing it evaded (M14 §4G F1).
var _evaded: Dictionary[int, int] = {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = hit_mask
	monitoring = true
	monitorable = false
	if not health_path.is_empty():
		health = get_node_or_null(health_path) as Health
	if health == null and get_parent() != null:
		health = get_parent().get_node_or_null(^"Health") as Health
	if health == null:
		push_warning("Hurtbox '%s': no Health; hits will be ignored." % get_path())


func _physics_process(_delta: float) -> void:
	if not monitoring:
		return
	for area: Area2D in get_overlapping_areas():
		var hitbox := area as Hitbox
		if hitbox != null and hitbox.is_active():
			receive(hitbox)


## Takes `hitbox`'s current swing if it hasn't already. True when the hit landed.
func receive(hitbox: Hitbox) -> bool:
	var id := hitbox.get_instance_id()
	if _taken.get(id, -1) == hitbox.get_swing():
		return false
	if health != null and not health.is_dead() and health.is_invulnerable():
		if _evaded.get(id, -1) != hitbox.get_swing():
			_evaded[id] = hitbox.get_swing()
			evaded.emit(hitbox.make_info(global_position))
		return false
	if health == null or health.is_dead():
		return false
	_taken[id] = hitbox.get_swing()
	var info := hitbox.make_info(global_position)
	health.take_damage(info)
	hit_received.emit(info)
	hitbox.notify_landed(self, info)
	EventBus.hit_landed.emit(info, self)
	return true


## The CanvasItem to flash, or null.
func get_flash_visual() -> CanvasItem:
	return null if flash_visual.is_empty() else get_node_or_null(flash_visual) as CanvasItem

extends Node2D
## A stand-in for the player in tests/m8/respawn_test.gd, with only the M8 plan §4 API that Respawn uses:
## `get_health()`, `is_dead()` and `revive()` (full Health). `die()` empties the Health and sends
## EventBus.player_died, as the real player does. `on_revive`, when set, runs inside revive().

var health: Health = Health.new()
var revives: int = 0
var on_revive: Callable = Callable()


func _init() -> void:
	health.name = "Health"
	add_child(health)


func get_health() -> Health:
	return health


func is_dead() -> bool:
	return health.is_dead()


func revive() -> void:
	revives += 1
	health.restore_full()
	if on_revive.is_valid():
		on_revive.call()


func hurt(amount: int) -> void:
	health.take_damage(DamageInfo.make(amount, Vector2.ZERO, 0.0, DamageInfo.ENEMY_MELEE))


func die() -> void:
	hurt(health.current)
	EventBus.player_died.emit()

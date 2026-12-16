extends Node2D
## A bare physics world for the enemy and guard scene tests (A3): add walls, a fake player, enemies and test
## hitboxes, then wait on physics frames with caps. Free it after each test.

const FakePlayer := preload("res://tests/m8/fixtures/enemy_fake_player.gd")
const BRAWLER := preload("res://actors/enemies/brawler.tscn")
const GUARD := preload("res://actors/enemies/guard.tscn")


func _init() -> void:
	name = "EnemyTestWorld"


## A wall on `world`, covering `rect` (global).
func add_wall(rect: Rect2) -> StaticBody2D:
	var wall := StaticBody2D.new()
	wall.collision_layer = CombatLayers.WORLD
	wall.collision_mask = 0
	wall.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	wall.add_child(shape)
	add_child(wall)
	return wall


func add_player(at: Vector2) -> FakePlayer:
	var player := FakePlayer.new()
	player.position = at
	add_child(player)
	return player


## A brawler at `at`, with `settings` (export name → value) applied before it enters the tree.
func add_brawler(at: Vector2, settings: Dictionary = {}) -> Enemy:
	return _add(BRAWLER.instantiate() as Enemy, at, settings, self)


func add_guard(at: Vector2, settings: Dictionary = {}, parent: Node = null) -> Guard:
	return _add(GUARD.instantiate() as Guard, at, settings, parent if parent != null else self) as Guard


## A player-team hitbox (single target, no knockback) with a `size` box, centred on `at` (global).
func add_hitbox(at: Vector2, size: Vector2 = Vector2(40, 40)) -> Hitbox:
	var hitbox := Hitbox.new()
	hitbox.team_layer = CombatLayers.PLAYER_HIT
	hitbox.single_target = true
	hitbox.knockback = 0.0
	hitbox.position = at
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	hitbox.add_child(shape)
	add_child(hitbox)
	return hitbox


## Swings `hitbox` once for `damage` and waits (at most `cap` physics frames) until a hurtbox took it. True
## when it landed.
func swing(hitbox: Hitbox, damage: int, heavy: bool = false, cap: int = 10) -> bool:
	var landed: Array[bool] = [false]
	var on_landed := func(_hurtbox: Hurtbox, _info: DamageInfo) -> void: landed[0] = true
	hitbox.landed.connect(on_landed)
	hitbox.damage = damage
	hitbox.heavy = heavy
	hitbox.activate(Vector2.RIGHT)
	await frames_until(func() -> bool: return landed[0], cap)
	hitbox.landed.disconnect(on_landed)
	hitbox.deactivate()
	return landed[0]


func frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## Waits physics frames until `done` is true, at most `cap`. Returns the frames waited.
func frames_until(done: Callable, cap: int = 120) -> int:
	var waited := 0
	while not bool(done.call()) and waited < cap:
		await get_tree().physics_frame
		waited += 1
	return waited


func _add(enemy: Enemy, at: Vector2, settings: Dictionary, parent: Node) -> Enemy:
	enemy.position = at
	for key: String in settings:
		enemy.set(key, settings[key])
	parent.add_child(enemy)
	return enemy

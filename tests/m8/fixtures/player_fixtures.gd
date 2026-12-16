extends RefCounted
## Builders for the M8 player and ability scene tests: the real player scene, walls, enemy bodies, hit
## targets, enemy hitboxes and feeding targets, all made of the real combat components and real physics.
## Everything is added under `parent` (the test suite); `clear()` (in after_test) frees it all, with any
## bolt or flicker the abilities spawned there.

const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"attack", &"dash",
		&"feed"]

var parent: Node

var _made: Array[Node] = []


func _init(test_parent: Node) -> void:
	parent = test_parent


func player(at: Vector2 = Vector2(100, 100), facing: Vector2i = Vector2i.RIGHT) -> Player:
	var adrian: Player = PLAYER_SCENE.instantiate()
	_add(adrian)
	adrian.place_at(at, facing)
	return adrian


## A wall on `world` covering `rect` (global).
func wall(rect: Rect2) -> StaticBody2D:
	return _box(rect, CombatLayers.WORLD)


## An enemy's body on `enemy` covering `rect` (global): what the player's body collides with.
func enemy_body(rect: Rect2) -> StaticBody2D:
	return _box(rect, CombatLayers.ENEMY)


## Something the player can hit: a Node2D at `at` with a Health and a Hurtbox (12×24 above its feet).
func target(at: Vector2, max_health: int = 100) -> Node2D:
	var node := Node2D.new()
	node.name = "Target"
	node.position = at
	var health := Health.new()
	health.name = "Health"
	health.maximum = max_health
	node.add_child(health)
	var hurtbox := Hurtbox.new()
	hurtbox.name = "Hurtbox"
	hurtbox.hit_mask = CombatLayers.PLAYER_HIT
	hurtbox.add_child(_shape(Rect2(-6, -24, 12, 24)))
	node.add_child(hurtbox)
	_add(node)
	return node


static func health_of(node: Node) -> Health:
	return node.get_node(^"Health") as Health


static func hurtbox_of(node: Node) -> Hurtbox:
	return node.get_node(^"Hurtbox") as Hurtbox


## An active enemy hit covering `rect` (global), pushing along `direction`.
func enemy_hit(rect: Rect2, damage: int = 15, direction: Vector2 = Vector2.RIGHT, knockback: float = 120.0) -> Hitbox:
	var hitbox := Hitbox.new()
	hitbox.team_layer = CombatLayers.ENEMY_HIT
	hitbox.damage = damage
	hitbox.knockback = knockback
	hitbox.kind = DamageInfo.ENEMY_MELEE
	hitbox.add_child(_shape(rect))
	_add(hitbox)
	hitbox.activate(direction)
	return hitbox


## A feeding target at `at` (its owner's feet), available unless told otherwise.
func feedable(at: Vector2, available: bool = true) -> Feedable:
	var holder := Node2D.new()
	holder.name = "Prey"
	holder.position = at
	var feed := Feedable.new()
	feed.name = "Feedable"
	feed.available = available
	holder.add_child(feed)
	_add(holder)
	return feed


## Frees everything made here, and every bolt or veil mist (M14) spawned under `parent`; releases the actions.
func clear() -> void:
	release_all()
	for node: Node in _made:
		if is_instance_valid(node):
			node.free()
	_made.clear()
	for child: Node in parent.get_children():
		if child is VeilMist:
			child.free()


func release_all() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)


## One tap: pressed until the nodes have run one physics step with it, then released.
func tap(action: StringName) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)


## Waits `count` physics frames. SceneTree.physics_frame is sent before the nodes' _physics_process, so
## after `count` waits the nodes have run `count - 1` steps; wait one more than the steps needed.
func frames(count: int) -> void:
	for i: int in count:
		await parent.get_tree().physics_frame


## Waits physics frames until `done` returns true, at most `limit` frames, so a broken feature fails instead
## of hanging.
func until(done: Callable, limit: int = 120) -> void:
	var waited: int = 0
	while not done.call() and waited < limit:
		await parent.get_tree().physics_frame
		waited += 1


func _add(node: Node) -> void:
	parent.add_child(node)
	_made.append(node)


func _box(rect: Rect2, layer: int) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.add_child(_shape(rect))
	_add(body)
	return body


static func _shape(rect: Rect2) -> CollisionShape2D:
	var box := RectangleShape2D.new()
	box.size = rect.size
	var shape := CollisionShape2D.new()
	shape.shape = box
	shape.position = rect.get_center()
	return shape

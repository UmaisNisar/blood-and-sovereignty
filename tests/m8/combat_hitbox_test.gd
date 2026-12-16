extends GdUnitTestSuite
## Hitbox and Hurtbox in real physics (M8 plan D2, D3): areas in the tree, waiting on physics frames (never a
## fixed time). A hurtbox takes one hit per swing from each active hitbox, whether the swing started before
## or after they overlapped; a new swing hits again; a single-target hitbox stops after its first hit; an
## invulnerable or dead Health takes nothing (an invulnerable one can still take the swing once that ends);
## the teams don't hit each other. Each hit reaches Health, `hit_received`, the hitbox's `landed` and
## `EventBus.hit_landed`, with the DamageInfo the hitbox describes.

## Every wait gives up after this many physics frames instead of hanging.
const MAX_FRAMES := 120
## Frames to keep overlapping after a hit, to show no second hit comes.
const LINGER_FRAMES := 10

var _bus_hits: Array[Array] = []


func before_test() -> void:
	_bus_hits.clear()
	EventBus.hit_landed.connect(_on_hit_landed)


func after_test() -> void:
	EventBus.hit_landed.disconnect(_on_hit_landed)


func _on_hit_landed(info: DamageInfo, hurtbox: Hurtbox) -> void:
	_bus_hits.append([info, hurtbox])


static func _shape(radius: float) -> CollisionShape2D:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	return shape


## A target at `at`: Node2D > Health (100) + Hurtbox (radius 8, monitoring `mask`). Freed after the test.
func _target(at: Vector2, mask: int = CombatLayers.PLAYER_HIT) -> Hurtbox:
	var root := Node2D.new()
	root.position = at
	var health := Health.new()
	health.name = "Health"
	root.add_child(health)
	var hurtbox := Hurtbox.new()
	hurtbox.hit_mask = mask
	hurtbox.add_child(_shape(8.0))
	root.add_child(hurtbox)
	add_child(auto_free(root) as Node2D)
	return hurtbox


func _hitbox(at: Vector2, layer: int = CombatLayers.PLAYER_HIT) -> Hitbox:
	var hitbox := Hitbox.new()
	hitbox.team_layer = layer
	hitbox.damage = 10
	hitbox.knockback = 150.0
	hitbox.position = at
	hitbox.add_child(_shape(6.0))
	add_child(auto_free(hitbox) as Hitbox)
	return hitbox


## Waits until `done` returns true, one physics frame at a time (capped). Returns whether it did.
func _until(done: Callable) -> bool:
	for frame: int in MAX_FRAMES:
		if done.call():
			return true
		await get_tree().physics_frame
	return bool(done.call())


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


func _overlapping(hurtbox: Hurtbox, hitbox: Hitbox) -> bool:
	return hurtbox.get_overlapping_areas().has(hitbox)


func test_an_active_swing_hits_once_however_long_it_overlaps() -> void:
	var hurtbox := _target(Vector2(100, 100))
	var hitbox := _hitbox(Vector2(104, 100))
	var received: Array[DamageInfo] = []
	hurtbox.hit_received.connect(func(info: DamageInfo) -> void: received.append(info))
	var landed: Array[Hurtbox] = []
	hitbox.landed.connect(func(target: Hurtbox, _info: DamageInfo) -> void: landed.append(target))

	hitbox.activate(Vector2.RIGHT)
	assert_bool(await _until(func() -> bool: return received.size() > 0)).is_true()
	await _frames(LINGER_FRAMES)

	assert_bool(_overlapping(hurtbox, hitbox)).is_true()
	assert_int(received.size()).is_equal(1)
	assert_int(hurtbox.health.current).is_equal(90)
	assert_array(landed).is_equal([hurtbox])
	assert_int(_bus_hits.size()).is_equal(1)
	assert_object(_bus_hits[0][1]).is_same(hurtbox)
	assert_object(_bus_hits[0][0]).is_same(received[0])


func test_each_new_swing_hits_again() -> void:
	var hurtbox := _target(Vector2(100, 100))
	var hitbox := _hitbox(Vector2(100, 104))
	hitbox.activate()
	assert_bool(await _until(func() -> bool: return hurtbox.health.current == 90)).is_true()

	hitbox.activate()
	assert_bool(await _until(func() -> bool: return hurtbox.health.current == 80)).is_true()
	await _frames(LINGER_FRAMES)

	assert_int(hurtbox.health.current).is_equal(80)
	assert_int(hitbox.get_swing()).is_equal(2)


func test_a_swing_that_started_before_the_overlap_lands_when_they_meet() -> void:
	var hurtbox := _target(Vector2(100, 100))
	var hitbox := _hitbox(Vector2(300, 100))
	hitbox.activate()
	await _frames(LINGER_FRAMES)
	assert_int(hurtbox.health.current).is_equal(100)

	hitbox.position = Vector2(106, 100)

	assert_bool(await _until(func() -> bool: return hurtbox.health.current == 90)).is_true()


func test_a_swing_that_starts_during_the_overlap_lands_and_an_inactive_one_never_does() -> void:
	var hurtbox := _target(Vector2(100, 100))
	var hitbox := _hitbox(Vector2(100, 100))
	assert_bool(await _until(_overlapping.bind(hurtbox, hitbox))).is_true()
	await _frames(LINGER_FRAMES)
	assert_int(hurtbox.health.current).is_equal(100)

	hitbox.activate()
	assert_bool(await _until(func() -> bool: return hurtbox.health.current == 90)).is_true()
	hitbox.deactivate()
	assert_bool(hitbox.is_active()).is_false()


## A swing that leaves and comes back during the same activation still hits only once.
func test_leaving_and_coming_back_in_one_swing_does_not_hit_twice() -> void:
	var hurtbox := _target(Vector2(100, 100))
	var hitbox := _hitbox(Vector2(100, 100))
	hitbox.activate()
	assert_bool(await _until(func() -> bool: return hurtbox.health.current == 90)).is_true()
	hitbox.position = Vector2(300, 100)
	assert_bool(await _until(func() -> bool: return not _overlapping(hurtbox, hitbox))).is_true()

	hitbox.position = Vector2(100, 100)
	assert_bool(await _until(_overlapping.bind(hurtbox, hitbox))).is_true()
	await _frames(LINGER_FRAMES)

	assert_int(hurtbox.health.current).is_equal(90)


func test_a_single_target_hitbox_stops_after_its_first_hit() -> void:
	var first := _target(Vector2(100, 100))
	var second := _target(Vector2(104, 100))
	var hitbox := _hitbox(Vector2(102, 100))
	hitbox.single_target = true
	var landed: Array[Hurtbox] = []
	hitbox.landed.connect(func(target: Hurtbox, _info: DamageInfo) -> void: landed.append(target))
	assert_bool(await _until(func() -> bool: return _overlapping(first, hitbox) and _overlapping(second, hitbox))) \
			.is_true()

	hitbox.activate()
	assert_bool(await _until(func() -> bool: return landed.size() > 0)).is_true()
	await _frames(LINGER_FRAMES)

	assert_int(landed.size()).is_equal(1)
	assert_bool(hitbox.is_active()).is_false()
	assert_int(first.health.current + second.health.current).is_equal(190)
	assert_int(_bus_hits.size()).is_equal(1)


func test_an_invulnerable_target_takes_nothing_until_it_ends() -> void:
	var hurtbox := _target(Vector2(100, 100))
	var hitbox := _hitbox(Vector2(100, 100))
	var received: Array[DamageInfo] = []
	hurtbox.hit_received.connect(func(info: DamageInfo) -> void: received.append(info))
	hurtbox.health.set_invulnerable(&"dash", true)
	hitbox.activate()
	assert_bool(await _until(_overlapping.bind(hurtbox, hitbox))).is_true()
	await _frames(LINGER_FRAMES)
	assert_int(hurtbox.health.current).is_equal(100)
	assert_array(received).is_empty()
	assert_array(_bus_hits).is_empty()

	hurtbox.health.set_invulnerable(&"dash", false)

	assert_bool(await _until(func() -> bool: return received.size() == 1)).is_true()
	assert_int(hurtbox.health.current).is_equal(90)


func test_a_dead_target_takes_nothing() -> void:
	var hurtbox := _target(Vector2(100, 100))
	var hitbox := _hitbox(Vector2(100, 100))
	hurtbox.health.take_damage(DamageInfo.make(100, Vector2.ZERO, 0.0, DamageInfo.MELEE))
	var received: Array[DamageInfo] = []
	hurtbox.hit_received.connect(func(info: DamageInfo) -> void: received.append(info))
	var landed: Array[Hurtbox] = []
	hitbox.landed.connect(func(target: Hurtbox, _info: DamageInfo) -> void: landed.append(target))

	hitbox.activate()
	assert_bool(await _until(_overlapping.bind(hurtbox, hitbox))).is_true()
	await _frames(LINGER_FRAMES)

	assert_array(received).is_empty()
	assert_array(landed).is_empty()
	assert_array(_bus_hits).is_empty()
	assert_int(hurtbox.health.current).is_equal(0)


## A player hitbox (player_hit) is never seen by the player's own hurtbox (it monitors enemy_hit), and an
## enemy hitbox never by an enemy's.
func test_the_teams_do_not_hit_themselves() -> void:
	var player_hurtbox := _target(Vector2(100, 100), CombatLayers.ENEMY_HIT)
	var enemy_hurtbox := _target(Vector2(300, 100), CombatLayers.PLAYER_HIT)
	var player_hitbox := _hitbox(Vector2(100, 100), CombatLayers.PLAYER_HIT)
	var enemy_hitbox := _hitbox(Vector2(300, 100), CombatLayers.ENEMY_HIT)
	player_hitbox.activate()
	enemy_hitbox.activate()
	await _frames(LINGER_FRAMES)

	assert_int(player_hurtbox.health.current).is_equal(100)
	assert_int(enemy_hurtbox.health.current).is_equal(100)
	assert_array(_bus_hits).is_empty()

	# Swapped over, each lands on the other team.
	player_hitbox.position = Vector2(300, 100)
	enemy_hitbox.position = Vector2(100, 100)
	var both_hit := func() -> bool: return player_hurtbox.health.current + enemy_hurtbox.health.current == 180
	assert_bool(await _until(both_hit)).is_true()
	assert_int(player_hurtbox.health.current).is_equal(90)


func test_the_hit_carries_what_the_hitbox_describes() -> void:
	var hurtbox := _target(Vector2(100, 100))
	var hitbox := _hitbox(Vector2(96, 100))
	var attacker := auto_free(Node.new()) as Node
	hitbox.source = attacker
	hitbox.damage = 20
	hitbox.heavy = true
	hitbox.kind = DamageInfo.BOLT
	var received: Array[DamageInfo] = []
	hurtbox.hit_received.connect(func(info: DamageInfo) -> void: received.append(info))

	hitbox.activate(Vector2(0, -3))
	assert_bool(await _until(func() -> bool: return received.size() == 1)).is_true()
	var info := received[0]
	assert_int(info.amount).is_equal(20)
	assert_vector(info.direction).is_equal(Vector2.UP)
	assert_float(info.knockback).is_equal(150.0)
	assert_bool(info.heavy).is_true()
	assert_str(String(info.kind)).is_equal(String(DamageInfo.BOLT))
	assert_object(info.source).is_same(attacker)
	assert_vector(info.position).is_equal(hurtbox.global_position)

	# Without a direction the hit pushes away from the hitbox: here from x 96 toward x 100.
	hitbox.activate()
	assert_bool(await _until(func() -> bool: return received.size() == 2)).is_true()
	assert_vector(received[1].direction).is_equal(Vector2.RIGHT)


func test_the_hurtbox_finds_its_health_by_path_or_as_the_sibling_named_health() -> void:
	var sibling := _target(Vector2(0, 0))
	assert_object(sibling.health).is_same(sibling.get_parent().get_node(^"Health"))

	var root := Node2D.new()
	var named := Health.new()
	named.name = "Vigour"
	root.add_child(named)
	var hurtbox := Hurtbox.new()
	hurtbox.health_path = ^"../Vigour"
	root.add_child(hurtbox)
	add_child(auto_free(root) as Node2D)
	assert_object(hurtbox.health).is_same(named)

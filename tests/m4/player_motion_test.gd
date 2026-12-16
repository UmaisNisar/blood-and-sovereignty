extends GdUnitTestSuite
## Player movement (M4 plan D6, TDD §9 "Player"): PlayerMotion's pure rules, the state table, and the
## player scene with real input actions.

const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")
const STEP: float = 1.0 / 60.0
const EPS: float = 0.0001

var _motion: PlayerMotion


func before_test() -> void:
	_motion = PlayerMotion.new()
	_motion.max_speed = 30.0
	_motion.acceleration = 400.0
	_motion.deceleration = 600.0
	_motion.dead_zone = 0.25
	_motion.facing_hysteresis_degrees = 15.0


func after_test() -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)


# --- Dead zone ------------------------------------------------------------------------------------

func test_dead_zone_ignores_small_tilt_in_any_direction() -> void:
	assert_vector(_motion.direction_from(Vector2(0.24, 0.0))).is_equal(Vector2.ZERO)
	assert_vector(_motion.direction_from(Vector2(0.17, -0.17))).is_equal(Vector2.ZERO)


func test_dead_zone_is_radial_not_per_axis() -> void:
	# Each axis is under 0.25, but the tilt is 0.28 long: a radial zone lets it through.
	assert_float(_motion.direction_from(Vector2(0.2, 0.2)).length()).is_greater(0.0)


func test_dead_zone_rescales_so_motion_starts_from_zero() -> void:
	assert_float(_motion.direction_from(Vector2(0.26, 0.0)).length()).is_less(0.02)
	assert_vector(_motion.direction_from(Vector2(0.625, 0.0))).is_equal_approx(Vector2(0.5, 0.0), Vector2(EPS, EPS))
	assert_vector(_motion.direction_from(Vector2(0.0, -1.0))).is_equal_approx(Vector2(0.0, -1.0), Vector2(EPS, EPS))


# --- Normalisation ---------------------------------------------------------------------------------

func test_keyboard_diagonal_is_normalised() -> void:
	assert_float(_motion.direction_from(Vector2(1.0, 1.0)).length()).is_equal_approx(1.0, EPS)
	assert_float(_motion.direction_from(Vector2(0.9, -0.9)).length()).is_equal_approx(1.0, EPS)


func test_all_eight_directions_reach_the_same_top_speed() -> void:
	for x: int in [-1, 0, 1]:
		for y: int in [-1, 0, 1]:
			if x == 0 and y == 0:
				continue
			var direction: Vector2 = _motion.direction_from(Vector2(x, y))
			var velocity: Vector2 = Vector2.ZERO
			for i: int in 30:
				velocity = _motion.step_velocity(velocity, direction, STEP)
			assert_float(velocity.length()).is_equal_approx(30.0, EPS)


# --- Acceleration and deceleration -----------------------------------------------------------------

func test_accelerates_to_top_speed_in_under_a_tenth_of_a_second() -> void:
	var velocity: Vector2 = _motion.step_velocity(Vector2.ZERO, Vector2.RIGHT, STEP)
	assert_float(velocity.x).is_equal_approx(400.0 / 60.0, EPS)
	for i: int in 3:
		velocity = _motion.step_velocity(velocity, Vector2.RIGHT, STEP)
	assert_float(velocity.x).is_less(30.0)
	velocity = _motion.step_velocity(velocity, Vector2.RIGHT, STEP)
	assert_float(velocity.x).is_equal_approx(30.0, EPS)


func test_decelerates_to_a_stop_without_input() -> void:
	var velocity: Vector2 = Vector2(30.0, 0.0)
	velocity = _motion.step_velocity(velocity, Vector2.ZERO, STEP)
	velocity = _motion.step_velocity(velocity, Vector2.ZERO, STEP)
	assert_float(velocity.x).is_equal_approx(10.0, EPS)
	velocity = _motion.step_velocity(velocity, Vector2.ZERO, STEP)
	assert_vector(velocity).is_equal(Vector2.ZERO)


func test_velocity_step_is_frame_rate_independent() -> void:
	var at_60: Vector2 = Vector2.ZERO
	var at_240: Vector2 = Vector2.ZERO
	for i: int in 2:
		at_60 = _motion.step_velocity(at_60, Vector2.UP, STEP)
	for i: int in 8:
		at_240 = _motion.step_velocity(at_240, Vector2.UP, STEP / 4.0)
	assert_vector(at_240).is_equal_approx(at_60, Vector2(EPS, EPS))


# --- Facing ----------------------------------------------------------------------------------------

func test_facing_follows_cardinal_input_and_survives_no_input() -> void:
	assert_object(_motion.facing_for(Vector2.LEFT, Vector2i.DOWN)).is_equal(Vector2i.LEFT)
	assert_object(_motion.facing_for(Vector2.UP, Vector2i.LEFT)).is_equal(Vector2i.UP)
	assert_object(_motion.facing_for(Vector2.ZERO, Vector2i.UP)).is_equal(Vector2i.UP)


func test_diagonal_keeps_the_component_already_faced() -> void:
	var up_right: Vector2 = Vector2(1.0, -1.0).normalized()
	assert_object(_motion.facing_for(up_right, Vector2i.UP)).is_equal(Vector2i.UP)
	assert_object(_motion.facing_for(up_right, Vector2i.RIGHT)).is_equal(Vector2i.RIGHT)


func test_diagonal_from_a_non_component_picks_the_horizontal() -> void:
	var up_right: Vector2 = Vector2(1.0, -1.0).normalized()
	assert_object(_motion.facing_for(up_right, Vector2i.DOWN)).is_equal(Vector2i.RIGHT)
	assert_object(_motion.facing_for(up_right, Vector2i.LEFT)).is_equal(Vector2i.RIGHT)


func test_stick_wobbling_around_a_diagonal_does_not_flicker() -> void:
	# 35° and 55° above the horizontal: either side of the diagonal, both inside the 15° band.
	var shallow: Vector2 = Vector2.from_angle(deg_to_rad(-35.0))
	var steep: Vector2 = Vector2.from_angle(deg_to_rad(-55.0))
	var facing: Vector2i = Vector2i.UP
	for i: int in 6:
		facing = _motion.facing_for(shallow if i % 2 == 0 else steep, facing)
		assert_object(facing).is_equal(Vector2i.UP)
	facing = Vector2i.RIGHT
	for i: int in 6:
		facing = _motion.facing_for(steep if i % 2 == 0 else shallow, facing)
		assert_object(facing).is_equal(Vector2i.RIGHT)


func test_facing_changes_once_input_leaves_the_band() -> void:
	# 25° above the horizontal is 65° from up: past 45° + 15°.
	assert_object(_motion.facing_for(Vector2.from_angle(deg_to_rad(-25.0)), Vector2i.UP)).is_equal(Vector2i.RIGHT)


# --- State table and blocked input -----------------------------------------------------------------

func test_state_table() -> void:
	assert_int(Player.next_state(Player.State.IDLE, true, true)).is_equal(Player.State.MOVE)
	assert_int(Player.next_state(Player.State.MOVE, true, false)).is_equal(Player.State.IDLE)
	assert_int(Player.next_state(Player.State.MOVE, false, true)).is_equal(Player.State.INTERACTING)
	assert_int(Player.next_state(Player.State.IDLE, false, false)).is_equal(Player.State.INTERACTING)
	# Unblocked while input is held: back through IDLE first, never straight to MOVE.
	assert_int(Player.next_state(Player.State.INTERACTING, true, true)).is_equal(Player.State.IDLE)


func test_unblocked_player_walks_with_the_move_action() -> void:
	var player: Player = _spawn_player()
	Input.action_press(&"move_right")
	await _physics_frames(10)
	assert_float(player.position.x).is_greater(1.0)
	assert_int(player.get_state()).is_equal(Player.State.MOVE)
	assert_str(String(player.get_node("Sprite").animation)).is_equal("walk_right")


func test_blocked_player_does_not_move() -> void:
	var player: Player = _spawn_player()
	player.block_input(&"transition")
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	await _physics_frames(10)
	assert_vector(player.position).is_equal(Vector2(40.0, 40.0))
	assert_int(player.get_state()).is_equal(Player.State.INTERACTING)
	assert_str(String(player.get_node("Sprite").animation)).is_equal("idle_down")


func test_blocking_a_walking_player_stops_it_at_once() -> void:
	var player: Player = _spawn_player()
	Input.action_press(&"move_left")
	await _physics_frames(10)
	player.block_input(&"inspect")
	var stopped_at: Vector2 = player.position
	await _physics_frames(5)
	assert_vector(player.position).is_equal(stopped_at)
	assert_vector(player.velocity).is_equal(Vector2.ZERO)
	assert_str(String(player.get_node("Sprite").animation)).is_equal("idle_right")
	assert_bool(player.get_node("Sprite").flip_h).is_true()


func test_control_returns_only_when_every_block_is_released() -> void:
	var player: Player = _spawn_player()
	player.block_input(&"transition")
	player.block_input(&"inspect")
	player.unblock_input(&"transition")
	Input.action_press(&"move_up")
	await _physics_frames(5)
	assert_vector(player.position).is_equal(Vector2(40.0, 40.0))
	player.unblock_input(&"inspect")
	await _physics_frames(10)
	assert_float(player.position.y).is_less(39.0)


func test_place_at_puts_the_feet_down_idle() -> void:
	var player: Player = _spawn_player()
	Input.action_press(&"move_down")
	await _physics_frames(10)
	Input.action_release(&"move_down")
	player.place_at(Vector2(100.0, 50.0), Vector2i.UP)
	assert_vector(player.position).is_equal(Vector2(100.0, 50.0))
	assert_object(player.facing).is_equal(Vector2i.UP)
	assert_vector(player.velocity).is_equal(Vector2.ZERO)
	assert_int(player.get_state()).is_equal(Player.State.IDLE)
	assert_str(String(player.get_node("Sprite").animation)).is_equal("idle_up")


func test_scene_setup() -> void:
	var player: Player = _spawn_player()
	assert_int(player.collision_layer).is_equal(2)
	# Layers 1 `world` and 3 `npc` (M5: the player bumps into NPCs, TDD §4.4), and (M8 plan D3) 4 `enemy`.
	assert_int(player.collision_mask).is_equal(1 | 1 << 2 | 1 << 3)
	assert_int(player.collision_mask).is_equal(CombatLayers.PLAYER_BODY_MASK)
	assert_int(player.motion_mode).is_equal(CharacterBody2D.MOTION_MODE_FLOATING)
	assert_object(player.get_node("Interactor")).is_instanceof(Interactor)
	var frames: SpriteFrames = (player.get_node("Sprite") as AnimatedSprite2D).sprite_frames
	for row: String in ["down", "up", "right"]:
		assert_int(frames.get_frame_count("idle_" + row)).is_equal(4)
		assert_float(frames.get_animation_speed("idle_" + row)).is_equal(6.0)
		assert_int(frames.get_frame_count("walk_" + row)).is_equal(6)
		assert_float(frames.get_animation_speed("walk_" + row)).is_equal(10.0)


func _spawn_player() -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate())
	add_child(player)
	player.place_at(Vector2(40.0, 40.0), Vector2i.DOWN)
	return player


func _physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame

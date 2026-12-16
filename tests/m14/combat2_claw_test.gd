extends GdUnitTestSuite
## M14 Addendum 2, F9 (owner: Adrian attacks with his claws, not a weapon; agent B): the three-hit combo's timing,
## damage and knockback are pinned unchanged; each swing shows the claw frames by phase (anticipation, rake,
## follow-through) in the attack's direction, the hands alternating; three parallel streaks sweep and linger briefly;
## a landed claw hit leaves a short rake mark and a few crimson flecks; an enemy flinches and is knocked back.

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")
const BRAWLER: PackedScene = preload("res://actors/enemies/brawler.tscn")

var _f: Fixtures
var _feedback: CombatFeedback = null


func before_test() -> void:
	_f = Fixtures.new(self)


func after_test() -> void:
	_f.clear()
	if is_instance_valid(_feedback):
		_feedback.free()  # ends any hit-stop, restoring the time scale
	for child: Node in get_children():
		if child is Enemy:
			child.free()
	Engine.time_scale = 1.0


# --- The combo is unchanged -----------------------------------------------------------------------------------

func test_the_combos_timing_damage_and_knockback_are_unchanged() -> void:
	assert_array(MeleeCombo.DAMAGE).is_equal([10, 10, 20])
	assert_array(MeleeCombo.STARTUP).is_equal([0.05, 0.05, 0.09])
	assert_array(MeleeCombo.ACTIVE).is_equal([0.10, 0.10, 0.12])
	assert_array(MeleeCombo.RECOVERY).is_equal([0.13, 0.13, 0.22])
	var combo := MeleeCombo.new()
	assert_float(combo.buffer_seconds).is_equal(0.25)
	assert_float(combo.reset_seconds).is_equal(0.4)
	var melee := PlayerMelee.new()
	assert_float(melee.light_knockback).is_equal(90.0)
	assert_float(melee.heavy_knockback).is_equal(180.0)
	melee.free()


func test_a_buffered_chain_lands_10_10_20_once_per_swing_on_its_frames() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var target := _f.target(Vector2(114, 100))
	var landed: Array[int] = []
	var amounts: Array[int] = []
	Fixtures.hurtbox_of(target).hit_received.connect(func(info: DamageInfo) -> void:
		landed.append(Engine.get_physics_frames())
		amounts.append(info.amount))
	await _f.frames(2)
	Input.action_press(&"attack")
	var pressed: int = Engine.get_physics_frames()
	await _f.frames(2)
	Input.action_release(&"attack")
	for i: int in 2:  # each next press lands in the swing before, right after its hit: buffered
		await _f.until(func() -> bool: return landed.size() > i, 30)
		await _f.tap(&"attack")
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.IDLE, 90)
	var ended: int = Engine.get_physics_frames()
	assert_array(amounts).is_equal([10, 10, 20])
	assert_int(Fixtures.health_of(target).current).is_equal(60)
	# The chain lasts its three swings (0.28 + 0.28 + 0.43 s = 59 frames), give or take the press and end frames.
	var chain: int = ended - pressed
	assert_int(chain).override_failure_message("chain %d frames" % chain).is_between(58, 63)
	# Each hit lands in its swing's active window: the first after the 0.05 s startup.
	assert_int(landed[0] - pressed).is_between(3, 6)
	assert_int(landed[1] - landed[0]).is_between(16, 18)  # one light swing (0.28 s) apart
	assert_int(landed[2] - landed[1]).is_between(18, 21)  # 0.23 s of the light swing + the heavy startup


# --- The claw figure and trail ---------------------------------------------------------------------------------

func test_each_swing_shows_the_claw_frames_by_phase_then_the_idle() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var sprite := adrian.get_node(^"Sprite") as AnimatedSprite2D
	await _f.frames(2)
	await _f.tap(&"attack")
	var shown: Array[String] = []
	while adrian.get_state() == Player.State.ATTACK:
		var label := "%s:%d" % [sprite.animation, sprite.frame]
		if shown.is_empty() or shown.back() != label:
			shown.append(label)
		await _f.frames(1)
	assert_array(shown).is_equal(["claw_right:0", "claw_right:1", "claw_right:2"])
	await _f.frames(1)
	assert_str(String(sprite.animation)).is_equal("idle_right")


func test_the_second_swing_mirrors_the_down_row_and_the_figure_leans_into_the_strike() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.DOWN)
	var melee := adrian.get_node(^"Melee") as PlayerMelee
	var sprite := adrian.get_node(^"Sprite") as AnimatedSprite2D
	await _f.frames(2)
	await _f.tap(&"attack")
	await _f.until(func() -> bool: return melee.combo.phase() == MeleeCombo.PHASE_STRIKE, 10)
	await _f.frames(1)
	assert_str(String(sprite.animation)).is_equal("claw_down")
	assert_bool(sprite.flip_h).is_false()
	assert_object(sprite.offset).is_equal(Vector2(-16, -32) + Vector2(0, 1))  # a pixel into the strike
	await _f.tap(&"attack")
	await _f.until(func() -> bool: return melee.combo.step == 2, 30)
	await _f.frames(1)
	assert_bool(sprite.flip_h).override_failure_message("the other hand").is_true()
	assert_int(PlayerMelee.figure_shift(MeleeCombo.PHASE_ANTICIPATION, false)).is_equal(-1)
	assert_int(PlayerMelee.figure_shift(MeleeCombo.PHASE_STRIKE, true)).is_equal(2)


func test_the_trail_sweeps_in_the_strike_lingers_briefly_then_is_gone() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var melee := adrian.get_node(^"Melee") as PlayerMelee
	await _f.frames(2)
	await _f.tap(&"attack")
	var spans: Array[Array] = []
	var phases: Array[int] = []
	while adrian.get_state() == Player.State.ATTACK:
		spans.append(melee.trail_span())
		phases.append(melee.combo.phase())
		await _f.frames(1)
	var strike_frames: int = 0
	var linger_frames: int = 0
	var heads: Array[float] = []
	for i: int in spans.size():
		if phases[i] == MeleeCombo.PHASE_ANTICIPATION:
			assert_array(spans[i]).override_failure_message("a trail before the strike").is_empty()
		elif phases[i] == MeleeCombo.PHASE_STRIKE:
			strike_frames += 1
			assert_float(spans[i][0]).is_equal(0.0)
			heads.append(spans[i][1])
		elif not spans[i].is_empty():
			linger_frames += 1
			assert_float(spans[i][1]).is_equal(1.0)
	assert_int(strike_frames).is_between(5, 7)
	assert_float(heads.back()).is_greater(heads.front())  # the head sweeps on
	assert_int(linger_frames).override_failure_message("follow-through %d frames" % linger_frames).is_between(2, 4)
	assert_array(melee.trail_span()).is_empty()
	assert_int(PlayerMelee.CLAW_RADII.size()).is_equal(3)  # three claw streaks


func test_the_trail_sweeps_the_way_the_hand_moves() -> void:
	# Right: from above to below (clockwise); left mirrors it; down and up rake anticlockwise, and the second swing
	# (the other hand, the rows mirrored) sweeps back. A diagonal faces sideways, as the figure does.
	assert_float(PlayerMelee.sweep_sign(Vector2.RIGHT, 1)).is_equal(1.0)
	assert_float(PlayerMelee.sweep_sign(Vector2.RIGHT, 2)).is_equal(1.0)
	assert_float(PlayerMelee.sweep_sign(Vector2.LEFT, 1)).is_equal(-1.0)
	assert_float(PlayerMelee.sweep_sign(Vector2.DOWN, 1)).is_equal(-1.0)
	assert_float(PlayerMelee.sweep_sign(Vector2.DOWN, 2)).is_equal(1.0)
	assert_float(PlayerMelee.sweep_sign(Vector2.UP, 3)).is_equal(-1.0)
	assert_float(PlayerMelee.sweep_sign(Vector2(1, 1).normalized(), 2)).is_equal(1.0)


# --- Impact and the enemy's reaction ---------------------------------------------------------------------------

func test_a_claw_hit_on_an_enemy_leaves_a_rake_and_crimson_flecks_that_clear() -> void:
	_feedback = CombatFeedback.new()
	_feedback.camera_path = NodePath()
	add_child(_feedback)
	var enemy := BRAWLER.instantiate() as Enemy
	enemy.position = Vector2(300, 100)
	add_child(enemy)
	await _f.frames(1)
	var info := DamageInfo.make(10, Vector2.RIGHT, 90.0, DamageInfo.MELEE)
	info.position = enemy.global_position
	_feedback.on_hit_landed(info, enemy.get_hurtbox())
	var rakes: Array[Node] = _feedback.get_children().filter(func(n: Node) -> bool: return n is ClawImpact)
	var flecks: Array[Node] = _feedback.get_children().filter(
			func(n: Node) -> bool: return n is HitSparks and (n as HitSparks).color == CombatFeedback.PLAYER_SPARK)
	assert_int(rakes.size()).is_equal(1)
	assert_int(flecks.size()).is_equal(1)
	assert_int((flecks[0] as HitSparks).alive_count()).is_equal(CombatFeedback.CLAW_FLECKS)
	var rake := rakes[0] as ClawImpact
	# M14 §4G F1: on the struck side, STRUCK_SIDE px back toward Adrian from the body's middle.
	assert_object(rake.global_position).is_equal(enemy.global_position + CombatFeedback.CLAW_BODY
			- Vector2.RIGHT * CombatFeedback.STRUCK_SIDE)
	for at: Vector2 in rake.pixels():
		assert_object(at).is_equal(at.floor())
	assert_int(rake.pixels().size()).is_between(12, 15)  # three marks of 5 px
	_feedback.hit_stop.end()
	var rake_id: int = rake.get_instance_id()
	await _f.until(func() -> bool: return not is_instance_id_valid(rake_id), 30)
	assert_bool(is_instance_id_valid(rake_id)).is_false()
	# A hit not from the claws (the M8 bolt's delivery was the other one until §4C G2 removed it) and a hit on
	# Adrian leave no rake.
	var other := DamageInfo.make(20, Vector2.RIGHT, 0.0, DamageInfo.ENEMY_MELEE, true)
	_feedback.on_hit_landed(other, enemy.get_hurtbox())
	_feedback.hit_stop.end()
	assert_int(_feedback.get_children().filter(func(n: Node) -> bool: return n is ClawImpact).size()).is_equal(0)


func test_an_enemy_struck_by_the_claws_flinches_and_is_knocked_back() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var enemy := BRAWLER.instantiate() as Enemy
	enemy.position = Vector2(114, 100)
	add_child(enemy)
	await _f.frames(2)
	var start: Vector2 = enemy.global_position
	await _f.tap(&"attack")
	await _f.until(func() -> bool: return enemy.get_health().current < enemy.get_health().maximum, 15)
	await _f.frames(1)
	assert_bool(enemy.get_visuals().is_flinching()).override_failure_message("no hit reaction").is_true()
	var pushed: float = 0.0
	for i: int in 12:  # the light knockback, 90 px/s slowing at 900 px/s², carries it about 4.5 px
		pushed = maxf(pushed, enemy.global_position.x - start.x)
		await _f.frames(1)
	assert_float(pushed).override_failure_message("knockback %.1f px" % pushed).is_between(2.0, 8.0)
	assert_int(adrian.get_state()).is_not_equal(Player.State.DEAD)

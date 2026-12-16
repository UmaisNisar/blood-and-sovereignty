extends GdUnitTestSuite
## M14 §4G F1 (owner brief §4: "distinct impact effects", "directional attack feedback", "clear differentiation between
## ordinary hits, stagger, incapacitation and death"): with the real brawler and the real CombatFeedback, each of the
## four hits says what it did (`DamageInfo.outcome`) and the feedback differs by it: a flinch and a heavy hit keep the
## rake alone; the stagger stops time longer and bursts a ring; the kill stops longest and throws its streaks. The marks
## sit on the struck side (toward the attacker) and the kill's longest streak flies on along the blow.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const HOME := Vector2(200, 200)
const BODY := Vector2(0, -14)

var _world: World
var _feedback: CombatFeedback
var _infos: Array[DamageInfo] = []


func before_test() -> void:
	_world = World.new()
	get_tree().root.add_child(_world)
	_feedback = CombatFeedback.new()
	_feedback.camera_path = NodePath()
	_feedback.now_usec = func() -> int: return 0
	_world.add_child(_feedback)
	_infos.clear()
	EventBus.hit_landed.connect(_on_hit)


func after_test() -> void:
	EventBus.hit_landed.disconnect(_on_hit)
	_feedback.hit_stop.end()
	Engine.time_scale = 1.0
	if is_instance_valid(_world):
		_world.free()


func _on_hit(info: DamageInfo, _hurtbox: Hurtbox) -> void:
	_infos.append(info)
	_feedback.hit_stop.end()  # keep the test's frames running at full speed


func _bursts() -> Array[ImpactBurst]:
	var found: Array[ImpactBurst] = []
	for child: Node in _feedback.get_children():
		if child is ImpactBurst and not child.is_queued_for_deletion():
			found.append(child as ImpactBurst)
	return found


func test_the_four_hits_say_what_they_did_and_read_differently() -> void:
	var enemy := _world.add_brawler(HOME)  # Health 50; staggers at 15 or less
	var player := _world.add_player(HOME + Vector2(300, 0))
	player.targetable = false
	var hitbox := _world.add_hitbox(HOME + BODY, Vector2(12, 12))
	await _world.frames(2)
	assert_bool(await _world.swing(hitbox, 10)).is_true()
	assert_bool(await _world.swing(hitbox, 10, true)).is_true()
	assert_array(_bursts()).override_failure_message("an ordinary or heavy hit has no burst").is_empty()
	assert_bool(await _world.swing(hitbox, 20)).is_true()
	var stagger_bursts := _bursts()
	assert_bool(await _world.swing(hitbox, 20)).is_true()
	var outcomes: Array[StringName] = []
	for info: DamageInfo in _infos:
		outcomes.append(info.outcome)
	assert_array(outcomes).is_equal([DamageInfo.OUTCOME_FLINCH, DamageInfo.OUTCOME_HURT, DamageInfo.OUTCOME_STAGGER,
			DamageInfo.OUTCOME_KILL])
	assert_bool(enemy.is_defeated()).is_true()
	# Hit-stop grows with what the hit did.
	var stops: Array[float] = []
	for info: DamageInfo in _infos:
		stops.append(CombatFeedback.hit_stop_seconds(info))
	assert_array(stops).is_equal([CombatFeedback.HIT_STOP_SECONDS, CombatFeedback.HEAVY_HIT_STOP_SECONDS,
			CombatFeedback.STAGGER_HIT_STOP_SECONDS, CombatFeedback.KILL_HIT_STOP_SECONDS])
	assert_bool(CombatFeedback.KILL_HIT_STOP_SECONDS > CombatFeedback.STAGGER_HIT_STOP_SECONDS).is_true()
	assert_bool(CombatFeedback.STAGGER_HIT_STOP_SECONDS > CombatFeedback.HEAVY_HIT_STOP_SECONDS).is_true()
	# The stagger burst a ring, the kill its streaks; both on the struck side.
	assert_int(stagger_bursts.size()).is_equal(1)
	assert_int(stagger_bursts[0].kind).is_equal(ImpactBurst.Kind.STAGGER)
	var kinds: Array[int] = []
	for burst: ImpactBurst in _bursts():
		kinds.append(burst.kind)
	assert_array(kinds).contains([ImpactBurst.Kind.KILL])
	var kill: ImpactBurst = _bursts().filter(func(b: ImpactBurst) -> bool: return b.kind == ImpactBurst.Kind.KILL)[0]
	var struck: Vector2 = CombatFeedback.struck_point(_infos[3])
	assert_vector(kill.global_position).is_equal(PixelCamera.px(struck))
	assert_float(struck.x).override_failure_message("the struck side faces the attacker (from the left)") \
			.is_less(_infos[3].position.x)


func test_the_kill_flies_on_along_the_blow_and_every_burst_is_whole_pixels_and_clears() -> void:
	for kind: ImpactBurst.Kind in [ImpactBurst.Kind.STAGGER, ImpactBurst.Kind.KILL, ImpactBurst.Kind.DUST,
			ImpactBurst.Kind.EVADE, ImpactBurst.Kind.BREAK]:
		var burst := ImpactBurst.spawn(_world, Vector2(100.4, 50.6), Vector2.RIGHT, kind)
		for age: float in [0.0, 0.05, 0.12, 0.2]:
			for at: Vector2 in burst.pixels(age):
				assert_vector(at).is_equal(at.floor())
		assert_int(burst.pixels(0.1).size()).override_failure_message("kind %d draws nothing" % kind).is_greater(2)
		burst.queue_free()
	var kill := ImpactBurst.new()
	kill.kind = ImpactBurst.Kind.KILL
	kill.direction = Vector2.RIGHT
	var ahead: float = 0.0
	var behind: float = 0.0
	for at: Vector2 in kill.pixels(0.2):
		ahead = maxf(ahead, at.x)
		behind = minf(behind, at.x)
	assert_float(ahead).override_failure_message("the kill's longest streak runs on along the blow") \
			.is_greater(-behind + 2.0)
	kill.free()
	var spawned := ImpactBurst.spawn(_world, Vector2.ZERO, Vector2.RIGHT, ImpactBurst.Kind.STAGGER)
	var id: int = spawned.get_instance_id()
	await _world.frames_until(func() -> bool: return not is_instance_id_valid(id), 60)
	assert_bool(is_instance_id_valid(id)).override_failure_message("nothing stays on the ground (Q-37)").is_false()


func test_a_hit_on_adrian_has_no_outcome_burst() -> void:
	var info := DamageInfo.make(15, Vector2.RIGHT, 0.0, DamageInfo.ENEMY_MELEE)
	info.outcome = DamageInfo.OUTCOME_KILL  # even if something said so, a hit on the player gets the player's look
	var player := _world.add_player(HOME)
	await _world.frames(1)
	_feedback.on_hit_landed(info, player.hurtbox)
	assert_array(_bursts()).is_empty()

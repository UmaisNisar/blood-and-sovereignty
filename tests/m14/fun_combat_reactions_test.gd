extends GdUnitTestSuite
## M14 §4G F1 (owner brief §4: "enemy recoil, stagger, loss of balance, recovery and death reactions", "enemy attack
## telegraphs and punishable openings", "clear differentiation between ... incapacitation and death"), with the real
## brawler scene and the Sable keeper's frames:
## - a death is thrown along the killing blow and lands (dust, `fell(false)`); a feed's victim sags where it stood,
##   head toward Adrian, stays pale and breathes (`fell(true)`, no dust): two different bodies (get_down_kind);
## - the wind-up's last moment turns the telegraph, the strike shows its slash, and the opening after it holds the
##   spent strike (with the Senses tell) and eases back upright over the window.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const KEEPER_FRAMES := "res://actors/enemies/sable_hold_keeper_frames.tres"
const S := EnemyBrain.State
const K := EnemyFallLook.Kind
const HOME := Vector2(200, 200)
const BODY := Vector2(0, -14)

var _world: World
var _senses: EnhancedSenses = null


func before_test() -> void:
	_world = World.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	if is_instance_valid(_world):
		_world.free()
	if is_instance_valid(_senses):
		_senses.free()


# --- The two falls, pure ------------------------------------------------------------------------------------

func test_a_death_is_thrown_along_the_blow_and_a_drained_body_sags_in_place() -> void:
	var facing := Vector2.LEFT
	var blow := Vector2.LEFT  # struck from the right
	var reel: Dictionary = EnemyFallLook.pose(K.DEATH, 0.08, blow, facing)
	assert_int(reel["stage"]).is_equal(EnemyFallLook.Stage.REEL)
	assert_int(reel["lean"]).override_failure_message("thrown the blow's way").is_less(0)
	var down: Dictionary = EnemyFallLook.pose(K.DEATH, 1.0, blow, facing)
	assert_bool(down["lying"]).is_true()
	assert_bool(down["head_right"]).override_failure_message("the head lies along the blow").is_false()
	assert_float((down["offset"] as Vector2).x).override_failure_message("knocked on along the blow").is_less(0.0)
	var toward_adrian := Vector2.RIGHT
	var sag: Dictionary = EnemyFallLook.pose(K.DRAIN, 0.15, toward_adrian, facing)
	assert_int(sag["lean"]).override_failure_message("a sag, no throw").is_equal(0)
	assert_float((sag["offset"] as Vector2).y).override_failure_message("knees first").is_greater(0.0)
	var lying: Dictionary = EnemyFallLook.pose(K.DRAIN, 1.0, toward_adrian, facing)
	assert_bool(lying["lying"]).is_true()
	assert_bool(lying["head_right"]).override_failure_message("the drained head lies toward Adrian").is_true()
	assert_float((lying["offset"] as Vector2).x).override_failure_message("no slide: it sank where it stood").is_equal(0.0)
	# It breathes once down: a 1 px rise within each breath period; a death never does.
	var rises: Array[float] = []
	var still: Array[float] = []
	var t: float = EnemyFallLook.fall_seconds(K.DRAIN)
	while t < EnemyFallLook.fall_seconds(K.DRAIN) + EnemyFallLook.BREATH_PERIOD:
		rises.append((EnemyFallLook.pose(K.DRAIN, t, toward_adrian, facing)["offset"] as Vector2).y)
		still.append((EnemyFallLook.pose(K.DEATH, t + 0.2, blow, facing)["offset"] as Vector2).y)
		t += 0.05
	assert_bool(rises.has(-1.0) and rises.has(0.0)).override_failure_message("no breath: %s" % [rises]).is_true()
	assert_bool(still.all(func(y: float) -> bool: return y == still[0])).override_failure_message("the dead lie still") \
			.is_true()
	for kind: K in [K.DEATH, K.DRAIN]:
		var at: float = 0.0
		while at < 1.0:
			var pose: Dictionary = EnemyFallLook.pose(kind, at, Vector2(0.6, 0.8), facing)
			var offset: Vector2 = pose["offset"]
			assert_vector(offset).is_equal(offset.floor())
			at += 0.02


## QA S3: the drained body reads at 1×: drawn only in the pale ramp, the outline and the empty pixels kept, and on
## average much lighter and greyer than the living figure.
func test_the_drained_palette_is_pale_on_palette_and_keeps_the_outline() -> void:
	var frames := load(KEEPER_FRAMES) as SpriteFrames
	var source: Image = frames.get_frame_texture(&"defeated", 0).get_image()
	source.decompress()
	source.convert(Image.FORMAT_RGBA8)
	var drained: Image = EnemyFallLook.drained_image(source)
	var light := [0.0, 0.0]
	var saturation := [0.0, 0.0]
	var coloured: int = 0
	for y: int in source.get_height():
		for x: int in source.get_width():
			var before: Color = source.get_pixel(x, y)
			var after: Color = drained.get_pixel(x, y)
			if before.a < 0.5:
				assert_float(after.a).is_less(0.5)
				continue
			if before.is_equal_approx(EnemyFallLook.OUTLINE):
				assert_object(after).is_equal(before)
				continue
			assert_bool(EnemyFallLook.DRAIN_RAMP.any(func(c: Color) -> bool: return c.is_equal_approx(after))) \
					.override_failure_message("off the ramp at %d,%d" % [x, y]).is_true()
			light[0] += before.get_luminance()
			light[1] += after.get_luminance()
			saturation[0] += before.s
			saturation[1] += after.s
			coloured += 1
	assert_int(coloured).is_greater(20)
	assert_float(light[1] / coloured).override_failure_message("not paler").is_greater(light[0] / coloured + 0.12)
	assert_float(saturation[1] / coloured).override_failure_message("not drained of colour") \
			.is_less(saturation[0] / coloured * 0.5)


# --- The two falls, in the scene -----------------------------------------------------------------------------

func test_a_killed_enemy_falls_lands_with_dust_and_lies_dead() -> void:
	var enemy := _world.add_brawler(HOME, {"frames": load(KEEPER_FRAMES)})
	var player := _world.add_player(HOME + Vector2(300, 0))
	player.targetable = false
	var landings: Array[bool] = []
	enemy.fell.connect(func(drained: bool) -> void: landings.append(drained))
	await _world.frames(2)
	assert_bool(await _world.swing(_world.add_hitbox(HOME + BODY, Vector2(12, 12)), 60)).is_true()
	assert_bool(enemy.is_defeated()).is_true()
	assert_bool(enemy.get_visuals().is_falling()).override_failure_message("a death is a fall, not a cut").is_true()
	assert_str(String(enemy.get_down_kind())).is_equal(String(Enemy.DOWN_DEAD))
	await _world.frames_until(func() -> bool: return not landings.is_empty(), 60)
	assert_array(landings).is_equal([false])
	var dust: Array[Node] = _world.get_children().filter(func(n: Node) -> bool:
			return n is ImpactBurst and (n as ImpactBurst).kind == ImpactBurst.Kind.DUST)
	assert_int(dust.size()).override_failure_message("a body landing raises dust").is_equal(1)
	assert_bool(enemy.get_visuals().is_drained_look()).override_failure_message("a death keeps its colours").is_false()
	assert_bool(enemy.get_sprite().flip_h).override_failure_message("struck rightward, its head lies right").is_true()


func test_a_drained_enemy_sags_lies_pale_and_breathes_and_raises_no_dust() -> void:
	var enemy := _world.add_brawler(HOME, {"frames": load(KEEPER_FRAMES)})
	var feeder := _world.add_player(HOME + Vector2(-14, 0))
	feeder.targetable = false
	var landings: Array[bool] = []
	enemy.fell.connect(func(drained: bool) -> void: landings.append(drained))
	await _world.frames(2)
	assert_bool(enemy.get_feedable().begin(feeder)).is_true()
	assert_bool(enemy.get_feedable().finish()).is_true()
	assert_str(String(enemy.get_down_kind())).is_equal(String(Enemy.DOWN_DRAINED))
	assert_bool(enemy.get_visuals().is_drained_look()).override_failure_message("drained of colour").is_true()
	var start: Vector2 = enemy.get_sprite().offset
	await _world.frames_until(func() -> bool: return not landings.is_empty(), 60)
	assert_array(landings).is_equal([true])
	assert_bool(enemy.get_sprite().flip_h).override_failure_message("its head lies toward Adrian (on the left)") \
			.is_false()
	assert_array(_world.get_children().filter(func(n: Node) -> bool: return n is ImpactBurst)) \
			.override_failure_message("a drained body sinks; no dust").is_empty()
	assert_float(enemy.get_sprite().offset.x).is_equal(start.x)
	var ys: Dictionary[float, bool] = {}
	for i: int in ceili(EnemyFallLook.BREATH_PERIOD * 60.0) + 4:
		ys[enemy.get_sprite().offset.y] = true
		await _world.frames(1)
	assert_int(ys.size()).override_failure_message("the drained body breathes").is_equal(2)


# --- The telegraph and the opening ---------------------------------------------------------------------------

func test_the_last_moment_the_strike_and_the_opening_read_in_turn() -> void:
	_senses = EnhancedSenses.new()
	_senses.transition_check = func() -> bool: return false
	get_tree().root.add_child(_senses)
	var player := _world.add_player(HOME + Vector2(16, 0))
	player.health.set_invulnerable(&"test", true)
	var enemy := _world.add_brawler(HOME, {"frames": load(KEEPER_FRAMES)})
	await _world.frames(2)
	await _world.frames_until(func() -> bool: return enemy.get_state() == S.WIND_UP, 30)
	var telegraph := enemy.get_telegraph()
	assert_bool(telegraph.visible).is_true()
	assert_bool(telegraph.is_late()).override_failure_message("steady at the wind-up's start").is_false()
	var late_seen: Array[float] = []
	while enemy.get_state() == S.WIND_UP:
		if telegraph.is_late():
			late_seen.append(enemy.get_brain().time_left())
		await _world.frames(1)
	assert_bool(late_seen.is_empty()).override_failure_message("no last-moment look").is_false()
	assert_float(late_seen[0]).is_less_equal(StrikeTelegraph.LATE_SECONDS + 0.001)
	assert_int(enemy.get_state()).is_equal(S.ATTACK)
	assert_bool(telegraph.visible and telegraph.slash).override_failure_message("the strike's slash").is_true()
	assert_bool(telegraph.slash_pixels().size() > 4).is_true()
	await _world.frames_until(func() -> bool: return enemy.get_state() == S.RECOVER, 20)
	assert_bool(telegraph.visible).override_failure_message("the slash goes with the strike").is_false()
	assert_str(String(enemy.get_visuals().get_pose())).is_equal(String(EnemyVisuals.OPEN))
	assert_int(_senses.get_rims(enemy).size()).override_failure_message("the opening carries the Senses tell") \
			.is_equal(1)
	var first: Vector2 = enemy.get_visuals().get_open_offset()
	assert_float(first.length()).override_failure_message("thrown along the spent strike").is_greater(0.0)
	await _world.frames(int(enemy.recover_seconds * 60.0 * 0.8))
	if enemy.get_state() == S.RECOVER:
		assert_float(enemy.get_visuals().get_open_offset().length()).override_failure_message("easing back upright") \
				.is_less(first.length())
	await _world.frames_until(func() -> bool: return enemy.get_state() != S.RECOVER, 30)
	assert_str(String(enemy.get_visuals().get_pose())).is_not_equal(String(EnemyVisuals.OPEN))
	assert_object(enemy.get_visuals().get_open_offset()).is_equal(Vector2.ZERO)

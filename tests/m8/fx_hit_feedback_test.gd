extends GdUnitTestSuite
## Combat feedback (M8 plan D5, D15; Art Bible §8.3): HitStop lowers Engine.time_scale once, never stacks and
## always puts back exactly the value it replaced; HitFlash restores each visual's own material (also after a
## second hit mid-flash, and survives the visual being freed); CombatFeedback follows EventBus.hit_landed with
## a flash, hit-stop on hits the player lands, shake on hits to the player and heavy hits, and 1×1 sparks; it
## restores time_scale when a menu opens, when the tree is paused and when it leaves the tree. Time is a fake
## clock except in the one real-time test, which waits for the condition, not a fixed sleep.

const MS := 1000
const TIMEOUT_FRAMES := 300


## Stands in for WorldCamera: records shakes.
class FakeCamera:
	extends Node
	var shake_enabled: bool = true
	var shakes: Array[Array] = []

	func shake(strength_px: int, seconds: float) -> void:
		shakes.append([strength_px, seconds])


var _now: int = 1000000
var _feedback: CombatFeedback
var _camera: FakeCamera
var _saved_scale: float = 1.0


func before_test() -> void:
	_saved_scale = Engine.time_scale
	Engine.time_scale = 1.0
	_now = 1000000
	_camera = FakeCamera.new()
	add_child(_camera)
	_feedback = CombatFeedback.new()
	_feedback.camera_path = _camera.get_path()
	_feedback.now_usec = func() -> int: return _now
	add_child(_feedback)


func after_test() -> void:
	if is_instance_valid(_feedback):
		_feedback.free()
	_camera.free()
	get_tree().paused = false
	assert_float(Engine.time_scale).override_failure_message("time_scale left at %f" % Engine.time_scale).is_equal(1.0)
	Engine.time_scale = _saved_scale


## A hurtbox on the player's side (listens for enemy hits) or an enemy's, with a Health and a sprite.
func _hurtbox(on_player: bool) -> Hurtbox:
	var actor: Node2D = auto_free(Node2D.new())
	var health := Health.new()
	health.name = "Health"
	actor.add_child(health)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	actor.add_child(sprite)
	var hurtbox := Hurtbox.new()
	hurtbox.hit_mask = CombatLayers.ENEMY_HIT if on_player else CombatLayers.PLAYER_HIT
	hurtbox.flash_visual = ^"../Sprite"
	actor.add_child(hurtbox)
	add_child(actor)
	return hurtbox


func _info(heavy: bool = false) -> DamageInfo:
	var info := DamageInfo.make(10, Vector2.RIGHT, 100.0, DamageInfo.MELEE, heavy)
	info.position = Vector2(100.4, 50.6)
	return info


func _sparks() -> Array[HitSparks]:
	var found: Array[HitSparks] = []
	for child: Node in _feedback.get_children():
		if child is HitSparks and not child.is_queued_for_deletion():
			found.append(child as HitSparks)
	return found


# --- HitStop --------------------------------------------------------------------------------------------

func test_hit_stop_lowers_time_scale_and_restores_exactly_one() -> void:
	var stop := HitStop.new()
	stop.begin(0.05, 0)
	assert_float(Engine.time_scale).is_equal_approx(HitStop.SCALE, 0.0001)
	assert_bool(stop.update(49 * MS)).is_true()
	assert_bool(stop.update(50 * MS)).is_false()
	assert_float(Engine.time_scale).is_equal(1.0)


func test_hit_stop_never_stacks_and_extends_to_the_later_end() -> void:
	var stop := HitStop.new()
	stop.begin(0.05, 0)
	stop.begin(0.08, 20 * MS)  # ends at 100 ms
	stop.begin(0.01, 30 * MS)  # earlier end: no change
	assert_float(Engine.time_scale).is_equal_approx(HitStop.SCALE, 0.0001)  # lowered once, not twice
	assert_int(stop.get_end_usec()).is_equal(100 * MS)
	assert_bool(stop.update(99 * MS)).is_true()
	stop.update(100 * MS)
	assert_float(Engine.time_scale).is_equal(1.0)


func test_hit_stop_restores_the_value_it_replaced() -> void:
	Engine.time_scale = 0.5
	var stop := HitStop.new()
	stop.begin(0.05, 0)
	stop.begin(0.05, 10 * MS)
	assert_float(Engine.time_scale).is_equal_approx(0.5 * HitStop.SCALE, 0.0001)
	stop.end()
	assert_float(Engine.time_scale).is_equal(0.5)
	stop.end()  # a second end changes nothing
	assert_float(Engine.time_scale).is_equal(0.5)
	Engine.time_scale = 1.0


# --- HitFlash -------------------------------------------------------------------------------------------

func test_a_flash_swaps_the_material_and_restores_the_original() -> void:
	var sprite: Sprite2D = auto_free(Sprite2D.new())
	var own := CanvasItemMaterial.new()
	sprite.material = own
	sprite.modulate = Color(0.5, 0.6, 0.7, 0.8)
	var flash := HitFlash.new()
	flash.start(sprite, Color.WHITE, 0.08, 0)
	assert_object(sprite.material).is_same(flash.material_for(Color.WHITE))
	flash.update(79 * MS)
	assert_bool(flash.is_flashing(sprite)).is_true()
	flash.update(80 * MS)
	assert_object(sprite.material).is_same(own)
	assert_that(sprite.modulate).is_equal(Color(0.5, 0.6, 0.7, 0.8))
	assert_int(flash.flashing_count()).is_equal(0)


func test_a_second_hit_mid_flash_extends_it_and_still_restores_the_original() -> void:
	var sprite: AnimatedSprite2D = auto_free(AnimatedSprite2D.new())
	var flash := HitFlash.new()
	flash.start(sprite, Color.WHITE, 0.08, 0)
	flash.start(sprite, Color.RED, 0.08, 50 * MS)  # now flashing red until 130 ms
	assert_object(sprite.material).is_same(flash.material_for(Color.RED))
	flash.update(100 * MS)
	assert_bool(flash.is_flashing(sprite)).is_true()
	flash.update(130 * MS)
	assert_object(sprite.material).is_null()  # its own material: none, never the flash one


func test_a_visual_freed_mid_flash_is_forgotten() -> void:
	var sprite := Sprite2D.new()
	var kept: Sprite2D = auto_free(Sprite2D.new())
	var flash := HitFlash.new()
	flash.start(sprite, Color.WHITE, 0.08, 0)
	flash.start(kept, Color.WHITE, 0.08, 0)
	sprite.free()
	flash.update(10 * MS)
	assert_int(flash.flashing_count()).is_equal(1)
	flash.restore_all()
	assert_object(kept.material).is_null()
	flash.start(null, Color.WHITE, 0.08, 0)
	assert_int(flash.flashing_count()).is_equal(0)


# --- CombatFeedback -------------------------------------------------------------------------------------

func test_a_hit_on_an_enemy_flashes_white_stops_time_and_sparks_without_shaking() -> void:
	var hurtbox := _hurtbox(false)
	var sprite := hurtbox.get_flash_visual() as Sprite2D
	EventBus.hit_landed.emit(_info(), hurtbox)
	assert_object(sprite.material).is_same(_feedback.flash.material_for(CombatFeedback.ENEMY_FLASH))
	assert_float(Engine.time_scale).is_equal_approx(HitStop.SCALE, 0.0001)
	assert_int(_feedback.hit_stop.get_end_usec() - _now).is_equal(int(CombatFeedback.HIT_STOP_SECONDS * 1000000.0))
	assert_array(_camera.shakes).is_empty()
	var sparks := _sparks()
	# M14 F9: a claw (melee) hit on an enemy also throws a few Crimson 4 flecks (and a ClawImpact rake).
	assert_int(sparks.size()).is_equal(2)
	assert_that(sparks[1].color).is_equal(CombatFeedback.PLAYER_SPARK)
	assert_int(sparks[1].alive_count()).is_equal(CombatFeedback.CLAW_FLECKS)
	assert_int(sparks[0].alive_count()).is_equal(CombatFeedback.ENEMY_SPARKS)
	assert_that(sparks[0].color).is_equal(CombatFeedback.ENEMY_SPARK)
	assert_vector(sparks[0].global_position).is_equal(Vector2(100, 51))
	_now += 80 * MS
	_feedback.update()
	assert_object(sprite.material).is_null()
	assert_float(Engine.time_scale).is_equal(1.0)


func test_a_heavy_hit_on_an_enemy_stops_longer_and_shakes_a_little() -> void:
	EventBus.hit_landed.emit(_info(true), _hurtbox(false))
	assert_int(_feedback.hit_stop.get_end_usec() - _now).is_equal(
			int(CombatFeedback.HEAVY_HIT_STOP_SECONDS * 1000000.0))
	assert_array(_camera.shakes).is_equal([[CombatFeedback.HEAVY_SHAKE_PX, CombatFeedback.HEAVY_SHAKE_SECONDS]])
	_now += 79 * MS
	_feedback.update()
	assert_float(Engine.time_scale).is_less(1.0)
	_now += 1 * MS
	_feedback.update()
	assert_float(Engine.time_scale).is_equal(1.0)


func test_a_hit_on_the_player_flashes_crimson_and_shakes_without_hit_stop() -> void:
	var hurtbox := _hurtbox(true)
	EventBus.hit_landed.emit(_info(), hurtbox)
	assert_object((hurtbox.get_flash_visual() as Sprite2D).material).is_same(
			_feedback.flash.material_for(CombatFeedback.PLAYER_FLASH))
	assert_float(Engine.time_scale).is_equal(1.0)
	assert_array(_camera.shakes).is_equal([[CombatFeedback.PLAYER_SHAKE_PX, CombatFeedback.PLAYER_SHAKE_SECONDS]])
	assert_that(_sparks()[0].color).is_equal(CombatFeedback.PLAYER_SPARK)


func test_hits_in_a_row_never_stack_hit_stop() -> void:
	var hurtbox := _hurtbox(false)
	for i: int in 5:
		EventBus.hit_landed.emit(_info(i == 4), hurtbox)
		_now += 10 * MS
		_feedback.update()
	assert_float(Engine.time_scale).is_equal_approx(HitStop.SCALE, 0.0001)
	_now += 200 * MS
	_feedback.update()
	assert_float(Engine.time_scale).is_equal(1.0)


func test_a_menu_opening_ends_hit_stop_at_once() -> void:
	EventBus.hit_landed.emit(_info(true), _hurtbox(false))
	EventBus.menu_opened.emit(&"pause")
	assert_float(Engine.time_scale).is_equal(1.0)
	EventBus.menu_closed.emit(&"pause")


func test_a_paused_tree_ends_hit_stop_at_once() -> void:
	EventBus.hit_landed.emit(_info(true), _hurtbox(false))
	get_tree().paused = true
	_feedback.update()
	assert_float(Engine.time_scale).is_equal(1.0)
	get_tree().paused = false


func test_leaving_the_tree_restores_time_scale_and_every_flash() -> void:
	var hurtbox := _hurtbox(false)
	var sprite := hurtbox.get_flash_visual() as Sprite2D
	var own := CanvasItemMaterial.new()
	sprite.material = own
	EventBus.hit_landed.emit(_info(true), hurtbox)
	_feedback.free()
	assert_float(Engine.time_scale).is_equal(1.0)
	assert_object(sprite.material).is_same(own)
	EventBus.hit_landed.emit(_info(true), hurtbox)  # disconnected: nothing happens
	assert_float(Engine.time_scale).is_equal(1.0)


func test_a_hurtbox_with_no_flash_visual_still_gets_the_rest() -> void:
	var hurtbox := _hurtbox(false)
	hurtbox.flash_visual = NodePath()
	EventBus.hit_landed.emit(_info(), hurtbox)
	assert_int(_feedback.flash.flashing_count()).is_equal(0)
	assert_float(Engine.time_scale).is_less(1.0)
	assert_int(_sparks().size()).is_equal(2)  # the sparks and (M14 F9) the claw's crimson flecks


func test_in_real_time_hit_stop_and_the_flash_end_by_themselves() -> void:
	_feedback.now_usec = Callable()  # the real clock
	var hurtbox := _hurtbox(false)
	var sprite := hurtbox.get_flash_visual() as Sprite2D
	EventBus.hit_landed.emit(_info(true), hurtbox)
	assert_float(Engine.time_scale).is_less(1.0)
	var frames: int = 0
	while (Engine.time_scale != 1.0 or sprite.material != null) and frames < TIMEOUT_FRAMES:
		await get_tree().process_frame
		frames += 1
	assert_float(Engine.time_scale).is_equal(1.0)
	assert_object(sprite.material).is_null()
	assert_int(frames).is_less(TIMEOUT_FRAMES)


# --- HitSparks ------------------------------------------------------------------------------------------

func test_sparks_are_whole_pixels_and_free_themselves() -> void:
	var sparks := HitSparks.spawn(self, Vector2(10.5, 20.2), Color.WHITE, 5, Vector2.ZERO)
	assert_vector(sparks.global_position).is_equal(Vector2(11, 20))
	assert_float(sparks.scale.x).is_equal(1.0)
	var frames: int = 0
	while is_instance_valid(sparks) and frames < TIMEOUT_FRAMES:
		for drawn: Vector2 in sparks.drawn_positions():
			assert_bool(drawn == drawn.floor()).override_failure_message(str(drawn)).is_true()
		await get_tree().process_frame
		frames += 1
	assert_bool(is_instance_valid(sparks)).is_false()
	assert_int(frames).is_less(TIMEOUT_FRAMES)

extends GdUnitTestSuite
## Enhanced Senses' world components, M14 (plan E12; agent B3):
## - SensesTrail: marks along the path at a fixed spacing and pattern, drawn on the rim layer only while Senses
##   is on and the trail is visible, never under a character;
## - SensesReveal `stays_found`: hidden and unusable until Adrian senses it from close by; then it stays shown
##   and usable with Senses off, applies its consequence once, and a recorded flag keeps it found;
## - kinds: evidence (CLUE) crimson with particles, an interactable that matters (KEY) Candle 5 without; a KEY
##   character is outlined live, not rimmed, and only while Senses is on; ordinary props get nothing.

const HATCH_FLAG := &"flag_slice_found_hatch"
const HATCH_CONSEQUENCE := &"csq_slice_found_hatch"

var _senses: EnhancedSenses
var _world: Node2D
var _player: Node2D


func before_test() -> void:
	GameState.reset()
	_senses = EnhancedSenses.new()
	_senses.transition_check = func() -> bool: return false
	get_tree().root.add_child(_senses)
	_world = Node2D.new()
	get_tree().root.add_child(_world)
	_player = Node2D.new()
	_player.add_to_group(&"player")
	_player.position = Vector2(500, 500)
	_world.add_child(_player)


func after_test() -> void:
	_world.free()
	_senses.free()
	GameState.reset()


static func _sprite(size: Vector2i = Vector2i(8, 8)) -> Sprite2D:
	var sprite := Sprite2D.new()
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	sprite.texture = ImageTexture.create_from_image(image)
	return sprite


func _set_senses(on: bool) -> void:
	_senses.set_active(on, true)
	_senses._process(0.0)


func _frame() -> void:
	await get_tree().process_frame


# --- SensesTrail -------------------------------------------------------------------------------------------

func test_trail_marks_follow_the_path_at_the_spacing() -> void:
	var path := PackedVector2Array([Vector2(0, 0), Vector2(30, 0), Vector2(30, 12)])
	var drops := SensesTrail.build_marks(path, 6.0, SensesTrail.Style.DROPS)
	assert_int(drops.size()).is_equal(8)  # 42 px of path: marks at 0, 6, ... 42
	assert_object((drops[0][0] as Rect2).position).is_equal(Vector2(0, 0))
	assert_object((drops[5][0] as Rect2).position).is_equal(Vector2(30, -1))  # the corner, stepped aside
	assert_object((drops[6][0] as Rect2).position).is_equal(Vector2(29, 6))  # down the second leg
	assert_object((drops[7][0] as Rect2).position).is_equal(Vector2(30, 12))
	assert_object(drops[2][1]).is_equal(SensesTrail.CRIMSON_3)
	assert_object(drops[1][1]).is_equal(SensesTrail.CRIMSON_4)
	assert_array(SensesTrail.build_marks(path, 6.0, SensesTrail.Style.DROPS)).is_equal(drops)
	var drag := SensesTrail.build_marks(path, 6.0, SensesTrail.Style.DRAG)
	assert_int(drag.size()).is_equal(32)  # two streaks of two pixels per step
	assert_array(SensesTrail.build_marks(PackedVector2Array([Vector2.ZERO]), 6.0, SensesTrail.Style.DROPS)).is_empty()


func test_a_trail_shows_only_under_senses_and_only_while_visible() -> void:
	var trail := SensesTrail.new()
	trail.points = PackedVector2Array([Vector2(0, 0), Vector2(40, 0)])
	_world.add_child(trail)
	await _frame()
	assert_bool(trail.is_shown()).override_failure_message("drawn with Senses off").is_false()
	_set_senses(true)
	await _frame()
	assert_bool(trail.is_shown()).is_true()
	trail.hide()  # what a PresenceCondition child does
	await _frame()
	assert_bool(trail.is_shown()).is_false()
	trail.show()
	_set_senses(false)
	await _frame()
	assert_bool(trail.is_shown()).is_false()


func test_a_mark_under_a_character_is_not_drawn() -> void:
	var body: Array[Rect2] = [Rect2(-6, -32, 12, 32)]
	assert_bool(SensesTrail._covered(Vector2(0, -1), body)).is_true()
	assert_bool(SensesTrail._covered(Vector2(0, 4), body)).is_false()


# --- SensesReveal: hidden entrances ---------------------------------------------------------------------------

func _latch(stays_found: bool, flag: StringName = &"", consequence: StringName = &"") -> Node2D:
	var latch := _sprite()
	latch.position = Vector2(100, 100)
	var use := Interactable.new()
	latch.add_child(use)
	var reveal := SensesReveal.new()
	reveal.name = "SensesReveal"
	reveal.stays_found = stays_found
	reveal.find_radius = 48.0
	reveal.found_flag = flag
	reveal.found_consequence = consequence
	latch.add_child(reveal)
	_world.add_child(latch)
	return latch


static func _usable(latch: Node2D) -> bool:
	return latch.visible and (latch.get_child(0) as Interactable).enabled


func test_a_plain_reveal_is_still_the_m7_clue() -> void:
	var latch := _latch(false)
	await _frame()
	assert_bool(_usable(latch)).is_false()
	_player.position = latch.position
	_set_senses(true)
	await _frame()
	assert_bool(_usable(latch)).is_true()
	_set_senses(false)
	await _frame()
	assert_bool(_usable(latch)).override_failure_message("a plain clue hides again").is_false()


func test_a_hidden_entrance_is_found_only_from_close_by_and_then_stays() -> void:
	var latch := _latch(true, HATCH_FLAG, HATCH_CONSEQUENCE)
	var reveal := latch.get_node(^"SensesReveal") as SensesReveal
	await _frame()
	assert_bool(_usable(latch)).is_false()
	_player.position = latch.position + Vector2(60, 0)
	_set_senses(true)
	await _frame()
	assert_bool(_usable(latch)).override_failure_message("revealed while Senses is on").is_true()
	assert_bool(reveal.is_found()).override_failure_message("found from too far").is_false()
	_set_senses(false)
	await _frame()
	assert_bool(_usable(latch)).is_false()
	_player.position = latch.position + Vector2(40, 0)
	await _frame()
	assert_bool(reveal.is_found()).override_failure_message("found with Senses off").is_false()
	_set_senses(true)
	await _frame()
	assert_bool(reveal.is_found()).is_true()
	assert_bool(GameState.has_flag(HATCH_FLAG)).override_failure_message("consequence applied").is_true()
	_set_senses(false)
	await _frame()
	assert_bool(_usable(latch)).override_failure_message("stays usable once found").is_true()


func test_a_recorded_flag_keeps_it_found_in_a_new_visit() -> void:
	GameState.set_flag(HATCH_FLAG)
	var latch := _latch(true, HATCH_FLAG, HATCH_CONSEQUENCE)
	await _frame()
	assert_bool(_usable(latch)).is_true()


func test_found_without_a_flag_lasts_only_this_visit() -> void:
	var latch := _latch(true)
	_player.position = latch.position
	_set_senses(true)
	await _frame()
	_set_senses(false)
	await _frame()
	assert_bool(_usable(latch)).is_true()
	latch.free()
	var again := _latch(true)
	await _frame()
	assert_bool(_usable(again)).is_false()


# --- Kinds: what matters vs evidence vs ordinary ---------------------------------------------------------------

func _marked(kind: SensesRim.Kind, with_component: bool = true) -> Node2D:
	var prop := _sprite()
	if with_component:
		var highlight := SensesHighlight.new()
		highlight.kind = kind
		prop.add_child(highlight)
	_world.add_child(prop)
	return prop


func test_key_and_clue_rims_differ_and_ordinary_props_get_none() -> void:
	var clue := _marked(SensesRim.Kind.CLUE)
	var key := _marked(SensesRim.Kind.KEY)
	var ordinary := _marked(SensesRim.Kind.CLUE, false)
	await _frame()
	_set_senses(true)
	var clue_rims := _senses.get_rims(clue.get_child(0))
	var key_rims := _senses.get_rims(key.get_child(0))
	assert_int(clue_rims.size()).is_equal(1)
	assert_int(key_rims.size()).is_equal(1)
	assert_int(ordinary.get_child_count()).is_equal(0)
	assert_object(clue_rims[0].particles).override_failure_message("evidence sheds particles").is_not_null()
	assert_object(key_rims[0].particles).override_failure_message("a key object sheds none").is_null()
	assert_float(clue_rims[0].rim.modulate.r).is_greater(clue_rims[0].rim.modulate.g * 2.0)  # crimson
	assert_float(key_rims[0].rim.modulate.g).is_greater(0.7)  # Candle: warm, light
	assert_bool(key_rims[0].rim.modulate.is_equal_approx(clue_rims[0].rim.modulate)).is_false()


func test_a_key_character_is_outlined_live_and_only_while_on() -> void:
	var factor := CharacterBody2D.new()
	factor.collision_layer = 1 << 2  # npc: its own body would hide a rim
	factor.position = Vector2(200, 200)
	var sprite := _sprite(Vector2i(16, 32))
	sprite.name = "Sprite"
	factor.add_child(sprite)
	var highlight := SensesHighlight.new()
	highlight.kind = SensesRim.Kind.KEY
	factor.add_child(highlight)
	_world.add_child(factor)
	await _frame()
	assert_array(_senses.get_rims(highlight)).is_empty()
	var figures := _senses.get_figures().registered(highlight)
	assert_int(figures.size()).is_equal(1)
	_senses._process(0.0)
	assert_bool(figures[0].is_shown()).is_false()
	_player.position = factor.position  # standing on him hides nothing
	_set_senses(true)
	assert_bool(figures[0].is_shown()).is_true()
	assert_object(figures[0].colour).is_equal(SensesRim.COLOURS[SensesRim.Kind.KEY][0])
	var mirror: Sprite2D = figures[0].mirror
	highlight.free()
	assert_bool(mirror.is_queued_for_deletion()).override_failure_message("left with its component").is_true()


func test_a_rotated_clue_gets_a_rotated_rim() -> void:
	var decal := _marked(SensesRim.Kind.CLUE)
	decal.position = Vector2(300, 300)
	decal.rotation = -PI / 2.0  # the quay's drag marks
	await _frame()
	_set_senses(true)
	var rim: SensesRim = _senses.get_rims(decal.get_child(0))[0]
	assert_float(rim.rim.rotation).is_equal_approx(-PI / 2.0, 0.0001)
	var corner: Vector2 = decal.get_global_transform() * (rim.origin - Vector2.ONE)
	assert_vector(rim.rim.position).is_equal(Vector2(floorf(corner.x + 0.5), floorf(corner.y + 0.5)))
	assert_object(rim.world_rect()).is_equal(decal.get_global_transform() * rim.drawn_rect)

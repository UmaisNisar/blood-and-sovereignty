extends GdUnitTestSuite
## The Enhanced Senses rim (M7 plan D6; Art Bible §8.3, M3 as built): SensesHighlight registers its parent's
## Prop or Sprite2D with the EnhancedSenses node, which draws a 1 px outline built from the frame's alpha on the
## rim layer, at the visual's place, pulsing Crimson 4 toward Crimson 5 and only while Senses is on and the
## visual is visible; clues shed particles; a component that leaves takes its rim with it. A character (a
## CollisionObject2D on the `player` or `npc` physics layer, visible, with a 12×32 body over its feet) standing
## over the clue's drawn pixels hides the rim and particles until it steps off (M7 lead decision).

const CLUE_LETTER := 11
const PLAYER_SCENE := "res://actors/player/player.tscn"
const PLAYER_LAYER := 1 << 1
const NPC_LAYER := 1 << 2
const WORLD_LAYER := 1

var _senses: EnhancedSenses
var _world: Node2D


func before_test() -> void:
	_senses = EnhancedSenses.new()
	_senses.transition_check = func() -> bool: return false
	get_tree().root.add_child(_senses)
	_world = Node2D.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	_world.free()
	_senses.free()


func _prop_clue(at: Vector2) -> Prop:
	var prop := Prop.new()
	prop.index = CLUE_LETTER
	prop.footprint = Rect2i()
	prop.position = at
	var highlight := SensesHighlight.new()
	highlight.name = "SensesHighlight"
	prop.add_child(highlight)
	_world.add_child(prop)
	return prop


func _rim(component: Node) -> SensesRim:
	var rims := _senses.get_rims(component)
	return rims[0] if not rims.is_empty() else null


func test_a_prop_clue_gets_a_one_pixel_outline_of_its_own_frame_at_its_place() -> void:
	var prop := _prop_clue(Vector2(120, 90))
	var rim := _rim(prop.get_node(^"SensesHighlight"))
	assert_object(rim).is_not_null()
	assert_object(rim.rim.get_parent()).is_same(_senses.get_rim_layer())
	var frame := SensesRim.frame_image(prop)
	assert_vector(Vector2(frame.get_size())).is_equal(Vector2(Prop.CELL))
	var outline := (rim.rim.texture as Texture2D).get_image()
	assert_vector(Vector2(outline.get_size())).is_equal(Vector2(Prop.CELL + Vector2i(2, 2)))
	# Every rim pixel is transparent in the frame and touches an opaque one; every opaque edge pixel is rimmed.
	var rimmed: int = 0
	for y: int in outline.get_height():
		for x: int in outline.get_width():
			var inside: bool = _opaque(frame, x - 1, y - 1)
			var touches: bool = _opaque(frame, x, y - 1) or _opaque(frame, x - 2, y - 1) or _opaque(frame, x - 1, y) \
					or _opaque(frame, x - 1, y - 2)
			var on_rim: bool = outline.get_pixel(x, y).a > 0.0
			assert_bool(on_rim).override_failure_message("rim wrong at %d,%d" % [x, y]).is_equal(not inside and touches)
			rimmed += 1 if on_rim else 0
	assert_int(rimmed).is_greater(0)
	assert_vector(rim.rim.position).is_equal(Vector2(120, 90) + Vector2(-16, -48) - Vector2.ONE)


func test_the_rim_shows_only_while_senses_is_on_and_pulses_between_crimson_four_and_five() -> void:
	var prop := _prop_clue(Vector2(64, 64))
	var rim := _rim(prop.get_node(^"SensesHighlight"))
	_senses._process(0.0)
	assert_bool(rim.rim.visible).is_false()
	assert_bool(rim.particles.emitting).is_false()
	_senses.set_active(true, true)
	for t: float in [0.0, 0.4, 0.9, 1.7, 2.3]:
		_senses._process(t)
		assert_bool(rim.rim.visible).is_true()
		var colour: Color = rim.rim.modulate
		assert_float(colour.a).is_equal(1.0)
		assert_float(colour.r).is_between(SensesRim.CRIMSON_4.r - 0.001, SensesRim.CRIMSON_5.r + 0.001)
		assert_float(colour.g).is_between(SensesRim.CRIMSON_4.g - 0.001, SensesRim.CRIMSON_5.g + 0.001)
	assert_bool(rim.particles.emitting).is_true()
	prop.visible = false
	_senses._process(0.1)
	assert_bool(rim.rim.visible).is_false()
	assert_bool(rim.particles.emitting).is_false()


func test_the_rim_fades_with_senses() -> void:
	var prop := _prop_clue(Vector2(64, 64))
	var rim := _rim(prop.get_node(^"SensesHighlight"))
	_senses.set_active(true)
	_senses.get_pulse()._process(1.0)  # M14 G4: the activation ripple has passed the clue (ability3_senses_test)
	_senses._process(0.125)
	assert_float(rim.rim.modulate.a).is_equal_approx(0.5, 0.001)
	assert_bool(rim.particles.emitting).is_false()  # particles only once mostly on


func test_a_highlight_that_leaves_takes_its_rim_and_particles_with_it() -> void:
	var prop := _prop_clue(Vector2(64, 64))
	assert_int(_senses.get_rim_layer().get_child_count()).is_equal(2)
	prop.free()
	await get_tree().process_frame
	assert_int(_senses.get_rim_layer().get_child_count()).is_equal(0)


func test_components_ready_before_the_senses_node_are_picked_up() -> void:
	_senses.free()
	var prop := _prop_clue(Vector2(64, 64))
	_senses = EnhancedSenses.new()
	get_tree().root.add_child(_senses)
	assert_object(_rim(prop.get_node(^"SensesHighlight"))).is_not_null()


func test_without_a_senses_node_nothing_breaks() -> void:
	_senses.free()
	var prop := _prop_clue(Vector2(64, 64))
	assert_bool(prop.visible).is_true()
	_senses = EnhancedSenses.new()  # for after_test
	get_tree().root.add_child(_senses)


func test_a_sprite_frame_is_read_with_its_region_frames_and_flip() -> void:
	# A 4×2 sheet of two 2×2 frames: frame 1 has one opaque pixel at its top left.
	var sheet := Image.create_empty(4, 2, false, Image.FORMAT_RGBA8)
	sheet.set_pixel(2, 0, Color.RED)
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(sheet)
	sprite.hframes = 2
	sprite.frame = 1
	sprite.flip_h = true
	var frame := SensesRim.frame_image(sprite)
	assert_vector(Vector2(frame.get_size())).is_equal(Vector2(2, 2))
	assert_float(frame.get_pixel(1, 0).a).is_equal(1.0)  # flipped to the top right
	assert_float(frame.get_pixel(0, 0).a).is_equal(0.0)
	assert_vector(SensesRim.frame_origin(sprite)).is_equal(Vector2(-1, -1))  # centred
	var plain := Node2D.new()
	assert_object(SensesRim.frame_image(plain)).is_null()
	plain.free()
	sprite.free()


# --- Characters over a clue ------------------------------------------------------------------------------

## A senses-on clue and its rim, for the occlusion tests.
func _lit_clue() -> SensesRim:
	var prop := _prop_clue(Vector2(120, 90))
	_senses.set_active(true, true)
	return _rim(prop.get_node(^"SensesHighlight"))


func _character(feet: Vector2, layer: int) -> CharacterBody2D:
	var body := CharacterBody2D.new()
	body.collision_layer = layer
	body.position = feet
	_world.add_child(body)
	return body


func _assert_rim(rim: SensesRim, shown: bool, step: String) -> void:
	_senses._process(0.0)
	assert_bool(rim.rim.visible).override_failure_message("%s: rim visible should be %s" % [step, shown]).is_equal(shown)
	assert_bool(rim.particles.visible).override_failure_message("%s: particles" % step).is_equal(shown)
	assert_bool(rim.particles.emitting).override_failure_message("%s: emitting" % step).is_equal(shown)


func test_the_drawn_rect_is_the_bounding_box_of_the_frames_opaque_pixels() -> void:
	var rim := _lit_clue()
	var used := SensesRim.frame_image(rim.visual).get_used_rect()
	assert_bool(used.has_area()).is_true()
	assert_object(rim.drawn_rect).is_equal(Rect2(Vector2(-16, -48) + Vector2(used.position), Vector2(used.size)))
	assert_object(rim.world_rect()).is_equal(Rect2(Vector2(120, 90) + rim.drawn_rect.position, rim.drawn_rect.size))


func test_a_character_over_the_clue_hides_its_rim_and_particles_until_it_steps_off() -> void:
	var rim := _lit_clue()
	var drawn := rim.world_rect()
	_assert_rim(rim, true, "nobody near")
	var adrian := _character(Vector2(drawn.get_center().x, drawn.end.y + 4), PLAYER_LAYER)
	_assert_rim(rim, false, "standing on it")
	adrian.position.x = drawn.end.x + 6  # the body's left edge touches the drawn pixels' right edge
	_assert_rim(rim, true, "edges touching")
	adrian.position.x = drawn.end.x + 5  # one pixel of overlap
	_assert_rim(rim, false, "one pixel over")
	adrian.position = Vector2(drawn.end.x + 40, drawn.end.y)
	_assert_rim(rim, true, "stepped off")


func test_an_npc_hides_it_but_other_bodies_hidden_or_absent_characters_do_not() -> void:
	var rim := _lit_clue()
	var drawn := rim.world_rect()
	var feet := Vector2(drawn.get_center().x, drawn.end.y + 4)
	var npc := _character(feet, NPC_LAYER)
	_assert_rim(rim, false, "an NPC on it")
	npc.collision_layer = WORLD_LAYER
	_assert_rim(rim, true, "a crate's body")
	npc.collision_layer = 0  # what PresenceCondition does to an absent NPC
	_assert_rim(rim, true, "an absent NPC")
	npc.collision_layer = NPC_LAYER
	npc.visible = false
	_assert_rim(rim, true, "a hidden NPC")
	npc.visible = true
	_assert_rim(rim, false, "the NPC back")
	npc.free()
	_assert_rim(rim, true, "the NPC freed")


func test_a_character_in_the_cells_empty_space_does_not_hide_it() -> void:
	var rim := _lit_clue()
	var drawn := rim.world_rect()
	var cell := Rect2(Vector2(120, 90) + Vector2(-16, -48), Vector2(Prop.CELL))
	var feet := Vector2(drawn.get_center().x, drawn.position.y)  # the body ends where the drawn pixels begin
	var body := Rect2(feet + _senses.character_body.position, _senses.character_body.size)
	assert_bool(body.intersects(cell)).override_failure_message("the body must be inside the prop's cell").is_true()
	_character(feet, PLAYER_LAYER)
	_assert_rim(rim, true, "in the cell above the paper")


func test_the_real_player_hides_it_and_bodies_already_in_the_tree_count() -> void:
	var rim := _lit_clue()
	var drawn := rim.world_rect()
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_world.add_child(player)
	player.place_at(Vector2(drawn.get_center().x, drawn.end.y + 4), Vector2i.UP)
	_assert_rim(rim, false, "Adrian on it")
	# A new Senses node finds the bodies already in the tree.
	_senses.free()
	_senses = EnhancedSenses.new()
	get_tree().root.add_child(_senses)
	var again := _rim(_world.get_child(0).get_node(^"SensesHighlight"))
	_senses.set_active(true, true)
	_assert_rim(again, false, "Adrian on it, Senses node made later")


func _opaque(frame: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < frame.get_width() and y < frame.get_height() and frame.get_pixel(x, y).a > 0.0


func test_a_rim_registered_as_not_occluded_stays_shown_under_a_character() -> void:
	# M8 review W2: an enemy's attack tell and stagger (plan D6) register with occluded_by_characters false,
	# because a tell must be seen at striking range. A clue under the same character still hides (M7 rule).
	var clue := _lit_clue()
	var tell_owner := Node2D.new()
	_world.add_child(tell_owner)
	var sprite := Sprite2D.new()
	sprite.texture = (clue.rim.texture as Texture2D)
	sprite.position = clue.world_rect().get_center()
	_world.add_child(sprite)
	var visuals: Array[CanvasItem] = [sprite]
	_senses.add_highlight(tell_owner, visuals, false, false)
	var tell := _rim(tell_owner)
	assert_object(tell).is_not_null()
	var drawn := tell.world_rect()
	assert_bool(drawn.has_area()).is_true()
	_character(Vector2(drawn.get_center().x, drawn.end.y + 4), PLAYER_LAYER)
	_character(Vector2(clue.world_rect().get_center().x, clue.world_rect().end.y + 4), PLAYER_LAYER)
	assert_bool(tell.is_covered(_senses.character_rects())).override_failure_message("Adrian doesn't cover the tell").is_true()
	_senses._process(0.0)
	assert_bool(tell.rim.visible).override_failure_message("the tell is hidden under Adrian").is_true()
	assert_bool(clue.rim.visible).override_failure_message("the clue still hides under Adrian").is_false()
	# Registering it again with the default restores the M7 rule for it.
	_senses.add_highlight(tell_owner, visuals, false)
	tell = _rim(tell_owner)
	_senses._process(0.0)
	assert_bool(tell.rim.visible).override_failure_message("occluded again by default").is_false()

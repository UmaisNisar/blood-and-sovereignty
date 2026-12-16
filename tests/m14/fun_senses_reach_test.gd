extends GdUnitTestSuite
## M14 §4G F1, QA S4 (owner brief §4: "do not reveal hidden intelligence or locations that Adrian has not discovered"):
## the older Senses components are local, like the investigation marks. With Senses on:
## - a SensesReveal clue appears only while Adrian is within reach (EnhancedSenses.clue_reach, 128 px), stays until he
##   is REACH_SLACK past it, and hides again; once found (`stays_found`) it shows wherever he is;
## - a SensesHighlight rim shows only within reach (its own `reach` overrides; 0 is no limit);
## - a SensesTrail draws only the marks within reach, so it starts from the near end;
## - with no Adrian in the tree nothing is limited (tools, unit fixtures).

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
	_world.add_child(_player)


func after_test() -> void:
	_world.free()
	_senses.free()
	GameState.reset()


func _sprite(at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	var image := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color("#6B4636"))
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.position = at
	_world.add_child(sprite)
	return sprite


func _step() -> void:
	_senses.set_active(true, true)
	_senses._process(0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	_senses._process(0.0)


func _rim_shown(component: Node) -> bool:
	var rims := _senses.get_rims(component)
	return not rims.is_empty() and rims[0].rim.visible


func test_a_hidden_clue_appears_only_within_reach_and_stays_once_found() -> void:
	var clue := _sprite(Vector2(400, 100))
	var reveal := SensesReveal.new()
	clue.add_child(reveal)
	_player.position = Vector2(400 - 300, 100)  # the QA case: about 350 px off
	await _step()
	assert_bool(reveal.is_revealed()).override_failure_message("revealed from 300 px").is_false()
	assert_bool(clue.visible).is_false()
	_player.position = Vector2(400 - 120, 100)
	await _step()
	assert_bool(reveal.is_revealed()).override_failure_message("within reach").is_true()
	assert_bool(_rim_shown(reveal)).is_true()
	_player.position = Vector2(400 - 128 - SensesReveal.REACH_SLACK + 2, 100)
	await _step()
	assert_bool(reveal.is_revealed()).override_failure_message("no flicker at the edge").is_true()
	_player.position = Vector2(400 - 200, 100)
	await _step()
	assert_bool(reveal.is_revealed()).override_failure_message("hides again out of reach").is_false()
	reveal.stays_found = true
	reveal.mark_found()
	await _step()
	assert_bool(reveal.is_revealed()).override_failure_message("found: known wherever he is").is_true()


## The quay's drag marks: a container at the location's origin holds the clue's prop; the reach is measured from what
## it shows, not from the container (the first version measured the container and hid the hatch clue from Adrian).
func test_the_reach_is_measured_from_what_the_clue_shows() -> void:
	var holder := Node2D.new()
	_world.add_child(holder)
	var prop := _sprite(Vector2(900, 300))
	prop.reparent(holder)
	var reveal := SensesReveal.new()
	holder.add_child(reveal)
	_player.position = Vector2(900, 280)
	await _step()
	assert_bool(reveal.is_revealed()).override_failure_message("standing on it").is_true()
	_player.position = Vector2(500, 300)
	await _step()
	assert_bool(reveal.is_revealed()).is_false()


func test_a_clue_rim_shows_only_within_reach_unless_it_says_otherwise() -> void:
	var near := _sprite(Vector2(100, 100))
	var far := _sprite(Vector2(400, 100))
	var unlimited := _sprite(Vector2(420, 100))
	for pair: Array in [[near, -1.0], [far, -1.0], [unlimited, 0.0]]:
		var highlight := SensesHighlight.new()
		highlight.reach = pair[1]
		(pair[0] as Node).add_child(highlight)
	_player.position = Vector2(80, 100)
	await _step()
	assert_bool(_rim_shown(near.get_child(0))).is_true()
	assert_bool(_rim_shown(far.get_child(0))).override_failure_message("a key rim from 320 px").is_false()
	assert_bool(_rim_shown(unlimited.get_child(0))).override_failure_message("reach 0 is no limit").is_true()


func test_a_trail_draws_from_its_near_end_and_nothing_limits_without_adrian() -> void:
	var trail := SensesTrail.new()
	trail.points = PackedVector2Array([Vector2(0, 100), Vector2(400, 100)])
	_world.add_child(trail)
	await _step()
	var near: Array[Array] = trail.marks_near(Vector2(-20, 100))
	assert_bool(near.size() > 0 and near.size() < trail.marks().size()).override_failure_message(
			"%d of %d" % [near.size(), trail.marks().size()]).is_true()
	for mark: Array in near:
		assert_float((mark[0] as Rect2).position.x).override_failure_message("only the near end") \
				.is_less_equal(-20.0 + 128.0)
	_player.remove_from_group(&"player")
	var clue := _sprite(Vector2(900, 100))
	var reveal := SensesReveal.new()
	clue.add_child(reveal)
	await _step()
	assert_bool(reveal.is_revealed()).override_failure_message("no Adrian: no limit").is_true()

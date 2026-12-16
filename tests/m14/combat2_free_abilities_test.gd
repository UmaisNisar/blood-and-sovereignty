extends GdUnitTestSuite
## M14 Addendum 2, F2 (agent B), as it stands after §4C G2 and G3 (agent A2): Adrian has three abilities, Blood
## Veil, Enhanced Senses and Feeding, and no Blood meter, so nothing costs or drains anything. Blood Veil is limited
## by a 2.5 s cooldown and keeps its press buffer; Enhanced Senses has no time limit (it stays on until toggled off);
## every status names its ability in words. (The Blood-cost checks went with the meter; Blood Bolt, Blood Frenzy and
## Predatory Grasp were removed from play. Feeding's gain is ability3_feed_test's.) Real player scene, real physics.

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")

var _f: Fixtures
var _senses: EnhancedSenses = null


func before_test() -> void:
	_f = Fixtures.new(self)


func after_test() -> void:
	_f.clear()
	if is_instance_valid(_senses):
		_senses.free()


func _veil(adrian: Player) -> BloodVeil:
	return adrian.get_node(^"BloodVeil") as BloodVeil


# --- Blood Veil ----------------------------------------------------------------------------------------------

func test_the_veil_waits_its_2_5_s_cooldown_and_keeps_the_press_buffer() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var veil := _veil(adrian)
	var veils: Array[int] = []
	veil.veiled.connect(func(_from: Vector2, _to: Vector2) -> void: veils.append(Engine.get_physics_frames()))
	await _f.frames(2)
	await _f.tap(&"dash")
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.DASH, 30)
	var reformed: int = Engine.get_physics_frames()
	# A press a moment before the cooldown ends is kept (the buffer) and veils the frame it ends.
	await _f.until(func() -> bool: return veil.rules.cooldown.remaining() < 0.1, 200)
	await _f.tap(&"dash")
	await _f.until(func() -> bool: return veils.size() == 2, 20)
	assert_int(veils.size()).override_failure_message("the buffered press was lost").is_equal(2)
	var waited: float = (veils[1] - reformed) / float(Engine.physics_ticks_per_second)
	assert_float(waited).override_failure_message("cooldown %.3f s" % waited).is_between(2.45, 2.6)


# --- Enhanced Senses ------------------------------------------------------------------------------------------

func test_senses_stay_on_indefinitely_until_the_player_turns_them_off() -> void:
	_senses = EnhancedSenses.new()
	_senses.transition_check = func() -> bool: return false
	add_child(_senses)
	assert_bool(_senses.toggle()).is_true()
	for _i: int in 36000:  # ten minutes of frames at 60 fps
		_senses._process(1.0 / 60.0)
	assert_bool(_senses.is_active()).override_failure_message("Senses turned themselves off").is_true()
	assert_bool(_senses.toggle()).is_true()  # only the player turns them off
	assert_bool(_senses.is_active()).is_false()


# --- The AbilityStatus of every ability -----------------------------------------------------------------------

func test_the_three_abilities_report_their_status_in_words() -> void:
	var adrian := _f.player()
	_senses = EnhancedSenses.new()
	_senses.transition_check = func() -> bool: return false
	add_child(_senses)
	await _f.frames(1)
	var ids: Array[StringName] = []
	for node: Node in [adrian.get_node(^"BloodVeil"), adrian.get_node(^"Feeding"), _senses]:
		var status := node.call(&"get_status") as AbilityStatus
		ids.append(status.id)
		assert_bool(RegEx.create_from_string("[0-9]").search(status.summary) == null) \
				.override_failure_message("digits in %s's summary" % status.id).is_true()
		assert_str(status.summary.to_lower()).not_contains("blood.")
	assert_array(ids).is_equal([&"blood_veil", &"feed", &"enhanced_senses"])
	for removed: NodePath in [^"BloodBolt", ^"BloodFrenzy", ^"PredatoryGrasp"]:
		assert_object(adrian.get_node_or_null(removed)).override_failure_message("%s is still on Adrian" % removed) \
				.is_null()

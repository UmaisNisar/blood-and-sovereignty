extends GdUnitTestSuite
## M14 §4G F1 (owner brief §4, Enhanced Senses: footprints, disturbances, suspicious objects, nearby threats,
## environmental details, relevant leads; "information must respect discovery rules"): the investigation marks
## (world/components/senses_*.gd) with a real EnhancedSenses:
## - a mark shows only while Senses is on, Adrian is within its radius and every condition holds, and goes when one
##   stops holding: nothing undiscovered is revealed;
## - a lead mark shows only while its lead is active (and never with no lead named), and rims its object;
## - `sensed` goes out once, and never when its flag is already held;
## - each kind draws whole pixels with its own shape (footprints point the way walked; the suspicious "?"; the lead's
##   pip; the threat's ring) and rims its object in its own kind; its line shows only up close.

const FLAG := &"flag_slice_found_hatch"
const LEAD := &"quest_demo_broken_seal"

var _senses: EnhancedSenses
var _world: Node2D
var _player: Node2D
var _object: Sprite2D


func before_test() -> void:
	GameState.reset()
	Quests.reset()
	_senses = EnhancedSenses.new()
	_senses.transition_check = func() -> bool: return false
	get_tree().root.add_child(_senses)
	_world = Node2D.new()
	get_tree().root.add_child(_world)
	_player = Node2D.new()
	_player.add_to_group(&"player")
	_world.add_child(_player)
	_object = Sprite2D.new()
	_object.name = "Crate"
	var image := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color("#6B4636"))
	_object.texture = ImageTexture.create_from_image(image)
	_object.position = Vector2(100, 100)
	_world.add_child(_object)


func after_test() -> void:
	_world.free()
	_senses.free()
	GameState.reset()
	Quests.reset()


func _flag_condition(flag: StringName) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.FLAG_SET
	condition.subject = flag
	return condition


func _step(senses_on: bool) -> void:
	_senses.set_active(senses_on, true)
	_senses._process(0.0)
	await get_tree().process_frame
	await get_tree().process_frame


func test_a_mark_needs_senses_nearness_and_its_conditions() -> void:
	var threat := SensesThreat.new()
	threat.conditions = [_flag_condition(FLAG)]
	threat.radius = 60.0
	_object.add_child(threat)
	_player.position = _object.position + Vector2(30, 0)
	await _step(true)
	assert_bool(threat.is_shown()).override_failure_message("before Adrian learned it").is_false()
	GameState.set_flag(FLAG)
	await _step(false)
	assert_bool(threat.is_shown()).override_failure_message("never with Senses off").is_false()
	await _step(true)
	assert_bool(threat.is_shown()).is_true()
	_player.position = _object.position + Vector2(61, 0)
	await _step(true)
	assert_bool(threat.is_shown()).override_failure_message("Senses is local: too far").is_false()
	_player.position = _object.position + Vector2(0, 20)
	await _step(true)
	assert_bool(threat.is_shown()).is_true()
	GameState.reset()  # what he knew is gone (a load of an earlier save)
	await _step(true)
	assert_bool(threat.is_shown()).override_failure_message("the condition stopped holding").is_false()
	threat.conditions = []
	threat.refresh()
	_object.visible = false  # a PresenceCondition hides what is absent
	await _step(true)
	assert_bool(threat.is_shown()).override_failure_message("hidden in the tree").is_false()


func test_a_lead_mark_shows_only_while_its_lead_is_active_and_rims_its_object() -> void:
	var lead := SensesLead.new()
	lead.lead_quest = LEAD
	_object.add_child(lead)
	var nameless := SensesLead.new()
	_object.add_child(nameless)
	_player.position = _object.position
	await _step(true)
	assert_bool(lead.is_shown()).override_failure_message("a lead not yet begun").is_false()
	assert_bool(nameless.is_shown()).is_false()
	Quests.book().start(LEAD, GameState.world_view())
	Quests.notify_changed()
	await _step(true)
	assert_bool(lead.is_shown()).override_failure_message("its lead is active").is_true()
	assert_bool(lead.is_rimmed()).is_true()
	var rims := _senses.get_rims(lead)
	assert_int(rims.size()).is_equal(1)
	assert_int(rims[0].kind).is_equal(SensesRim.Kind.LEAD)
	assert_bool(nameless.is_shown()).override_failure_message("no lead named: never").is_false()
	Quests.book().fail(LEAD)
	Quests.notify_changed()
	await _step(true)
	assert_bool(lead.is_shown()).override_failure_message("the lead is over").is_false()
	assert_bool(lead.is_rimmed()).is_false()
	assert_array(_senses.get_rims(lead)).is_empty()


func test_sensed_goes_out_once_and_never_when_its_flag_is_held() -> void:
	var detail := SensesDetail.new()
	detail.senses_line = "Lamp oil, and fear."
	detail.sense_radius = 24.0
	_object.add_child(detail)
	var held := SensesDisturbance.new()
	held.sensed_flag = FLAG
	_object.add_child(held)
	GameState.set_flag(FLAG)
	var count: Array[int] = [0, 0]
	detail.sensed.connect(func() -> void: count[0] += 1)
	held.sensed.connect(func() -> void: count[1] += 1)
	_player.position = _object.position + Vector2(45, 0)
	await _step(true)
	assert_bool(detail.is_shown()).is_true()
	assert_array(count).override_failure_message("not close enough to sense").is_equal([0, 0])
	assert_bool(detail.is_line_shown()).override_failure_message("the line waits until he is close").is_false()
	_player.position = _object.position + Vector2(10, 0)
	for i: int in 3:
		await _step(true)
	assert_array(count).is_equal([1, 0])
	assert_bool(detail.is_sensed()).is_true()
	assert_bool(held.is_sensed()).override_failure_message("its flag says it was sensed before").is_true()
	assert_bool(detail.is_line_shown()).is_true()
	await _step(false)
	assert_bool(detail.is_line_shown()).is_false()


func test_each_kind_has_its_own_shape_whole_pixels_and_rim() -> void:
	var prints := SensesFootprints.new()
	prints.points = PackedVector2Array([Vector2(0, 0), Vector2(42, 0)])
	var built: Array[Array] = prints.marks()
	assert_int(built.size()).is_equal(3 * 7)  # a print every 7 px of 42, from 0: seven prints of three pixels
	# The toe (the third pixel of each print) is ahead of its heel along the walk.
	assert_float((built[2][0] as Rect2).position.x).is_greater((built[0][0] as Rect2).position.x)
	assert_object(built[0][1]).override_failure_message("the oldest print fades").is_equal(SensesFootprints.STONE_4)
	assert_object(built[built.size() - 1][1]).override_failure_message("the newest is fresh") \
			.is_equal(SensesFootprints.BONE_2)
	prints.free()
	var kinds: Array[SensesMark] = [SensesFootprints.new(), SensesDisturbance.new(), SensesSuspicious.new(),
			SensesThreat.new(), SensesDetail.new(), SensesLead.new()]
	(kinds[0] as SensesFootprints).points = PackedVector2Array([Vector2.ZERO, Vector2(20, 10)])
	for mark: SensesMark in kinds:
		for time: float in [0.0, 0.4, 0.9, 1.7]:
			var drawn: Array[Array] = mark.marks(time)
			assert_int(drawn.size()).override_failure_message("%s draws nothing" % mark.get_class()).is_greater(2)
			for entry: Array in drawn:
				var rect: Rect2 = entry[0]
				assert_vector(rect.position).is_equal(rect.position.floor())
		mark.free()
	var rims: Dictionary = {}
	for mark: SensesMark in [SensesSuspicious.new(), SensesDisturbance.new(), SensesLead.new()] as Array[SensesMark]:
		if mark is SensesDisturbance:
			(mark as SensesDisturbance).style = SensesDisturbance.Style.FORCED
		rims[mark.get_script().get_global_name()] = mark._rim_kind()
		mark.free()
	assert_dict(rims).is_equal({&"SensesSuspicious": SensesRim.Kind.SUSPICIOUS,
			&"SensesDisturbance": SensesRim.Kind.DISTURBANCE, &"SensesLead": SensesRim.Kind.LEAD})
	var scuff := SensesDisturbance.new()
	assert_int(scuff._rim_kind()).override_failure_message("a floor scuff rims nothing").is_equal(-1)
	scuff.free()

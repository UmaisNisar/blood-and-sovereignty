extends GdUnitTestSuite
## Enhanced Senses as redesigned in M14 plan §4C G4 (agent A2; owner: "a distinctive activation effect", "can remain
## active indefinitely", "must not obscure the normal game view"):
## - **on indefinitely:** no limit; a menu, a conversation, a notice or a location change never turns it off (the
##   lead's decision on QA's finding: the look is suspended under a menu or a conversation and resumes by itself);
##   a new location's reveals come up on arrival; only the toggle, death and a load turn it off;
## - **the activation fires once:** a SensesPulse ripple per activation, never on a resume, a door or a restore, and
##   the reveal spreads with it (rims and the shader's gate);
## - **restrained:** the ripple is a sparse 1 px dotted trace that is gone in well under a second, the colour
##   transform keeps the approved M3 strength, and nothing is drawn over the UI.

const SHADER_PATH := "res://systems/abilities/enhanced_senses.gdshader"
const SCREEN := Vector2(640, 360)

var _senses: EnhancedSenses
var _world: Node2D
var _player: Node2D
var _transitioning: bool = false
var _pulses: Array[Vector2] = []
var _sent: Array[bool] = []


func before_test() -> void:
	GameState.reset()
	_transitioning = false
	_pulses.clear()
	_sent.clear()
	_senses = EnhancedSenses.new()
	_senses.transition_check = func() -> bool: return _transitioning
	get_tree().root.add_child(_senses)
	_senses.get_pulse().pulsed.connect(func(at: Vector2) -> void: _pulses.append(at))
	EventBus.senses_changed.connect(_on_sent)
	_world = Node2D.new()
	get_tree().root.add_child(_world)
	_player = Node2D.new()
	_player.add_to_group(&"player")
	_player.position = Vector2(200.4, 150.6)
	_world.add_child(_player)


func after_test() -> void:
	EventBus.senses_changed.disconnect(_on_sent)
	if is_instance_valid(_world):
		_world.free()
	_senses.free()
	GameState.reset()


func _on_sent(on: bool) -> void:
	_sent.append(on)


func _run(seconds: float, step: float = 1.0 / 60.0) -> void:
	var left: float = seconds
	while left > 0.0:
		_senses._process(step)
		_senses.get_pulse()._process(step)
		left -= step


# --- On indefinitely --------------------------------------------------------------------------------------

func test_it_stays_on_through_ten_minutes_menus_conversations_notices_and_doors() -> void:
	assert_bool(_senses.toggle()).is_true()
	_run(600.0, 0.5)
	assert_bool(_senses.is_active()).override_failure_message("a time limit").is_true()
	for menu: StringName in [&"journal", &"pause", &"map"]:
		EventBus.menu_opened.emit(menu)
		_run(0.5)
		assert_bool(_senses.is_active()).override_failure_message("%s turned it off" % menu).is_true()
		EventBus.menu_closed.emit(menu)
		_run(0.5)
		assert_float(_senses.get_strength()).override_failure_message("no resume after %s" % menu).is_equal(1.0)
	EventBus.dialogue_started.emit(&"char_test")
	_run(0.5)
	EventBus.dialogue_ended.emit(&"char_test")
	EventBus.inspect_requested.emit(PackedStringArray(["A note."]))
	_run(0.5)
	EventBus.inspect_closed.emit()
	_transitioning = true
	SceneRouter.location_changed.emit(&"loc_test")
	_run(0.5)
	_transitioning = false
	_run(0.5)
	assert_bool(_senses.is_active()).is_true()
	assert_float(_senses.get_strength()).is_equal(1.0)
	assert_array(_sent).override_failure_message("only the toggle changed it").is_equal([true])


func test_a_new_locations_reveals_come_up_on_arrival() -> void:
	_senses.toggle()
	_world.free()
	SceneRouter.location_changed.emit(&"loc_next")
	# The new location, built after the change, with a Senses-only clue.
	_world = Node2D.new()
	var clue := Node2D.new()
	clue.name = "Clue"
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	clue.add_child(sprite)
	var reveal := SensesReveal.new()
	reveal.name = "SensesReveal"
	clue.add_child(reveal)
	_world.add_child(clue)
	get_tree().root.add_child(_world)
	await get_tree().process_frame
	assert_bool(reveal.is_revealed()).override_failure_message("the reveal didn't come up").is_true()
	assert_bool(clue.visible).is_true()


func test_only_the_toggle_death_and_a_load_turn_it_off() -> void:
	_senses.toggle()
	assert_bool(_senses.toggle()).is_true()
	assert_bool(_senses.is_active()).is_false()
	_senses.toggle()
	EventBus.player_died.emit()
	assert_bool(_senses.is_active()).is_false()
	EventBus.player_respawned.emit()
	await get_tree().process_frame
	_senses.toggle()
	SaveManager.load_finished.emit(2, OK)
	assert_bool(_senses.is_active()).is_false()
	assert_array(_sent).is_equal([true, false, true, false, true, false])


# --- The activation fires once ---------------------------------------------------------------------------

func test_the_ripple_fires_once_per_activation_from_adrians_feet() -> void:
	_senses.toggle()
	assert_array(_pulses).is_equal([Vector2(200, 151)])  # his feet, on a whole pixel
	EventBus.menu_opened.emit(&"journal")
	_run(0.5)
	EventBus.menu_closed.emit(&"journal")
	_run(0.5)
	SceneRouter.location_changed.emit(&"loc_test")
	_run(0.5)
	assert_int(_pulses.size()).override_failure_message("a resume or a door rippled again").is_equal(1)
	await get_tree().process_frame  # a press in the frame a menu closed was meant for the menu
	assert_bool(_senses.toggle()).is_true()
	_senses.set_active(true, true)  # a restore, not the player's activation
	assert_int(_pulses.size()).is_equal(1)
	_senses.set_active(false, true)
	assert_bool(_senses.toggle()).is_true()
	assert_int(_pulses.size()).is_equal(2)


func test_the_reveal_spreads_with_the_ripple() -> void:
	var pulse := _senses.get_pulse()
	_senses.toggle()
	assert_bool(pulse.is_running()).is_true()
	var near := _player.global_position + Vector2(20, 0)
	var far := _player.global_position + Vector2(110, 0)
	_run(0.05)
	assert_bool(pulse.reached(near)).is_true()
	assert_bool(pulse.reached(far)).override_failure_message("the far clue showed at once").is_false()
	_run(0.6)
	assert_bool(pulse.is_running()).is_false()
	assert_bool(pulse.reached(far)).is_true()
	assert_float(pulse.current_radius()).is_equal(INF)


# --- Restrained -------------------------------------------------------------------------------------------

func test_the_ripple_is_a_sparse_1px_trace_gone_within_0_6_s() -> void:
	var pulse := _senses.get_pulse()
	_senses.toggle()
	var most: int = 0
	var elapsed: float = 0.0
	while pulse.is_running() and elapsed < 2.0:
		var dots: Array[Vector2] = pulse.dots()
		most = maxi(most, dots.size())
		for at: Vector2 in dots:
			assert_object(at).is_equal(at.floor())
		_run(1.0 / 60.0)
		elapsed += 1.0 / 60.0
	assert_float(elapsed).override_failure_message("the ripple lingered %.2f s" % elapsed).is_less_equal(0.6)
	# Two 1 px rings at most: under 0.5% of the 640x360 view at their widest.
	assert_int(most).override_failure_message("%d dots" % most).is_less(int(SCREEN.x * SCREEN.y * 0.005))
	assert_int(pulse.dots().size()).is_equal(0)


func test_the_look_keeps_the_approved_strength_and_stays_under_the_ui() -> void:
	var code: String = (load(SHADER_PATH) as Shader).code
	assert_str(code).contains("uniform float darken : hint_range(0.5, 1.0) = 0.6;")
	assert_str(code).contains("uniform float desaturate : hint_range(0.0, 1.0) = 0.8;")
	assert_str(code).not_contains("vignette")
	assert_int(_senses.get_shader_layer().layer).is_less(10)  # the UI's layer
	assert_int(_senses.get_rim_layer().layer).is_less(10)
	assert_int((_senses.get_pulse().get_parent() as CanvasLayer).layer).is_less(10)
	# No ripple running: the gate is open everywhere, so the look is exactly the approved one.
	_senses.toggle()
	_run(1.0)
	var material := _senses.get_shader_layer().get_child(0).get(&"material") as ShaderMaterial
	assert_float(float(material.get_shader_parameter(&"reveal_radius"))).is_less(0.0)

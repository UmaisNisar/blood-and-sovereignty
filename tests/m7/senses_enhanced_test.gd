extends GdUnitTestSuite
## Enhanced Senses (M7 plan D6): `senses` toggles it when the player is free and is refused during a
## conversation, an inspect notice, a menu, a transition or the frame one of them closed; it turns off on a
## location change and when a menu or a conversation opens; `senses_changed` is sent once per change; it fades
## over 0.25 s, also while the tree is paused; and its layers sit between the world and the UI, with the M3
## shader unchanged.

const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const M3_SHADER := "res://tests/art_scene/senses.gdshader"

var _keys: Keys = Keys.new()
var _senses: EnhancedSenses
var _transitioning: bool = false
var _sent: Array[bool] = []


func before_test() -> void:
	_transitioning = false
	_sent.clear()
	EventBus.senses_changed.connect(_on_senses_changed)
	_senses = EnhancedSenses.new()
	_senses.transition_check = func() -> bool: return _transitioning
	get_tree().root.add_child(_senses)


func after_test() -> void:
	if is_instance_valid(_senses):
		_senses.free()
	EventBus.senses_changed.disconnect(_on_senses_changed)
	get_tree().paused = false


func _on_senses_changed(active: bool) -> void:
	_sent.append(active)


func _press() -> void:
	await _keys.press_later(EnhancedSenses.ACTION)


func _screen() -> ColorRect:
	return _senses.get_shader_layer().get_node(^"SensesScreen") as ColorRect


# --- Toggling --------------------------------------------------------------------------------------------

func test_it_starts_off_with_nothing_drawn() -> void:
	assert_bool(_senses.is_active()).is_false()
	assert_float(_senses.get_strength()).is_equal(0.0)
	assert_bool(_screen().visible).is_false()
	assert_float(_senses.fade_seconds).is_equal(0.25)


func test_the_senses_action_toggles_it_and_sends_each_change_once() -> void:
	await _press()
	assert_bool(_senses.is_active()).is_true()
	await _press()
	assert_bool(_senses.is_active()).is_false()
	assert_array(_sent).is_equal([true, false])


func test_set_active_sends_only_real_changes() -> void:
	_senses.set_active(true)
	_senses.set_active(true)
	_senses.set_active(false, true)
	_senses.set_active(false)
	assert_array(_sent).is_equal([true, false])


func test_it_fades_in_and_out_over_a_quarter_second() -> void:
	_senses.set_active(true)
	_senses._process(0.1)
	assert_float(_senses.get_strength()).is_equal_approx(0.4, 0.001)
	assert_bool(_screen().visible).is_true()
	assert_float(float((_screen().material as ShaderMaterial).get_shader_parameter(&"strength"))).is_equal_approx(0.4, 0.001)
	_senses._process(0.2)
	assert_float(_senses.get_strength()).is_equal(1.0)
	_senses.set_active(false)
	_senses._process(0.125)
	assert_float(_senses.get_strength()).is_equal_approx(0.5, 0.001)
	_senses._process(0.2)
	assert_float(_senses.get_strength()).is_equal(0.0)
	assert_bool(_screen().visible).is_false()


func test_it_keeps_fading_while_the_tree_is_paused() -> void:
	assert_int(_senses.process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)
	get_tree().paused = true
	_senses.set_active(true)
	await _keys.wait_until(func() -> bool: return _senses.get_strength() == 1.0, 240)
	assert_float(_senses.get_strength()).is_equal(1.0)


func test_it_is_refused_during_a_dialogue_an_inspect_a_menu_or_a_transition() -> void:
	for blocker: String in ["dialogue", "inspect", "pause", "journal", "debug", "save", "transition"]:
		_raise(blocker)
		assert_bool(_senses.can_toggle()).override_failure_message("toggles during " + blocker).is_false()
		await _press()
		assert_bool(_senses.is_active()).override_failure_message("turned on during " + blocker).is_false()
		_lower(blocker)
		await _keys.next_frame()
		await _press()
		assert_bool(_senses.is_active()).override_failure_message("refused after " + blocker).is_true()
		_senses.set_active(false, true)
	assert_array(_sent).is_equal([true, false, true, false, true, false, true, false, true, false, true, false,
			true, false])


func test_it_is_refused_in_the_frame_a_blocker_closed() -> void:
	_raise("dialogue")
	await _keys.next_frame()
	_lower("dialogue")
	_keys.press(EnhancedSenses.ACTION)
	assert_bool(_senses.is_active()).is_false()
	await _press()
	assert_bool(_senses.is_active()).is_true()


func test_one_blocker_ending_does_not_release_another() -> void:
	_raise("inspect")
	_raise("pause")
	_lower("inspect")
	await _keys.next_frame()
	assert_bool(_senses.toggle()).is_false()
	_lower("pause")
	await _keys.next_frame()
	assert_bool(_senses.toggle()).is_true()


# --- Staying on (M14 §4C G4: off only by the player's toggle, death or a load) --------------------------

func test_a_menu_suspends_the_look_but_senses_stays_on_and_resumes() -> void:
	_senses.set_active(true, true)
	EventBus.menu_opened.emit(&"journal")
	assert_bool(_senses.is_active()).is_true()
	assert_bool(_senses.is_suspended()).is_true()
	_senses._process(0.3)
	assert_float(_senses.get_strength()).override_failure_message("the look fades out under a menu").is_equal(0.0)
	EventBus.menu_closed.emit(&"journal")
	assert_bool(_senses.is_suspended()).is_false()
	_senses._process(0.3)
	assert_float(_senses.get_strength()).override_failure_message("and back in by itself").is_equal(1.0)
	assert_array(_sent).override_failure_message("a suspension is not a change").is_equal([true])


func test_adrian_dying_turns_it_off_and_blocks_it_until_he_respawns() -> void:
	# M8 review: no Senses during the death delay.
	_senses.set_active(true, true)
	EventBus.player_died.emit()
	assert_bool(_senses.is_active()).is_false()
	assert_bool(_senses.toggle()).is_false()
	EventBus.player_respawned.emit()
	await get_tree().process_frame
	assert_bool(_senses.toggle()).is_true()
	assert_bool(_senses.is_active()).is_true()


func test_a_conversation_or_an_inspect_notice_never_turns_it_off() -> void:
	_senses.set_active(true, true)
	EventBus.inspect_requested.emit(PackedStringArray(["A scrap of paper."]))
	assert_bool(_senses.is_active()).is_true()
	assert_bool(_senses.is_suspended()).override_failure_message("a notice leaves the look up").is_false()
	EventBus.inspect_closed.emit()
	EventBus.dialogue_started.emit(&"char_test")
	assert_bool(_senses.is_active()).is_true()
	assert_bool(_senses.is_suspended()).is_true()
	EventBus.dialogue_ended.emit(&"char_test")
	assert_bool(_senses.is_suspended()).is_false()
	assert_array(_sent).is_equal([true])


func test_a_location_change_keeps_it_on_dropping_the_look_until_the_transition_ends() -> void:
	_senses.set_active(true, true)
	_transitioning = true
	SceneRouter.location_changed.emit(&"loc_test")
	assert_bool(_senses.is_active()).is_true()
	assert_float(_senses.get_strength()).is_equal(0.0)
	assert_bool(_screen().visible).is_false()
	_senses._process(0.3)
	assert_float(_senses.get_strength()).override_failure_message("held off while transitioning").is_equal(0.0)
	_transitioning = false
	_senses._process(0.3)
	assert_float(_senses.get_strength()).is_equal(1.0)
	assert_array(_sent).is_equal([true])


func test_a_load_turns_it_off_at_once_and_a_failed_one_does_not() -> void:
	_senses.set_active(true, true)
	SaveManager.load_finished.emit(1, ERR_FILE_CORRUPT)
	assert_bool(_senses.is_active()).is_true()
	SaveManager.load_finished.emit(1, OK)
	assert_bool(_senses.is_active()).is_false()
	assert_float(_senses.get_strength()).is_equal(0.0)
	assert_array(_sent).is_equal([true, false])


func test_leaving_the_tree_while_on_sends_off() -> void:
	_senses.set_active(true)
	_senses.free()
	assert_array(_sent).is_equal([true, false])


# --- Layers and the look ---------------------------------------------------------------------------------

func test_the_shader_layer_sits_above_the_world_and_below_the_ui_and_the_fade() -> void:
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	var ui_layer: int = (main.get_node(^"UI") as CanvasLayer).layer
	var fade_layer: int = (main.get_node(^"Transition") as CanvasLayer).layer
	assert_bool(main.get_node(^"World") is Node2D).is_true()  # the world is on the default canvas, layer 0
	main.free()
	var shader_layer := _senses.get_shader_layer()
	assert_int(shader_layer.layer).is_equal(EnhancedSenses.SHADER_LAYER)
	assert_bool(shader_layer.layer > 0 and shader_layer.layer < ui_layer).is_true()
	assert_bool(_senses.get_rim_layer().layer > shader_layer.layer and _senses.get_rim_layer().layer < ui_layer).is_true()
	assert_bool(fade_layer > ui_layer).is_true()
	assert_bool(_senses.get_rim_layer().follow_viewport_enabled).is_true()
	assert_bool(shader_layer.follow_viewport_enabled).is_false()
	var screen := _screen()
	assert_int(screen.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_array([screen.anchor_left, screen.anchor_top, screen.anchor_right, screen.anchor_bottom]).is_equal(
			[0.0, 0.0, 1.0, 1.0])
	assert_object((screen.material as ShaderMaterial).shader).is_same(EnhancedSenses.SHADER)


## M14 §4C G4: the colour transform is still the approved M3 one, line for line. The only additions are the
## activation ripple's gate (its uniforms and the `gate` that multiplies `strength`), which is 1 everywhere when
## no ripple runs, so the look is unchanged; they are listed here exactly, so nothing else can slip in.
func test_the_shader_is_the_approved_m3_one() -> void:
	var ripple_lines: Array[String] = [
		"uniform vec2 reveal_centre = vec2(0.0);",
		"uniform float reveal_radius = -1.0;",
		"uniform float reveal_flatten = 0.55;",
		"uniform float reveal_outer = 0.0;",
		"vec2 d = SCREEN_UV / SCREEN_PIXEL_SIZE - reveal_centre;",
		"float gate = reveal_radius < 0.0 ? 1.0 : max(step(length(vec2(d.x, d.y / reveal_flatten)), reveal_radius), reveal_outer);",
	]
	var kept := PackedStringArray()
	var removed: int = 0
	for line: String in _code_without_comments(EnhancedSenses.SHADER.code).split("
"):
		if line in ripple_lines:
			removed += 1
		else:
			kept.append(line.replace("strength * gate", "strength"))
	assert_int(removed).is_equal(ripple_lines.size())
	var game_code := "
".join(kept)
	var m3_code := _code_without_comments((load(M3_SHADER) as Shader).code)
	assert_str(game_code).is_equal(m3_code)
	assert_str(game_code).contains("hint_screen_texture, filter_nearest")


# --- Helpers --------------------------------------------------------------------------------------------

func _code_without_comments(code: String) -> String:
	var lines := PackedStringArray()
	for line: String in code.split("\n"):
		var cut: int = line.find("//")
		var kept: String = (line.substr(0, cut) if cut >= 0 else line).strip_edges()
		if not kept.is_empty():
			lines.append(kept)
	return "\n".join(lines)


func _raise(blocker: String) -> void:
	match blocker:
		"dialogue":
			EventBus.dialogue_started.emit(&"char_test")
		"inspect":
			EventBus.inspect_requested.emit(PackedStringArray(["One."]))
		"transition":
			_transitioning = true
		_:
			EventBus.menu_opened.emit(StringName(blocker))


func _lower(blocker: String) -> void:
	match blocker:
		"dialogue":
			EventBus.dialogue_ended.emit(&"char_test")
		"inspect":
			EventBus.inspect_closed.emit()
		"transition":
			_transitioning = false
		_:
			EventBus.menu_closed.emit(StringName(blocker))

extends GdUnitTestSuite
## F10, text overflow (M14 addendum 2): the reusable checker (`fixtures/ui_overflow.gd`) catches each kind of
## overflow, then runs over the UI agent's screens on the 640×360 canvas with long content: the HUD at first light,
## the tracker, the pick-up toast and the hint card, the ability bar on a gamepad with its longest refusal word, the
## interaction prompt, the dialogue box (the longest line the dialogue lint allows with four 80-character responses,
## with and without a portrait), the pause menu alone, then in the real Main: the pause menu, the settings screen,
## an inspect notice, the operations board, the roster, the map table and a long dawn report; and the end card.
## Each check also requires visible text, so a screen that failed to open can't pass by showing nothing.

const UiOverflow := preload("res://tests/m14/fixtures/ui_overflow.gd")
const BarFakes := preload("res://tests/m14/fixtures/abilitybar_fakes.gd")
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
## The dialogue lint's limits: lines under 140 characters, responses at most 80.
const LONG_LINE := "Six people, written down like cargo, and a boat that comes for them before the bells; Hanne knows the names, and so might the Factor."
const LONG_RESPONSE := "I will get them out tonight, whatever it costs me, and nobody on this quay knows."

var _layer: CanvasLayer


class OneStep extends DialogueSession:
	var step: DialogueStep

	func start(_dialogue: Resource, _start_title: String, _character_id: StringName) -> DialogueStep:
		return step


func before_test() -> void:
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)


func after_test() -> void:
	_layer.free()
	get_tree().paused = false


func _host(size: Vector2, at: Vector2 = Vector2.ZERO) -> Control:
	var host := Control.new()
	host.position = at
	host.size = size
	_layer.add_child(host)
	return host


func _label(parent: Control, text: String, rect: Rect2, wrap: bool = false) -> Label:
	var label := Label.new()
	parent.add_child(label)
	PixelUi.style_label(label, PixelUi.BONE_2)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.text = text
	label.position = rect.position
	label.size = rect.size
	return label


func _check(root: Control) -> void:
	assert_array(Array(UiOverflow.problems(root))).override_failure_message(
			"\n".join(UiOverflow.problems(root))).is_empty()
	var shown: int = 0
	for node: Node in root.find_children("*", "Label", true, false):
		shown += 1 if (node as Label).is_visible_in_tree() and not (node as Label).text.is_empty() else 0
	assert_int(shown).override_failure_message("%s shows no text: nothing was checked" % root.name).is_greater(0)


# --- The checker ---------------------------------------------------------------------------------------

func test_the_checker_passes_text_that_fits() -> void:
	var host := _host(Vector2(200, 60))
	_label(host, "Short.", Rect2(0, 0, 200, 17))
	_label(host, "A longer line that wraps onto a second row in its box.", Rect2(0, 20, 200, 40), true)
	_check(host)


func test_the_checker_catches_a_clipped_line_too_many_wrapped_lines_and_a_label_out_of_place() -> void:
	var host := _host(Vector2(200, 60))
	_label(host, "A single line much too long for its narrow label.", Rect2(0, 0, 60, 17))
	var wrapped := _label(host, "Five words wrap past one row in this narrow box, and more.", Rect2(0, 20, 120, 17),
			true)
	wrapped.max_lines_visible = 1
	_label(host, "Out", Rect2(180, 50, 40, 17))
	_label(_host(Vector2(100, 20), Vector2(600, 350)), "Off", Rect2(0, 0, 40, 17))
	var found := UiOverflow.problems(host)
	assert_int(found.size()).is_equal(3)
	assert_str(found[0]).contains("clipped")
	assert_str(found[1]).contains("lines visible")
	assert_str(found[2]).contains("outside its parent")
	var off := _layer.get_child(_layer.get_child_count() - 1) as Control
	assert_str("\n".join(UiOverflow.problems(off))).contains("outside the view")


func test_the_checker_accepts_long_text_inside_a_scroll_container_and_catches_a_static_rich_text() -> void:
	var host := _host(Vector2(200, 60))
	var scroll := ScrollContainer.new()
	scroll.size = Vector2(200, 60)
	host.add_child(scroll)
	var long := Label.new()
	long.custom_minimum_size = Vector2(180, 0)
	long.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	long.text = "Row. ".repeat(80)
	scroll.add_child(long)
	_check(host)
	var rich := RichTextLabel.new()
	rich.scroll_active = false
	rich.text = "Row.\n".repeat(20)
	rich.position = Vector2(0, 0)
	rich.size = Vector2(100, 30)
	host.add_child(rich)
	await get_tree().process_frame
	assert_str("\n".join(UiOverflow.problems(host))).contains("doesn't scroll")


# --- The UI agent's screens --------------------------------------------------------------------------------

func test_the_hud_tracker_and_cards_fit_with_long_content() -> void:
	var cycle := Fakes.FakeNightCycle.new()
	cycle.phase = NightPhase.NIGHT
	_layer.add_child(cycle)
	var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	hud.night_cycle = cycle
	_layer.add_child(hud)
	cycle.start_night()
	cycle.lit = true
	cycle.first_light.emit()
	_check(hud)
	var toast := (load("res://ui/notice/pickup_toast.tscn") as PackedScene).instantiate() as GuidanceCard
	_layer.add_child(toast)
	# M14 G9: the objective is a notice on this card now (the tracker draws nothing).
	var tracker := (load("res://ui/hud/objective_tracker.tscn") as PackedScene).instantiate() as ObjectiveTracker
	_layer.add_child(tracker)
	tracker.notice = toast
	tracker.set_line("Free the people held in the Sable warehouse at the east end of the quay, before the boat "
			+ "comes for them at first light.")
	toast.advance(0.1)
	_check(toast)
	toast.clear()
	toast.push(&"item_t", "Picked up: The quay contact's letter, sealed in brown wax",
			"Where the people are held. Plan the warehouse on the HQ board, then take the quay door at night.",
			"[J] Journal › Notes")
	toast.advance(0.1)
	_check(toast)
	toast.clear()  # one notice at a time (G10): the hint card shows once the toast is done
	var card := (load("res://ui/notice/hint_card.tscn") as PackedScene).instantiate() as GuidanceCard
	_layer.add_child(card)
	card.push(&"hint_t", "", "A guard sees only inside the pale cone in front of him. Stay out of it. A ? means "
			+ "he heard something. A ! means he saw you. Hold {interact} behind him to take him quietly.")
	card.advance(0.1)
	_check(card)
	for shown: Control in [toast, card]:
		assert_bool(Rect2(0, 0, 640, 360).encloses(shown.get_global_rect())).is_true()


func test_the_ability_bar_and_prompt_fit_on_a_gamepad_with_the_longest_words() -> void:
	BarFakes.install_actions()
	var fakes: Array[BarFakes.FakeAbility] = BarFakes.three()  # M14 G2: Adrian's three abilities
	for fake: BarFakes.FakeAbility in fakes:
		_layer.add_child(fake)
	var bar := (load("res://ui/hud/ability_bar.tscn") as PackedScene).instantiate() as AbilityBar
	_layer.add_child(bar)
	for node: Node in get_tree().get_nodes_in_group(AbilityStatus.GROUP):
		if not fakes.has(node):
			node.remove_from_group(AbilityStatus.GROUP)
	for device: InputGlyphs.Device in [InputGlyphs.Device.KEYBOARD, InputGlyphs.Device.JOYPAD]:
		bar.set_device(device)
		for reason: StringName in [AbilityStatus.REASON_NO_TARGET, AbilityStatus.REASON_COOLDOWN]:
			fakes[2].use_refused.emit(reason)
			_check(bar)
	BarFakes.remove_actions()
	var prompt := (load("res://ui/prompt/interaction_prompt.tscn") as PackedScene).instantiate() as InteractionPrompt
	_layer.add_child(prompt)
	for verb: String in ["Inspect", "Talk", "Rest", "Take", "Open", "Feed", "Leave"]:
		prompt.show_verb(verb)
		_check(prompt)


func test_the_dialogue_box_fits_the_longest_line_and_four_long_responses_with_and_without_a_portrait() -> void:
	for portrait: Texture2D in [load("res://assets/portraits/portrait_adrian.png") as Texture2D, null]:
		var box := (load("res://ui/dialogue/dialogue_box.tscn") as PackedScene).instantiate() as DialogueBox
		box.characters_per_second = 0.0
		var session := OneStep.new()
		session.step = DialogueStep.new()
		session.step.speaker_name = "The quay contact"
		session.step.portrait = portrait
		session.step.text = LONG_LINE
		for i: int in 4:
			var response := DialogueResponseView.new()
			response.text = LONG_RESPONSE
			session.step.responses.append(response)
		box.session_factory = func() -> DialogueSession: return session
		_layer.add_child(box)
		box.open(&"char_slice_contact", null, "start")
		await get_tree().process_frame
		_check(box)
		box.free()


func test_the_pause_menu_fits() -> void:
	var pause := (load("res://ui/menus/pause_menu.tscn") as PackedScene).instantiate() as PauseMenu
	_layer.add_child(pause)
	pause.open()
	await get_tree().process_frame
	_check(pause)
	pause.close()
	get_tree().paused = false


func test_the_menus_and_hq_screens_in_main_fit_with_the_real_content() -> void:
	var saved: Array = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds,
			SaveManager.save_dir, Audio.settings_path]
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	SaveManager.save_dir = "user://test_saves/m14_ui_overflow"
	Audio.settings_path = "user://test_settings/m14_ui_overflow.cfg"
	GameState.reset()
	GameState.set_flag(&"flag_slice_active")
	var main := (load("res://core/main/main.tscn") as PackedScene).instantiate()
	main.set(&"start_location", &"loc_slice_docks")
	main.set(&"start_spawn", &"rest")
	add_child(main)
	await await_signal_on(SceneRouter, "transition_finished", [], 4000)
	var ui := main.get_node(^"UI")
	var pause := ui.get_node(^"PauseMenu") as PauseMenu
	pause.open()
	await get_tree().process_frame
	_check(pause)
	var audio := pause.get_audio_screen()
	audio.open()
	await get_tree().process_frame
	_check(audio)
	audio.close()
	pause.close()
	get_tree().paused = false
	var notice := ui.get_node(^"InspectNotice") as Control
	notice.call(&"open", PackedStringArray([LONG_LINE, LONG_LINE + " " + LONG_LINE]))
	await get_tree().process_frame
	_check(notice)
	notice.call(&"_close")
	for path: NodePath in [^"OperationsBoard", ^"RosterPanel", ^"PoliticsScreen"]:
		var screen := ui.get_node(path) as Control
		screen.call(&"open")
		if not screen.is_visible_in_tree() and screen.has_method(&"refresh"):  # the map table opens at the HQ only
			screen.call(&"refresh")
			screen.call(&"_show_screen")
		await get_tree().process_frame
		_check(screen)
		screen.call(&"close")
		get_tree().paused = false
	var report := DawnReport.new()
	report.night = 2
	report.roster_lines = PackedStringArray([LONG_LINE])
	report.political_lines = PackedStringArray([LONG_LINE, LONG_LINE])
	report.autosave_error = ERR_FILE_CANT_WRITE
	var dawn := ui.get_node(^"DawnReport") as Control
	dawn.call(&"show_report", report)
	await get_tree().process_frame
	_check(dawn)
	main.free()
	get_tree().paused = false
	SceneRouter.setup(null, null, null, null)
	SceneRouter.fade_out_seconds = saved[0]
	SceneRouter.fade_in_seconds = saved[1]
	SceneRouter.first_fade_in_seconds = saved[2]
	SaveManager.save_dir = saved[3]
	Audio.settings_path = saved[4]
	GameState.reset()


func test_the_end_card_fits_the_authored_ending() -> void:
	var card := (load("res://ui/title/slice_end_card.tscn") as PackedScene).instantiate() as SliceEndCard
	add_child(card)
	card.open()
	await get_tree().process_frame
	_check(card.get_node(^"Root") as Control)
	card.free()
	get_tree().paused = false
	SliceEndCard.reset_session()

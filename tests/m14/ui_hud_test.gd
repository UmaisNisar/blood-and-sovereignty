extends GdUnitTestSuite
## The minimal HUD (M14 addendum 2, F1, F3; addendum 3, G3 and G9): Health only (no Blood bar or icon), icon-led bars
## with no panel and no words; a restore of Health pulses its bar (feeding's recovery), a loss doesn't, and nothing
## moves while it does; the HUD hides in menus and conversations. No persistent objective over play: the tracker
## draws nothing and announces a real change once, as a "New objective" notice that fades, after a conversation
## when it changed during one. The ability bar has no cost UI, and keys without brackets. The dialogue box hides
## the portrait slot for a speaker with none and starts the text at the margin. Fake NightCycle; the real EventBus.

const HUD_SCENE := "res://ui/hud/hud.tscn"
const BOX_SCENE := "res://ui/dialogue/dialogue_box.tscn"
const PORTRAIT := "res://assets/portraits/portrait_adrian.png"
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const BarFakes := preload("res://tests/m14/fixtures/abilitybar_fakes.gd")


class OneStep extends DialogueSession:
	var step: DialogueStep

	func start(_dialogue: Resource, _start_title: String, _character_id: StringName) -> DialogueStep:
		return step


var _layer: CanvasLayer
var _cycle: Fakes.FakeNightCycle


func before_test() -> void:
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_cycle = Fakes.FakeNightCycle.new()
	_cycle.phase = NightPhase.NIGHT
	_layer.add_child(_cycle)


func after_test() -> void:
	_layer.free()


func _hud() -> Hud:
	var hud := (load(HUD_SCENE) as PackedScene).instantiate() as Hud
	hud.night_cycle = _cycle
	_layer.add_child(hud)
	hud.set_process(false)
	return hud


func _layout(root: Control) -> Dictionary[String, Rect2]:
	var rects: Dictionary[String, Rect2] = {}
	for node: Node in root.find_children("*", "Control", true, false):
		if node.name != "Fill":
			rects[String(root.get_path_to(node))] = (node as Control).get_global_rect()
	return rects


func test_the_hud_is_health_and_the_night_with_no_blood_no_panel_and_no_words_for_health() -> void:
	var hud := _hud()
	assert_int(hud.find_children("*", "Panel", true, false).size()).is_equal(0)
	for icon: NodePath in [^"Box/HealthIcon", ^"Box/NightIcon"]:
		assert_object((hud.get_node(icon) as TextureRect).texture).is_not_null()
	for gone: NodePath in [^"Box/BloodIcon", ^"Box/BloodTrack", ^"FirstLightNotice"]:
		assert_object(hud.get_node_or_null(gone)).override_failure_message(String(gone)).is_null()
	var words: PackedStringArray = []
	for label: Node in hud.find_children("*", "Label", true, false):
		if (label as Label).is_visible_in_tree():
			words.append((label as Label).text)
	assert_array(Array(words)).is_equal(["Night"])
	assert_vector((hud.get_node(^"Box") as Control).size).is_equal(Hud.BOX_SIZE)
	# Health is the primary indicator: the longest and thickest bar.
	assert_int(Hud.BAR_SIZE.x).is_greater(Hud.NIGHT_BAR_SIZE.x)
	assert_int(Hud.BAR_SIZE.y).is_greater(Hud.NIGHT_BAR_SIZE.y)
	EventBus.player_health_changed.emit(50, 100)
	assert_int(hud.get_health_fill_width()).is_equal(Hud.fill_width(50, 100, Hud.BAR_SIZE.x))


func test_a_restore_pulses_its_bar_a_loss_does_not_and_nothing_moves() -> void:
	var hud := _hud()
	var before := _layout(hud)
	EventBus.player_health_changed.emit(100, 100)  # the first value: no pulse
	assert_bool(hud.is_pulsing()).is_false()
	EventBus.player_health_changed.emit(40, 100)
	assert_bool(hud.is_pulsing()).is_false()
	EventBus.player_health_changed.emit(70, 100)  # feeding
	assert_bool(hud.is_pulsing()).is_true()
	var fill := hud.get_node(^"Box/HealthTrack/Fill") as ColorRect
	assert_that(fill.color).is_equal(Hud.HEALTH_PULSE)
	hud.advance(hud.pulse_seconds * 0.5)
	assert_that(fill.color).is_not_equal(Hud.HEALTH_PULSE)
	assert_that(fill.color).is_not_equal(Hud.HEALTH_FILL)
	hud.advance(hud.pulse_seconds)
	assert_bool(hud.is_pulsing()).is_false()
	assert_that(fill.color).is_equal(Hud.HEALTH_FILL)
	assert_dict(_layout(hud)).is_equal(before)


func test_the_hud_hides_in_a_conversation_and_under_a_menu() -> void:
	var hud := _hud()
	EventBus.dialogue_started.emit(&"char_test")
	assert_bool(hud.visible).is_false()
	EventBus.dialogue_ended.emit(&"char_test")
	assert_bool(hud.visible).is_true()
	EventBus.menu_opened.emit(&"pause")
	assert_bool(hud.visible).is_false()
	EventBus.menu_closed.emit(&"pause")
	assert_bool(hud.visible).is_true()


func test_first_light_reads_in_the_warning_colour() -> void:
	var hud := _hud()
	var word := hud.get_node(^"Box/NightLabel") as Label
	assert_that(word.get_theme_color(&"font_color")).is_equal(PixelUi.role_color(PixelUi.Role.SECONDARY))
	_cycle.start_night()
	_cycle.lit = true
	_cycle.first_light.emit()
	assert_str(hud.get_night_word()).is_equal("First light")
	assert_that(word.get_theme_color(&"font_color")).is_equal(PixelUi.role_color(PixelUi.Role.WARNING))


func test_no_persistent_objective_a_change_is_one_notice_that_fades_and_one_in_a_conversation_waits() -> void:
	var tracker := (load("res://ui/hud/objective_tracker.tscn") as PackedScene).instantiate() as ObjectiveTracker
	var card := (load("res://ui/notice/pickup_toast.tscn") as PackedScene).instantiate() as GuidanceCard
	for node: Node in [tracker, card]:
		_layer.add_child(node)
		node.set_process(false)
	tracker.notice = card
	assert_int(tracker.find_children("*", "Label", true, false).size()).is_equal(0)  # it draws nothing
	tracker.set_line("Find the letter.")
	assert_bool(tracker.is_shown()).is_false()
	card.advance(0.0)
	assert_bool(card.is_showing()).is_true()
	assert_array(Array(card.get_texts())).contains(["New objective", "Find the letter."])
	card.advance(card.show_seconds * 0.5)
	assert_float(card.modulate.a).is_equal(1.0)
	card.advance(card.show_seconds - card.fade_seconds * 0.5 - card.show_seconds * 0.5)
	assert_float(card.modulate.a).is_between(0.01, 0.99)  # fading away
	card.advance(card.fade_seconds)
	assert_bool(card.is_showing()).is_false()
	assert_bool(tracker.is_announcing()).is_false()
	assert_str(tracker.get_line()).is_equal("Find the letter.")  # still known (the journal holds the list)
	EventBus.dialogue_started.emit(&"char_test")
	tracker.set_line("Take the letter to Hanne.")
	card.advance(10.0)  # the conversation: nothing is spent
	assert_bool(card.visible).is_false()
	assert_bool(tracker.is_announcing()).is_true()
	EventBus.dialogue_ended.emit(&"char_test")
	card.advance(0.0)
	assert_bool(card.is_showing()).is_true()
	assert_array(Array(card.get_texts())).contains(["Take the letter to Hanne."])


func test_the_bar_shows_no_cost_and_keys_without_brackets() -> void:
	BarFakes.install_actions()
	var abilities := BarFakes.three()
	for node: Node in abilities:
		_layer.add_child(node)
	var bar := (load("res://ui/hud/ability_bar.tscn") as PackedScene).instantiate() as AbilityBar
	_layer.add_child(bar)
	bar.set_process(false)
	for node: Node in get_tree().get_nodes_in_group(AbilityStatus.GROUP):
		if node not in abilities:
			node.remove_from_group(AbilityStatus.GROUP)
	bar.set_device(InputGlyphs.Device.KEYBOARD)
	var slots := bar.get_slots()
	assert_int(slots.size()).is_equal(3)
	for slot: AbilityBarSlot in slots:
		assert_object(slot.get_node_or_null(^"Content/Cost")).is_null()
		assert_object(slot.get_node_or_null(^"Content/CostTab")).is_null()
	assert_str(slots[0].get_key_text()).is_equal("Shift")
	bar.set_device(InputGlyphs.Device.JOYPAD)
	assert_str(slots[1].get_key_text()).is_equal("Y")
	BarFakes.remove_actions()


func test_a_speaker_without_a_portrait_has_no_empty_frame() -> void:
	var box := (load(BOX_SCENE) as PackedScene).instantiate() as DialogueBox
	box.characters_per_second = 0.0
	var session := OneStep.new()
	box.session_factory = func() -> DialogueSession: return session
	_layer.add_child(box)
	var line := box.get_node(^"Body/Line") as Label
	session.step = _step("The quay contact", null)
	box.open(&"char_slice_contact", null, "start")
	await get_tree().process_frame
	assert_bool(box.is_portrait_shown()).is_false()
	# M14 review: the text keeps its place whoever speaks (no 76 px jump between speakers).
	assert_float(line.position.x).is_equal(float(DialogueBox.TEXT_LEFT))
	box.call(&"_close")
	session.step = _step("Hanne", load(PORTRAIT) as Texture2D)
	box.open(&"char_slice_hanne", null, "start")
	await get_tree().process_frame
	assert_bool(box.is_portrait_shown()).is_true()
	assert_float(line.position.x).is_equal(float(DialogueBox.TEXT_LEFT))
	box.call(&"_close")


func _step(speaker: String, portrait: Texture2D) -> DialogueStep:
	var step := DialogueStep.new()
	step.speaker_name = speaker
	step.portrait = portrait
	step.text = "Sable's warehouse. East end of the quay."
	return step

extends GdUnitTestSuite
## M14 addendum 3, G9 and G10 (agent UI2), plus QA B1 and B2: no persistent objective over play; a real objective
## change is one notice that fades, never on the first read or a load, never repeated; a notice stays up for a
## reading time that scales with its text (a minimum and a cap); one notice over play at a time across both cards;
## ordinary notices wait out a fight and a conversation, a critical one shows in a fight; fight hints are moments
## (shown at once in the fight, dropped once their moment or the fight is over); the player dismisses a non-critical
## notice with `dismiss_notice` (keyboard and gamepad, its key in the card's corner), never a critical one. And no
## Blood UI on the HUD. Fake Quests and NightCycle; the real GameState (reset around each test).

const FakeQuests := preload("res://tests/m7/fixtures/ui_fake_quests.gd")
const Fixtures := preload("res://tests/m7/fixtures/ui_quest_fixtures.gd")
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const GATE := &"flag_test_gate"

var _layer: CanvasLayer
var _quests: FakeQuests
var _cycle: Fakes.FakeNightCycle
var _director: GuidanceDirector
var _tracker: ObjectiveTracker
var _toast: GuidanceCard
var _card: GuidanceCard
var _fight: bool = false
var _loading: bool = false
var _dropped: Array[StringName] = []
var _keys: Keys = Keys.new()


func before_test() -> void:
	GuidanceDirector.announce_new_game = false  # a New Game started by another suite must not leak in
	GameState.reset()
	GameState.set_flag(GATE)
	_fight = false
	_loading = false
	_dropped.clear()
	_quests = FakeQuests.new()
	_quests.registry = Fixtures.quests()
	_cycle = Fakes.FakeNightCycle.new()
	_cycle.phase = NightPhase.NIGHT
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_layer.add_child(_cycle)
	_tracker = (load("res://ui/hud/objective_tracker.tscn") as PackedScene).instantiate() as ObjectiveTracker
	_toast = (load("res://ui/notice/pickup_toast.tscn") as PackedScene).instantiate() as GuidanceCard
	_card = (load("res://ui/notice/hint_card.tscn") as PackedScene).instantiate() as GuidanceCard
	for node: Node in [_tracker, _toast, _card]:
		_layer.add_child(node)
		node.set_process(false)  # time is driven by advance() here
	_card.dropped.connect(func(key: StringName) -> void: _dropped.append(key))
	_director = _make_director()
	_quests.set_status(Fixtures.Q_SEAL, QuestStatus.ACTIVE)  # what the player already has to do on arrival
	_layer.add_child(_director)
	_director.set_process(false)
	await get_tree().process_frame  # the director's first read of the tracker's line


func _make_director() -> GuidanceDirector:
	var director := GuidanceDirector.new()
	director.gate_flag = GATE
	director.tracker = _tracker
	director.toast = _toast
	director.hint_card = _card
	director.quests = _quests
	director.night_cycle = _cycle
	director.hint_registry = _registry()
	director.item_registry = Fixtures.items()
	director.flag_registry = IdRegistry.new()
	director.loading_check = func() -> bool: return _loading
	director.hints_enabled_check = func() -> bool: return true
	director.combat_check = func() -> bool: return _fight
	return director


func after_test() -> void:
	_layer.free()
	_quests.free()
	GameState.reset()


func _hint(id: StringName, event: StringName, moment: float = 0.0) -> HintData:
	var hint := HintData.new()
	hint.id = id
	hint.trigger = HintData.Trigger.EVENT
	hint.event = event
	hint.text = "Hint %s." % id
	hint.moment_seconds = moment
	return hint


func _registry() -> HintRegistry:
	var registry := HintRegistry.new()
	registry.hints = [_hint(&"hint_t_item", &"item_gained"), _hint(&"hint_t_windup", &"enemy_wind_up"),
			_hint(&"hint_t_takedown", &"takedown_opportunity", 2.0)]
	return registry


# --- G9: objectives ----------------------------------------------------------------------------------------

func test_no_persistent_objective_in_main_and_the_tracker_draws_nothing() -> void:
	var scene := (load("res://ui/hud/objective_tracker.tscn") as PackedScene).instantiate() as ObjectiveTracker
	assert_int(scene.find_children("*", "Label", true, false).size()).is_equal(0)
	scene.free()
	assert_str(_tracker.get_line()).is_equal("Find the letter")
	assert_bool(_tracker.visible).is_false()
	assert_str(_tracker.get_text()).is_empty()


## M14 review: a New Game (GameStart sets the one-shot) announces its first objective, so the first step is named on
## screen; the flag is spent by that first read.
func test_a_new_game_announces_its_first_objective_once() -> void:
	_director.free()
	_tracker.free()  # a fresh Main: nothing read or announced yet
	_tracker = (load("res://ui/hud/objective_tracker.tscn") as PackedScene).instantiate() as ObjectiveTracker
	_layer.add_child(_tracker)
	_tracker.set_process(false)
	GuidanceDirector.announce_new_game = true
	_director = _make_director()
	_layer.add_child(_director)
	_director.set_process(false)
	await get_tree().process_frame
	_toast.advance(0.0)
	assert_bool(_toast.is_showing()).override_failure_message("a New Game's first objective was not announced").is_true()
	assert_bool(GuidanceDirector.announce_new_game).is_false()


func test_the_first_read_and_a_load_announce_nothing_a_real_change_once() -> void:
	_toast.advance(0.0)
	assert_bool(_toast.is_showing()).override_failure_message("QA B2: the first read was announced").is_false()
	_loading = true  # Continue: the save restores another objective
	_quests.set_status(Fixtures.Q_SEAL, QuestStatus.COMPLETED)
	_quests.set_status(Fixtures.Q_LANTERN, QuestStatus.ACTIVE)
	_quests.notify()
	_loading = false
	SaveManager.load_finished.emit(1, OK)
	_toast.advance(0.0)
	assert_str(_tracker.get_line()).is_equal("Ask the watchman")
	assert_bool(_toast.is_showing()).override_failure_message("QA B2: a load was announced").is_false()
	_quests.set_done(Fixtures.Q_LANTERN, [&"obj_ask"])  # a real change in play
	_quests.notify()
	_toast.advance(0.0)
	assert_bool(_toast.is_showing()).is_true()
	assert_array(Array(_toast.get_texts())).is_equal([ObjectiveTracker.HEADING, "Follow the lamplighter"])
	_toast.advance(_toast.show_seconds)
	_quests.set_done(Fixtures.Q_LANTERN, [])  # back to an objective already announced: not repeated
	_quests.notify()
	_quests.set_done(Fixtures.Q_LANTERN, [&"obj_ask"])
	_quests.notify()
	_toast.advance(0.0)
	assert_bool(_toast.is_showing()).override_failure_message("an instruction was repeated").is_false()


func test_an_objective_notice_fades_in_and_out_and_a_newer_one_replaces_one_still_waiting() -> void:
	EventBus.dialogue_started.emit(&"char_test")
	_quests.set_done(Fixtures.Q_SEAL, [&"obj_find"])
	_quests.notify()
	_quests.set_status(Fixtures.Q_SEAL, QuestStatus.COMPLETED)
	_quests.set_status(Fixtures.Q_RIVER, QuestStatus.ACTIVE)
	_quests.notify()
	EventBus.dialogue_ended.emit(&"char_test")
	assert_int(_toast.get_queued_count()).is_equal(0)  # the newer line replaced the waiting one
	_toast.advance(0.0)
	assert_float(_toast.modulate.a).is_equal(0.0)
	_toast.advance(_toast.fade_seconds)
	assert_float(_toast.modulate.a).is_equal(1.0)
	assert_array(Array(_toast.get_texts())).contains([_tracker.get_line()])
	_toast.advance(_toast.show_seconds - 2.0 * _toast.fade_seconds + _toast.fade_seconds * 0.5)
	assert_float(_toast.modulate.a).is_between(0.01, 0.99)
	_toast.advance(_toast.fade_seconds)
	assert_bool(_toast.is_showing()).is_false()


# --- G10: reading time ------------------------------------------------------------------------------------

func test_the_reading_time_scales_with_the_text_between_a_minimum_and_a_cap() -> void:
	assert_float(_card.reading_seconds(0)).is_equal(_card.min_seconds)
	assert_float(_card.reading_seconds(10)).is_equal(_card.min_seconds)
	var medium: float = _card.reading_seconds(90)
	var long: float = _card.reading_seconds(150)
	assert_float(medium).is_greater(_card.min_seconds)
	assert_float(long).is_greater(medium)
	assert_float(_card.reading_seconds(5000)).is_equal(_card.max_seconds)
	assert_float(medium).is_equal_approx(_card.reading_base_seconds + 90 / _card.reading_chars_per_second, 0.001)
	_card.push(&"short", "", "Mind the grate.")
	_card.advance(0.0)
	var short_time: float = _card.show_seconds
	_card.clear()
	_card.push(&"long", "", "A guard sees only inside the pale cone in front of him. Stay out of it. A question mark "
			+ "means he heard something; an exclamation mark means he saw you.")
	_card.advance(0.0)
	assert_float(_card.show_seconds).is_greater(short_time)
	_card.advance(_card.show_seconds - 0.1)
	assert_bool(_card.is_showing()).is_true()  # still up near the end of its reading time
	_card.advance(0.2)
	assert_bool(_card.is_showing()).is_false()


func test_one_notice_over_play_at_a_time_across_both_cards() -> void:
	_toast.push(&"item_a", "Picked up: a key", "It opens a door.")
	_card.push(&"hint_a", "", "A hint.")
	for i: int in 3:
		_toast.advance(0.0)
		_card.advance(0.0)
	assert_bool(_toast.is_showing() and _card.is_showing()).override_failure_message("stacked").is_false()
	assert_bool(_toast.is_showing()).is_true()
	_toast.advance(_toast.show_seconds)
	_card.advance(0.0)
	assert_bool(_card.is_showing()).is_true()
	assert_bool(_toast.is_showing()).is_false()


# --- G10: deferred in a fight and in dialogue; critical ones interrupt -------------------------------------

func test_ordinary_notices_wait_out_a_fight_and_a_conversation_a_critical_one_shows_in_a_fight() -> void:
	_fight = true
	GameState.add_item(Fixtures.ITEM_KEY)  # a pick-up during the fight
	_toast.advance(5.0)
	assert_bool(_toast.is_showing()).is_false()
	assert_str(String(_toast.get_current_key())).is_equal(String(Fixtures.ITEM_KEY))
	_cycle.start_night()
	_cycle.first_light.emit()  # critical
	_toast.advance(0.0)
	assert_bool(_toast.is_showing()).is_true()
	assert_str(String(_toast.get_current_key())).is_equal(String(GuidanceDirector.FIRST_LIGHT_KEY))
	assert_str(_toast.get_dismiss_key()).is_empty()  # never dismissed
	assert_bool(_toast.dismiss()).is_false()
	_toast.advance(_toast.show_seconds)
	_toast.advance(10.0)
	assert_bool(_toast.is_showing()).is_false()  # the pick-up still waits for the fight to end
	_fight = false
	EventBus.dialogue_started.emit(&"char_test")
	_toast.advance(1.0)
	assert_bool(_toast.is_showing()).is_false()  # and for the conversation
	EventBus.dialogue_ended.emit(&"char_test")
	_toast.advance(0.0)
	assert_bool(_toast.is_showing()).is_true()
	assert_str(String(_toast.get_current_key())).is_equal(String(Fixtures.ITEM_KEY))


func test_a_notice_on_screen_steps_aside_for_a_fight_and_resumes_its_time_after() -> void:
	_toast.push(&"item_a", "Picked up: a key", "It opens a door.")
	_toast.advance(0.0)
	_toast.advance(1.0)
	_fight = true
	_toast.advance(0.0)
	assert_bool(_toast.is_showing()).is_false()
	_toast.advance(30.0)
	_fight = false
	_toast.advance(0.0)
	assert_bool(_toast.is_showing()).is_true()
	_toast.advance(_toast.show_seconds - 1.0 - 0.05)
	assert_bool(_toast.is_showing()).is_true()  # the fight's time was not spent


# --- QA B1: fight hints are moments -----------------------------------------------------------------------

func test_a_fight_hint_shows_at_once_in_the_fight_even_over_an_ordinary_notice() -> void:
	_toast.push(&"item_a", "Picked up: a key", "It opens a door.")
	_toast.advance(0.0)
	_fight = true
	_director.fire_event(&"enemy_wind_up")
	assert_float(GuidanceDirector.moment_seconds(_director.hint_registry.find(&"hint_t_windup"))) \
			.is_equal(GuidanceDirector.DEFAULT_MOMENT_SECONDS)
	_toast.advance(0.0)
	_card.advance(0.0)
	assert_bool(_card.is_showing()).is_true()
	assert_str(String(_card.get_current_key())).is_equal("hint_t_windup")
	assert_bool(_toast.is_showing()).is_false()


func test_a_moment_hint_is_dropped_once_its_moment_or_its_fight_is_over_and_can_come_back() -> void:
	EventBus.dialogue_started.emit(&"char_test")  # something holds the card past the moment
	_director.fire_event(&"takedown_opportunity")
	_card.advance(2.5)
	EventBus.dialogue_ended.emit(&"char_test")
	_card.advance(0.0)
	assert_bool(_card.is_showing()).is_false()
	assert_array(_dropped).contains([&"hint_t_takedown"])
	assert_bool(GameState.has_flag(HintData.seen_flag_for(&"hint_t_takedown"))).is_false()
	_fight = true
	_director.fire_event(&"enemy_wind_up")
	_fight = false  # the last guard fell before the card could show it
	_card.advance(0.0)
	assert_bool(_card.is_showing()).override_failure_message("QA B1: a wind-up hint after the fight").is_false()
	assert_array(_dropped).contains([&"hint_t_windup"])
	_fight = true
	_director.fire_event(&"enemy_wind_up")  # its moment came back
	_card.advance(0.0)
	assert_str(String(_card.get_current_key())).is_equal("hint_t_windup")
	assert_bool(_card.is_showing()).is_true()


# --- G10: dismiss -----------------------------------------------------------------------------------------

func test_the_dismiss_action_is_bound_on_keyboard_and_gamepad_without_a_clash() -> void:
	assert_bool(InputMap.has_action(GuidanceCard.DISMISS_ACTION)).is_true()
	var mine: Array[InputEvent] = InputMap.action_get_events(GuidanceCard.DISMISS_ACTION)
	assert_bool(mine.any(func(event: InputEvent) -> bool: return event is InputEventKey)).is_true()
	assert_bool(mine.any(func(event: InputEvent) -> bool: return event is InputEventJoypadButton)).is_true()
	for action: StringName in InputMap.get_actions():
		if action == GuidanceCard.DISMISS_ACTION or String(action).begins_with("ui_"):
			continue
		for event: InputEvent in InputMap.action_get_events(action):
			for own: InputEvent in mine:
				assert_bool(own.is_match(event, false)).override_failure_message(
						"%s shares a binding with %s" % [action, GuidanceCard.DISMISS_ACTION]).is_false()


func test_the_player_dismisses_a_notice_with_the_action_and_its_key_shows_in_the_corner() -> void:
	_card.push(&"hint_a", "", "A long hint the player has already read and wants out of the way.")
	_card.advance(0.0)
	_card.advance(0.5)
	assert_str(_card.get_dismiss_key()).is_not_empty()
	var key := _card.get_node(^"DismissKey") as Control
	assert_bool(_card.get_global_rect().encloses(key.get_global_rect())).is_true()
	await _keys.next_frame()
	var press := InputEventAction.new()
	press.action = GuidanceCard.DISMISS_ACTION
	press.pressed = true
	get_tree().root.push_input(press)
	_card.advance(_card.fade_seconds * 0.5)
	assert_float(_card.modulate.a).is_less(1.0)  # fading out at once
	_card.advance(_card.fade_seconds)
	assert_bool(_card.is_showing()).is_false()


# --- G3: no Blood UI ----------------------------------------------------------------------------------------

func test_the_hud_has_no_blood_meter_or_icon() -> void:
	var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	_layer.add_child(hud)
	for node: Node in hud.find_children("*", "", true, false):
		assert_bool(String(node.name).to_lower().contains("blood")).override_failure_message(String(node.name)) \
				.is_false()
	assert_bool(hud.get(&"vitals") == null and not hud.has_method(&"set_blood")).is_true()
	assert_bool((load("res://ui/hud/hud_icons.gd") as Script).get_script_constant_map().has("DROP")).is_false()

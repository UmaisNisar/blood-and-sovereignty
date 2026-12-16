extends GdUnitTestSuite
## The GuidanceDirector and what it drives (M14 plan E2–E4; R1, R4, R5, R13): the objective tracker's line (the
## next step, tonight's operation, what to do now), its soft change and its hiding in dialogue, menus and notices;
## the pick-up toast on a new item (not on a load), non-blocking; hints shown once per save through their seen
## flag, only behind the gate flag, only with the Hints setting on and their conditions met, from events and from a
## HintZone; visited flags set once, only when registered; the Hints setting's file section. Fake Quests,
## NightCycle and SceneRouter (Vitals until M14 §4C removed Adrian's Blood); the real GameState (reset around each
## test).

const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const FakeQuests := preload("res://tests/m7/fixtures/ui_fake_quests.gd")
const Fixtures := preload("res://tests/m7/fixtures/ui_quest_fixtures.gd")
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const GATE := &"flag_test_gate"
const DOC := &"item_test_report"
const HINT_EVENT := &"hint_test_pickup"
const HINT_ZONE := &"hint_test_zone"
const HINT_GUARDED := &"hint_test_guarded"
const SETTINGS_DIR := "user://test_settings/m14_guide/"


class FakeRouter:
	extends Node
	signal location_changed(location_id: StringName)


var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _quests: FakeQuests
var _cycle: Fakes.FakeNightCycle
var _router: FakeRouter
var _director: GuidanceDirector
var _tracker: ObjectiveTracker
var _toast: GuidanceCard
var _card: GuidanceCard
var _loading: bool = false
var _hints_on: bool = true
var _opened: Array[StringName] = []


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()
	DirAccess.remove_absolute(SETTINGS_DIR + "settings.cfg")
	DirAccess.remove_absolute(SETTINGS_DIR)


func before_test() -> void:
	GameState.reset()
	GameState.set_flag(GATE)
	_loading = false
	_hints_on = true
	_opened.clear()
	EventBus.menu_opened.connect(_on_opened)
	_quests = FakeQuests.new()
	_quests.registry = Fixtures.quests()
	_cycle = Fakes.FakeNightCycle.new()
	_cycle.phase = NightPhase.NIGHT
	_cycle.operation_registry.operations = Fakes.demo_operations()
	_router = FakeRouter.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_cycle, _router]:
		_layer.add_child(node)
	_tracker = (load("res://ui/hud/objective_tracker.tscn") as PackedScene).instantiate() as ObjectiveTracker
	_toast = (load("res://ui/notice/pickup_toast.tscn") as PackedScene).instantiate() as GuidanceCard
	_card = (load("res://ui/notice/hint_card.tscn") as PackedScene).instantiate() as GuidanceCard
	for node: Node in [_tracker, _toast, _card]:
		_layer.add_child(node)
		node.set_process(false)  # time is driven by advance() here
	_director = GuidanceDirector.new()
	_director.gate_flag = GATE
	_director.tracker = _tracker
	_director.toast = _toast
	_director.hint_card = _card
	_director.quests = _quests
	_director.night_cycle = _cycle
	_director.router = _router
	_director.item_registry = _items()
	_director.hint_registry = _hint_registry()
	_director.flag_registry = _flag_registry()
	_director.loading_check = func() -> bool: return _loading
	_director.hints_enabled_check = func() -> bool: return _hints_on
	_layer.add_child(_director)
	_director.set_process(false)
	await _keys.next_frame()


func after_test() -> void:
	EventBus.menu_opened.disconnect(_on_opened)
	_layer.free()
	_quests.free()
	get_tree().paused = false
	GameState.reset()


func _on_opened(menu_id: StringName) -> void:
	_opened.append(menu_id)


func _items() -> ItemRegistry:
	var registry := Fixtures.items()
	registry.items[0].purpose = "It opens the chandler's back room."
	var report := Fixtures.item(DOC, "The contact's report", ItemData.Kind.DOCUMENT, "A report.")
	report.body = "All of it."
	report.purpose = "Where the people are held."
	registry.items.append(report)
	return registry


func _hint(id: StringName, trigger: HintData.Trigger, event: StringName, text: String) -> HintData:
	var hint := HintData.new()
	hint.id = id
	hint.trigger = trigger
	hint.event = event
	hint.text = text
	return hint


func _hint_registry() -> HintRegistry:
	var registry := HintRegistry.new()
	var guarded := _hint(HINT_GUARDED, HintData.Trigger.EVENT, &"first_light", "Only after the hatch.")
	var condition := ConditionData.new()
	condition.subject = &"flag_test_hatch"
	guarded.conditions = [condition]
	registry.hints = [_hint(HINT_EVENT, HintData.Trigger.EVENT, &"item_gained", "Press {interact} to look."),
			_hint(HINT_ZONE, HintData.Trigger.ZONE, &"", "Mind the grate."), guarded]
	return registry


func _flag_registry() -> IdRegistry:
	var registry := IdRegistry.new()
	registry.ids = [GuidanceDirector.visited_flag(&"loc_test_quay")]
	return registry


func _show_card() -> void:
	_card.advance(0.0)


# --- The tracker -----------------------------------------------------------------------------------------

func test_the_tracker_knows_the_active_quests_next_step_and_announces_each_change_once() -> void:
	# M14 addendum 3, G9: nothing persistent over play; each real change is one "New objective" notice.
	_quests.set_status(Fixtures.Q_LANTERN, QuestStatus.ACTIVE)
	_quests.set_done(Fixtures.Q_LANTERN, [&"obj_ask"])
	_quests.notify()
	assert_str(_tracker.get_line()).is_equal("Follow the lamplighter")
	assert_bool(_tracker.is_shown()).is_false()
	_toast.advance(0.0)
	assert_array(Array(_toast.get_texts())).is_equal([ObjectiveTracker.HEADING, "Follow the lamplighter"])
	_toast.advance(_toast.show_seconds)
	assert_bool(_toast.is_showing()).is_false()
	_quests.set_done(Fixtures.Q_LANTERN, [&"obj_ask", &"obj_follow"])
	_quests.notify()
	assert_str(_tracker.get_line()).is_equal("Leave a gift at the shrine")
	_toast.advance(0.0)
	assert_array(Array(_toast.get_texts())).is_equal([ObjectiveTracker.HEADING, "Leave a gift at the shrine"])
	_toast.advance(_toast.show_seconds)
	_quests.notify()  # the same line again: no second notice
	_toast.advance(0.0)
	assert_bool(_toast.is_showing()).is_false()


func test_the_tracker_falls_back_to_tonights_operation_then_the_board_then_home() -> void:
	_director.refresh_tracker()
	assert_str(_tracker.get_line()).is_empty()
	assert_bool(_tracker.is_shown()).is_false()
	_cycle.planned = &"op_t_guard"
	_cycle.plan_changed.emit()
	assert_str(_tracker.get_line()).starts_with("Tonight: A quiet guard")
	_cycle.planned = &""
	_cycle.phase = NightPhase.DUSK
	_cycle.offered = Fakes.demo_operations()
	_cycle.phase_changed.emit(NightPhase.DUSK)
	assert_str(_tracker.get_line()).is_equal(GuidanceSteps.PLAN_AT_BOARD)
	_cycle.phase = NightPhase.NIGHT
	_cycle.running = true
	_cycle.clock_changed.emit(900, 960, true)
	assert_str(_tracker.get_line()).is_equal(GuidanceSteps.GO_HOME)


func test_at_dusk_planning_leads_even_with_a_quest_active_then_setting_out() -> void:
	_quests.set_status(Fixtures.Q_SEAL, QuestStatus.ACTIVE)
	_cycle.phase = NightPhase.DUSK
	_cycle.offered = Fakes.demo_operations()
	_cycle.phase_changed.emit(NightPhase.DUSK)
	assert_str(_tracker.get_line()).is_equal(GuidanceSteps.PLAN_AT_BOARD)
	_cycle.planned = &"op_t_guard"
	_cycle.plan_changed.emit()
	assert_str(_tracker.get_line()).starts_with("Tonight: A quiet guard")
	assert_str(_tracker.get_line()).ends_with(GuidanceSteps.SET_OUT)
	_cycle.phase = NightPhase.NIGHT
	_cycle.phase_changed.emit(NightPhase.NIGHT)
	assert_str(_tracker.get_line()).is_equal("Find the letter")  # out in the night: the quest's step


func test_the_objective_notice_waits_in_dialogue_menus_and_inspect_notices_and_never_covers_the_hud() -> void:
	_quests.set_status(Fixtures.Q_SEAL, QuestStatus.ACTIVE)
	_quests.notify()
	_toast.advance(0.0)
	assert_bool(_toast.is_showing()).is_true()
	for pair: Array in [[EventBus.dialogue_started, [&"char_test"], EventBus.dialogue_ended, [&"char_test"]],
			[EventBus.menu_opened, [&"journal"], EventBus.menu_closed, [&"journal"]],
			[EventBus.inspect_requested, [PackedStringArray(["A page."])], EventBus.inspect_closed, []]]:
		(pair[0] as Signal).emit.callv(pair[1])
		_toast.advance(0.0)
		assert_bool(_toast.is_showing()).override_failure_message(str(pair[0])).is_false()
		(pair[2] as Signal).emit.callv(pair[3])
		_toast.advance(0.0)
		assert_bool(_toast.is_showing()).is_true()
	var hud_box := Rect2(8, 8, Hud.BOX_SIZE.x, Hud.BOX_SIZE.y)
	for card: Control in [_toast, _card]:
		assert_bool(card.get_global_rect().intersects(hud_box)).override_failure_message(card.name).is_false()
	assert_bool(_card.get_global_rect().intersects(_toast.get_global_rect())).is_false()


# --- The pick-up toast -----------------------------------------------------------------------------------

func test_a_new_item_shows_the_toast_with_what_why_and_where_without_blocking_anything() -> void:
	GameState.add_item(Fixtures.ITEM_KEY)
	assert_str(String(_toast.get_current_key())).is_equal(String(Fixtures.ITEM_KEY))
	_toast.advance(0.1)
	assert_bool(_toast.is_showing()).is_true()
	var journal_key := InputGlyphs.binding_text(&"journal", InputGlyphs.Device.KEYBOARD)
	assert_array(Array(_toast.get_texts())).is_equal(["Picked up: Brass key", "It opens the chandler's back room.",
			"%s Journal › Pocket" % journal_key])
	assert_bool(get_tree().paused).is_false()
	assert_array(_opened).is_empty()
	GameState.add_item(DOC)  # waits its turn, and points to the Notes
	assert_int(_toast.get_queued_count()).is_equal(1)
	_toast.advance(_toast.show_seconds)
	assert_array(Array(_toast.get_texts())).contains(["Picked up: The contact's report", "%s Journal › Notes" % journal_key])
	_toast.advance(_toast.show_seconds)
	assert_bool(_toast.is_showing()).is_false()


func test_items_restored_by_a_load_or_already_held_show_no_toast() -> void:
	_loading = true
	GameState.add_item(Fixtures.ITEM_GLOVE)
	_loading = false
	assert_str(String(_toast.get_current_key())).is_empty()
	GameState.set_flag(&"flag_test_other")  # held already: nothing new
	assert_str(String(_toast.get_current_key())).is_empty()


func test_the_toast_waits_while_a_menu_or_conversation_is_up() -> void:
	EventBus.dialogue_started.emit(&"char_test")
	GameState.add_item(Fixtures.ITEM_KEY)
	_toast.advance(10.0)
	assert_bool(_toast.is_showing()).is_false()
	assert_str(String(_toast.get_current_key())).is_equal(String(Fixtures.ITEM_KEY))
	EventBus.dialogue_ended.emit(&"char_test")
	_toast.advance(0.1)
	assert_bool(_toast.is_showing()).is_true()


# --- Hints -----------------------------------------------------------------------------------------------

func test_an_event_hint_shows_once_and_is_recorded_as_seen_when_it_shows() -> void:
	GameState.add_item(Fixtures.ITEM_KEY)  # item_gained
	assert_str(String(_card.get_current_key())).is_equal(String(HINT_EVENT))
	assert_bool(GameState.has_flag(&"flag_hint_test_pickup")).is_false()
	_show_card()
	assert_bool(GameState.has_flag(&"flag_hint_test_pickup")).is_true()
	assert_array(Array(_card.get_texts())).is_equal(["Press [E] to look."])
	assert_bool(get_tree().paused).is_false()
	_card.advance(_card.show_seconds)
	GameState.add_item(Fixtures.ITEM_GLOVE)
	assert_str(String(_card.get_current_key())).is_empty()
	# The flag is the save's record: a new game (no flag) shows it again.
	GameState.reset()
	GameState.set_flag(GATE)
	GameState.add_item(Fixtures.ITEM_LETTER)
	assert_str(String(_card.get_current_key())).is_equal(String(HINT_EVENT))


func test_hints_respect_the_setting_the_gate_and_their_conditions() -> void:
	_hints_on = false
	_director.fire_event(&"item_gained")
	assert_str(String(_card.get_current_key())).is_empty()
	assert_bool(GameState.has_flag(&"flag_hint_test_pickup")).is_false()
	_hints_on = true
	GameState.clear_flag(GATE)
	_director.fire_event(&"item_gained")
	assert_str(String(_card.get_current_key())).is_empty()
	GameState.set_flag(GATE)
	_director.fire_event(&"first_light")
	assert_str(String(_card.get_current_key())).is_empty()  # its condition isn't met
	GameState.set_flag(&"flag_test_hatch")
	_cycle.first_light.emit()  # NightCycle's signal: first_light (until M14 §4C, Blood going down: blood_spent)
	assert_str(String(_card.get_current_key())).is_equal(String(HINT_GUARDED))


func test_a_hint_zone_shows_its_zone_hint_once_and_only_that() -> void:
	var zone := HintZone.new()
	zone.hint_id = HINT_ZONE
	_layer.add_child(zone)
	zone.entered.emit(HINT_ZONE)
	assert_str(String(_card.get_current_key())).is_equal(String(HINT_ZONE))
	_show_card()
	_card.advance(_card.show_seconds)
	zone.entered.emit(HINT_ZONE)
	zone.entered.emit(HINT_EVENT)  # an EVENT hint never shows from a zone
	assert_str(String(_card.get_current_key())).is_empty()
	assert_int(zone.collision_mask).is_equal(CombatLayers.PLAYER)


func test_a_hint_waiting_on_the_card_is_not_queued_twice_and_a_load_drops_it() -> void:
	_director.fire_event(&"item_gained")
	_director.fire_event(&"item_gained")
	assert_int(_card.get_queued_count()).is_equal(0)
	SaveManager.load_finished.emit(1, OK)
	assert_str(String(_card.get_current_key())).is_empty()
	assert_bool(GameState.has_flag(&"flag_hint_test_pickup")).is_false()


func test_a_takedown_opportunity_from_the_event_bus_offers_its_hint() -> void:
	_director.hint_registry.hints.append(_hint(&"hint_test_takedown", HintData.Trigger.EVENT, &"takedown_opportunity",
			"Behind them, unseen: hold {feed}."))
	var enemy := Node2D.new()
	_layer.add_child(enemy)
	EventBus.takedown_available.emit(enemy)
	assert_str(String(_card.get_current_key())).is_equal("hint_test_takedown")


## (M14 §4C, G2 and G3: the Grasp, Frenzy and low-Blood hints' events are gone; the Veil's wind-up hint stays.)
func test_the_wind_up_offers_its_hint() -> void:
	assert_bool(&"enemy_wind_up" in GuidanceDirector.EVENTS).is_true()
	for removed: StringName in [&"enemy_grasped", &"frenzy_started", &"blood_below_cost", &"blood_spent"]:
		assert_bool(removed in GuidanceDirector.EVENTS).override_failure_message(String(removed)).is_false()
	_director.hint_registry.hints.append(_hint(&"hint_test_enemy_wind_up", HintData.Trigger.EVENT, &"enemy_wind_up",
			"enemy_wind_up"))
	var brawler := (load("res://actors/enemies/brawler.tscn") as PackedScene).instantiate() as Enemy
	_layer.add_child(brawler)
	assert_str(String(_card.get_current_key())).is_empty()
	brawler.state_changed.emit(EnemyBrain.State.WIND_UP)
	assert_str(String(_card.get_current_key())).is_equal("hint_test_enemy_wind_up")


# --- Visited places --------------------------------------------------------------------------------------

func test_the_first_arrival_sets_the_registered_visited_flag_behind_the_gate() -> void:
	GameState.clear_flag(GATE)
	_router.location_changed.emit(&"loc_test_quay")
	assert_bool(GameState.has_flag(&"flag_visited_loc_test_quay")).is_false()
	GameState.set_flag(GATE)
	_router.location_changed.emit(&"loc_test_quay")
	assert_bool(GameState.has_flag(&"flag_visited_loc_test_quay")).is_true()
	_router.location_changed.emit(&"loc_test_unregistered")
	assert_bool(GameState.has_flag(&"flag_visited_loc_test_unregistered")).is_false()
	var changes: Array[int] = [0]
	var count := func() -> void: changes[0] += 1
	GameState.changed.connect(count)
	_router.location_changed.emit(&"loc_test_quay")  # once: a second arrival changes nothing
	GameState.changed.disconnect(count)
	assert_int(changes[0]).is_equal(0)


# --- The Hints setting -----------------------------------------------------------------------------------

func test_the_hints_setting_is_read_from_its_own_section_of_the_settings_file() -> void:
	var path := SETTINGS_DIR + "settings.cfg"
	var saved_path := Audio.settings_path
	var director := GuidanceDirector.new()  # no injected check: it reads the file at Audio.settings_path
	auto_free(director)
	Audio.settings_path = path
	var audio := AudioSettings.new()
	audio.set_volume(AudioIds.MUSIC, 0.3)
	assert_int(audio.save_to(path)).is_equal(OK)
	assert_bool(director.call(&"_hints_enabled")).is_true()
	assert_int(MachineSettings.write(path, GuidanceDirector.SETTINGS_SECTION, GuidanceDirector.HINTS_KEY, false)) 			.is_equal(OK)
	director.forget_hints_setting()  # as the settings screen closing does
	assert_bool(director.call(&"_hints_enabled")).is_false()
	var reread := AudioSettings.new()
	assert_int(reread.load_from(path)).is_equal(OK)
	assert_float(reread.get_volume(AudioIds.MUSIC)).is_equal_approx(0.3, 0.0001)
	Audio.settings_path = ""
	assert_bool(director.call(&"_hints_enabled")).is_true()
	Audio.settings_path = saved_path


func test_the_hints_setting_is_cached_and_a_change_on_the_settings_screen_takes_effect_when_it_closes() -> void:
	var path := SETTINGS_DIR + "settings.cfg"
	var saved_path := Audio.settings_path
	Audio.settings_path = path
	MachineSettings.write(path, GuidanceDirector.SETTINGS_SECTION, GuidanceDirector.HINTS_KEY, true)
	_director.hints_enabled_check = Callable()  # the real setting, from the file
	assert_bool(_director.offer_hint(_director.hint_registry.find(HINT_EVENT))).is_true()
	_director.call(&"_on_hint_displayed", HINT_EVENT)  # shown and recorded; forget it, to offer it again
	_card.clear()
	GameState.clear_flag(&"flag_hint_test_pickup")
	# Turned off on the screen: written while it is open, read when it closes (menu id `audio`).
	EventBus.menu_opened.emit(GuidanceDirector.SETTINGS_MENU_ID)
	MachineSettings.write(path, GuidanceDirector.SETTINGS_SECTION, GuidanceDirector.HINTS_KEY, false)
	assert_bool(_director.call(&"_hints_enabled")).override_failure_message("cached until the screen closes").is_true()
	EventBus.menu_closed.emit(GuidanceDirector.SETTINGS_MENU_ID)
	assert_bool(_director.offer_hint(_director.hint_registry.find(HINT_EVENT))).is_false()
	# Another menu closing doesn't re-read; the screen closing again with hints on does.
	MachineSettings.write(path, GuidanceDirector.SETTINGS_SECTION, GuidanceDirector.HINTS_KEY, true)
	EventBus.menu_closed.emit(&"journal")
	assert_bool(_director.call(&"_hints_enabled")).is_false()
	EventBus.menu_closed.emit(GuidanceDirector.SETTINGS_MENU_ID)
	assert_bool(_director.offer_hint(_director.hint_registry.find(HINT_EVENT))).is_true()
	Audio.settings_path = saved_path

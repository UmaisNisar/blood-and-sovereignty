extends GdUnitTestSuite
## New Game (M13 plan H1, H2; agent E): the title's New Game resets every manager to a fresh process's state,
## applies a fixture NewGameData's opening consequence (never content/story/new_game.tres), and hands over a Main
## that starts at the fixture's location; at dusk of `start_night` when `start_at_dusk` is set. Saves and settings
## stay in test paths (tests/m13/flow_fixtures.gd); nothing is saved by New Game itself.

const Flow := preload("res://tests/m13/flow_fixtures.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")

var _flow := Flow.new()
var _keys := Keys.new()
var _title: TitleScreen = null
var _main: Node = null
var _switched: Array[Node] = []


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_flow.begin()
	_switched.clear()


func after_test() -> void:
	if is_instance_valid(_title):
		_title.free()
	_title = null
	if is_instance_valid(_main):
		_main.free()
	_main = null
	for node: Node in _switched:
		if is_instance_valid(node):
			node.free()
	_switched.clear()
	_flow.end()


func test_new_game_applies_the_fixture_and_starts_main_at_its_location() -> void:
	_open_title(Flow.data())
	assert_int(_title.get_selected()).is_equal(TitleScreen.Item.NEW_GAME)
	await _keys.press_later(&"interact")
	await _keys.wait_until(func() -> bool: return _switched.size() == 1)
	assert_int(_switched.size()).is_equal(1)
	for flag: StringName in Flow.OPENING_FLAGS:
		assert_bool(GameState.has_flag(flag)).override_failure_message(String(flag)).is_true()
	_main = _switched.pop_back()
	assert_str(String(_main.get(&"start_location"))).is_equal(String(Flow.HQ))
	assert_str(String(_main.get(&"start_spawn"))).is_equal(String(Flow.HQ_SPAWN))
	assert_int(int(_main.get(&"start_slot"))).is_equal(GameStart.NO_SLOT)
	var card := _main.get_node_or_null(^"SliceEndCard") as SliceEndCard
	assert_object(card).is_not_null()
	assert_object(card.new_game_data).is_same(_title.new_game_data)
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], Flow.TIMEOUT_MS)
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(Flow.HQ))
	# The opening night, as a fresh process: no clock, night 0.
	assert_int(GameState.get_night()).is_equal(0)
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))
	assert_bool(NightCycle.is_clock_running()).is_false()
	# Test paths only, and New Game saved nothing.
	assert_str(SaveManager.save_dir).is_equal(Flow.SAVE_DIR)
	assert_str(Audio.settings_path).is_equal(Flow.SETTINGS_PATH)
	assert_array(Array(Flow.save_files())).is_empty()


func test_new_game_at_dusk_begins_planning_at_the_hq_of_start_night() -> void:
	GameStart.begin_new_game(Flow.data(true))
	assert_int(GameState.get_night()).is_equal(1)
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.DUSK))
	assert_bool(NightCycle.is_clock_running()).is_false()
	assert_int(NightCycle.get_seconds_left()).is_equal(NightCycle.NIGHT_SECONDS)
	for flag: StringName in Flow.OPENING_FLAGS:
		assert_bool(GameState.has_flag(flag)).is_true()
	_main = GameStart.make_main(Flow.data(true), GameStart.NO_SLOT)
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], Flow.TIMEOUT_MS)
	# Arriving at the HQ at dusk starts no night; leaving it does, and the clock runs.
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.DUSK))
	SceneRouter.go_to(Flow.STREET, &"start")
	await await_signal_on(SceneRouter, "transition_finished", [], Flow.TIMEOUT_MS)
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))
	assert_bool(NightCycle.is_clock_running()).is_true()


func test_a_fresh_start_is_still_the_opening_night() -> void:
	GameStart.begin_new_game(Flow.data(true))
	GameStart.reset_to_fresh_start()
	assert_int(GameState.get_night()).is_equal(0)
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))
	assert_bool(NightCycle.is_clock_running()).is_false()


func test_new_game_after_a_played_session_is_a_fresh_start() -> void:
	GameState.set_flag(&"flag_m13_flow_played")
	GameState.apply_consequence(&"csq_demo_start_broken_seal", &"test")
	GameState.apply_consequence(&"csq_demo_recruit_met", &"test")
	GameState.apply_consequence(&"csq_demo_draven_glimpsed", &"test")
	GameState.set_night(3)
	Headquarters.set_notoriety(4)
	NightCycle.load_save_data({"phase": "dusk", "clock": {"running": false, "seconds_left": NightCycle.NIGHT_SECONDS},
			"plan": {"operation": "", "assignment": "", "assignee": ""}, "records": {}})
	assert_int(SaveManager.save_checkpoint(1, Flow.HQ, Flow.HQ_SPAWN)).is_equal(OK)
	SliceEndCard._shown_in_session = true
	# Play time counts while unpaused; wait (bounded) until there is some to reset.
	await _keys.wait_until(func() -> bool: return SaveManager.get_playtime_seconds() >= 1, 180)
	assert_int(SaveManager.get_playtime_seconds()).is_greater_equal(1)
	assert_bool(Quests.to_save_data().is_empty()).is_false()
	assert_bool(Roster.to_save_data().is_empty()).is_false()
	assert_array(Factions.to_save_data()["queue"]).is_not_empty()

	var fresh := Flow.data()
	fresh.opening_consequence = &""
	GameStart.begin_new_game(fresh)

	assert_dict(GameState.to_save_data()).is_equal({"flags": [], "counters": {}, "items": [], "attitudes": {},
			"choices": [], "night": 0})
	assert_dict(Quests.to_save_data()).is_empty()
	assert_dict(Roster.to_save_data()).is_empty()
	assert_array(Factions.to_save_data()["queue"]).is_empty()
	assert_int(Headquarters.get_notoriety()).is_equal(0)
	assert_dict(NightCycle.to_save_data()).is_equal({"phase": "night",
			"clock": {"running": false, "seconds_left": NightCycle.NIGHT_SECONDS},
			"plan": {"operation": "", "assignment": "", "assignee": ""}, "records": {}})
	assert_dict(SaveManager.get_last_checkpoint()).is_empty()
	assert_int(SaveManager.get_playtime_seconds()).is_equal(0)
	assert_bool(SliceEndCard.shown_in_session()).is_false()
	# The saves on disk are kept (only the test folder's, here).
	assert_bool(Array(Flow.save_files()).has("slot_1.json")).is_true()


func test_with_a_save_new_game_asks_first_and_cancel_is_the_default() -> void:
	assert_int(SaveManager.save_checkpoint(1, Flow.HQ, Flow.HQ_SPAWN)).is_equal(OK)
	_open_title(Flow.data())
	# Continue is selected when a save exists; up goes to New Game.
	assert_int(_title.get_selected()).is_equal(TitleScreen.Item.CONTINUE)
	await _keys.press_later(&"move_up")
	assert_int(_title.get_selected()).is_equal(TitleScreen.Item.NEW_GAME)
	await _keys.press_later(&"interact")
	assert_bool(_title.get_confirm().is_asking()).is_true()
	await _keys.press_later(&"interact")  # Cancel, the default.
	assert_bool(_title.get_confirm().is_asking()).is_false()
	assert_array(_switched).is_empty()
	await _keys.press_later(&"interact")
	await _keys.press_later(&"move_up")
	await _keys.press_later(&"interact")  # Start.
	await _keys.wait_until(func() -> bool: return _switched.size() == 1)
	assert_int(_switched.size()).is_equal(1)
	assert_bool(Array(Flow.save_files()).has("slot_1.json")).is_true()


func test_without_new_game_data_main_keeps_its_defaults() -> void:
	GameState.set_flag(&"flag_m13_flow_played")
	GameStart.begin_new_game(null)
	assert_bool(GameState.has_flag(&"flag_m13_flow_played")).is_false()
	_main = GameStart.make_main(null, GameStart.NO_SLOT)
	assert_str(String(_main.get(&"start_location"))).is_equal(String(Flow.STREET))
	assert_str(String(_main.get(&"start_spawn"))).is_equal("start")
	if not ResourceLoader.exists(NewGameData.PATH):
		assert_object(GameStart.load_data()).is_null()


func _open_title(data: NewGameData) -> void:
	_title = (load(Flow.TITLE_SCENE) as PackedScene).instantiate() as TitleScreen
	_title.new_game_data = data
	_title.scene_switcher = func(main: Node) -> void: _switched.append(main)
	_title.quit_handler = func() -> void: pass
	add_child(_title)

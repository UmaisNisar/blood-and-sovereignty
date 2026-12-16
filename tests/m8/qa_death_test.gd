extends GdUnitTestSuite
## QA M8: dying, respawning and saving Blood in the real game. A brawler's real strike kills Adrian (his
## Health is first lowered with Health.debug_set_current, the debug menu's call, to keep the run short); the
## respawn goes to the last checkpoint (the study's `rest` spawn after resting there) or, with none, to the
## game's start, with full Health and the story state, quests, items and Blood unchanged. Blood survives a
## save and a load through the real save point and pause menu. Saves: user://test_saves/qa_m8_death (never
## user://saves).

const Session := preload("res://tests/m8/qa_session_m8.gd")
const Driver := preload("res://tests/m8/qa_driver_m8.gd")
const S := EnemyBrain.State
const SAVE_DIR := "user://test_saves/qa_m8_death"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start(self, SAVE_DIR)
	_ok(_d.error.is_empty())


func after_test() -> void:
	await _s.stop()


func test_with_no_checkpoint_death_returns_him_to_the_game_start_with_everything_kept() -> void:
	_ok(await _d.start_quest())  # reads the study letter: a flag, an item, an active quest; no rest
	assert_dict(SaveManager.get_last_checkpoint()).is_empty()
	_ok(await _d.study_to_street() and await _d.street_to_arena())
	var story: Array = await _die_in_the_arena()
	_ok(await _d.wait_until(func() -> bool: return _d.respawns == 1, "the respawn", 6000))
	assert_str(String(_d.here())).is_equal(String(Driver.STREET))
	assert_vector(_d.player().global_position).is_equal(Driver.STREET_START)
	_assert_back_on_his_feet(story)
	# The arena's encounter reset when it loads again.
	_ok(await _d.street_to_arena())
	for who: String in ["Brawler", "Brawler2"]:
		assert_int(_d.enemy(who).get_health().current).is_equal(50)
		assert_int(_d.enemy(who).get_state()).is_equal(S.IDLE)
	assert_int(_d.tree.get_nodes_in_group(Enemy.GROUP).size()).is_equal(2)
	assert_array(_d.engaged()).is_empty()


func test_after_resting_at_the_study_death_returns_him_to_its_rest_spawn() -> void:
	_ok(await _d.start_quest())
	_ok(await _d.use_save_point() and await _d.close_save_menu())
	assert_dict(SaveManager.get_last_checkpoint()).is_equal({"location_id": Driver.STUDY, "spawn_id": Driver.REST})
	_ok(await _d.study_to_street() and await _d.street_to_arena())
	var story: Array = await _die_in_the_arena()
	_ok(await _d.wait_until(func() -> bool: return _d.respawns == 1, "the respawn", 6000))
	assert_str(String(_d.here())).is_equal(String(Driver.STUDY))
	assert_vector(_d.player().global_position).is_equal(Driver.REST_FEET)
	_assert_back_on_his_feet(story)
	# He can play on: back out through the study door.
	_ok(await _d.study_to_street())


## (Until M14 §4C this also checked that Adrian's Blood survived the save and load; Blood is gone, and the file
## has no `vitals` section.)
func test_a_save_and_load_in_the_real_menus_leaves_health_full_after() -> void:
	_ok(await _d.street_to_study())
	_d.player().place_at(Driver.REST_FEET, Vector2i.DOWN)
	_ok(await _d.use_save_point() and await _d.save_to_slot(1))
	var file: Dictionary = _read_json(SAVE_DIR.path_join("slot_1.json"))
	assert_int(int(file.get("save_version", 0))).is_equal(7)  # 3 in M8; 4 since M9; 5 since M10; 6 since M11; 7 since M14.
	assert_bool(file.has("vitals")).is_false()
	_ok(await _d.close_save_menu())
	# Get hurt, then load the slot.
	_d.player().place_at(Driver.REST_FEET, Vector2i.DOWN)
	_d.health().debug_set_current(40)
	_ok(await _d.load_row(1))
	assert_int(_d.health().current).is_equal(100)
	assert_str(String(_d.here())).is_equal(String(Driver.STUDY))
	assert_bool(_d.player().is_input_enabled()).is_true()
	# The HUD follows the loaded values.
	assert_int(_d.hud().get_health_fill_width()).is_equal(Hud.BAR_SIZE.x)


# --- Helpers ----------------------------------------------------------------------------------------------

## In the arena: lowers Health to 10 and stands by the west brawler until its strike kills him. Returns the story
## state just before. (Until M14 §4C it first spent 20 Blood on a bolt, and the story state held Blood.)
func _die_in_the_arena() -> Array:
	_d.player().place_at(Driver.ARENA_ENTRY, Vector2i.UP)
	var near := _d.enemy("Brawler")
	var story: Array = [GameState.to_save_data(), Quests.to_save_data()]
	_d.health().debug_set_current(10)
	_d.player().place_at(near.global_position + Vector2(30, 0), Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return _d.deaths == 1, "the death", 6000))
	assert_int(_d.player().get_state()).is_equal(Player.State.DEAD)
	assert_int(_d.health().current).is_equal(0)
	assert_bool(_d.player().is_input_enabled()).is_false()
	assert_bool(_d.player().is_targetable()).is_false()
	# Dead: no more hits land and the brawler starts no wind-up on him.
	var hits_at_death: int = _d.hits.size()
	await _d.physics_frames(30)
	assert_int(_d.hits.size()).is_equal(hits_at_death)
	assert_int(near.get_state()).is_not_equal(S.WIND_UP)
	assert_int(_d.respawns).is_equal(0)
	return story


func _assert_back_on_his_feet(story: Array) -> void:
	assert_int(_d.deaths).is_equal(1)
	assert_int(_d.health().current).is_equal(100)
	assert_int(_d.player().get_state()).is_not_equal(Player.State.DEAD)
	assert_bool(_d.player().is_input_enabled()).is_true()
	assert_bool(get_tree().paused).is_false()
	assert_dict(GameState.to_save_data()).is_equal(story[0])
	assert_dict(Quests.to_save_data()).is_equal(story[1])
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("active")
	assert_bool(GameState.has_item(Driver.LETTER)).is_true()
	assert_int(_d.hud().get_health_fill_width()).is_equal(Hud.BAR_SIZE.x)


func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error if _d != null else "no driver").is_true()

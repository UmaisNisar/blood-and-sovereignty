extends GdUnitTestSuite
## Version 4 (M9 plan D13, TDD §6.4): the `headquarters` and `night_cycle` sections. The 3 → 4 step on its
## own (it adds a new game's HQ and the opening night as literals, changes nothing else, and replaces keys
## of those names in a version-3 file); a chain with that step missing or failing loads nothing; every bad
## headquarters section is refused with nothing applied; the HQ survives a save and a load, applied while
## the screen is black. Real autoloads; the M6 fixture locations; instant fades; a fixture facility registry.
## The night_cycle section is the real NightCycle's (agent C2's); the loads that succeed need it to accept
## the opening night the migration writes, which test_the_real_night_cycle_accepts_the_opening_night checks
## on its own.

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const HqTest := preload("res://tests/m9/headquarters_test.gd")
const ROOM_A := Harness.ROOM_A
const ROOM_B := Harness.ROOM_B
const Status := SaveSlotSummary.Status
const NEW_HQ := {"money": 30, "blood_reserve": 20, "notoriety": 0, "facilities": []}
const OPENING_NIGHT := {"phase": "night", "clock": {"running": false, "seconds_left": 480},
		"plan": {"operation": "", "assignment": ""}, "records": {}}
## The same after the 4 → 5 step (M10): the plan has an assignee, "your contacts".
const OPENING_NIGHT_V5 := {"phase": "night", "clock": {"running": false, "seconds_left": 480},
		"plan": {"operation": "", "assignment": "", "assignee": ""}, "records": {}}

var _h: Harness
var _saved_registry: FacilityRegistry = null


func before_test() -> void:
	_saved_registry = Headquarters.facility_registry
	Headquarters.facility_registry = HqTest.registry()
	_h = Harness.new("m9_headquarters")
	add_child(_h)


func after_test() -> void:
	_h.close()
	_h.free()
	Headquarters.facility_registry = _saved_registry
	Headquarters.reset()


## A version-3 file at room A, as M8 wrote it: game_state, quests and vitals.
func _version_3() -> Dictionary:
	var data := _h.envelope(ROOM_A, &"start")
	data[SaveEnvelope.KEY_SAVE_VERSION] = 3
	data.erase(SaveManager.SECTION_HEADQUARTERS)
	data.erase(SaveManager.SECTION_NIGHT_CYCLE)
	data.erase(SaveManager.SECTION_ROSTER)  # M10's section.
	data.erase(SaveManager.SECTION_FACTIONS)  # M11's section.
	data["vitals"] = {"blood": 100}  # M8's section, which the M14 build no longer writes.
	return data


## Current state a refused load must leave alone.
func _set_current_state() -> void:
	GameState.set_flag(&"flag_test_current")
	Headquarters.set_money(11)
	Headquarters.set_notoriety(9)
	Headquarters.debug_set_facility(HqTest.STORE, true)
	SaveManager._playtime = 42.0


func test_the_step_alone_adds_the_hq_and_the_opening_night_and_changes_nothing_else() -> void:
	var step: Callable = SaveMigrations.game_chain()[3]
	var data := {"save_version": 3, "game_state": {"night": 3}, "quests": {}, "vitals": {"blood": 80}, "extra": [1]}

	assert_dict(step.call(data.duplicate(true))).is_equal({"save_version": 3, "game_state": {"night": 3},
			"quests": {}, "vitals": {"blood": 80}, "extra": [1], "headquarters": NEW_HQ, "night_cycle": OPENING_NIGHT})
	# Keys of these names in a version-3 file were never written by the game: replaced, never trusted.
	data["headquarters"] = {"money": 99999, "facilities": ["facility_map_room"]}
	data["night_cycle"] = "dusk"
	var migrated: Dictionary = step.call(data.duplicate(true))
	assert_dict(migrated["headquarters"]).is_equal(NEW_HQ)
	assert_dict(migrated["night_cycle"]).is_equal(OPENING_NIGHT)


func test_migrating_a_version_3_save_adds_both_sections_and_leaves_the_rest_and_the_caller_s_data() -> void:
	GameState.set_flag(&"flag_test_saved")
	var original := JSON.parse_string(JSON.stringify(_version_3())) as Dictionary
	var untouched := original.duplicate(true)

	var migrated := SaveManager.migrations.migrate(original, 3)

	assert_str(SaveManager.migrations.failure).is_empty()
	assert_int(int(migrated["save_version"])).is_equal(7)
	assert_bool(migrated.has("vitals")).is_false()  # M14's 6 → 7 drops it.
	assert_dict(migrated["headquarters"]).is_equal(NEW_HQ)
	assert_dict(migrated["night_cycle"]).is_equal(OPENING_NIGHT_V5)
	assert_dict(migrated["roster"]).is_empty()
	assert_dict(migrated["factions"]).is_empty()
	for key: String in ["headquarters", "night_cycle", "save_version", "roster", "factions", "vitals"]:
		migrated.erase(key)
		untouched.erase(key)
	assert_dict(migrated).is_equal(untouched)
	assert_int(int(original["save_version"])).is_equal(3)
	assert_bool(original.has("headquarters")).is_false()


## Junk under either key in a version-3 file is replaced, and the save loads with a new game's HQ.
func test_hq_or_night_keys_in_a_version_3_file_are_replaced_and_the_save_loads() -> void:
	var junk: Array = [{"money": 5}, {"money": -1, "facilities": [7]}, [1, 2], "full", 7, null]
	for index: int in junk.size():
		var label := "junk %d (%s)" % [index, str(junk[index])]
		var data := _version_3()
		data["headquarters"] = junk[index]
		data["night_cycle"] = junk[junk.size() - 1 - index]
		_h.write_text(_h.slot_path(1), JSON.stringify(data, "\t"))
		_set_current_state()
		_h.loads.clear()

		assert_int(SaveManager.get_summary(1).status).append_failure_message(label).is_equal(Status.READY)
		assert_int(await _h.load_and_wait(1)).append_failure_message(label).is_equal(OK)

		assert_array(_h.loads).append_failure_message(label).is_equal([[1, OK]])
		assert_dict(Headquarters.to_save_data()).append_failure_message(label).is_equal(NEW_HQ)


func test_a_missing_or_failing_3_to_4_step_refuses_the_load_and_changes_nothing() -> void:
	var chain := SaveMigrations.game_chain()
	var chains: Array[SaveMigrations] = [
		SaveMigrations.new(5, {1: chain[1], 2: chain[2], 4: chain[4]}),
		SaveMigrations.new(5, {1: chain[1], 2: chain[2], 3: func(_data: Dictionary) -> Dictionary: return {},
				4: chain[4]}),
		SaveMigrations.new(5, {1: chain[1], 2: chain[2], 3: func(_data: Dictionary) -> Variant: return null,
				4: chain[4]}),
	]
	_h.write_text(_h.slot_path(1), JSON.stringify(_version_3(), "\t"))
	assert_bool(await _h.travel(ROOM_B, &"start")).is_true()
	_set_current_state()
	var hq := Headquarters.to_save_data()
	var room := SceneRouter.current_location()
	for index: int in chains.size():
		var label := "chain %d" % index
		SaveManager.migrations = chains[index]
		_h.loads.clear()

		assert_int(SaveManager.get_summary(1).status).append_failure_message(label).is_equal(Status.DAMAGED)
		assert_int(SaveManager.load_slot(1)).append_failure_message(label).is_equal(ERR_INVALID_DATA)

		assert_array(_h.loads).append_failure_message(label).is_equal([[1, ERR_INVALID_DATA]])
		assert_dict(Headquarters.to_save_data()).append_failure_message(label).is_equal(hq)
		assert_bool(GameState.has_flag(&"flag_test_current")).append_failure_message(label).is_true()
		assert_object(SceneRouter.current_location()).append_failure_message(label).is_same(room)


## [name, the file's headquarters section (null: missing) or a whole-envelope change, expected error].
func _bad_files() -> Array[Array]:
	var invalid := ERR_INVALID_DATA
	var corrupt := ERR_FILE_CORRUPT
	return [
		["money negative", {"money": -1}, invalid],
		["money a fraction", {"money": 2.5}, invalid],
		["reserve above 100", {"blood_reserve": 101}, invalid],
		["notoriety a string", {"notoriety": "0"}, invalid],
		["notoriety missing", {"notoriety": null}, invalid],
		["facilities not a list", {"facilities": "facility_map_room"}, invalid],
		["an unknown facility", {"facilities": ["facility_unknown"]}, invalid],
		["a repeated facility", {"facilities": ["facility_map_room", "facility_map_room"]}, invalid],
		["an unknown key", {"reputation": 5}, invalid],
		["section a list", [30], corrupt],
		["section missing", null, corrupt],
		["night_cycle a number", {"night_cycle": 4}, corrupt],
		["night_cycle missing", {"night_cycle": null}, corrupt],
	]


func test_every_bad_headquarters_section_is_refused_and_nothing_is_applied() -> void:
	assert_bool(await _h.travel(ROOM_B, &"start")).is_true()
	var room := SceneRouter.current_location()
	for case: Array in _bad_files():
		var label := "case '%s'" % case[0]
		# The file's other sections differ from the current state: they would be applied if anything were.
		GameState.reset()
		GameState.set_flag(&"flag_test_in_file")
		var data := _h.envelope(ROOM_A, &"start")
		_apply_case(data, case[1])
		GameState.reset()
		_set_current_state()
		var game_state := GameState.to_save_data()
		var hq := Headquarters.to_save_data()
		_h.write_text(_h.slot_path(1), JSON.stringify(data, "\t"))
		_h.loads.clear()

		assert_int(SaveManager.get_summary(1).status).append_failure_message(label).is_equal(Status.DAMAGED)
		assert_int(SaveManager.load_slot(1)).append_failure_message(label).is_equal(case[2])

		assert_array(_h.loads).append_failure_message(label).is_equal([[1, case[2]]])
		assert_bool(SaveManager.is_busy()).append_failure_message(label).is_false()
		assert_dict(GameState.to_save_data()).append_failure_message(label).is_equal(game_state)
		assert_dict(Headquarters.to_save_data()).append_failure_message(label).is_equal(hq)
		assert_int(SaveManager.get_playtime_seconds()).append_failure_message(label).is_equal(42)
		assert_object(SceneRouter.current_location()).append_failure_message(label).is_same(room)


## A Dictionary changes the headquarters section's keys (a null value removes the key), or the envelope's
## night_cycle when it names it; anything else replaces the whole headquarters section (null: removed).
static func _apply_case(data: Dictionary, change: Variant) -> void:
	if change is Dictionary and (change as Dictionary).has("night_cycle"):
		data["night_cycle"] = change["night_cycle"]
		if typeof(change["night_cycle"]) == TYPE_NIL:
			data.erase("night_cycle")
	elif change is Dictionary:
		var section: Dictionary = data["headquarters"]
		for key: Variant in change:
			if typeof(change[key]) == TYPE_NIL:
				section.erase(key)
			else:
				section[key] = change[key]
	elif typeof(change) == TYPE_NIL:
		data.erase("headquarters")
	else:
		data["headquarters"] = change


func test_the_hq_survives_a_save_and_a_load_applied_while_the_screen_is_black() -> void:
	Headquarters.set_money(64)
	Headquarters.set_blood_reserve(55)
	Headquarters.set_notoriety(12)
	Headquarters.debug_set_facility(HqTest.STORE, true)
	Headquarters.debug_set_facility(HqTest.MAP_ROOM, true)
	assert_int(SaveManager.save_checkpoint(2, ROOM_A, &"by_fire")).is_equal(OK)
	var written := _h.read_json(_h.slot_path(2))
	assert_float(float(written["save_version"])).is_equal(7.0)
	assert_dict(written["headquarters"]).is_equal({"money": 64.0, "blood_reserve": 55.0, "notoriety": 12.0,
			"facilities": ["facility_map_room", "facility_test_store"]})
	assert_bool(written.has("night_cycle")).is_true()
	GameState.reset()
	# [money when it changed, the screen opaque].
	var seen: Array[Array] = []
	var record := func() -> void: seen.append([Headquarters.get_money(), _h.router_harness.fade.is_opaque()])
	Headquarters.changed.connect(record)

	assert_int(await _h.load_and_wait(2)).is_equal(OK)
	Headquarters.changed.disconnect(record)

	assert_dict(Headquarters.to_save_data()).is_equal({"money": 64, "blood_reserve": 55, "notoriety": 12,
			"facilities": ["facility_map_room", "facility_test_store"]})
	assert_array(seen).is_equal([[64, true]])


## The real NightCycle (agent C2's) accepts the opening night exactly as the migration writes it, and saves
## it back unchanged: the contract between the 3 → 4 literal (with 4 → 5's assignee since M10) and the
## night_cycle section.
func test_the_real_night_cycle_accepts_the_opening_night() -> void:
	var section: Dictionary = JSON.parse_string(JSON.stringify(OPENING_NIGHT_V5))

	assert_str(NightCycle.validate_save_data(section)).is_empty()
	NightCycle.load_save_data(section)
	var saved: Variant = JSON.parse_string(JSON.stringify(NightCycle.to_save_data()))
	assert_str(JSON.stringify(saved)).is_equal(JSON.stringify(section))
	NightCycle.reset()

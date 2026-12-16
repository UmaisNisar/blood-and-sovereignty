extends GdUnitTestSuite
## M14 §4G (F5): saves stay additive. Genuine version-7 saves written by the code before F5's changes
## (tests/m14/fixtures/fun_city_v7_before_*.json: the slice's dusk after the dawn, Ida recruited; blackmail, and the
## loud killing) load through the real SaveManager with the defaults: nobody posted, no district changed, no safehouse.
## A save without informants or districts is written exactly as before (no new keys); one with them round-trips; a
## malformed informant record or district is refused. The save version stays 7.

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const World := preload("res://tests/m14/fixtures/fun_city_world.gd")
const FIXTURES: Array[String] = ["res://tests/m14/fixtures/fun_city_v7_before_blackmail.json",
		"res://tests/m14/fixtures/fun_city_v7_before_eliminate.json"]
const IDA := World.IDA
const LOWTOWN := World.LOWTOWN

var _h: Harness
var _saved_autosave: Callable


func before_test() -> void:
	_h = Harness.new("fun_city_save")
	add_child(_h)
	SceneRouter.registry = load(SceneRouter.REGISTRY_PATH) as LocationRegistry
	Quests.registry = load(QuestRegistry.PATH) as QuestRegistry
	Quests.reset()
	_saved_autosave = NightCycle.autosave_call
	NightCycle.autosave_call = func(_l: StringName, _s: StringName) -> Error: return OK


func after_test() -> void:
	NightCycle.autosave_call = _saved_autosave
	_h.close()
	_h.free()


func test_the_save_version_is_unchanged() -> void:
	assert_int(SaveManager.SAVE_VERSION).is_equal(7)


func test_old_saves_load_with_the_defaults() -> void:
	for fixture: String in FIXTURES:
		var text := FileAccess.get_file_as_string(fixture)
		var data: Dictionary = JSON.parse_string(text)
		assert_int(int(data["save_version"])).is_equal(7)
		assert_bool((data["roster"][String(IDA)] as Dictionary).has("informant")).is_false()
		assert_bool((data["factions"] as Dictionary).has("districts")).is_false()
		_h.write_text(_h.slot_path(1), text)
		assert_int(await _h.load_and_wait(1)).override_failure_message(fixture).is_equal(OK)
		assert_str(String(Roster.get_state(IDA))).is_equal(String(RecruitState.RECRUITED))
		assert_str(String(Roster.informant_district(IDA))).is_empty()
		assert_str(Roster.informant_status(IDA)).is_empty()
		assert_int(Factions.districts().size()).is_equal(0)
		assert_str(Factions.district_note(LOWTOWN)).is_empty()
		assert_array(Headquarters.safehouses()).is_empty()
		# What it holds is written back unchanged: no new keys until something uses them.
		assert_str(_json(Roster.to_save_data())).is_equal(_json(data["roster"]))
		assert_bool(Factions.to_save_data().has("districts")).is_false()
		# And the game goes on from it: Ida can be posted, and the next dawn changes the quay. (The fixtures were written
		# without the GuidanceDirector, so they lack the "visited the quay" flag a played save has.)
		GameState.set_flag(&"flag_visited_loc_slice_docks")
		assert_int(Roster.assign_informant(IDA, LOWTOWN)).is_equal(OK)
		NightCycle.begin_night()
		var report := NightCycle.run_dawn(false)
		assert_array(Array(report.informant_lines)).override_failure_message(fixture).is_not_empty()
		assert_str(Factions.district_note(LOWTOWN)).override_failure_message(fixture).is_not_empty()


func test_informants_and_districts_round_trip() -> void:
	_h.write_text(_h.slot_path(1), FileAccess.get_file_as_string(FIXTURES[1]))
	assert_int(await _h.load_and_wait(1)).is_equal(OK)
	GameState.set_flag(&"flag_visited_loc_slice_docks")
	assert_int(Roster.assign_informant(IDA, LOWTOWN)).is_equal(OK)
	NightCycle.begin_night()
	NightCycle.run_dawn(false)  # warned (Sable hunts the killer), and the quay is "hunted"
	var roster := Roster.to_save_data()
	var factions := Factions.to_save_data()
	assert_bool((roster[String(IDA)] as Dictionary).has("informant")).is_true()
	assert_bool(bool(roster[String(IDA)]["informant"]["warned"])).is_true()
	assert_bool(factions.has("districts")).is_true()
	assert_str(Roster.validate_save_data(roster)).is_empty()
	assert_str(Factions.validate_save_data(factions)).is_empty()
	var round_roster: Dictionary = JSON.parse_string(JSON.stringify(roster))
	var round_factions: Dictionary = JSON.parse_string(JSON.stringify(factions))
	GameState.reset()
	Roster.load_save_data(round_roster)
	Factions.load_save_data(round_factions)
	assert_dict(Roster.to_save_data()).is_equal(roster)
	assert_dict(Factions.to_save_data()).is_equal(factions)
	assert_str(String(Roster.informant_district(IDA))).is_equal(String(LOWTOWN))


func test_malformed_records_are_refused() -> void:
	_h.write_text(_h.slot_path(1), FileAccess.get_file_as_string(FIXTURES[0]))
	assert_int(await _h.load_and_wait(1)).is_equal(OK)
	var roster := Roster.to_save_data()
	var good := InformantRules.blank()
	good[InformantRules.DISTRICT] = String(LOWTOWN)
	for bad: Variant in ["Lowtown", {"district": "dist_lowtown"}, _with(good, "since", -1), _with(good, "warned", "yes"),
			_with(good, "heard", [3]), _with(good, "spy", true), _with(_with(good, "district", ""), "warned", true)]:
		var data := roster.duplicate(true)
		data[String(IDA)]["informant"] = bad
		assert_str(Roster.validate_save_data(data)).override_failure_message(str(bad)).is_not_empty()
	var fine := roster.duplicate(true)
	fine[String(IDA)]["informant"] = good
	assert_str(Roster.validate_save_data(fine)).is_empty()
	var factions := Factions.to_save_data()
	for bad: Variant in ["dc_x", {"dist_lowtown": 4}, {"": "dc_x"}]:
		var data := factions.duplicate(true)
		data["districts"] = bad
		assert_str(Factions.validate_save_data(data)).override_failure_message(str(bad)).is_not_empty()
	# A change the content no longer has is stale bookkeeping, not damage: accepted, then dropped on load.
	var stale := factions.duplicate(true)
	stale["districts"] = {"dist_lowtown": "dc_gone"}
	assert_str(Factions.validate_save_data(stale)).is_empty()
	Factions.load_save_data(stale)
	assert_int(Factions.districts().size()).is_equal(0)


## `value` after a JSON round trip (numbers as floats, keys sorted), as text.
static func _json(value: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(value)), "", true)


static func _with(record: Dictionary, key: String, value: Variant) -> Dictionary:
	var copy := record.duplicate(true)
	copy[key] = value
	return copy

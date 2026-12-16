extends GdUnitTestSuite
## Adrian's Blood and Bolt, Grasp and Frenzy are removed (M14 plan §4C, G2 and G3). Save version 7: the 6 → 7 step
## (SaveMigrations._migrate_6_to_7) drops `vitals` from older saves; a new save has none; every genuine save fixture
## (M6 to M10 builds, versions 1 to 5) still migrates through the whole chain and loads through the real
## SaveManager; and none of the removed input actions, the Vitals autoload or the removed ability nodes and scripts
## is left. The HQ's Blood reserve (`headquarters.blood_reserve`) is a different system and is kept, unchanged.
## Saves: user://test_saves/m14_blood_removal (never user://saves).

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const Status := SaveSlotSummary.Status
const PLAYER_SCENE := "res://actors/player/player.tscn"
## Every genuine save the earlier builds wrote: [fixture, its save_version, a slot to load it from].
const GENUINE: Array[Array] = [
	["res://tests/m7/fixtures/m6_genuine_restart_autosave.json", 1, 0],
	["res://tests/m7/fixtures/m6_genuine_restart_slot_1.json", 1, 1],
	["res://tests/m7/fixtures/m6_genuine_rich_slot_2.json", 1, 2],
	["res://tests/m8/fixtures/m7_genuine_midquest_autosave.json", 2, 0],
	["res://tests/m8/fixtures/m7_genuine_midquest_slot_1.json", 2, 1],
	["res://tests/m8/fixtures/m7_genuine_completed_slot_2.json", 2, 2],
	["res://tests/m8/fixtures/m7_genuine_failed_slot_3.json", 2, 3],
	["res://tests/m9/fixtures/m8_genuine_midquest_autosave.json", 3, 0],
	["res://tests/m9/fixtures/m8_genuine_midquest_slot_1.json", 3, 1],
	["res://tests/m9/fixtures/m8_genuine_completed_slot_2.json", 3, 2],
	["res://tests/m9/fixtures/m8_genuine_failed_slot_3.json", 3, 3],
	["res://tests/m10/fixtures/m9_genuine_dusk_autosave.json", 4, 0],
	["res://tests/m10/fixtures/m9_genuine_dusk_slot_1.json", 4, 1],
	["res://tests/m10/fixtures/m9_genuine_autosave_bak.json", 4, 2],
	["res://tests/m11/fixtures/m10_genuine_autosave.json", 5, 0],
	["res://tests/m11/fixtures/m10_genuine_slot_1.json", 5, 1],
	["res://tests/m11/fixtures/m10_genuine_slot_2.json", 5, 2],
	["res://tests/m11/fixtures/m10_genuine_autosave_bak.json", 5, 3],
]
## The removed set (G2): input actions, autoloads, player nodes and scripts.
const REMOVED_ACTIONS: Array[StringName] = [&"blood_bolt", &"blood_frenzy", &"predatory_grasp"]
const REMOVED_NODES: Array[String] = ["BloodBolt", "BloodFrenzy", "PredatoryGrasp", "SensesDrain"]
const REMOVED_SCRIPTS: Array[String] = [
	"res://systems/combat/vitals_manager.gd",
	"res://systems/abilities/blood_bolt.gd",
	"res://systems/abilities/blood_bolt_projectile.gd",
	"res://systems/abilities/blood_frenzy.gd",
	"res://systems/abilities/blood_frenzy_rules.gd",
	"res://systems/abilities/predatory_grasp.gd",
	"res://systems/abilities/grasp_targeting.gd",
	"res://systems/abilities/senses_drain.gd",
	"res://systems/guidance/guidance_ability_watch.gd",
]

var _h: Harness


func before_test() -> void:
	_h = Harness.new("m14_blood_removal")
	add_child(_h)


func after_test() -> void:
	_h.close()
	_h.free()


func _data(fixture: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(fixture))
	assert_bool(data is Dictionary).append_failure_message(fixture).is_true()
	return data if data is Dictionary else {}


## A genuine version-6 save: the M10 build's slot 1 (version 5, with its `vitals`) through the game's own 5 → 6 step,
## which is exactly what the M11 to M14-before-G3 builds read and wrote. Blood is set to 37, so a dropped section
## can't be mistaken for a new game's.
func _version_6() -> Dictionary:
	var to_6 := SaveMigrations.new(6, SaveMigrations.game_chain())
	var data := to_6.migrate(_data("res://tests/m11/fixtures/m10_genuine_slot_1.json"), 5)
	assert_str(to_6.failure).is_empty()
	assert_int(int(data["save_version"])).is_equal(6)
	assert_bool(data.has("vitals")).is_true()
	data["vitals"] = {"blood": 37}
	return data


func _use_the_game_s_content() -> void:
	# The genuine saves stand in the game's own places with its quests; the harness's close() puts both back.
	SceneRouter.registry = load(SceneRouter.REGISTRY_PATH) as LocationRegistry
	Quests.registry = load(QuestRegistry.PATH) as QuestRegistry
	Quests.reset()


func test_the_current_version_is_7_and_its_chain_ends_with_the_6_to_7_step() -> void:
	assert_int(SaveManager.SAVE_VERSION).is_equal(7)
	assert_int(SaveManager.migrations.target_version).is_equal(7)
	assert_array(SaveMigrations.game_chain().keys()).is_equal([1, 2, 3, 4, 5, 6])
	assert_bool(SaveManager.MANAGERS.has("vitals")).is_false()


## The step alone: `vitals` goes, whatever it held, and nothing else changes; the HQ's Blood reserve stays.
func test_the_step_alone_drops_vitals_and_changes_nothing_else() -> void:
	var step: Callable = SaveMigrations.game_chain()[6]
	var data := _version_6()
	var expected := data.duplicate(true)
	expected.erase("vitals")
	assert_dict(step.call(data.duplicate(true))).is_equal(expected)
	assert_float(float(expected["headquarters"]["blood_reserve"])) \
			.is_equal(float(data["headquarters"]["blood_reserve"]))
	for junk: Variant in [{"blood": 500}, {"blood": 50, "extra": 1}, "full", 100, null, [100]]:
		var odd := data.duplicate(true)
		odd["vitals"] = junk
		assert_dict(step.call(odd)).append_failure_message(str(junk)).is_equal(expected)
	# A version-6 file without one (never written by the game) migrates the same way.
	assert_dict(step.call(expected.duplicate(true))).is_equal(expected)


func test_a_version_6_save_with_vitals_loads_as_version_7_without_it() -> void:
	_use_the_game_s_content()
	var data := _version_6()
	var text := JSON.stringify(data, "\t")
	_h.write_text(_h.slot_path(1), text)

	var summary := SaveManager.get_summary(1)
	assert_int(summary.status).is_equal(Status.READY)
	assert_int(summary.save_version).is_equal(6)
	var migrated := SaveManager.migrations.migrate(data, 6)
	assert_str(SaveManager.migrations.failure).is_empty()
	assert_int(int(migrated["save_version"])).is_equal(7)
	assert_bool(migrated.has("vitals")).is_false()
	assert_str(SaveSections.problem(SaveManager._managers(), migrated)).is_empty()

	assert_int(await _h.load_and_wait(1)).is_equal(OK)
	assert_array(_h.loads).is_equal([[1, OK]])
	assert_float(float(Headquarters.get_blood_reserve())).is_equal(float(data["headquarters"]["blood_reserve"]))
	# Loading never writes; the next save is version 7, has no `vitals`, and keeps the version-6 file as its backup.
	assert_str(_h.read_text(_h.slot_path(1))).is_equal(text)
	assert_int(SaveManager.save_checkpoint(1, &"loc_demo_hq", &"rest")).is_equal(OK)
	var written := _h.read_json(_h.slot_path(1))
	assert_float(float(written["save_version"])).is_equal(7.0)
	assert_bool(written.has("vitals")).is_false()
	assert_str(_h.read_text(_h.slot_path(1) + SaveFile.BACKUP_SUFFIX)).is_equal(text)


## Version 6 refused a bad `vitals` section (Vitals.validate_save_data); version 7 never reads it, so such a save
## now loads (the section is dropped before any manager sees it).
func test_a_version_6_save_with_a_bad_vitals_section_loads() -> void:
	_use_the_game_s_content()
	var data := _version_6()
	data["vitals"] = {"blood": 500, "extra": true}
	_h.write_text(_h.slot_path(2), JSON.stringify(data, "\t"))
	assert_int(SaveManager.get_summary(2).status).is_equal(Status.READY)
	assert_int(await _h.load_and_wait(2)).is_equal(OK)


func test_a_new_save_has_no_vitals() -> void:
	assert_bool(await _h.travel(Harness.ROOM_A, &"start")).is_true()
	assert_int(SaveManager.save_checkpoint(1, Harness.ROOM_A, &"start")).is_equal(OK)
	var written := _h.read_json(_h.slot_path(1))
	assert_float(float(written["save_version"])).is_equal(7.0)
	assert_bool(written.has("vitals")).is_false()
	assert_array(written.keys()).contains_exactly_in_any_order(["save_version", "game_version", "saved_at",
			"playtime_seconds", "checkpoint", "game_state", "quests", "headquarters", "roster", "night_cycle",
			"factions"])
	# The HQ's Blood reserve is still saved.
	assert_bool((written["headquarters"] as Dictionary).has("blood_reserve")).is_true()


func test_every_genuine_fixture_migrates_and_loads() -> void:
	_use_the_game_s_content()
	for entry: Array in GENUINE:
		var fixture: String = entry[0]
		var slot: int = entry[2]
		var label := fixture.get_file()
		var data := _data(fixture)
		assert_int(int(data["save_version"])).append_failure_message(label).is_equal(entry[1])
		var migrated := SaveManager.migrations.migrate(data, entry[1])
		assert_str(SaveManager.migrations.failure).append_failure_message(label).is_empty()
		assert_int(int(migrated["save_version"])).append_failure_message(label).is_equal(7)
		assert_bool(migrated.has("vitals")).append_failure_message(label).is_false()
		assert_str(SaveSections.problem(SaveManager._managers(), migrated)).append_failure_message(label).is_empty()

		_h.write_text(_h.slot_path(slot), FileAccess.get_file_as_string(fixture))
		_h.loads.clear()
		assert_int(SaveManager.get_summary(slot).status).append_failure_message(label).is_equal(Status.READY)
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)
		assert_array(_h.loads).append_failure_message(label).is_equal([[slot, OK]])
		assert_str(String(SceneRouter.current_location().location_id)).append_failure_message(label) \
				.is_equal(String(data["checkpoint"]["location_id"]))


func test_no_removed_action_autoload_node_or_script_is_left() -> void:
	for action: StringName in REMOVED_ACTIONS:
		assert_bool(InputMap.has_action(action)).append_failure_message(String(action)).is_false()
		assert_bool(ProjectSettings.has_setting("input/" + action)).append_failure_message(String(action)).is_false()
	assert_bool(ProjectSettings.has_setting("autoload/Vitals")).is_false()
	assert_object(get_tree().root.get_node_or_null(^"Vitals")).is_null()
	for path: String in REMOVED_SCRIPTS:
		assert_bool(ResourceLoader.exists(path)).append_failure_message(path).is_false()
	# The three abilities that stay keep their actions.
	for action: StringName in [&"dash", &"senses", &"feed"]:
		assert_bool(InputMap.has_action(action)).append_failure_message(String(action)).is_true()

	var player := (load(PLAYER_SCENE) as PackedScene).instantiate()
	for node_name: String in REMOVED_NODES:
		assert_object(player.find_child(node_name, true, false)).append_failure_message(node_name).is_null()
	for node: Node in player.find_children("*", "", true, false):
		var script := node.get_script() as Script
		if script != null:
			assert_bool(script.resource_path in REMOVED_SCRIPTS).append_failure_message(String(node.name)).is_false()
	player.free()

extends GdUnitTestSuite
## The Headquarters autoload (M9 plan D9, D10): money, the HQ's Blood reserve, notoriety and the
## facilities built. A new game's values; every change clamped, returning what it really changed, and
## `changed` sent exactly once per call that changed something (never otherwise); build_facility's errors
## and cost; intel_bonus(); the debug setters; reset() (and GameState.reset() resetting the HQ and the
## night cycle); a missing registry reported once, without crashing; and the strict section check. The real
## autoload, with a fixture facility registry; everything is put back afterwards.

const FakeNightCycle := preload("res://tests/m9/fixtures/headquarters_fake_night_cycle.gd")
const MAP_ROOM := &"facility_map_room"
const STORE := &"facility_test_store"

var _saved_registry: FacilityRegistry = null
var _changes: int = 0


func before_test() -> void:
	_saved_registry = Headquarters.facility_registry
	Headquarters.facility_registry = registry()
	Headquarters.reset()
	_changes = 0
	Headquarters.changed.connect(_on_changed)


func after_test() -> void:
	Headquarters.changed.disconnect(_on_changed)
	Headquarters._registry_path = FacilityRegistry.PATH
	Headquarters.facility_registry = _saved_registry
	Headquarters.reset()


## The Map room as C3 authors it (cost 40, intel 1) and a test facility (cost 10, intel 2).
static func registry() -> FacilityRegistry:
	var made := FacilityRegistry.new()
	for entry: Array in [[MAP_ROOM, 40, 1], [STORE, 10, 2]]:
		var facility := FacilityData.new()
		facility.id = entry[0]
		facility.cost = entry[1]
		facility.intel_bonus = entry[2]
		made.facilities.append(facility)
	return made


static func _ids(ids: Array) -> Array[StringName]:
	var typed: Array[StringName] = []
	typed.assign(ids)
	return typed


func _on_changed() -> void:
	_changes += 1


## [money, reserve, notoriety, facilities] now.
func _state() -> Array:
	return [Headquarters.get_money(), Headquarters.get_blood_reserve(), Headquarters.get_notoriety(),
			Headquarters.built_facilities()]


func test_a_new_game_starts_with_30_money_20_blood_no_notoriety_and_nothing_built() -> void:
	assert_array(_state()).is_equal([30, 20, 0, _ids([])])
	assert_dict(Headquarters.to_save_data()).is_equal(
			{"money": 30, "blood_reserve": 20, "notoriety": 0, "facilities": []})
	assert_int(Headquarters.intel_bonus()).is_equal(0)


## [what it changes, its getter, maximum]: each change clamps at 0 and at its maximum and returns what it did.
func test_each_change_clamps_returns_what_it_changed_and_signals_only_a_real_change() -> void:
	var cases: Array[Array] = [
		[Headquarters.change_money, Headquarters.get_money, Headquarters.MAX_MONEY],
		[Headquarters.change_blood_reserve, Headquarters.get_blood_reserve, Headquarters.MAX_BLOOD_RESERVE],
		[Headquarters.change_notoriety, Headquarters.get_notoriety, Headquarters.MAX_NOTORIETY],
	]
	for case: Array in cases:
		var change: Callable = case[0]
		var value: Callable = case[1]
		var maximum: int = case[2]
		var label := change.get_method()
		Headquarters.reset()
		var start: int = value.call()
		_changes = 0
		assert_int(change.call(5)).append_failure_message(label).is_equal(5)
		assert_int(value.call()).append_failure_message(label).is_equal(start + 5)
		assert_int(change.call(-(start + 9))).append_failure_message(label).is_equal(-(start + 5))
		assert_int(value.call()).append_failure_message(label).is_equal(0)
		assert_int(_changes).append_failure_message(label).is_equal(2)
		# Nothing to take: no change, no signal. Huge amounts don't overflow.
		assert_int(change.call(-1)).append_failure_message(label).is_equal(0)
		assert_int(change.call(0)).append_failure_message(label).is_equal(0)
		assert_int(_changes).append_failure_message(label).is_equal(2)
		assert_int(change.call(9223372036854775807)).append_failure_message(label).is_equal(maximum)
		assert_int(change.call(1)).append_failure_message(label).is_equal(0)
		assert_int(change.call(-9223372036854775807)).append_failure_message(label).is_equal(-maximum)
		assert_int(_changes).append_failure_message(label).is_equal(4)


func test_can_afford_compares_with_the_money_held() -> void:
	assert_bool(Headquarters.can_afford(30)).is_true()
	assert_bool(Headquarters.can_afford(31)).is_false()
	assert_bool(Headquarters.can_afford(0)).is_true()


func test_building_spends_the_cost_once_and_refuses_unknown_built_or_unaffordable_facilities() -> void:
	assert_int(Headquarters.build_facility(MAP_ROOM)).is_equal(ERR_UNAVAILABLE)
	assert_int(Headquarters.build_facility(&"facility_unknown")).is_equal(ERR_DOES_NOT_EXIST)
	assert_int(_changes).is_equal(0)
	Headquarters.set_money(45)
	_changes = 0

	assert_int(Headquarters.build_facility(MAP_ROOM)).is_equal(OK)

	assert_int(_changes).is_equal(1)
	assert_int(Headquarters.get_money()).is_equal(5)
	assert_bool(Headquarters.has_facility(MAP_ROOM)).is_true()
	assert_int(Headquarters.build_facility(MAP_ROOM)).is_equal(ERR_ALREADY_EXISTS)
	assert_int(Headquarters.build_facility(STORE)).is_equal(ERR_UNAVAILABLE)
	assert_int(Headquarters.get_money()).is_equal(5)
	assert_int(_changes).is_equal(1)
	# Exactly the cost is enough; the list stays sorted by id.
	Headquarters.set_money(10)
	assert_int(Headquarters.build_facility(STORE)).is_equal(OK)
	assert_int(Headquarters.get_money()).is_equal(0)
	assert_array(Headquarters.built_facilities()).is_equal(_ids([MAP_ROOM, STORE]))


func test_intel_bonus_sums_the_built_facilities() -> void:
	Headquarters.debug_set_facility(STORE, true)
	assert_int(Headquarters.intel_bonus()).is_equal(2)
	Headquarters.debug_set_facility(MAP_ROOM, true)
	assert_int(Headquarters.intel_bonus()).is_equal(3)
	assert_object(Headquarters.find_facility(MAP_ROOM)).is_same(Headquarters.facility_registry.find(MAP_ROOM))
	assert_object(Headquarters.find_facility(&"facility_unknown")).is_null()


func test_the_debug_setters_clamp_add_and_remove_without_paying_and_signal_once() -> void:
	Headquarters.set_money(-5)
	Headquarters.set_blood_reserve(500)
	Headquarters.set_notoriety(101)
	assert_array(_state()).is_equal([0, 100, 100, _ids([])])
	assert_int(_changes).is_equal(3)
	Headquarters.set_money(0)
	Headquarters.debug_set_facility(MAP_ROOM, false)
	assert_int(_changes).is_equal(3)

	Headquarters.debug_set_facility(MAP_ROOM, true)
	Headquarters.debug_set_facility(MAP_ROOM, true)
	assert_int(Headquarters.get_money()).is_equal(0)
	assert_int(_changes).is_equal(4)
	Headquarters.debug_set_facility(MAP_ROOM, false)
	assert_bool(Headquarters.has_facility(MAP_ROOM)).is_false()
	assert_int(_changes).is_equal(5)
	# An unknown facility would make every later save unloadable: refused.
	await assert_error(func() -> void: Headquarters.debug_set_facility(&"facility_unknown", true)) \
			.is_push_error("Headquarters.debug_set_facility(facility_unknown): not in the facility registry; nothing changed.")
	assert_array(Headquarters.built_facilities()).is_empty()


func test_reset_returns_to_a_new_game_keeps_the_registry_and_signals_once() -> void:
	Headquarters.set_money(7)
	Headquarters.set_blood_reserve(70)
	Headquarters.set_notoriety(40)
	Headquarters.debug_set_facility(MAP_ROOM, true)
	var registry := Headquarters.facility_registry
	_changes = 0

	Headquarters.reset()
	Headquarters.reset()

	assert_array(_state()).is_equal([30, 20, 0, _ids([])])
	assert_int(_changes).is_equal(1)
	assert_object(Headquarters.facility_registry).is_same(registry)


## GameState.reset() resets the HQ, and the night cycle (here a stand-in at /root/NightCycle, which records it).
func test_game_state_reset_resets_the_hq_and_the_night_cycle() -> void:
	var fake := FakeNightCycle.install(get_tree())
	Headquarters.set_money(3)
	Headquarters.debug_set_facility(MAP_ROOM, true)

	GameState.reset()

	assert_array(_state()).is_equal([30, 20, 0, _ids([])])
	assert_int(fake.get(&"resets")).is_equal(1)
	FakeNightCycle.uninstall(fake)
	assert_object(get_tree().root.get_node(FakeNightCycle.PATH)).is_same(NightCycle)


## No registry file: reported once, every facility is unknown, nothing crashes; an empty list still loads.
func test_a_missing_registry_is_reported_once_and_every_facility_is_unknown() -> void:
	Headquarters.facility_registry = null
	Headquarters._registry_path = "res://tests/m9/fixtures/no_such_registry.tres"
	var expected := "Headquarters: no facility registry at 'res://tests/m9/fixtures/no_such_registry.tres'; no facility is known."

	await assert_error(func() -> void: assert_int(Headquarters.build_facility(MAP_ROOM)).is_equal(ERR_DOES_NOT_EXIST)) \
			.is_push_error(expected)
	await assert_error(func() -> void: Headquarters.find_facility(MAP_ROOM)).is_success()
	assert_int(Headquarters.intel_bonus()).is_equal(0)
	assert_str(Headquarters.validate_save_data(_section({"facilities": ["facility_map_room"]}))) \
			.contains("not a known facility")
	assert_str(Headquarters.validate_save_data(_section({}))).is_empty()


## A valid section with `changes` applied (a key with the value null is removed).
static func _section(changes: Dictionary) -> Dictionary:
	var section := {"money": 30.0, "blood_reserve": 20.0, "notoriety": 0.0, "facilities": []}
	for key: Variant in changes:
		if changes[key] == null:
			section.erase(key)
		else:
			section[key] = changes[key]
	return section


func test_the_section_check_refuses_every_bad_value_and_accepts_the_edges() -> void:
	var bad: Array[Dictionary] = [
		{"money": null}, {"blood_reserve": null}, {"notoriety": null}, {"facilities": null},
		{"money": -1}, {"money": 100000}, {"money": 2.5}, {"money": "30"}, {"money": true}, {"money": 1e300},
		{"blood_reserve": 101}, {"blood_reserve": -1.0}, {"notoriety": 101}, {"notoriety": [0]},
		{"facilities": "facility_map_room"}, {"facilities": {}}, {"facilities": ["facility_unknown"]},
		{"facilities": ["facility_map_room", "facility_map_room"]}, {"facilities": [1]}, {"facilities": [null]},
		{"facilities": [""]}, {"health": 100}, {"Money": 30},
	]
	for changes: Dictionary in bad:
		var problem := Headquarters.validate_save_data(_section(changes))
		assert_str(problem).append_failure_message(str(changes)).is_not_empty()
	var good: Array[Dictionary] = [
		{}, {"money": 0, "blood_reserve": 0.0, "notoriety": 100}, {"money": 99999.0, "blood_reserve": 100},
		{"facilities": ["facility_test_store", "facility_map_room"]},
	]
	for changes: Dictionary in good:
		assert_str(Headquarters.validate_save_data(_section(changes))).append_failure_message(str(changes)).is_empty()
	assert_array(_state()).is_equal([30, 20, 0, _ids([])])
	assert_int(_changes).is_equal(0)


func test_loading_replaces_everything_at_once_and_a_refused_section_changes_nothing() -> void:
	Headquarters.set_money(1)
	_changes = 0

	Headquarters.load_save_data(_section({"money": 64.0, "blood_reserve": 5, "notoriety": 12,
			"facilities": ["facility_test_store", "facility_map_room"]}))

	assert_array(_state()).is_equal([64, 5, 12, _ids([MAP_ROOM, STORE])])
	assert_int(_changes).is_equal(1)
	assert_dict(Headquarters.to_save_data()).is_equal({"money": 64, "blood_reserve": 5, "notoriety": 12,
			"facilities": ["facility_map_room", "facility_test_store"]})
	await assert_error(func() -> void: Headquarters.load_save_data(_section({"money": -3}))) \
			.is_push_error("Headquarters.load_save_data(): money is not a whole number from 0 to 99999; nothing changed.")
	assert_array(_state()).is_equal([64, 5, 12, _ids([MAP_ROOM, STORE])])
	assert_int(_changes).is_equal(1)

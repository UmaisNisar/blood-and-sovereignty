extends GdUnitTestSuite
## The `factions` save section (M11 plan F2; FactionsSection; TDD §6.3), with the M11 fixtures in the real
## autoloads and saves in user://test_saves/m11_factions/. A new game's section and `{}` load as the same world.
## A non-trivial political world (attacks waiting, standings, relations, reputation, harm, a disruption, a
## succession, a crisis, informant and intelligence, a vacant post whose figure had been compromised, an event's
## and its cooldown night) and a two-entry queue survive a real save and load exactly, and the next dawn after the
## load is the dawn the unsaved state would have had. Every kind of damage to the section is refused with a reason,
## and a refused section refuses the whole load and changes nothing. Figure, event, rumour and queued consequence
## ids the content no longer has are not damage (M11 review W3): the save loads, drops each with a warning, and
## keeps everything else.

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const Fx := preload("res://tests/m11/dawn_fixtures.gd")
## _changed()'s value for "remove this key".
const ERASE := "<erase>"

var _h: Harness
var _fx := Fx.new()


func before_test() -> void:
	_h = Harness.new("m11_factions")
	add_child(_h)
	_fx.install()


func after_test() -> void:
	_fx.restore()
	_h.close()
	_h.free()


static func _effect(type: PoliticalEffectData.Type, family: StringName, subject: StringName = &"",
		amount: int = 0, value: StringName = &"", other: StringName = &"", nights: int = 0) -> PoliticalEffectData:
	var effect := PoliticalEffectData.new()
	effect.type = type
	effect.family = family
	effect.subject = subject
	effect.amount = amount
	effect.value = value
	effect.other = other
	effect.nights = nights
	return effect


## `value` after a JSON round trip, as text.
static func _json(value: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(value)))


## Builds the non-trivial world: night 1's effects, a dawn (the event fires, the attack waits), night 2's effects
## and a queue of two bundles.
func _build_world() -> void:
	var T := PoliticalEffectData.Type
	GameState.set_night(1)
	Factions.apply_effects([
		_effect(T.RECORD_ATTACK, Politics.SABLE, &"", 4, Politics.BY_FRAMED, Politics.MORVANE),
		_effect(T.SET_STANDING, Politics.MORVANE, &"", 0, Politics.COURTED),
		_effect(T.ADD_REPUTATION, &"", Politics.GHOST, 4),
		_effect(T.COMPROMISE_FIGURE, Politics.DRAVEN, Fx.FIGURE),
	], &"test")
	GameState.apply_consequence(Fx.CSQ_POLITICAL, &"test")
	Factions.run_dawn(1)
	GameState.set_night(2)
	Factions.apply_effects([
		_effect(T.REMOVE_FIGURE, Politics.DRAVEN, Fx.FIGURE),
		_effect(T.DISRUPT_ATTRIBUTE, Politics.VEYR, Politics.INFLUENCE, 1, &"", &"", 2),
		_effect(T.REMOVE_HEAD, Politics.MORVANE),
		_effect(T.SET_CRISIS, Politics.SABLE, Politics.LOST_TERRITORY, 0, &"", &"", 3),
		_effect(T.SET_INFORMANT, Politics.SABLE, &"", 1),
		_effect(T.RECORD_INTEL, Politics.VEYR),
		_effect(T.RECORD_ATTACK, Politics.VEYR, &"", 1, Politics.BY_UNKNOWN),
	], &"test")
	Factions.debug_add_harm(Fx.grave_deliberate_harm())
	GameState.apply_consequence(Fx.CSQ_HARM, &"test_harm")
	GameState.apply_consequence(Fx.CSQ_STORY, &"test_story")  # Story only: never queued.
	GameState.apply_consequence(Fx.CSQ_ATTACK, &"test_attack")


func test_a_new_game_s_section_and_the_empty_section_load_as_the_same_world() -> void:
	var fresh := Factions.to_save_data()
	assert_array(fresh.keys()).contains_exactly_in_any_order(FactionsSection.KEYS)
	assert_str(Factions.validate_save_data(fresh)).is_empty()
	assert_str(Factions.validate_save_data(_json_dict(fresh))).is_empty()
	Factions.debug_set_standing(Politics.VEYR, Politics.STANDING_HOSTILE)
	Factions.load_save_data({})
	assert_dict(Factions.to_save_data()).is_equal(fresh)
	assert_int(Factions.queued_count()).is_equal(0)


func test_a_non_trivial_world_and_its_queue_survive_a_real_save_and_load() -> void:
	_build_world()
	assert_array(Factions.queued()).is_equal([
		{"consequence": Fx.CSQ_HARM, "source": &"test_harm", "night": 2},
		{"consequence": Fx.CSQ_ATTACK, "source": &"test_attack", "night": 2},
	])
	var state := Factions.state()
	# What the world holds, so the round trip below is not of a near-empty state.
	assert_str(String(state.figure_state(Fx.FIGURE))).is_equal("vacant")
	assert_bool(bool(state.figures[Fx.FIGURE].get(PoliticsState.KEY_WAS_COMPROMISED, false))).is_true()
	assert_str(String(state.head_state(Politics.MORVANE))).is_equal("succession")
	assert_bool(state.has_crisis(Politics.SABLE, Politics.LOST_TERRITORY)).is_true()
	assert_int(state.attacks.size()).is_equal(2)
	assert_bool(state.event_nights.has(Fx.EVENT)).is_true()
	assert_bool(state.civilian_harm > 0).is_true()
	var saved := Factions.to_save_data()
	var queue := Factions.queued()
	var before := state.snapshot()

	assert_int(SaveManager.save_checkpoint(1, Harness.ROOM_A, &"start")).is_equal(OK)
	assert_str(_json(_h.read_json(_h.slot_path(1))["factions"])).is_equal(_json(saved))
	GameState.reset()
	assert_int(Factions.queued_count()).is_equal(0)
	assert_int(await _h.load_and_wait(1)).is_equal(OK)

	assert_dict(Factions.to_save_data()).is_equal(saved)
	assert_array(Factions.queued()).is_equal(queue)
	assert_str(var_to_str(Factions.state().snapshot())).is_equal(var_to_str(before))
	# The dawn after the load is the dawn the unsaved world would have had.
	var unsaved := state.duplicate_state()
	var input := PoliticsDawnInput.new()
	input.night = 2
	input.notoriety = Headquarters.get_notoriety()
	input.map_room = Headquarters.has_facility(Politics.MAP_ROOM)
	input.view = GameState.world_view()
	var expected := PoliticsDawn.run(unsaved, Factions.content, _with_queue(input))
	var report := Factions.run_dawn(2)
	assert_array(Array(report.all_lines())).is_equal(Array(expected.all_lines()))
	assert_array(report.tags).is_equal(expected.tags)
	assert_dict(Factions.to_save_data()).is_equal(FactionsSection.to_data(unsaved, []))


## A vacant post whose figure had been compromised stays politically vulnerable through a save (agent B's
## `was_compromised`), and a figure with no such key reads as false and is written without it.
func test_was_compromised_is_written_only_when_held_and_read_back() -> void:
	var T := PoliticalEffectData.Type
	var plain := Factions.to_save_data()
	assert_bool((plain["figures"][String(Fx.FIGURE)] as Dictionary).has(PoliticsState.KEY_WAS_COMPROMISED)).is_false()
	Factions.apply_effects([_effect(T.COMPROMISE_FIGURE, Politics.DRAVEN, Fx.FIGURE),
			_effect(T.REMOVE_FIGURE, Politics.DRAVEN, Fx.FIGURE)], &"test")
	var data := _json_dict(Factions.to_save_data())
	assert_bool(bool(data["figures"][String(Fx.FIGURE)][PoliticsState.KEY_WAS_COMPROMISED])).is_true()
	GameState.reset()
	Factions.load_save_data(data)
	assert_bool(bool(Factions.state().figures[Fx.FIGURE][PoliticsState.KEY_WAS_COMPROMISED])).is_true()
	data["figures"][String(Fx.FIGURE)][PoliticsState.KEY_WAS_COMPROMISED] = "yes"
	assert_str(Factions.validate_save_data(data)).contains("was_compromised is not true or false")


func test_every_kind_of_damage_is_refused_with_a_reason() -> void:
	_build_world()
	var good := _json_dict(Factions.to_save_data())
	assert_str(Factions.validate_save_data(good)).is_empty()
	var veyr := "families/family_veyr"
	# [path to change ("a/b/c"; a number indexes a list), new value or ERASE, expected words].
	var cases: Array[Array] = [
		["modded", 1, "unknown key 'modded'"],
		["queue", ERASE, "no 'queue'"],
		["families", [], "families is not a dictionary"],
		["families/family_sable", ERASE, "families has no 'family_sable'"],
		["families/family_typo", {}, "families has an unknown key 'family_typo'"],
		[veyr + "/attributes/military", 6, "attribute 'military' is not a whole number from 0 to 5"],
		[veyr + "/attributes/military", 2.5, "attribute 'military' is not a whole number"],
		[veyr + "/attributes/stability", ERASE, "attributes has no 'stability'"],
		[veyr + "/standing", "friendly", "standing is not one of"],
		[veyr + "/head/state", "dead", "the head's state is not one of"],
		[veyr + "/head/generation", -1, "nights_left or generation"],
		[veyr + "/crises/plague", 0, "crises has an unknown key 'plague'"],
		[veyr + "/disruptions/0/amount", 0, "disruptions entry 0: its amount"],
		[veyr + "/disruptions/0/attribute", "charm", "disruptions entry 0: its attribute"],
		[veyr + "/informant", "yes", "informant is not true or false"],
		[veyr + "/last_intel_night", -2, "last_intel_night is not a whole number from -1"],
		[veyr + "/blows", {}, "blows is not a list"],
		["relations/family_draven|family_sable", ERASE, "relations has no 'family_draven|family_sable'"],
		["relations/family_draven|family_sable", "enemies", "is not one of"],
		["figures/kf_test_stranger", 3, "figure 'kf_test_stranger' is not a dictionary"],
		["figures/%s/state" % Fx.FIGURE, "dead", "state is not one of"],
		["figures/%s/replacement" % Fx.FIGURE, "clone", "replacement is not"],
		["figures/%s/taken/military" % Fx.FIGURE, 9, "taken 'military'"],
		["reputation/saint", 1, "reputation has an unknown key 'saint'"],
		["reputation/ghost", -1, "reputation 'ghost' is not a whole number"],
		["civilian_harm", -1, "civilian_harm is not a whole number"],
		["harm_band", "massacre", "harm_band is not one of"],
		["attacks/0/victim", "family_typo", "attacks entry 0: its victim is not a family"],
		["attacks/0/attribution", "fate", "attacks entry 0: its attribution"],
		["attacks/0/framed", "family_typo", "attacks entry 0: its framed family"],
		["attacks/0/night", -1, "attacks entry 0: its night"],
		["attacks/0/hidden", true, "attacks entry 0: unknown key 'hidden'"],
		["event_nights/%s" % Fx.EVENT, -1, "event_nights '%s' is not a whole number" % Fx.EVENT],
		["rumour_nights/rm_test_unknown", "yesterday", "rumour_nights 'rm_test_unknown' is not a whole number"],
		["event_nights", [], "event_nights is not a dictionary"],
		["queue/0/consequence", "", "queue entry 0: its consequence is not a non-empty string"],
		["queue/0/consequence", 7, "queue entry 0: its consequence is not a non-empty string"],
		["queue/0/night", -1, "queue entry 0: its night"],
		["queue/1/source", 5, "queue entry 1: its source is not a string"],
		["queue", {}, "queue is not a list"],
	]
	for row: Array in cases:
		var damaged := _changed(good, row[0], row[1])
		assert_str(Factions.validate_save_data(damaged)).override_failure_message("%s → %s: %s" % [row[0], row[1],
				Factions.validate_save_data(damaged)]).contains(row[2])
	# Checking changes nothing.
	assert_dict(_json_dict(Factions.to_save_data())).is_equal(good)


## Content the greybox will lose: a figure, an event, a rumour and a queued consequence the content and registry
## no longer have. Accepted, loaded through the real load path, each dropped; the rest exactly as saved.
func test_ids_the_content_no_longer_has_are_dropped_and_the_rest_loads() -> void:
	_build_world()
	var good := _json_dict(Factions.to_save_data())
	var stale := good.duplicate(true)
	stale["figures"]["kf_test_retired"] = {"state": "vacant", "nights_left": 2, "replacement": "", "taken": {}}
	stale["event_nights"]["fe_test_retired"] = 1
	stale["rumour_nights"]["rm_test_retired"] = 2
	stale["queue"].insert(1, {"consequence": "csq_test_retired", "source": "test_old", "night": 2})
	assert_str(Factions.validate_save_data(stale)).is_empty()
	assert_int(SaveManager.save_checkpoint(1, Harness.ROOM_A, &"start")).is_equal(OK)
	var written := _h.read_json(_h.slot_path(1))
	written["factions"] = stale
	_h.write_text(_h.slot_path(1), JSON.stringify(written))
	GameState.reset()

	assert_int(await _h.load_and_wait(1)).is_equal(OK)

	assert_str(_json(Factions.to_save_data())).is_equal(_json(good))
	assert_array(Factions.queued().map(func(e: Dictionary) -> StringName: return e["consequence"])) \
			.is_equal([Fx.CSQ_HARM, Fx.CSQ_ATTACK])
	assert_bool(Factions.state().figures.has(&"kf_test_retired")).is_false()
	assert_bool(Factions.state().event_nights.has(Fx.EVENT)).is_true()


func test_a_refused_section_refuses_the_whole_load_and_changes_nothing() -> void:
	_build_world()
	assert_int(SaveManager.save_checkpoint(1, Harness.ROOM_A, &"start")).is_equal(OK)
	var written := _h.read_json(_h.slot_path(1))
	written["factions"]["families"]["family_veyr"]["attributes"]["military"] = 9
	_h.write_text(_h.slot_path(2), JSON.stringify(written))
	GameState.reset()
	GameState.set_flag(&"flag_test_current")
	Factions.debug_set_standing(Politics.DRAVEN, Politics.WATCHFUL)
	var factions := Factions.to_save_data()
	assert_int(SaveManager.get_summary(2).status).is_equal(SaveSlotSummary.Status.DAMAGED)
	assert_int(SaveManager.load_slot(2)).is_equal(ERR_INVALID_DATA)
	assert_bool(GameState.has_flag(&"flag_test_current")).is_true()
	assert_dict(Factions.to_save_data()).is_equal(factions)
	# No factions section at all in a version-6 file: damaged.
	written.erase("factions")
	_h.write_text(_h.slot_path(3), JSON.stringify(written))
	assert_int(SaveManager.load_slot(3)).is_equal(ERR_FILE_CORRUPT)


## The queue as PoliticsDawnInput takes it, from Factions' own queue (oldest first).
func _with_queue(input: PoliticsDawnInput) -> PoliticsDawnInput:
	for entry: Dictionary in Factions.queued():
		var bundle := GameState.find_consequence(entry["consequence"])
		input.queued.append({"source": entry["source"], "effects": bundle.political_effects, "harm": bundle.harm})
	return input


static func _json_dict(value: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(value)) as Dictionary


## A deep copy of `data` with the value at `path` set to `value` (or erased with ERASE).
static func _changed(data: Dictionary, path: String, value: Variant) -> Dictionary:
	var copy := data.duplicate(true)
	var parts := path.split("/")
	var node: Variant = copy
	for i: int in parts.size() - 1:
		node = node[int(parts[i])] if node is Array else node[parts[i]]
	var last := parts[parts.size() - 1]
	if node is Array:
		node[int(last)] = value
	elif typeof(value) == TYPE_STRING and value == ERASE:
		(node as Dictionary).erase(last)
	else:
		node[last] = value
	return copy

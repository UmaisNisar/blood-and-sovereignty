extends GdUnitTestSuite
## M14 §4G (lead's follow-up, F5): a dawn rumour can start a lead. `RumourData.consequence` applies only the first time
## the rumour is ever shown: never again when it shows again, after a load, or when the report is reopened (the screen
## only shows lines). `rm_slice_nameless_boat` starts F4's boat lead (`csq_lead_boat_tip`) at a dawn of night 2 or
## later, and not once that lead is active or done.

const World := preload("res://tests/m14/fixtures/fun_city_world.gd")
const BOAT := &"rm_slice_nameless_boat"
const LEAD := &"quest_lead_nameless_boat"
const TIP := &"csq_lead_boat_tip"

var _w: World = null


func before_test() -> void:
	_w = World.new()
	_w.install()


func after_test() -> void:
	_w.restore()


func test_the_boat_rumour_starts_the_lead_on_night_two() -> void:
	var first := _w.slice_night("partial")  # New Game is night 1: the slice's own dawn is too early
	assert_int(first.night).is_equal(1)
	assert_array(Array(first.politics.rumours)).not_contains([_text()])
	assert_str(String(Quests.status(LEAD))).is_equal(String(QuestStatus.INACTIVE))
	var second := _w.night()  # the dawn of night 2: the first free-play night
	assert_int(second.night).is_equal(2)
	assert_array(Array(second.politics.rumours)).contains([_text()])
	assert_array(second.politics.consequences).contains([TIP])
	assert_str(String(Quests.status(LEAD))).is_equal(String(QuestStatus.ACTIVE))
	# The lead is under way: the rumour isn't told again, and nothing re-applies.
	for i: int in 4:
		var later := _w.night()
		assert_array(Array(later.politics.rumours)).not_contains([_text()])
		assert_array(later.politics.consequences).not_contains([TIP])


func test_not_once_the_lead_started_another_way() -> void:
	_w.slice_night("blackmail")
	_w.apply([TIP])  # e.g. the coal lad told Adrian first
	for i: int in 2:  # the dawns of nights 2 and 3
		var report := _w.night()
		assert_array(Array(report.politics.rumours)).not_contains([_text()])
		assert_array(report.politics.consequences).not_contains([TIP])


## The rule itself, on a rumour that can show again (no condition, a one-dawn cooldown): its consequence comes with
## the first showing only, also after the state goes through a save and a load.
func test_the_consequence_applies_once_also_across_a_load() -> void:
	var content := (load(PoliticsContent.PATH) as PoliticsContent).duplicate() as PoliticsContent
	var rumour := RumourData.new()
	rumour.id = &"rm_test_again"
	rumour.text = "Again."
	rumour.priority = 99
	rumour.cooldown_nights = 1
	rumour.consequence = &"csq_test_once"
	content.rumours = [rumour]
	var state := PoliticsState.start(content)
	var first := PoliticsDawn.run(state, content, _dawn_input(3))
	assert_array(Array(first.rumours)).is_equal(["Again."])
	assert_array(first.consequences).contains([&"csq_test_once"])
	var again := PoliticsDawn.run(state, content, _dawn_input(4))
	assert_array(Array(again.rumours)).is_equal(["Again."])
	assert_array(again.consequences).not_contains([&"csq_test_once"])
	# Through the save section and back (a load): still never again.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(FactionsSection.to_data(state, [])))
	var loaded := FactionsSection.read_state(saved, content)
	var after_load := PoliticsDawn.run(loaded, content, _dawn_input(5))
	assert_array(Array(after_load.rumours)).is_equal(["Again."])
	assert_array(after_load.consequences).not_contains([&"csq_test_once"])
	# A rumour too early for its night isn't shown.
	rumour.min_night = 9
	assert_array(PoliticsDawn.rumours(loaded, content, _dawn_input(6))).is_empty()


## The real game across a save and a load: the lead the rumour started stays started, and no dawn applies it again.
func test_reloading_doesnt_reapply_it() -> void:
	_w.slice_night("partial")
	_w.night()  # the dawn of night 2: the rumour starts the lead
	_w.night()
	var sections: Dictionary = {}
	for key: String in SaveManager.MANAGERS:
		var manager: Node = get_tree().root.get_node(SaveManager.MANAGERS[key])
		sections[key] = JSON.parse_string(JSON.stringify(manager.call(&"to_save_data")))
	assert_bool((sections["factions"]["rumour_nights"] as Dictionary).has(String(BOAT))).is_true()
	GameState.reset()
	for key: String in SaveManager.MANAGERS:
		get_tree().root.get_node(SaveManager.MANAGERS[key]).call(&"load_save_data", sections[key])
	assert_str(String(Quests.status(LEAD))).is_equal(String(QuestStatus.ACTIVE))
	for i: int in 3:
		assert_array(_w.night().politics.consequences).not_contains([TIP])


static func _text() -> String:
	for rumour: RumourData in (load(PoliticsContent.PATH) as PoliticsContent).rumours:
		if rumour.id == BOAT:
			return rumour.text
	return "(no boat rumour)"


static func _dawn_input(night: int) -> PoliticsDawnInput:
	var input := PoliticsDawnInput.new()
	input.night = night
	return input

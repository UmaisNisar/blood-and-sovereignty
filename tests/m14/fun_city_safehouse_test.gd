extends GdUnitTestSuite
## M14 §4G (F5): safehouses and contacts give real value (owner brief OB-2026-11-11 gameplay fun §6), with the real
## autoloads, content and the built quay (world/locations/slice/docks.tscn, after tools/world/build_demo.gd):
## - the seamen's mission is Adrian's once Hanne opens it, and only then: the map reads it, its door opens, and its
##   operation needs it;
## - Bram's count opens "Count Sable's lighters", whose success records intelligence on Sable and the canal flag;
## - after blackmail, paying the quay's debts costs money and warms the quay (the district's next change and line);
## - contacts are as willing as Adrian's choices made them: after a threat at the grate Hanne declines once and Bram
##   offers nothing; Sable's men show themselves only where the method set them looking.

const World := preload("res://tests/m14/fixtures/fun_city_world.gd")
const DOCKS := "res://world/locations/slice/docks.tscn"
const MISSION := &"place_mission"
const LOWTOWN := World.LOWTOWN
const IDA := World.IDA

var _w: World = null


func before_test() -> void:
	_w = World.new()
	_w.install()


func after_test() -> void:
	_w.restore()


func test_the_mission_is_a_safehouse_only_once_hanne_opens_it() -> void:
	_w.slice_night("blackmail")
	assert_array(Headquarters.safehouses()).is_empty()
	assert_bool(Headquarters.is_safehouse(MISSION)).is_false()
	assert_str(Headquarters.safehouse_note(MISSION)).is_empty()
	_w.apply([&"csq_city_contact_hanne_mission"])
	assert_array(Headquarters.safehouses()).is_equal([MISSION])
	assert_bool(Headquarters.is_safehouse(MISSION)).is_true()
	assert_array(Headquarters.safehouse_districts()).is_equal([LOWTOWN])
	assert_str(Headquarters.safehouse_note(MISSION)).contains("go to ground")


## Bram's count needs both contacts (his offer and the mission to leave it at). Ida, steady, gets it done; the dawn
## records intelligence on Sable and the canal flag a lead can build on.
func test_bram_count_opens_an_operation_with_real_results() -> void:
	_w.slice_night("partial")
	_w.recruit_ida()
	assert_bool(_offered(&"op_city_count_lighters")).is_false()
	_w.apply([&"csq_city_contact_bram_counts"])
	assert_bool(_offered(&"op_city_count_lighters")).is_false()
	_w.apply([&"csq_city_contact_hanne_mission"])
	assert_bool(_offered(&"op_city_count_lighters")).is_true()
	# The board says beforehand what each assignee would bring back: the contacts fall one short; Ida succeeds.
	assert_str(String(NightCycle.expectation_with(&"op_city_count_lighters", &""))).is_equal(String(OperationResult.PARTIAL))
	assert_str(String(NightCycle.expectation_with(&"op_city_count_lighters", IDA))).is_equal(String(OperationResult.SUCCESS))
	assert_int(NightCycle.plan(&"op_city_count_lighters")).is_equal(OK)
	assert_int(NightCycle.plan_assignee(IDA)).is_equal(OK)
	assert_str(String(Factions.intel_tier(Politics.SABLE))).is_equal(String(Politics.LIMITED))
	var report := _w.night()
	assert_str(String(report.entries[0]["result"])).is_equal(String(OperationResult.SUCCESS))
	assert_str(String(report.entries[0]["text"])).contains("The trade has moved")
	assert_bool(GameState.has_flag(&"flag_contact_bram_canal")).is_true()
	assert_str(String(Factions.intel_tier(Politics.SABLE))).is_equal(String(Politics.RELIABLE))
	assert_bool(_offered(&"op_city_count_lighters")).is_false()  # done once


## F4's lead outcome opens a board operation: holding the watchman's tag (flag_lead_watch_coin_leverage) lets Adrian's
## people make him talk, which raises Adrian's intelligence on Sable and on Draven (the Garrison Quarter's seal is then
## confirmed on the map through MapKnowledge).
func test_a_lead_outcome_opens_an_operation() -> void:
	_w.slice_night("partial")
	assert_bool(_offered(&"op_city_watchman_talks")).is_false()
	GameState.set_flag(&"flag_lead_watch_coin_leverage")
	assert_bool(_offered(&"op_city_watchman_talks")).is_true()
	assert_str(String(NightCycle.expectation_with(&"op_city_watchman_talks", &""))).is_equal(String(OperationResult.SUCCESS))
	NightCycle.plan(&"op_city_watchman_talks")
	assert_str(String(Factions.intel_tier(Politics.DRAVEN))).is_equal(String(Politics.LIMITED))
	var report := _w.night()
	assert_str(String(report.entries[0]["text"])).contains("pewter tag")
	assert_str(String(Factions.intel_tier(Politics.DRAVEN))).is_equal(String(Politics.RELIABLE))
	assert_str(String(Factions.intel_tier(Politics.SABLE))).is_equal(String(Politics.RELIABLE))


## M14 QA: every slice path has something on the board at the dusk of night 2 (the eliminate path had nothing).
func test_every_path_has_an_opportunity_on_night_two() -> void:
	for method: String in World.METHODS:
		_w.restore()
		_w.install()
		_w.slice_night(method)
		assert_int(GameState.get_night()).is_equal(2)
		var offered: Array = NightCycle.available_operations().map(func(o: OperationData) -> String: return String(o.id))
		assert_array(offered).override_failure_message(method).contains(["op_city_watch_gate"])


## A posted informant can't also take the night's assignment: posting her takes her off the plan.
func test_posting_an_informant_takes_her_off_the_plan() -> void:
	_w.slice_night("partial")
	_w.recruit_ida()
	_w.apply([&"csq_city_contact_bram_counts", &"csq_city_contact_hanne_mission"])
	NightCycle.plan(&"op_city_count_lighters")
	NightCycle.plan_assignee(IDA)
	Roster.assign_informant(IDA, LOWTOWN)
	assert_str(String(NightCycle.planned_assignee())).is_empty()
	assert_int(NightCycle.plan_assignee(IDA)).is_equal(ERR_UNAVAILABLE)


## After blackmail the quay is squeezed and silent; paying its debts costs money and turns it, in the next dawn's town.
func test_paying_the_quays_debts() -> void:
	assert_bool(_offered(&"op_city_settle_debts")).is_false()
	_w.slice_night("blackmail")
	assert_str(Factions.district_note(LOWTOWN)).contains("Nobody here is selling news")
	assert_bool(_offered(&"op_city_settle_debts")).is_true()
	var money := Headquarters.get_money()
	NightCycle.plan(&"op_city_settle_debts")
	var report := _w.night()
	assert_int(report.money_change).is_less(0)
	assert_int(Headquarters.get_money()).is_less(money)
	assert_bool(GameState.has_flag(&"flag_contact_quay_debts_paid")).is_true()
	assert_str(report.town_lines[0]).contains("drawn fish")
	assert_str(Factions.district_note(LOWTOWN)).contains("People nod to you")
	assert_bool(_offered(&"op_city_settle_debts")).is_false()


## The built quay: which contact hooks, safehouse door and family agents are there, by Adrian's choices.
func test_the_quay_shows_contacts_and_agents_by_choice() -> void:
	var docks := (load(DOCKS) as PackedScene).instantiate()
	var nodes: Array[String] = ["HanneFavour", "BramFavour", "MissionRoom", "SableWatchers", "SableAtWatchBox"]
	for name: String in nodes:
		assert_object(docks.find_child(name, true, false)).override_failure_message(name).is_not_null()
	_w.apply(World.BEFORE_THE_FACTOR)
	_w.apply(World.METHODS["eliminate loud"])
	# Before the dawn: none of it yet (contacts wait for the next night; Sable hasn't started looking).
	assert_array(_present(docks, nodes)).is_empty()
	_w.night()
	assert_array(_present(docks, nodes)).is_equal(["HanneFavour", "BramFavour", "SableWatchers"])
	_w.apply([&"csq_city_contact_hanne_mission", &"csq_city_contact_bram_counts"])
	assert_array(_present(docks, nodes)).is_equal(["MissionRoom", "SableWatchers"])
	docks.free()


func test_a_threat_cools_the_contacts() -> void:
	var docks := (load(DOCKS) as PackedScene).instantiate()
	var nodes: Array[String] = ["HanneFavour", "BramFavour", "MissionRoom", "SableWatchers", "SableAtWatchBox"]
	_w.apply(World.BEFORE_THE_FACTOR)
	_w.apply([&"csq_slice_threatened_captives"])
	_w.apply(World.METHODS["frame seen"])
	_w.night()
	# Hanne will say why she won't (and then the hook goes); Bram has nothing to offer; Sable questions the watch box.
	assert_array(_present(docks, nodes)).is_equal(["HanneFavour", "SableAtWatchBox"])
	_w.apply([&"csq_city_contact_hanne_refused"])
	assert_array(_present(docks, nodes)).is_equal(["SableAtWatchBox"])
	assert_array(Headquarters.safehouses()).is_empty()
	docks.free()


func _offered(id: StringName) -> bool:
	return NightCycle.available_operations().any(func(operation: OperationData) -> bool: return operation.id == id)


## The names among `names` whose PresenceCondition's conditions hold now.
func _present(scene: Node, names: Array[String]) -> Array[String]:
	var found: Array[String] = []
	var view := GameState.world_view()
	for name: String in names:
		var node := scene.find_child(name, true, false)
		var presence := node.get_node_or_null(^"PresenceCondition") if node != null else null
		if presence != null and ConditionEvaluator.all_met(presence.get(&"conditions"), view):
			found.append(name)
	return found

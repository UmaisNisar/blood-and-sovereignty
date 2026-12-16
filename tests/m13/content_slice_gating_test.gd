extends GdUnitTestSuite
## D7 (M13 plan H10): in the slice (`flag_slice_active`, set by New Game's opening consequence) no demo operation,
## assignment, M11 demo event or demo rumour is offered or fires; without the flag the demo is unchanged, and none
## of the slice's operations is offered. The slice's events and rumours also outrank every demo one.

const Driver := preload("res://tests/m13/content_slice_driver.gd")
const SLICE_FLAG := &"flag_slice_active"
## The demo board at dusk of night 1 (tests/m9/qa_loop_test.gd: M9's five and M11's six).
const DEMO_BOARD_SIZE := 11

var _content: PoliticsContent = null
var _operations: OperationRegistry = null


func before() -> void:
	_content = load(PoliticsContent.PATH) as PoliticsContent
	_operations = load(OperationRegistry.PATH) as OperationRegistry


func after_test() -> void:
	GameState.reset()


## New Game: dusk of night 1 at the HQ with the slice flag; the board holds the slice's night operation only.
func test_the_slice_board_offers_only_the_slice_operation() -> void:
	var d := Driver.new()
	d.install()
	assert_bool(GameState.has_flag(SLICE_FLAG)).is_true()
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.DUSK))
	assert_int(GameState.get_night()).is_equal(1)
	# M14 (G7): nothing to plan until the letter and Hanne's scene; then the slice's operation only.
	assert_array(d.board()).is_empty()
	assert_bool(await d.read_packet()).override_failure_message(d.error).is_true()
	assert_array(d.board()).is_equal([&"op_slice_warehouse"])
	d.restore()


## The demo at dusk (no slice flag): the eleven demo notes, none of the slice's.
func test_the_demo_board_is_unchanged() -> void:
	GameState.reset()
	GameState.set_night(1)
	assert_bool(GameStart.begin_at_dusk()).is_true()
	var ids: Array[StringName] = []
	for operation: OperationData in NightCycle.available_operations():
		ids.append(operation.id)
	assert_int(ids.size()).is_equal(DEMO_BOARD_SIZE)
	for id: StringName in ids:
		assert_str(String(id)).starts_with("op_demo_")


## Every demo operation, event and rumour carries the gate: met without the flag, failed with it.
func test_every_demo_piece_is_gated_by_the_slice_flag() -> void:
	var demo := WorldView.of([], {}, [])
	var slice := WorldView.of([SLICE_FLAG], {}, [])
	var gated: Array[String] = []
	for operation: OperationData in _operations.operations:
		if String(operation.id).begins_with("op_demo_"):
			_expect_gate(operation.requirements, String(operation.id))
			gated.append(String(operation.id))
		else:
			assert_bool(ConditionEvaluator.all_met(operation.requirements, demo)).override_failure_message(
					"%s is offered in the demo" % operation.id).is_false()
	for event: FamilyEventData in _content.events:
		if String(event.id).begins_with("fe_demo_"):
			_expect_gate(event.conditions, String(event.id))
			gated.append(String(event.id))
	for rumour: RumourData in _content.rumours:
		if String(rumour.id).begins_with("rm_demo_"):
			_expect_gate(rumour.conditions, String(rumour.id))
			gated.append(String(rumour.id))
	# Eleven operations, seven events, eleven rumours.
	assert_int(gated.size()).is_equal(29)
	# The gate alone: true in the demo, false in the slice.
	var gate := _gate(_operations.find(&"op_demo_watch_quay").requirements)
	assert_bool(ConditionEvaluator.is_met(gate, demo)).is_true()
	assert_bool(ConditionEvaluator.is_met(gate, slice)).is_false()


## A political world where demo pieces would fire (notoriety 20 with Sable unaware; Ghost whispered): in the demo
## view they are eligible, exactly as before; in the slice view no demo event or rumour is.
func test_demo_events_and_rumours_fire_in_the_demo_and_never_in_the_slice() -> void:
	var state := PoliticsState.start(_content)
	var ghost := PoliticalEffectData.new()
	ghost.type = PoliticalEffectData.Type.ADD_REPUTATION
	ghost.subject = Politics.GHOST
	ghost.amount = 3
	PoliticalEffectApplier.apply(state, _content, [ghost], 1, null)
	var input := PoliticsDawnInput.new()
	input.night = 1
	input.notoriety = 20
	input.view = WorldView.of([], {}, [])
	assert_array(_ids(FamilyTurn.eligible(state, _content, input, Politics.SABLE))).contains([&"fe_demo_sable_takes_notice"])
	assert_array(_ids(PoliticsDawn.rumours(state, _content, input))).is_equal([&"rm_demo_ghost_whispered"])
	input.view = WorldView.of([SLICE_FLAG], {}, [])
	var events: Array[StringName] = []
	for family: StringName in Politics.FAMILIES + ([&""] as Array[StringName]):
		events.append_array(_ids(FamilyTurn.eligible(state, _content, input, family)))
	for id: StringName in events:
		assert_str(String(id)).starts_with("fe_slice_")
	assert_array(_ids(PoliticsDawn.rumours(state, _content, input))).is_empty()


## Fallback (D7): even ungated, every slice event outranks every demo event, and every slice rumour every demo one.
func test_slice_events_and_rumours_outrank_the_demo() -> void:
	var demo_event := 0
	var demo_rumour := 0
	for event: FamilyEventData in _content.events:
		if String(event.id).begins_with("fe_demo_"):
			demo_event = maxi(demo_event, event.priority)
	for rumour: RumourData in _content.rumours:
		if String(rumour.id).begins_with("rm_demo_"):
			demo_rumour = maxi(demo_rumour, rumour.priority)
	for event: FamilyEventData in _content.events:
		if String(event.id).begins_with("fe_slice_sable_"):
			assert_int(event.priority).override_failure_message(String(event.id)).is_greater(demo_event)
	for rumour: RumourData in _content.rumours:
		if String(rumour.id).begins_with("rm_slice_"):
			assert_int(rumour.priority).override_failure_message(String(rumour.id)).is_greater(demo_rumour)


func _expect_gate(conditions: Array[ConditionData], where: String) -> void:
	assert_object(_gate(conditions)).override_failure_message("%s has no slice gate" % where).is_not_null()


## The "not flag_slice_active" condition in `conditions`, or null.
func _gate(conditions: Array[ConditionData]) -> ConditionData:
	for condition: ConditionData in conditions:
		if condition.type == ConditionData.Type.FLAG_SET and condition.subject == SLICE_FLAG and condition.negate:
			return condition
	return null


static func _ids(list: Array) -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: Resource in list:
		ids.append(entry.get(&"id"))
	return ids

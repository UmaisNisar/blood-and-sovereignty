extends GdUnitTestSuite
## The hint queue (M14 addendum 2, QA B2; waiting counts only while no notice is on screen since addendum 3) and the tracker after the slice (QA B4). The hint card shows one card at a
## time and keeps at most two waiting (the oldest is dropped); a hint that waited too long is dropped, and its
## waiting time runs on through a conversation; the director drops a hint offered in another location, and one whose
## conditions no longer hold when its turn comes, without recording it as seen, so it can come back. Once the slice's
## end flag is held and nothing else is asked, the tracker reads FREE_ROAM instead of hiding. Fake Quests,
## NightCycle and SceneRouter; the real GameState (reset around each test).

const FakeQuests := preload("res://tests/m7/fixtures/ui_fake_quests.gd")
const Fixtures := preload("res://tests/m7/fixtures/ui_quest_fixtures.gd")
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const GATE := &"flag_test_gate"
const END := &"flag_test_slice_end"
const HOLD := &"flag_test_hold"


class FakeRouter:
	extends Node
	signal location_changed(location_id: StringName)


var _layer: CanvasLayer
var _quests: FakeQuests
var _cycle: Fakes.FakeNightCycle
var _router: FakeRouter
var _director: GuidanceDirector
var _tracker: ObjectiveTracker
var _card: GuidanceCard
var _dropped: Array[StringName] = []


func before_test() -> void:
	GameState.reset()
	GameState.set_flag(GATE)
	_dropped.clear()
	_quests = FakeQuests.new()
	_quests.registry = Fixtures.quests()
	_cycle = Fakes.FakeNightCycle.new()
	_cycle.phase = NightPhase.DUSK
	_router = FakeRouter.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_cycle, _router]:
		_layer.add_child(node)
	_tracker = (load("res://ui/hud/objective_tracker.tscn") as PackedScene).instantiate() as ObjectiveTracker
	_card = (load("res://ui/notice/hint_card.tscn") as PackedScene).instantiate() as GuidanceCard
	for node: Node in [_tracker, _card]:
		_layer.add_child(node)
		node.set_process(false)  # time is driven by advance() here
	_card.dropped.connect(func(key: StringName) -> void: _dropped.append(key))
	_director = GuidanceDirector.new()
	_director.gate_flag = GATE
	_director.end_flag = END
	_director.tracker = _tracker
	_director.hint_card = _card
	_director.quests = _quests
	_director.night_cycle = _cycle
	_director.router = _router
	_director.hint_registry = _registry()
	_director.flag_registry = IdRegistry.new()
	_director.loading_check = func() -> bool: return false
	_director.hints_enabled_check = func() -> bool: return true
	_layer.add_child(_director)
	_director.set_process(false)
	await get_tree().process_frame


func after_test() -> void:
	_layer.free()
	_quests.free()
	GameState.reset()


func _hint(id: StringName, event: StringName, condition_flag: StringName = &"") -> HintData:
	var hint := HintData.new()
	hint.id = id
	hint.trigger = HintData.Trigger.EVENT
	hint.event = event
	hint.text = "Hint %s." % id
	if not condition_flag.is_empty():
		var condition := ConditionData.new()
		condition.subject = condition_flag
		hint.conditions = [condition]
	return hint


func _registry() -> HintRegistry:
	var registry := HintRegistry.new()
	# Ordinary hints (M14 addendum 3: fight events' hints are moments, tested in screens_notice_test.gd).
	registry.hints = [_hint(&"hint_t_a", &"item_gained"), _hint(&"hint_t_b", &"document_gained"),
			_hint(&"hint_t_c", &"quest_started"), _hint(&"hint_t_d", &"test_event_d"),
			_hint(&"hint_t_held", &"first_light", HOLD)]
	return registry


func _seen(id: StringName) -> bool:
	return GameState.has_flag(HintData.seen_flag_for(id))


func test_one_card_at_a_time_and_at_most_two_waiting_the_oldest_dropped() -> void:
	for event: StringName in [&"item_gained", &"document_gained", &"quest_started", &"test_event_d"]:
		_director.fire_event(event)
	assert_str(String(_card.get_current_key())).is_equal("hint_t_a")
	assert_array(_card.get_queued_keys()).is_equal([&"hint_t_c", &"hint_t_d"])
	assert_array(_dropped).is_equal([&"hint_t_b"])
	assert_bool(_seen(&"hint_t_b")).is_false()
	_director.fire_event(&"document_gained")  # dropped, never seen: its moment can come back
	assert_array(_card.get_queued_keys()).is_equal([&"hint_t_d", &"hint_t_b"])


func test_an_inspect_notice_holds_the_card_and_its_reading_time_is_not_waiting() -> void:
	# M14 review: the notebook (a long inspect) gives an item, whose hint used to run out under the notice.
	EventBus.inspect_requested.emit(PackedStringArray(["A long page."]))
	_director.fire_event(&"item_gained")
	_card.advance(_card.max_wait_seconds * 3.0)  # a long read
	assert_bool(_card.visible).override_failure_message("the hint showed under the inspect notice").is_false()
	assert_str(String(_card.get_current_key())).is_equal("hint_t_a")
	assert_bool(_seen(&"hint_t_a")).is_false()
	assert_array(_dropped).is_empty()
	EventBus.inspect_closed.emit()
	_card.advance(0.0)
	assert_bool(_card.visible).is_true()
	assert_bool(_seen(&"hint_t_a")).is_true()


func test_the_last_of_two_waiting_hints_outlives_the_two_shown_ahead_of_it() -> void:
	# M14 review: with 5 s cards and an 8 s wait limit, the second waiting hint always expired.
	for event: StringName in [&"item_gained", &"document_gained", &"quest_started"]:
		_director.fire_event(event)
	for i: int in 2:
		_card.advance(0.0)
		_card.advance(_card.show_seconds)
	_card.advance(0.0)
	assert_array(_dropped).is_empty()
	assert_bool(_seen(&"hint_t_c")).override_failure_message("the second waiting hint expired").is_true()


func test_a_hint_that_waited_too_long_is_dropped_and_waiting_runs_on_through_a_conversation() -> void:
	_director.fire_event(&"item_gained")
	_director.fire_event(&"document_gained")
	_card.advance(0.0)
	assert_bool(_seen(&"hint_t_a")).is_true()
	EventBus.dialogue_started.emit(&"char_test")
	_card.advance(_card.max_wait_seconds + 0.5)  # the conversation runs long
	assert_array(_dropped).is_equal([&"hint_t_b"])
	assert_int(_card.get_queued_count()).is_equal(0)
	EventBus.dialogue_ended.emit(&"char_test")
	_card.advance(_card.show_seconds)  # the one already on the card finishes its own time
	assert_str(String(_card.get_current_key())).is_empty()
	assert_bool(_seen(&"hint_t_b")).is_false()
	_director.fire_event(&"document_gained")
	assert_str(String(_card.get_current_key())).is_equal("hint_t_b")


func test_a_hint_from_another_location_is_dropped_on_arrival_even_on_the_card() -> void:
	_router.location_changed.emit(&"loc_test_hq")
	_director.fire_event(&"item_gained")
	_director.fire_event(&"document_gained")
	_router.location_changed.emit(&"loc_test_warehouse")
	assert_str(String(_card.get_current_key())).is_empty()
	assert_bool(_card.is_showing()).is_false()
	assert_array(_dropped).is_equal([&"hint_t_b", &"hint_t_a"])
	assert_bool(_seen(&"hint_t_a")).is_false()
	_director.fire_event(&"item_gained")  # offered again where it now fits
	assert_str(String(_card.get_current_key())).is_equal("hint_t_a")
	_router.location_changed.emit(&"loc_test_warehouse")  # the same place again: it stays
	assert_str(String(_card.get_current_key())).is_equal("hint_t_a")


func test_a_hint_whose_conditions_stopped_holding_is_dropped_when_its_turn_comes() -> void:
	GameState.set_flag(HOLD)
	_director.fire_event(&"item_gained")
	_director.fire_event(&"first_light")
	assert_array(_card.get_queued_keys()).is_equal([&"hint_t_held"])
	GameState.clear_flag(HOLD)
	_card.advance(0.0)
	_card.advance(_card.show_seconds)
	_card.advance(0.0)
	assert_array(_dropped).is_equal([&"hint_t_held"])
	assert_str(String(_card.get_current_key())).is_empty()
	assert_bool(_seen(&"hint_t_held")).is_false()


func test_after_the_slice_ends_the_tracker_offers_free_roam_instead_of_hiding() -> void:
	_director.refresh_tracker()
	assert_str(_tracker.get_line()).is_empty()
	assert_bool(_tracker.is_shown()).is_false()
	GameState.set_flag(END)
	_director.refresh_tracker()
	assert_str(_tracker.get_line()).is_equal(GuidanceDirector.FREE_ROAM)
	assert_bool(_tracker.is_shown()).is_false()  # G9: known (and announced), never drawn over play
	_quests.set_status(Fixtures.Q_SEAL, QuestStatus.ACTIVE)  # anything real to do comes first
	_quests.notify()
	assert_str(_tracker.get_line()).is_equal("Find the letter")

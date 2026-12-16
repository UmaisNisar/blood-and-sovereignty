extends GdUnitTestSuite
## M14 §4G (F4): the authored night events and the world pieces of the leads, in the built quay (the real
## loc_slice_docks scene, the real New Game and consequences).
## - **Gating:** each event belongs to one night (night 2 the cart without lamps, night 3 Sable's collector, night 4 the
##   coal lad), so exactly one shows on each of those nights and none on night 1 or after; resolving it takes its
##   choice away, so it never repeats; F5's settled debts leave nothing to collect.
## - **Choices:** every response of every event plays to its end and leaves its own flag (and, where the choice has
##   one, its political part queued for dawn); asking the coal lad what he saw starts the boat lead.
## - **Leads in the world:** the boat lead's pieces only after the slice's dawn; cutting her loose takes the boat away;
##   the freed dockhands only once the captives are free; every Sable guard keeps Lowtown's wariness.

const Driver := preload("res://tests/m13/content_slice_driver.gd")
const EVENTS := "res://content/dialogue/slice_night_events.dialogue"
const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const ROOTS: Dictionary[int, String] = {2: "EventCartWithoutLamps", 3: "EventDebtCollector", 4: "EventCoalLad"}

var _d: Driver
var _docks: Location = null


func before_test() -> void:
	_d = Driver.new()
	_d.install()


func after_test() -> void:
	_leave()
	_d.restore()


func _enter() -> Location:
	_leave()
	var path: String = (load(REGISTRY_PATH) as LocationRegistry).scene_path(&"loc_slice_docks")
	_docks = (load(path) as PackedScene).instantiate() as Location
	add_child(_docks)
	await get_tree().process_frame
	await get_tree().process_frame
	return _docks


func _leave() -> void:
	if is_instance_valid(_docks):
		remove_child(_docks)
		_docks.free()
	_docks = null


## Whether `node_name` (anywhere in the quay) is shown: its own and its ancestors' presence all allow it.
func _shown(node_name: String) -> bool:
	var node := _docks.find_child(node_name, true, false) as CanvasItem
	assert_object(node).override_failure_message("no %s in the quay" % node_name).is_not_null()
	return node != null and node.is_visible_in_tree()


func _play(title: String, character: StringName, picks: Array[String]) -> void:
	var played: bool = await _d.play(EVENTS, title, character, picks)
	assert_bool(played).override_failure_message("%s: %s" % [title, _d.error]).is_true()


func _queued(id: StringName) -> bool:
	for entry: Dictionary in Factions.queued():
		if StringName(entry["consequence"]) == id:
			return true
	return false


func test_an_event_belongs_to_its_one_night() -> void:
	assert_bool(NightEventPresence.is_tonight(2, 2)).is_true()
	assert_bool(NightEventPresence.is_tonight(2, 3)).is_false()
	assert_bool(NightEventPresence.is_tonight(0, 7)).is_true()


func test_one_event_on_each_of_nights_two_to_four_and_none_on_the_others() -> void:
	for night: int in [1, 2, 3, 4, 5]:
		GameState.set_night(night)
		await _enter()
		var shown: Array[int] = []
		for event_night: int in ROOTS:
			if _shown(ROOTS[event_night]):
				shown.append(event_night)
		assert_array(shown).override_failure_message("night %d shows %s" % [night, shown]) \
				.is_equal([night] if ROOTS.has(night) else [])


func test_a_resolved_event_never_comes_back() -> void:
	GameState.set_night(2)
	await _enter()
	assert_bool(_shown("CartHook")).is_true()
	_d.apply(&"csq_event_cart_read")
	await get_tree().process_frame
	assert_bool(_shown("CartHook")).override_failure_message("the choice is still offered").is_false()
	assert_bool(_shown("EventCartWithoutLamps")).override_failure_message("the cart stays the night").is_true()
	GameState.set_night(3)
	await _enter()
	assert_bool(_shown("EventDebtCollector")).is_true()
	_d.apply(&"csq_event_debt_struck")
	await get_tree().process_frame
	assert_bool(_shown("EventDebtCollector")).override_failure_message("the collector goes").is_false()


func test_settled_debts_leave_nothing_to_collect() -> void:
	GameState.set_night(3)
	GameState.set_flag(&"flag_contact_quay_debts_paid")
	await _enter()
	assert_bool(_shown("EventDebtCollector")).is_false()


func test_the_coal_lad_is_found_only_after_the_warden_asks_and_until_he_is_home() -> void:
	GameState.set_night(4)
	await _enter()
	assert_bool(_shown("WardenHook")).is_true()
	assert_bool(_shown("CoalLadHook")).is_false()
	await _play("warden", &"char_slice_warden", ["I'll look for him"])
	await get_tree().process_frame
	assert_bool(_shown("CoalLadHook")).is_true()
	var note := _docks.find_child("CoalLadHook", true, false).get_node("SensesNote")
	assert_str(String(note.get(&"senses_note"))).contains("heart")
	await _play("coal_lad", &"char_slice_coal_lad", ["What else did they ask"])
	await get_tree().process_frame
	assert_bool(_shown("CoalLadHook")).is_false()
	assert_bool(GameState.has_flag(&"flag_event_lad_home")).is_true()
	assert_str(String(Quests.status(&"quest_lead_nameless_boat"))).override_failure_message("he told of the boat") \
			.is_equal(String(QuestStatus.ACTIVE))


func test_every_event_choice_leaves_its_mark() -> void:
	var cases: Array[Array] = [
		["cart_without_lamps", &"char_adrian", "Read the order", &"flag_event_cart_read", &"csq_event_cart_read"],
		["cart_without_lamps", &"char_adrian", "Pocket the linchpin", &"flag_event_cart_pinned", &"csq_event_cart_pinned"],
		["debt_collector", &"char_slice_collector", "Strike her name", &"flag_event_debt_struck", &""],
		["debt_collector", &"char_slice_collector", "Let me see that book", &"flag_event_debt_read", &"csq_event_debt_read"],
		["coal_lad", &"char_slice_coal_lad", "Come on", &"flag_event_lad_home", &""],
	]
	for entry: Array in cases:
		_d.restore()
		_d.install()
		var picks: Array[String] = [entry[2]]
		await _play(entry[0], entry[1], picks)
		assert_bool(GameState.has_flag(entry[3])).override_failure_message("%s: no %s" % [entry[2], entry[3]]).is_true()
		if entry[4] != &"":
			assert_bool(_queued(entry[4])).override_failure_message("%s: nothing queued" % entry[2]).is_true()
	for title: String in ["cart_without_lamps", "debt_collector", "warden"]:
		_d.restore()
		_d.install()
		var away: Array[String] = ["Not" if title != "cart_without_lamps" else "Leave it"]
		await _play(title, &"char_adrian", away)
		for flag: StringName in [&"flag_event_cart_read", &"flag_event_cart_pinned", &"flag_event_debt_struck",
				&"flag_event_debt_read", &"flag_event_lad_asked"]:
			assert_bool(GameState.has_flag(flag)).override_failure_message("walking away set %s" % flag).is_false()


## Lead's integration note (F5): F5's safehouse door ("Go in", MissionRoom) and Sable's men at the watch box sit near
## this agent's warden and watch-box hooks. Standing a step in front of each (facing it), the Interactor's own rule
## (InteractionTargeting.pick over every usable interactable) must choose that one: none steals another's focus.
func test_neighbouring_hooks_never_steal_each_others_focus() -> void:
	GameState.set_night(4)
	GameState.set_flag(&"flag_slice_dawn_passed")
	GameState.set_flag(&"flag_contact_hanne_mission")
	for id: StringName in [&"csq_event_lad_asked", &"csq_slice_frame_planted", &"csq_slice_frame_seen",
			&"csq_lead_coin_heard", &"csq_lead_coin_proof"]:
		_d.apply(id)
	await _enter()
	var nodes: Array[Node2D] = []
	var points := PackedVector2Array()
	for node: Node in _docks.find_children("*", "", true, false):
		var usable := node as Interactable
		if usable != null and usable.enabled and usable.is_visible_in_tree():
			nodes.append(usable)
			points.append(usable.global_position)
	for name: String in ["WardenHook", "MissionRoom", "CoalLadHook", "LeadWatchDecide", "SableAtWatchBoxHook",
			"WatchBoxHook"]:
		var target := _docks.find_child(name, true, false) as Node2D
		assert_object(target).override_failure_message("no %s in this state" % name).is_not_null()
		if target == null:
			continue
		assert_bool(target.is_visible_in_tree()).override_failure_message("%s is not offered" % name).is_true()
		var chosen: int = InteractionTargeting.pick(target.global_position + Vector2(0, 12), Vector2i.UP, points)
		assert_str(nodes[chosen].name if chosen >= 0 else "nothing").override_failure_message(
				"in front of %s the prompt is for %s" % [name, nodes[chosen].name if chosen >= 0 else "nothing"]) \
				.is_equal(name)


## Lead's decision (M14 §4G): from night 2 Sable replaces each quay guard that went down with a lookout on its beat.
func _lookouts() -> Array[Guard]:
	var found: Array[Guard] = []
	for node: Node in _docks.find_children("QuayLookout*", "", true, false):
		var guard := node as Guard
		if guard != null and not guard.is_absent() and not guard.is_queued_for_deletion():
			found.append(guard)
	return found


func test_a_lookout_stands_only_for_a_downed_guard_and_from_night_two() -> void:
	assert_bool(Guard.replacement_due(&"", 0, false, 0, 1)).is_true()
	assert_bool(Guard.replacement_due(&"flag_x", 2, false, 0, 3)).is_false()
	assert_bool(Guard.replacement_due(&"flag_x", 2, true, 0, 1)).is_false()
	assert_bool(Guard.replacement_due(&"flag_x", 2, true, 0, 2)).is_true()
	assert_bool(Guard.replacement_due(&"flag_x", 2, true, 3, 3)).override_failure_message("down tonight").is_false()
	assert_bool(Guard.replacement_due(&"flag_x", 2, true, 2, 3)).is_true()
	GameState.set_night(2)
	await _enter()
	assert_array(_lookouts()).override_failure_message("lookouts beside living guards").is_empty()
	_d.apply(&"csq_slice_quay_guard_a_fed")
	GameState.set_night(1)
	await _enter()
	assert_array(_lookouts()).override_failure_message("a replacement on the night itself").is_empty()
	GameState.set_night(2)
	await _enter()
	var lookouts := _lookouts()
	assert_int(lookouts.size()).is_equal(1)
	assert_object(lookouts[0].global_position).is_equal(_docks.to_global(Vector2(752, 194)))
	assert_str(String(lookouts[0].absent_when_flag)).is_equal("flag_slice_lookout_a_down")
	_d.apply(&"csq_slice_quay_guard_b_fought")
	_d.apply(&"csq_slice_lookout_a_down")
	await _enter()
	lookouts = _lookouts()
	assert_int(lookouts.size()).override_failure_message("a downed lookout stays down").is_equal(1)
	assert_str(String(lookouts[0].replaces_flag)).is_equal("flag_slice_quay_guard_b_down")


## Review S4: a guard downed tonight is not replaced until the next night (leaving and coming back changes nothing).
func test_a_guard_downed_tonight_is_replaced_only_the_next_night() -> void:
	GameState.set_night(2)
	await _enter()
	var original: Guard = null
	for node: Node in _docks.find_children("QuayGuard*", "", true, false):
		if node is Guard and (node as Guard).absent_when_flag == &"flag_slice_quay_guard_a_down":
			original = node as Guard
	assert_object(original).is_not_null()
	original.call(&"_defeat")
	_d.apply(&"csq_slice_quay_guard_a_fed")
	assert_int(GameState.get_counter(Guard.down_night_counter(&"flag_slice_quay_guard_a_down"))).is_equal(2)
	await _enter()
	assert_array(_lookouts()).override_failure_message("a fresh lookout the same night").is_empty()
	GameState.set_night(3)
	await _enter()
	assert_int(_lookouts().size()).is_equal(1)


## Review S3: a person or thing resolved in its own conversation stays until that conversation closes.
func test_nobody_vanishes_mid_conversation() -> void:
	GameState.set_night(3)
	await _enter()
	assert_bool(_shown("Collector")).is_true()
	EventBus.dialogue_started.emit(&"char_slice_collector")
	_d.apply(&"csq_event_debt_struck")
	await get_tree().process_frame
	assert_bool(_shown("Collector")).override_failure_message("the collector vanished mid-talk").is_true()
	EventBus.dialogue_ended.emit(&"char_slice_collector")
	await get_tree().process_frame
	assert_bool(_shown("Collector")).override_failure_message("he stays after the talk").is_false()
	GameState.set_flag(&"flag_slice_dawn_passed")
	await _enter()
	var boat: CanvasItem = null
	for node: Node in _docks.find_children("MooredBoat*", "", true, false):
		if (node as Node2D).position.is_equal_approx(Vector2(900, 354)):
			boat = node as CanvasItem
	EventBus.dialogue_started.emit(&"char_adrian")
	_d.apply(&"csq_lead_boat_cut")
	await get_tree().process_frame
	assert_bool(boat.is_visible_in_tree()).override_failure_message("the boat vanished mid-line").is_true()
	EventBus.dialogue_ended.emit(&"char_adrian")
	await get_tree().process_frame
	assert_bool(boat.is_visible_in_tree()).is_false()


func test_wariness_reaches_the_lookouts() -> void:
	GameState.set_night(1)
	GuardWariness.record(GuardWariness.LOWTOWN, GuardWariness.Kind.ALARM)
	GuardWariness.record(GuardWariness.LOWTOWN, GuardWariness.Kind.BODY)
	_d.apply(&"csq_slice_quay_guard_a_fought")
	_d.apply(&"csq_slice_quay_guard_b_fought")
	GameState.set_night(2)
	await _enter()
	var lookouts := _lookouts()
	assert_int(lookouts.size()).is_equal(2)
	for lookout: Guard in lookouts:
		assert_int(lookout.get_wariness()).is_equal(GuardWariness.Level.WATCHFUL)


func test_the_leads_pieces_show_when_the_story_allows() -> void:
	await _enter()
	assert_bool(_shown("LeadCart")).is_true()
	assert_bool(_shown("LeadAnchorWindow")).is_true()
	assert_bool(_shown("LeadBoat")).override_failure_message("the boat lead before any dawn").is_false()
	assert_bool(_shown("LeadFreedDockhands")).override_failure_message("before the captives are free").is_false()
	var guards: int = 0
	for node: Node in _docks.find_children("*", "", true, false):
		if node is Guard:
			guards += 1
			assert_str(String((node as Guard).district)).is_equal(String(GuardWariness.LOWTOWN))
	assert_int(guards).is_greater(0)
	_d.apply(&"csq_slice_captives_freed")
	GameState.set_flag(&"flag_slice_dawn_passed")
	await _enter()
	assert_bool(_shown("LeadBoat")).is_true()
	assert_bool(_shown("LeadFreedDockhands")).is_true()
	_d.apply(&"csq_lead_boat_cut")
	await get_tree().process_frame
	assert_bool(_shown("LeadBoat")).is_false()
	var boat: CanvasItem = null
	for node: Node in _docks.find_children("MooredBoat*", "", true, false):
		if (node as Node2D).position.is_equal_approx(Vector2(900, 354)):
			boat = node as CanvasItem
	assert_bool(boat.is_visible_in_tree()).override_failure_message("cut loose, she is still moored").is_false()


## QA S2: F1's investigation marks are placed where the leads need them, the old Senses-only hooks they replace are
## gone, and the warehouse steps show only while their lead is open.
func test_the_investigation_marks_are_placed_and_gated() -> void:
	await _enter()
	var sensed: Dictionary[StringName, StringName] = {}
	var kinds: Array[String] = []
	for node: Node in _docks.find_children("*", "", true, false):
		if node is SensesMark:
			kinds.append((node.get_script() as Script).resource_path.get_file())
			var flag: StringName = (node as SensesMark).sensed_flag
			if not flag.is_empty():
				sensed[flag] = (node as SensesMark).sensed_consequence
	assert_bool(sensed.get(&"flag_lead_grey_cart_chalk", &"") == &"csq_lead_cart_chalk").is_true()
	assert_bool(sensed.get(&"flag_lead_nameless_boat_rings", &"") == &"csq_lead_boat_rings").is_true()
	for kind: String in ["senses_footprints.gd", "senses_suspicious.gd", "senses_disturbance.gd", "senses_threat.gd",
			"senses_detail.gd", "senses_lead.gd"]:
		assert_array(kinds).override_failure_message("no %s on the quay" % kind).contains([kind])
	assert_object(_docks.find_child("LeadCartChalk", true, false)).is_null()
	assert_object(_docks.find_child("LeadBoatRings", true, false)).is_null()
	_leave()
	var path: String = (load(REGISTRY_PATH) as LocationRegistry).scene_path(&"loc_slice_warehouse")
	_docks = (load(path) as PackedScene).instantiate() as Location
	add_child(_docks)
	await get_tree().process_frame
	assert_bool(_shown("LeadCartSlate")).override_failure_message("before the lead").is_false()
	_d.apply(&"csq_lead_cart_looked")
	_d.apply(&"csq_lead_coin_heard")
	await get_tree().process_frame
	assert_bool(_shown("LeadCartSlate")).is_true()
	assert_bool(_shown("LeadPayRoll")).is_true()

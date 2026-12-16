extends GdUnitTestSuite
## M14 §4G (F4): the slice's three investigative leads, played through their real dialogue and consequences (the M13
## content driver: New Game, DialogueSession, GameState, Quests, Factions). Each lead starts from what Adrian hears or
## sees, moves through its steps, and ends in one of its outcomes with its flag and its political parts queued for
## dawn. The decision is never offered before the steps that reveal it (Q-51), the journal lists leads apart from the
## mission with their page in words and no number, and nothing about a lead shows before it starts.

const Driver := preload("res://tests/m13/content_slice_driver.gd")
const LEADS := "res://content/dialogue/slice_leads.dialogue"
const CART := &"quest_lead_grey_cart"
const COIN := &"quest_lead_watch_coin"
const BOAT := &"quest_lead_nameless_boat"
const DIGIT := "[0-9]"

var _d: Driver


func before_test() -> void:
	_d = Driver.new()
	_d.install()


func after_test() -> void:
	_d.restore()


func _play(title: String, picks: Array[String] = [], character: StringName = &"char_adrian") -> void:
	var played: bool = await _d.play(LEADS, title, character, picks)
	assert_bool(played).override_failure_message("%s: %s" % [title, _d.error]).is_true()


func _queued() -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: Dictionary in Factions.queued():
		ids.append(StringName(entry["consequence"]))
	return ids


func _offered(choice: String) -> bool:
	for line: String in _d.transcript:
		if line.begins_with("> ") and line.contains(choice):
			return true
	return "\n".join(_d.transcript).contains(choice)


func test_every_lead_is_a_lead_not_a_mission_and_its_page_is_words() -> void:
	var registry := load(QuestRegistry.PATH) as QuestRegistry
	var digit := RegEx.create_from_string(DIGIT)
	for id: StringName in [CART, COIN, BOAT]:
		var quest := registry.find(id)
		assert_object(quest).override_failure_message("%s not registered" % id).is_not_null()
		assert_bool(quest.is_lead()).is_true()
		assert_bool(quest.main_story).is_false()
		for text: String in [quest.title, quest.lead_heard, quest.lead_why, quest.lead_where]:
			assert_str(text.strip_edges()).override_failure_message("%s has an empty lead text" % id).is_not_empty()
			assert_object(digit.search(text)).override_failure_message("%s: a number in '%s'" % [id, text]).is_null()
		for outcome: StringName in quest.outcomes:
			assert_bool(quest.outcome_words.has(outcome)).override_failure_message("%s: no words for %s" % [id, outcome]) \
					.is_true()
		for objective: ObjectiveData in quest.objectives:
			assert_str(String(objective.map_place)).override_failure_message("%s/%s has no map place" % [id, objective.id]) \
					.starts_with("place_")
			assert_object(digit.search(objective.description)).is_null()


func test_the_grey_cart_starts_on_a_look_and_its_decision_waits_for_the_chalk_and_a_witness() -> void:
	assert_str(String(Quests.status(CART))).is_equal(String(QuestStatus.INACTIVE))
	await _play("cart")
	assert_str(String(Quests.status(CART))).is_equal(String(QuestStatus.ACTIVE))
	assert_bool(Quests.is_objective_done(CART, &"obj_lead_cart_look")).is_true()
	assert_bool(_offered("Draw the axle pin")).override_failure_message("decision before the steps").is_false()
	_d.apply(&"csq_lead_cart_chalk")  # the Senses mark on the cart's axle
	assert_bool(GameState.has_flag(&"flag_lead_grey_cart_chalk")).is_true()
	await _play("freed_dockhands", [], &"char_slice_dockhand")
	assert_bool(Quests.is_objective_done(CART, &"obj_lead_cart_ask")).is_true()
	await _play("cart")
	assert_bool(_offered("Draw the axle pin")).override_failure_message("decision before the warehouse tally").is_false()
	await _play("cart_slate")
	assert_bool(Quests.is_objective_done(CART, &"obj_lead_cart_slate")).is_true()
	await _play("cart", ["Draw the axle pin"])
	assert_str(String(Quests.status(CART))).is_equal(String(QuestStatus.COMPLETED))
	assert_str(String(Quests.outcome(CART))).is_equal("broken")
	assert_bool(GameState.has_flag(&"flag_lead_grey_cart_broken")).is_true()
	assert_array(_queued()).contains([&"csq_lead_cart_broken"])


func test_the_grey_cart_can_be_watched_instead_and_not_yet_records_nothing() -> void:
	_d.apply(&"csq_lead_cart_chalk")
	await _play("freed_dockhands", [], &"char_slice_dockhand")
	await _play("cart_slate")
	await _play("cart", ["Not yet"])
	assert_str(String(Quests.status(CART))).is_equal(String(QuestStatus.ACTIVE))
	assert_str(String(Quests.outcome(CART))).is_empty()
	await _play("cart", ["Leave it be"])
	assert_str(String(Quests.outcome(CART))).is_equal("watched")
	assert_bool(GameState.has_flag(&"flag_lead_grey_cart_watched")).is_true()
	assert_array(_queued()).contains([&"csq_lead_cart_watched"])


func test_the_watchmans_coin_is_heard_proven_and_held_or_passed_on() -> void:
	await _play("anchor_window")
	assert_str(String(Quests.status(COIN))).is_equal(String(QuestStatus.ACTIVE))
	assert_bool(GameState.has_flag(&"flag_lead_watch_coin_heard")).is_true()
	await _play("watch_tags")
	assert_bool(GameState.has_item(&"item_lead_watch_tag")).is_true()
	await _play("watch_decide")
	assert_bool(_offered("Hang it on the box")).override_failure_message("decision before Sable's own books").is_false()
	await _play("pay_roll")
	assert_bool(Quests.is_objective_done(COIN, &"obj_lead_coin_roll")).is_true()
	await _play("watch_decide", ["Hang it on the box"])
	assert_str(String(Quests.outcome(COIN))).is_equal("exposed")
	assert_bool(GameState.has_item(&"item_lead_watch_tag")).override_failure_message("the tag stays on the box") \
			.is_false()
	assert_array(_queued()).contains([&"csq_lead_coin_exposed"])


func test_the_watchmans_proof_found_first_waits_for_what_was_heard() -> void:
	await _play("watch_tags")
	assert_str(String(Quests.status(COIN))).is_equal(String(QuestStatus.ACTIVE))
	await _play("watch_decide")
	assert_bool(_offered("Keep the tag")).override_failure_message("decided without knowing what it means").is_false()
	await _play("anchor_window")
	await _play("pay_roll")
	await _play("watch_decide", ["Keep the tag"])
	assert_str(String(Quests.outcome(COIN))).is_equal("leverage")
	assert_bool(GameState.has_item(&"item_lead_watch_tag")).is_true()
	assert_array(_queued()).contains([&"csq_lead_coin_leverage"])


func test_the_boat_is_disproved_after_a_dawn_through_her_hold_and_the_freed_men() -> void:
	assert_bool(await _d.night_to_the_factor(false)).override_failure_message(_d.error).is_true()
	assert_bool(await _d.meet_factor("blackmail")).override_failure_message(_d.error).is_true()
	_d.dawn()
	assert_bool(GameState.has_flag(&"flag_slice_dawn_passed")).is_true()
	await _play("freed_dockhands", [], &"char_slice_dockhand")
	assert_str(String(Quests.status(BOAT))).override_failure_message("the freed men tell of the boat after the dawn") \
			.is_equal(String(QuestStatus.ACTIVE))
	await _play("boat")
	assert_bool(_offered("Cut her mooring")).is_false()
	_d.apply(&"csq_lead_boat_rings")  # the Senses mark on her hold
	await _play("boat", ["Cut her mooring"])
	assert_str(String(Quests.outcome(BOAT))).is_equal("cut_loose")
	assert_bool(GameState.has_flag(&"flag_lead_nameless_boat_cut")).is_true()
	assert_array(_queued()).contains([&"csq_lead_boat_cut"])


## A person instead of the freed men: Bram's count of the quay's boats (F5's contact flag) confirms she never sails.
func test_brams_count_can_stand_for_the_freed_men() -> void:
	_d.apply(&"csq_slice_dawn_marker")
	GameState.set_flag(&"flag_slice_dawn_passed")
	_d.apply(&"csq_lead_boat_looked")
	_d.apply(&"csq_lead_boat_rings")
	await _play("boat")
	assert_bool(_offered("Leave her")).override_failure_message("decided with no one who knows her").is_false()
	GameState.set_flag(&"flag_contact_bram_counts")
	await _play("boat", ["Leave her"])
	assert_bool(_offered("Bram counts every boat")).is_true()
	assert_str(String(Quests.outcome(BOAT))).is_equal("exposed")
	assert_str(String(Quests.status(BOAT))).is_equal(String(QuestStatus.COMPLETED))


## The dawn rumour's consequence (F5's rm_slice_nameless_boat) starts the boat lead.
func test_the_dawn_rumour_starts_the_boat_lead() -> void:
	_d.apply(&"csq_lead_boat_tip")
	assert_str(String(Quests.status(BOAT))).is_equal(String(QuestStatus.ACTIVE))


func test_the_journal_lists_leads_apart_and_only_once_heard() -> void:
	var registry := load(QuestRegistry.PATH) as QuestRegistry
	assert_array(JournalView.order(registry, Quests)).not_contains([CART, COIN, BOAT])
	await _play("anchor_window")
	var listed := JournalView.order(registry, Quests)
	assert_array(listed).contains([COIN])
	assert_int(listed.find(COIN)).override_failure_message("a lead before the mission") \
			.is_greater(listed.find(Driver.QUEST))
	var lead_first := QuestRegistry.new()
	lead_first.quests = [registry.find(COIN), registry.find(Driver.QUEST)] as Array[QuestData]
	assert_array(JournalView.order(lead_first, Quests)).override_failure_message("missions first, whatever the registry") \
			.is_equal([Driver.QUEST, COIN])
	var ledger := auto_free(VBoxContainer.new()) as VBoxContainer
	JournalView.build_quest_list(ledger, registry, Quests, listed, "")
	assert_array(Array(JournalView.texts(ledger))).contains(["Leads"])
	var page := auto_free(VBoxContainer.new()) as VBoxContainer
	JournalView.build_details(page, registry.find(COIN), Quests, PackedStringArray(), "")
	var text := "\n".join(JournalView.texts(page))
	var quest := registry.find(COIN)
	for part: String in [quest.lead_heard, quest.lead_why, quest.lead_where, "Next:"]:
		assert_str(text).contains(part)
	assert_object(RegEx.create_from_string(DIGIT).search(text)).is_null()
	assert_str(text).override_failure_message("a lead page shows a mission's progress boxes").not_contains("[-]")


## Lead's decision (M14 §4G): an open lead may be the HUD's next step only once no main-story quest is active.
func test_the_main_quest_comes_before_any_lead_while_it_is_active() -> void:
	var registry := load(QuestRegistry.PATH) as QuestRegistry
	var lead_first := QuestRegistry.new()
	lead_first.quests = [registry.find(COIN), registry.find(Driver.QUEST)] as Array[QuestData]
	await _play("anchor_window")
	assert_str(String(GuidanceSteps.active_quest(lead_first, Quests).id)).is_equal(String(Driver.QUEST))
	assert_str(String(GuidanceSteps.active_quest(registry, Quests).id)).is_equal(String(Driver.QUEST))
	assert_bool(await _d.night_to_the_factor(false)).override_failure_message(_d.error).is_true()
	assert_bool(await _d.meet_factor("blackmail")).override_failure_message(_d.error).is_true()
	assert_str(String(Quests.status(Driver.QUEST))).is_equal(String(QuestStatus.COMPLETED))
	assert_str(String(GuidanceSteps.active_quest(lead_first, Quests).id)).override_failure_message(
			"with the mission done, the open lead is the next step").is_equal(String(COIN))


## A stand-in for the journal's map page with a legend row focused (GravenholmMap's accept_word, move_hint).
class FakeMap:
	extends Control

	func accept_word() -> String:
		return "Hide"

	func move_hint(_device: InputGlyphs.Device) -> String:
		return "Move"


## QA S3: the map's filters are found from the journal: while the map has focus, the key line names the legend's own
## "Hide"/"Show" whenever a legend row has focus (as the chart table does).
func test_the_journal_key_line_names_the_legends_word() -> void:
	var host := auto_free(JournalPageHost.new()) as JournalPageHost
	host.set(&"_page", auto_free(FakeMap.new()))
	var line := JournalHint.text(MenuInput.new(), Journal.MAP, host, true, false, null, false)
	assert_str(line).contains("Hide")
	assert_str(line).contains("Back")

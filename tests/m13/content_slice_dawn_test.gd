extends GdUnitTestSuite
## The slice's dawn, played from New Game (M13; docs/quests/quest_slice_factors_books.md field 12, field 14, D7):
## each of the six rows (blackmail; frame clean; frame seen; eliminate quiet; eliminate loud; partial) reached
## through the real conversations (tests/m13/content_slice_driver.gd) gives its own Sable event, attribution line
## and rumour at the slice's dawn; no M11 demo event or rumour shows; the operation's result and the end flag are
## set; and the quest converges with the approach and outcome recorded. The frame seen is traced at the next
## dawn (Q-61: Sable's Intelligence 5 + exposure 3); the partial night offers the two fail-forward assignments.

const Driver := preload("res://tests/m13/content_slice_driver.gd")
const QUEST := &"quest_slice_factors_books"
const FACTOR := &"kf_slice_factor"
const SABLE := Politics.SABLE
const BLAMES_DRAVEN := "House Sable blames House Draven for the attack on it."
const NOBODY := "House Sable does not know who struck it."
const KNOWS_YOU := "House Sable knows you were behind the attack on it."
const TRACED := "House Sable has traced an earlier attack back to you."
## Field 12, one row per path: [event, attribution line ("" for none), rumour ("" for none)].
const ROWS: Dictionary[String, Array] = {
	"blackmail": [&"fe_slice_sable_squeezes_quay", "", &"rm_slice_new_master"],
	"frame clean": [&"fe_slice_sable_strikes_draven", BLAMES_DRAVEN, &"rm_slice_handed_knives"],
	"frame seen": [&"fe_slice_sable_doubts_frame", BLAMES_DRAVEN, &"rm_slice_handed_knives"],
	"eliminate quiet": [&"fe_slice_sable_prices_killer", NOBODY, &"rm_slice_locked_door"],
	"eliminate loud": [&"fe_slice_sable_prices_killer", KNOWS_YOU, &"rm_slice_through_the_guards"],
	"partial": [&"", "", &""],
}

var _d: Driver = null
var _content: PoliticsContent = null


func before() -> void:
	_content = load(PoliticsContent.PATH) as PoliticsContent


func before_test() -> void:
	_d = Driver.new()
	_d.install()


func after_test() -> void:
	_d.restore()


## The six rows differ: no two give the same event, attribution line and rumour.
func test_the_six_rows_are_distinct() -> void:
	var seen: Array[String] = []
	for row: String in ROWS:
		var key := var_to_str(ROWS[row])
		assert_bool(key in seen).override_failure_message("%s repeats another row" % row).is_false()
		seen.append(key)


func test_blackmail() -> void:
	_ok(await _d.night_to_the_factor(false) and await _d.meet_factor("blackmail"))
	_converged(&"sneak", &"blackmail")
	assert_str(String(GameState.get_attitude(&"char_slice_factor"))).is_equal("fearful")
	assert_bool(GameState.has_choice(&"kept_word")).is_true()  # Ida was promised; the book stays with Adrian.
	assert_bool(GameState.has_item(&"item_slice_ledger")).is_true()
	var report := _d.dawn()
	_expect_row("blackmail", report, OperationResult.SUCCESS)
	assert_str(String(Factions.figure_state(FACTOR))).is_equal(String(Politics.FIGURE_COMPROMISED))
	assert_str(String(Factions.intel_tier(SABLE))).is_equal(String(Politics.RELIABLE))


func test_frame_clean() -> void:
	_ok(await _d.night_to_the_factor(false) and await _d.meet_factor("deceive"))
	assert_bool(GameState.has_flag(&"flag_slice_factor_deceived")).is_true()
	assert_str(String(Quests.outcome(QUEST))).is_equal("")
	_ok(await _d.plant_ledger())
	_converged(&"sneak", &"frame")
	assert_bool(GameState.has_item(&"item_slice_ledger")).is_false()
	assert_bool(GameState.has_choice(&"broke_deal")).is_true()  # Ida was promised the book never goes back.
	var draven_military := Factions.attribute(Politics.DRAVEN, Politics.MILITARY)
	var report := _d.dawn()
	_expect_row("frame clean", report, OperationResult.SUCCESS)
	assert_int(Factions.attribute(Politics.DRAVEN, Politics.MILITARY)).is_equal(draven_military - 1)
	# Exposure 0: it is never traced (Sable's Intelligence 5 is short of the threshold alone).
	_d.next_night()
	assert_array(Array(_d.dawn().political_lines)).not_contains([TRACED])


func test_frame_seen() -> void:
	_ok(await _d.night_to_the_factor(true) and await _d.plant_ledger())
	_converged(&"fight", &"frame")
	var report := _d.dawn()
	_expect_row("frame seen", report, OperationResult.SUCCESS)
	assert_str(String(Factions.standing(SABLE))).is_equal(String(Politics.UNAWARE))
	# Q-61: Sable's Intelligence 5 + exposure 3 reaches the threshold: traced at the next dawn.
	_d.next_night()
	assert_array(Array(_d.dawn().political_lines)).contains([TRACED])
	assert_str(String(Factions.standing(SABLE))).is_equal(String(Politics.WATCHFUL))


func test_eliminate_quiet() -> void:
	_ok(await _d.night_to_the_factor(false) and await _d.meet_factor("eliminate"))
	_converged(&"sneak", &"eliminate")
	assert_bool(GameState.has_flag(&"flag_slice_factor_dead")).is_true()
	assert_bool(GameState.has_choice(&"kept_word")).is_true()
	var report := _d.dawn()
	_expect_row("eliminate quiet", report, OperationResult.SUCCESS)
	assert_str(String(Factions.figure_state(FACTOR))).is_equal(String(Politics.FIGURE_VACANT))
	assert_str(String(Factions.reputation_level(Politics.GHOST))).is_equal(String(Politics.WHISPERED))


func test_eliminate_loud() -> void:
	_ok(await _d.night_to_the_factor(true) and await _d.meet_factor("eliminate"))
	_converged(&"fight", &"eliminate")
	var report := _d.dawn()
	_expect_row("eliminate loud", report, OperationResult.SUCCESS)
	assert_str(String(Factions.figure_state(FACTOR))).is_equal(String(Politics.FIGURE_VACANT))
	assert_str(String(Factions.standing(SABLE))).is_equal(String(Politics.WATCHFUL))
	assert_str(String(Factions.reputation_level(Politics.BUTCHER))).is_equal(String(Politics.WHISPERED))


## Leaving the Factor: the captives are free, so the operation is partial; no event, attribution or rumour; Sable's
## hold is empty for two nights. The next dusk offers the operation again and the two assignments (field 14).
func test_partial_and_the_fail_forward_assignments() -> void:
	_ok(await _d.night_to_the_factor(false) and await _d.meet_factor("leave"))
	assert_str(String(Quests.status(QUEST))).is_equal("active")
	var resources := Factions.attribute(SABLE, Politics.RESOURCES)
	var report := _d.dawn()
	_expect_row("partial", report, OperationResult.PARTIAL)
	assert_int(Factions.attribute(SABLE, Politics.RESOURCES)).is_equal(resources - 1)
	assert_array(_d.board()).contains_exactly_in_any_order([&"op_slice_warehouse", &"op_slice_factor_squeeze",
			&"op_slice_factor_removal"])


## Without the ledger the squeeze is not offered; the removal is.
func test_the_squeeze_needs_the_ledger() -> void:
	_ok(await _d.read_packet() and _d.plan_and_leave())
	_d.cross_quay(false)
	_ok(await _d.free_captives())
	_d.dawn()
	assert_array(_d.board()).contains_exactly_in_any_order([&"op_slice_warehouse", &"op_slice_factor_removal"])


## A slice dawn that nothing else marked (nothing planned, nothing done) still passes: the calm fallback event.
func test_a_dawn_with_nothing_planned_still_ends_the_slice() -> void:
	NightCycle.begin_night()
	var report := _d.dawn()
	assert_array(report.entries).is_empty()
	assert_array(Array(report.political_lines)).contains([_content.find_event(&"fe_slice_quiet_morning").report_text])
	assert_bool(GameState.has_flag(&"flag_slice_dawn_passed")).is_true()
	assert_bool(GameState.has_flag(&"flag_slice_work_pending")).is_false()
	_no_demo_lines(report)


# --- Helpers --------------------------------------------------------------------------------------------

func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()


func _converged(approach: StringName, outcome: StringName) -> void:
	assert_str(String(Quests.status(QUEST))).override_failure_message(_d.error).is_equal("completed")
	assert_str(String(Quests.approach(QUEST))).is_equal(String(approach))
	assert_str(String(Quests.outcome(QUEST))).is_equal(String(outcome))
	for objective: StringName in [&"obj_slice_read_intel", &"obj_slice_free_captives", &"obj_slice_find_ledger",
			&"obj_slice_hear_ida", &"obj_slice_deal_with_factor"]:
		assert_bool(Quests.is_objective_done(QUEST, objective)).override_failure_message(String(objective)).is_true()
	assert_bool(GameState.has_item(&"item_slice_casebook_page")).is_true()
	assert_str(String(Roster.get_state(&"recruit_slice_ida"))).is_equal(String(RecruitState.CANDIDATE))


## The dawn shows `row`'s event, attribution line and rumour, and nothing of another row or of the demo.
func _expect_row(row: String, report: DawnReport, result: StringName) -> void:
	var expected: Array = ROWS[row]
	var lines := Array(report.political_lines)
	assert_array(report.entries.map(func(entry: Dictionary) -> String: return "%s %s" % [entry["operation"], entry["result"]])) \
			.is_equal(["op_slice_warehouse %s" % result])
	assert_bool(GameState.has_flag(&"flag_slice_dawn_passed")).is_true()
	# The event: exactly the row's (no other slice or demo family event fired).
	var fired: Array[StringName] = []
	for id: StringName in Factions.state().event_nights:
		if Factions.state().event_nights[id] == report.night:
			fired.append(id)
	var event: StringName = expected[0]
	assert_array(fired).override_failure_message("%s fired %s" % [row, fired]) \
			.is_equal([event] if not event.is_empty() else [])
	if not event.is_empty():
		assert_array(lines).contains([_content.find_event(event).report_text])
	# The attribution line: the row's, and no other about Sable.
	for line: String in [BLAMES_DRAVEN, NOBODY, KNOWS_YOU]:
		assert_bool(line in lines).override_failure_message("%s: '%s' in %s" % [row, line, lines]) \
				.is_equal(line == expected[1])
	# The rumour: the row's, alone.
	var rumour: StringName = expected[2]
	assert_array(Array(_shown_rumours(report))).is_equal([rumour] if not rumour.is_empty() else [])
	_no_demo_lines(report)


## The ids of the rumours this dawn showed.
func _shown_rumours(report: DawnReport) -> Array[StringName]:
	var shown: Array[StringName] = []
	for rumour: RumourData in _content.rumours:
		if rumour.text in report.political_lines:
			shown.append(rumour.id)
	return shown


func _no_demo_lines(report: DawnReport) -> void:
	for event: FamilyEventData in _content.events:
		if String(event.id).begins_with("fe_demo_"):
			assert_bool(event.report_text in report.political_lines).override_failure_message(String(event.id)).is_false()
	for rumour: RumourData in _content.rumours:
		if String(rumour.id).begins_with("rm_demo_"):
			assert_bool(rumour.text in report.political_lines).override_failure_message(String(rumour.id)).is_false()

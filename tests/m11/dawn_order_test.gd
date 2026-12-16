extends GdUnitTestSuite
## TDD §8.3's dawn order with the real autoloads (NightCycle → DawnProcessor → Factions → GameState → Roster;
## M11 plan F4) and the M11 fixtures. A consequence applied at night queues and changes nothing political; at
## dawn the assignment's outcome queues its harm too, then the queue applies (oldest first) before attribution and
## the family turn: the night's Intelligence gain lets Veyr trace an earlier attack, and Draven's lost Military
## sets off its event the same dawn. The harm band's rise reaches the defector's loyalty through GameState and the
## loyalty rule table before the roster's dawn, which therefore warns them. The report carries the political lines
## in PoliticsReport.all_lines() order, the night advances, dusk begins, the autosave runs. A second dawn with
## nothing queued changes nothing political from the first night.

const Fx := preload("res://tests/m11/dawn_fixtures.gd")

var _fx := Fx.new()
var _saves: Array[Array] = []
var _reports: Array[DawnReport] = []


func before_test() -> void:
	_fx.install()
	_saves.clear()
	_reports.clear()
	NightCycle.autosave_call = func(location: StringName, spawn: StringName) -> Error:
		_saves.append([location, spawn, NightCycle.get_phase(), GameState.get_night()])
		return OK
	NightCycle.dawn_reported.connect(_on_dawn_reported)


func after_test() -> void:
	NightCycle.dawn_reported.disconnect(_on_dawn_reported)
	_fx.restore()


func _on_dawn_reported(report: DawnReport) -> void:
	_reports.append(report)


## Dusk of night `night` with the fixture assignment planned, then the night begins (a save in that state,
## loaded the way SaveManager does).
func _night_with_the_assignment(night: int) -> void:
	GameState.set_night(night)
	NightCycle.load_save_data({"phase": "dusk", "clock": {"running": false, "seconds_left": NightCycle.NIGHT_SECONDS},
			"plan": {"operation": "", "assignment": String(Fx.ASSIGNMENT), "assignee": ""}, "records": {}})
	NightCycle.begin_night()
	assert_str(String(NightCycle.get_phase())).is_equal("night")


func test_the_queue_applies_before_attribution_and_the_family_turn_and_harm_reaches_loyalty_first() -> void:
	# An attack on Veyr from an earlier night that its Intelligence (2) can't yet trace (exposure 5).
	GameState.set_night(1)
	GameState.apply_consequence(Fx.CSQ_ATTACK, &"op_test_earlier")
	Factions.run_dawn(1)
	assert_int(Factions.state().attacks.size()).is_equal(1)
	Roster.debug_set_state(Fx.DEFECTOR, RecruitState.RECRUITED)
	assert_str(String(Roster.loyalty_band(Fx.DEFECTOR))).is_equal("steady")

	_night_with_the_assignment(2)
	GameState.apply_consequence(Fx.CSQ_POLITICAL, &"char_test_speaker")
	# At night: the story effect now, the political ones queued, nothing political changed.
	assert_bool(GameState.has_flag(Fx.FLAG_NIGHT)).is_true()
	assert_int(Factions.queued_count()).is_equal(1)
	assert_int(Factions.attribute(Politics.DRAVEN, Politics.MILITARY)).is_equal(2)
	assert_int(Factions.attribute(Politics.VEYR, Politics.INTELLIGENCE)).is_equal(2)
	assert_str(String(Factions.standing(Politics.VEYR))).is_equal("unaware")

	var report := NightCycle.run_dawn(false)

	# 1–2: the assignment succeeded and its harm was queued and applied this same dawn.
	assert_array(report.entries.map(func(e: Dictionary) -> String: return "%s %s" % [e["operation"], e["result"]])) \
			.is_equal(["%s success" % Fx.ASSIGNMENT])
	assert_int(Factions.queued_count()).is_equal(0)
	assert_int(Factions.civilian_harm()).is_equal(9)
	# 2b before 3: Veyr's Intelligence rose to 5 first, so the earlier attack (exposure 5) came to light.
	assert_int(Factions.attribute(Politics.VEYR, Politics.INTELLIGENCE)).is_equal(5)
	assert_str(String(Factions.standing(Politics.VEYR))).is_equal("watchful")
	assert_int(Factions.state().attacks.size()).is_equal(0)
	# 2b before 4: Draven's Military fell to 0 first, so its event fired and its consequence applied.
	assert_int(Factions.attribute(Politics.DRAVEN, Politics.MILITARY)).is_equal(0)
	assert_bool(GameState.has_flag(Fx.FLAG_EVENT)).is_true()
	# 6 before 6b: the band rose, the tag reached loyalty (40 - 10 = 30, wavering) before the roster's dawn,
	# which saw them wavering and warned them.
	assert_bool(GameState.has_choice(Politics.TAG_HARM_ROSE)).is_true()
	assert_int(Roster.get_loyalty(Fx.DEFECTOR)).is_equal(Fx.DEFECTOR_START + Fx.HARM_ROSE_CHANGE)
	assert_bool(bool(Roster.to_save_data()[String(Fx.DEFECTOR)]["warned"])).is_true()
	# The political lines, in all_lines() order: attribution, the event, (recovery), the harm band.
	var lines := Array(report.political_lines)
	var traced := lines.find(Attribution.CAME_TO_LIGHT.replace("{family}", Factions.family_name(Politics.VEYR)))
	var event := lines.find(Fx.EVENT_LINE)
	var harm := lines.find(CivilianHarmRules.RISE_LINES[Politics.HARM_FEARED])
	assert_bool(traced >= 0 and event > traced and harm > event).override_failure_message(str(lines)).is_true()
	# 7: the night advanced, dusk began, the autosave ran at dusk at the HQ, the report went out once.
	assert_int(GameState.get_night()).is_equal(3)
	assert_array(_saves).is_equal([[NightCycle.HQ_LOCATION, NightCycle.HQ_SPAWN, NightPhase.DUSK, 3]])
	assert_array(_reports).is_equal([report])

	# The next dawn has nothing queued: the first night's effects are not applied twice.
	NightCycle.begin_night()
	var next := NightCycle.run_dawn(false)
	assert_int(Factions.civilian_harm()).is_equal(9)
	assert_int(Factions.attribute(Politics.VEYR, Politics.INTELLIGENCE)).is_equal(5)
	assert_bool(Array(next.political_lines).has(Fx.EVENT_LINE)).is_false()


func test_without_anything_political_the_dawn_report_has_no_political_lines() -> void:
	GameState.set_night(1)
	NightCycle.load_save_data({"phase": "dusk", "clock": {"running": false, "seconds_left": NightCycle.NIGHT_SECONDS},
			"plan": {"operation": "", "assignment": "", "assignee": ""}, "records": {}})
	NightCycle.begin_night()
	GameState.apply_consequence(Fx.CSQ_STORY, &"test")
	var report := NightCycle.run_dawn(false)
	assert_array(Array(report.political_lines)).is_empty()
	assert_dict(Factions.state().snapshot()["families"]).is_equal(PoliticsState.start(Fx.content()).snapshot()["families"])

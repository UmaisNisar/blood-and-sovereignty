extends GdUnitTestSuite
## M14 §4G (F5): territory changes at dawn, through the knowledge filter (owner brief OB-2026-11-11 gameplay fun §6).
## Districts change only at a dawn, never mid-night; the dawn report's "The town" explains a change once; a change
## that reads political state needs Adrian's intelligence on that family; what he learned isn't unlearned; the map's
## holder and note come from the chosen change. Real content for the slice, fixture content for the rules.

const World := preload("res://tests/m14/fixtures/fun_city_world.gd")
const LOWTOWN := World.LOWTOWN
const IDA := World.IDA
const SCREEN := "res://ui/hq/dawn_report.tscn"

var _w: World = null
var _city: CityContent = null


func before_test() -> void:
	_city = CityContent.load_default()
	_w = World.new()
	_w.install()


func after_test() -> void:
	Factions.city = _city
	_w.restore()


## Each method's dawn gives Lowtown its own note and one "The town" line; the partial night's is the empty hold.
func test_each_path_changes_lowtown_at_its_dawn() -> void:
	var notes: Array[String] = []
	for method: String in ["blackmail", "frame clean", "frame seen", "eliminate loud", "partial"]:
		_w.restore()
		_w.install()
		_w.apply(World.BEFORE_THE_FACTOR)
		_w.apply(World.METHODS[method])
		# The night's choice is made, but the quay hasn't changed yet: districts change only at a dawn.
		assert_str(Factions.district_note(LOWTOWN)).override_failure_message(method).is_empty()
		var report := _w.night()
		var note := Factions.district_note(LOWTOWN)
		assert_str(note).override_failure_message(method).is_not_empty()
		assert_bool(note in notes).override_failure_message("%s repeats a note" % method).is_false()
		notes.append(note)
		assert_array(Array(report.town_lines)).override_failure_message(method).has_size(1)
		assert_str(String(Factions.district_holder(LOWTOWN))).is_empty()  # nothing in the slice takes the quay
		# The same change isn't reported again at the next dawn.
		assert_array(Array(_w.night().town_lines)).override_failure_message(method).is_empty()
	assert_str(notes[0]).contains("squeezing the quay")
	assert_str(notes[4]).contains("hold stands empty")


## A change that becomes possible during a night waits for the dawn: the debts are paid tonight, the quay turns at dawn.
func test_a_change_waits_for_the_dawn() -> void:
	_w.slice_night("blackmail")
	var squeezed := Factions.district_note(LOWTOWN)
	assert_str(squeezed).contains("squeezing the quay")
	_w.apply([&"csq_city_contact_quay_debts_paid"])
	assert_str(Factions.district_note(LOWTOWN)).is_equal(squeezed)
	var report := _w.night()
	assert_str(Factions.district_note(LOWTOWN)).contains("People nod to you")
	assert_str(report.town_lines[0]).contains("drawn fish")


## M14 QA (S3): a lead's or a night event's outcome gets a line in "The town" at the next dawn, once, and the save
## remembers it was told.
func test_lead_and_event_outcomes_are_told_once_at_dawn() -> void:
	_w.slice_night("partial")
	GameState.set_flag(&"flag_lead_watch_coin_leverage")
	GameState.set_flag(&"flag_event_cart_read")
	var report := _w.night()
	assert_array(Array(report.town_lines)).contains(["Draven's watchman was at his box early this morning, and sober. "
			+ "He looked straight past your door twice."])
	assert_bool(report.town_lines.has(_notice(&"dn_cart_read"))).is_true()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Factions.to_save_data()))
	assert_array(saved["told"]).contains(["dn_coin_leverage", "dn_cart_read"])
	Factions.load_save_data(saved)
	var after := _w.night()
	assert_bool(after.town_lines.has(_notice(&"dn_coin_leverage"))).is_false()
	assert_bool(after.town_lines.has(_notice(&"dn_cart_read"))).is_false()


## Draven's quarter hears of the frame (Adrian read the families' line that dawn) but says nothing in "The town".
func test_a_change_with_no_report_line() -> void:
	_w.slice_night("frame clean")
	assert_str(Factions.district_note(&"dist_garrison")).contains("blame Sable")


## Knowledge: after the Factor's death the quay reads "hunted" until Adrian has reliable intelligence on Sable when its
## new Factor arrives. With limited intelligence the refill goes unseen; once Ida listens, it is seen, and it stays
## seen after she is recalled and the intelligence lapses.
func test_the_new_factor_shows_only_through_intelligence() -> void:
	_w.slice_night("eliminate quiet")
	var hunted := Factions.district_note(LOWTOWN)
	assert_str(hunted).contains("price on its Factor's killer")
	for i: int in 8:
		if Factions.figure_state(&"kf_slice_factor") == Politics.FIGURE_PRESENT:
			break
		_w.night()
	assert_str(String(Factions.figure_state(&"kf_slice_factor"))).is_equal(String(Politics.FIGURE_PRESENT))
	assert_str(String(Factions.intel_tier(World.SABLE))).is_equal(String(Politics.LIMITED))
	assert_str(Factions.district_note(LOWTOWN)).is_equal(hunted)
	_w.recruit_ida()
	_w.apply([&"csq_city_contact_hanne_mission"])  # so she isn't exposed while Sable watches
	Roster.assign_informant(IDA, LOWTOWN)
	_w.night()  # her first report raises the tier; the district is chosen before it, at this dawn
	var report := _w.night()
	assert_str(Factions.district_note(LOWTOWN)).contains("new hand keeps Sable's books")
	assert_str(report.town_lines[0]).contains("new Factor")
	Roster.assign_informant(IDA, &"")
	for i: int in Politics.INTEL_RECENT_NIGHTS + 1:
		_w.night()
	assert_str(String(Factions.intel_tier(World.SABLE))).is_equal(String(Politics.LIMITED))
	assert_str(Factions.district_note(LOWTOWN)).contains("new hand keeps Sable's books")


## The rules on fixture content: the highest eligible priority, a kept change outranked only by a higher one, a holder
## for the map, and the lines only for changes that are new.
func test_the_rules_on_fixture_content() -> void:
	var city := CityContent.new()
	city.districts = [_change(&"dc_a", 10, &"flag_contact_hanne_mission", &""),
			_change(&"dc_b", 20, &"flag_contact_bram_counts", Politics.DRAVEN),
			_change(&"dc_c", 15, &"flag_contact_ida_canal", &"")]
	Factions.city = city
	var view := GameState.world_view()
	assert_int(CityRules.choose(city, view, null).size()).is_equal(0)
	GameState.set_flag(&"flag_contact_hanne_mission")
	var first := CityRules.choose(city, GameState.world_view(), null)
	assert_str(_id(first)).is_equal("dc_a")
	GameState.set_flag(&"flag_contact_bram_counts")
	GameState.set_flag(&"flag_contact_ida_canal")
	var second := CityRules.choose(city, GameState.world_view(), null, first)
	assert_str(_id(second)).is_equal("dc_b")
	assert_array(Array(CityRules.town_lines(city, first, second))).is_equal(["line dc_b"])
	assert_array(Array(CityRules.town_lines(city, second, second))).is_empty()
	GameState.clear_flag(&"flag_contact_bram_counts")
	# dc_b no longer holds, but it is kept: dc_c (15) doesn't outrank it.
	assert_str(_id(CityRules.choose(city, GameState.world_view(), null, second))).is_equal("dc_b")
	# Through Factions: chosen at a dawn, read by the map.
	GameState.set_flag(&"flag_contact_bram_counts")
	assert_str(String(Factions.district_holder(LOWTOWN))).is_empty()
	Factions.run_dawn(GameState.get_night())
	assert_str(String(Factions.district_holder(LOWTOWN))).is_equal(String(Politics.DRAVEN))
	assert_str(Factions.district_note(LOWTOWN)).is_equal("note dc_b")


## A political condition without a state never holds (never unlocks by accident).
func test_a_political_condition_needs_a_state() -> void:
	var standing := PoliticalConditionData.new()
	standing.type = PoliticalConditionData.Type.STANDING_IN
	standing.family = Politics.SABLE
	standing.values = [Politics.UNAWARE]
	assert_bool(CityRules.holds([], [standing], GameState.world_view(), null)).is_false()
	assert_bool(CityRules.holds([], [standing], GameState.world_view(), Factions.state())).is_true()


## The dawn screen: "The town" after the families, "Your informants" after the rumours, an informant's warning under
## "Important".
func test_the_dawn_screen_shows_the_town_and_the_informants() -> void:
	var report := DawnReport.new()
	report.night = 3
	var politics := PoliticsReport.new()
	politics.event_lines = PackedStringArray(["Sable squeezes the quay."])
	politics.rumours = PackedStringArray(["They say the Factor answers to someone new."])
	report.politics = politics
	report.town_lines = PackedStringArray(["The lightermen are paying Sable's debts."])
	report.informant_lines = PackedStringArray(["Ida: \"Noted, and nothing more.\""])
	report.informant_warnings = PackedStringArray(["Ida sends word: recall her."])
	var layer := CanvasLayer.new()
	get_tree().root.add_child(layer)
	var screen := (load(SCREEN) as PackedScene).instantiate() as DawnReportScreen
	layer.add_child(screen)
	screen.show_report(report)
	assert_array(Array(screen.get_headings())).is_equal(["Important", "Tonight's operations", "The families",
			"The town", "Rumours", "Your informants", "The HQ", "Next"])
	assert_array(Array(screen.get_section("Important"))).contains(["Ida sends word: recall her."])
	assert_array(Array(screen.get_section("The town"))).is_equal(["The lightermen are paying Sable's debts."])
	assert_array(Array(screen.get_section("Your informants"))).is_equal(["Ida: \"Noted, and nothing more.\""])
	layer.free()


static func _notice(id: StringName) -> String:
	for notice: DawnNoticeData in CityContent.load_default().notices:
		if notice.id == id:
			return notice.text
	return "(no notice %s)" % id


static func _id(chosen: Dictionary[StringName, StringName]) -> String:
	return "%d:%s" % [chosen.size(), chosen.get(LOWTOWN, &"")] if chosen.size() != 1 else String(chosen.get(LOWTOWN, &""))


static func _change(id: StringName, priority: int, flag: StringName, holder: StringName) -> DistrictChangeData:
	var change := DistrictChangeData.new()
	change.id = id
	change.district = LOWTOWN
	change.priority = priority
	var condition := ConditionData.new()
	condition.subject = flag
	change.conditions = [condition]
	change.holder = holder
	change.note = "note %s" % id
	change.report_text = "line %s" % id
	return change

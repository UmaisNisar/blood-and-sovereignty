extends GdUnitTestSuite
## M14 §4G (F5): informant assignments over nights, with the real autoloads and content (owner brief OB-2026-11-11
## gameplay fun §6). Ida (recruited after the slice's night) is posted to listen on the Lowtown quay: a standing
## assignment that reports at every dawn, raises Adrian's intelligence on Sable, opens a lead flag, is warned before
## any exposure, is sheltered by the seamen's mission, and is never hurt. Every line the player reads is words.

const World := preload("res://tests/m14/fixtures/fun_city_world.gd")
const IDA := World.IDA
const LOWTOWN := World.LOWTOWN
const SABLE := World.SABLE

var _w: World = null


func before_test() -> void:
	_w = World.new()
	_w.install()


func after_test() -> void:
	_w.restore()


func test_why_not_in_words() -> void:
	_w.apply(World.BEFORE_THE_FACTOR)
	# A candidate hasn't joined; an unknown id isn't a recruit; nobody goes where Adrian has never been.
	assert_str(Roster.informant_problem(IDA, LOWTOWN)).is_equal(InformantRules.NOT_JOINED)
	assert_str(Roster.informant_problem(&"recruit_nobody", LOWTOWN)).is_equal(InformantRules.NOT_A_RECRUIT)
	_w.recruit_ida()
	assert_str(Roster.informant_problem(IDA, LOWTOWN)).contains("doesn't know the quay")
	assert_array(Roster.informant_posts()).is_empty()
	GameState.set_flag(&"flag_visited_loc_slice_docks")
	assert_array(Roster.informant_posts()).is_equal([LOWTOWN])
	assert_str(Roster.informant_problem(IDA, LOWTOWN)).is_empty()
	assert_str(Roster.informant_problem(IDA, &"dist_heights")).is_equal(InformantRules.NO_POST)
	assert_int(Roster.assign_informant(IDA, &"dist_heights")).is_equal(ERR_UNAVAILABLE)
	# Before posting, the risk is said in words, in her own terms.
	assert_str(Roster.informant_risk(IDA, LOWTOWN)).contains("Sable knows her face")
	assert_str(Roster.informant_purpose(LOWTOWN)).contains("Sable's trade")


## Blackmail: the quiet path. Ida reports at every dawn, never the same once-only line twice, Sable's intelligence is
## reliable while she listens, and her second report opens the canal lead's flag.
func test_reports_over_nights_on_the_blackmail_path() -> void:
	_w.slice_night("blackmail")
	_w.recruit_ida()
	assert_int(Roster.assign_informant(IDA, LOWTOWN)).is_equal(OK)
	assert_str(String(Roster.informant_district(IDA))).is_equal(String(LOWTOWN))
	assert_str(Roster.informant_status(IDA)).contains("first word comes at dawn")
	# A standing assignment of her own: she isn't offered for the board's assignment while she listens.
	assert_bool(Roster.assignable().any(func(r: RecruitData) -> bool: return r.id == IDA)).is_false()
	# M14 QA: each report points at something Adrian can do (a contact, an operation, a lead, a warning).
	var first := _w.night()
	assert_array(Array(first.informant_lines)).has_size(1)
	assert_str(first.informant_lines[0]).contains("Bram Toller counts every load")  # a contact
	assert_array(Array(first.informant_warnings)).is_empty()
	assert_str(Roster.informant_status(IDA)).contains("brings word at every dawn")
	var second := _w.night()
	assert_str(second.informant_lines[0]).contains("Pay off their small debts")  # the board's operation
	assert_bool(GameState.has_flag(&"flag_contact_ida_canal")).is_false()
	var third := _w.night()
	assert_str(third.informant_lines[0]).contains("Look at her")  # a lead: the boat
	assert_bool(GameState.has_flag(&"flag_contact_ida_canal")).is_true()
	assert_str(String(Quests.status(&"quest_lead_nameless_boat"))).is_equal(String(QuestStatus.ACTIVE))
	assert_str(_w.night().informant_lines[0]).contains("Look through the window")  # a lead: the watchman
	assert_str(_w.night().informant_lines[0]).contains("chalks its trips")  # a lead: the grey cart
	var quiet := _w.night()
	assert_str(quiet.informant_lines[0]).contains("Give me something to listen for")
	assert_str(_w.night().informant_lines[0]).is_equal(quiet.informant_lines[0])  # only the fallback repeats
	assert_str(String(Factions.intel_tier(SABLE))).is_not_equal(String(Politics.LIMITED))
	assert_str(String(Roster.get_state(IDA))).is_equal(String(RecruitState.RECRUITED))


## Without the blackmail's informant in Sable (the Factor), Sable's intelligence comes from Ida alone: reliable from her
## first dawn, and back to limited a few nights after she is recalled.
func test_intelligence_follows_the_informant() -> void:
	_w.slice_night("partial")
	_w.recruit_ida()
	assert_str(String(Factions.intel_tier(SABLE))).is_equal(String(Politics.LIMITED))
	Roster.assign_informant(IDA, LOWTOWN)
	assert_str(String(Factions.intel_tier(SABLE))).is_equal(String(Politics.LIMITED))  # nothing until a dawn
	_w.night()
	assert_str(String(Factions.intel_tier(SABLE))).is_equal(String(Politics.RELIABLE))
	assert_int(Roster.assign_informant(IDA, &"")).is_equal(OK)
	assert_str(String(Roster.informant_district(IDA))).is_equal("")
	assert_str(Roster.informant_status(IDA)).is_empty()
	for i: int in Politics.INTEL_RECENT_NIGHTS:
		_w.night()
	assert_str(String(Factions.intel_tier(SABLE))).is_equal(String(Politics.LIMITED))


## Eliminate, loud: Sable knows who struck it. The risk is said before posting; the first dawn warns (Important), and
## she is still listening; the next dawn she is exposed, comes home unhurt, and the quay is closed to her for a while.
func test_warned_then_exposed_and_home_unhurt() -> void:
	_w.slice_night("eliminate loud")
	_w.recruit_ida()
	var loyalty := Roster.get_loyalty(IDA)
	assert_str(Roster.informant_risk(IDA, LOWTOWN)).contains("price on its Factor's killer")
	Roster.assign_informant(IDA, LOWTOWN)
	var warned := _w.night()
	assert_array(Array(warned.informant_warnings)).has_size(1)
	assert_str(warned.informant_warnings[0]).contains("Recall Ida")
	assert_array(Array(warned.informant_lines)).has_size(1)  # she still reports that dawn
	assert_str(String(Roster.informant_district(IDA))).is_equal(String(LOWTOWN))
	assert_str(Roster.informant_status(IDA)).contains("will be seen")
	var exposed := _w.night()
	assert_array(Array(exposed.informant_warnings)).has_size(1)
	assert_str(exposed.informant_warnings[0]).contains("came home unhurt")
	assert_array(Array(exposed.informant_lines)).is_empty()
	assert_str(String(Roster.informant_district(IDA))).is_equal("")
	assert_str(Roster.informant_status(IDA)).contains("was seen on the Lowtown quay")
	assert_str(Roster.informant_problem(IDA, LOWTOWN)).contains("give it a few nights")
	# Never harm (Q-16): still recruited, loyalty untouched, nothing recorded against her.
	assert_str(String(Roster.get_state(IDA))).is_equal(String(RecruitState.RECRUITED))
	assert_int(Roster.get_loyalty(IDA)).is_equal(loyalty)
	# She is free for the board again, and after a few nights the quay opens to her again.
	assert_bool(Roster.assignable().any(func(r: RecruitData) -> bool: return r.id == IDA)).is_true()
	for i: int in InformantRules.EXPOSED_NIGHTS - 1:
		_w.night()
	assert_str(Roster.informant_problem(IDA, LOWTOWN)).is_empty()


## Recalled after the warning: nothing happens to her at the next dawn.
func test_recalled_after_the_warning_is_never_exposed() -> void:
	_w.slice_night("eliminate quiet")
	_w.recruit_ida()
	_w.night()  # the quiet killing is traced at this dawn: Sable watchful from now on
	Roster.assign_informant(IDA, LOWTOWN)
	assert_array(Array(_w.night().informant_warnings)).has_size(1)
	Roster.assign_informant(IDA, &"")
	var after := _w.night()
	assert_array(Array(after.informant_warnings)).is_empty()
	assert_array(Array(after.informant_lines)).is_empty()
	assert_str(Roster.informant_problem(IDA, LOWTOWN)).is_empty()


## Review S3: the warning belongs to the danger in the district, not to the posting. Recalled and re-posted at the same
## dusk, she is refused, in words; she lies low for a dawn; sent back after it, she is warned again, then exposed.
func test_recall_and_repost_cant_reset_the_warning() -> void:
	_w.slice_night("eliminate loud")
	_w.recruit_ida()
	Roster.assign_informant(IDA, LOWTOWN)
	assert_array(Array(_w.night().informant_warnings)).has_size(1)
	assert_int(Roster.assign_informant(IDA, &"")).is_equal(OK)
	assert_int(Roster.assign_informant(IDA, LOWTOWN)).is_equal(ERR_UNAVAILABLE)
	assert_str(Roster.informant_problem(IDA, LOWTOWN)).contains("warned off the Lowtown quay")
	assert_str(Roster.informant_status(IDA)).contains("lying low")
	var away := _w.night()
	assert_array(Array(away.informant_lines)).is_empty()
	assert_array(Array(away.informant_warnings)).is_empty()
	assert_str(Roster.informant_problem(IDA, LOWTOWN)).is_empty()
	Roster.assign_informant(IDA, LOWTOWN)
	var back := _w.night()
	assert_str(back.informant_warnings[0]).contains("Recall Ida")
	assert_str(String(Roster.informant_district(IDA))).is_equal(String(LOWTOWN))
	var exposed := _w.night()
	assert_str(exposed.informant_warnings[0]).contains("came home unhurt")
	assert_str(String(Roster.informant_district(IDA))).is_empty()


## The safehouse's shelter: with the seamen's mission Adrian's, the same danger never exposes her. She is told about
## once, keeps reporting, and the dossier says where she sleeps.
func test_the_mission_shelters_an_informant() -> void:
	_w.slice_night("eliminate loud")
	_w.recruit_ida()
	_w.apply([&"csq_city_contact_hanne_mission"])
	assert_bool(Headquarters.is_safehouse(&"place_mission")).is_true()
	Roster.assign_informant(IDA, LOWTOWN)
	var first := _w.night()
	assert_array(Array(first.informant_warnings)).is_empty()
	assert_str(first.informant_lines[0]).contains("back room at the seamen's mission")
	assert_array(Array(first.informant_lines)).has_size(2)  # the shelter line, then her report
	for i: int in 3:
		var later := _w.night()
		assert_array(Array(later.informant_warnings)).is_empty()
		assert_array(Array(later.informant_lines)).has_size(1)
	assert_str(String(Roster.informant_district(IDA))).is_equal(String(LOWTOWN))
	assert_str(Roster.informant_status(IDA)).contains("from the mission's back room")


## Only someone who has joined listens: a recruit who leaves is recalled at once.
func test_someone_lost_stops_listening() -> void:
	_w.slice_night("blackmail")
	_w.recruit_ida()
	Roster.assign_informant(IDA, LOWTOWN)
	Roster.debug_set_state(IDA, RecruitState.LOST)
	assert_str(String(Roster.informant_district(IDA))).is_equal("")
	assert_array(Array(_w.night().informant_lines)).is_empty()


## Every informant line the content can give is words: no digit (Q-51), no unfilled {who}.
func test_the_report_texts_are_words() -> void:
	var city := CityContent.load_default()
	var digit := RegEx.create_from_string("[0-9]")
	for report: InformantReportData in city.reports:
		var text := InformantRules.fill(report.text, "Ida", city.find_post(report.district))
		assert_object(digit.search(text)).override_failure_message(text).is_null()
		assert_str(text).not_contains("{")

extends GdUnitTestSuite
## M14 §4G (F5): the city content lint (content/factions/city_content.tres, the csq_city_* bundles, the op_city_*
## operations). The rules it keeps:
## - **Knowledge (Q-51):** a district change that reads political state also needs reliable or better intelligence on
##   that family (INTEL_TIER_IN), so the map and the report never say more than Adrian knows; an informant's report or
##   danger reads only its post's family (the informant is there).
## - **Story only:** a report's consequence has no political effect and no harm (political state changes at dawn
##   through the informant's own RECORD_INTEL).
## - **The slice only:** every post, change, safehouse and operation needs `flag_slice_active` (the demo never sees it).
## - **Words:** no digit in any text, and no placeholder but {who} and {place}.
## - **Ids and places:** `ir_`/`dc_` ids unique; districts and places are on the map; holders are families.
## The planted-problem test shows each rule can fail.

const MAP := "res://content/world/gravenholm_map.tres"
const PLAYER_TEXT_FIELDS: Array[StringName] = [&"place_name", &"purpose", &"closed_text", &"unsuited_text",
		&"risk_text", &"listening_text", &"reporting_text", &"exposed_status", &"cooldown_text"]
const DANGER_TEXT_FIELDS: Array[StringName] = [&"risk_text", &"warning_text", &"warned_status", &"exposure_text",
		&"shelter_text", &"sheltered_status"]
const CITY_FLAGS: Array[StringName] = [&"flag_contact_hanne_mission", &"flag_contact_hanne_refused",
		&"flag_contact_bram_counts", &"flag_contact_bram_canal", &"flag_contact_ida_canal",
		&"flag_contact_quay_debts_paid"]
const OPERATIONS: Array[StringName] = [&"op_city_count_lighters", &"op_city_settle_debts", &"op_city_watchman_talks",
		&"op_city_watch_gate"]


func test_the_real_content_passes() -> void:
	var problems := check(CityContent.load_default())
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func test_the_operations_are_slice_only_and_in_words() -> void:
	var registry := load(OperationRegistry.PATH) as OperationRegistry
	var digit := RegEx.create_from_string("[0-9]")
	for id: StringName in OPERATIONS:
		var operation := registry.find(id)
		assert_object(operation).override_failure_message(String(id)).is_not_null()
		assert_bool(_needs_slice(operation.requirements)).override_failure_message(String(id)).is_true()
		var texts: Array[String] = [operation.title, operation.briefing]
		for outcome: OutcomeData in operation.outcomes:
			texts.append(outcome.report_text)
		for text: String in texts:
			assert_object(digit.search(text)).override_failure_message(text).is_null()


## The lead registers these (content/story/flag_registry.tres is not F5's file): until then the dialogue, quest and
## operation lints also report them.
func test_the_city_flags_are_registered() -> void:
	var registry := load(IdRegistry.FLAGS_PATH) as IdRegistry
	var missing: Array[StringName] = []
	for flag: StringName in CITY_FLAGS:
		if not registry.ids.has(flag):
			missing.append(flag)
	assert_array(missing).override_failure_message("not in the flag registry: %s" % [missing]).is_empty()


func test_the_lint_reports_every_planted_problem() -> void:
	var city := CityContent.new()
	var post := InformantPostData.new()
	post.district = &"dist_nowhere"
	post.family = &"family_nobody"
	post.purpose = "Listen for 3 nights."
	var danger := InformantDangerData.new()
	danger.political_conditions = [_standing(Politics.DRAVEN)]
	post.dangers = [danger]
	var report := InformantReportData.new()
	report.id = &"x_report"
	report.district = &"dist_heights"
	report.text = "{whom} says nothing."
	report.consequence = &"csq_slice_blackmail"
	var twin := InformantReportData.new()
	twin.id = &"x_report"
	twin.district = &"dist_nowhere"
	twin.text = "Quiet."
	var change := DistrictChangeData.new()
	change.id = &"dc_nosy"
	change.district = &"dist_lowtown"
	change.holder = &"family_nobody"
	change.political_conditions = [_standing(Politics.SABLE)]
	var safehouse := SafehouseData.new()
	safehouse.place = &"place_nowhere"
	city.posts = [post]
	city.reports = [report, twin]
	city.districts = [change]
	city.safehouses = [safehouse]
	var text := "\n".join(check(city))
	for expected: String in [
		"post dist_nowhere: not a district on the map",
		"post dist_nowhere: family 'family_nobody' is not a family",
		"post dist_nowhere: open_conditions don't need flag_slice_active",
		"post dist_nowhere: purpose has a digit",
		"post dist_nowhere: place_name is empty",
		"post dist_nowhere danger 0: reads family_draven, not its post's family",
		"report x_report: id must start with ir_",
		"report x_report: is listed more than once",
		"report x_report: no post for dist_heights",
		"report x_report: text has a placeholder other than {who} and {place}",
		"report x_report: consequence csq_slice_blackmail is not story-only",
		"change dc_nosy: holder 'family_nobody' is not a family",
		"change dc_nosy: reads family_sable without needing reliable intelligence on it",
		"change dc_nosy: note is empty",
		"change dc_nosy: conditions don't need flag_slice_active",
		"safehouse place_nowhere: not a place on the map",
		"safehouse place_nowhere: conditions don't need flag_slice_active",
	]:
		assert_str(text).override_failure_message("missing: %s\n--- got:\n%s" % [expected, text]).contains(expected)


# --- The lint -----------------------------------------------------------------------------------------------

static func check(city: CityContent) -> PackedStringArray:
	var problems := PackedStringArray()
	if city == null:
		problems.append("no city content at %s" % CityContent.PATH)
		return problems
	var map := load(MAP) as MapData
	var consequences := load(ConsequenceRegistry.PATH) as ConsequenceRegistry
	var recruits := load(RecruitRegistry.PATH) as RecruitRegistry
	var politics := load(PoliticsContent.PATH) as PoliticsContent
	for post: InformantPostData in city.posts:
		var where := "post %s" % post.district
		if map.find_district(post.district) == null:
			problems.append("%s: not a district on the map" % where)
		if not Politics.FAMILIES.has(post.family):
			problems.append("%s: family '%s' is not a family" % [where, post.family])
		if not _needs_slice(post.open_conditions):
			problems.append("%s: open_conditions don't need flag_slice_active" % where)
		for field: StringName in PLAYER_TEXT_FIELDS:
			_text(problems, where, String(field), String(post.get(field)), field != &"unsuited_text")
		for i: int in post.dangers.size():
			var danger := post.dangers[i]
			for field: StringName in DANGER_TEXT_FIELDS:
				_text(problems, "%s danger %d" % [where, i], String(field), String(danger.get(field)), false)
			for family: StringName in _families(danger.political_conditions, politics):
				if family != post.family:
					problems.append("%s danger %d: reads %s, not its post's family" % [where, i, family])
	var seen: Array[StringName] = []
	for report: InformantReportData in city.reports:
		var where := "report %s" % report.id
		if not String(report.id).begins_with("ir_"):
			problems.append("%s: id must start with ir_" % where)
		if report.id in seen:
			problems.append("%s: is listed more than once" % where)
		seen.append(report.id)
		var post := city.find_post(report.district)
		if post == null:
			problems.append("%s: no post for %s" % [where, report.district])
		if not report.recruit.is_empty() and not recruits.has(report.recruit):
			problems.append("%s: recruit %s is not in the registry" % [where, report.recruit])
		_text(problems, where, "text", report.text, true)
		if not report.consequence.is_empty():
			var bundle := consequences.find(report.consequence)
			if bundle == null:
				problems.append("%s: consequence %s is not registered" % [where, report.consequence])
			elif not bundle.political_effects.is_empty() or not bundle.harm.is_empty():
				problems.append("%s: consequence %s is not story-only" % [where, report.consequence])
		for family: StringName in _families(report.political_conditions, politics):
			if post != null and family != post.family:
				problems.append("%s: reads %s, not its post's family" % [where, family])
	seen.clear()
	for change: DistrictChangeData in city.districts:
		var where := "change %s" % change.id
		if not String(change.id).begins_with("dc_"):
			problems.append("%s: id must start with dc_" % where)
		if change.id in seen:
			problems.append("%s: is listed more than once" % where)
		seen.append(change.id)
		if map.find_district(change.district) == null:
			problems.append("%s: %s is not a district on the map" % [where, change.district])
		if not change.holder.is_empty() and not Politics.FAMILIES.has(change.holder):
			problems.append("%s: holder '%s' is not a family" % [where, change.holder])
		if not _needs_slice(change.conditions):
			problems.append("%s: conditions don't need flag_slice_active" % where)
		_text(problems, where, "note", change.note, true)
		_text(problems, where, "report_text", change.report_text, false)
		for family: StringName in _families(change.political_conditions, politics):
			if not _knows(change.conditions, family):
				problems.append("%s: reads %s without needing reliable intelligence on it" % [where, family])
	seen.clear()
	for notice: DawnNoticeData in city.notices:
		var where := "notice %s" % notice.id
		if not String(notice.id).begins_with("dn_"):
			problems.append("%s: id must start with dn_" % where)
		if notice.id in seen:
			problems.append("%s: is listed more than once" % where)
		seen.append(notice.id)
		if not _needs_slice(notice.conditions):
			problems.append("%s: conditions don't need flag_slice_active" % where)
		_text(problems, where, "text", notice.text, true)
	for safehouse: SafehouseData in city.safehouses:
		var where := "safehouse %s" % safehouse.place
		var place := map.find_place(safehouse.place)
		if place == null:
			problems.append("%s: not a place on the map" % where)
		elif place.district != safehouse.district:
			problems.append("%s: its district is %s, not %s" % [where, place.district, safehouse.district])
		if not _needs_slice(safehouse.conditions):
			problems.append("%s: conditions don't need flag_slice_active" % where)
		_text(problems, where, "note", safehouse.note, true)
	return problems


static func _text(problems: PackedStringArray, where: String, field: String, text: String, required: bool) -> void:
	if text.strip_edges().is_empty():
		if required:
			problems.append("%s: %s is empty" % [where, field])
		return
	if RegEx.create_from_string("[0-9]").search(text) != null:
		problems.append("%s: %s has a digit" % [where, field])
	if RegEx.create_from_string("\\{(?!who\\}|place\\})").search(text) != null:
		problems.append("%s: %s has a placeholder other than {who} and {place}" % [where, field])


static func _needs_slice(conditions: Array[ConditionData]) -> bool:
	return conditions.any(func(c: ConditionData) -> bool:
		return c != null and c.type == ConditionData.Type.FLAG_SET and c.subject == &"flag_slice_active" and not c.negate)


## The families `political` reads: its `family` (and `other`), or a key figure's family.
static func _families(political: Array[PoliticalConditionData], politics: PoliticsContent) -> Array[StringName]:
	var found: Array[StringName] = []
	for condition: PoliticalConditionData in political:
		var families: Array[StringName] = [condition.family, condition.other]
		var figure := politics.find_figure(condition.subject) if politics != null else null
		if figure != null:
			families.append(figure.family)
		for family: StringName in families:
			if not family.is_empty() and not found.has(family):
				found.append(family)
	return found


## An INTEL_TIER_IN on `family` that allows only reliable or excellent.
static func _knows(conditions: Array[ConditionData], family: StringName) -> bool:
	for condition: ConditionData in conditions:
		if condition != null and condition.type == ConditionData.Type.INTEL_TIER_IN and condition.subject == family \
				and not condition.negate and not condition.values.is_empty() \
				and condition.values.all(func(v: StringName) -> bool: return v in [Politics.RELIABLE, Politics.EXCELLENT]):
			return true
	return false


static func _standing(family: StringName) -> PoliticalConditionData:
	var condition := PoliticalConditionData.new()
	condition.type = PoliticalConditionData.Type.STANDING_IN
	condition.family = family
	condition.values = [Politics.WATCHFUL]
	return condition

class_name InformantRules
extends RefCounted
## Pure: informants (M14 §4G, F5; owner brief OB-2026-11-11 gameplay fun §6 "informant assignments"; GDD §11 "intel
## network: informants placed in districts"). A recruit who has joined (RecruitState.ASSIGNABLE) can be posted to
## listen in a district (CityContent.posts): a standing assignment, kept until Adrian recalls them or they are exposed,
## never a nightly click. The Roster owns the state; this class holds the rules. No randomness (Q-21), no numbers in
## any text (Q-51), and nothing here ever harms, kills or turns anyone (Q-09, Q-16).
##
## Each recruit's informant record is the roster entry's optional `informant` key (absent: never posted):
##   {"district": "" or a post's district, "since": the night they were posted, "warned": bool,
##    "heard": [report ids given once], "exposed_district": "" or a district, "exposed_night": -1 or a night}
##
## At each dawn, for each posted informant (DawnStep): if one of the post's dangers holds,
## - with a safehouse in the district they are sheltered (said once) and keep listening;
## - else, at the first dawn it holds, they are warned (a line in the report's "Important") and keep listening;
## - else, warned at an earlier dawn and still in danger, they are exposed: they come home, unhurt, and the post is
##   closed to them for EXPOSED_NIGHTS nights. The player saw the warning a dawn before and could recall them.
## The warning belongs to the danger in that district, not to the posting (review S3): an informant who leaves a
## district while warned (recalled, or sent elsewhere) is **lying low** there, and that district is closed to them until
## a dawn has passed with them away (`withdrawn`, WITHDRAWN_TEXT). So recalling and re-posting at the same dusk can't
## reset the warning: they are warned again only after a dawn away, and exposed the dawn after that.
## A listening informant gives the highest-priority eligible report not yet heard (InformantReportData) and is an
## intelligence operation against the post's family that night (RECORD_INTEL, applied by DawnProcessor).

const KEY := "informant"
const DISTRICT := "district"
const SINCE := "since"
const WARNED := "warned"
const HEARD := "heard"
const EXPOSED_DISTRICT := "exposed_district"
const EXPOSED_NIGHT := "exposed_night"
const KEYS: Array[String] = [DISTRICT, SINCE, WARNED, HEARD, EXPOSED_DISTRICT, EXPOSED_NIGHT]
## Review S3: the district they left while warned, and the night they left it. Optional in a saved record (records
## written before the fix lack them; absent reads as never withdrawn).
const WITHDRAWN_DISTRICT := "withdrawn_district"
const WITHDRAWN_NIGHT := "withdrawn_night"
const OPTIONAL_KEYS: Array[String] = [WITHDRAWN_DISTRICT, WITHDRAWN_NIGHT]
## Nights after an exposure before the same post opens to them again. `[PROPOSED]` tuning.
const EXPOSED_NIGHTS := 3
const WHO := "{who}"
const PLACE := "{place}"
## The highest night a saved record may name (as FactionsSection.MAX_TOTAL: far beyond play).
const MAX_NIGHT := 99999

const NOT_A_RECRUIT := "There is no such recruit."
const NOT_JOINED := "Only someone who has joined you can listen for you."
const NO_POST := "Adrian has no way into that district yet."
## Why a district is closed after leaving it while warned (informant_problem) and the dossier line meanwhile.
## `[PROPOSED]` wording.
const WITHDRAWN_TEXT := "{who} was warned off {place} and is lying low. " \
		+ "{who} can go back once a dawn has passed away from it."
const WITHDRAWN_STATUS := "{who} is lying low after the warning on {place}, and can go back once a dawn has passed."


## One dawn's informant results (DawnProcessor shows and applies them).
class DawnResult:
	extends RefCounted
	## Reports and shelter lines (the report's "Your informants").
	var lines: PackedStringArray = PackedStringArray()
	## Warnings and exposures (the report's "Important").
	var warnings: PackedStringArray = PackedStringArray()
	## The families an informant listened on tonight (RECORD_INTEL each), each once.
	var intel: Array[StringName] = []
	## Story consequences the reports apply (`csq_…`).
	var consequences: Array[StringName] = []


## One informant's dawn: their new record and what it says.
class DawnStep:
	extends RefCounted
	var info: Dictionary = {}
	var lines: PackedStringArray = PackedStringArray()
	var warnings: PackedStringArray = PackedStringArray()
	var intel: bool = false
	var consequence: StringName = &""


## A record for someone never posted.
static func blank() -> Dictionary:
	return {DISTRICT: "", SINCE: 0, WARNED: false, HEARD: [], EXPOSED_DISTRICT: "", EXPOSED_NIGHT: -1,
			WITHDRAWN_DISTRICT: "", WITHDRAWN_NIGHT: -1}


## `info` filled with blank()'s values for any key it lacks (a deep copy).
static func complete(info: Variant) -> Dictionary:
	var record := blank()
	if info is Dictionary:
		for key: String in KEYS + OPTIONAL_KEYS:
			if (info as Dictionary).has(key):
				record[key] = (info as Dictionary)[key]
	return record.duplicate(true)


static func is_blank(info: Dictionary) -> bool:
	return complete(info) == blank()


## The record posted to `district` on `night` (heard and the last exposure kept); an empty district recalls them.
## Leaving a district while warned there marks it withdrawn on `night` (review S3).
static func posted(info: Dictionary, district: StringName, night: int) -> Dictionary:
	var record := complete(info)
	if bool(record[WARNED]) and String(record[DISTRICT]) != String(district):
		record[WITHDRAWN_DISTRICT] = record[DISTRICT]
		record[WITHDRAWN_NIGHT] = night
	record[DISTRICT] = String(district)
	record[SINCE] = night if not district.is_empty() else 0
	record[WARNED] = false
	return record


## "" when the recruit can be posted to `post` now, or why not, in words. `open` is whether the post's open_conditions
## hold; `night` is tonight's.
static func problem(recruit: RecruitData, state: StringName, info: Dictionary, post: InformantPostData, open: bool,
		night: int, name: String) -> String:
	if recruit == null:
		return NOT_A_RECRUIT
	if not RecruitState.ASSIGNABLE.has(state):
		return NOT_JOINED
	if post == null:
		return NO_POST
	if not open:
		return fill(post.closed_text if not post.closed_text.is_empty() else NO_POST, name, post)
	if not post.suited_roles.is_empty() and not post.suited_roles.has(recruit.role):
		return fill(post.unsuited_text, name, post)
	if burned(info, post.district, night):
		return fill(post.cooldown_text, name, post)
	if withdrawn(info, post.district, night):
		return fill(WITHDRAWN_TEXT, name, post)
	return ""


## Left `district` while warned there, and no dawn has passed since (review S3).
static func withdrawn(info: Dictionary, district: StringName, night: int) -> bool:
	var record := complete(info)
	return String(record[WITHDRAWN_DISTRICT]) == String(district) and int(record[WITHDRAWN_NIGHT]) >= night


## Still closed to them after an exposure at `district`.
static func burned(info: Dictionary, district: StringName, night: int) -> bool:
	var record := complete(info)
	var exposed_night := int(record[EXPOSED_NIGHT])
	return String(record[EXPOSED_DISTRICT]) == String(district) and exposed_night >= 0 \
			and night - exposed_night < EXPOSED_NIGHTS


## The first of the post's dangers that holds now, or null.
static func danger(post: InformantPostData, view: WorldView, politics: PoliticsState) -> InformantDangerData:
	if post == null:
		return null
	for each: InformantDangerData in post.dangers:
		if each != null and CityRules.holds(each.conditions, each.political_conditions, view, politics):
			return each
	return null


## What posting `recruit_id` to `post` risks now, in words: the danger's risk while one holds, else the post's (or
## the recruit's own) risk text.
static func risk(post: InformantPostData, recruit_id: StringName, threat: InformantDangerData, name: String) -> String:
	if post == null:
		return ""
	if threat != null and not threat.risk_text.is_empty():
		return fill(threat.risk_text, name, post)
	return fill(post.recruit_risk.get(recruit_id, post.risk_text), name, post)


## The dossier line: what Adrian knows of their work, or empty when they have never listened anywhere lately.
static func status(info: Dictionary, post: InformantPostData, exposed_post: InformantPostData, night: int,
		threat: InformantDangerData, sheltered: bool, name: String, withdrawn_post: InformantPostData = null) -> String:
	var record := complete(info)
	if post != null:
		if bool(record[WARNED]) and threat != null:
			return fill(threat.sheltered_status if sheltered else threat.warned_status, name, post)
		return fill(post.listening_text if int(record[SINCE]) >= night else post.reporting_text, name, post)
	if exposed_post != null and burned(record, exposed_post.district, night):
		return fill(exposed_post.exposed_status, name, exposed_post)
	if withdrawn_post != null and withdrawn(record, withdrawn_post.district, night):
		return fill(WITHDRAWN_STATUS, name, withdrawn_post)
	return ""


## One posted informant's dawn (see the header). `threat` is danger() now; `sheltered` whether Adrian holds a safehouse
## in the district.
static func dawn_step(info: Dictionary, recruit_id: StringName, post: InformantPostData, content: CityContent,
		night: int, view: WorldView, politics: PoliticsState, threat: InformantDangerData, sheltered: bool,
		name: String) -> DawnStep:
	var step := DawnStep.new()
	var record := complete(info)
	if threat == null:
		record[WARNED] = false
	elif sheltered:
		if not bool(record[WARNED]) and not threat.shelter_text.is_empty():
			step.lines.append(fill(threat.shelter_text, name, post))
		record[WARNED] = true
	elif bool(record[WARNED]):
		step.warnings.append(fill(threat.exposure_text, name, post))
		record = posted(record, &"", night)
		record[EXPOSED_DISTRICT] = String(post.district)
		record[EXPOSED_NIGHT] = night
		step.info = record
		return step
	else:
		step.warnings.append(fill(threat.warning_text, name, post))
		record[WARNED] = true
	step.intel = true
	var report := pick_report(content, post, recruit_id, record, night, view, politics)
	if report != null:
		step.lines.append(fill(report.text, name, post))
		step.consequence = report.consequence
		if report.once:
			var heard: Array = record[HEARD]
			heard.append(String(report.id))
	step.info = record
	return step


## The report an informant gives at the dawn of `night`: the highest-priority eligible one (ties: content order), never
## a `once` report already heard; null when none is eligible.
static func pick_report(content: CityContent, post: InformantPostData, recruit_id: StringName, info: Dictionary,
		night: int, view: WorldView, politics: PoliticsState) -> InformantReportData:
	if content == null or post == null:
		return null
	var record := complete(info)
	var served := night - int(record[SINCE]) + 1
	var heard: Array = record[HEARD]
	var best: InformantReportData = null
	for report: InformantReportData in content.reports:
		if report == null or report.district != post.district or report.text.is_empty() \
				or (not report.recruit.is_empty() and report.recruit != recruit_id) or served < report.min_nights \
				or (report.once and heard.has(String(report.id))) \
				or not CityRules.holds(report.conditions, report.political_conditions, view, politics):
			continue
		if best == null or report.priority > best.priority:
			best = report
	return best


static func fill(text: String, name: String, post: InformantPostData) -> String:
	return text.replace(WHO, name).replace(PLACE, post.place_name if post != null else "")


## "" when `info` is a valid saved record, or why not (RosterSection's check of the optional key).
static func save_problem(info: Variant) -> String:
	if not info is Dictionary:
		return "informant is not a dictionary"
	var record: Dictionary = info
	for key: Variant in record:
		if not key is String or not (KEYS.has(key) or OPTIONAL_KEYS.has(key)):
			return "informant has an unknown key '%s'" % str(key)
	if record.has(WITHDRAWN_DISTRICT) != record.has(WITHDRAWN_NIGHT):
		return "informant has only one of withdrawn_district and withdrawn_night"
	if record.has(WITHDRAWN_DISTRICT) and not record[WITHDRAWN_DISTRICT] is String:
		return "informant withdrawn_district is not a string"
	if record.has(WITHDRAWN_NIGHT) and not SaveEnvelope.is_whole_number(record[WITHDRAWN_NIGHT], -1, MAX_NIGHT):
		return "informant withdrawn_night is not a whole number from -1 to %d" % MAX_NIGHT
	for key: String in KEYS:
		if not record.has(key):
			return "informant has no '%s'" % key
	for key: String in [DISTRICT, EXPOSED_DISTRICT]:
		if not record[key] is String:
			return "informant %s is not a string" % key
	if not record[WARNED] is bool:
		return "informant warned is not true or false"
	if not SaveEnvelope.is_whole_number(record[SINCE], 0, MAX_NIGHT):
		return "informant since is not a whole number from 0 to %d" % MAX_NIGHT
	if not SaveEnvelope.is_whole_number(record[EXPOSED_NIGHT], -1, MAX_NIGHT):
		return "informant exposed_night is not a whole number from -1 to %d" % MAX_NIGHT
	if not record[HEARD] is Array:
		return "informant heard is not a list"
	for id: Variant in record[HEARD]:
		if not id is String or (id as String).is_empty():
			return "informant heard has an id that is not a non-empty string"
	if (record[DISTRICT] as String).is_empty() and bool(record[WARNED]):
		return "informant is warned but not posted"
	return ""


## A saved record as the roster holds it (whole numbers as ints, after a JSON round trip).
static func read(info: Dictionary) -> Dictionary:
	var heard: Array = []
	for id: Variant in info[HEARD]:
		heard.append(String(id))
	return {DISTRICT: String(info[DISTRICT]), SINCE: int(info[SINCE]), WARNED: bool(info[WARNED]), HEARD: heard,
			EXPOSED_DISTRICT: String(info[EXPOSED_DISTRICT]), EXPOSED_NIGHT: int(info[EXPOSED_NIGHT]),
			WITHDRAWN_DISTRICT: String(info.get(WITHDRAWN_DISTRICT, "")), WITHDRAWN_NIGHT: int(info.get(WITHDRAWN_NIGHT, -1))}

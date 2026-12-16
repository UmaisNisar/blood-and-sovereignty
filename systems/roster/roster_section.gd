class_name RosterSection
extends RefCounted
## Pure: the strict check of the `roster` save section (M10 plan E10; TDD §6.3), the Roster's
## validate_save_data(), and of every entry its debug setters would make. After a JSON round trip (numbers may
## be whole floats):
##   {recruit_id: {"state": RecruitState (not unknown), "loyalty": 0 … 100, "consent": bool,
##                 "turning_failed": bool, "nights_left": 0 … nights, "lost_reason": "" | LOST_REASONS,
##                 "warned": bool (only a recruited or active defector who is wavering)}}
##   and optionally (M14 §4G, F5) "informant": InformantRules' record (written only once they were posted; absent
##   reads as never posted, so a version-7 save from before it loads unchanged).
## Every other key is required and no other is allowed; ids must be in the current recruit registry. The fixed
## points hold in a loaded save too: only a consenting, never-failed HUMAN is transitioning or active; consent
## only for a HUMAN who can be turned and has joined; only a defector is betrayed; nights left only while
## transitioning; a reason only when lost.

const STATE := "state"
const LOYALTY := "loyalty"
const CONSENT := "consent"
const TURNING_FAILED := "turning_failed"
const NIGHTS_LEFT := "nights_left"
const LOST_REASON := "lost_reason"
const WARNED := "warned"
const KEYS: Array[String] = [STATE, LOYALTY, CONSENT, TURNING_FAILED, NIGHTS_LEFT, LOST_REASON, WARNED]
## M14 §4G (F5): the entry's optional key.
const INFORMANT := InformantRules.KEY
const OPTIONAL_KEYS: Array[String] = [INFORMANT]

## The states a recruit who gave consent can be in (it is asked only once they have joined).
const CONSENT_STATES: Array[StringName] = [RecruitState.RECRUITED, RecruitState.TRANSITIONING,
		RecruitState.ACTIVE, RecruitState.LOST]
const TURNED_STATES: Array[StringName] = [RecruitState.TRANSITIONING, RecruitState.ACTIVE]


## "" when `data` is a valid section, or why not, in words.
static func problem(data: Dictionary, registry: RecruitRegistry, nights: int) -> String:
	for id: Variant in data:
		if not id is String or (id as String).is_empty() or registry == null or not registry.has(StringName(id)):
			return "'%s' is not in the recruit registry" % str(id)
		if not data[id] is Dictionary:
			return "'%s' is not a dictionary" % id
		var entry := entry_problem(registry.find(StringName(id)), data[id], nights)
		if not entry.is_empty():
			return "'%s': %s" % [id, entry]
	return ""


## "" when `entry` is a valid saved recruit for `recruit`, or why not.
static func entry_problem(recruit: RecruitData, entry: Dictionary, nights: int) -> String:
	for key: Variant in entry:
		if not key is String or not (KEYS.has(key) or OPTIONAL_KEYS.has(key)):
			return "unknown key '%s'" % str(key)
	for key: String in KEYS:
		if not entry.has(key):
			return "no '%s'" % key
	if entry.has(INFORMANT):
		var informant := InformantRules.save_problem(entry[INFORMANT])
		if not informant.is_empty():
			return informant
	var state: Variant = entry[STATE]
	if not state is String or not RecruitState.is_valid(StringName(state)) or StringName(state) == RecruitState.UNKNOWN:
		return "state is not one of %s (unknown recruits are left out)" % [RecruitState.ALL.slice(1)]
	if not SaveEnvelope.is_whole_number(entry[LOYALTY], 0, RecruitState.MAX_LOYALTY):
		return "loyalty is not a whole number from 0 to %d" % RecruitState.MAX_LOYALTY
	for key: String in [CONSENT, TURNING_FAILED, WARNED]:
		if not entry[key] is bool:
			return "%s is not true or false" % key
	if not SaveEnvelope.is_whole_number(entry[NIGHTS_LEFT], 0, nights):
		return "nights_left is not a whole number from 0 to %d" % nights
	if not entry[LOST_REASON] is String:
		return "lost_reason is not a string"
	if bool(entry[WARNED]) and not (recruit != null and recruit.kind == RecruitData.Kind.DEFECTOR
			and BetrayalRules.CAN_BETRAY.has(StringName(state))
			and RecruitState.band_of(int(entry[LOYALTY])) == RecruitState.WAVERING):
		return "warned is set for someone who isn't a wavering defector who could betray"
	return _rules_problem(recruit, StringName(state), bool(entry[CONSENT]), bool(entry[TURNING_FAILED]),
			int(entry[NIGHTS_LEFT]), StringName(entry[LOST_REASON]))


static func _rules_problem(recruit: RecruitData, state: StringName, consent: bool, failed: bool, nights_left: int,
		reason: StringName) -> String:
	var human := recruit != null and recruit.kind == RecruitData.Kind.HUMAN
	if (state == RecruitState.TRANSITIONING) != (nights_left > 0):
		return "nights_left must be above 0 exactly while transitioning"
	if state == RecruitState.LOST and not RecruitState.LOST_REASONS.has(reason):
		return "a lost recruit's lost_reason is not one of %s" % [RecruitState.LOST_REASONS]
	if state != RecruitState.LOST and not reason.is_empty():
		return "lost_reason is set, but the recruit is not lost"
	if reason == RecruitState.LOST_BETRAYED and (recruit == null or recruit.kind != RecruitData.Kind.DEFECTOR):
		return "only a defector can betray"
	if consent and not (human and recruit.can_be_turned):
		return "consent is recorded for someone who can't be turned"
	if consent and not CONSENT_STATES.has(state):
		return "consent is recorded before they joined"
	if failed and not human:
		return "a failed turning is recorded for someone who isn't human"
	if TURNED_STATES.has(state) and not (human and consent and not failed):
		return "%s without informed consent, or after a failed turning" % state
	return ""

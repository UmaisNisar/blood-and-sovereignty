extends RefCounted
## Stand-ins for the M10 UI tests (agent D3): a Roster and a RecruitmentFlow with the real ones' methods
## (systems/roster/roster_manager.gd, recruitment_flow.gd), holding plain values the test sets, a NightCycle
## with M10's assignee and location (the M9 fake plus those), and recruits made in code. No autoload is touched.

const M9Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")


class FakeRoster:
	extends Node
	signal changed

	var recruit_registry: RecruitRegistry = RecruitRegistry.new()
	## id → {state, loyalty, consent, failed, nights, lost}; missing ids are unknown.
	var entries: Dictionary[StringName, Dictionary] = {}
	var names: Dictionary[StringName, String] = {}
	var not_ready: Dictionary[StringName, bool] = {}
	var calls: PackedStringArray = []

	func put(recruit: RecruitData, display: String, state: StringName, loyalty: int = 50) -> void:
		recruit_registry.recruits.append(recruit)
		names[recruit.id] = display
		entries[recruit.id] = {"state": state, "loyalty": loyalty, "consent": false, "failed": false, "nights": 0,
				"lost": &""}

	func set_value(id: StringName, key: String, value: Variant) -> void:
		entries[id][key] = value
		changed.emit()

	func _entry(id: StringName) -> Dictionary:
		return entries.get(id, {"state": RecruitState.UNKNOWN, "loyalty": 0, "consent": false, "failed": false,
				"nights": 0, "lost": &""})

	func get_state(id: StringName) -> StringName:
		return _entry(id)["state"]

	func get_loyalty(id: StringName) -> int:
		return _entry(id)["loyalty"]

	func loyalty_band(id: StringName) -> StringName:
		return RecruitState.band_of(get_loyalty(id))

	func has_consent(id: StringName) -> bool:
		return _entry(id)["consent"]

	func turning_failed(id: StringName) -> bool:
		return _entry(id)["failed"]

	func nights_left(id: StringName) -> int:
		return _entry(id)["nights"]

	func lost_reason(id: StringName) -> StringName:
		return _entry(id)["lost"]

	func display_name(id: StringName) -> String:
		return names.get(id, String(id))

	func find_recruit(id: StringName) -> RecruitData:
		return recruit_registry.find(id)

	func assignable() -> Array[RecruitData]:
		var found: Array[RecruitData] = []
		for recruit: RecruitData in recruit_registry.recruits:
			if get_state(recruit.id) in RecruitState.ASSIGNABLE:
				found.append(recruit)
		return found

	func recruit_problem(id: StringName) -> String:
		if get_state(id) != RecruitState.CANDIDATE:
			return "Only a candidate can be recruited."
		return "They are not ready to join you." if not_ready.get(id, false) else ""

	func turning_problem(id: StringName) -> String:
		return "" if has_consent(id) else "They have not given their informed consent."

	## What the real RecruitmentFlow calls (the screen never does).
	func recruit(id: StringName, _flow: RefCounted) -> Error:
		calls.append("recruit %s" % id)
		set_value(id, "state", RecruitState.RECRUITED)
		return OK

	func record_consent(id: StringName, record: RefCounted) -> Error:
		calls.append("record_consent %s" % id)
		if record == null:
			return ERR_UNAUTHORIZED
		set_value(id, "consent", true)
		return OK

	func withdraw_consent(id: StringName, _flow: RefCounted) -> Error:
		calls.append("withdraw_consent %s" % id)
		set_value(id, "consent", false)
		return OK

	func turn(id: StringName, _flow: RefCounted) -> Error:
		calls.append("turn %s" % id)
		set_value(id, "state", RecruitState.TRANSITIONING)
		return OK

	func debug_set_state(id: StringName, state: StringName) -> void:
		calls.append("state %s %s" % [id, state])
		set_value(id, "state", state)

	func debug_set_loyalty(id: StringName, loyalty: int) -> void:
		calls.append("loyalty %s %d" % [id, loyalty])
		set_value(id, "loyalty", clampi(loyalty, 0, RecruitState.MAX_LOYALTY))


## The recruitment flow's surface, answering as the test sets. Logs every call, in order, to `calls`.
class FakeFlow:
	extends RefCounted

	var last_problem: String = ""
	var lines: PackedStringArray = ["You tell them what turning means.", "It may not take."]
	var agrees: bool = true
	var turn_result: Error = OK
	var recruit_result: Error = OK
	var calls: PackedStringArray = []
	var _current: Dictionary[StringName, bool] = {}

	func disclosure(id: StringName) -> PackedStringArray:
		calls.append("disclosure %s" % id)
		return lines

	## Each ask replaces the answer; a turn uses it up (as the real flow).
	func ask_consent(id: StringName) -> Error:
		calls.append("ask %s" % id)
		last_problem = "" if agrees else "They decline."
		_current.erase(id)
		if agrees:
			_current[id] = true
		return OK if agrees else ERR_UNAVAILABLE

	func has_current_consent(id: StringName) -> bool:
		return _current.has(id)

	func recruit(id: StringName) -> Error:
		calls.append("recruit %s" % id)
		last_problem = "" if recruit_result == OK else "They are not ready to join you."
		return recruit_result

	func turn(id: StringName) -> Error:
		calls.append("turn %s" % id)
		_current.erase(id)
		return turn_result


## The M9 fake NightCycle plus M10's location and assignee; `assignee_results` sets the expectation per
## assignee (else the M9 `expectations`).
class FakeCycle:
	extends M9Fakes.FakeNightCycle

	var location: StringName = &"loc_demo_hq"
	var assignee: StringName = &""
	var assignee_results: Dictionary[StringName, StringName] = {}

	func get_location() -> StringName:
		return location

	func plan_assignee(id: StringName) -> Error:
		calls.append("assignee %s" % id)
		if phase != NightPhase.DUSK:
			return ERR_UNAVAILABLE
		assignee = id
		plan_changed.emit()
		return OK

	func planned_assignee() -> StringName:
		return assignee

	func expectation(id: StringName) -> StringName:
		return assignee_results.get(assignee, super(id))


static func recruit(id: StringName, kind: RecruitData.Kind = RecruitData.Kind.HUMAN, role: StringName = &"fighter",
		can_be_turned: bool = true, risk: String = "") -> RecruitData:
	var made := RecruitData.new()
	made.id = id
	made.character = StringName("char_" + String(id).trim_prefix("recruit_"))
	made.kind = kind
	made.role = role
	made.can_be_turned = can_be_turned
	made.turning_risk_text = risk
	return made

extends Node
## The recruits (GDD §10, TDD §10; M10 plan E1–E10): the autoload `Roster`. Each recruit's state, loyalty,
## informed consent and turning, and the dawn's roster changes (transition nights, defectors' betrayal).
## Saved as the `roster` section (version 5). Rules live in pure classes (LoyaltyRules, TurningRules,
## BetrayalRules, RosterSection); this autoload owns the state and is the only way to change it.
##
## Fixed points (CLAUDE.md): no code path turns an unwilling character (informed consent is recorded only by
## the recruitment flow, after the risks are disclosed and the candidate agrees); a failed turning never
## kills, and the recruit can never be turned again; only defectors betray, only through authored
## conditions, never randomly, and betrayal never kills; nothing here sets a recruit dead (Q-16).
## No class_name: an autoload's script must not declare its autoload name.
##
## CONTRACT (lead, M10 plan §4). Implemented by agent D1. Additions to the contract: recruit_problem() and
## turning_problem() (the flow's and the screen's "why not"), withdraw_consent() (a declined re-ask: consent
## must be current, lead decision), display_name(), and the injected
## `headquarters`, `night_cycle` and `character_registry`.
##
## Story transitions (set_state_from_story, D1's reading of E2): unknown → met, candidate or refused;
## met → candidate or refused; candidate → refused; refused → candidate (persuaded later, by authored
## story); setting the current state again is OK and changes nothing. Never back to met or unknown, and
## nothing once recruited. A recruit becomes known (met, or any later state) at its `start_loyalty`.

## Any recruit's state, loyalty, consent or turning changed. Sent once per call that changed something.
signal changed

## Blood reserve a turning costs (GDD §10.5 "a large amount of Blood"; Headquarters' reserve). Demo number.
const TURNING_COST := 30
## Dawns a newly turned recruit spends transitioning (Q-09 transition: several nights). Demo number.
const TRANSITION_NIGHTS := 3

const KEY_STATE := "state"
const KEY_LOYALTY := "loyalty"
const KEY_CONSENT := "consent"
const KEY_TURNING_FAILED := "turning_failed"
const KEY_NIGHTS_LEFT := "nights_left"
const KEY_LOST_REASON := "lost_reason"
## A defector who was already wavering at the last dawn (lead decision W3: the warning comes a dawn before any
## betrayal). Set at each dawn after the betrayal check; leaving wavering (or the states that can betray)
## clears it at once.
const KEY_WARNED := "warned"
## M14 §4G (F5): the entry's optional informant record (InformantRules; absent: never posted).
const KEY_INFORMANT := InformantRules.KEY

const HeadquartersScript := preload("res://systems/headquarters/headquarters.gd")
const NIGHT_CYCLE_PATH := ^"/root/NightCycle"
## Where turning happens (NightCycle.HQ_LOCATION; NightCycle is read by path, not preloaded, because it reads
## the Roster).
const HQ_LOCATION := &"loc_demo_hq"

## Injected by tests; loaded from RecruitRegistry.PATH / LoyaltyRuleTable.PATH on first use otherwise.
var recruit_registry: RecruitRegistry = null
var loyalty_rules: LoyaltyRuleTable = null
## Injected by tests; loaded from CharacterRegistry.PATH otherwise (the dawn report's names).
var character_registry: CharacterRegistry = null
## The `Headquarters` autoload (the Blood reserve a turning costs) unless a test injects a stand-in.
var headquarters: HeadquartersScript = null
## The `NightCycle` autoload (phase and location: turning only at dusk, at the HQ) unless a test injects a
## stand-in with get_phase() and get_location().
var night_cycle: Node = null
## M14 §4G (F5): the informant posts and reports (CityContent). Injected by tests; loaded from CityContent.PATH on first
## use otherwise. `factions` is the `Factions` autoload (its state(), for a post's dangers at dusk) unless a test
## injects a stand-in with state().
var city: CityContent = null
var factions: Node = null
var _city_checked: bool = false

## Recruit id → {state: StringName, loyalty: int, consent: bool, turning_failed: bool, nights_left: int,
## lost_reason: StringName}; unknown recruits have no entry.
var _entries: Dictionary[StringName, Dictionary] = {}
var _reported: Dictionary[String, bool] = {}


func _ready() -> void:
	GameState.choice_recorded.connect(apply_choice)
	# Loaded now, not on first use: WorldView reads `recruit_registry` directly (plan E11).
	_registry()


func get_state(id: StringName) -> StringName:
	return _entries[id][KEY_STATE] if _entries.has(id) else RecruitState.UNKNOWN


## M14 (H8): true when a recruit Adrian knows could still be turned some night: turnable by nature, not refused,
## lost, already a vampire or failed. Whether the Blood reserve means anything yet (ReserveUse).
func can_turn_someone() -> bool:
	for id: StringName in _entries:
		var recruit := find_recruit(id)
		var state: StringName = get_state(id)
		if recruit != null and recruit.can_be_turned and not turning_failed(id) \
				and state not in [RecruitState.REFUSED, RecruitState.LOST, RecruitState.TRANSITIONING, RecruitState.ACTIVE]:
			return true
	return false


## A known recruit's loyalty; for one not met yet, the loyalty they would start at (0 for an unknown id).
func get_loyalty(id: StringName) -> int:
	if _entries.has(id):
		return _entries[id][KEY_LOYALTY]
	var recruit := find_recruit(id)
	return _start_loyalty(recruit) if recruit != null else 0


func loyalty_band(id: StringName) -> StringName:
	return RecruitState.band_of(get_loyalty(id))


func has_consent(id: StringName) -> bool:
	return _entries.has(id) and bool(_entries[id][KEY_CONSENT])


func turning_failed(id: StringName) -> bool:
	return _entries.has(id) and bool(_entries[id][KEY_TURNING_FAILED])


## Nights left transitioning (0 unless transitioning).
func nights_left(id: StringName) -> int:
	return _entries[id][KEY_NIGHTS_LEFT] if _entries.has(id) else 0


## left or betrayed when lost, else empty.
func lost_reason(id: StringName) -> StringName:
	return _entries[id][KEY_LOST_REASON] if _entries.has(id) else &""


## The recruit's authored name (their character's display_name), or the id when there is none.
func display_name(id: StringName) -> String:
	var recruit := find_recruit(id)
	return _name_of(recruit) if recruit != null else String(id)


func find_recruit(id: StringName) -> RecruitData:
	var registry := _registry()
	return registry.find(id) if registry != null and not id.is_empty() else null


## Recruits that can take tonight's assignment (RecruitState.ASSIGNABLE), registry order. M14 §4G (F5): not one who is
## listening somewhere as an informant (a standing assignment of its own; recall them to send them out tonight).
func assignable() -> Array[RecruitData]:
	var found: Array[RecruitData] = []
	var registry := _registry()
	if registry == null:
		return found
	for recruit: RecruitData in registry.recruits:
		if recruit != null and RecruitState.ASSIGNABLE.has(get_state(recruit.id)) \
				and informant_district(recruit.id).is_empty():
			found.append(recruit)
	return found


## Dialogue's only way in (StoryEffectData.SET_RECRUIT_STATE, Q-53): met, candidate or refused, under the
## recruitment rules (see the header; never backwards from recruited on). OK, or an error and nothing changed.
func set_state_from_story(id: StringName, state: StringName) -> Error:
	var recruit := find_recruit(id)
	if recruit == null:
		push_error("Roster.set_state_from_story(%s, %s): not in the recruit registry; nothing changed." % [id, state])
		return ERR_DOES_NOT_EXIST
	var current := get_state(id)
	if not RecruitState.DIALOGUE_SETTABLE.has(state) or not _story_allows(current, state):
		push_error("Roster.set_state_from_story(%s): %s → %s is not allowed; nothing changed." % [id, current, state])
		return ERR_UNAVAILABLE
	if current == state:
		return OK
	var entries := _copy()
	entries[id] = _entry_with(entries.get(id, _new_entry(recruit)), state)
	_log("%s %s → %s (story)" % [id, current, state])
	_commit(entries)
	return OK


## A recorded choice tag changes every known recruit's loyalty by the rule table (GDD §10.4). GameState's
## `choice_recorded` calls it. Debug builds log each change with `reason`.
func apply_choice(tag: StringName, reason: StringName) -> void:
	var registry := _registry()
	var table := _rules()
	if registry == null or table == null:
		return
	var entries := _copy()
	for recruit: RecruitData in registry.recruits:
		if recruit == null or not entries.has(recruit.id) or not LoyaltyRules.reacts(entries[recruit.id][KEY_STATE]):
			continue
		var rules := LoyaltyRules.matching(recruit.values, tag, table)
		if rules.is_empty():
			continue
		var before: int = entries[recruit.id][KEY_LOYALTY]
		var after := LoyaltyRules.applied(before, LoyaltyRules.change_for(recruit.values, tag, table))
		_log("%s loyalty %d → %d (%s; tag %s from %s)" % [recruit.id, before, after, LoyaltyRules.describe(rules),
				tag, reason])
		entries[recruit.id][KEY_LOYALTY] = after
	_commit(entries)


## "" when `id` can be recruited now (a candidate whose recruit_conditions hold), or why not.
func recruit_problem(id: StringName) -> String:
	var recruit := find_recruit(id)
	if recruit == null:
		return "There is no such recruit."
	if get_state(id) != RecruitState.CANDIDATE:
		return "Only a candidate can be recruited."
	if not ConditionEvaluator.all_met(recruit.recruit_conditions, GameState.world_view()):
		return "They are not ready to join you."
	return ""


## "" when `id` can be turned now, or why not (TurningRules, reading NightCycle and Headquarters).
func turning_problem(id: StringName) -> String:
	var hq := _headquarters()
	return TurningRules.problem(find_recruit(id), get_state(id), has_consent(id), turning_failed(id), _phase(),
			_location(), HQ_LOCATION, hq.get_blood_reserve() if hq != null else 0, TURNING_COST)


## The recruitment flow (systems/roster/recruitment_flow.gd) is the only caller of the four below.
## candidate → recruited, when its recruit_conditions hold.
func recruit(id: StringName, flow: RefCounted) -> Error:
	if not _flow_acting(flow, id, RecruitmentFlow.ACTION_RECRUIT, "recruit"):
		return ERR_UNAUTHORIZED
	var recruit_data := find_recruit(id)
	if recruit_data == null:
		return ERR_DOES_NOT_EXIST
	var problem := recruit_problem(id)
	if not problem.is_empty():
		_refuse("recruit", id, problem, false)
		return ERR_UNAVAILABLE
	var entries := _copy()
	entries[id] = _entry_with(entries[id], RecruitState.RECRUITED)
	_log("%s candidate → recruited (the recruitment flow)" % id)
	_commit(entries)
	return OK


## Records informed consent: only with a ConsentRecord the flow made after disclosing the risks and the
## candidate agreeing (consent_conditions met). Anything else is refused and reported.
func record_consent(id: StringName, record: RefCounted) -> Error:
	var consent := record as RecruitmentFlow.ConsentRecord
	var forged := _record_problem(id, consent)
	if not forged.is_empty():
		_refuse("record_consent", id, forged, true)
		return ERR_UNAUTHORIZED
	var recruit_data := find_recruit(id)
	if recruit_data == null:
		_refuse("record_consent", id, "not in the recruit registry", true)
		return ERR_DOES_NOT_EXIST
	var problem := ""
	if recruit_data.kind != RecruitData.Kind.HUMAN or not recruit_data.can_be_turned:
		problem = "they can't be turned"
	elif turning_failed(id):
		problem = "their turning failed"
	elif get_state(id) != RecruitState.RECRUITED:
		problem = "they are %s, not recruited" % get_state(id)
	elif not ConditionEvaluator.all_met(recruit_data.consent_conditions, GameState.world_view()):
		problem = "their consent conditions don't hold"
	if not problem.is_empty():
		_refuse("record_consent", id, problem, true)
		return ERR_UNAVAILABLE
	consent.used = true
	var entries := _copy()
	entries[id][KEY_CONSENT] = true
	_log("%s gave informed consent (the recruitment flow, after the disclosure)" % id)
	_commit(entries)
	return OK


## Withdraws a recorded consent: asked again, they declined (consent must be current; lead decision). Only the
## flow, passing this call. A recruit with no consent, or no longer `recruited`, is unchanged. OK, or
## ERR_UNAUTHORIZED.
func withdraw_consent(id: StringName, flow: RefCounted) -> Error:
	if not _flow_acting(flow, id, RecruitmentFlow.ACTION_WITHDRAW, "withdraw_consent"):
		return ERR_UNAUTHORIZED
	if not has_consent(id) or get_state(id) != RecruitState.RECRUITED:
		return OK
	var entries := _copy()
	entries[id][KEY_CONSENT] = false
	_log("%s withdrew their consent (asked again, they declined)" % id)
	_commit(entries)
	return OK


## Turns a consenting HUMAN recruit at dusk, paying TURNING_COST from the Headquarters reserve; the result
## is authored (turning_fails_if). Success: transitioning for TRANSITION_NIGHTS. Failure: still recruited,
## alive, never turnable again. Returns OK (turned), ERR_CANT_CREATE (it failed), or why it couldn't start.
func turn(id: StringName, flow: RefCounted) -> Error:
	if not _flow_acting(flow, id, RecruitmentFlow.ACTION_TURN, "turn"):
		return ERR_UNAUTHORIZED
	if not (flow as RecruitmentFlow).has_current_consent(id):
		_refuse("turn", id, "no current consent: the flow passing it did not ask them", true)
		return ERR_UNAUTHORIZED
	var recruit_data := find_recruit(id)
	if recruit_data == null:
		return ERR_DOES_NOT_EXIST
	var problem := turning_problem(id)
	if not problem.is_empty():
		_refuse("turn", id, problem, false)
		return ERR_UNAVAILABLE
	var failed := TurningRules.fails(recruit_data, GameState.world_view())
	var paid := -_headquarters().change_blood_reserve(-TURNING_COST)
	var entries := _copy()
	if failed:
		entries[id][KEY_TURNING_FAILED] = true
	else:
		entries[id] = _entry_with(entries[id], RecruitState.TRANSITIONING)
	_log("%s turning %s (paid %d Blood from the reserve)" % [id, "FAILED: still human, alive, never again"
			if failed else "succeeded: transitioning for %d nights" % TRANSITION_NIGHTS, paid])
	_commit(entries)
	return ERR_CANT_CREATE if failed else OK


## Dawn's roster step (NightCycle calls it after the operations): transition nights count down (→ active),
## then defectors whose betrayal_conditions all hold betray. Returns report lines (authored names only, no
## numbers).
func run_dawn() -> PackedStringArray:
	var lines := PackedStringArray()
	var registry := _registry()
	if registry == null:
		return lines
	var before := _copy()
	var entries := _copy()
	for recruit: RecruitData in registry.recruits:
		if recruit == null or not entries.has(recruit.id) \
				or entries[recruit.id][KEY_STATE] != RecruitState.TRANSITIONING:
			continue
		var left: int = entries[recruit.id][KEY_NIGHTS_LEFT] - 1
		if left > 0:
			entries[recruit.id][KEY_NIGHTS_LEFT] = left
			lines.append("%s is still in the transition." % _name_of(recruit))
		else:
			entries[recruit.id] = _entry_with(entries[recruit.id], RecruitState.ACTIVE)
			lines.append("%s has come through the transition, and stands with you." % _name_of(recruit))
		_log("%s transition: %d nights left" % [recruit.id, maxi(left, 0)])
	# One view for every defector, taken after the transitions are counted (held without a signal, so
	# `changed` is still sent once for the whole dawn): one betrayal can't set off another.
	_entries = entries
	var view := GameState.world_view()
	var betrayers: Array[RecruitData] = []
	entries = _copy()
	for recruit: RecruitData in registry.recruits:
		if recruit != null and entries.has(recruit.id) and BetrayalRules.betrays(recruit, get_state(recruit.id),
				bool(entries[recruit.id][KEY_WARNED]), view):
			betrayers.append(recruit)
			entries[recruit.id] = _entry_with(entries[recruit.id], RecruitState.LOST, RecruitState.LOST_BETRAYED)
			lines.append("%s has betrayed you." % _name_of(recruit))
			_log("%s betrayed (warned at the last dawn, and its authored conditions all hold)" % recruit.id)
	# After the betrayal check: who is wavering now is warned for the next dawn.
	for id: StringName in entries:
		var recruit := find_recruit(id)
		entries[id][KEY_WARNED] = recruit != null and _may_be_warned(recruit, entries[id])
	_entries = before
	_commit(entries)
	for recruit: RecruitData in betrayers:
		if not recruit.betrayal_consequence.is_empty():
			GameState.apply_consequence(recruit.betrayal_consequence, recruit.id)
	return lines


# --- Informants (M14 §4G contract: F5 implements, F3's roster dossier calls; the rules are InformantRules) ---

## The district `id` listens in as an informant, or empty (never posted, recalled, exposed, or no longer able to: only a
## recruited or active recruit listens).
func informant_district(id: StringName) -> StringName:
	var district := StringName(_informant(id)[InformantRules.DISTRICT])
	if district.is_empty() or not RecruitState.ASSIGNABLE.has(get_state(id)) or _post(district) == null:
		return &""
	return district


## M14 §4G (F5, an addition to the contract): the districts a recruit could be sent to now (each post's
## open_conditions hold), in content order.
func informant_posts() -> Array[StringName]:
	var found: Array[StringName] = []
	var content := _city()
	if content == null:
		return found
	var view := GameState.world_view()
	for post: InformantPostData in content.posts:
		if post != null and ConditionEvaluator.all_met(post.open_conditions, view):
			found.append(post.district)
	return found


## Why `id` can't be sent to listen in `district` now, in words; empty when they can. An empty district (a recall) is
## always allowed.
func informant_problem(id: StringName, district: StringName) -> String:
	var recruit := find_recruit(id)
	if district.is_empty():
		return "" if recruit != null else InformantRules.NOT_A_RECRUIT
	var post := _post(district)
	var open := post != null and ConditionEvaluator.all_met(post.open_conditions, GameState.world_view())
	return InformantRules.problem(recruit, get_state(id), _informant(id), post, open, GameState.get_night(),
			display_name(id))


## M14 §4G (F5, an addition): what posting `id` to `district` would risk now, in words, before the player commits (the
## brief's "signalled in words beforehand"); empty when there is no such post.
func informant_risk(id: StringName, district: StringName) -> String:
	var post := _post(district)
	return InformantRules.risk(post, id, InformantRules.danger(post, GameState.world_view(), _politics()),
			display_name(id))


## M14 §4G (F5, an addition): a post's purpose and its name, for the dossier ("" when there is no such post).
func informant_purpose(district: StringName) -> String:
	var post := _post(district)
	return post.purpose if post != null else ""


func informant_place(district: StringName) -> String:
	var post := _post(district)
	return post.place_name if post != null else ""


## Sends `id` to listen in `district`; an empty district recalls them. OK (also when nothing changes), or
## ERR_UNAVAILABLE (see informant_problem). They report from the coming dawn on. A recruit planned for tonight's
## assignment is taken off it (NightCycle hears `changed`).
func assign_informant(id: StringName, district: StringName) -> Error:
	var problem := informant_problem(id, district)
	if not problem.is_empty():
		_refuse("assign_informant", id, problem, false)
		return ERR_UNAVAILABLE
	if district == informant_district(id) or not _entries.has(id):
		return OK
	var entries := _copy()
	entries[id][KEY_INFORMANT] = InformantRules.posted(_informant(id), district, GameState.get_night())
	_log("%s %s" % [id, "recalled" if district.is_empty() else "listens in %s" % district])
	_commit(entries)
	return OK


## What Adrian knows of `id`'s work as an informant, in words (the dossier's line), or empty.
func informant_status(id: StringName) -> String:
	var info := _informant(id)
	var district := informant_district(id)
	var post := _post(district)
	var threat := InformantRules.danger(post, GameState.world_view(), _politics()) if post != null else null
	var sheltered := post != null and _safe_districts().has(district)
	return InformantRules.status(info, post, _post(StringName(info[InformantRules.EXPOSED_DISTRICT])),
			GameState.get_night(), threat, sheltered, display_name(id),
			_post(StringName(info[InformantRules.WITHDRAWN_DISTRICT])))


## Dawn's informant step (DawnProcessor calls it after the political dawn, before run_dawn()): each posted informant,
## in registry order, is warned, sheltered or exposed, and reports (InformantRules.dawn_step). `politics` is the
## political state after this dawn; `safe_districts` the districts with a safehouse (Headquarters.safehouse_districts).
func run_informant_dawn(night: int, politics: PoliticsState,
		safe_districts: Array[StringName]) -> InformantRules.DawnResult:
	var result := InformantRules.DawnResult.new()
	var registry := _registry()
	var content := _city()
	if registry == null or content == null:
		return result
	var view := GameState.world_view()
	var entries := _copy()
	for recruit: RecruitData in registry.recruits:
		if recruit == null or informant_district(recruit.id).is_empty():
			continue
		var post := _post(informant_district(recruit.id))
		var step := InformantRules.dawn_step(_informant(recruit.id), recruit.id, post, content, night, view, politics,
				InformantRules.danger(post, view, politics), safe_districts.has(post.district), display_name(recruit.id))
		entries[recruit.id][KEY_INFORMANT] = step.info
		result.lines.append_array(step.lines)
		result.warnings.append_array(step.warnings)
		if step.intel and not post.family.is_empty() and not result.intel.has(post.family):
			result.intel.append(post.family)
		if not step.consequence.is_empty():
			result.consequences.append(step.consequence)
		_log("%s informant dawn in %s: %s" % [recruit.id, post.district,
				"exposed" if String(step.info[InformantRules.DISTRICT]).is_empty() else "listening"])
	_commit(entries)
	return result


## For the debug menu and tests, never content. A state the save check would refuse (RosterSection: for
## example transitioning without consent) is refused, so the debug menu can't make an unloadable save. Only a
## turning through the flow makes transitioning (lead decision W1): the debug menu may move a transitioning
## recruit on to active, never anyone else to transitioning or active, whatever consent is recorded.
func debug_set_state(id: StringName, state: StringName) -> void:
	var recruit := find_recruit(id)
	if recruit == null or not RecruitState.is_valid(state):
		push_error("Roster.debug_set_state(%s, %s): unknown recruit or state; nothing changed." % [id, state])
		return
	var current := get_state(id)
	if (state == RecruitState.TRANSITIONING and current != RecruitState.TRANSITIONING) \
			or (state == RecruitState.ACTIVE and current != RecruitState.TRANSITIONING and current != RecruitState.ACTIVE):
		push_error("Roster.debug_set_state(%s, %s): only a turning through the recruitment flow makes a recruit "
				% [id, state] + "transitioning, and only a transitioning one becomes active; nothing changed.")
		return
	if state == current:
		return
	var entries := _copy()
	if state == RecruitState.UNKNOWN:
		entries.erase(id)
	else:
		var reason := RecruitState.LOST_LEFT if state == RecruitState.LOST else &""
		entries[id] = _entry_with(entries.get(id, _new_entry(recruit)), state, reason)
		entries[id][KEY_WARNED] = bool(entries[id][KEY_WARNED]) and _may_be_warned(recruit, entries[id])
		var problem := RosterSection.entry_problem(recruit, _saved_entry(entries[id]), TRANSITION_NIGHTS)
		if not problem.is_empty():
			push_error("Roster.debug_set_state(%s, %s): %s; nothing changed." % [id, state, problem])
			return
	_log("%s debug state %s" % [id, state])
	_commit(entries)


func debug_set_loyalty(id: StringName, loyalty: int) -> void:
	if not _entries.has(id):
		push_error("Roster.debug_set_loyalty(%s): not a known recruit; nothing changed." % id)
		return
	var entries := _copy()
	entries[id][KEY_LOYALTY] = clampi(loyalty, 0, RecruitState.MAX_LOYALTY)
	_log("%s debug loyalty %d → %d" % [id, _entries[id][KEY_LOYALTY], entries[id][KEY_LOYALTY]])
	_commit(entries)


## Back to a new game: every recruit unknown. GameState.reset() calls it.
func reset() -> void:
	var none: Dictionary[StringName, Dictionary] = {}
	_commit(none)


## TDD §6.3. The `roster` section: {recruit_id: {state, loyalty, consent, turning_failed, nights_left,
## lost_reason, warned}}; unknown recruits are left out. Sorted by id, so the same state always writes the same file.
func to_save_data() -> Dictionary:
	var ids: Array[StringName] = []
	ids.assign(_entries.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var data: Dictionary = {}
	for id: StringName in ids:
		data[String(id)] = _saved_entry(_entries[id])
	return data


## "" when `data` is a valid section, or why not. Changes nothing. Strict (RosterSection).
func validate_save_data(data: Dictionary) -> String:
	return RosterSection.problem(data, _registry(), TRANSITION_NIGHTS)


## Resets, then loads `data`. A section validate_save_data() refuses is reported and changes nothing.
func load_save_data(data: Dictionary) -> void:
	var problem := validate_save_data(data)
	if not problem.is_empty():
		push_error("Roster.load_save_data(): %s; nothing changed." % problem)
		return
	var entries: Dictionary[StringName, Dictionary] = {}
	for id: Variant in data:
		var saved: Dictionary = data[id]
		entries[StringName(id)] = {
			KEY_STATE: StringName(saved[KEY_STATE]),
			KEY_LOYALTY: int(saved[KEY_LOYALTY]),
			KEY_CONSENT: bool(saved[KEY_CONSENT]),
			KEY_TURNING_FAILED: bool(saved[KEY_TURNING_FAILED]),
			KEY_NIGHTS_LEFT: int(saved[KEY_NIGHTS_LEFT]),
			KEY_LOST_REASON: StringName(saved[KEY_LOST_REASON]),
			KEY_WARNED: bool(saved[KEY_WARNED]),
		}
		if saved.has(KEY_INFORMANT):
			entries[StringName(id)][KEY_INFORMANT] = InformantRules.read(saved[KEY_INFORMANT])
	_commit(entries)


static func _story_allows(current: StringName, state: StringName) -> bool:
	if current == state:
		return true
	match current:
		RecruitState.UNKNOWN:
			return true
		RecruitState.MET:
			return state != RecruitState.MET
		RecruitState.CANDIDATE:
			return state == RecruitState.REFUSED
		RecruitState.REFUSED:
			return state == RecruitState.CANDIDATE
	return false


## `id`'s informant record (InformantRules.blank() when never posted). A copy.
func _informant(id: StringName) -> Dictionary:
	return InformantRules.complete(_entries[id].get(KEY_INFORMANT, {}) if _entries.has(id) else {})


func _post(district: StringName) -> InformantPostData:
	var content := _city() if not district.is_empty() else null
	return content.find_post(district) if content != null else null


func _city() -> CityContent:
	if city == null and not _city_checked:
		_city_checked = true
		city = CityContent.load_default()
	return city


func _politics() -> PoliticsState:
	if factions == null and is_inside_tree():
		factions = get_node_or_null(^"/root/Factions")
	return factions.call(&"state") as PoliticsState if factions != null and factions.has_method(&"state") else null


func _safe_districts() -> Array[StringName]:
	var hq := _headquarters()
	var found: Array[StringName] = []
	if hq != null and hq.has_method(&"safehouse_districts"):
		found.assign(hq.call(&"safehouse_districts"))
	return found


## A flow is passing this very call (RecruitmentFlow.is_acting); anything else is refused and reported.
func _flow_acting(flow: RefCounted, id: StringName, action: StringName, method: String) -> bool:
	var recruitment := flow as RecruitmentFlow
	if recruitment != null and recruitment.is_acting(id, action):
		return true
	_refuse(method, id, "not called by the recruitment flow", true)
	return false


## "" when `record` is a genuine, unused consent record for `id`, made by its flow after the disclosure.
func _record_problem(id: StringName, record: RecruitmentFlow.ConsentRecord) -> String:
	if record == null:
		return "no consent record from the recruitment flow"
	if record.recruit_id != id:
		return "the consent record is for '%s'" % record.recruit_id
	if record.used:
		return "the consent record was already used"
	if record.flow == null or not record.flow.issued(record):
		return "the consent record was not issued by a recruitment flow"
	if record.disclosed_at <= 0 or record.made_at <= record.disclosed_at:
		return "the consent record was not made after the disclosure"
	return ""


func _refuse(method: String, id: StringName, why: String, loud: bool) -> void:
	var message := "Roster.%s(%s): %s; nothing changed." % [method, id, why]
	if loud:
		push_error(message)
	else:
		push_warning(message)


func _new_entry(recruit: RecruitData) -> Dictionary:
	return {KEY_STATE: RecruitState.UNKNOWN, KEY_LOYALTY: _start_loyalty(recruit), KEY_CONSENT: false,
			KEY_TURNING_FAILED: false, KEY_NIGHTS_LEFT: 0, KEY_LOST_REASON: &"", KEY_WARNED: false}


## `entry` (a copy) in `state`, with the nights and lost reason that state has.
func _entry_with(entry: Dictionary, state: StringName, reason: StringName = &"") -> Dictionary:
	var changed_entry := entry.duplicate()
	changed_entry[KEY_STATE] = state
	changed_entry[KEY_NIGHTS_LEFT] = TRANSITION_NIGHTS if state == RecruitState.TRANSITIONING else 0
	changed_entry[KEY_LOST_REASON] = reason if state == RecruitState.LOST else &""
	return changed_entry


static func _saved_entry(entry: Dictionary) -> Dictionary:
	var saved := {KEY_STATE: String(entry[KEY_STATE]), KEY_LOYALTY: entry[KEY_LOYALTY], KEY_CONSENT: entry[KEY_CONSENT],
			KEY_TURNING_FAILED: entry[KEY_TURNING_FAILED], KEY_NIGHTS_LEFT: entry[KEY_NIGHTS_LEFT],
			KEY_LOST_REASON: String(entry[KEY_LOST_REASON]), KEY_WARNED: entry[KEY_WARNED]}
	# M14 §4G (F5): only once they were ever posted, so a save without informants is written exactly as before.
	if entry.has(KEY_INFORMANT) and not InformantRules.is_blank(entry[KEY_INFORMANT]):
		saved[KEY_INFORMANT] = InformantRules.complete(entry[KEY_INFORMANT])
	return saved


static func _start_loyalty(recruit: RecruitData) -> int:
	return clampi(recruit.start_loyalty, 0, RecruitState.MAX_LOYALTY)


func _copy() -> Dictionary[StringName, Dictionary]:
	var entries: Dictionary[StringName, Dictionary] = {}
	for id: StringName in _entries:
		entries[id] = _entries[id].duplicate()
	return entries


## Every change goes through here, so `changed` is sent once when anything differs and never when nothing does.
## A warning no longer true (left wavering, or no longer able to betray) is cleared here, on every path.
func _commit(entries: Dictionary[StringName, Dictionary]) -> void:
	for id: StringName in entries:
		if bool(entries[id][KEY_WARNED]):
			var recruit := find_recruit(id)
			entries[id][KEY_WARNED] = recruit != null and _may_be_warned(recruit, entries[id])
		# M14 §4G (F5): only someone who has joined listens; turned, lost or anything else recalls them at once.
		if entries[id].has(KEY_INFORMANT) and not RecruitState.ASSIGNABLE.has(entries[id][KEY_STATE]) \
				and not String((entries[id][KEY_INFORMANT] as Dictionary).get(InformantRules.DISTRICT, "")).is_empty():
			entries[id][KEY_INFORMANT] = InformantRules.posted(entries[id][KEY_INFORMANT], &"", 0)
	if entries == _entries:
		return
	_entries = entries
	changed.emit()


## A defector who could betray (recruited or active) and is wavering: what `warned` may be true for.
static func _may_be_warned(recruit: RecruitData, entry: Dictionary) -> bool:
	return recruit.kind == RecruitData.Kind.DEFECTOR and BetrayalRules.CAN_BETRAY.has(entry[KEY_STATE]) \
			and RecruitState.band_of(entry[KEY_LOYALTY]) == RecruitState.WAVERING


func _name_of(recruit: RecruitData) -> String:
	if character_registry == null and ResourceLoader.exists(CharacterRegistry.PATH):
		character_registry = load(CharacterRegistry.PATH) as CharacterRegistry
	var character: CharacterData = character_registry.find(recruit.character) if character_registry != null else null
	return character.display_name if character != null and not character.display_name.is_empty() else String(recruit.id)


func _phase() -> StringName:
	var cycle := _night_cycle()
	return StringName(cycle.call(&"get_phase")) if cycle != null else &""


func _location() -> StringName:
	var cycle := _night_cycle()
	return StringName(cycle.call(&"get_location")) if cycle != null and cycle.has_method(&"get_location") else &""


func _night_cycle() -> Node:
	if night_cycle == null and is_inside_tree():
		night_cycle = get_node_or_null(NIGHT_CYCLE_PATH)
	return night_cycle


func _headquarters() -> HeadquartersScript:
	if headquarters == null and is_inside_tree():
		headquarters = get_node_or_null(^"/root/Headquarters") as HeadquartersScript
	return headquarters


func _registry() -> RecruitRegistry:
	if recruit_registry == null:
		recruit_registry = _load(RecruitRegistry.PATH, "recruit registry") as RecruitRegistry
	return recruit_registry


func _rules() -> LoyaltyRuleTable:
	if loyalty_rules == null:
		loyalty_rules = _load(LoyaltyRuleTable.PATH, "loyalty rule table") as LoyaltyRuleTable
	return loyalty_rules


## The resource at `path`, or null; a missing file is reported once per path. (A file of the wrong type
## loads, and the caller's cast gives null: the content lint catches that.)
func _load(path: String, what: String) -> Resource:
	if ResourceLoader.exists(path):
		return load(path)
	if not _reported.has(path):
		_reported[path] = true
		push_error("Roster: no %s at '%s'." % [what, path])
	return null


func _log(message: String) -> void:
	if OS.is_debug_build():
		print("[roster] %s" % message)

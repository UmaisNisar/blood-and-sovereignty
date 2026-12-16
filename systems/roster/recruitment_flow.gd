class_name RecruitmentFlow
extends RefCounted
## The recruitment flow (GDD §10.5, TDD §10; M10 plan E5, E6): the **only** path to Roster.recruit(),
## Roster.record_consent() and Roster.turn(). The recruitment screen holds one; dialogue, consequences and
## the story bridge never do (the dialogue lint forbids it), and no StoryEffectData type records consent.
##
## Informed consent (Q-10, Q-53, a fixed point): disclosure(id) shows what turning means (the established
## "the hunger, the sunlight, the risk, the war they are joining"), Q-09's failed-turning outcome in plain
## words and the recruit's own `turning_risk_text`. Only after it may ask_consent(id) ask; the candidate
## agrees only if their authored `consent_conditions` hold. Only then is a ConsentRecord made, and the Roster
## accepts it only from the flow that made it, for that recruit, made after that disclosure, once.
##
## Consent must be **current** (lead decision, M10): every turning attempt goes disclosure(id) →
## ask_consent(id) → turn(id) in the same flow. Asking again is always allowed (also when consent is already
## recorded): if they agree, the new consent replaces the old; if they decline, the recorded consent is
## withdrawn (Roster.withdraw_consent). turn() refuses unless this flow's own ask got their agreement, and the
## agreement is used up by the turning (success or failure); a consent left from an earlier flow, or from
## before a declined ask, never turns anyone. Asking uses up the disclosure, so asking again needs it again.
##
## Every call that refuses sets `last_problem` (words for the screen) and changes nothing.

## Proof, for Roster.record_consent(), that this flow disclosed the risks and the candidate agreed. Only
## ask_consent() makes one that the Roster accepts: a record the flow didn't issue is refused.
class ConsentRecord extends RefCounted:
	var recruit_id: StringName = &""
	var flow: RecruitmentFlow = null
	## The flow's step counter at the disclosure and when the record was made: made_at > disclosed_at > 0.
	var disclosed_at: int = 0
	var made_at: int = 0
	var used: bool = false


const ACTION_RECRUIT := &"recruit"
const ACTION_TURN := &"turn"
const ACTION_WITHDRAW := &"withdraw_consent"
## The established description (GDD §10.5) and Q-09's failed-turning outcome, in the order shown.
const DISCLOSURE_TERMS := "You tell them plainly what turning means: the hunger, the sunlight, the risk, " \
		+ "the war they are joining."
const DISCLOSURE_FAILURE := "Turning is not certain. If it fails, they live and stay human, and they can " \
		+ "never be turned again."
## Shown instead of DISCLOSURE_FAILURE when one of the recruit's `turning_fails_if` already holds: the
## authored result is known, so the disclosure says so (owner's M10 closure fix).
const DISCLOSURE_KNOWN_FAILURE := "As things stand, this turning will fail. They would live and stay human, " \
		+ "and they could never be turned again."
const ROSTER_PATH := ^"/root/Roster"

## Why the last refused call refused, in words; "" after a call that went through.
var last_problem: String = ""

## The Roster autoload unless a test passes another.
var _roster: Node = null
## Each call's step, so a record can prove it came after the disclosure.
var _step: int = 0
## Recruit id → the step of its disclosure, until it is asked.
var _disclosed: Dictionary[StringName, int] = {}
## The records this flow issued that the Roster has not used yet.
var _issued: Array[ConsentRecord] = []
## The recruits who agreed to this flow's own ask, not yet turned (turn() needs it: consent is current).
var _agreed: Dictionary[StringName, bool] = {}
## The recruit and action this flow is passing to the Roster right now (Roster.is_acting checks it).
var _acting_id: StringName = &""
var _acting_action: StringName = &""


func _init(roster: Node = null) -> void:
	_roster = roster
	if _roster == null:
		var tree := Engine.get_main_loop() as SceneTree
		_roster = tree.root.get_node_or_null(ROSTER_PATH) if tree != null else null


## "" when `id` can be recruited now, or why not.
func recruit_problem(id: StringName) -> String:
	return str(_roster.call(&"recruit_problem", id)) if _roster != null else "There is no roster."


## candidate → recruited, when their recruit_conditions hold. OK, or the Roster's error.
func recruit(id: StringName) -> Error:
	return _act(id, ACTION_RECRUIT, recruit_problem(id))


## What turning means, Q-09's failed-turning outcome (or, when a `turning_fails_if` already holds, that this
## turning will fail) and the recruit's own risk, as lines to show before they are asked. Empty (and `last_problem` set) for someone who can't be asked; nothing is disclosed then.
func disclosure(id: StringName) -> PackedStringArray:
	var lines := PackedStringArray()
	var problem := _consent_problem(id)
	if not problem.is_empty():
		return _refuse_lines(problem)
	var recruit := _recruit(id)
	_step += 1
	_disclosed[id] = _step
	last_problem = ""
	lines.append(DISCLOSURE_TERMS)
	lines.append(DISCLOSURE_KNOWN_FAILURE if TurningRules.fails(recruit, _view()) else DISCLOSURE_FAILURE)
	if not recruit.turning_risk_text.strip_edges().is_empty():
		lines.append(recruit.turning_risk_text.strip_edges())
	return lines


func was_disclosed(id: StringName) -> bool:
	return _disclosed.has(id)


## Asks for informed consent, after disclosure(id). They agree only if their consent_conditions hold; then
## the consent is recorded (replacing any earlier one). OK; ERR_UNAUTHORIZED (not disclosed first);
## ERR_UNAVAILABLE (they can't be asked, or they decline: any recorded consent is withdrawn); or the
## Roster's refusal. Asking uses up the disclosure.
func ask_consent(id: StringName) -> Error:
	if not _disclosed.has(id):
		last_problem = "They must be told what turning means before they are asked."
		return ERR_UNAUTHORIZED
	var disclosed_at: int = _disclosed[id]
	_disclosed.erase(id)
	_agreed.erase(id)
	var problem := _consent_problem(id)
	if not problem.is_empty():
		last_problem = problem
		return ERR_UNAVAILABLE
	var recruit := _recruit(id)
	if not ConditionEvaluator.all_met(recruit.consent_conditions, _view()):
		if bool(_roster.call(&"has_consent", id)):
			_act(id, ACTION_WITHDRAW, "")
		last_problem = "They decline."
		return ERR_UNAVAILABLE
	_step += 1
	var record := ConsentRecord.new()
	record.recruit_id = id
	record.flow = self
	record.disclosed_at = disclosed_at
	record.made_at = _step
	_issued.append(record)
	var result: Error = _roster.call(&"record_consent", id, record)
	_issued.erase(record)
	if result == OK:
		_agreed[id] = true
	last_problem = "" if result == OK else "The consent could not be recorded."
	return result


## True when `id` agreed to this flow's own ask and hasn't been turned since: what turn() needs.
func has_current_consent(id: StringName) -> bool:
	return _agreed.has(id)


## "" when `id` can be turned now, or why not (TurningRules; then: asked by this flow).
func turning_problem(id: StringName) -> String:
	if _roster == null:
		return "There is no roster."
	var problem := str(_roster.call(&"turning_problem", id))
	if problem.is_empty() and not _agreed.has(id):
		return "They must be told what turning means and asked again, now."
	return problem


## Turns `id` (Roster.turn), after this flow's disclosure and ask: OK (turned, now transitioning),
## ERR_CANT_CREATE (the authored result: it failed; they stay human and alive, never turnable again), or why
## it couldn't start (ERR_UNAVAILABLE). Either result uses up the agreement.
func turn(id: StringName) -> Error:
	var result := _act(id, ACTION_TURN, turning_problem(id))
	if result == OK or result == ERR_CANT_CREATE:
		_agreed.erase(id)
	if result == ERR_CANT_CREATE:
		last_problem = "The turning failed. They live, and stay human; they can never be turned again."
	return result


## For the Roster: this flow is passing `action` for `id` to it right now.
func is_acting(id: StringName, action: StringName) -> bool:
	return not id.is_empty() and id == _acting_id and action == _acting_action


## For the Roster: `record` is one this flow issued and the Roster hasn't used.
func issued(record: ConsentRecord) -> bool:
	return record != null and _issued.has(record)


func _act(id: StringName, action: StringName, problem: String) -> Error:
	if _roster == null:
		last_problem = "There is no roster."
		return ERR_UNCONFIGURED
	if not problem.is_empty():
		last_problem = problem
		return ERR_UNAVAILABLE
	_acting_id = id
	_acting_action = action
	var result: Error = _roster.call(action, id, self)
	_acting_id = &""
	_acting_action = &""
	last_problem = "" if result == OK else "It could not be done."
	return result


## "" when `id` may be told about turning and asked: a HUMAN who can be turned, recruited, never failed,
## whether or not a consent is recorded already (consent must be current).
func _consent_problem(id: StringName) -> String:
	if _roster == null:
		return "There is no roster."
	var recruit := _recruit(id)
	if recruit == null:
		return "There is no such recruit."
	if recruit.kind != RecruitData.Kind.HUMAN:
		return "They are already a vampire."
	if not recruit.can_be_turned:
		return "Turning is not something they will ever be offered."
	if bool(_roster.call(&"turning_failed", id)):
		return "Their turning failed. They can never be turned again."
	if StringName(_roster.call(&"get_state", id)) != RecruitState.RECRUITED:
		return "Only a recruit who has joined you can be asked."
	return ""


func _refuse_lines(problem: String) -> PackedStringArray:
	last_problem = problem
	return PackedStringArray()


func _recruit(id: StringName) -> RecruitData:
	return _roster.call(&"find_recruit", id) as RecruitData if _roster != null else null


func _view() -> WorldView:
	return GameState.world_view()

extends RefCounted
## QA M11 (test harness, not game code): the headless balance run (TDD §11; M11 plan stage 5). Pure: no
## autoload is read or changed. It loads the real politics content, the real consequence registry and the real
## operation registry, and plays a scripted strategy for a number of nights. Each night:
## 1. the strategy picks an operation (the first in its cycle whose authored requirements hold on tonight's story
##    flags, else its fallback) and the script fixes the result (RESULTS, by night; never random);
## 2. the outcome's notoriety is added (0 … Headquarters.MAX_NOTORIETY, no decay, as in the game), its
##    consequence's story effects change the flags now and its political parts are queued by id, as GameState
##    and Factions do;
## 3. PoliticsDawn.run with that queue (resolved from the registry, as Factions._resolved_queue does);
## 4. the fired events' consequences change the flags and queue their political parts for the next dawn.
## Operation repeatability is ignored on purpose: the run stresses the rules with the real consequences every
## night. Every night keeps the state before, the canonical snapshot after, the report and a step-by-step
## reconstruction of the dawn in TDD §8.3's order (the dawn-order oracle), plus an independent F8 oracle for
## vacancy delays and replacement types (written from the plan's text, not by calling Recovery).

const OPS_PATH := "res://content/operations/operation_registry.tres"
const MAX_NOTORIETY := 100
const MAX_NIGHT := 99999

const VIOLENT := &"all_violent"
const POLITICAL := &"all_political"
const MIXED := &"mixed"
const STRATEGIES: Array[StringName] = [VIOLENT, POLITICAL, MIXED]
const NIGHTS := 60

const WATCH := &"op_demo_watch_draven"
const BLACKMAIL := &"op_demo_lieutenant_blackmail"
const AMBUSH := &"op_demo_lieutenant_ambush"
const TURN := &"op_demo_lieutenant_turn_soldiers"
const FRAME := &"op_demo_frame_morvane"
const STRIKE := &"op_demo_strike_morvane_head"
const LIEUTENANT := &"kf_demo_lieutenant"
const RETALIATES := &"fe_demo_draven_retaliates"
const INVESTIGATES := &"fe_demo_draven_investigates"

## The strategies' cycles (one operation a night) and the operation used when the cycle's is unavailable.
const PLANS: Dictionary[StringName, Array] = {
	VIOLENT: [AMBUSH, STRIKE],
	POLITICAL: [WATCH, BLACKMAIL, FRAME, TURN],
	MIXED: [WATCH, AMBUSH, FRAME, STRIKE, TURN, BLACKMAIL],
}
const FALLBACK: Dictionary[StringName, StringName] = {VIOLENT: STRIKE, POLITICAL: WATCH, MIXED: FRAME}
## The Map room (excellent intelligence with reliable) from this night on; -1 never.
const MAP_ROOM_FROM: Dictionary[StringName, int] = {VIOLENT: -1, POLITICAL: 0, MIXED: 10}
## The deterministic result script, by night.
const RESULTS: Array[StringName] = [&"success", &"partial", &"success", &"failure", &"partial"]


## One night of a run.
class Night:
	var night: int = 0
	var operation: StringName = &""
	var result: StringName = &""
	var queued_ids: Array[StringName] = []
	var input: PoliticsDawnInput = null
	var before: PoliticsState = null
	var after: PoliticsState = null
	var snapshot: String = ""
	var report: PoliticsReport = null
	## TDD §8.3 order rebuilt from the pure steps (queue, attribution, turn, recovery, crises, harm, rumours).
	var rebuilt_snapshot: String = ""
	var rebuilt_report: String = ""
	## The same steps with the family turn moved before the queue (the oracle's negative control).
	var wrong_order_snapshot: String = ""
	## The state after the queue and attribution (what the family turn must have seen).
	var mid: PoliticsState = null
	var problems: PackedStringArray = PackedStringArray()

	func report_key() -> String:
		return JSON.stringify([report.all_lines(), report.fired_events, report.consequences, report.tags])


class Run:
	var strategy: StringName = &""
	var nights: Array[Night] = []
	## "night N: problem" for every invariant or oracle problem.
	var problems: PackedStringArray = PackedStringArray()
	## The save round trip's problem ("" when none or not done).
	var round_trip_problem: String = ""
	var tags: Array[StringName] = []

	func snapshots() -> PackedStringArray:
		var all := PackedStringArray()
		for n: Night in nights:
			all.append(n.snapshot)
		return all

	func report_keys() -> PackedStringArray:
		var all := PackedStringArray()
		for n: Night in nights:
			all.append(n.report_key())
		return all

	func last() -> PoliticsState:
		return (nights.back() as Night).after if not nights.is_empty() else null


var content: PoliticsContent = null
var consequences: ConsequenceRegistry = null
var operations: OperationRegistry = null


func _init() -> void:
	content = load(PoliticsContent.PATH) as PoliticsContent
	consequences = load(ConsequenceRegistry.PATH) as ConsequenceRegistry
	operations = load(OPS_PATH) as OperationRegistry


static func canonical(state: PoliticsState) -> String:
	return JSON.stringify(state.snapshot(), "", true)


## Plays `strategy` for `nights` nights (from night 0). With `round_trip_after` ≥ 0, after that night's dawn the
## state and the pending queue go through FactionsSection → JSON text → back before the run continues.
func run(strategy: StringName, nights: int = NIGHTS, round_trip_after: int = -1) -> Run:
	var played := Run.new()
	played.strategy = strategy
	var state := PoliticsState.start(content)
	var flags: Dictionary[StringName, bool] = {}
	var notoriety: int = 0
	var carried: Array[Dictionary] = []
	for night: int in nights:
		var n := Night.new()
		n.night = night
		var operation := _pick(strategy, night, _view(flags))
		n.operation = operation.id if operation != null else &""
		n.result = RESULTS[night % RESULTS.size()]
		var queue: Array[Dictionary] = carried.duplicate(true)
		carried.clear()
		var outcome := _outcome(operation, n.result)
		if outcome != null:
			notoriety = clampi(notoriety + outcome.notoriety, 0, MAX_NOTORIETY)
			if not outcome.consequence.is_empty():
				_apply_consequence(outcome.consequence, n.operation, night, flags, queue)
		for entry: Dictionary in queue:
			n.queued_ids.append(StringName(entry["consequence"]))
		n.input = PoliticsDawnInput.new()
		n.input.night = night
		n.input.notoriety = notoriety
		n.input.map_room = MAP_ROOM_FROM[strategy] >= 0 and night >= MAP_ROOM_FROM[strategy]
		n.input.view = _view(flags)
		n.input.queued = _resolve(queue)
		n.before = state.duplicate_state()
		n.report = PoliticsDawn.run(state, content, n.input)
		n.after = state.duplicate_state()
		n.snapshot = canonical(state)
		_rebuild(n)
		for id: StringName in n.report.consequences:
			_apply_consequence(id, Politics.TAG_SOURCE, night, flags, carried)
		played.tags.append_array(n.report.tags)
		_check(n)
		for problem: String in n.problems:
			played.problems.append("night %d: %s" % [night, problem])
		played.nights.append(n)
		if night == round_trip_after:
			var data := FactionsSection.to_data(state, carried)
			var parsed: Variant = JSON.parse_string(JSON.stringify(data))
			if not parsed is Dictionary:
				played.round_trip_problem = "the section did not parse back from JSON"
				break
			played.round_trip_problem = FactionsSection.problem(parsed as Dictionary, content, consequences, MAX_NIGHT)
			if not played.round_trip_problem.is_empty():
				break
			state = FactionsSection.read_state(parsed as Dictionary, content)
			carried = FactionsSection.read_queue(parsed as Dictionary, consequences)
			if canonical(state) != n.snapshot:
				played.round_trip_problem = "the state read back differs from the state saved"
				break
	return played


# --- The script ------------------------------------------------------------------------------------------

func _pick(strategy: StringName, night: int, view: WorldView) -> OperationData:
	var cycle: Array = PLANS[strategy]
	var operation := operations.find(StringName(cycle[night % cycle.size()]))
	if operation != null and ConditionEvaluator.all_met(operation.requirements, view):
		return operation
	return operations.find(FALLBACK[strategy])


static func _outcome(operation: OperationData, result: StringName) -> OutcomeData:
	if operation == null:
		return null
	for outcome: OutcomeData in operation.outcomes:
		if outcome != null and outcome.result == result:
			return outcome
	return null


## The consequence's story flags now; its political parts queued (as GameState → Factions.queue_consequence).
func _apply_consequence(id: StringName, source: StringName, night: int, flags: Dictionary[StringName, bool],
		queue: Array[Dictionary]) -> void:
	var bundle := consequences.find(id)
	if bundle == null:
		push_error("balance: no consequence %s" % id)
		return
	for effect: StoryEffectData in bundle.story_effects:
		if effect.type == StoryEffectData.Type.SET_FLAG:
			flags[effect.subject] = true
		elif effect.type == StoryEffectData.Type.CLEAR_FLAG:
			flags.erase(effect.subject)
	if not bundle.political_effects.is_empty() or not bundle.harm.is_empty():
		queue.append({"consequence": id, "source": source, "night": night})


func _resolve(queue: Array[Dictionary]) -> Array[Dictionary]:
	var resolved: Array[Dictionary] = []
	for entry: Dictionary in queue:
		var bundle := consequences.find(StringName(entry["consequence"]))
		if bundle != null:
			resolved.append({"source": entry["source"], "effects": bundle.political_effects, "harm": bundle.harm})
	return resolved


static func _view(flags: Dictionary[StringName, bool]) -> WorldView:
	var ids: Array[StringName] = []
	ids.assign(flags.keys())
	var none: Dictionary[StringName, StringName] = {}
	return WorldView.of(ids, none, [])


# --- Oracles ---------------------------------------------------------------------------------------------

## TDD §8.3 steps 2b–6 rebuilt from the public pure steps on a copy of `before`, in the plan's order; and the
## same with the family turn first (negative control).
func _rebuild(n: Night) -> void:
	var s := n.before.duplicate_state()
	var r := PoliticsReport.new()
	_queue_step(s, n, r)
	Attribution.investigate(s, content, n.night, r)
	n.mid = s.duplicate_state()
	FamilyTurn.fire(s, content, n.input, FamilyTurn.pick(s, content, n.input), r)
	_tail(s, n, r)
	n.rebuilt_snapshot = canonical(s)
	n.rebuilt_report = JSON.stringify([r.all_lines(), r.fired_events, r.consequences, r.tags])
	var w := n.before.duplicate_state()
	var wr := PoliticsReport.new()
	FamilyTurn.fire(w, content, n.input, FamilyTurn.pick(w, content, n.input), wr)
	_queue_step(w, n, wr)
	Attribution.investigate(w, content, n.night, wr)
	_tail(w, n, wr)
	n.wrong_order_snapshot = canonical(w)


func _queue_step(s: PoliticsState, n: Night, r: PoliticsReport) -> void:
	for entry: Dictionary in n.input.queued:
		var effects: Array[PoliticalEffectData] = []
		effects.assign(entry.get("effects", []))
		PoliticalEffectApplier.apply(s, content, effects, n.night, r)
		for harm: Variant in entry.get("harm", []):
			r.tags.append_array(CivilianHarmRules.apply(s, harm as HarmEventData))


func _tail(s: PoliticsState, n: Night, r: PoliticsReport) -> void:
	var informed := func(family: StringName) -> bool:
		return IntelAssessment.tier(s, family, n.night, n.input.map_room) != Politics.LIMITED
	Recovery.run(s, content, n.night, n.before, r, informed)
	Crises.update(s, content, n.night, n.before, r, informed)
	CivilianHarmRules.update_band(s, r)
	for rumour: RumourData in PoliticsDawn.rumours(s, content, n.input):
		s.rumour_nights[rumour.id] = n.night
		r.rumours.append(rumour.text)


## Per-night checks: Q-46 invariants, no digit in any report line, the order oracle, the F8 oracles.
func _check(n: Night) -> void:
	n.problems.append_array(Crises.invariant_problems(n.after, content))
	for line: String in n.report.all_lines():
		if RegEx.create_from_string("\\d").search(line) != null:
			n.problems.append("a report line shows a digit: %s" % line)
	if n.rebuilt_snapshot != n.snapshot or n.rebuilt_report != n.report_key():
		n.problems.append("PoliticsDawn.run differs from TDD §8.3's order rebuilt step by step")
	var figure := content.find_figure(LIEUTENANT)
	if figure == null:
		return
	var was := n.before.figure_state(LIEUTENANT)
	var now := n.after.figure_state(LIEUTENANT)
	if was != Politics.FIGURE_VACANT and now == Politics.FIGURE_VACANT:
		var expected := expected_delay(n)
		var actual := int(n.after.figures[LIEUTENANT].get(PoliticsState.KEY_NIGHTS_LEFT, -1))
		if expected != actual:
			n.problems.append("the vacancy lasts %d dawns; F8 predicts %d" % [actual, expected])
	if was == Politics.FIGURE_VACANT and now != Politics.FIGURE_VACANT:
		var predicted := expected_replacement(n)
		var got := StringName(n.after.figures[LIEUTENANT].get(PoliticsState.KEY_REPLACEMENT, &""))
		if predicted != got:
			n.problems.append("the post was filled %s; F8 predicts %s" % [got, predicted])


## F8 (plan text): the figure's delay, one night shorter at Resources ≥ 4, one longer at Stability ≤ 1, at least
## 1, read just after the killing's losses. Rebuilt by applying tonight's queued effects in order on a copy.
func expected_delay(n: Night) -> int:
	var s := n.before.duplicate_state()
	var figure := content.find_figure(LIEUTENANT)
	for entry: Dictionary in n.input.queued:
		for effect: PoliticalEffectData in entry.get("effects", []):
			var single: Array[PoliticalEffectData] = [effect]
			var removes := effect.type == PoliticalEffectData.Type.REMOVE_FIGURE and effect.subject == LIEUTENANT \
					and s.figure_state(LIEUTENANT) != Politics.FIGURE_VACANT
			PoliticalEffectApplier.apply(s, content, single, n.night)
			if removes:
				var delay := figure.replacement_delay_nights
				if s.attribute(figure.family, Politics.RESOURCES) >= 4:
					delay -= 1
				if s.attribute(figure.family, Politics.STABILITY) <= 1:
					delay += 1
				return maxi(1, delay)
	return -1


## F8 (plan text): the first that applies of less competent (Resources ≤ 1), more aggressive (standing hostile or
## at war, or the Butcher known), politically vulnerable (Stability ≤ 1, or the figure was compromised), like for
## like; judged after the family turn, once the disruptions due tonight have come back.
func expected_replacement(n: Night) -> StringName:
	var s := n.mid.duplicate_state()
	FamilyTurn.fire(s, content, n.input, FamilyTurn.pick(s, content, n.input), PoliticsReport.new())
	var family := content.find_figure(LIEUTENANT).family
	var counted: int = n.before.family(family).get(PoliticsState.KEY_DISRUPTIONS, []).size()
	var disruptions: Array = s.family(family).get(PoliticsState.KEY_DISRUPTIONS, [])
	for i: int in mini(counted, disruptions.size()):
		var d: Dictionary = disruptions[i]
		if int(d.get("nights_left", 0)) - 1 <= 0:
			var name := StringName(d.get("attribute", &""))
			s.set_attribute(family, name, s.attribute(family, name) + int(d.get("amount", 0)))
	var was_compromised := bool(s.figures[LIEUTENANT].get(PoliticsState.KEY_WAS_COMPROMISED, false))
	if s.attribute(family, Politics.RESOURCES) <= 1:
		return Politics.LESS_COMPETENT
	if s.standing(family) in [Politics.STANDING_HOSTILE, Politics.AT_WAR] \
			or int(s.reputation.get(Politics.BUTCHER, 0)) >= Politics.KNOWN_FROM:
		return Politics.MORE_AGGRESSIVE
	if s.attribute(family, Politics.STABILITY) <= 1 or was_compromised:
		return Politics.POLITICALLY_VULNERABLE
	return Politics.LIKE_FOR_LIKE


# --- Summary ---------------------------------------------------------------------------------------------

## Compact lines for the report: final attributes (Mil/Inf/Int/Res/Stab), standing, head generation; relations;
## reputations and harm; crises seen (family: crisis × dawns); events fired; successions and refills.
func summary(played: Run) -> PackedStringArray:
	var lines := PackedStringArray()
	var last := played.last()
	lines.append("BALANCE %s, %d nights" % [played.strategy, played.nights.size()])
	for family: StringName in Politics.FAMILIES:
		var values := PackedStringArray()
		for name: StringName in Politics.ATTRIBUTES:
			values.append(str(last.attribute(family, name)))
		var head: Dictionary = last.family(family).get(PoliticsState.KEY_HEAD, {})
		lines.append("BALANCE   %-14s %s  standing %-8s head gen %d  min-ever %s" % [content.family_name(family),
				"/".join(values), last.standing(family), int(head.get(PoliticsState.KEY_GENERATION, 0)),
				_min_ever(played, family)])
	var relations := PackedStringArray()
	for key: String in last.relations:
		relations.append("%s %s" % [key.replace("family_", ""), last.relations[key]])
	lines.append("BALANCE   relations: %s" % ", ".join(relations))
	var reps := PackedStringArray()
	for id: StringName in Politics.REPUTATIONS:
		reps.append("%s %d (%s)" % [id, ReputationRules.value(last, id), ReputationRules.level(last, id)])
	lines.append("BALANCE   reputation: %s; harm %d (%s); tags %s" % [", ".join(reps), last.civilian_harm,
			last.harm_band, _counts(played.tags)])
	var crises: Dictionary = {}
	var events: Array[StringName] = []
	var refills := PackedStringArray()
	var successions := 0
	for n: Night in played.nights:
		events.append_array(n.report.fired_events)
		for family: StringName in Politics.FAMILIES:
			for crisis: Variant in n.after.crises_of(family):
				var key := "%s:%s" % [String(family).replace("family_", ""), crisis]
				crises[key] = int(crises.get(key, 0)) + 1
			if n.before.head_state(family) != Politics.HEAD_SUCCESSION \
					and n.after.head_state(family) == Politics.HEAD_SUCCESSION:
				successions += 1
		if n.before.figure_state(LIEUTENANT) == Politics.FIGURE_VACANT \
				and n.after.figure_state(LIEUTENANT) != Politics.FIGURE_VACANT:
			refills.append("n%d %s" % [n.night, n.after.figures[LIEUTENANT].get(PoliticsState.KEY_REPLACEMENT, &"")])
	var crisis_parts := PackedStringArray()
	for key: Variant in crises:
		crisis_parts.append("%s x%d" % [key, crises[key]])
	lines.append("BALANCE   crises (dawns): %s" % (", ".join(crisis_parts) if not crisis_parts.is_empty() else "none"))
	lines.append("BALANCE   events: %s" % _counts(events))
	lines.append("BALANCE   successions started: %d; refills: %s" % [successions,
			", ".join(refills) if not refills.is_empty() else "none"])
	return lines


static func _counts(ids: Array[StringName]) -> String:
	var counts: Dictionary = {}
	for id: StringName in ids:
		counts[id] = int(counts.get(id, 0)) + 1
	var parts := PackedStringArray()
	for id: Variant in counts:
		parts.append("%s x%d" % [String(id).trim_prefix("fe_demo_"), counts[id]])
	return ", ".join(parts) if not parts.is_empty() else "none"


static func _min_ever(played: Run, family: StringName) -> String:
	var values := PackedStringArray()
	for name: StringName in Politics.ATTRIBUTES:
		var low: int = Politics.ATTRIBUTE_MAX
		for n: Night in played.nights:
			low = mini(low, n.after.attribute(family, name))
		values.append(str(low))
	return "/".join(values)

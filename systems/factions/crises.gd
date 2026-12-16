class_name Crises
extends RefCounted
## Pure: dawn step 5's crises (GDD §12.4.6; TDD §10.1; M11 plan F8), and the guarantee that no family is ever
## eliminated (Q-46): invariant_problems().
##
## - A timed crisis (nights_left > 0) that was there when the dawn began counts down; at 0 it lifts.
## - PARALYSED: attribute losses (blows) totalling ≥ PARALYSIS_BLOWS within the last PARALYSIS_WINDOW_NIGHTS
##   nights place it for PARALYSIS_NIGHTS dawns; the blows that caused it are spent. Older blows are dropped.
## - FRAGMENTED_MILITARY while Military ≤ FRAGMENTED_UP_TO; it lifts above.
## - ISOLATED while the family has no cooperative or allied relation; it lifts when one exists.
## - CIVIL_WAR at Stability 0 during a succession. Placed by the rules, it is a timed crisis carrying the
##   succession's remaining dawns, so it counts down with the succession and lifts at the dawn the new head
##   arrives (GDD §12.4.6: every crisis has a way out; no extra saved key). Placed by an effect (SET_CRISIS,
##   nights 0) it waits for CLEAR_CRISIS, even through a succession; with nights > 0 it is timed as usual.
## - SUCCESSION exactly while the head is in succession.
## - LOST_TERRITORY and LEADERSHIP_OVERTHROWN only by effects.
## Every crisis placed or lifted since the dawn began is a report line, in Politics.CRISES order.

const PLACED_LINES: Dictionary[StringName, String] = {
	Politics.SUCCESSION: "{family} is without a head, and contenders are circling.",
	Politics.LEADERSHIP_OVERTHROWN: "{family}'s leadership has been overthrown.",
	Politics.CIVIL_WAR: "{family} has split into open civil war.",
	Politics.LOST_TERRITORY: "{family} has lost ground in its district.",
	Politics.FRAGMENTED_MILITARY: "{family}'s fighters are scattered.",
	Politics.ISOLATED: "{family} stands alone among the families.",
	Politics.PARALYSED: "{family} is reeling and has stopped acting.",
}
const LIFTED_LINES: Dictionary[StringName, String] = {
	Politics.SUCCESSION: "{family} has a new head.",
	Politics.LEADERSHIP_OVERTHROWN: "{family}'s new leadership has settled in.",
	Politics.CIVIL_WAR: "{family}'s civil war is over.",
	Politics.LOST_TERRITORY: "{family} has won back its ground.",
	Politics.FRAGMENTED_MILITARY: "{family} has regrouped its fighters.",
	Politics.ISOLATED: "{family} has found a friend among the families again.",
	Politics.PARALYSED: "{family} has begun to act again.",
}
const FRIENDLY: Array[StringName] = [Politics.ALLIED, Politics.COOPERATIVE]


## `shown` (family → bool), when given, decides whether lines about that family reach `report`.
static func update(state: PoliticsState, content: PoliticsContent, night: int, before: PoliticsState,
		report: PoliticsReport = null, shown: Callable = Callable()) -> void:
	for family: StringName in Politics.FAMILIES:
		_tick_timed(state, before, family)
		_check_paralysis(state, family, night)
	update_thresholds(state)
	if report != null:
		_report_changes(state, content, before, report, shown)


## The crises placed and lifted by thresholds alone (no countdown, no line). start() uses it too.
static func update_thresholds(state: PoliticsState) -> void:
	for family: StringName in Politics.FAMILIES:
		if not state.families.has(family):
			continue
		var crises := state.crises_of(family)
		_hold(crises, Politics.FRAGMENTED_MILITARY,
				state.attribute(family, Politics.MILITARY) <= Politics.FRAGMENTED_UP_TO)
		_hold(crises, Politics.ISOLATED, not _has_friend(state, family))
		var in_succession := state.head_state(family) == Politics.HEAD_SUCCESSION
		_hold(crises, Politics.SUCCESSION, in_succession)
		if in_succession and state.attribute(family, Politics.STABILITY) <= Politics.ATTRIBUTE_MIN \
				and not crises.has(Politics.CIVIL_WAR):
			var head: Dictionary = state.family(family).get(PoliticsState.KEY_HEAD, {})
			crises[Politics.CIVIL_WAR] = maxi(1, int(head.get(PoliticsState.KEY_NIGHTS_LEFT, 1)))


## Q-46: what is wrong with `state` as a political world (every family present with all five attributes in
## 0–5, a head slot, a standing in the list, the six relations; every key figure of `content` with an entry).
## Empty: fine. The balance run asserts it.
static func invariant_problems(state: PoliticsState, content: PoliticsContent) -> PackedStringArray:
	var problems := PackedStringArray()
	if state == null:
		problems.append("there is no state")
		return problems
	for family: StringName in Politics.FAMILIES:
		var entry := state.family(family)
		if entry.is_empty():
			problems.append("%s is missing" % family)
			continue
		var attributes: Dictionary = entry.get(PoliticsState.KEY_ATTRIBUTES, {})
		for name: StringName in Politics.ATTRIBUTES:
			var value: Variant = attributes.get(name)
			if typeof(value) != TYPE_INT or int(value) < Politics.ATTRIBUTE_MIN or int(value) > Politics.ATTRIBUTE_MAX:
				problems.append("%s's %s is %s, not 0–5" % [family, name, value])
		var head: Variant = entry.get(PoliticsState.KEY_HEAD)
		if typeof(head) != TYPE_DICTIONARY or not Politics.HEAD_STATES.has(StringName((head as Dictionary).get(
				PoliticsState.KEY_STATE, &""))):
			problems.append("%s has no head slot" % family)
		if not Politics.STANDINGS.has(StringName(entry.get(PoliticsState.KEY_STANDING, &""))):
			problems.append("%s has no standing" % family)
	for i: int in Politics.FAMILIES.size():
		for j: int in range(i + 1, Politics.FAMILIES.size()):
			var key := Politics.pair_key(Politics.FAMILIES[i], Politics.FAMILIES[j])
			if not Politics.RELATIONS.has(state.relations.get(key, &"")):
				problems.append("the relation %s is missing or unknown" % key)
	if state.relations.size() != 6:
		problems.append("there are %d relations, not 6" % state.relations.size())
	if content != null:
		for figure: KeyFigureData in content.figures:
			if figure == null:
				continue
			if not state.figures.has(figure.id) or not Politics.FIGURE_STATES.has(state.figure_state(figure.id)):
				problems.append("key figure %s has no valid entry" % figure.id)
	return problems


static func _tick_timed(state: PoliticsState, before: PoliticsState, family: StringName) -> void:
	var crises := state.crises_of(family)
	var was: Dictionary = before.family(family).get(PoliticsState.KEY_CRISES, {})
	for crisis: StringName in Politics.CRISES:
		if int(crises.get(crisis, 0)) <= 0 or int(was.get(crisis, 0)) <= 0:
			continue
		var left := int(crises[crisis]) - 1
		if left <= 0:
			crises.erase(crisis)
		else:
			crises[crisis] = left


static func _check_paralysis(state: PoliticsState, family: StringName, night: int) -> void:
	if not state.families.has(family):
		return
	var kept: Array = []
	var total := 0
	for blow: Dictionary in state.family(family).get(PoliticsState.KEY_BLOWS, []):
		if int(blow.get("night", 0)) > night - Politics.PARALYSIS_WINDOW_NIGHTS:
			kept.append(blow)
			total += int(blow.get("amount", 0))
	if total >= Politics.PARALYSIS_BLOWS and not state.has_crisis(family, Politics.PARALYSED):
		state.crises_of(family)[Politics.PARALYSED] = Politics.PARALYSIS_NIGHTS
		kept.clear()
	state.families[family][PoliticsState.KEY_BLOWS] = kept


static func _has_friend(state: PoliticsState, family: StringName) -> bool:
	for other: StringName in Politics.FAMILIES:
		if other != family and FRIENDLY.has(state.relation(family, other)):
			return true
	return false


## Places `crisis` (until lifted) while `holds`, lifts it otherwise.
static func _hold(crises: Dictionary, crisis: StringName, holds: bool) -> void:
	if holds and not crises.has(crisis):
		crises[crisis] = 0
	elif not holds:
		crises.erase(crisis)


static func _report_changes(state: PoliticsState, content: PoliticsContent, before: PoliticsState,
		report: PoliticsReport, shown: Callable) -> void:
	for family: StringName in Politics.FAMILIES:
		if shown.is_valid() and not shown.call(family):
			continue
		var now := state.crises_of(family)
		var was: Dictionary = before.family(family).get(PoliticsState.KEY_CRISES, {})
		for crisis: StringName in Politics.CRISES:
			if now.has(crisis) and not was.has(crisis):
				report.recovery_lines.append(IntelAssessment.fill(PLACED_LINES[crisis], content, family))
			elif was.has(crisis) and not now.has(crisis):
				report.recovery_lines.append(IntelAssessment.fill(LIFTED_LINES[crisis], content, family))

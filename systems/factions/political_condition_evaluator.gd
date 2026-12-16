class_name PoliticalConditionEvaluator
extends RefCounted
## Pure: whether political conditions hold (TDD §10.1 ConditionEvaluator; M11 plan F3). Read by family events
## and rumours only. No randomness, no state of its own.
##
## Like ConditionEvaluator, an invalid condition is an authoring error: reported with push_error and never met,
## whatever its `negate` says, so a broken condition can't unlock anything. Invalid: an unknown family (or the
## same family twice for RELATION_IN); an attribute, reputation, crisis or figure that isn't known; no values,
## or a value outside the type's list; NOTORIETY_AT_LEAST with no input. "At most n" is a negated
## ATTRIBUTE_AT_LEAST n + 1.
##
## HARM_BAND_IN reads the band of the current total (harm queued tonight already counts at the family turn),
## not `harm_band` (which only marks the last band reported).

const T := PoliticalConditionData.Type


static func is_met(condition: PoliticalConditionData, state: PoliticsState, input: PoliticsDawnInput) -> bool:
	if condition == null or state == null:
		push_error("PoliticalConditionEvaluator: is_met() needs a condition and a state; treated as not met.")
		return false
	var problem := problem_of(condition, state, input)
	if not problem.is_empty():
		push_error("PoliticalConditionEvaluator: %s; treated as not met." % problem)
		return false
	var met := false
	match condition.type:
		T.ATTRIBUTE_AT_LEAST:
			met = state.attribute(condition.family, condition.subject) >= condition.amount
		T.RELATION_IN:
			met = state.relation(condition.family, condition.other) in condition.values
		T.STANDING_IN:
			met = state.standing(condition.family) in condition.values
		T.REPUTATION_LEVEL_IN:
			met = ReputationRules.level(state, condition.subject) in condition.values
		T.HARM_BAND_IN:
			met = Politics.harm_band_of(state.civilian_harm) in condition.values
		T.CRISIS_ACTIVE:
			met = state.has_crisis(condition.family, condition.subject)
		T.FIGURE_STATE_IN:
			met = state.figure_state(condition.subject) in condition.values
		T.FIGURE_REPLACEMENT_IN:
			var entry: Dictionary = state.figures[condition.subject]
			met = StringName(entry.get(PoliticsState.KEY_REPLACEMENT, &"")) in condition.values
		T.HEAD_STATE_IN:
			met = state.head_state(condition.family) in condition.values
		T.NOTORIETY_AT_LEAST:
			met = input.notoriety >= condition.amount
		T.UNSOLVED_ATTACK_ON:
			met = state.attacks.any(func(attack: Dictionary) -> bool:
					return StringName(attack.get(Attribution.KEY_VICTIM, &"")) == condition.family)
	return met != condition.negate


## True when every condition is met; an empty list is met. Stops at the first one that is not.
static func all_met(conditions: Array[PoliticalConditionData], state: PoliticsState,
		input: PoliticsDawnInput) -> bool:
	for condition: PoliticalConditionData in conditions:
		if not is_met(condition, state, input):
			return false
	return true


## Why `condition` can't be evaluated, or "".
static func problem_of(condition: PoliticalConditionData, state: PoliticsState, input: PoliticsDawnInput) -> String:
	var names: Array = T.keys()
	if condition.type < 0 or condition.type >= names.size():
		return "a condition of unknown type %d" % condition.type
	var what := "%s on '%s'" % [names[condition.type], condition.family]
	match condition.type:
		T.ATTRIBUTE_AT_LEAST:
			return _first(_family_problem(what, condition, state), _listed(what, "attribute", condition.subject,
					Politics.ATTRIBUTES))
		T.RELATION_IN:
			if not state.families.has(condition.other) or condition.other == condition.family:
				return "%s needs another known family" % what
			return _first(_family_problem(what, condition, state), _values_problem(what, condition,
					Politics.RELATIONS))
		T.STANDING_IN:
			return _first(_family_problem(what, condition, state), _values_problem(what, condition,
					Politics.STANDINGS))
		T.REPUTATION_LEVEL_IN:
			return _first(_listed(what, "reputation", condition.subject, Politics.REPUTATIONS),
					_values_problem(what, condition, Politics.LEVELS))
		T.HARM_BAND_IN:
			return _values_problem(what, condition, Politics.HARM_BANDS)
		T.CRISIS_ACTIVE:
			return _first(_family_problem(what, condition, state), _listed(what, "crisis", condition.subject,
					Politics.CRISES))
		T.FIGURE_STATE_IN, T.FIGURE_REPLACEMENT_IN:
			if not state.figures.has(condition.subject):
				return "%s names no known key figure '%s'" % [what, condition.subject]
			var allowed := Politics.FIGURE_STATES if condition.type == T.FIGURE_STATE_IN else Politics.REPLACEMENTS
			return _values_problem(what, condition, allowed)
		T.HEAD_STATE_IN:
			return _first(_family_problem(what, condition, state), _values_problem(what, condition,
					Politics.HEAD_STATES))
		T.UNSOLVED_ATTACK_ON:
			return _family_problem(what, condition, state)
		T.NOTORIETY_AT_LEAST:
			return "%s needs a dawn input" % what if input == null else ""
	return ""


static func _first(problem: String, otherwise: String) -> String:
	return problem if not problem.is_empty() else otherwise


static func _family_problem(what: String, condition: PoliticalConditionData, state: PoliticsState) -> String:
	return "" if state.families.has(condition.family) else "%s names no known family" % what


static func _listed(what: String, kind: String, value: StringName, allowed: Array[StringName]) -> String:
	return "" if allowed.has(value) else "%s has an unknown %s '%s'" % [what, kind, value]


static func _values_problem(what: String, condition: PoliticalConditionData, allowed: Array[StringName]) -> String:
	if condition.values.is_empty():
		return "%s lists no values" % what
	for value: StringName in condition.values:
		if not allowed.has(value):
			return "%s lists an unknown value '%s'" % [what, value]
	return ""

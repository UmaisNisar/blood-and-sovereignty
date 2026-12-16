class_name ConditionEvaluator
extends RefCounted
## Pure: whether conditions hold in a WorldView (TDD §8.4.3). No randomness, no state of its own.
##
## An invalid condition is an authoring error: it is reported with push_error and is never met, whatever
## its `negate` says, so a broken condition can't unlock anything. Invalid means: no subject; an unknown
## type; an ATTITUDE_IN with no values or a value outside Attitude.ALL; a QUEST_STATUS_IN with no values
## or a value outside QuestStatus.ALL; a QUEST_APPROACH_IN or QUEST_OUTCOME_IN with no values or an empty
## one; (M10) a RECRUIT_STATE_IN with no values or one outside RecruitState.ALL, a LOYALTY_BAND_IN with no
## values or one outside RecruitState.BANDS; (M11) an INTEL_TIER_IN on a subject outside Politics.FAMILIES (a
## closed list, like the attitudes), or with no values or one outside Politics.TIERS. Whether an approach or
## outcome id is declared by its quest, or a recruit id is registered, is the content lint's check, not this.


static func is_met(condition: ConditionData, view: WorldView) -> bool:
	if condition == null or view == null:
		push_error("ConditionEvaluator: is_met() needs a condition and a view; treated as not met.")
		return false
	if condition.subject.is_empty():
		push_error("ConditionEvaluator: %s has no subject; treated as not met." % _describe(condition))
		return false
	var met: bool = false
	match condition.type:
		ConditionData.Type.FLAG_SET:
			met = view.has_flag(condition.subject)
		ConditionData.Type.ATTITUDE_IN:
			if not _has_valid_values(condition, "attitudes", Attitude.ALL):
				return false
			met = view.attitude(condition.subject) in condition.values
		ConditionData.Type.CHOICE_RECORDED:
			met = view.has_choice(condition.subject)
		ConditionData.Type.ITEM_HELD:
			met = view.has_item(condition.subject)
		ConditionData.Type.QUEST_STATUS_IN:
			if not _has_valid_values(condition, "quest statuses", QuestStatus.ALL):
				return false
			met = view.quest_status(condition.subject) in condition.values
		ConditionData.Type.QUEST_APPROACH_IN:
			if not _has_valid_values(condition, "approaches", []):
				return false
			met = view.quest_approach(condition.subject) in condition.values
		ConditionData.Type.QUEST_OUTCOME_IN:
			if not _has_valid_values(condition, "outcomes", []):
				return false
			met = view.quest_outcome(condition.subject) in condition.values
		ConditionData.Type.RECRUIT_STATE_IN:
			if not _has_valid_values(condition, "recruit states", RecruitState.ALL):
				return false
			met = view.recruit_state(condition.subject) in condition.values
		ConditionData.Type.LOYALTY_BAND_IN:
			if not _has_valid_values(condition, "loyalty bands", RecruitState.BANDS):
				return false
			met = view.loyalty_band(condition.subject) in condition.values
		ConditionData.Type.INTEL_TIER_IN:
			if not condition.subject in Politics.FAMILIES:
				push_error("ConditionEvaluator: %s names '%s', which is not a family; treated as not met."
						% [_describe(condition), condition.subject])
				return false
			if not _has_valid_values(condition, "intelligence tiers", Politics.TIERS):
				return false
			met = view.intel_tier(condition.subject) in condition.values
		_:
			push_error("ConditionEvaluator: %s has an unknown type; treated as not met." % _describe(condition))
			return false
	return met != condition.negate


## True when every condition is met; an empty list is met. Stops at the first one that is not.
static func all_met(conditions: Array[ConditionData], view: WorldView) -> bool:
	for condition: ConditionData in conditions:
		if not is_met(condition, view):
			return false
	return true


## True when at least one condition is met; an empty list is not (a quest's fail conditions: none means it
## never fails on its own). Stops at the first one that is.
static func any_met(conditions: Array[ConditionData], view: WorldView) -> bool:
	for condition: ConditionData in conditions:
		if is_met(condition, view):
			return true
	return false


## `values` is not empty, and every value is in `allowed` (or, with `allowed` empty, is not empty).
static func _has_valid_values(condition: ConditionData, what: String, allowed: Array[StringName]) -> bool:
	if condition.values.is_empty():
		push_error("ConditionEvaluator: %s lists no %s; treated as not met." % [_describe(condition), what])
		return false
	for value: StringName in condition.values:
		if allowed.is_empty() and value.is_empty():
			push_error("ConditionEvaluator: %s lists an empty value; treated as not met." % _describe(condition))
			return false
		if not allowed.is_empty() and not value in allowed:
			push_error("ConditionEvaluator: %s lists '%s', which is not %s; treated as not met."
					% [_describe(condition), value, _one_of(what)])
			return false
	return true


## "attitudes" -> "an attitude", "quest statuses" -> "a quest status", for the M5 messages' wording.
static func _one_of(what: String) -> String:
	match what:
		"attitudes":
			return "an attitude"
		"quest statuses":
			return "a quest status"
		"recruit states":
			return "a recruit state"
		"loyalty bands":
			return "a loyalty band"
		"intelligence tiers":
			return "an intelligence tier"
	return "one of the " + what


## "ATTITUDE_IN condition on 'char_x' (res://….tres::…)", for error messages that lead to the content.
static func _describe(condition: ConditionData) -> String:
	var text := "%s condition on '%s'" % [str(ConditionData.Type.find_key(condition.type)), condition.subject]
	if not condition.resource_path.is_empty():
		text += " (%s)" % condition.resource_path
	return text

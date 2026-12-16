class_name LoyaltyRules
extends RefCounted
## Pure: what a recorded choice tag does to a recruit's loyalty (GDD §10.4, TDD §10; M10 plan E3, E4). Reads
## only its arguments: the recruit's values, the tag and the authored rule table. No randomness, no state.
## Every row whose `value` the recruit holds and whose `tag` is the tag counts; their changes add up.


## The rows of `table` that apply to a recruit holding `values` when `tag` is recorded, in table order.
static func matching(values: Array[StringName], tag: StringName, table: LoyaltyRuleTable) -> Array[LoyaltyRuleData]:
	var found: Array[LoyaltyRuleData] = []
	if table == null or tag.is_empty():
		return found
	for rule: LoyaltyRuleData in table.rules:
		if rule != null and rule.tag == tag and values.has(rule.value):
			found.append(rule)
	return found


## The total change `tag` makes for a recruit holding `values` (0 when no row applies).
static func change_for(values: Array[StringName], tag: StringName, table: LoyaltyRuleTable) -> int:
	var total := 0
	for rule: LoyaltyRuleData in matching(values, tag, table):
		total += rule.change
	return total


## `loyalty` after `change`, clamped to 0 … RecruitState.MAX_LOYALTY.
static func applied(loyalty: int, change: int) -> int:
	return clampi(loyalty + clampi(change, -RecruitState.MAX_LOYALTY, RecruitState.MAX_LOYALTY), 0,
			RecruitState.MAX_LOYALTY)


## Whether a recruit in `state` reacts to choices: every known recruit, met to active (plan E4), not one who
## is lost.
static func reacts(state: StringName) -> bool:
	return state != RecruitState.UNKNOWN and state != RecruitState.LOST and RecruitState.is_valid(state)


## "honesty -10, protects_humans -5", for the debug log.
static func describe(rules: Array[LoyaltyRuleData]) -> String:
	var parts := PackedStringArray()
	for rule: LoyaltyRuleData in rules:
		parts.append("%s %+d" % [rule.value, rule.change])
	return ", ".join(parts)

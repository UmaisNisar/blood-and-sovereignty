extends RefCounted
## The recruit content lint (M10 plan E5, E7, E12; GDD §10; Q-60). Every check returns problems naming what
## is wrong and where; empty means the content passes.
##
## The rules:
## - Recruit ids carry `recruit_`, are unique, and each recruit's character is in the character registry.
## - Each recruit has values (the loyalty rules read them) and a start loyalty from 0 to MAX_LOYALTY.
## - Only a HUMAN can be turned, and a turnable recruit has its turning risk text (shown before anyone asks).
## - Betrayal (Q-60): a HUMAN has no betrayal conditions and no betrayal consequence. A DEFECTOR with betrayal
##   conditions has the warning sign, a LOYALTY_BAND_IN on itself listing only `wavering`, and at least one
##   authored condition: not negated, and not about loyalty bands or the defector's own state (a flag,
##   choice tag, attitude, item or quest condition, or another recruit's state). Low loyalty alone, or its
##   own state, never causes betrayal. A betrayal consequence with no conditions would never apply, so it is
##   reported too.
## - Every condition resolves: recruit states and loyalty bands on registered recruits, and the M7 types
##   (flags, choice tags, characters and attitudes, items, quests) through the quest lint's check.
## - The betrayal consequence is in the consequence registry.
## - Loyalty rule rows name a registered choice tag and a value some recruit holds, change loyalty by a
##   non-zero amount, and no value and tag pair appears twice.

const QuestLint := preload("res://tests/m7/content_quest_lint.gd")

var recruits: RecruitRegistry
var rules: LoyaltyRuleTable
var characters: CharacterRegistry
var consequences: ConsequenceRegistry
var choice_tags: IdRegistry
## For the M7 condition types. Set by the caller; empty registries if not.
var flags := IdRegistry.new()
var items := ItemRegistry.new()
var quests := QuestRegistry.new()


func _init(recruit_registry: RecruitRegistry, rule_table: LoyaltyRuleTable, character_registry: CharacterRegistry,
		consequence_registry: ConsequenceRegistry, tag_registry: IdRegistry) -> void:
	recruits = recruit_registry
	rules = rule_table
	characters = character_registry
	consequences = consequence_registry
	choice_tags = tag_registry


func check_all() -> PackedStringArray:
	var problems := check_recruits()
	problems.append_array(check_rules())
	return problems


func check_recruits() -> PackedStringArray:
	var problems := PackedStringArray()
	var ids: Array[StringName] = []
	for recruit: RecruitData in recruits.recruits:
		ids.append(recruit.id if recruit != null else &"")
	QuestLint._unique("recruit registry", ids, "recruit_", problems)
	for recruit: RecruitData in recruits.recruits:
		if recruit != null:
			_check_recruit(recruit, problems)
	return problems


func check_rules() -> PackedStringArray:
	var problems := PackedStringArray()
	var held: Dictionary[StringName, bool] = {}
	for recruit: RecruitData in recruits.recruits:
		if recruit != null:
			for value: StringName in recruit.values:
				held[value] = true
	var seen: Dictionary[String, bool] = {}
	for rule: LoyaltyRuleData in rules.rules:
		if rule == null:
			problems.append("loyalty rules: an empty row")
			continue
		var where := "loyalty rule (%s, %s)" % [rule.value, rule.tag]
		if not choice_tags.has(rule.tag):
			problems.append("%s: unregistered choice tag '%s'" % [where, rule.tag])
		if not held.has(rule.value):
			problems.append("%s: no recruit holds the value '%s'" % [where, rule.value])
		if rule.change == 0:
			problems.append("%s: changes loyalty by 0" % where)
		var key := "%s|%s" % [rule.value, rule.tag]
		if seen.has(key):
			problems.append("%s: listed more than once" % where)
		seen[key] = true
	return problems


func check_condition(condition: ConditionData, where: String) -> PackedStringArray:
	var problems := PackedStringArray()
	if condition == null:
		problems.append("%s: an empty condition slot" % where)
		return problems
	match condition.type:
		ConditionData.Type.RECRUIT_STATE_IN, ConditionData.Type.LOYALTY_BAND_IN:
			var is_state := condition.type == ConditionData.Type.RECRUIT_STATE_IN
			if not recruits.has(condition.subject):
				problems.append("%s: condition on unknown recruit '%s'" % [where, condition.subject])
			if condition.values.is_empty():
				problems.append("%s: %s condition on '%s' lists no values" % [where,
						"recruit state" if is_state else "loyalty band", condition.subject])
			for value: StringName in condition.values:
				if is_state and not RecruitState.is_valid(value):
					problems.append("%s: '%s' is not a recruit state" % [where, value])
				elif not is_state and not value in RecruitState.BANDS:
					problems.append("%s: '%s' is not a loyalty band" % [where, value])
		_:
			problems.append_array(_quest_lint().check_condition(condition, where))
	return problems


func _check_recruit(recruit: RecruitData, problems: PackedStringArray) -> void:
	var where := "recruit '%s'" % recruit.id
	if not characters.has(recruit.character):
		problems.append("%s: unknown character '%s'" % [where, recruit.character])
	if recruit.values.is_empty() or &"" in recruit.values:
		problems.append("%s: needs values, none of them empty (the loyalty rules read them)" % where)
	if recruit.start_loyalty < 0 or recruit.start_loyalty > RecruitState.MAX_LOYALTY:
		problems.append("%s: start loyalty %d is outside 0 to %d" % [where, recruit.start_loyalty, RecruitState.MAX_LOYALTY])
	var human := recruit.kind == RecruitData.Kind.HUMAN
	if recruit.can_be_turned and not human:
		problems.append("%s: only a HUMAN can be turned" % where)
	if recruit.can_be_turned and recruit.turning_risk_text.strip_edges().is_empty():
		problems.append("%s: a turnable recruit needs its turning risk text" % where)
	if human and not recruit.betrayal_conditions.is_empty():
		problems.append("%s: a HUMAN never betrays (Q-60), but it has betrayal conditions" % where)
	if human and not recruit.betrayal_consequence.is_empty():
		problems.append("%s: a HUMAN never betrays (Q-60), but it has a betrayal consequence" % where)
	if not human and not recruit.betrayal_conditions.is_empty():
		_check_betrayal(recruit, where, problems)
	if not human and recruit.betrayal_conditions.is_empty() and not recruit.betrayal_consequence.is_empty():
		problems.append("%s: a betrayal consequence with no betrayal conditions never applies" % where)
	if not recruit.betrayal_consequence.is_empty() and not consequences.has(recruit.betrayal_consequence):
		problems.append("%s: unknown betrayal consequence '%s'" % [where, recruit.betrayal_consequence])
	var lists: Dictionary[String, Array] = {"recruit_conditions": recruit.recruit_conditions,
			"consent_conditions": recruit.consent_conditions, "turning_fails_if": recruit.turning_fails_if,
			"betrayal_conditions": recruit.betrayal_conditions}
	for list_name: String in lists:
		for condition: Variant in lists[list_name]:
			problems.append_array(check_condition(condition as ConditionData, "%s %s" % [where, list_name]))


## Q-60: the wavering band on itself (the player's warning) and at least one authored condition (is_authored()).
func _check_betrayal(recruit: RecruitData, where: String, problems: PackedStringArray) -> void:
	var warned: bool = false
	var authored: bool = false
	var wavering_only: Array[StringName] = [RecruitState.WAVERING]
	for condition: ConditionData in recruit.betrayal_conditions:
		if condition == null:
			continue
		if is_authored(condition, recruit.id):
			authored = true
		elif condition.type == ConditionData.Type.LOYALTY_BAND_IN and condition.subject == recruit.id \
				and not condition.negate and condition.values == wavering_only:
			warned = true
	if not warned:
		problems.append("%s: a defector's betrayal needs its warning sign, a LOYALTY_BAND_IN on itself listing only "
				% where + "wavering (Q-60)")
	if not authored:
		problems.append("%s: a defector's betrayal needs an authored condition, not negated and not about " % where
				+ "loyalty bands or its own state (Q-60: low loyalty alone never causes it)")


## A condition that counts as authored story for a betrayal: not negated, not a loyalty band, and not
## `recruit_id`'s own state (W2, M10 review).
static func is_authored(condition: ConditionData, recruit_id: StringName) -> bool:
	if condition == null or condition.negate or condition.type == ConditionData.Type.LOYALTY_BAND_IN:
		return false
	return not (condition.type == ConditionData.Type.RECRUIT_STATE_IN and condition.subject == recruit_id)


func _quest_lint() -> QuestLint:
	var lint := QuestLint.new(quests, items, consequences)
	lint.flags = flags
	lint.choice_tags = choice_tags
	lint.characters = characters
	return lint

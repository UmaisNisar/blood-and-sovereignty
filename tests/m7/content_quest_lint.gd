extends RefCounted
## The content lint for quests and items (M7 plan §1; TDD §8.4.5; quest template field 17). Every check
## returns problems naming what is wrong and where; empty means the content passes.
##
## The rules:
## - No duplicate ids: quests, items; objectives, approaches and outcomes within a quest. Ids carry their
##   prefix (`quest_`, `item_`, `obj_`).
## - Every quest reference resolves: an approach's objectives, the convergence objective, approach verbs,
##   `on_complete`, `on_fail` and each approach's `consequence` (in the consequence registry), and every
##   condition in a quest (start, fail, available_if) and in the locations' PresenceConditions: flags,
##   characters and attitudes, choice tags, items, and quests with their statuses, approaches and outcomes.
## - Every story effect and condition in the consequence registry, the quests and the locations'
##   PresenceConditions that names an item, quest, objective, approach or outcome names one that exists.
## - Every bridge call in a dialogue file that names an item, quest, approach or outcome names one that
##   exists (the dialogue lint checks the rest of the call; this checks the ids against these registries).
## - Every main-story quest has a convergence objective (declared, not optional, in no approach) and at least
##   one approach with no conditions (GDD §8A.4 "always reachable").
## - Every item is used: some consequence gives it, and some condition or dialogue reads it. A document (M14 plan
##   E3, `ItemData.Kind.DOCUMENT`) is read by the player in the journal's Notes, so it needs no condition.
## - M14 (plan E3, R12, R13): every item says why it matters (`purpose`: the pick-up toast and the Pocket), and every
##   document has its full text (`body`: the Notes).

const QUEST_QUERIES: Array[String] = ["quest_status_is", "quest_approach_is", "quest_outcome_is"]
const BRIDGE_CALL := "story\\.(has_item|quest_status_is|quest_approach_is|quest_outcome_is)\\(([^)]*)\\)"

var quests: QuestRegistry
var items: ItemRegistry
var consequences: ConsequenceRegistry
## For FLAG_SET, CHOICE_RECORDED and ATTITUDE_IN conditions. Set by the caller; empty registries if not.
var flags := IdRegistry.new()
var choice_tags := IdRegistry.new()
var characters := CharacterRegistry.new()
## Every ConditionData found outside the quests (the locations' PresenceConditions), with where it is.
var extra_conditions: Array[Dictionary] = []
## path -> text of each dialogue file.
var dialogues: Dictionary[String, String] = {}


func _init(quest_registry: QuestRegistry, item_registry: ItemRegistry, consequence_registry: ConsequenceRegistry) -> void:
	quests = quest_registry
	items = item_registry
	consequences = consequence_registry


func check_all() -> PackedStringArray:
	var problems := PackedStringArray()
	problems.append_array(check_duplicates())
	problems.append_array(check_quests())
	problems.append_array(check_effects())
	problems.append_array(check_dialogue())
	problems.append_array(check_items_used())
	return problems


func check_duplicates() -> PackedStringArray:
	var problems := PackedStringArray()
	var quest_ids: Array[StringName] = []
	for quest: QuestData in quests.quests:
		quest_ids.append(quest.id if quest != null else &"")
	_unique("quest registry", quest_ids, "quest_", problems)
	var item_ids: Array[StringName] = []
	for item: ItemData in items.items:
		item_ids.append(item.id if item != null else &"")
		if item != null and (item.display_name.is_empty() or item.description.is_empty()):
			problems.append("item '%s': needs a display name and a description (the journal shows them)" % item.id)
		if item != null and item.purpose.strip_edges().is_empty():
			problems.append("item '%s': needs a purpose, why it matters (the toast and the Pocket show it)" % item.id)
		if item != null and item.kind == ItemData.Kind.DOCUMENT and item.body.strip_edges().is_empty():
			problems.append("item '%s': a document needs its full text in body (the Notes show it)" % item.id)
	_unique("item registry", item_ids, "item_", problems)
	for quest: QuestData in quests.quests:
		if quest == null:
			continue
		var objective_ids: Array[StringName] = []
		for objective: ObjectiveData in quest.objectives:
			objective_ids.append(objective.id if objective != null else &"")
		_unique("quest '%s' objectives" % quest.id, objective_ids, "obj_", problems)
		var approach_ids: Array[StringName] = []
		for approach: ApproachData in quest.approaches:
			approach_ids.append(approach.id if approach != null else &"")
		_unique("quest '%s' approaches" % quest.id, approach_ids, "", problems)
		_unique("quest '%s' outcomes" % quest.id, quest.outcomes, "", problems)
	return problems


func check_quests() -> PackedStringArray:
	var problems := PackedStringArray()
	for quest: QuestData in quests.quests:
		if quest == null:
			continue
		var where := "quest '%s'" % quest.id
		var in_approaches: Array[StringName] = []
		var unconditional: bool = false
		for approach: ApproachData in quest.approaches:
			if approach == null:
				continue
			if not approach.verb in QuestData.VERBS:
				problems.append("%s: approach '%s' has verb '%s', not one of %s" % [where, approach.id, approach.verb, QuestData.VERBS])
			for objective_id: StringName in approach.objectives:
				in_approaches.append(objective_id)
				if quest.find_objective(objective_id) == null:
					problems.append("%s: approach '%s' lists unknown objective '%s'" % [where, approach.id, objective_id])
			_check_consequence_ref(approach.consequence, "%s approach '%s' consequence" % [where, approach.id], problems)
			unconditional = unconditional or approach.available_if.is_empty()
			for condition: ConditionData in approach.available_if:
				problems.append_array(check_condition(condition, "%s approach '%s'" % [where, approach.id]))
		_check_consequence_ref(quest.on_complete, where + " on_complete", problems)
		_check_consequence_ref(quest.on_fail, where + " on_fail", problems)
		for condition: ConditionData in quest.start_conditions + quest.fail_conditions:
			problems.append_array(check_condition(condition, where))
		var convergence := quest.find_objective(quest.convergence_objective)
		if quest.convergence_objective != &"" and convergence == null:
			problems.append("%s: convergence objective '%s' is not one of its objectives" % [where, quest.convergence_objective])
		if quest.main_story:
			if convergence == null:
				problems.append("%s: a main-story quest needs a convergence objective" % where)
			elif convergence.optional or quest.convergence_objective in in_approaches:
				problems.append("%s: the convergence objective must be required and belong to no approach" % where)
			if not unconditional:
				problems.append("%s: a main-story quest needs an approach with no conditions" % where)
	return problems


## Every story effect in the consequence registry, and every PresenceCondition condition gathered from the
## locations, that names an item or a quest part.
func check_effects() -> PackedStringArray:
	var problems := PackedStringArray()
	for consequence: ConsequenceData in consequences.consequences:
		for effect: StoryEffectData in consequence.story_effects:
			var where := "consequence '%s'" % consequence.id
			match effect.type:
				StoryEffectData.Type.GIVE_ITEM, StoryEffectData.Type.TAKE_ITEM:
					if not items.has(effect.subject):
						problems.append("%s: unknown item '%s'" % [where, effect.subject])
				StoryEffectData.Type.START_QUEST, StoryEffectData.Type.FAIL_QUEST:
					_check_quest_part(effect.subject, &"", "", where, problems)
				StoryEffectData.Type.COMPLETE_OBJECTIVE:
					_check_quest_part(effect.subject, effect.value, "objective", where, problems)
				StoryEffectData.Type.RECORD_APPROACH:
					_check_quest_part(effect.subject, effect.value, "approach", where, problems)
				StoryEffectData.Type.RECORD_OUTCOME:
					_check_quest_part(effect.subject, effect.value, "outcome", where, problems)
	for entry: Dictionary in extra_conditions:
		problems.append_array(check_condition(entry["condition"], entry["where"]))
	return problems


func check_condition(condition: ConditionData, where: String) -> PackedStringArray:
	var problems := PackedStringArray()
	if condition == null:
		return problems
	match condition.type:
		ConditionData.Type.FLAG_SET:
			if not flags.has(condition.subject):
				problems.append("%s: condition on unregistered flag '%s'" % [where, condition.subject])
		ConditionData.Type.CHOICE_RECORDED:
			if not choice_tags.has(condition.subject):
				problems.append("%s: condition on unregistered choice tag '%s'" % [where, condition.subject])
		ConditionData.Type.ATTITUDE_IN:
			if not characters.has(condition.subject):
				problems.append("%s: condition on unknown character '%s'" % [where, condition.subject])
			if condition.values.is_empty():
				problems.append("%s: attitude condition on '%s' lists no attitudes" % [where, condition.subject])
			for value: StringName in condition.values:
				if not Attitude.is_valid(value):
					problems.append("%s: '%s' is not an attitude" % [where, value])
		ConditionData.Type.ITEM_HELD:
			if not items.has(condition.subject):
				problems.append("%s: condition on unknown item '%s'" % [where, condition.subject])
		ConditionData.Type.QUEST_STATUS_IN:
			_check_quest_part(condition.subject, &"", "", where, problems)
			for value: StringName in condition.values:
				if not QuestStatus.is_valid(value):
					problems.append("%s: '%s' is not a quest status" % [where, value])
		ConditionData.Type.QUEST_APPROACH_IN:
			_check_quest_part(condition.subject, &"", "", where, problems)
			for value: StringName in condition.values:
				_check_quest_part(condition.subject, value, "approach", where, problems)
		ConditionData.Type.QUEST_OUTCOME_IN:
			_check_quest_part(condition.subject, &"", "", where, problems)
			for value: StringName in condition.values:
				_check_quest_part(condition.subject, value, "outcome", where, problems)
	return problems


func check_dialogue() -> PackedStringArray:
	var problems := PackedStringArray()
	var calls := RegEx.create_from_string(BRIDGE_CALL)
	for path: String in dialogues:
		var number: int = 0
		for line: String in dialogues[path].split("\n"):
			number += 1
			if line.strip_edges().begins_with("#"):
				continue
			for found: RegExMatch in calls.search_all(line):
				var args := _string_args(found.get_string(2))
				var where := "%s:%d" % [path, number]
				match found.get_string(1):
					"has_item":
						if args.size() != 1 or not items.has(StringName(args[0])):
							problems.append("%s: has_item on unknown item %s" % [where, args])
					"quest_status_is":
						if args.size() != 2:
							problems.append("%s: quest_status_is takes a quest and a status" % where)
						else:
							_check_quest_part(StringName(args[0]), &"", "", where, problems)
							if not QuestStatus.is_valid(StringName(args[1])):
								problems.append("%s: '%s' is not a quest status" % [where, args[1]])
					var method:
						if args.size() != 2:
							problems.append("%s: %s takes a quest and an id" % [where, method])
						else:
							_check_quest_part(StringName(args[0]), StringName(args[1]),
									"approach" if method == "quest_approach_is" else "outcome", where, problems)
	return problems


## Every item is given by some consequence and read by some condition or dialogue file.
func check_items_used() -> PackedStringArray:
	var problems := PackedStringArray()
	var given: Dictionary[StringName, bool] = {}
	for consequence: ConsequenceData in consequences.consequences:
		for effect: StoryEffectData in consequence.story_effects:
			if effect.type == StoryEffectData.Type.GIVE_ITEM:
				given[effect.subject] = true
	var read: Dictionary[StringName, bool] = {}
	var conditions: Array[ConditionData] = []
	for quest: QuestData in quests.quests:
		if quest == null:
			continue
		conditions.append_array(quest.start_conditions + quest.fail_conditions)
		for approach: ApproachData in quest.approaches:
			conditions.append_array(approach.available_if)
	for entry: Dictionary in extra_conditions:
		conditions.append(entry["condition"])
	for condition: ConditionData in conditions:
		if condition != null and condition.type == ConditionData.Type.ITEM_HELD:
			read[condition.subject] = true
	var calls := RegEx.create_from_string(BRIDGE_CALL)
	for path: String in dialogues:
		for found: RegExMatch in calls.search_all(dialogues[path]):
			if found.get_string(1) == "has_item":
				for arg: String in _string_args(found.get_string(2)):
					read[StringName(arg)] = true
	for item: ItemData in items.items:
		if item == null:
			continue
		if not given.has(item.id):
			problems.append("item '%s': no consequence gives it" % item.id)
		if not read.has(item.id) and item.kind != ItemData.Kind.DOCUMENT:
			problems.append("item '%s': no condition or dialogue reads it" % item.id)
	return problems


## Reports `part_id` (an objective, approach or outcome, by `kind`) missing from quest `quest_id`, or the
## quest itself missing. An empty `kind` checks only the quest.
func _check_quest_part(quest_id: StringName, part_id: StringName, kind: String, where: String,
		problems: PackedStringArray) -> void:
	var quest := quests.find(quest_id)
	if quest == null:
		problems.append("%s: unknown quest '%s'" % [where, quest_id])
		return
	var found: bool = true
	match kind:
		"objective":
			found = quest.find_objective(part_id) != null
		"approach":
			found = quest.find_approach(part_id) != null
		"outcome":
			found = part_id in quest.outcomes
	if not found:
		problems.append("%s: quest '%s' has no %s '%s'" % [where, quest_id, kind, part_id])


func _check_consequence_ref(id: StringName, where: String, problems: PackedStringArray) -> void:
	if id != &"" and not consequences.has(id):
		problems.append("%s: unknown consequence '%s'" % [where, id])


static func _unique(registry: String, ids: Array[StringName], prefix: String, problems: PackedStringArray) -> void:
	var seen: Dictionary[StringName, bool] = {}
	for id: StringName in ids:
		if id.is_empty():
			problems.append("%s: an entry has no id" % registry)
			continue
		if not prefix.is_empty() and not String(id).begins_with(prefix):
			problems.append("%s: '%s' must start with %s" % [registry, id, prefix])
		if seen.has(id):
			problems.append("%s: '%s' is listed more than once" % [registry, id])
		seen[id] = true


## The string literals in a call's argument list: `"a", "b"` -> ["a", "b"].
static func _string_args(text: String) -> PackedStringArray:
	var args := PackedStringArray()
	for part: String in text.split(","):
		args.append(part.strip_edges().trim_prefix("\"").trim_suffix("\""))
	return args

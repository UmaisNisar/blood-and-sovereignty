class_name QuestSaveSection
extends RefCounted
## The `quests` save section (TDD §6.3, §8.4.2; M7 plan D5): written, checked and read for QuestBook.
##
## Shape: {quest_id: {"status": String, "objectives": [String, …] sorted, "approach": String,
## "outcome": String}}, in registry order, holding only quests that aren't inactive. Ids are Strings and
## no number appears, so a JSON round trip changes nothing.
##
## `validate()` is strict, because SaveManager calls it before anything is applied and a bad section
## refuses the whole load: every quest, objective, approach and outcome must be declared by the current
## registry, every status valid, every value of the right type. An entry may be inactive only if it holds
## nothing (it then loads as nothing).

const KEY_STATUS := "status"
const KEY_OBJECTIVES := "objectives"
const KEY_APPROACH := "approach"
const KEY_OUTCOME := "outcome"
const KEYS: Array[String] = [KEY_STATUS, KEY_OBJECTIVES, KEY_APPROACH, KEY_OUTCOME]


## The section for `progress` (quest id -> QuestProgress): registry order first, then any id the registry
## doesn't hold, sorted, so the same state always writes the same section.
static func write(progress: Dictionary[StringName, QuestProgress], registry: QuestRegistry) -> Dictionary:
	var data: Dictionary = {}
	for quest_id: StringName in _ordered_ids(progress, registry):
		var entry: QuestProgress = progress[quest_id]
		if entry.status == QuestStatus.INACTIVE:
			continue
		var objectives: Array = []
		objectives.assign(entry.sorted_objective_ids())
		data[String(quest_id)] = {
			KEY_STATUS: String(entry.status),
			KEY_OBJECTIVES: objectives,
			KEY_APPROACH: String(entry.approach),
			KEY_OUTCOME: String(entry.outcome),
		}
	return data


## "" when `data` is a valid section for `registry`, or the first problem found.
static func validate(data: Dictionary, registry: QuestRegistry) -> String:
	for key: Variant in data:
		if not _is_text(key) or String(key).is_empty():
			return "a quest id is not a non-empty string"
		var quest: QuestData = null
		if registry != null:
			quest = registry.find(StringName(key))
		if quest == null:
			return "unknown quest '%s'" % key
		var problem := _entry_problem(data[key], quest)
		if not problem.is_empty():
			return "quest '%s': %s" % [key, problem]
	return ""


## The progress `data` holds, for a section validate() accepted. Inactive entries are skipped.
static func read(data: Dictionary) -> Dictionary[StringName, QuestProgress]:
	var progress: Dictionary[StringName, QuestProgress] = {}
	for key: Variant in data:
		var entry: Dictionary = data[key]
		var status := StringName(entry[KEY_STATUS])
		if status == QuestStatus.INACTIVE:
			continue
		var item := QuestProgress.new()
		item.status = status
		var objectives: Array = entry[KEY_OBJECTIVES]
		for id: Variant in objectives:
			item.objectives[StringName(id)] = true
		item.approach = StringName(entry[KEY_APPROACH])
		item.outcome = StringName(entry[KEY_OUTCOME])
		progress[StringName(key)] = item
	return progress


static func _entry_problem(value: Variant, quest: QuestData) -> String:
	if not value is Dictionary:
		return "the entry is not a dictionary"
	var entry: Dictionary = value
	for key: Variant in entry:
		if not _is_text(key) or not String(key) in KEYS:
			return "unexpected key '%s'" % str(key)
	for key: String in KEYS:
		if not entry.has(key):
			return "no '%s'" % key
	var status: Variant = entry[KEY_STATUS]
	if not _is_text(status) or not QuestStatus.is_valid(StringName(status)):
		return "'%s' is not a quest status" % str(status)
	var objectives: Variant = entry[KEY_OBJECTIVES]
	if not objectives is Array:
		return "the objectives are not a list"
	var problem := _objectives_problem(objectives, quest)
	if not problem.is_empty():
		return problem
	var approach: Variant = entry[KEY_APPROACH]
	if not _is_text(approach):
		return "the approach is not a string"
	if not String(approach).is_empty() and quest.find_approach(StringName(approach)) == null:
		return "unknown approach '%s'" % approach
	var outcome: Variant = entry[KEY_OUTCOME]
	if not _is_text(outcome):
		return "the outcome is not a string"
	if not String(outcome).is_empty() and not StringName(outcome) in quest.outcomes:
		return "unknown outcome '%s'" % outcome
	if StringName(status) == QuestStatus.INACTIVE and not ((objectives as Array).is_empty()
			and String(approach).is_empty() and String(outcome).is_empty()):
		return "an inactive quest holds objectives, an approach or an outcome"
	return ""


static func _objectives_problem(objectives: Array, quest: QuestData) -> String:
	var seen: Dictionary[StringName, bool] = {}
	for id: Variant in objectives:
		if not _is_text(id) or String(id).is_empty():
			return "an objective id is not a non-empty string"
		var objective_id := StringName(id)
		if quest.find_objective(objective_id) == null:
			return "unknown objective '%s'" % id
		if seen.has(objective_id):
			return "objective '%s' is listed twice" % id
		seen[objective_id] = true
	return ""


## A String or StringName (JSON gives Strings; an unsaved dictionary may hold StringNames).
static func _is_text(value: Variant) -> bool:
	return value is String or value is StringName


static func _ordered_ids(progress: Dictionary[StringName, QuestProgress], registry: QuestRegistry) \
		-> Array[StringName]:
	var ordered: Array[StringName] = []
	if registry != null:
		for quest: QuestData in registry.quests:
			if quest != null and progress.has(quest.id) and not quest.id in ordered:
				ordered.append(quest.id)
	var rest: Array[String] = []
	for id: StringName in progress:
		if not id in ordered:
			rest.append(String(id))
	rest.sort()
	for id: String in rest:
		ordered.append(StringName(id))
	return ordered

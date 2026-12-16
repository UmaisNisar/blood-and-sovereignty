extends RefCounted
## The dialogue lint's registry lookups (tests/m5/dialogue_lint.gd; TDD §8.4.5 "every id resolves"): the
## ids each bridge call names, every consequence's effects, and duplicate ids in the registries. Split out
## of the lint in M7, when items and quests arrived.
##
## - Calls: flags, choice tags, characters and attitudes (M5); items, quests, quest statuses, and approach
##   and outcome ids that quest declares (M7); recruits, recruit states and loyalty bands (M10); families and
##   intelligence tiers (M11); applied consequences exist and record no consent.
## - Consequences: every effect's ids, objectives included (M7); a recruit-state effect names a registered
##   recruit and sets only met, candidate or refused (M10, Q-53); an unknown effect type is reported.
## - A registry file that doesn't exist yet counts as empty (load_items(), load_quests()), so anything
##   that names it is reported and nothing crashes.

const CONSENT := "consent"

var flags: IdRegistry
var choice_tags: IdRegistry
var consequences: ConsequenceRegistry
var characters: CharacterRegistry
var items: ItemRegistry
var quests: QuestRegistry
var recruits: RecruitRegistry


## `item_registry`, `quest_registry` and `recruit_registry` null: empty.
func _init(flag_registry: IdRegistry, tag_registry: IdRegistry, consequence_registry: ConsequenceRegistry,
		character_registry: CharacterRegistry, item_registry: ItemRegistry = null,
		quest_registry: QuestRegistry = null, recruit_registry: RecruitRegistry = null) -> void:
	flags = flag_registry
	choice_tags = tag_registry
	consequences = consequence_registry
	characters = character_registry
	items = item_registry if item_registry != null else ItemRegistry.new()
	quests = quest_registry if quest_registry != null else QuestRegistry.new()
	recruits = recruit_registry if recruit_registry != null else RecruitRegistry.new()


## The item registry at ItemRegistry.PATH, or an empty one while it doesn't exist.
static func load_items() -> ItemRegistry:
	if ResourceLoader.exists(ItemRegistry.PATH):
		var registry := load(ItemRegistry.PATH) as ItemRegistry
		if registry != null:
			return registry
	return ItemRegistry.new()


## The quest registry at QuestRegistry.PATH, or an empty one while it doesn't exist.
static func load_quests() -> QuestRegistry:
	if ResourceLoader.exists(QuestRegistry.PATH):
		var registry := load(QuestRegistry.PATH) as QuestRegistry
		if registry != null:
			return registry
	return QuestRegistry.new()


## The recruit registry at RecruitRegistry.PATH, or an empty one while it doesn't exist (M10).
static func load_recruits() -> RecruitRegistry:
	if ResourceLoader.exists(RecruitRegistry.PATH):
		var registry := load(RecruitRegistry.PATH) as RecruitRegistry
		if registry != null:
			return registry
	return RecruitRegistry.new()


## Every consequence's effects name registered ids and valid attitudes, and none records consent.
func check_consequences() -> PackedStringArray:
	var problems := PackedStringArray()
	for consequence: ConsequenceData in consequences.consequences:
		var where := "consequence '%s'" % consequence.id
		if not String(consequence.id).begins_with("csq_"):
			problems.append("%s: id must start with csq_" % where)
		problems.append_array(_consent_problems(consequence, where))
		for effect: StoryEffectData in consequence.story_effects:
			match effect.type:
				StoryEffectData.Type.SET_FLAG, StoryEffectData.Type.CLEAR_FLAG:
					if not flags.has(effect.subject):
						problems.append("%s: unregistered flag '%s'" % [where, effect.subject])
				StoryEffectData.Type.SET_ATTITUDE:
					if not characters.has(effect.subject):
						problems.append("%s: unknown character '%s'" % [where, effect.subject])
					if not Attitude.is_valid(effect.value):
						problems.append("%s: '%s' is not an attitude" % [where, effect.value])
				StoryEffectData.Type.RECORD_CHOICE:
					if not choice_tags.has(effect.subject):
						problems.append("%s: unregistered choice tag '%s'" % [where, effect.subject])
				StoryEffectData.Type.GIVE_ITEM, StoryEffectData.Type.TAKE_ITEM:
					_check_item(effect.subject, where, problems)
				StoryEffectData.Type.START_QUEST, StoryEffectData.Type.FAIL_QUEST:
					_find_quest(effect.subject, where, problems)
				StoryEffectData.Type.COMPLETE_OBJECTIVE:
					_check_quest_part(effect.subject, "objective", effect.value, where, problems)
				StoryEffectData.Type.RECORD_APPROACH:
					_check_quest_part(effect.subject, "approach", effect.value, where, problems)
				StoryEffectData.Type.RECORD_OUTCOME:
					_check_quest_part(effect.subject, "outcome", effect.value, where, problems)
				StoryEffectData.Type.SET_RECRUIT_STATE:
					_check_recruit(effect.subject, where, problems)
					if not effect.value in RecruitState.DIALOGUE_SETTABLE:
						problems.append("%s: sets recruit '%s' to '%s'; story effects may set only %s"
								% [where, effect.subject, effect.value, ", ".join(RecruitState.DIALOGUE_SETTABLE)])
				_:
					problems.append("%s: an effect of unknown type %d" % [where, effect.type])
	return problems


## No registry lists an id twice (the registries report a duplicate at lookup and use the first, so a
## second entry would be silently ignored). Counts directly, without the registries' own lookups.
func check_duplicates() -> PackedStringArray:
	var problems := PackedStringArray()
	var character_ids: Array[StringName] = []
	for character: CharacterData in characters.characters:
		character_ids.append(character.id if character != null else &"")
	var consequence_ids: Array[StringName] = []
	for consequence: ConsequenceData in consequences.consequences:
		consequence_ids.append(consequence.id if consequence != null else &"")
	_report_duplicates("character registry", character_ids, problems)
	_report_duplicates("consequence registry", consequence_ids, problems)
	_report_duplicates("flag registry", flags.ids, problems)
	_report_duplicates("choice tag registry", choice_tags.ids, problems)
	var item_ids: Array[StringName] = []
	for item: ItemData in items.items:
		item_ids.append(item.id if item != null else &"")
	var quest_ids: Array[StringName] = []
	for quest: QuestData in quests.quests:
		quest_ids.append(quest.id if quest != null else &"")
	_report_duplicates("item registry", item_ids, problems)
	_report_duplicates("quest registry", quest_ids, problems)
	var recruit_ids: Array[StringName] = []
	for recruit: RecruitData in recruits.recruits:
		recruit_ids.append(recruit.id if recruit != null else &"")
	_report_duplicates("recruit registry", recruit_ids, problems)
	return problems


func _report_duplicates(registry: String, ids: Array[StringName], problems: PackedStringArray) -> void:
	var seen: Dictionary[StringName, bool] = {}
	for id: StringName in ids:
		if id.is_empty():
			problems.append("%s: an entry has no id" % registry)
		elif seen.has(id):
			problems.append("%s: '%s' is listed more than once" % [registry, id])
		seen[id] = true


## The ids of one bridge call `story.<method>(args…)`, whose arity the lint has already checked.
func check_call(method: String, args: Array[String], where: String, problems: PackedStringArray) -> void:
	match method:
		"has_flag":
			if not flags.has(StringName(args[0])):
				problems.append("%s: unregistered flag '%s'" % [where, args[0]])
		"has_choice":
			if not choice_tags.has(StringName(args[0])):
				problems.append("%s: unregistered choice tag '%s'" % [where, args[0]])
		"attitude_is":
			if not characters.has(StringName(args[0])):
				problems.append("%s: unknown character '%s'" % [where, args[0]])
			if not Attitude.is_valid(StringName(args[1])):
				problems.append("%s: '%s' is not an attitude" % [where, args[1]])
		"has_item":
			_check_item(StringName(args[0]), where, problems)
		"talks_with", "talked_recently":  # M14 (H3)
			if not characters.has(StringName(args[0])):
				problems.append("%s: unknown character '%s'" % [where, args[0]])
		"quest_status_is":
			_find_quest(StringName(args[0]), where, problems)
			if not QuestStatus.is_valid(StringName(args[1])):
				problems.append("%s: '%s' is not a quest status" % [where, args[1]])
		"quest_approach_is":
			_check_quest_part(StringName(args[0]), "approach", StringName(args[1]), where, problems)
		"quest_outcome_is":
			_check_quest_part(StringName(args[0]), "outcome", StringName(args[1]), where, problems)
		"recruit_state_is":
			_check_recruit(StringName(args[0]), where, problems)
			if not RecruitState.is_valid(StringName(args[1])):
				problems.append("%s: '%s' is not a recruit state" % [where, args[1]])
		"loyalty_band_is":
			_check_recruit(StringName(args[0]), where, problems)
			if not StringName(args[1]) in RecruitState.BANDS:
				problems.append("%s: '%s' is not a loyalty band" % [where, args[1]])
		"intel_tier_is":
			if not StringName(args[0]) in Politics.FAMILIES:
				problems.append("%s: '%s' is not a family" % [where, args[0]])
			if not StringName(args[1]) in Politics.TIERS:
				problems.append("%s: '%s' is not an intelligence tier" % [where, args[1]])
		"apply":
			var consequence := consequences.find(StringName(args[0]))
			if consequence == null:
				problems.append("%s: unregistered consequence '%s'" % [where, args[0]])
			else:
				problems.append_array(_consent_problems(consequence, where))


func _check_item(id: StringName, where: String, problems: PackedStringArray) -> void:
	if not items.has(id):
		problems.append("%s: unknown item '%s' (not in the item registry)" % [where, id])


func _check_recruit(id: StringName, where: String, problems: PackedStringArray) -> void:
	if not recruits.has(id):
		problems.append("%s: unknown recruit '%s' (not in the recruit registry)" % [where, id])


## The quest `id`, or null with a problem.
func _find_quest(id: StringName, where: String, problems: PackedStringArray) -> QuestData:
	var quest := quests.find(id)
	if quest == null:
		problems.append("%s: unknown quest '%s' (not in the quest registry)" % [where, id])
	return quest


## `part` ("objective", "approach" or "outcome") `id` is declared by quest `quest_id`.
func _check_quest_part(quest_id: StringName, part: String, id: StringName, where: String,
		problems: PackedStringArray) -> void:
	var quest := _find_quest(quest_id, where, problems)
	if quest == null:
		return
	var declared: bool = false
	match part:
		"objective":
			declared = quest.find_objective(id) != null
		"approach":
			declared = quest.find_approach(id) != null
		"outcome":
			declared = not id.is_empty() and id in quest.outcomes
	if not declared:
		problems.append("%s: quest '%s' declares no %s '%s'" % [where, quest_id, part, id])


func _consent_problems(consequence: ConsequenceData, where: String) -> PackedStringArray:
	var problems := PackedStringArray()
	for effect: StoryEffectData in consequence.story_effects:
		if CONSENT in String(effect.subject).to_lower() or CONSENT in String(effect.value).to_lower():
			problems.append("%s: '%s' records consent, which only the recruitment flow may do" \
					% [where, consequence.id])
	return problems

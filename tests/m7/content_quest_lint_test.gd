extends GdUnitTestSuite
## The quest and item content lint (tests/m7/content_quest_lint.gd) over the real content: the quest, item
## and consequence registries, every location's PresenceConditions and every dialogue file. The last tests
## plant one of each problem in built-in registries and expect the lint to report each, so the lint is shown
## to fail when content is wrong.

const Lint := preload("res://tests/m7/content_quest_lint.gd")
const LOCATION_REGISTRY := "res://content/locations/location_registry.tres"
const DIALOGUE_DIR := "res://content/dialogue"


func test_the_real_content_passes() -> void:
	var lint := _real_lint()
	assert_int(lint.quests.quests.size()).is_greater_equal(1)
	assert_int(lint.items.items.size()).is_greater_equal(3)
	assert_int(lint.dialogues.size()).is_greater_equal(1)
	assert_array(Array(lint.check_all())).is_empty()


func test_the_demo_quest_is_held_to_the_main_story_rules() -> void:
	var quest := (_real_lint().quests).find(&"quest_demo_broken_seal")
	assert_object(quest).is_not_null()
	assert_bool(quest.main_story).is_true()
	assert_str(String(quest.convergence_objective)).is_equal("obj_demo_settle")
	var unconditional: Array[StringName] = []
	for approach: ApproachData in quest.approaches:
		if approach.available_if.is_empty():
			unconditional.append(approach.id)
	assert_array(unconditional).contains([&"talk"])


func test_the_lint_reports_every_planted_problem() -> void:
	var lint := _broken_lint()
	var text := "\n".join(lint.check_all())
	for expected: String in [
		"quest registry: 'quest_x_twice' is listed more than once",
		"quest registry: 'x_no_prefix' must start with quest_",
		"item registry: 'item_x_twice' is listed more than once",
		"item 'item_x_twice': needs a display name and a description",
		"quest 'quest_x_twice' objectives: 'obj_x_a' is listed more than once",
		"quest 'quest_x_twice' approaches: 'talk' is listed more than once",
		"quest 'quest_x_twice' outcomes: 'spared' is listed more than once",
		"quest 'quest_x_twice': approach 'talk' has verb 'charm'",
		"quest 'quest_x_twice': approach 'talk' lists unknown objective 'obj_x_missing'",
		"quest 'quest_x_twice' approach 'talk' consequence: unknown consequence 'csq_x_missing'",
		"quest 'quest_x_twice' on_complete: unknown consequence 'csq_x_missing'",
		"quest 'quest_x_twice': convergence objective 'obj_x_missing' is not one of its objectives",
		"quest 'quest_x_twice': a main-story quest needs a convergence objective",
		"quest 'quest_x_twice': a main-story quest needs an approach with no conditions",
		"quest 'quest_x_twice' approach 'talk': condition on unknown item 'item_x_missing'",
		"quest 'quest_x_twice': condition on unregistered flag 'flag_x_missing'",
		"quest 'quest_x_twice': condition on unregistered choice tag 'tag_x_missing'",
		"quest 'quest_x_twice': condition on unknown character 'char_x_missing'",
		"quest 'quest_x_twice': 'grateful' is not an attitude",
		"quest 'quest_x_twice': quest 'quest_x_twice' has no approach 'fly'",
		"quest 'quest_x_twice': quest 'quest_x_twice' has no outcome 'freed'",
		"quest 'quest_x_twice': unknown quest 'quest_x_missing'",
		"quest 'x_no_prefix': the convergence objective must be required and belong to no approach",
		"consequence 'csq_x': unknown item 'item_x_missing'",
		"consequence 'csq_x': unknown quest 'quest_x_missing'",
		"consequence 'csq_x': quest 'quest_x_twice' has no objective 'obj_x_missing'",
		"consequence 'csq_x': quest 'quest_x_twice' has no approach 'sneak'",
		"consequence 'csq_x': quest 'quest_x_twice' has no outcome 'freed'",
		"Yard/Npc/PresenceCondition: 'done' is not a quest status",
		"x.dialogue:2: has_item on unknown item [\"item_x_missing\"]",
		"x.dialogue:3: quest 'quest_x_twice' has no outcome 'freed'",
		"x.dialogue:4: unknown quest 'quest_x_missing'",
		"item 'item_x_unused': no consequence gives it",
		"item 'item_x_unused': no condition or dialogue reads it",
		"item 'item_x_no_purpose': needs a purpose",
		"item 'item_x_document': a document needs its full text in body",
	]:
		assert_str(text).contains(expected)
	# A document is read in the Notes, not by a condition (M14 plan E3); evidence still must be.
	assert_str(text).not_contains("item 'item_x_read_note': no condition or dialogue reads it")
	assert_str(text).not_contains("item 'item_x_read_note': a document needs")
	assert_str(text).contains("item 'item_x_no_purpose': no condition or dialogue reads it")


func test_the_lint_accepts_well_formed_content() -> void:
	var lint := _broken_lint()
	lint.quests.quests = [_quest(&"quest_x_ok", [&"obj_x_settle"], [_approach(&"talk", &"talk", [])], &"obj_x_settle")]
	lint.items.items = []
	lint.consequences.consequences = []
	lint.extra_conditions = []
	lint.dialogues = {}
	assert_array(Array(lint.check_all())).is_empty()


func _real_lint() -> Lint:
	var lint := Lint.new(load(QuestRegistry.PATH) as QuestRegistry, load(ItemRegistry.PATH) as ItemRegistry,
			load(ConsequenceRegistry.PATH) as ConsequenceRegistry)
	lint.flags = load(IdRegistry.FLAGS_PATH) as IdRegistry
	lint.choice_tags = load(IdRegistry.CHOICE_TAGS_PATH) as IdRegistry
	lint.characters = load(CharacterRegistry.PATH) as CharacterRegistry
	var locations := load(LOCATION_REGISTRY) as LocationRegistry
	for id: StringName in locations.scenes:
		var root := (load(locations.scene_path(id)) as PackedScene).instantiate()
		for node: Node in root.find_children("*", "PresenceCondition", true, false):
			for condition: ConditionData in (node as PresenceCondition).conditions:
				lint.extra_conditions.append({"condition": condition, "where": "%s/%s" % [id, root.get_path_to(node)]})
		root.free()
	for file: String in DirAccess.get_files_at(DIALOGUE_DIR):
		if file.get_extension() == "dialogue":
			var path := DIALOGUE_DIR.path_join(file)
			lint.dialogues[path] = FileAccess.get_file_as_string(path)
	return lint


## One of each problem, in registries built here.
func _broken_lint() -> Lint:
	var held := ConditionData.new()
	held.type = ConditionData.Type.ITEM_HELD
	held.subject = &"item_x_missing"
	var twice := _quest(&"quest_x_twice", [&"obj_x_a", &"obj_x_a"],
			[_approach(&"talk", &"charm", [&"obj_x_missing"], [held]), _approach(&"talk", &"talk", [], [held])],
			&"obj_x_missing")
	twice.approaches[0].consequence = &"csq_x_missing"
	twice.on_complete = &"csq_x_missing"
	twice.outcomes = [&"spared", &"spared"]
	twice.start_conditions = [_condition(ConditionData.Type.FLAG_SET, &"flag_x_missing"),
			_condition(ConditionData.Type.CHOICE_RECORDED, &"tag_x_missing"),
			_condition(ConditionData.Type.ATTITUDE_IN, &"char_x_missing", [&"grateful"])]
	twice.fail_conditions = [_condition(ConditionData.Type.QUEST_APPROACH_IN, &"quest_x_twice", [&"fly"]),
			_condition(ConditionData.Type.QUEST_OUTCOME_IN, &"quest_x_twice", [&"freed"]),
			_condition(ConditionData.Type.QUEST_STATUS_IN, &"quest_x_missing", [&"active"])]
	var unprefixed := _quest(&"x_no_prefix", [&"obj_x_b"], [_approach(&"talk", &"talk", [&"obj_x_b"])], &"obj_x_b")
	var quests := QuestRegistry.new()
	quests.quests = [twice, _quest(&"quest_x_twice", [], [], &""), unprefixed]
	var items := ItemRegistry.new()
	items.items = [_item(&"item_x_twice"), _item(&"item_x_twice"), _item(&"item_x_unused"), _item(&"item_x_no_purpose"),
			_item(&"item_x_document"), _item(&"item_x_read_note")]
	items.items[1].description = ""
	items.items[3].purpose = " "
	items.items[4].kind = ItemData.Kind.DOCUMENT
	items.items[5].kind = ItemData.Kind.DOCUMENT
	items.items[5].body = "Read me again."
	var bundle := ConsequenceData.new()
	bundle.id = &"csq_x"
	bundle.story_effects = [_effect(StoryEffectData.Type.GIVE_ITEM, &"item_x_missing"),
			_effect(StoryEffectData.Type.GIVE_ITEM, &"item_x_twice"),
			_effect(StoryEffectData.Type.START_QUEST, &"quest_x_missing"),
			_effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, &"quest_x_twice", &"obj_x_missing"),
			_effect(StoryEffectData.Type.RECORD_APPROACH, &"quest_x_twice", &"sneak"),
			_effect(StoryEffectData.Type.RECORD_OUTCOME, &"quest_x_twice", &"freed")]
	var consequences := ConsequenceRegistry.new()
	consequences.consequences = [bundle]
	var lint := Lint.new(quests, items, consequences)
	var status := ConditionData.new()
	status.type = ConditionData.Type.QUEST_STATUS_IN
	status.subject = &"quest_x_twice"
	status.values = [&"done"]
	lint.extra_conditions.append({"condition": status, "where": "Yard/Npc/PresenceCondition"})
	lint.dialogues["x.dialogue"] = "~ start\n- A [if story.has_item(\"item_x_missing\") /] [#approach=diplomatic]\n" \
			+ "- B [if story.quest_outcome_is(\"quest_x_twice\", \"freed\") /] [#approach=diplomatic]\n" \
			+ "- C [if story.quest_status_is(\"quest_x_missing\", \"active\") and story.has_item(\"item_x_twice\") /] [#approach=diplomatic]\n"
	return lint


static func _quest(id: StringName, objective_ids: Array[StringName], approaches: Array[ApproachData],
		convergence: StringName) -> QuestData:
	var quest := QuestData.new()
	quest.id = id
	for objective_id: StringName in objective_ids:
		var objective := ObjectiveData.new()
		objective.id = objective_id
		quest.objectives.append(objective)
	quest.approaches = approaches
	quest.convergence_objective = convergence
	return quest


static func _approach(id: StringName, verb: StringName, objective_ids: Array[StringName],
		available_if: Array[ConditionData] = []) -> ApproachData:
	var approach := ApproachData.new()
	approach.id = id
	approach.verb = verb
	approach.objectives = objective_ids
	approach.available_if = available_if
	return approach


static func _condition(type: ConditionData.Type, subject: StringName,
		values: Array[StringName] = []) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = type
	condition.subject = subject
	condition.values = values
	return condition


static func _item(id: StringName) -> ItemData:
	var item := ItemData.new()
	item.id = id
	item.display_name = "Name"
	item.description = "Words."
	item.purpose = "Why."
	return item


static func _effect(type: StoryEffectData.Type, subject: StringName, value: StringName = &"") -> StoryEffectData:
	var effect := StoryEffectData.new()
	effect.type = type
	effect.subject = subject
	effect.value = value
	return effect

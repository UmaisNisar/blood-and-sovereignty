extends GdUnitTestSuite
## The dialogue lint (TDD §8.4.4 criterion 2, §8.4.5) over every file in content/dialogue/, the
## consequence registry, and the imported copies. Tests run the lint on planted violations and expect each
## one, so the lint is shown to fail when content is wrong. M7 adds the item and quest queries and effects,
## checked against in-memory fixture registries; M10 the recruit queries and the recruit-state effect; M11 the
## intelligence-tier query.

const DialogueLint := preload("res://tests/m5/dialogue_lint.gd")
const DIALOGUE_DIR := "res://content/dialogue"
const VIOLATIONS := "res://tests/m5/fixtures/dialogue_lint_violations.dialogue.txt"
## One expected problem per planted violation (substrings of the lint's messages).
const EXPECTED: Array[String] = [
	"`using` exposes an autoload",
	"a mutation may only be do story.apply",
	"'GameState.set_flag' is not the bridge",
	"unregistered flag 'flag_typo'",
	"unregistered consequence 'csq_typo'",
	"unknown character 'char_nobody'",
	"'angry' is not an attitude",
	"unregistered choice tag 'tag_typo'",
	"unknown speaker 'char_stranger'",
	"random lines are not allowed",
	"random alternatives",
	"'roll_dice()' is not a bridge call",
	"'csq_record_consent': dialogue never records consent",
	"'csq_demo_fixture_promise' records consent",
	"`set` assigns state",
	"expressions in text",
	"inline mutations are not allowed",
	"story.apply() belongs in a `do` line",
	"'story.source' is not the bridge",
	"story.has_flag() takes 1 string literal(s)",
	"exactly one [#approach=…] tag (found 0)",
	"'charming' is not an approach",
	"every response in this choice has a condition",
	"unknown item 'item_typo' (not in the item registry)",
	"unknown quest 'quest_typo' (not in the quest registry)",
	"'done' is not a quest status",
	"quest 'quest_demo_fixture' declares no approach 'approach_typo'",
	"quest 'quest_demo_fixture' declares no outcome 'outcome_typo'",
	"story.quest_outcome_is() takes 2 string literal(s)",
	"unknown recruit 'recruit_typo' (not in the recruit registry)",
	"'dead' is not a recruit state",
	"'loyal' is not a loyalty band",
	"story.loyalty_band_is() takes 2 string literal(s)",
	"'family_typo' is not a family",
	"'perfect' is not an intelligence tier",
	"story.intel_tier_is() takes 2 string literal(s)",
	"'story.record_consent' is not the bridge",
	"only story.talks_with() may be compared",
	"story.talks_with() compares only with a whole number",
	"unknown character 'char_nobody_talks'",
]
## Planted cases the lint must report on their own line (fixture text -> expected problem), so a problem
## found on a neighbouring line can't stand in for them.
const EXPECTED_ON_LINE: Dictionary[String, String] = {
	"[do\tstory.apply": "inline mutations are not allowed",
	"[wait=story.has_flag": "[wait=…] takes only a number of seconds",
	"far too long for its row": "a response is 86 characters; one row holds 80",
}
## Fixture lines the lint must accept: a plain pause, and the M7 queries with ids the fixture registries
## declare.
const ALLOWED_LINES: Array[String] = ["[wait=0.5]", "if story.has_item(\"item_demo_fixture\")",
		"if story.quest_status_is(\"quest_demo_fixture\", \"active\")",
		"if story.recruit_state_is(\"recruit_demo_fixture\", \"candidate\")",
		"if story.intel_tier_is(\"family_draven\", \"excellent\")",
		"if story.talks_with(\"char_demo_lamplighter\") > 0 and not story.talked_recently(\"char_demo_lamplighter\")"]
const FIXTURE_ITEM := &"item_demo_fixture"
const FIXTURE_QUEST := &"quest_demo_fixture"
const FIXTURE_RECRUIT := &"recruit_demo_fixture"


func test_every_dialogue_file_passes_the_lint() -> void:
	var files := _dialogue_files()
	assert_array(Array(files)).is_not_empty()
	var problems := PackedStringArray()
	for path: String in files:
		problems.append_array(_lint().check_file(path))
	assert_array(Array(problems)).is_empty()


func test_every_consequence_names_registered_ids() -> void:
	assert_array(Array(_lint().check_consequences())).is_empty()


func test_no_registry_lists_an_id_twice() -> void:
	assert_array(Array(_lint().check_duplicates())).is_empty()


## Planted duplicates, one per registry, built in memory so the real registries never hold them.
func test_the_duplicate_check_reports_each_registry() -> void:
	var characters := CharacterRegistry.new()
	var character := CharacterData.new()
	character.id = &"char_demo_twin"
	characters.characters = [character, character.duplicate() as CharacterData]
	var consequences := ConsequenceRegistry.new()
	consequences.consequences = [_consequence(&"csq_demo_twin", StoryEffectData.Type.SET_FLAG, &"flag_a"),
			_consequence(&"csq_demo_twin", StoryEffectData.Type.SET_FLAG, &"flag_b")]
	var flag_ids := IdRegistry.new()
	flag_ids.ids = [&"flag_demo_twin", &"flag_demo_other", &"flag_demo_twin"]
	var tag_ids := IdRegistry.new()
	tag_ids.ids = [&"tag_twin", &"tag_twin"]
	var items := _fixture_items()
	items.items.append(items.items[0].duplicate() as ItemData)
	var quests := _fixture_quests()
	quests.quests.append(quests.quests[0].duplicate() as QuestData)
	var recruits := _fixture_recruits()
	recruits.recruits.append(recruits.recruits[0].duplicate() as RecruitData)
	var problems := "\n".join(DialogueLint.new(flag_ids, tag_ids, consequences, characters, items, quests,
			recruits).check_duplicates())
	for expected: String in ["character registry: 'char_demo_twin' is listed more than once",
			"consequence registry: 'csq_demo_twin' is listed more than once",
			"flag registry: 'flag_demo_twin' is listed more than once",
			"choice tag registry: 'tag_twin' is listed more than once",
			"item registry: 'item_demo_fixture' is listed more than once",
			"quest registry: 'quest_demo_fixture' is listed more than once",
			"recruit registry: 'recruit_demo_fixture' is listed more than once"]:
		assert_str(problems).contains(expected)


## A .dialogue file is compiled on import; until `--import` runs, the game and the tests see the old copy.
## Compares every compiled line in full (conditions, mutations, tags, speakers, jumps, text), not just the
## text, because the edits that change state are the ones that must not go unnoticed.
func test_imported_dialogue_matches_its_source() -> void:
	for path: String in _dialogue_files():
		var resource := load(path) as DialogueResource
		assert_object(resource).override_failure_message("%s is not imported; run --import" % path).is_not_null()
		if resource == null:
			continue
		var source := DMCompiler.compile_string(FileAccess.get_file_as_string(path), path)
		var stale: Array[String] = []
		var keys: Array = source.lines.keys()
		for key: Variant in resource.lines:
			if not key in keys:
				keys.append(key)
		for key: Variant in keys:
			var compiled: Variant = _comparable(source.lines.get(key, {}))
			var imported: Variant = _comparable(resource.lines.get(key, {}))
			if var_to_str(compiled) != var_to_str(imported):
				stale.append("line %d: imported %s, source %s" % [int(str(key)) + 1, var_to_str(imported), var_to_str(compiled)])
		DialogueSession._unlink(resource)
		assert_array(stale).override_failure_message("%s: the imported copy is stale; run --import\n%s"
				% [path, "\n".join(stale)]).is_empty()


func test_the_lint_reports_every_planted_violation() -> void:
	var problems := _lint(_registry_with_a_consent_bundle(), _fixture_items(), _fixture_quests(),
			_fixture_recruits()).check_file(VIOLATIONS)
	var missing: Array[String] = []
	for expected: String in EXPECTED:
		if not _any_contains(problems, expected):
			missing.append(expected)
	for fragment: String in EXPECTED_ON_LINE:
		var where := "%s:%d: " % [VIOLATIONS, _fixture_line(fragment)]
		if not _any_contains(problems, where + EXPECTED_ON_LINE[fragment]):
			missing.append(where + EXPECTED_ON_LINE[fragment])
	assert_array(missing).override_failure_message("Not reported: %s\nReported:\n%s"
			% [missing, "\n".join(problems)]).is_empty()
	for line: String in ALLOWED_LINES:
		assert_int(_fixture_line(line)).override_failure_message("fixture has no '%s'" % line).is_greater(0)
		var allowed := "%s:%d:" % [VIOLATIONS, _fixture_line(line)]
		assert_bool(_any_contains(problems, allowed)).override_failure_message(
				"%s should pass the lint:\n%s" % [line, "\n".join(problems)]).is_false()


func test_the_consequence_check_reports_bad_ids() -> void:
	var registry := ConsequenceRegistry.new()
	registry.consequences = [_consequence(&"bad_prefix", StoryEffectData.Type.SET_FLAG, &"flag_typo"),
			_consequence(&"csq_a", StoryEffectData.Type.SET_ATTITUDE, &"char_nobody", &"angry"),
			_consequence(&"csq_b", StoryEffectData.Type.RECORD_CHOICE, &"tag_typo"),
			_consequence(&"csq_c", StoryEffectData.Type.SET_FLAG, &"flag_consent_given")]
	var problems := "\n".join(_lint(registry).check_consequences())
	for expected: String in ["id must start with csq_", "unregistered flag 'flag_typo'",
			"unknown character 'char_nobody'", "'angry' is not an attitude", "unregistered choice tag 'tag_typo'",
			"'csq_c' records consent"]:
		assert_str(problems).contains(expected)


## M7: item and quest effects name ids that exist, and objectives, approaches and outcomes that their quest
## declares. One planted violation per rule, and the valid effects of every type report nothing.
func test_the_consequence_check_reports_bad_item_and_quest_ids() -> void:
	var registry := ConsequenceRegistry.new()
	registry.consequences = [
		_consequence(&"csq_give", StoryEffectData.Type.GIVE_ITEM, &"item_typo"),
		_consequence(&"csq_take", StoryEffectData.Type.TAKE_ITEM, &"item_typo_taken"),
		_consequence(&"csq_start", StoryEffectData.Type.START_QUEST, &"quest_typo"),
		_consequence(&"csq_fail", StoryEffectData.Type.FAIL_QUEST, &"quest_typo_failed"),
		_consequence(&"csq_objective", StoryEffectData.Type.COMPLETE_OBJECTIVE, FIXTURE_QUEST, &"obj_typo"),
		_consequence(&"csq_objective_quest", StoryEffectData.Type.COMPLETE_OBJECTIVE, &"quest_typo_objective",
				&"obj_demo_fixture_find"),
		_consequence(&"csq_approach", StoryEffectData.Type.RECORD_APPROACH, FIXTURE_QUEST, &"approach_typo"),
		_consequence(&"csq_outcome", StoryEffectData.Type.RECORD_OUTCOME, FIXTURE_QUEST, &"outcome_typo"),
		_consequence(&"csq_outcome_empty", StoryEffectData.Type.RECORD_OUTCOME, FIXTURE_QUEST),
	]
	var problems := "\n".join(_lint(registry, _fixture_items(), _fixture_quests()).check_consequences())
	for expected: String in [
		"consequence 'csq_give': unknown item 'item_typo'",
		"consequence 'csq_take': unknown item 'item_typo_taken'",
		"consequence 'csq_start': unknown quest 'quest_typo'",
		"consequence 'csq_fail': unknown quest 'quest_typo_failed'",
		"consequence 'csq_objective': quest 'quest_demo_fixture' declares no objective 'obj_typo'",
		"consequence 'csq_objective_quest': unknown quest 'quest_typo_objective'",
		"consequence 'csq_approach': quest 'quest_demo_fixture' declares no approach 'approach_typo'",
		"consequence 'csq_outcome': quest 'quest_demo_fixture' declares no outcome 'outcome_typo'",
		"consequence 'csq_outcome_empty': quest 'quest_demo_fixture' declares no outcome ''",
	]:
		assert_str(problems).contains(expected)

	var valid := ConsequenceRegistry.new()
	valid.consequences = [
		_consequence(&"csq_give", StoryEffectData.Type.GIVE_ITEM, FIXTURE_ITEM),
		_consequence(&"csq_take", StoryEffectData.Type.TAKE_ITEM, FIXTURE_ITEM),
		_consequence(&"csq_start", StoryEffectData.Type.START_QUEST, FIXTURE_QUEST),
		_consequence(&"csq_fail", StoryEffectData.Type.FAIL_QUEST, FIXTURE_QUEST),
		_consequence(&"csq_objective", StoryEffectData.Type.COMPLETE_OBJECTIVE, FIXTURE_QUEST,
				&"obj_demo_fixture_find"),
		_consequence(&"csq_approach", StoryEffectData.Type.RECORD_APPROACH, FIXTURE_QUEST, &"talk"),
		_consequence(&"csq_outcome", StoryEffectData.Type.RECORD_OUTCOME, FIXTURE_QUEST, &"spared"),
	]
	assert_array(Array(_lint(valid, _fixture_items(), _fixture_quests()).check_consequences())).is_empty()


## M10: a recruit-state effect names a registered recruit and sets only met, candidate or refused (Q-53):
## recruiting, transitioning and the rest belong to the recruitment flow and dawn. The valid ones pass.
func test_the_consequence_check_reports_bad_recruit_state_effects() -> void:
	var registry := ConsequenceRegistry.new()
	registry.consequences = [
		_consequence(&"csq_unknown", StoryEffectData.Type.SET_RECRUIT_STATE, &"recruit_typo", RecruitState.MET),
		_consequence(&"csq_recruited", StoryEffectData.Type.SET_RECRUIT_STATE, FIXTURE_RECRUIT, RecruitState.RECRUITED),
		_consequence(&"csq_active", StoryEffectData.Type.SET_RECRUIT_STATE, FIXTURE_RECRUIT, RecruitState.ACTIVE),
		_consequence(&"csq_empty", StoryEffectData.Type.SET_RECRUIT_STATE, FIXTURE_RECRUIT),
	]
	var problems := "\n".join(_lint(registry, null, null, _fixture_recruits()).check_consequences())
	for expected: String in [
		"consequence 'csq_unknown': unknown recruit 'recruit_typo' (not in the recruit registry)",
		"consequence 'csq_recruited': sets recruit 'recruit_demo_fixture' to 'recruited'; story effects may set only met, candidate, refused",
		"consequence 'csq_active': sets recruit 'recruit_demo_fixture' to 'active'",
		"consequence 'csq_empty': sets recruit 'recruit_demo_fixture' to ''",
	]:
		assert_str(problems).contains(expected)
	assert_str(problems).not_contains("csq_unknown': sets recruit")

	var valid := ConsequenceRegistry.new()
	for state: StringName in RecruitState.DIALOGUE_SETTABLE:
		valid.consequences.append(_consequence(StringName("csq_" + String(state)), StoryEffectData.Type.SET_RECRUIT_STATE,
				FIXTURE_RECRUIT, state))
	assert_array(Array(_lint(valid, null, null, _fixture_recruits()).check_consequences())).is_empty()


## A registry file that doesn't exist yet counts as empty: anything naming it is reported, nothing crashes.
func test_missing_item_and_quest_registries_count_as_empty() -> void:
	var registry := ConsequenceRegistry.new()
	registry.consequences = [_consequence(&"csq_give", StoryEffectData.Type.GIVE_ITEM, FIXTURE_ITEM),
			_consequence(&"csq_start", StoryEffectData.Type.START_QUEST, FIXTURE_QUEST)]
	var lint := DialogueLint.new(load(IdRegistry.FLAGS_PATH) as IdRegistry,
			load(IdRegistry.CHOICE_TAGS_PATH) as IdRegistry, registry, load(CharacterRegistry.PATH) as CharacterRegistry)
	var problems := "\n".join(lint.check_consequences())
	assert_str(problems).contains("unknown item 'item_demo_fixture'")
	assert_str(problems).contains("unknown quest 'quest_demo_fixture'")
	assert_array(Array(lint.check_duplicates())).is_empty()


## The real registries, except those given. The item, quest and recruit registries count as empty while
## their files don't exist (DialogueLint.load_items(), load_quests(), load_recruits()).
func _lint(consequences: ConsequenceRegistry = null, items: ItemRegistry = null,
		quests: QuestRegistry = null, recruits: RecruitRegistry = null) -> DialogueLint:
	if consequences == null:
		consequences = load(ConsequenceRegistry.PATH) as ConsequenceRegistry
	return DialogueLint.new(load(IdRegistry.FLAGS_PATH) as IdRegistry,
			load(IdRegistry.CHOICE_TAGS_PATH) as IdRegistry, consequences,
			load(CharacterRegistry.PATH) as CharacterRegistry,
			items if items != null else DialogueLint.load_items(),
			quests if quests != null else DialogueLint.load_quests(),
			recruits if recruits != null else DialogueLint.load_recruits())


## One recruit, built in memory (M10).
func _fixture_recruits() -> RecruitRegistry:
	var recruit := RecruitData.new()
	recruit.id = FIXTURE_RECRUIT
	var registry := RecruitRegistry.new()
	registry.recruits = [recruit]
	return registry


## One evidence item, built in memory.
func _fixture_items() -> ItemRegistry:
	var item := ItemData.new()
	item.id = FIXTURE_ITEM
	var registry := ItemRegistry.new()
	registry.items = [item]
	return registry


## One quest with an objective, the approaches `talk` and `investigate`, and the outcome `spared`.
func _fixture_quests() -> QuestRegistry:
	var objective := ObjectiveData.new()
	objective.id = &"obj_demo_fixture_find"
	var talk := ApproachData.new()
	talk.id = &"talk"
	var investigate := ApproachData.new()
	investigate.id = &"investigate"
	investigate.verb = &"investigate"
	var quest := QuestData.new()
	quest.id = FIXTURE_QUEST
	quest.objectives = [objective]
	quest.approaches = [talk, investigate]
	quest.convergence_objective = objective.id
	quest.outcomes = [&"spared"]
	var registry := QuestRegistry.new()
	registry.quests = [quest]
	return registry


func _dialogue_files() -> PackedStringArray:
	var paths := PackedStringArray()
	for file: String in DirAccess.get_files_at(DIALOGUE_DIR):
		if file.get_extension() == "dialogue":
			paths.append(DIALOGUE_DIR.path_join(file))
	return paths


## A line's data in a form that compares by value: keys sorted, StringNames and typed arrays made plain.
## Drops the `resource` key that Dialogue Manager 4.1.0 writes into the imported copy at run time.
func _comparable(value: Variant, top_level: bool = true) -> Variant:
	if value is Dictionary:
		var dictionary: Dictionary = value
		var keys: Array[String] = []
		for key: Variant in dictionary:
			if not (top_level and str(key) == "resource"):
				keys.append(str(key))
		keys.sort()
		var pairs: Array = []
		for key: String in keys:
			pairs.append([key, _comparable(dictionary[key] if dictionary.has(key) else dictionary[StringName(key)], false)])
		return pairs
	if value is Array or value is PackedStringArray:
		var items: Array = []
		for item: Variant in value:
			items.append(_comparable(item, false))
		return items
	if value is StringName:
		return String(value)
	return value


## The 1-based number of the first fixture line containing `fragment`, or 0.
func _fixture_line(fragment: String) -> int:
	var lines := FileAccess.get_file_as_string(VIOLATIONS).split("\n")
	for i: int in lines.size():
		if fragment in lines[i]:
			return i + 1
	return 0


func _any_contains(problems: PackedStringArray, expected: String) -> bool:
	for problem: String in problems:
		if expected in problem:
			return true
	return false


## The real bundles plus one that records consent, which dialogue must never apply.
func _registry_with_a_consent_bundle() -> ConsequenceRegistry:
	var registry := ConsequenceRegistry.new()
	registry.consequences = (load(ConsequenceRegistry.PATH) as ConsequenceRegistry).consequences.duplicate()
	registry.consequences.append(_consequence(&"csq_demo_fixture_promise", StoryEffectData.Type.SET_FLAG,
			&"flag_recruit_consent_given"))
	return registry


func _consequence(id: StringName, type: StoryEffectData.Type, subject: StringName,
		value: StringName = &"") -> ConsequenceData:
	var effect := StoryEffectData.new()
	effect.type = type
	effect.subject = subject
	effect.value = value
	var consequence := ConsequenceData.new()
	consequence.id = id
	consequence.story_effects = [effect]
	return consequence

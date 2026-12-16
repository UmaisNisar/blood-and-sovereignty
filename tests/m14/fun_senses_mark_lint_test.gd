extends GdUnitTestSuite
## The investigation-mark lint (M14 §4G F1): every SensesMark placed in a built location (F4 places them through its
## content layer) follows the disclosure and text rules: a line has no digit (Q-51) and fits (SensesNote's limit); a
## SensesDetail has its line; every condition is valid (the factions lint's check over the real registries); a
## SensesLead names a registered quest; a `sensed_consequence` is registered and comes with a registered `sensed_flag`
## (else it would apply again on every visit, like an Inspectable's); the radius is set (Senses is local). Then planted
## problems, each expected in the report, so the lint can fail.

const NoteLint := preload("res://tests/m14/senses_note_lint_test.gd")
const FactionsLint := preload("res://tests/m11/content_factions_lint.gd")
const RecruitLint := preload("res://tests/m10/content_recruit_lint.gd")
const LOCATIONS := "res://world/locations"

var _digit := RegEx.create_from_string("[0-9]")


func test_every_placed_mark_passes() -> void:
	var problems := PackedStringArray()
	var marks: int = 0
	for path: String in NoteLint._scenes(LOCATIONS):
		var root := (load(path) as PackedScene).instantiate()
		for node: Node in root.find_children("*", "", true, false):
			if node is SensesMark:
				marks += 1
				problems.append_array(check(node as SensesMark, "%s:%s" % [path, root.get_path_to(node)]))
		root.free()
	print("SENSES_MARK_LINT marks=%d problems=%d" % [marks, problems.size()])
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func test_the_lint_reports_planted_problems() -> void:
	var detail := SensesDetail.new()
	detail.radius = 0.0
	var lead := SensesLead.new()
	lead.senses_line = "3 men came through here, and they were in a great hurry about it."
	lead.sensed_consequence = &"csq_not_registered"
	var unknown := ConditionData.new()
	unknown.subject = &"flag_x_not_registered"
	lead.conditions = [unknown]
	var lost := SensesLead.new()
	lost.lead_quest = &"quest_not_registered"
	lost.sensed_flag = &"flag_y_not_registered"
	var text := "\n".join(check(detail, "detail") + check(lead, "lead") + check(lost, "lost"))
	for expected: String in ["detail: a SensesDetail needs its line", "detail: radius 0", "lead: has a digit",
			"lead: longer than", "flag_x_not_registered", "lead: no lead_quest", "lead: sensed_consequence 'csq_not_registered' is not registered",
			"lead: a sensed_consequence without a sensed_flag", "lost: lead_quest 'quest_not_registered' is not registered",
			"lost: sensed_flag 'flag_y_not_registered' is not registered"]:
		assert_str(text).override_failure_message("missing: %s\nin:\n%s" % [expected, text]).contains(expected)
	detail.free()
	lead.free()
	lost.free()


func test_a_good_mark_passes() -> void:
	var detail := SensesDetail.new()
	detail.senses_line = "Lamp oil, and fear."
	var held := ConditionData.new()
	held.subject = &"flag_slice_active"
	detail.conditions = [held]
	assert_array(Array(check(detail, "good"))).is_empty()
	detail.free()


## The problems with `mark`, each prefixed with `where`.
func check(mark: SensesMark, where: String) -> PackedStringArray:
	var problems := PackedStringArray()
	var line: String = mark.senses_line.strip_edges()
	if _digit.search(line) != null:
		problems.append("%s: has a digit; player-facing text never shows a number (Q-51)" % where)
	if line.length() > SensesNote.MAX_CHARACTERS:
		problems.append("%s: longer than %d characters" % [where, SensesNote.MAX_CHARACTERS])
	if mark is SensesDetail and line.is_empty():
		problems.append("%s: a SensesDetail needs its line" % where)
	if mark.radius <= 0.0:
		problems.append("%s: radius 0 shows it from anywhere; Senses is local" % where)
	var quests := load(QuestRegistry.PATH) as QuestRegistry
	if mark is SensesLead:
		var lead := (mark as SensesLead).lead_quest
		if lead == &"":
			problems.append("%s: no lead_quest; it would never show" % where)
		elif not quests.has(lead):
			problems.append("%s: lead_quest '%s' is not registered" % [where, lead])
	var flags := load(IdRegistry.FLAGS_PATH) as IdRegistry
	if mark.sensed_flag != &"" and not flags.has(mark.sensed_flag):
		problems.append("%s: sensed_flag '%s' is not registered" % [where, mark.sensed_flag])
	if mark.sensed_consequence != &"":
		if not (load(ConsequenceRegistry.PATH) as ConsequenceRegistry).has(mark.sensed_consequence):
			problems.append("%s: sensed_consequence '%s' is not registered" % [where, mark.sensed_consequence])
		if mark.sensed_flag == &"":
			problems.append("%s: a sensed_consequence without a sensed_flag would apply again each visit" % where)
	var lint := _condition_lint()
	for condition: ConditionData in mark.conditions:
		problems.append_array(lint.check_condition(condition, "%s conditions" % where))
	return problems


## The factions lint over the real registries (as the SensesNote lint builds it).
func _condition_lint() -> FactionsLint:
	var recruit_lint := RecruitLint.new(load(RecruitRegistry.PATH) as RecruitRegistry,
			load(LoyaltyRuleTable.PATH) as LoyaltyRuleTable, load(CharacterRegistry.PATH) as CharacterRegistry,
			load(ConsequenceRegistry.PATH) as ConsequenceRegistry, load(IdRegistry.CHOICE_TAGS_PATH) as IdRegistry)
	recruit_lint.flags = load(IdRegistry.FLAGS_PATH) as IdRegistry
	recruit_lint.items = load(ItemRegistry.PATH) as ItemRegistry
	recruit_lint.quests = load(QuestRegistry.PATH) as QuestRegistry
	return FactionsLint.new(load(PoliticsContent.PATH) as PoliticsContent,
			load(OperationRegistry.PATH) as OperationRegistry, recruit_lint)

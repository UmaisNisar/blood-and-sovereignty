extends GdUnitTestSuite
## The SensesNote lint (M14 plan E12; agent B3): every contextual line placed in a location has text, no digit
## (Q-51: player-facing text never shows a number), at most SensesNote.MAX_CHARACTERS characters, sits on a
## Node2D, and every condition is valid (the factions lint's check, which covers every ConditionData type
## against the real registries). Then planted problems, each expected in the report, so the lint can fail.

const Lint := preload("res://tests/m11/content_factions_lint.gd")
const RecruitLint := preload("res://tests/m10/content_recruit_lint.gd")
const LOCATIONS := "res://world/locations"

var _digit := RegEx.create_from_string("[0-9]")


func test_every_placed_note_passes() -> void:
	var problems := PackedStringArray()
	var notes: int = 0
	for path: String in _scenes(LOCATIONS):
		var root := (load(path) as PackedScene).instantiate()
		for node: Node in root.find_children("*", "", true, false):
			if node is SensesNote:
				notes += 1
				problems.append_array(check(node as SensesNote, "%s:%s" % [path, root.get_path_to(node)]))
		root.free()
	print("SENSES_NOTE_LINT notes=%d problems=%d" % [notes, problems.size()])
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func test_the_lint_reports_planted_problems() -> void:
	var holder := Node2D.new()
	var note := SensesNote.new()
	note.senses_note = "Two men, 3 knives, and far too many words for a line this short."
	var unknown := ConditionData.new()
	unknown.subject = &"flag_x_not_registered"
	note.conditions = [unknown, null]
	holder.add_child(note)
	var empty := SensesNote.new()
	var bare := Node.new()
	bare.add_child(empty)
	var text := "\n".join(check(note, "planted") + check(empty, "empty"))
	for expected: String in ["planted: has a digit", "planted: longer than", "flag_x_not_registered",
			"planted conditions: an empty condition slot", "empty: no line", "empty: its parent is not a Node2D"]:
		assert_str(text).override_failure_message("missing: %s\nin:\n%s" % [expected, text]).contains(expected)
	holder.free()
	bare.free()


func test_a_good_note_passes() -> void:
	var holder := Node2D.new()
	var note := SensesNote.new()
	note.senses_note = "Ink still wet."
	var held := ConditionData.new()
	held.subject = &"flag_slice_found_hatch"
	note.conditions = [held]
	holder.add_child(note)
	assert_array(Array(check(note, "good"))).is_empty()
	holder.free()


## The problems with `note`, each prefixed with `where`.
func check(note: SensesNote, where: String) -> PackedStringArray:
	var problems := PackedStringArray()
	var line: String = note.senses_note.strip_edges()
	if line.is_empty():
		problems.append("%s: no line" % where)
	if _digit.search(line) != null:
		problems.append("%s: has a digit; player-facing text never shows a number (Q-51)" % where)
	if line.length() > SensesNote.MAX_CHARACTERS:
		problems.append("%s: longer than %d characters" % [where, SensesNote.MAX_CHARACTERS])
	if not note.get_parent() is Node2D:
		problems.append("%s: its parent is not a Node2D" % where)
	var lint := _condition_lint()
	for condition: ConditionData in note.conditions:
		problems.append_array(lint.check_condition(condition, "%s conditions" % where))
	return problems


func _condition_lint() -> Lint:
	var recruit_lint := RecruitLint.new(load(RecruitRegistry.PATH) as RecruitRegistry,
			load(LoyaltyRuleTable.PATH) as LoyaltyRuleTable, load(CharacterRegistry.PATH) as CharacterRegistry,
			load(ConsequenceRegistry.PATH) as ConsequenceRegistry, load(IdRegistry.CHOICE_TAGS_PATH) as IdRegistry)
	recruit_lint.flags = load(IdRegistry.FLAGS_PATH) as IdRegistry
	recruit_lint.items = load(ItemRegistry.PATH) as ItemRegistry
	recruit_lint.quests = load(QuestRegistry.PATH) as QuestRegistry
	return Lint.new(load(PoliticsContent.PATH) as PoliticsContent, load(OperationRegistry.PATH) as OperationRegistry,
			recruit_lint)


static func _scenes(dir: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".tscn"):
			found.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		found.append_array(_scenes(dir.path_join(sub)))
	return found

extends GdUnitTestSuite
## M14 plan §4D (agent V): expression portraits. A line tagged `[#face=<name>]` shows the speaker's
## CharacterData.expressions[<name>], falling back to the base portrait; the dialogue lint accepts the seven names
## and only those, once per line, on a spoken line.

const DialogueLint := preload("res://tests/m5/dialogue_lint.gd")
const HANNE := &"char_slice_hanne"
const SLICE: Array[StringName] = [&"char_slice_factor", &"char_slice_ida", &"char_slice_hanne", &"char_slice_bram"]
const TEXT := """~ start
char_slice_hanne: Plain line.
char_slice_hanne: A hard one. [#face=grim]
char_slice_hanne: One she has no face for. [#face=sly]
=> END
"""

var _session: DialogueSession
var _characters: CharacterRegistry


func before_test() -> void:
	GameState.reset()
	_session = DialogueSession.new()
	_characters = load(CharacterRegistry.PATH) as CharacterRegistry


func after_test() -> void:
	GameState.reset()


func test_portrait_for_picks_the_expression_or_falls_back() -> void:
	var data := CharacterData.new()
	var base := ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	var grim := ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	data.portrait = base
	data.expressions = {&"grim": grim}
	assert_object(data.portrait_for(&"grim")).is_same(grim)
	assert_object(data.portrait_for(&"warm")).is_same(base)
	assert_object(data.portrait_for(&"")).is_same(base)
	data.portrait = null
	assert_object(data.portrait_for(&"warm")).is_null()


func test_a_tagged_line_shows_its_expression_and_an_untagged_one_the_base() -> void:
	var hanne: CharacterData = _characters.find(HANNE)
	assert_object(hanne.expressions.get(&"grim")).is_not_null()
	assert_bool(hanne.expressions.has(&"sly")).is_false()
	var dialogue: Resource = DialogueManager.create_resource_from_text(TEXT)
	var step: DialogueStep = await _session.start(dialogue, "start", HANNE)
	assert_object(step.portrait).is_same(hanne.portrait)
	step = await _session.advance()
	assert_object(step.portrait).is_same(hanne.expressions[&"grim"])
	assert_object(step.portrait).is_not_same(hanne.portrait)
	step = await _session.advance()
	assert_object(step.portrait).is_same(hanne.portrait)


func test_the_slice_expressions_use_known_names_and_portrait_sized_art() -> void:
	for id: StringName in SLICE:
		var character: CharacterData = _characters.find(id)
		assert_bool(character.expressions.is_empty()).override_failure_message(String(id)).is_false()
		for face: StringName in character.expressions:
			assert_bool(face in CharacterData.EXPRESSIONS).override_failure_message("%s: %s" % [id, face]).is_true()
			var art: Texture2D = character.expressions[face]
			assert_object(art).override_failure_message("%s: %s" % [id, face]).is_not_null()
			assert_object(art.get_size()).is_equal(Vector2(64, 64))
			assert_object(art).override_failure_message("%s: %s is the base" % [id, face]).is_not_same(character.portrait)


func test_the_lint_accepts_the_seven_faces() -> void:
	var lines := PackedStringArray(["~ start"])
	for face: StringName in CharacterData.EXPRESSIONS:
		lines.append("char_slice_hanne: A line. [#face=%s]" % face)
	lines.append("=> END")
	assert_array(Array(_lint().check_text("\n".join(lines), "faces.dialogue"))).is_empty()


func test_the_lint_rejects_a_wrong_face_tag() -> void:
	var cases: Dictionary[String, String] = {
		"char_slice_hanne: A line. [#face=furious]": "'furious' is not an expression",
		"char_slice_hanne: A line. [#face=grim] [#face=warm]": "a line takes one [#face=…] tag (found 2)",
		"Just narration. [#face=grim]": "a [#face=…] tag belongs on a spoken line",
	}
	for line: String in cases:
		var problems := "\n".join(_lint().check_text("~start\n%s\n=> END\n" % line, "face.dialogue"))
		assert_str(problems).override_failure_message("%s\n%s" % [line, problems]).contains(cases[line])
	var response := "~start\nchar_slice_hanne: Well?\n- Yes. [#approach=empathetic] [#face=warm]\n=> END\n"
	assert_str("\n".join(_lint().check_text(response, "face.dialogue"))) \
			.contains("a [#face=…] tag belongs on a spoken line")


func _lint() -> DialogueLint:
	return DialogueLint.new(load(IdRegistry.FLAGS_PATH) as IdRegistry,
			load(IdRegistry.CHOICE_TAGS_PATH) as IdRegistry, load(ConsequenceRegistry.PATH) as ConsequenceRegistry,
			_characters, DialogueLint.load_items(), DialogueLint.load_quests(), DialogueLint.load_recruits())

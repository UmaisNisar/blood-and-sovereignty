extends GdUnitTestSuite
## Inspectable.consequence (M5 plan D6, D14): using an Inspectable applies its consequence through
## GameState.apply_consequence on every use, with "<location id>/<path in the location>" as the source.
## A ConsequenceRegistry is injected into GameState; GameState is reset around every test.

const CONSEQUENCE := &"csq_test_read"
const FLAG := &"flag_test_read"
const TAG := &"tag_test_read"

var _saved_registry: ConsequenceRegistry
var _inspected: Array[PackedStringArray] = []
var _changes: int = 0
var _actor: Node2D


func before_test() -> void:
	_saved_registry = GameState.consequence_registry
	GameState.reset()
	GameState.consequence_registry = _registry()
	_inspected = []
	_changes = 0
	EventBus.inspect_requested.connect(_on_inspect)
	GameState.changed.connect(_on_changed)
	_actor = auto_free(Node2D.new()) as Node2D


func after_test() -> void:
	EventBus.inspect_requested.disconnect(_on_inspect)
	GameState.changed.disconnect(_on_changed)
	GameState.reset()
	GameState.consequence_registry = _saved_registry


func _on_inspect(lines: PackedStringArray) -> void:
	_inspected.append(lines)


func _on_changed() -> void:
	_changes += 1


## One consequence: set FLAG and record TAG (the choice record keeps the source, so tests can read it).
func _registry() -> ConsequenceRegistry:
	var set_flag := StoryEffectData.new()
	set_flag.type = StoryEffectData.Type.SET_FLAG
	set_flag.subject = FLAG
	var record := StoryEffectData.new()
	record.type = StoryEffectData.Type.RECORD_CHOICE
	record.subject = TAG
	var consequence := ConsequenceData.new()
	consequence.id = CONSEQUENCE
	consequence.story_effects = [set_flag, record]
	var registry := ConsequenceRegistry.new()
	registry.consequences = [consequence]
	return registry


func _inspectable(consequence: StringName, lines: PackedStringArray) -> Inspectable:
	var inspectable := Inspectable.new()
	inspectable.name = "InspectLetter"
	inspectable.lines = lines
	inspectable.consequence = consequence
	return inspectable


func test_using_it_shows_its_lines_and_applies_its_consequence() -> void:
	var letter := auto_free(_inspectable(CONSEQUENCE, PackedStringArray(["A letter."]))) as Inspectable
	assert_bool(GameState.has_flag(FLAG)).is_false()
	letter.interact(_actor)
	assert_int(_inspected.size()).is_equal(1)
	assert_bool(GameState.has_flag(FLAG)).is_true()
	assert_bool(GameState.has_choice(TAG)).is_true()


func test_it_applies_on_every_use() -> void:
	var letter := auto_free(_inspectable(CONSEQUENCE, PackedStringArray(["A letter."]))) as Inspectable
	letter.interact(_actor)
	letter.interact(_actor)
	assert_int(_inspected.size()).is_equal(2)
	assert_int(GameState.get_choices().size()).is_equal(2)


func test_the_source_is_the_location_id_and_the_path_inside_it() -> void:
	var location := Location.new()
	location.location_id = &"loc_test_room"
	var sorted := Node2D.new()
	sorted.name = "Sorted"
	location.add_child(sorted)
	var letter := _inspectable(CONSEQUENCE, PackedStringArray(["A letter."]))
	sorted.add_child(letter)
	add_child(location)
	letter.interact(_actor)
	assert_str(String(GameState.get_choices()[0]["source"])).is_equal("loc_test_room/Sorted/InspectLetter")
	location.free()


func test_outside_a_location_the_source_is_its_name() -> void:
	var letter := auto_free(_inspectable(CONSEQUENCE, PackedStringArray(["A letter."]))) as Inspectable
	letter.interact(_actor)
	assert_str(String(GameState.get_choices()[0]["source"])).is_equal("InspectLetter")


func test_without_a_consequence_story_state_is_untouched() -> void:
	var sign := auto_free(_inspectable(&"", PackedStringArray(["A sign."]))) as Inspectable
	# No call into GameState at all: an empty id would be an "unknown consequence" error.
	await assert_error(func() -> void: sign.interact(_actor)).is_success()
	assert_int(_inspected.size()).is_equal(1)
	assert_int(_changes).is_equal(0)
	assert_bool(GameState.has_flag(FLAG)).is_false()
	assert_array(GameState.get_choices()).is_empty()


## A content error (no lines) still warns as in M4, but the use happened, so the consequence applies.
func test_with_no_lines_it_warns_and_still_applies() -> void:
	var letter := auto_free(_inspectable(CONSEQUENCE, PackedStringArray())) as Inspectable
	await assert_error(func() -> void: letter.interact(_actor)) \
			.is_push_warning("Inspectable 'InspectLetter' has no lines.")
	assert_array(_inspected).is_empty()
	assert_bool(GameState.has_flag(FLAG)).is_true()


func test_a_disabled_inspectable_applies_nothing() -> void:
	var letter := auto_free(_inspectable(CONSEQUENCE, PackedStringArray(["A letter."]))) as Inspectable
	letter.enabled = false
	letter.interact(_actor)
	assert_array(_inspected).is_empty()
	assert_bool(GameState.has_flag(FLAG)).is_false()

extends GdUnitTestSuite
## Content registries (TDD §5.3, M5 plan D7): lookup by id, a miss returns null, an empty slot is skipped,
## and a duplicate id is an authoring error that is reported while the first entry still wins.


func _consequence(id: StringName) -> ConsequenceData:
	var consequence := ConsequenceData.new()
	consequence.id = id
	return consequence


func _character(id: StringName, display_name: String) -> CharacterData:
	var character := CharacterData.new()
	character.id = id
	character.display_name = display_name
	return character


func test_consequence_registry_finds_by_id() -> void:
	var registry := ConsequenceRegistry.new()
	var wanted := _consequence(&"csq_test_b")
	registry.consequences = [_consequence(&"csq_test_a"), null, wanted]
	assert_object(registry.find(&"csq_test_b")).is_same(wanted)
	assert_bool(registry.has(&"csq_test_b")).is_true()
	assert_object(registry.find(&"csq_test_missing")).is_null()
	assert_bool(registry.has(&"csq_test_missing")).is_false()


func test_consequence_registry_reports_a_duplicate_and_uses_the_first() -> void:
	var registry := ConsequenceRegistry.new()
	var first := _consequence(&"csq_test_twice")
	registry.consequences = [first, _consequence(&"csq_test_twice")]
	var found: Array[ConsequenceData] = []
	await assert_error(func() -> void: found.append(registry.find(&"csq_test_twice"))) \
			.is_push_error("ConsequenceRegistry: id 'csq_test_twice' appears more than once; the first is used.")
	assert_object(found[0]).is_same(first)


func test_character_registry_finds_by_id() -> void:
	var registry := CharacterRegistry.new()
	var wanted := _character(&"char_test_b", "B")
	registry.characters = [_character(&"char_test_a", "A"), null, wanted]
	assert_object(registry.find(&"char_test_b")).is_same(wanted)
	assert_bool(registry.has(&"char_test_b")).is_true()
	assert_object(registry.find(&"char_test_missing")).is_null()
	assert_bool(registry.has(&"char_test_missing")).is_false()


func test_character_registry_reports_a_duplicate_and_uses_the_first() -> void:
	var registry := CharacterRegistry.new()
	var first := _character(&"char_test_twice", "First")
	registry.characters = [first, _character(&"char_test_twice", "Second")]
	var found: Array[CharacterData] = []
	await assert_error(func() -> void: found.append(registry.find(&"char_test_twice"))) \
			.is_push_error("CharacterRegistry: id 'char_test_twice' appears more than once; the first is used.")
	assert_str(found[0].display_name).is_equal("First")


func test_id_registry() -> void:
	var registry := IdRegistry.new()
	registry.ids = [&"flag_test_a", &"flag_test_b"]
	assert_bool(registry.has(&"flag_test_a")).is_true()
	assert_bool(registry.has(&"flag_test_c")).is_false()


func test_id_registry_reports_a_duplicate() -> void:
	var registry := IdRegistry.new()
	registry.ids = [&"flag_test_a", &"flag_test_a"]
	var result: Array[bool] = []
	await assert_error(func() -> void: result.append(registry.has(&"flag_test_a"))) \
			.is_push_error("IdRegistry: id 'flag_test_a' appears 2 times.")
	assert_bool(result[0]).is_true()

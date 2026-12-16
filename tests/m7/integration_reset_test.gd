extends GdUnitTestSuite
## GameState.reset() means a new story state: it resets Quests too when the autoload exists (lead
## decision, M7 review), each manager sending its own `changed` once. Loading a save is not a reset:
## GameState.load_save_data() clears only its own state, so quests loaded by SaveManager survive in
## either order. Uses the real autoloads and the fixture registries.

const Fixtures := preload("res://tests/m7/integration_fixtures.gd")
const GameStateScript := preload("res://core/autoload/game_state.gd")
const CASE := Fixtures.CASE

var _fixtures := Fixtures.new()
var _story_changes: int = 0
var _quest_changes: int = 0


func before_test() -> void:
	_fixtures.install()
	GameState.changed.connect(_on_story_changed)
	Quests.changed.connect(_on_quests_changed)


func after_test() -> void:
	GameState.changed.disconnect(_on_story_changed)
	Quests.changed.disconnect(_on_quests_changed)
	_fixtures.restore()


func _on_story_changed() -> void:
	_story_changes += 1


func _on_quests_changed() -> void:
	_quest_changes += 1


## A flag, an item and the case quest active with an approach.
func _fill() -> void:
	GameState.apply_consequence(&"csq_test_bundle", Fixtures.SOURCE)
	_story_changes = 0
	_quest_changes = 0


func _assert_filled() -> void:
	assert_bool(GameState.has_flag(Fixtures.FLAG)).is_true()
	assert_bool(GameState.has_item(Fixtures.ITEM)).is_true()
	assert_str(String(Quests.status(CASE))).is_equal("active")
	assert_str(String(Quests.approach(CASE))).is_equal("talk")


func test_reset_resets_quests_too_and_keeps_both_registries() -> void:
	var consequences := GameState.consequence_registry
	var quests := Quests.registry
	_fill()

	GameState.reset()

	assert_bool(GameState.has_flag(Fixtures.FLAG)).is_false()
	assert_bool(GameState.has_item(Fixtures.ITEM)).is_false()
	assert_str(String(Quests.status(CASE))).is_equal("inactive")
	assert_array(Quests.book().quest_ids()).is_empty()
	assert_int(_story_changes).is_equal(1)
	assert_int(_quest_changes).is_equal(1)
	assert_object(GameState.consequence_registry).is_same(consequences)
	assert_object(Quests.registry).is_same(quests)


func test_reset_with_only_quest_state_sends_only_the_quest_signal() -> void:
	var effects: Array[StoryEffectData] = [Fixtures.effect(StoryEffectData.Type.START_QUEST, CASE)]
	GameState.apply_effects(effects, Fixtures.SOURCE)
	_story_changes = 0
	_quest_changes = 0

	GameState.reset()
	GameState.reset()

	assert_str(String(Quests.status(CASE))).is_equal("inactive")
	assert_int(_story_changes).is_equal(0)
	assert_int(_quest_changes).is_equal(1)


## Outside the tree there is no Quests to reset: the detached GameState clears itself and nothing else.
func test_a_detached_game_state_resets_without_touching_quests() -> void:
	_fill()
	var detached := GameStateScript.new()
	detached.set_flag(Fixtures.FLAG)
	detached.reset()
	assert_bool(detached.has_flag(Fixtures.FLAG)).is_false()
	assert_str(String(Quests.status(CASE))).is_equal("active")
	detached.free()


## SaveManager applies `game_state` then `quests` (MANAGERS order; `vitals` followed from M8 to M14, then
## `headquarters` and `night_cycle` since M9, `roster` since M10, and `factions` since M11). Loading
## GameState's section must not wipe the quests, whichever order they come in; the sections go through JSON
## as a save file does.
func test_loading_game_state_keeps_quests_in_either_order() -> void:
	_fill()
	var data: Dictionary = JSON.parse_string(JSON.stringify({
		SaveManager.SECTION_GAME_STATE: GameState.to_save_data(),
		SaveManager.SECTION_QUESTS: Quests.to_save_data(),
		SaveManager.SECTION_HEADQUARTERS: Headquarters.to_save_data(),
		SaveManager.SECTION_ROSTER: Roster.to_save_data(),
		SaveManager.SECTION_NIGHT_CYCLE: NightCycle.to_save_data(),
		SaveManager.SECTION_FACTIONS: Factions.to_save_data(),
	}))
	var saved_order: Dictionary[String, Node] = {}
	for key: String in SaveManager.MANAGERS:
		saved_order[key] = get_tree().root.get_node(SaveManager.MANAGERS[key])
	var reversed_order: Dictionary[String, Node] = {}
	var keys: Array = SaveManager.MANAGERS.keys()
	keys.reverse()
	for key: String in keys:
		reversed_order[key] = saved_order[key]

	for order: Dictionary[String, Node] in [saved_order, reversed_order]:
		GameState.reset()
		assert_str(SaveSections.problem(order, data)).is_empty()
		SaveSections.apply(order, data)
		_assert_filled()

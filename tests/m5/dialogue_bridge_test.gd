extends GdUnitTestSuite
## StoryBridge reads and writes GameState and nothing else (TDD §8.4.4 criterion 1), and the session's
## run-time filter lets dialogue reach only its four methods.


func before_test() -> void:
	GameState.reset()


func after_test() -> void:
	GameState.reset()


func test_has_flag_reads_game_state() -> void:
	var bridge := StoryBridge.new(&"test")
	assert_bool(bridge.has_flag("flag_demo_read_letter")).is_false()
	GameState.set_flag(&"flag_demo_read_letter")
	assert_bool(bridge.has_flag("flag_demo_read_letter")).is_true()


func test_attitude_is_reads_game_state_and_defaults_to_neutral() -> void:
	var bridge := StoryBridge.new(&"test")
	assert_bool(bridge.attitude_is("char_demo_lamplighter", "neutral")).is_true()
	assert_bool(bridge.attitude_is("char_demo_lamplighter", "fearful")).is_false()
	GameState.set_attitude(&"char_demo_lamplighter", &"fearful")
	assert_bool(bridge.attitude_is("char_demo_lamplighter", "fearful")).is_true()
	assert_bool(bridge.attitude_is("char_demo_lamplighter", "neutral")).is_false()


func test_has_choice_reads_game_state() -> void:
	var bridge := StoryBridge.new(&"test")
	assert_bool(bridge.has_choice("threatened_innocent")).is_false()
	GameState.record_choice(&"threatened_innocent", &"test")
	assert_bool(bridge.has_choice("threatened_innocent")).is_true()


func test_apply_runs_the_bundle_with_the_bridge_s_source() -> void:
	var bridge := StoryBridge.new(&"char_demo_lamplighter")
	bridge.apply("csq_demo_lamplighter_threatened")
	assert_str(String(GameState.get_attitude(&"char_demo_lamplighter"))).is_equal("fearful")
	assert_str(String(GameState.get_choices()[0]["source"])).is_equal("char_demo_lamplighter")


func test_the_runtime_filter_allows_only_the_bridge_methods() -> void:
	var bridge := StoryBridge.new(&"test")
	for method: StringName in StoryBridge.METHODS:
		assert_str(DialogueSession._check_member_access(bridge, method, &"method")).is_empty()
	assert_str(DialogueSession._check_member_access(bridge, &"source", &"property")).is_not_empty()
	assert_str(DialogueSession._check_member_access(GameState, &"set_flag", &"method")).is_not_empty()
	assert_str(DialogueSession._check_member_access("text", &"to_upper", &"method")).is_not_empty()

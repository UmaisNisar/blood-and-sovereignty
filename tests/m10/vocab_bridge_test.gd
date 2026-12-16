extends GdUnitTestSuite
## The M10 vocabulary wired into the game (M10 plan E11): StoryBridge's recruit_state_is and loyalty_band_is
## read the Roster autoload; GameState's recruit-state effects reach it (the runner finds the autoload); and
## GameState.world_view() carries its states and bands, which the Roster's own consent check relies on. The
## Roster runs with the in-memory fixture registry and is back to a new game after each test.

const Fx := preload("res://tests/m10/vocab_fixtures.gd")
const RECRUIT := Fx.RECRUIT

var _saved_registry: RecruitRegistry = null


func before_test() -> void:
	_saved_registry = Roster.recruit_registry
	Roster.recruit_registry = Fx.registry()
	GameState.reset()


func after_test() -> void:
	GameState.reset()
	Roster.recruit_registry = _saved_registry


func test_recruit_state_is_reads_the_roster() -> void:
	var bridge := StoryBridge.new(&"test")
	assert_bool(bridge.recruit_state_is(RECRUIT, "unknown")).is_true()
	assert_bool(bridge.recruit_state_is(RECRUIT, "met")).is_false()
	Roster.debug_set_state(RECRUIT, RecruitState.MET)
	assert_bool(bridge.recruit_state_is(RECRUIT, "met")).is_true()
	assert_bool(bridge.recruit_state_is(RECRUIT, "unknown")).is_false()
	assert_bool(bridge.recruit_state_is(Fx.OTHER, "met")).is_false()


func test_loyalty_band_is_reads_the_roster_by_band() -> void:
	var bridge := StoryBridge.new(&"test")
	# Never met: no band, as with LOYALTY_BAND_IN, though the Roster reports the start loyalty's band.
	assert_str(String(Roster.loyalty_band(RECRUIT))).is_not_empty()
	for band: StringName in RecruitState.BANDS:
		assert_bool(bridge.loyalty_band_is(RECRUIT, band)).override_failure_message(String(band)).is_false()
	Roster.debug_set_state(RECRUIT, RecruitState.MET)
	Roster.debug_set_loyalty(RECRUIT, RecruitState.STEADY_FROM - 1)
	assert_bool(bridge.loyalty_band_is(RECRUIT, "wavering")).is_true()
	assert_bool(bridge.loyalty_band_is(RECRUIT, "steady")).is_false()
	Roster.debug_set_loyalty(RECRUIT, RecruitState.DEVOTED_FROM)
	assert_bool(bridge.loyalty_band_is(RECRUIT, "devoted")).is_true()
	assert_bool(bridge.loyalty_band_is(RECRUIT, "")).is_false()


func test_a_recruit_state_effect_through_game_state_reaches_the_roster() -> void:
	GameState.apply_effects([Fx.set_state(RECRUIT, RecruitState.MET)], &"test")
	assert_str(String(Roster.get_state(RECRUIT))).is_equal("met")
	GameState.apply_effects([Fx.set_state(RECRUIT, RecruitState.CANDIDATE)], &"test")
	assert_str(String(Roster.get_state(RECRUIT))).is_equal("candidate")


func test_game_state_s_world_view_carries_the_roster() -> void:
	var candidate: Array[StringName] = [RecruitState.CANDIDATE]
	var devoted: Array[StringName] = [RecruitState.DEVOTED]
	var is_candidate := Fx.condition(ConditionData.Type.RECRUIT_STATE_IN, RECRUIT, candidate)
	var is_devoted := Fx.condition(ConditionData.Type.LOYALTY_BAND_IN, RECRUIT, devoted)
	assert_bool(ConditionEvaluator.is_met(is_candidate, GameState.world_view())).is_false()
	var any_band := Fx.condition(ConditionData.Type.LOYALTY_BAND_IN, RECRUIT, RecruitState.BANDS)
	assert_bool(ConditionEvaluator.is_met(any_band, GameState.world_view())) \
			.override_failure_message("a recruit never met has a band").is_false()
	Roster.debug_set_state(RECRUIT, RecruitState.CANDIDATE)
	Roster.debug_set_loyalty(RECRUIT, RecruitState.MAX_LOYALTY)
	var view := GameState.world_view()
	assert_bool(ConditionEvaluator.is_met(is_candidate, view)).is_true()
	assert_bool(ConditionEvaluator.is_met(is_devoted, view)).is_true()
	# M11 (plan F5): the view reads the Roster through GameState's StoryContext, no longer a lookup of its own.
	assert_object(GameState.story_context().roster).is_same(Roster)


func test_the_runtime_filter_allows_the_recruit_queries() -> void:
	var bridge := StoryBridge.new(&"test")
	for method: StringName in [&"recruit_state_is", &"loyalty_band_is"]:
		assert_str(DialogueSession._check_member_access(bridge, method, &"method")).is_empty()
	assert_str(DialogueSession._check_member_access(Roster, &"record_consent", &"method")).is_not_empty()

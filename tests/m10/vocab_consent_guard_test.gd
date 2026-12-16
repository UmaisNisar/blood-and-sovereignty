extends GdUnitTestSuite
## Informed consent stays out of dialogue and consequences (CLAUDE.md fixed point; Q-10, Q-53; M10 plan E5,
## E11). Only the recruitment flow may call the Roster's recruit(), record_consent() and turn(). This proves,
## by name, that nothing dialogue or a consequence can run reaches them:
## - every StoryEffectData.Type and every StoryBridge method is on a reviewed list, and none is named for
##   consent, recruiting or turning, so a new one fails here until someone has looked at it;
## - the scripts on those paths never name the three methods (code lines, not comments);
## - an effect of every type, with every recruit state and a consent-like value, reaches nothing on a spy
##   roster but set_state_from_story().

const Fx := preload("res://tests/m10/vocab_fixtures.gd")
## Every story effect type, reviewed in M10. SET_RECRUIT_STATE goes only to set_state_from_story (met,
## candidate, refused). Adding a type means reviewing it against the fixed point, then adding it here.
const REVIEWED_EFFECTS: Array[String] = ["SET_FLAG", "CLEAR_FLAG", "SET_ATTITUDE", "RECORD_CHOICE", "GIVE_ITEM",
		"TAKE_ITEM", "START_QUEST", "COMPLETE_OBJECTIVE", "RECORD_APPROACH", "RECORD_OUTCOME", "FAIL_QUEST",
		"SET_RECRUIT_STATE"]
## Every bridge method, reviewed in M10: nine reads and apply(), which runs a consequence (the effects above).
## M11 adds intel_tier_is, reviewed: a read of Factions.intel_tier() only, reaching no recruit at all.
## M14 (addendum 4, H3) adds talks_with and talked_recently, reviewed: reads of the talk counter `talks_<character>`
## and NpcTalkMemory's unsaved clock only, reaching no recruit, consent or turning.
const REVIEWED_METHODS: Array[String] = ["has_flag", "attitude_is", "has_choice", "apply", "has_item",
		"quest_status_is", "quest_approach_is", "quest_outcome_is", "recruit_state_is", "loyalty_band_is",
		"intel_tier_is", "talks_with", "talked_recently"]
## Words no effect type or bridge method may carry.
const FORBIDDEN_WORDS: Array[String] = ["consent", "turn", "agree", "willing"]
## Every script a dialogue line or a consequence bundle runs through (M11: the StoryContext they carry).
const STORY_PATH_SCRIPTS: Array[String] = ["res://systems/dialogue/story_bridge.gd",
		"res://core/state/consequence_applier.gd", "res://core/state/consequence_runner.gd",
		"res://core/state/condition_evaluator.gd", "res://core/state/world_view.gd",
		"res://core/state/story_context.gd"]
## The flow-only Roster methods, called directly or by name.
const FLOW_ONLY_CALL := r'record_consent|(?<![\w])(recruit|turn)\s*\(|&?"(recruit|turn|record_consent)"'


func test_every_effect_type_is_reviewed_and_none_is_named_for_consent_recruiting_or_turning() -> void:
	var names: Array[String] = []
	names.assign(StoryEffectData.Type.keys())
	assert_array(names).override_failure_message("A story effect type was added or removed; review it against "
			+ "the informed-consent fixed point, then update REVIEWED_EFFECTS.\nNow: %s" % [names]) \
			.contains_exactly(REVIEWED_EFFECTS)
	for type_name: String in names:
		assert_array(_forbidden_in(type_name)).override_failure_message(type_name).is_empty()
		# The only recruit effect names the state it sets; an effect named for recruiting someone is refused.
		if "RECRUIT" in type_name:
			assert_str(type_name).is_equal("SET_RECRUIT_STATE")


func test_every_bridge_method_is_reviewed_and_none_is_named_for_consent_recruiting_or_turning() -> void:
	var methods: Array[String] = []
	for method: StringName in StoryBridge.METHODS:
		methods.append(String(method))
	assert_array(methods).override_failure_message("A bridge method was added or removed; review it, then "
			+ "update REVIEWED_METHODS.\nNow: %s" % [methods]).contains_exactly(REVIEWED_METHODS)
	# The script's own public methods are exactly those (a public method left off METHODS is still reviewed).
	var public: Array[String] = []
	for entry: Dictionary in (load("res://systems/dialogue/story_bridge.gd") as Script).get_script_method_list():
		var method_name := String(entry["name"])
		if not method_name.begins_with("_") and not method_name in public:
			public.append(method_name)
	assert_array(public).contains_exactly_in_any_order(REVIEWED_METHODS)
	for method: String in public:
		assert_array(_forbidden_in(method)).override_failure_message(method).is_empty()
		assert_bool(method == "recruit" or method.begins_with("recruit_") and not method.ends_with("_is")) \
				.override_failure_message("%s reads like an action, not a query" % method).is_false()


func test_the_story_path_scripts_never_name_the_flow_only_roster_methods() -> void:
	var pattern := RegEx.create_from_string(FLOW_ONLY_CALL)
	var found: Array[String] = []
	for path: String in STORY_PATH_SCRIPTS:
		var number := 0
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			number += 1
			if line.strip_edges().begins_with("#"):
				continue
			var hit := pattern.search(line)
			if hit != null:
				found.append("%s:%d: %s" % [path, number, line.strip_edges()])
	assert_array(found).is_empty()


## The check above can see what it is looking for: each form of call is caught, and a recruit query isn't.
func test_the_name_check_catches_each_form_of_call() -> void:
	var pattern := RegEx.create_from_string(FLOW_ONLY_CALL)
	for line: String in ["Roster.record_consent(id, record)", "Roster.recruit(id, self)", "roster.turn(id, flow)",
			"roster.call(&\"recruit\", id)", "roster.call(&\"turn\", id)", "Roster.call(\"record_consent\", id)"]:
		assert_object(pattern.search(line)).override_failure_message(line).is_not_null()
	for line: String in ["Roster.get_state(StringName(recruit))", "func recruit_state_is(recruit: String)",
			"_apply_recruit_state(effect, consequence_id, roster)", "return_value"]:
		assert_object(pattern.search(line)).override_failure_message(line).is_null()


## Every effect type, with every recruit state and a consent-like value, on a spy roster: only
## set_state_from_story() is ever called, and only with met, candidate or refused.
func test_no_effect_reaches_the_flow_only_methods_on_a_spy_roster() -> void:
	var roster := Fx.roster()
	var values: Array[StringName] = []
	values.assign(RecruitState.ALL)
	values.append_array([&"consent", &"consent_given", &"turned", &""])
	# Every type with a consent-like value; the recruit effect with every value too.
	var effects: Array[StoryEffectData] = []
	for type: int in StoryEffectData.Type.values():
		var tried: Array[StringName] = [&"consent"]
		if type == StoryEffectData.Type.SET_RECRUIT_STATE:
			tried = values
		for value: StringName in tried:
			effects.append(Fx.effect(type as StoryEffectData.Type, Fx.RECRUIT, value))
	var state := StoryState.new()
	ConsequenceRunner.run_effects(effects, &"csq_test_every_effect", &"test", state, QuestBook.new(QuestRegistry.new()),
			ConsequenceRegistry.new(), StoryContext.new(roster))
	for call: String in roster.calls:
		assert_str(call).starts_with("set_state_from_story %s " % Fx.RECRUIT)
		assert_bool(call.get_slice(" ", 2) in ["met", "candidate", "refused"]).override_failure_message(call).is_true()
	assert_int(roster.calls.size()).override_failure_message("met, candidate and refused should each reach it") \
			.is_equal(3)


func _forbidden_in(text: String) -> Array[String]:
	var hits: Array[String] = []
	for word: String in FORBIDDEN_WORDS:
		if word in text.to_lower():
			hits.append(word)
	return hits

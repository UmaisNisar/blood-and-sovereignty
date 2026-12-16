extends GdUnitTestSuite
## The M10 demo recruit content (M10 plan E12; non-canon, greybox): the authored recruit and loyalty rules,
## its place in the HQ next to the roster desk, and its conversation played headless through DialogueSession
## against the real GameState, Roster and registries. The conversation meets the recruit, records one of two
## tags that move loyalty in opposite directions for their `honesty` value (the manipulation tag broke_deal
## down, kept_word up), and makes them a candidate; nothing in it recruits, records consent or turns.

const DIALOGUE := "res://content/dialogue/demo_recruit.dialogue"
const RECRUIT := &"recruit_demo_recruit"
const CHARACTER := &"char_demo_recruit"
const HQ_SCENE := "res://world/locations/demo/hq.tscn"
const MAX_LINE := 140
## The deal's two responses, in file order.
const KEPT_WORD := 0
const BROKE_DEAL := 1

var _session: DialogueSession


func before_test() -> void:
	GameState.reset()


func after_test() -> void:
	GameState.reset()


func test_the_demo_recruit_is_authored_as_planned() -> void:
	var recruit := (load(RecruitRegistry.PATH) as RecruitRegistry).find(RECRUIT)
	assert_object(recruit).is_not_null()
	assert_str(String(recruit.character)).is_equal(String(CHARACTER))
	assert_int(recruit.kind).is_equal(RecruitData.Kind.HUMAN)
	assert_str(String(recruit.role)).is_equal("scholar")
	assert_int(recruit.rating).is_equal(3)
	assert_array(recruit.values).contains_exactly([&"honesty", &"protects_humans"])
	assert_int(recruit.start_loyalty).is_equal(50)
	assert_bool(recruit.can_be_turned).is_true()
	assert_array(recruit.turning_fails_if).is_empty()
	assert_array(recruit.betrayal_conditions).is_empty()
	assert_str(recruit.turning_risk_text).is_not_empty()
	assert_int(recruit.consent_conditions.size()).is_equal(1)
	var consent := recruit.consent_conditions[0]
	assert_int(consent.type).is_equal(ConditionData.Type.LOYALTY_BAND_IN)
	assert_str(String(consent.subject)).is_equal(String(RECRUIT))
	assert_array(consent.values).contains_exactly([RecruitState.STEADY, RecruitState.DEVOTED])
	assert_bool(consent.negate).is_false()
	assert_str((load(CharacterRegistry.PATH) as CharacterRegistry).find(CHARACTER).display_name).is_equal("Demo recruit")


func test_the_loyalty_rules_are_authored_as_planned() -> void:
	var rows: Array[String] = []
	for rule: LoyaltyRuleData in (load(LoyaltyRuleTable.PATH) as LoyaltyRuleTable).rules:
		rows.append("%s %s %d" % [rule.value, rule.tag, rule.change])
	# M11 adds the two Civilian Harm rows (plan F9).
	assert_array(rows).contains_exactly_in_any_order(["honesty broke_deal -15", "honesty kept_word 10",
			"protects_humans threatened_innocent -10", "protects_humans civilian_harm_rose -10",
			"protects_humans targeted_innocent -15"])


func test_the_hq_holds_the_recruit_and_the_roster_station() -> void:
	var hq := (load(HQ_SCENE) as PackedScene).instantiate() as Location
	var npcs: Array[Node] = hq.find_children("*", "Npc", true, false)
	var recruit: Npc = null
	for node: Node in npcs:
		if (node as Npc).character != null and (node as Npc).character.id == CHARACTER:
			recruit = node as Npc
	assert_object(recruit).is_not_null()
	if recruit != null:
		assert_str(recruit.dialogue.resource_path).is_equal(DIALOGUE)
		assert_str(recruit.dialogue_start).is_equal("recruit")
		# Always present in the demo. M13 (plan D7, H3): the vertical slice hides it, so its one PresenceCondition
		# holds exactly "flag_slice_active not set", a flag the demo never sets; nothing else may gate it.
		var gate := recruit.get_node_or_null(^"PresenceCondition") as PresenceCondition
		assert_object(gate).is_not_null()
		if gate != null:
			assert_int(gate.conditions.size()).is_equal(1)
			var only: ConditionData = gate.conditions[0] if gate.conditions.size() == 1 else null
			assert_bool(only != null and only.type == ConditionData.Type.FLAG_SET
					and only.subject == &"flag_slice_active" and only.negate).override_failure_message(
					"the recruit's presence is not exactly 'flag_slice_active not set'").is_true()
	var stations: Array[Node] = hq.find_children("*", "RosterStation", true, false)
	assert_int(stations.size()).is_equal(1)
	if stations.size() == 1:
		assert_str(String(stations[0].name)).is_equal("RosterStation")
	hq.free()


func test_every_line_is_under_140_characters() -> void:
	var source := DMCompiler.compile_string(FileAccess.get_file_as_string(DIALOGUE), DIALOGUE)
	assert_array(source.errors).is_empty()
	for key: Variant in source.lines:
		var text: String = (source.lines[key] as Dictionary).get("text", "")
		assert_int(text.length()).override_failure_message("line %d is %d characters: %s"
				% [int(str(key)) + 1, text.length(), text]).is_less(MAX_LINE)


## Keeping the promise: met at 50, kept_word +10, a candidate in the steady band who would consent.
func test_keeping_the_promise_raises_loyalty_and_makes_a_candidate() -> void:
	var lines := await _play(KEPT_WORD)
	assert_array(lines).contains(["> It's settled. I paid it tonight, as I said I would."])
	assert_str(String(Roster.get_state(RECRUIT))).is_equal("candidate")
	assert_int(Roster.get_loyalty(RECRUIT)).is_equal(60)
	assert_bool(GameState.has_choice(&"kept_word")).is_true()
	assert_bool(GameState.has_choice(&"broke_deal")).is_false()
	assert_str(String(GameState.get_choices()[0]["source"])).is_equal(String(CHARACTER))
	assert_bool(Roster.has_consent(RECRUIT)).is_false()


## The manipulation tag: met at 50, broke_deal -15. Still steady, so the demo can still recruit and turn.
func test_breaking_the_deal_lowers_loyalty_and_still_makes_a_candidate() -> void:
	await _play(BROKE_DEAL)
	assert_str(String(Roster.get_state(RECRUIT))).is_equal("candidate")
	assert_int(Roster.get_loyalty(RECRUIT)).is_equal(35)
	assert_str(String(Roster.loyalty_band(RECRUIT))).is_equal("steady")
	assert_bool(GameState.has_choice(&"broke_deal")).is_true()
	assert_bool(Roster.has_consent(RECRUIT)).is_false()


## Once a candidate, the recruit says so and offers no deal again; nothing changes. Since M11 a short choice
## follows (its intelligence-gated response is tests/m11/content_intel_response_test.gd; hidden here, at limited).
func test_a_candidate_only_points_to_the_roster() -> void:
	await _play(KEPT_WORD)
	var before := Roster.to_save_data()
	var lines := await _play(KEPT_WORD)
	assert_str("\n".join(PackedStringArray(lines))) \
			.is_equal("char_demo_recruit: I said I'd hear your offer. Ask me properly when you're ready.\n"
			+ "> I will. Not tonight.\nchar_demo_recruit: Then I'll wait.")
	assert_dict(Roster.to_save_data()).is_equal(before)


## The existing threatened_innocent tag (the Lamplighter's threat) lowers loyalty for `protects_humans`.
func test_threatening_an_innocent_lowers_the_demo_recruit_s_loyalty() -> void:
	await _play(KEPT_WORD)
	GameState.apply_consequence(&"csq_demo_lamplighter_threatened", &"test")
	assert_int(Roster.get_loyalty(RECRUIT)).is_equal(50)


## Plays the conversation from its start, choosing `index` at any choice, and returns the transcript.
func _play(index: int) -> Array[String]:
	var lines: Array[String] = []
	_session = DialogueSession.new()
	var step := await _session.start(load(DIALOGUE), "recruit", CHARACTER)
	while not step.is_end:
		lines.append("%s: %s" % [step.speaker_id, step.text])
		if step.responses.is_empty():
			step = await _session.advance()
		else:
			lines.append("> %s" % step.responses[index].text)
			step = await _session.choose(index)
	return lines

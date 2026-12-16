extends GdUnitTestSuite
## The recruit content lint (tests/m10/content_recruit_lint.gd) over the real recruit registry and loyalty
## rules; then one of each problem planted in registries built here, each expected in the report, so the lint
## is shown to fail when content is wrong; and a well-formed defector, so the Q-60 rules let the valid shape
## through (no defector is in the content: M10 plan §1).

const Lint := preload("res://tests/m10/content_recruit_lint.gd")


func test_the_real_content_passes() -> void:
	var lint := _real_lint()
	assert_int(lint.recruits.recruits.size()).is_greater_equal(1)
	assert_int(lint.rules.rules.size()).is_greater_equal(3)
	assert_array(Array(lint.check_all())).is_empty()


func test_the_lint_reports_every_planted_problem() -> void:
	var text := "\n".join(_broken_lint().check_all())
	for expected: String in [
		"recruit registry: 'recruit_x_twice' is listed more than once",
		"recruit registry: 'x_no_prefix' must start with recruit_",
		"recruit 'recruit_x_twice': unknown character 'char_x_missing'",
		"recruit 'recruit_x_twice': needs values, none of them empty",
		"recruit 'x_no_prefix': needs values, none of them empty",
		"recruit 'recruit_x_twice': start loyalty 101 is outside 0 to 100",
		"recruit 'x_no_prefix': start loyalty -1 is outside 0 to 100",
		"recruit 'recruit_x_defector': only a HUMAN can be turned",
		"recruit 'recruit_x_defector': a turnable recruit needs its turning risk text",
		"recruit 'recruit_x_human': a HUMAN never betrays (Q-60), but it has betrayal conditions",
		"recruit 'recruit_x_human': a HUMAN never betrays (Q-60), but it has a betrayal consequence",
		"recruit 'recruit_x_human': unknown betrayal consequence 'csq_x_missing'",
		"recruit 'recruit_x_defector': a defector's betrayal needs its warning sign",
		"recruit 'recruit_x_band_only': a defector's betrayal needs an authored condition, not negated",
		"recruit 'recruit_x_own_state': a defector's betrayal needs an authored condition, not negated",
		"recruit 'recruit_x_negated': a defector's betrayal needs an authored condition, not negated",
		"recruit 'recruit_x_unwarned': a defector's betrayal needs its warning sign",
		"recruit 'recruit_x_idle': a betrayal consequence with no betrayal conditions never applies",
		"recruit 'recruit_x_human' consent_conditions: condition on unknown recruit 'recruit_x_missing'",
		"recruit 'recruit_x_human' consent_conditions: 'dead' is not a recruit state",
		"recruit 'recruit_x_human' turning_fails_if: 'loyal' is not a loyalty band",
		"recruit 'recruit_x_human' turning_fails_if: loyalty band condition on 'recruit_x_human' lists no values",
		"recruit 'recruit_x_human' recruit_conditions: condition on unregistered flag 'flag_x_missing'",
		"recruit 'recruit_x_human' recruit_conditions: an empty condition slot",
		"loyalty rule (honesty, tag_x_missing): unregistered choice tag 'tag_x_missing'",
		"loyalty rule (greed, kept_word): no recruit holds the value 'greed'",
		"loyalty rule (honesty, broke_deal): changes loyalty by 0",
		"loyalty rule (honesty, broke_deal): listed more than once",
		"loyalty rules: an empty row",
	]:
		assert_str(text).contains(expected)


## A defector whose betrayal needs its wavering band and an authored flag, with a registered consequence,
## passes; so does a HUMAN ally who can't be turned.
func test_the_lint_accepts_well_formed_recruits() -> void:
	var lint := _real_lint()
	var defector := _recruit(&"recruit_x_defector", RecruitData.Kind.DEFECTOR)
	defector.betrayal_conditions = [_band(&"recruit_x_defector", [RecruitState.WAVERING]),
			_condition(ConditionData.Type.FLAG_SET, &"flag_demo_read_letter")]
	defector.betrayal_consequence = &"csq_demo_read_letter"
	var ally := _recruit(&"recruit_x_ally", RecruitData.Kind.HUMAN)
	# W2: its own state may join the flag; the flag is what makes it authored.
	var also_state := _recruit(&"recruit_x_also_state", RecruitData.Kind.DEFECTOR)
	also_state.betrayal_conditions = [_band(&"recruit_x_also_state", [RecruitState.WAVERING]),
			_condition(ConditionData.Type.RECRUIT_STATE_IN, &"recruit_x_also_state", [RecruitState.ACTIVE]),
			_condition(ConditionData.Type.FLAG_SET, &"flag_demo_read_letter")]
	lint.recruits = RecruitRegistry.new()
	lint.recruits.recruits = [defector, ally, also_state]
	lint.rules = LoyaltyRuleTable.new()
	assert_array(Array(lint.check_all())).is_empty()


func _real_lint() -> Lint:
	var lint := Lint.new(load(RecruitRegistry.PATH) as RecruitRegistry, load(LoyaltyRuleTable.PATH) as LoyaltyRuleTable,
			load(CharacterRegistry.PATH) as CharacterRegistry, load(ConsequenceRegistry.PATH) as ConsequenceRegistry,
			load(IdRegistry.CHOICE_TAGS_PATH) as IdRegistry)
	lint.flags = load(IdRegistry.FLAGS_PATH) as IdRegistry
	lint.items = load(ItemRegistry.PATH) as ItemRegistry
	lint.quests = load(QuestRegistry.PATH) as QuestRegistry
	return lint


## One of each problem, in registries built here (the real character, consequence and tag registries).
func _broken_lint() -> Lint:
	var twice := _recruit(&"recruit_x_twice", RecruitData.Kind.HUMAN)
	twice.character = &"char_x_missing"
	twice.values = [&"honesty", &""]
	twice.start_loyalty = 101
	var no_prefix := _recruit(&"x_no_prefix", RecruitData.Kind.HUMAN)
	no_prefix.values = []
	no_prefix.start_loyalty = -1
	# A HUMAN with betrayal content and broken conditions in every other list.
	var human := _recruit(&"recruit_x_human", RecruitData.Kind.HUMAN)
	human.betrayal_conditions = [_condition(ConditionData.Type.FLAG_SET, &"flag_demo_read_letter")]
	human.betrayal_consequence = &"csq_x_missing"
	human.consent_conditions = [_condition(ConditionData.Type.RECRUIT_STATE_IN, &"recruit_x_missing", [RecruitState.MET]),
			_condition(ConditionData.Type.RECRUIT_STATE_IN, &"recruit_x_human", [&"dead"])]
	human.turning_fails_if = [_band(&"recruit_x_human", [&"loyal"]), _band(&"recruit_x_human", [])]
	human.recruit_conditions = [_condition(ConditionData.Type.FLAG_SET, &"flag_x_missing"), null]
	# A turnable defector with no risk text, betraying on an authored flag but with no warning band.
	var defector := _recruit(&"recruit_x_defector", RecruitData.Kind.DEFECTOR)
	defector.can_be_turned = true
	defector.turning_risk_text = "  "
	defector.betrayal_conditions = [_condition(ConditionData.Type.FLAG_SET, &"flag_demo_read_letter")]
	# Low loyalty alone: two band conditions and nothing authored.
	var band_only := _recruit(&"recruit_x_band_only", RecruitData.Kind.DEFECTOR)
	band_only.betrayal_conditions = [_band(&"recruit_x_band_only", [RecruitState.WAVERING]),
			_band(&"recruit_x_band_only", [RecruitState.WAVERING])]
	# A band that isn't only wavering is no warning sign.
	var unwarned := _recruit(&"recruit_x_unwarned", RecruitData.Kind.DEFECTOR)
	unwarned.betrayal_conditions = [_band(&"recruit_x_unwarned", [RecruitState.WAVERING, RecruitState.STEADY]),
			_condition(ConditionData.Type.FLAG_SET, &"flag_demo_read_letter")]
	var idle := _recruit(&"recruit_x_idle", RecruitData.Kind.DEFECTOR)
	idle.betrayal_consequence = &"csq_demo_read_letter"
	# W2: its own state is not an authored condition, nor is a negated flag.
	var own_state := _recruit(&"recruit_x_own_state", RecruitData.Kind.DEFECTOR)
	own_state.betrayal_conditions = [_band(&"recruit_x_own_state", [RecruitState.WAVERING]),
			_condition(ConditionData.Type.RECRUIT_STATE_IN, &"recruit_x_own_state", [RecruitState.RECRUITED, RecruitState.ACTIVE])]
	var negated := _recruit(&"recruit_x_negated", RecruitData.Kind.DEFECTOR)
	var not_flag := _condition(ConditionData.Type.FLAG_SET, &"flag_demo_read_letter")
	not_flag.negate = true
	negated.betrayal_conditions = [_band(&"recruit_x_negated", [RecruitState.WAVERING]), not_flag]
	var registry := RecruitRegistry.new()
	registry.recruits = [twice, twice.duplicate() as RecruitData, no_prefix, human, defector, band_only, unwarned, idle,
			own_state, negated]
	var table := LoyaltyRuleTable.new()
	table.rules = [_rule(&"honesty", &"tag_x_missing", 5), _rule(&"greed", &"kept_word", 5),
			_rule(&"honesty", &"broke_deal", 0), _rule(&"honesty", &"broke_deal", -5), null]
	var lint := _real_lint()
	lint.recruits = registry
	lint.rules = table
	return lint


func _recruit(id: StringName, kind: RecruitData.Kind) -> RecruitData:
	var recruit := RecruitData.new()
	recruit.id = id
	recruit.kind = kind
	recruit.character = &"char_demo_lamplighter"
	recruit.values = [&"honesty"]
	return recruit


func _condition(type: ConditionData.Type, subject: StringName, values: Array[StringName] = []) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = type
	condition.subject = subject
	condition.values = values
	return condition


func _band(subject: StringName, values: Array[StringName]) -> ConditionData:
	return _condition(ConditionData.Type.LOYALTY_BAND_IN, subject, values)


func _rule(value: StringName, tag: StringName, change: int) -> LoyaltyRuleData:
	var rule := LoyaltyRuleData.new()
	rule.value = value
	rule.tag = tag
	rule.change = change
	return rule

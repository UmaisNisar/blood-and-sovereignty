extends RefCounted
## In-memory recruits, loyalty rules, characters and consequences for tests/m10/roster_*, save_* and night_*:
## never the real content (agent D2 writes it in parallel). `install()` puts the consequence registry into
## GameState and resets the story state; `restore()` puts back what was there. `roster()` makes a fresh
## Roster (the autoload's script) with these registries and the given stand-ins; the caller adds it to the
## tree, which connects it to GameState.choice_recorded.
##
## HUMAN: can be turned; values honesty; starts 50, rating 3. Recruited only with FLAG_RECRUIT_OK; consents
## only with FLAG_CONSENT_OK; the turning fails if FLAG_TURN_FAILS. Its risk text is RISK_TEXT.
## ALLY: a human who can't be turned; values protects_humans; starts 95, rating 1.
## DEFECTOR: values honesty and ambition; starts 20, rating 4; betrays when FLAG_BETRAY_A and FLAG_BETRAY_B are
## both set (CSQ_BETRAYED sets FLAG_BETRAYED). QUIET: a defector with no betrayal conditions. FALSE_HUMAN: a
## HUMAN whose data (wrongly) has a betrayal condition that always holds (a flag never set, negated).

const HUMAN := &"recruit_test_human"
const ALLY := &"recruit_test_ally"
const DEFECTOR := &"recruit_test_defector"
const QUIET := &"recruit_test_quiet"
const FALSE_HUMAN := &"recruit_test_false_human"

const FLAG_RECRUIT_OK := &"flag_test_recruit_ok"
const FLAG_CONSENT_OK := &"flag_test_consent_ok"
const FLAG_TURN_FAILS := &"flag_test_turn_fails"
const FLAG_BETRAY_A := &"flag_test_betray_a"
const FLAG_BETRAY_B := &"flag_test_betray_b"
const FLAG_BETRAYED := &"flag_test_betrayed"
const CSQ_BETRAYED := &"csq_test_betrayed"
const CSQ_BROKE_DEAL := &"csq_test_broke_deal"
const RISK_TEXT := "Their heart is weak; the turning may not take."

const BROKE_DEAL := &"broke_deal"
const KEPT_WORD := &"kept_word"
const THREATENED := &"threatened_innocent"

const RosterScript := preload("res://systems/roster/roster_manager.gd")
const FakeHeadquarters := preload("res://tests/m9/fixtures/night_fake_headquarters.gd")
const FakeNight := preload("res://tests/m10/fixtures/roster_fake_night.gd")

var _saved_consequences: ConsequenceRegistry = null


static func recruits() -> RecruitRegistry:
	var registry := RecruitRegistry.new()
	var human := _recruit(HUMAN, RecruitData.Kind.HUMAN, [&"honesty"], 50, 3)
	human.can_be_turned = true
	human.recruit_conditions = [flag(FLAG_RECRUIT_OK)]
	human.consent_conditions = [flag(FLAG_CONSENT_OK)]
	human.turning_fails_if = [flag(FLAG_TURN_FAILS)]
	human.turning_risk_text = RISK_TEXT
	var ally := _recruit(ALLY, RecruitData.Kind.HUMAN, [&"protects_humans"], 95, 1)
	var defector := _recruit(DEFECTOR, RecruitData.Kind.DEFECTOR, [&"honesty", &"ambition"], 20, 4)
	defector.betrayal_conditions = [flag(FLAG_BETRAY_A), flag(FLAG_BETRAY_B)]
	defector.betrayal_consequence = CSQ_BETRAYED
	var quiet := _recruit(QUIET, RecruitData.Kind.DEFECTOR, [], 10, 2)
	var false_human := _recruit(FALSE_HUMAN, RecruitData.Kind.HUMAN, [], 10, 2)
	var always := flag(&"flag_test_never_set")
	always.negate = true
	false_human.betrayal_conditions = [always]
	false_human.betrayal_consequence = CSQ_BETRAYED
	registry.recruits = [human, ally, defector, quiet, false_human]
	return registry


static func rules() -> LoyaltyRuleTable:
	var table := LoyaltyRuleTable.new()
	table.rules = [_rule(&"honesty", BROKE_DEAL, -20), _rule(&"honesty", KEPT_WORD, 15),
			_rule(&"protects_humans", THREATENED, -10), _rule(&"honesty", THREATENED, -5),
			_rule(&"ambition", BROKE_DEAL, 30)]
	return table


static func characters() -> CharacterRegistry:
	var registry := CharacterRegistry.new()
	for id: StringName in [HUMAN, DEFECTOR]:
		var character := CharacterData.new()
		character.id = StringName(String(id).replace("recruit_", "char_"))
		character.display_name = "Name of %s" % id
		registry.characters.append(character)
	return registry


static func consequences() -> ConsequenceRegistry:
	var registry := ConsequenceRegistry.new()
	var betrayed := _consequence(CSQ_BETRAYED, StoryEffectData.Type.SET_FLAG, FLAG_BETRAYED)
	var broke := _consequence(CSQ_BROKE_DEAL, StoryEffectData.Type.RECORD_CHOICE, BROKE_DEAL)
	registry.consequences = [betrayed, broke]
	return registry


## A fresh Roster with the fixture content and these stand-ins (not yet in the tree).
static func roster(headquarters: FakeHeadquarters, night_cycle: FakeNight) -> RosterScript:
	var people := RosterScript.new()
	people.recruit_registry = recruits()
	people.loyalty_rules = rules()
	people.character_registry = characters()
	people.headquarters = headquarters
	people.night_cycle = night_cycle
	return people


func install() -> void:
	_saved_consequences = GameState.consequence_registry
	GameState.consequence_registry = consequences()
	GameState.reset()


func restore() -> void:
	GameState.reset()
	GameState.consequence_registry = _saved_consequences


static func flag(id: StringName) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.FLAG_SET
	condition.subject = id
	return condition


static func _recruit(id: StringName, kind: RecruitData.Kind, values: Array[StringName], loyalty: int,
		rating: int) -> RecruitData:
	var recruit := RecruitData.new()
	recruit.id = id
	recruit.character = StringName(String(id).replace("recruit_", "char_"))
	recruit.kind = kind
	recruit.values = values
	recruit.start_loyalty = loyalty
	recruit.rating = rating
	return recruit


static func _rule(value: StringName, tag: StringName, change: int) -> LoyaltyRuleData:
	var rule := LoyaltyRuleData.new()
	rule.value = value
	rule.tag = tag
	rule.change = change
	return rule


static func _consequence(id: StringName, type: StoryEffectData.Type, subject: StringName) -> ConsequenceData:
	var effect := StoryEffectData.new()
	effect.type = type
	effect.subject = subject
	var consequence := ConsequenceData.new()
	consequence.id = id
	consequence.story_effects = [effect]
	return consequence

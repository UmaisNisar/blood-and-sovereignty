extends RefCounted
## In-memory political content, consequences, an assignment and a recruit for tests/m11/foundation_*, save_* and
## dawn_*: never the real content (agent C writes it in parallel). `install()` puts them into the real autoloads
## (Factions, GameState, Roster, NightCycle) and resets to a new game; `restore()` puts back what was there.
##
## The four families start at 2 in every attribute (Stability 3), all six relations neutral: no crisis at the
## start. One key figure (FIGURE, House Draven). One event, EVENT: House Draven, when its Military is at most 0,
## applies CSQ_EVENT (sets FLAG_EVENT); its line is EVENT_LINE.
## Consequences: CSQ_POLITICAL sets FLAG_NIGHT now and, at dawn, takes Draven's Military down 2 (to 0) and
## raises Veyr's Intelligence 3 (to 5). CSQ_HARM is grave, deliberate harm (weight 9: the band rises to feared).
## CSQ_STORY sets FLAG_STORY only (never queued). CSQ_ATTACK records an attack on Veyr nobody is blamed for,
## exposure 5.
## ASSIGNMENT (difficulty 1: "your contacts" succeed) applies CSQ_HARM on success.
## DEFECTOR values protects_humans and starts at 40 (steady); the one loyalty row takes 10 off for
## Politics.TAG_HARM_ROSE, which leaves them wavering (30).

const FIGURE := &"kf_test_lieutenant"
const EVENT := &"fe_test_draven_rallies"
const EVENT_LINE := "House Draven (test) rallies what strength it has left."
const CSQ_POLITICAL := &"csq_test_political"
const CSQ_HARM := &"csq_test_harm"
const CSQ_STORY := &"csq_test_story_only"
const CSQ_EVENT := &"csq_test_event"
const CSQ_ATTACK := &"csq_test_attack"
const FLAG_NIGHT := &"flag_test_political_night"
const FLAG_STORY := &"flag_test_story_only"
const FLAG_EVENT := &"flag_test_event_fired"
const ASSIGNMENT := &"op_test_harm_assignment"
const DEFECTOR := &"recruit_test_harm_defector"
const DEFECTOR_START := 40
const HARM_ROSE_CHANGE := -10

var _saved: Dictionary = {}


static func content() -> PoliticsContent:
	var politics := PoliticsContent.new()
	for id: StringName in Politics.FAMILIES:
		var family := FamilyData.new()
		family.id = id
		family.display_name = "House %s (test)" % String(id).trim_prefix("family_").capitalize()
		for attribute: StringName in Politics.ATTRIBUTES:
			family.start_attributes[attribute] = 3 if attribute == Politics.STABILITY else 2
		politics.families.append(family)
	for a: int in Politics.FAMILIES.size():
		for b: int in range(a + 1, Politics.FAMILIES.size()):
			politics.start_relations[Politics.pair_key(Politics.FAMILIES[a], Politics.FAMILIES[b])] = Politics.NEUTRAL
	var figure := KeyFigureData.new()
	figure.id = FIGURE
	figure.family = Politics.DRAVEN
	figure.title = "the test lieutenant"
	figure.supports = {Politics.MILITARY: 1}
	politics.figures = [figure]
	var event := FamilyEventData.new()
	event.id = EVENT
	event.family = Politics.DRAVEN
	event.category = Politics.RECOVER
	event.priority = 1
	var weak := PoliticalConditionData.new()
	weak.type = PoliticalConditionData.Type.ATTRIBUTE_AT_LEAST  # Negated: Military at most 0.
	weak.family = Politics.DRAVEN
	weak.subject = Politics.MILITARY
	weak.amount = 1
	weak.negate = true
	event.political_conditions = [weak]
	event.consequence = CSQ_EVENT
	event.report_text = EVENT_LINE
	politics.events = [event]
	return politics


static func consequences() -> ConsequenceRegistry:
	var registry := ConsequenceRegistry.new()
	var political := _sets(CSQ_POLITICAL, FLAG_NIGHT)
	political.political_effects = [change(Politics.DRAVEN, Politics.MILITARY, -2),
			change(Politics.VEYR, Politics.INTELLIGENCE, 3)]
	var harm := ConsequenceData.new()
	harm.id = CSQ_HARM
	harm.harm = [grave_deliberate_harm()]
	var attack := ConsequenceData.new()
	attack.id = CSQ_ATTACK
	attack.political_effects = [attack_on(Politics.VEYR, Politics.BY_UNKNOWN, 5)]
	registry.consequences = [political, harm, attack, _sets(CSQ_STORY, FLAG_STORY), _sets(CSQ_EVENT, FLAG_EVENT)]
	return registry


static func operations() -> OperationRegistry:
	var registry := OperationRegistry.new()
	var operation := OperationData.new()
	operation.id = ASSIGNMENT
	operation.title = "Title of %s" % ASSIGNMENT
	operation.template = OperationData.Template.ASSIGNMENT
	operation.difficulty = 1
	var outcome := OutcomeData.new()
	outcome.result = OperationResult.SUCCESS
	outcome.report_text = "The harm assignment is done."
	outcome.consequence = CSQ_HARM
	operation.outcomes = [outcome]
	registry.operations = [operation]
	return registry


static func recruits() -> RecruitRegistry:
	var registry := RecruitRegistry.new()
	var recruit := RecruitData.new()
	recruit.id = DEFECTOR
	recruit.character = &"char_test_harm_defector"
	recruit.kind = RecruitData.Kind.DEFECTOR
	recruit.values = [&"protects_humans"]
	recruit.start_loyalty = DEFECTOR_START
	registry.recruits = [recruit]
	return registry


static func rules() -> LoyaltyRuleTable:
	var table := LoyaltyRuleTable.new()
	var rule := LoyaltyRuleData.new()
	rule.value = &"protects_humans"
	rule.tag = Politics.TAG_HARM_ROSE
	rule.change = HARM_ROSE_CHANGE
	table.rules = [rule]
	return table


static func change(family: StringName, attribute: StringName, amount: int) -> PoliticalEffectData:
	var effect := PoliticalEffectData.new()
	effect.type = PoliticalEffectData.Type.CHANGE_ATTRIBUTE
	effect.family = family
	effect.subject = attribute
	effect.amount = amount
	return effect


static func attack_on(victim: StringName, attribution: StringName, exposure: int) -> PoliticalEffectData:
	var effect := PoliticalEffectData.new()
	effect.type = PoliticalEffectData.Type.RECORD_ATTACK
	effect.family = victim
	effect.value = attribution
	effect.amount = exposure
	return effect


static func grave_deliberate_harm() -> HarmEventData:
	var harm := HarmEventData.new()
	harm.severity = HarmEventData.Severity.GRAVE
	harm.intent = HarmEventData.Intent.DELIBERATE
	harm.note = "test: grave, deliberate"
	return harm


## Puts the fixtures into the autoloads and starts a new game.
func install() -> void:
	_saved = {"content": Factions.content, "consequences": GameState.consequence_registry,
			"recruits": Roster.recruit_registry, "rules": Roster.loyalty_rules,
			"operations": NightCycle.operation_registry, "autosave": NightCycle.autosave_call}
	Factions.content = content()
	GameState.consequence_registry = consequences()
	Roster.recruit_registry = recruits()
	Roster.loyalty_rules = rules()
	NightCycle.operation_registry = operations()
	GameState.reset()


func restore() -> void:
	Factions.content = _saved["content"]
	GameState.consequence_registry = _saved["consequences"]
	Roster.recruit_registry = _saved["recruits"]
	Roster.loyalty_rules = _saved["rules"]
	NightCycle.operation_registry = _saved["operations"]
	NightCycle.autosave_call = _saved["autosave"]
	GameState.reset()


static func _sets(id: StringName, flag: StringName) -> ConsequenceData:
	var effect := StoryEffectData.new()
	effect.type = StoryEffectData.Type.SET_FLAG
	effect.subject = flag
	var consequence := ConsequenceData.new()
	consequence.id = id
	consequence.story_effects = [effect]
	return consequence

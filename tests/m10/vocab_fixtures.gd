extends RefCounted
## Shared by the M10 vocabulary tests (tests/m10/vocab_*): a Roster stand-in and in-memory recruit content.
## M10 plan E11. Pure: nothing here touches an autoload.

const RECRUIT := &"recruit_test_a"
const OTHER := &"recruit_test_b"
## Not in the registry: a view never copies it, whatever the roster says.
const UNREGISTERED := &"recruit_test_unregistered"


## The Roster's read and story-write surface (get_state, loyalty_band, set_state_from_story, recruit_registry),
## plus spies for the three methods only the recruitment flow may call. Every call is logged in `calls`.
class RosterDouble extends RefCounted:
	var recruit_registry: RecruitRegistry = null
	var states: Dictionary[StringName, StringName] = {}
	var bands: Dictionary[StringName, StringName] = {}
	## When true, set_state_from_story refuses (the Roster's recruitment rules said no).
	var refuse: bool = false
	var calls := PackedStringArray()

	func get_state(id: StringName) -> StringName:
		return states.get(id, RecruitState.UNKNOWN)

	func loyalty_band(id: StringName) -> StringName:
		return bands.get(id, RecruitState.STEADY)

	func set_state_from_story(id: StringName, state: StringName) -> Error:
		calls.append("set_state_from_story %s %s" % [id, state])
		if refuse:
			return ERR_UNAVAILABLE
		states[id] = state
		return OK

	func recruit(id: StringName, _flow: RefCounted) -> Error:
		calls.append("recruit %s" % id)
		return FAILED

	func record_consent(id: StringName, _record: RefCounted) -> Error:
		calls.append("record_consent %s" % id)
		return FAILED

	func turn(id: StringName, _flow: RefCounted) -> Error:
		calls.append("turn %s" % id)
		return FAILED


## A double whose registry holds RECRUIT and OTHER.
static func roster() -> RosterDouble:
	var double := RosterDouble.new()
	double.recruit_registry = registry()
	return double


## RECRUIT (a turnable HUMAN who values honesty) and OTHER (a HUMAN ally who protects humans).
static func registry() -> RecruitRegistry:
	var a := RecruitData.new()
	a.id = RECRUIT
	a.character = &"char_demo_lamplighter"
	a.values = [&"honesty"]
	a.can_be_turned = true
	a.turning_risk_text = "Test risk."
	var b := RecruitData.new()
	b.id = OTHER
	b.character = &"char_demo_ferryman"
	b.values = [&"protects_humans"]
	var recruits := RecruitRegistry.new()
	recruits.recruits = [a, b]
	return recruits


static func effect(type: StoryEffectData.Type, subject: StringName, value: StringName = &"") -> StoryEffectData:
	var story_effect := StoryEffectData.new()
	story_effect.type = type
	story_effect.subject = subject
	story_effect.value = value
	return story_effect


static func set_state(subject: StringName, value: StringName) -> StoryEffectData:
	return effect(StoryEffectData.Type.SET_RECRUIT_STATE, subject, value)


static func condition(type: ConditionData.Type, subject: StringName, values: Array[StringName] = [],
		negate: bool = false) -> ConditionData:
	var data := ConditionData.new()
	data.type = type
	data.subject = subject
	data.values = values
	data.negate = negate
	return data

extends GdUnitTestSuite
## Roadmap M11 "Done when": a response unlocked by the intelligence tier appears only at that tier. The demo
## recruit's candidate choice (content/dialogue/demo_recruit.dialogue, greybox) has one response gated on
## story.intel_tier_is for House Draven, reliable or excellent. Played headless through DialogueSession against
## the real GameState, Roster, Factions and Headquarters: hidden at limited, shown at reliable (an
## intelligence operation on Draven) and at excellent (that plus the Map room), and choosing it changes nothing.

const DIALOGUE := "res://content/dialogue/demo_recruit.dialogue"
const CHARACTER := &"char_demo_recruit"
const RECRUIT := &"recruit_demo_recruit"
const NOT_TONIGHT := "I will. Not tonight."
const DRAVEN_LINE := "I've been watching House Draven. Its lieutenant rules the soldiers by fear."


func before_test() -> void:
	GameState.reset()
	Headquarters.reset()


func after_test() -> void:
	GameState.reset()
	Headquarters.reset()


func test_the_draven_response_is_hidden_at_limited_intelligence() -> void:
	await _become_candidate()
	assert_str(String(Factions.intel_tier(Politics.DRAVEN))).is_equal(String(Politics.LIMITED))
	assert_array(await _candidate_responses()).is_equal([NOT_TONIGHT])


func test_the_draven_response_appears_at_reliable_and_excellent_and_changes_nothing() -> void:
	await _become_candidate()
	_record_intel(Politics.SABLE)
	assert_array(await _candidate_responses()).is_equal([NOT_TONIGHT])
	_record_intel(Politics.DRAVEN)
	assert_str(String(Factions.intel_tier(Politics.DRAVEN))).is_equal(String(Politics.RELIABLE))
	assert_array(await _candidate_responses()).is_equal([NOT_TONIGHT, DRAVEN_LINE])
	Headquarters.debug_set_facility(Politics.MAP_ROOM, true)
	assert_str(String(Factions.intel_tier(Politics.DRAVEN))).is_equal(String(Politics.EXCELLENT))
	assert_array(await _candidate_responses()).is_equal([NOT_TONIGHT, DRAVEN_LINE])
	var roster := Roster.to_save_data()
	var choices := GameState.get_choices().size()
	var queued := Factions.queued_count()
	var session := DialogueSession.new()
	var step := await session.start(load(DIALOGUE), "recruit", CHARACTER)
	while step.responses.is_empty():
		step = await session.advance()
	assert_str(step.responses[1].text).is_equal(DRAVEN_LINE)
	step = await session.choose(1)
	assert_str(step.text).is_equal("Then you know more than most. Fear holds until the day it doesn't.")
	step = await session.advance()
	assert_bool(step.is_end).is_true()
	assert_dict(Roster.to_save_data()).is_equal(roster)
	assert_int(GameState.get_choices().size()).is_equal(choices)
	assert_int(Factions.queued_count()).is_equal(queued)


## The first talk: keep the word, which makes the recruit a candidate (tests/m10/content_demo_recruit_test.gd).
func _become_candidate() -> void:
	var session := DialogueSession.new()
	var step := await session.start(load(DIALOGUE), "recruit", CHARACTER)
	while not step.is_end:
		if step.responses.is_empty():
			step = await session.advance()
		else:
			step = await session.choose(0)
	assert_str(String(Roster.get_state(RECRUIT))).is_equal("candidate")


## The texts of the responses the candidate's choice offers now.
func _candidate_responses() -> Array[String]:
	var session := DialogueSession.new()
	var step := await session.start(load(DIALOGUE), "recruit", CHARACTER)
	while not step.is_end and step.responses.is_empty():
		step = await session.advance()
	var texts: Array[String] = []
	for response: DialogueResponseView in step.responses:
		texts.append(response.text)
	return texts


## An intelligence operation against `family` tonight: reliable intelligence on it for a few nights.
func _record_intel(family: StringName) -> void:
	var effect := PoliticalEffectData.new()
	effect.type = PoliticalEffectData.Type.RECORD_INTEL
	effect.family = family
	Factions.apply_effects([effect], &"test")

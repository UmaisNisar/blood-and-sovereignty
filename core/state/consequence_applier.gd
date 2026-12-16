class_name ConsequenceApplier
extends RefCounted
## Pure: applies a consequence's story effects to plain state (TDD §8.4.3). Deterministic. Flags,
## attitudes, choices and items go to the StoryState; quest effects to the QuestBook (M7 plan D1), which
## queues any follow-ups for the caller (ConsequenceRunner). Political effects and harm are never applied
## here: ConsequenceRunner queues the bundle with Factions for dawn (M11 plan F5, TDD §8.4.3).
##
## An invalid effect (no subject, an attitude outside Attitude.ALL, a quest effect missing its objective,
## approach or outcome id, a quest effect with no book, an unknown type) is reported with push_error and
## skipped; the effects around it still apply. Unknown item ids are not checked here (the content lint
## does); unknown quest ids are reported by the book. The consequence itself is never changed (TDD §5.4).
## Informed consent is never an effect and money effects stay excluded (Q-10, Q-53): neither type exists.
##
## M10 (plan E11): SET_RECRUIT_STATE goes to the Roster's set_state_from_story(), the only way story content
## changes a recruit, and only to met, candidate or refused (RecruitState.DIALOGUE_SETTABLE, Q-53). Any other
## value, no roster, or the Roster refusing the change (its recruitment rules) is reported and skipped. No
## effect here reaches the Roster's recruit(), record_consent() or turn(): only the recruitment flow does
## (tests/m10/vocab_consent_guard_test.gd checks it by name). The roster is the StoryContext's (M11 plan F5): the
## Roster or a test double; this class never looks it up.


## Applies every story effect in order. `source` is recorded with choice tags (the conversation or
## object that caused it). `book` takes the quest effects; without one they are reported and skipped.
## `context`'s roster takes the recruit-state effects (M10), likewise.
static func apply(consequence: ConsequenceData, state: StoryState, source: StringName,
		book: QuestBook = null, context: StoryContext = null) -> void:
	if consequence == null or state == null:
		push_error("ConsequenceApplier: apply() from '%s' needs a consequence and a state." % source)
		return
	apply_effects(consequence.story_effects, consequence.id, state, source, book, context)


## Applies `effects` in order, as apply() does for a consequence's. `label` names them in error messages
## (the consequence id, or a description for a raw list).
static func apply_effects(effects: Array[StoryEffectData], label: StringName, state: StoryState,
		source: StringName, book: QuestBook = null, context: StoryContext = null) -> void:
	if state == null:
		push_error("ConsequenceApplier: apply_effects() from '%s' needs a state." % source)
		return
	for effect: StoryEffectData in effects:
		_apply_effect(effect, label, state, source, book, context)


static func _apply_effect(effect: StoryEffectData, consequence_id: StringName, state: StoryState,
		source: StringName, book: QuestBook, context: StoryContext) -> void:
	if effect == null:
		push_error("ConsequenceApplier: '%s' has an empty effect slot; skipped." % consequence_id)
		return
	var effect_name := str(StoryEffectData.Type.find_key(effect.type))
	if effect.subject.is_empty():
		push_error("ConsequenceApplier: '%s' has a %s effect with no subject; skipped."
				% [consequence_id, effect_name])
		return
	match effect.type:
		StoryEffectData.Type.SET_FLAG:
			state.set_flag(effect.subject)
		StoryEffectData.Type.CLEAR_FLAG:
			state.clear_flag(effect.subject)
		StoryEffectData.Type.SET_ATTITUDE:
			if not Attitude.is_valid(effect.value):
				push_error("ConsequenceApplier: '%s' sets '%s' to '%s', which is not an attitude; skipped."
						% [consequence_id, effect.subject, effect.value])
				return
			state.set_attitude(effect.subject, effect.value)
		StoryEffectData.Type.RECORD_CHOICE:
			state.record_choice(effect.subject, source)
		StoryEffectData.Type.GIVE_ITEM:
			state.add_item(effect.subject)
		StoryEffectData.Type.TAKE_ITEM:
			state.remove_item(effect.subject)
		StoryEffectData.Type.START_QUEST, StoryEffectData.Type.COMPLETE_OBJECTIVE, \
				StoryEffectData.Type.RECORD_APPROACH, StoryEffectData.Type.RECORD_OUTCOME, \
				StoryEffectData.Type.FAIL_QUEST:
			_apply_quest_effect(effect, effect_name, consequence_id, state, book, context)
		StoryEffectData.Type.SET_RECRUIT_STATE:
			_apply_recruit_state(effect, consequence_id, context.roster if context != null else null)
		_:
			push_error("ConsequenceApplier: '%s' has an effect of unknown type %d; skipped."
					% [consequence_id, effect.type])


static func _apply_quest_effect(effect: StoryEffectData, effect_name: String, consequence_id: StringName,
		state: StoryState, book: QuestBook, context: StoryContext) -> void:
	if book == null:
		push_error("ConsequenceApplier: '%s' has a %s effect on '%s', but there is no quest book; skipped."
				% [consequence_id, effect_name, effect.subject])
		return
	if effect.type != StoryEffectData.Type.START_QUEST and effect.type != StoryEffectData.Type.FAIL_QUEST \
			and effect.value.is_empty():
		push_error("ConsequenceApplier: '%s' has a %s effect on '%s' with no value; skipped."
				% [consequence_id, effect_name, effect.subject])
		return
	match effect.type:
		StoryEffectData.Type.START_QUEST:
			# The view is built now, so the effects before this one in the same bundle count.
			book.start(effect.subject, WorldView.from_state(state, book, context))
		StoryEffectData.Type.COMPLETE_OBJECTIVE:
			book.complete_objective(effect.subject, effect.value)
		StoryEffectData.Type.RECORD_APPROACH:
			book.record_approach(effect.subject, effect.value)
		StoryEffectData.Type.RECORD_OUTCOME:
			book.record_outcome(effect.subject, effect.value)
		StoryEffectData.Type.FAIL_QUEST:
			book.fail(effect.subject)


## Met, candidate or refused only, through the Roster's own rules (M10 plan E11, Q-53).
static func _apply_recruit_state(effect: StoryEffectData, consequence_id: StringName, roster: Object) -> void:
	if not effect.value in RecruitState.DIALOGUE_SETTABLE:
		push_error("ConsequenceApplier: '%s' sets recruit '%s' to '%s'; a story effect may set only %s; skipped."
				% [consequence_id, effect.subject, effect.value, ", ".join(RecruitState.DIALOGUE_SETTABLE)])
		return
	if roster == null or not roster.has_method(&"set_state_from_story"):
		push_error("ConsequenceApplier: '%s' sets recruit '%s' to '%s', but there is no roster; skipped."
				% [consequence_id, effect.subject, effect.value])
		return
	var result: int = roster.call(&"set_state_from_story", effect.subject, effect.value)
	if result != OK:
		push_error("ConsequenceApplier: '%s' could not set recruit '%s' to '%s' (%s); skipped."
				% [consequence_id, effect.subject, effect.value, error_string(result)])

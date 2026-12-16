class_name StoryEffectData
extends Resource
## One story effect from the closed list (TDD §8.4.1; GDD Q-53). Applied at once: flags, attitudes, choices
## and items to GameState, quest effects to Quests (M7). Informed consent is never an effect (Q-10, Q-53);
## money effects stay excluded (Q-53). Recruit-state effects arrive with Roster (M10).
## Append new types at the end: .tres files store the number.

enum Type {
	SET_FLAG,  ## Set the story flag `subject`.
	CLEAR_FLAG,  ## Clear the story flag `subject`.
	SET_ATTITUDE,  ## Set character `subject`'s attitude to `value` (one of Attitude.ALL).
	RECORD_CHOICE,  ## Add choice tag `subject` to the choice record, with the source and the night.
	GIVE_ITEM,  ## Adrian gains item `subject` (M7, Q-20). Holding it already changes nothing.
	TAKE_ITEM,  ## Adrian loses item `subject` (M7, Q-20). Not holding it changes nothing.
	START_QUEST,  ## Start quest `subject` if it is inactive and its start conditions hold (M7).
	COMPLETE_OBJECTIVE,  ## Complete objective `value` of the active quest `subject` (M7).
	RECORD_APPROACH,  ## Record approach `value` on the active quest `subject` (M7).
	RECORD_OUTCOME,  ## Record outcome `value` on quest `subject` (M7).
	FAIL_QUEST,  ## Fail the active quest `subject` (M7).
	SET_RECRUIT_STATE,  ## Set recruit `subject`'s state to `value`: met, candidate or refused only (M10, Q-53).
}

@export var type: Type = Type.SET_FLAG
## The flag id, character id, choice tag, item id or quest id the effect changes.
@export var subject: StringName
## SET_ATTITUDE: the new attitude. COMPLETE_OBJECTIVE, RECORD_APPROACH, RECORD_OUTCOME: the objective,
## approach or outcome id within quest `subject`.
@export var value: StringName

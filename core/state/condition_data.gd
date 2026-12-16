class_name ConditionData
extends Resource
## One condition from the closed list (TDD §5.1, §8.4.1; GDD Q-53). Not a scripting language: a new type
## is a code change approved by the owner (CLAUDE.md). M5 built the types whose state GameState owns
## (M5 plan D2); M7 adds the quest types (Q-53) and the item type (Q-53, unlocked by Q-20). Recruit and
## intelligence types arrive with Roster (M10) and Factions (M11). Append new types at the end: .tres files
## store the number.

enum Type {
	FLAG_SET,  ## `subject` is a story flag id that is set.
	ATTITUDE_IN,  ## `subject` is a character id whose attitude is one of `values`.
	CHOICE_RECORDED,  ## `subject` is a choice tag in the choice record.
	ITEM_HELD,  ## `subject` is an item id (`item_…`) that Adrian holds (M7, Q-20).
	QUEST_STATUS_IN,  ## `subject` is a quest id whose status is one of `values` (QuestStatus.ALL) (M7).
	QUEST_APPROACH_IN,  ## `subject` is a quest id whose recorded approach is one of `values` (M7).
	QUEST_OUTCOME_IN,  ## `subject` is a quest id whose recorded outcome is one of `values` (M7).
	RECRUIT_STATE_IN,  ## `subject` is a recruit id whose state is one of `values` (RecruitState.ALL) (M10).
	LOYALTY_BAND_IN,  ## `subject` is a recruit id whose loyalty band is one of `values` (RecruitState.BANDS) (M10).
	INTEL_TIER_IN,  ## `subject` is a family id (Politics.FAMILIES) on which Adrian's intelligence is one of `values` (Politics.TIERS) (M11).
}

@export var type: Type = Type.FLAG_SET
## The flag id, character id, choice tag, item id or quest id the condition reads.
@export var subject: StringName
## ATTITUDE_IN: attitudes (Attitude.ALL). QUEST_STATUS_IN: statuses (QuestStatus.ALL). QUEST_APPROACH_IN and
## QUEST_OUTCOME_IN: approach or outcome ids declared by that quest. Any one of them satisfies it.
@export var values: Array[StringName] = []
## True inverts the result, for example "flag not set".
@export var negate: bool = false

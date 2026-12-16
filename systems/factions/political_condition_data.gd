class_name PoliticalConditionData
extends Resource
## One condition on the political state, from a closed list (GDD §12.4.5 "conditions on attributes,
## relations, standing, reputation, Civilian Harm, family crises, flags, night"; M11 plan F3). Read by family
## events and rumours only; dialogue reads politics only through ConditionData.INTEL_TIER_IN (Q-51: content
## checks levels and bands, never shows numbers). Append new types at the end.

enum Type {
	ATTRIBUTE_AT_LEAST,  ## `family`'s attribute `subject` is at least `amount`.
	RELATION_IN,  ## The relation between `family` and `other` is one of `values`.
	STANDING_IN,  ## `family`'s standing toward Adrian is one of `values`.
	REPUTATION_LEVEL_IN,  ## Reputation `subject`'s level is one of `values` (Politics.LEVELS).
	HARM_BAND_IN,  ## The Civilian Harm band is one of `values`.
	CRISIS_ACTIVE,  ## `family` has crisis `subject`.
	FIGURE_STATE_IN,  ## Key figure `subject`'s state is one of `values` (Politics.FIGURE_STATES).
	FIGURE_REPLACEMENT_IN,  ## Key figure `subject`'s last replacement is one of `values` (Politics.REPLACEMENTS).
	HEAD_STATE_IN,  ## `family`'s head is one of `values` (Politics.HEAD_STATES).
	NOTORIETY_AT_LEAST,  ## The HQ's notoriety is at least `amount`.
	UNSOLVED_ATTACK_ON,  ## An attack on `family` is waiting to be investigated.
}

@export var type: Type = Type.ATTRIBUTE_AT_LEAST
@export var family: StringName
@export var other: StringName
@export var subject: StringName
@export var values: Array[StringName] = []
@export var amount: int = 0
## True inverts the result.
@export var negate: bool = false

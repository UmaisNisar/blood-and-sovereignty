class_name PoliticalEffectData
extends Resource
## One political effect from the closed list (TDD §5.1 `EffectData`, §10.1; M11 plan F3). Not a scripting
## language: a new type is a code change. Queued from a consequence and applied only at dawn (TDD §8.4.3),
## or applied directly by a family event during the family turn. Append new types at the end: .tres files
## store the number. The factions content lint checks which fields each type uses.

enum Type {
	CHANGE_ATTRIBUTE,  ## `family`'s attribute `subject` changes by `amount` (clamped 0–5). Permanent.
	DISRUPT_ATTRIBUTE,  ## `family`'s `subject` falls by `amount` (> 0) and comes back after `nights` dawns (ordinary members).
	SHIFT_RELATION,  ## `family` and `other`: `amount` steps (+ better, − worse), one list step each.
	SET_STANDING,  ## `family`'s standing toward Adrian becomes `value` (Politics.STANDINGS).
	ADD_REPUTATION,  ## Reputation `subject` (Politics.REPUTATIONS) rises by `amount` (> 0).
	REMOVE_FIGURE,  ## Key figure `subject` is killed: its supports fall, Stability −1, the post is vacant.
	COMPROMISE_FIGURE,  ## Adrian holds leverage on key figure `subject` (blackmail, a secret alliance).
	REMOVE_HEAD,  ## `family`'s head is killed: a succession crisis (Politics.SUCCESSION_NIGHTS).
	SET_CRISIS,  ## `family` gains crisis `subject`; `nights` > 0 lifts it after that many dawns, 0 waits for CLEAR_CRISIS.
	CLEAR_CRISIS,  ## `family` loses crisis `subject`.
	RECORD_INTEL,  ## An intelligence operation against `family` tonight (reliable intelligence for a few nights).
	SET_INFORMANT,  ## Adrian has (`amount` 1) or loses (0) an informant in `family`'s district.
	SET_DOUBLE_AGENT,  ## Adrian has (`amount` 1) or loses (0) a double agent inside `family`.
	RECORD_ATTACK,  ## An attack on `family`, blamed by `value` (Politics.ATTRIBUTIONS); `other` the framed family; `amount` its exposure.
}

@export var type: Type = Type.CHANGE_ATTRIBUTE
## The family it acts on (Politics.FAMILIES), when the type has one.
@export var family: StringName
## The second family: SHIFT_RELATION's other side, RECORD_ATTACK's framed family.
@export var other: StringName
## An attribute, reputation, key figure id (`kf_…`) or crisis, by type.
@export var subject: StringName
## SET_STANDING's standing, RECORD_ATTACK's attribution.
@export var value: StringName
## The change, the steps, the exposure, or 1/0 for SET_INFORMANT and SET_DOUBLE_AGENT.
@export var amount: int = 0
## DISRUPT_ATTRIBUTE's recovery and SET_CRISIS's duration, in dawns.
@export var nights: int = 0

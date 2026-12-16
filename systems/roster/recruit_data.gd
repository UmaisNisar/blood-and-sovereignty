class_name RecruitData
extends Resource
## One recruit (GDD §10.1, §10.2, TDD §5.1; M10 plan E1, E5, E6, E7). Authored content, read-only at run time.
## Runtime state (state, loyalty, consent, turning) lives in the Roster autoload, keyed by `id`.

## GDD §10.1. A HUMAN can be turned (with informed consent) or stay a human ally. A DEFECTOR is already a
## vampire who left a family. Stored as numbers in .tres files: append only.
enum Kind { HUMAN, DEFECTOR }

## `recruit_…`, unique in the recruit registry.
@export var id: StringName
## The `char_…` this recruit is (the character registry).
@export var character: StringName
@export var kind: Kind = Kind.HUMAN
## GDD §10.2's primary role (fighter, infiltrator, scholar, broker, medic). Metadata for the board and writers.
@export var role: StringName
## The assignment score this recruit brings (OperationResolver's rating).
@export var rating: int = 2
## Their values (GDD §10.2), read by the loyalty rule table.
@export var values: Array[StringName] = []
## Loyalty when first met, 0 … RecruitState.MAX_LOYALTY.
@export var start_loyalty: int = 50

@export_group("Recruiting")
## All must hold for the recruitment flow to offer recruiting this candidate (empty: always).
@export var recruit_conditions: Array[ConditionData] = []

@export_group("Turning")
## HUMAN only: whether turning is ever offered.
@export var can_be_turned: bool = false
## All must hold for the candidate to give informed consent when asked, after the risks are disclosed (Q-10,
## F-41). Not met: they decline, and nothing records consent.
@export var consent_conditions: Array[ConditionData] = []
## Any met when the turning happens: it fails (Q-09: not guaranteed). The recruit stays human, alive, and can
## never be turned again. Authored, never random (Q-21).
@export var turning_fails_if: Array[ConditionData] = []
## What the flow shows about this person's risk before they are asked (GDD §10.5: shown in advance).
@export_multiline var turning_risk_text: String = ""

@export_group("Betrayal (defectors only, Q-60)")
## DEFECTOR only. All met at dawn: the recruit betrays (lost, betrayed). Must include a wavering loyalty band
## and at least one other authored condition (the content lint): low loyalty alone never causes betrayal, and
## the band is the player's warning. Never random.
@export var betrayal_conditions: Array[ConditionData] = []
## A `csq_…` applied when they betray (story effects only), or empty.
@export var betrayal_consequence: StringName

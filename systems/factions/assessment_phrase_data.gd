class_name AssessmentPhraseData
extends Resource
## One authored intelligence phrase (GDD §12.4.8). `{family}` and `{other}` become display names. Specific is
## shown at reliable and excellent; vague at limited (empty: at limited that fact is simply unknown). Vague is
## never wrong.

enum Kind {
	ATTRIBUTE,  ## `key` an attribute, `value` 0–5.
	RELATION,  ## `key` a relation state.
	CRISIS,  ## `key` a crisis.
	STANDING,  ## `key` a standing toward Adrian.
	REACTION,  ## `key` an event category: the family's likely next reaction (excellent only).
	HEAD,  ## `key` a head state.
}

@export var kind: Kind = Kind.ATTRIBUTE
@export var key: StringName
@export var value: int = 0
@export var specific: String = ""
@export var vague: String = ""

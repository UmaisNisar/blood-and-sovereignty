class_name HintData
extends Resource
## One contextual hint card (M14 plan E4, R4, R5): a short line shown once per save, in a small card that never
## pauses or blocks, when its trigger fires and its conditions hold. Authored, read-only at runtime (TDD §5.4).
## Registered in `content/hints/hint_registry.tres`; the hint lint (`tests/m14/guide_hint_lint_test.gd`) checks it.

enum Trigger {
	ZONE,  ## Adrian walks into a HintZone whose `hint_id` is this hint's id (placed in the world).
	EVENT,  ## A game event the GuidanceDirector watches (`event`, one of GuidanceDirector.EVENTS).
}

## `hint_…`, stable once saves exist: the seen flag is `flag_` + id (`flag_hint_…`), registered in the flag registry.
@export var id: StringName
## The card's text, one to three short lines. Keys only as `{action}` tokens (an input action's name in braces),
## filled for the last-used device by InputGlyphs.fill_action_tokens; never a literal key.
@export_multiline var text: String = ""
@export var trigger: Trigger = Trigger.EVENT
## EVENT only: which event (GuidanceDirector.EVENTS). Empty for a ZONE hint.
@export var event: StringName
## All must hold when the trigger fires (ConditionEvaluator.all_met on GameState.world_view()). Empty: always.
@export var conditions: Array[ConditionData] = []
## A **moment** hint (M14 addendum 3, G10, QA B1): one that teaches what is happening right now (a wind-up, a
## stagger, a takedown opening). Above 0, it is shown at once while its moment is live (never deferred for a
## fight, unlike other notices) and dropped if it hasn't shown within this many seconds of being offered. 0: an
## ordinary hint; the GuidanceDirector still gives the hints of its fight events (`COMBAT_MOMENT_EVENTS`)
## `DEFAULT_MOMENT_SECONDS`.
@export var moment_seconds: float = 0.0


## The story flag that records this hint as seen in this save.
func seen_flag() -> StringName:
	return seen_flag_for(id)


static func seen_flag_for(hint_id: StringName) -> StringName:
	return StringName("flag_" + String(hint_id))

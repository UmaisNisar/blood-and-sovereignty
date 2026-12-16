class_name AbilityStatus
extends RefCounted
## What one of Adrian's abilities shows the player (M14 plan E13): the ability bar, the journal's ability page and
## the "unavailable" feedback all read this, never the ability's internals.
##
## CONTRACT (lead, M14 plan §4 addendum). Every player ability is a node in the group `GROUP`, implements
## `get_status() -> AbilityStatus` (cheap; called every frame by the HUD) and emits `use_refused(reason)` when the
## player presses its action but it can't be used, with one of the REASON_* values. Its `hud_order` export sets its
## place on the bar.

const GROUP := &"player_ability"

const REASON_NONE := &""
const REASON_COOLDOWN := &"cooldown"  ## Still recovering.
const REASON_BLOCKED := &"blocked"  ## Nowhere to go (a wall in the way).
## Nothing to act on in reach (Feed with no open enemy). The bar shows it as waiting, not dimmed.
const REASON_NO_TARGET := &"no_target"
const REASON_BUSY := &"busy"  ## Adrian is in a state that doesn't allow it (hurt, feeding, dead, in dialogue).

var id: StringName = &""
var display_name: String = ""
## The input action that uses it (InputGlyphs names its key or button for the last device).
var action: StringName = &""
var cooldown_total: float = 0.0
var cooldown_left: float = 0.0
## Senses on, a feed in progress.
var active: bool = false
## Seconds left of a timed active effect; 0 when not timed or not active.
var active_left: float = 0.0
## Why it can't be used right now (REASON_*), or REASON_NONE when it can.
var unavailable_reason: StringName = REASON_NONE
## One short line for the ability page: what it does (no digits). Since M14 §4C (G3) abilities cost nothing: no
## Blood fields remain.
var summary: String = ""


func is_available() -> bool:
	return unavailable_reason == REASON_NONE

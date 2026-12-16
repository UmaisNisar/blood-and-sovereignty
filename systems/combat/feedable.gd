class_name Feedable
extends Node2D
## Something Adrian can feed on (GDD §9 "Feeding"; M8 plan D7): a child of the target, at its feet. Its owner
## (an enemy) sets `available` while the target is **staggered or unaware**; the player's feeding finds the
## nearest available Feedable in reach (group GROUP), feeds for its time (since M14 addendum 2 a single press of
## `feed` commits to it), and finishes it.
##
## The moral side is authored, not built in: `consequence` (a `csq_…` id) is applied through
## `GameState.apply_consequence` when the feeding finishes, so content decides which choice tags or flags
## feeding on this target records (GDD §12.7). Empty means nothing is recorded.
##
## The owner follows the signals: freeze on `feeding_started`, resume (or raise the alarm) on
## `feeding_cancelled`, be defeated on `fed`.
##
## M14 (plan §4A, E12): **what feeding gives depends on the target** (`health_gain`; the world builder sets it per
## enemy type, the default is the M8 value; since §4C G3 there is no Blood meter, so `blood_gain` is gone), and
## **it pays once:** after `finish()` the target can
## never be fed on again, whatever its owner later sets `available` to (`was_fed()`), so a grasped, staggered or
## revived target can't be farmed.

## Adrian began feeding: the owner stops acting.
signal feeding_started(feeder: Node2D)
## The feeding stopped before it finished (Adrian was hit, his input was blocked, or he moved off; since M14
## addendum 2 releasing the button no longer cancels it).
## last_cancel_noticed() says whether the target should take it as being noticed (M8 review: a menu, a
## conversation or a transition interrupting the hold is not).
signal feeding_cancelled(feeder: Node2D)
## The feeding finished: the consequence is applied. The owner is defeated.
signal fed(feeder: Node2D)

const GROUP := &"feedable"

## Applied once, when the feeding finishes (`csq_…`). Empty: nothing is recorded.
@export var consequence: StringName = &""
## The consequence's source id. Empty: the owner's name.
@export var source_id: StringName = &""
## Health a finished feeding gives Adrian (M14: per enemy type, [PROPOSED] values in the M14 plan §5).
@export var health_gain: int = 25

## Set by the owner: true while the target is staggered or unaware.
var available: bool = false

var _feeder: Node2D = null
var _last_cancel_noticed: bool = true
var _fed: bool = false


func _enter_tree() -> void:
	add_to_group(GROUP)


func _exit_tree() -> void:
	remove_from_group(GROUP)
	if _feeder != null:
		cancel(false)


## The target can never be fed on again (it was defeated some other way): cancels a feeding under way and
## leaves the group.
func retire() -> void:
	cancel()
	available = false
	remove_from_group(GROUP)


func can_feed() -> bool:
	return available and not _fed and _feeder == null and is_inside_tree()


## Whether a feeding on it has finished (it never can again).
func was_fed() -> bool:
	return _fed


func is_being_fed() -> bool:
	return _feeder != null


## Starts a feeding by `feeder`. False (and nothing happens) when the target isn't available.
func begin(feeder: Node2D) -> bool:
	if not can_feed():
		return false
	_feeder = feeder
	feeding_started.emit(feeder)
	return true


## Stops a feeding that has begun, without finishing it. `noticed` false: the hold was interrupted by
## something outside the fight (a menu, a conversation, a transition), so the target didn't notice Adrian.
func cancel(noticed: bool = true) -> void:
	if _feeder == null:
		return
	var feeder := _feeder
	_feeder = null
	_last_cancel_noticed = noticed
	feeding_cancelled.emit(feeder)


## Whether the last cancel() was one the target noticed (true unless cancelled with `noticed` false).
func last_cancel_noticed() -> bool:
	return _last_cancel_noticed


## Finishes the feeding that has begun: applies the consequence, then sends `fed`. Afterwards the target can
## never be fed on again. True when it finished.
func finish() -> bool:
	if _feeder == null:
		return false
	var feeder := _feeder
	_feeder = null
	_fed = true
	available = false
	remove_from_group(GROUP)
	if not consequence.is_empty():
		var source := source_id
		if source.is_empty():
			source = StringName(owner.name if owner != null else name)
		GameState.apply_consequence(consequence, source)
	fed.emit(feeder)
	return true

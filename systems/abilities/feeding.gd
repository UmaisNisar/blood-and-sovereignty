class_name FeedingAbility
extends Node
## Feeding (M8 plan D7; GDD §9): a child of the player named "Feeding". `begin` picks the nearest available
## `Feedable` (group Feedable.GROUP) within `reach` of Adrian's feet (FeedTargeting) and starts it; the player
## then calls `step` every physics frame. After `feed_seconds` the Feedable finishes (its consequence is applied
## and its owner is defeated) and Adrian regains its `health_gain` (his Health; since §4C G3 there is no Blood
## meter, so Health is all it restores). A hit, the target becoming unavailable or out of reach cancels it.
##
## **M14 F4 (owner: "not satisfying and takes too long"; plan §4B):** one press commits to a short feed of
## `feed_seconds` (0.6 s then; G4 below lengthened it) instead of holding `feed` for 0.8 s: the grab and bite
## (FeedingEmbrace), the drink, then control back at once. Releasing the button no longer cancels it (lead decision, recorded in the
## report: a press is more responsive and a fixed short feed reads as decisive; accidents are unlikely because it
## starts only with an open enemy in reach, where the takedown cue already shows). It costs no Blood (F2): it is
## limited by its own length, its targets (an open hostile, once per enemy) and Adrian's exposure while it runs.
##
## **M14 §4C G4 (owner: "a powerful, recognizably vampiric animation", "slightly longer than the previous overly
## brief version, but not tedious", "Adrian should feel vulnerable", "return control cleanly"):** the feed is now
## the drink, `feed_seconds` (0.85 s, `[PROPOSED]`), then the **release**, `release_seconds` (0.25 s, `[PROPOSED]`):
## at the drink's end the target is finished and his Health restored (`finished`), then he lets go and straightens
## (FeedingEmbrace) while `step` still returns RUNNING, so the player stays in FEED: about 1.1 s from the press to
## control, inside the owner's 1.0-1.2 s. A hit in the drink cancels it and he gains nothing; a hit in the release
## only cuts the release short (the gain is already his). `released` marks the end either way.
##
## M14 (plan §4A, E12): the two openings are a **stealth takedown** (an unaware target; a guard only from behind) and
## a **weakened enemy in the fight** (staggered by blows). Adrian
## is **vulnerable** throughout the feed: he takes hits, and a hit cancels it (the player). What it gives is the
## target's own (`Feedable.health_gain`: per enemy type), once per target. Its AbilityStatus is
## available only while a target is open within reach; a press with none in reach is refused (`no_target`).

enum Result { RUNNING, FINISHED, CANCELLED }

## A feeding finished: Adrian regained `health` Health (what was really added).
signal finished(target: Feedable, health: int)
## The release after a finished drink ended (or was cut short): control goes back to Adrian.
signal released
## AbilityStatus contract: the action was pressed but can't be used (AbilityStatus.REASON_*).
signal use_refused(reason: StringName)

const ID := &"feed"
const ACTION := &"feed"
const STATUS_REFRESH_FRAMES := 6

@export var reach: float = FeedTargeting.DEFAULT_REACH
## Seconds from the press to the drink's end, when the target is finished and Health restored (G4).
@export var feed_seconds: float = 0.85
## Seconds of the release after it, before Adrian can move again (G4). 0: control back with the drink's end.
@export var release_seconds: float = 0.25
@export var hud_order: int = 0

var _target: Feedable = null
var _health: Health = null
var _elapsed: float = 0.0
var _releasing: bool = false
var _release_left: float = 0.0
var _status := AbilityStatus.new()
## The status's scan of every feedable is refreshed every STATUS_REFRESH_FRAMES physics frames (10 Hz at 60 fps).
var _status_open: bool = false
var _status_frame: int = -STATUS_REFRESH_FRAMES


func _ready() -> void:
	add_to_group(AbilityStatus.GROUP)


## The nearest available Feedable within reach of `feet` (global), or null.
func find_target(feet: Vector2) -> Feedable:
	var targets: Array[Feedable] = []
	var positions := PackedVector2Array()
	for node: Node in get_tree().get_nodes_in_group(Feedable.GROUP):
		var feedable := node as Feedable
		if feedable != null and feedable.can_feed():
			targets.append(feedable)
			positions.append(feedable.global_position)
	var index: int = FeedTargeting.pick(feet, positions, reach)
	return targets[index] if index >= 0 else null


## Starts feeding by `feeder` (whose feet are its origin), healing `health` on finishing. False when nothing
## is in reach.
func begin(feeder: Node2D, health: Health) -> bool:
	cancel()
	var target := find_target(feeder.global_position)
	if target == null or not target.begin(feeder):
		use_refused.emit(AbilityStatus.REASON_NO_TARGET)
		return false
	_target = target
	_health = health
	_elapsed = 0.0
	return true


## One physics step of the feed: `feet` the feeder's feet (global). The button needn't stay down (M14 F4).
## RUNNING through the drink and the release; FINISHED when the release ends; CANCELLED if the drink is cut off.
func step(delta: float, feet: Vector2) -> Result:
	if _releasing:
		_release_left -= delta
		if _release_left > 0.0:
			return Result.RUNNING
		_end_release()
		return Result.FINISHED
	if _target == null:
		return Result.CANCELLED
	if not _is_still_feedable(feet):
		cancel()
		return Result.CANCELLED
	_elapsed += delta
	if _elapsed < feed_seconds:
		return Result.RUNNING
	var target := _target
	var healing: int = target.health_gain
	_target = null
	if not target.finish():
		return Result.CANCELLED
	var health_added: int = _health.heal(healing) if is_instance_valid(_health) else 0
	finished.emit(target, health_added)
	if release_seconds > 0.0:
		_releasing = true
		_release_left = release_seconds
		return Result.RUNNING
	released.emit()
	return Result.FINISHED


## Whether the drink is under way (a target held).
func is_feeding() -> bool:
	return _target != null


## Whether the release after a finished drink is under way.
func is_releasing() -> bool:
	return _releasing


## The drink or the release: Adrian is committed to the feed.
func is_busy() -> bool:
	return is_feeding() or _releasing


## Seconds from a press to control back: the drink and the release.
func total_seconds() -> float:
	return feed_seconds + maxf(release_seconds, 0.0)


## AbilityStatus contract. One object, refreshed on each call: available only while an enemy is open to feeding
## within reach (or while feeding).
func get_status() -> AbilityStatus:
	_status.id = ID
	_status.display_name = tr("Feed")
	_status.action = ACTION
	_status.cooldown_total = 0.0
	_status.cooldown_left = 0.0
	_status.active = is_busy()
	if is_feeding():
		_status.active_left = maxf(0.0, feed_seconds - _elapsed) + maxf(release_seconds, 0.0)
	else:
		_status.active_left = maxf(0.0, _release_left) if _releasing else 0.0
	_status.summary = tr("Free. Press near an open enemy, unaware or staggered: seize them and drink to restore Health. You are exposed while you feed.")
	var player := get_parent() as Node2D
	var busy: bool = player != null and player.has_method(&"is_input_enabled") \
			and not bool(player.call(&"is_input_enabled"))
	if is_busy():
		_status.unavailable_reason = AbilityStatus.REASON_BUSY if busy else AbilityStatus.REASON_NONE
	else:
		# The reach check comes before "busy" (M14 review): with the journal open (busy) and nobody open to feeding,
		# the status says "no target", which is what Adrian finds on closing it, not "busy" (read as ready).
		var now: int = Engine.get_physics_frames()
		if now - _status_frame >= STATUS_REFRESH_FRAMES:
			_status_frame = now
			_status_open = player != null and player.is_inside_tree() and find_target(player.global_position) != null
		if not _status_open:
			_status.unavailable_reason = AbilityStatus.REASON_NO_TARGET
		else:
			_status.unavailable_reason = AbilityStatus.REASON_BUSY if busy else AbilityStatus.REASON_NONE
	return _status


## Seconds into the feed under way (0 when none runs).
func elapsed() -> float:
	return _elapsed if is_feeding() else 0.0


func get_target() -> Feedable:
	return _target


## Stops a feeding that has begun, without finishing it, or cuts a release short. `noticed` false when the
## player's input was blocked (a menu, a conversation, a transition): the target doesn't take it as being noticed.
func cancel(noticed: bool = true) -> void:
	if _releasing:
		_end_release()
	var target := _target
	_target = null
	if is_instance_valid(target) and target.is_being_fed():
		target.cancel(noticed)


func _end_release() -> void:
	_releasing = false
	_release_left = 0.0
	released.emit()


func _is_still_feedable(feet: Vector2) -> bool:
	if not is_instance_valid(_target) or not _target.is_inside_tree():
		return false
	if not _target.is_being_fed() or not _target.available:
		return false
	return feet.distance_to(_target.global_position) <= reach

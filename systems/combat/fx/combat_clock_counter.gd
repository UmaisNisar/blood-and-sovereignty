class_name CombatClockCounter
extends Node
## Runs the session's `CombatClock` (TDD §11; M8 plan D13): every frame it hands the clock the real time
## since the last frame (`Time.get_ticks_usec`, as SaveManager counts play time), whether the tree is paused
## and whether the group `&"enemies_engaged"` has anyone in it. Runs while paused, so paused time is seen and
## left out. Debug builds only (a release build frees it in `_ready`); never saved. The debug menu's Combat
## page reads it through the group.

const GROUP := &"combat_clock"
const ENGAGED_GROUP := &"enemies_engaged"

## Injected by tests. Unset: `OS.is_debug_build`. Must return a bool.
var debug_build_check: Callable = Callable()

var clock: CombatClock = CombatClock.new()

var _last_usec: int = 0


func _ready() -> void:
	if not (bool(debug_build_check.call()) if debug_build_check.is_valid() else OS.is_debug_build()):
		set_process(false)
		queue_free()
		return
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_usec = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	clock.advance(float(now - _last_usec) / 1000000.0, get_tree().paused, in_combat())
	_last_usec = now


## Whether any enemy is engaged now.
func in_combat() -> bool:
	return is_inside_tree() and get_tree().get_first_node_in_group(ENGAGED_GROUP) != null


func describe() -> String:
	return clock.describe()

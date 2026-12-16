class_name CombatClock
extends RefCounted
## The combat-time accounting (TDD §11 "Combat and HQ time share"; M8 plan D13). Pure: the caller gives it
## real seconds and says whether the game was paused and whether a fight was on. Debug builds only, never
## saved.
##
## - **Play time** counts like SaveManager's: real time while the tree isn't paused (so hit-stop's slowed
##   `time_scale` doesn't shorten it).
## - **Combat time** is the part of play time during which any enemy was engaged (the group
##   `&"enemies_engaged"` not empty).

var play_seconds: float = 0.0
var combat_seconds: float = 0.0


## Adds `seconds` of real time. Nothing while `paused` or for a step that is not above 0.
func advance(seconds: float, paused: bool, in_combat: bool) -> void:
	if paused or seconds <= 0.0:
		return
	play_seconds += seconds
	if in_combat:
		combat_seconds += seconds


## Combat as a share of play time, 0–1 (0 before any play).
func share() -> float:
	return combat_seconds / play_seconds if play_seconds > 0.0 else 0.0


## "Combat 42 s of 300 s (14%)": whole seconds (rounded down), the share rounded to the nearest percent.
func describe() -> String:
	return "Combat %d s of %d s (%d%%)" % [floori(combat_seconds), floori(play_seconds),
			floori(share() * 100.0 + 0.5)]


func reset() -> void:
	play_seconds = 0.0
	combat_seconds = 0.0

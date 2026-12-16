class_name Health
extends Node
## Hit points (TDD §4.3; M8 plan D2): a child of whatever can be hurt. A `Hurtbox` calls take_damage(); the
## owner listens to the signals and plays its hurt, knockback and defeat behaviour. Not saved: Adrian is at
## full Health at every checkpoint (M8 plan D9), and enemies reset with their location.
##
## Invulnerability is held per reason, like the player's input blocks (TDD §9): Blood Veil (`&"blood_veil"`,
## M14), a respawn grace or a blocked player each hold their own, and Health takes damage again only when
## every reason is released.

## Current or maximum changed (damage, healing, restore_full, a new maximum).
signal changed(current: int, maximum: int)
## A hit took health. `info.amount` is what was asked for; `taken` what was really taken (never more than
## was left). Sent before `died`.
signal damaged(info: DamageInfo, taken: int)
## Health reached 0. Sent once; nothing more is taken until restore_full().
signal died(info: DamageInfo)

@export var maximum: int = 100:
	set(value):
		maximum = maxi(1, value)
		if _ready_done:
			current = mini(current, maximum)
			changed.emit(current, maximum)

var current: int = 0

var _invulnerable: Dictionary[StringName, bool] = {}
var _ready_done: bool = false


func _ready() -> void:
	current = maximum
	_ready_done = true


## Takes `info.amount` unless dead, invulnerable or the amount is not above 0. Returns what was taken.
func take_damage(info: DamageInfo) -> int:
	if info == null or info.amount <= 0 or is_dead() or is_invulnerable():
		return 0
	var taken := mini(info.amount, current)
	current -= taken
	changed.emit(current, maximum)
	damaged.emit(info, taken)
	if current == 0:
		died.emit(info)
	return taken


## Adds up to `amount`, never past `maximum`, and never to the dead. Returns what was added.
func heal(amount: int) -> int:
	if amount <= 0 or is_dead():
		return 0
	var added := mini(amount, maximum - current)
	if added > 0:
		current += added
		changed.emit(current, maximum)
	return added


## Back to `maximum`, also from 0 (respawn, a checkpoint). Clears no invulnerability.
func restore_full() -> void:
	if current == maximum:
		return
	current = maximum
	changed.emit(current, maximum)


## Sets `current` directly (clamped to 1…maximum, so it never kills), ignoring invulnerability. For the debug
## menu and tests only, never game code: a hit goes through take_damage().
func debug_set_current(value: int) -> void:
	var clamped := clampi(value, 1, maximum)
	if clamped == current:
		return
	current = clamped
	changed.emit(current, maximum)


func is_dead() -> bool:
	return _ready_done and current <= 0


func set_invulnerable(reason: StringName, on: bool) -> void:
	if on:
		_invulnerable[reason] = true
	else:
		_invulnerable.erase(reason)


func is_invulnerable() -> bool:
	return not _invulnerable.is_empty()


## The reasons held now (tests and the debug menu).
func invulnerable_reasons() -> Array[StringName]:
	return _invulnerable.keys()

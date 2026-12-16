class_name PlayerMelee
extends Node2D
## Adrian's 3-hit combo (M8 plan D5): a child of the player named "Melee", with the melee `Hitbox` as its
## child. MeleeCombo holds the timing; this node aims the hitbox in front of Adrian at each swing's start,
## switches it on for the active window (one activate() per swing, so a target takes one hit per swing),
## and draws a greybox slash arc while it is on (M8 plan D15; no attack frames exist).
## (M14 §4C G2: Blood Frenzy, which sped and widened the swings, was removed from play.)
##
## **M14 F9, the claw attack** (owner: a vampire attacking with his claws, not a weapon). Presentation only: the
## combo's timing, damage, knockback and hitbox are MeleeCombo's and unchanged.
## - **The figure:** while a swing runs the player shows `show_figure()`, the `claw_<row>` frames of
##   adrian_frames.tres by the swing's phase (MeleeCombo.phase()): frame 0 the anticipation (the hand drawn back,
##   claws up) in the startup, frame 1 the rake in the active window, frame 2 the follow-through in the recovery.
##   The second swing of a chain mirrors the down and up rows, so the hands alternate. The figure shifts a whole
##   pixel back in the anticipation and forward in the strike (two on the heavy third): weight, not travel.
## - **The trail:** three parallel 1 px arcs (CLAW_RADII), the head in Bone (light) or Crimson 5 (heavy),
##   the tail in Crimson 3, sweeping across the active window; in the first TRAIL_LINGER of the recovery the tail
##   catches up with the head and the trail is gone (the follow-through).

## A swing began, aimed along `aim` (unit). The player turns to face it.
signal swing_started(step: int, aim: Vector2)

## The body's centre above the feet, where the swing is aimed from.
const BODY_CENTRE := Vector2(0.0, -10.0)
const ARC_RADIUS := 13.0
## The three claw streaks, px from TRAIL_CENTRE (M14 F9).
const CLAW_RADII: Array[float] = [11.0, 13.0, 15.0]
## Where the streaks are drawn around: his chest, at the height of his raking hand (presentation only; the hitbox is
## still aimed from BODY_CENTRE). From the body's centre a swing toward the camera drew its arcs on the floor.
const TRAIL_CENTRE := Vector2(0.0, -16.0)
## Seconds of the recovery the trail lingers, its tail catching up with its head.
const TRAIL_LINGER := 0.06
## The share of the trail, from its tail, drawn in TAIL_COLOUR.
const TAIL_SHARE := 0.4
## Palette (Art Bible §3): Bone 2 and Bone 1 heads for light swings, Crimson 5 and Crimson 4 for the heavy third, a
## Crimson 3 tail on all.
const LIGHT_COLOUR := Color("#E8DCC4")
const LIGHT_OUTER := Color("#B9AE98")
const HEAVY_COLOUR := Color("#B8293D")
const HEAVY_EDGE := Color("#E04A5A")
const TAIL_COLOUR := Color("#8C1A2B")
## The claw frames: CLAW + "down" / "up" / "right", one frame per MeleeCombo phase.
const CLAW := "claw_"

## Knockback speed in px/s for the light hits and the heavy third.
@export var light_knockback: float = 90.0
@export var heavy_knockback: float = 180.0

var combo := MeleeCombo.new()

var _aim: Vector2 = Vector2.DOWN
var _activated_swing: int = 0
var _active_time: float = 0.0
## The physics frame physics_step last ran in, so _physics_process doesn't tick the combo twice.
var _stepped_frame: int = -1

@onready var _hitbox: Hitbox = $Hitbox


## Attack pressed with the current `aim`. True when a swing started now (false: buffered).
func press(aim: Vector2) -> bool:
	if combo.press():
		_begin_swing(aim)
		return true
	return false


## Advances the combo by `delta`; `aim` is used if a buffered press starts the next swing. True while a
## swing is still running.
func physics_step(delta: float, aim: Vector2) -> bool:
	_stepped_frame = Engine.get_physics_frames()
	if combo.tick(delta):
		_begin_swing(aim)
	var active: bool = combo.is_hit_active()
	if active and _activated_swing != combo.swings:
		_activated_swing = combo.swings
		_hitbox.damage = combo.damage()
		_hitbox.heavy = combo.is_heavy()
		_hitbox.knockback = heavy_knockback if combo.is_heavy() else light_knockback
		_hitbox.activate(_aim)
		_active_time = 0.0
	elif not active and _hitbox.is_active():
		_hitbox.deactivate()
	if active:
		_active_time += delta
	queue_redraw()
	return combo.is_swinging()


## Stops any swing at once and switches the hitbox off.
func cancel() -> void:
	combo.cancel()
	_hitbox.deactivate()
	queue_redraw()


func get_hitbox() -> Hitbox:
	return _hitbox


## Shows the claw frame for the swing's phase on `sprite`, facing `facing` (left is the right row mirrored). False
## when no swing runs or the frames have no claw animations (the caller shows the idle instead).
func show_figure(sprite: AnimatedSprite2D, facing: Vector2i) -> bool:
	var phase: int = combo.phase()
	if phase == MeleeCombo.PHASE_NONE or sprite.sprite_frames == null:
		return false
	var row: String = "up" if facing == Vector2i.UP else ("down" if facing == Vector2i.DOWN else "right")
	var animation := StringName(CLAW + row)
	if not sprite.sprite_frames.has_animation(animation):
		return false
	var mirrored: bool = combo.step == 2 and row != "right"  # the other hand
	sprite.self_modulate = Color.WHITE
	sprite.flip_h = (facing == Vector2i.LEFT) != mirrored
	var base := Vector2(PlayerAnimator.SPRITE_OFFSET_X.get(facing, -16.0), PlayerAnimator.SPRITE_OFFSET_Y)
	sprite.offset = base + Vector2(facing) * float(figure_shift(phase, combo.is_heavy()))
	sprite.stop()
	sprite.animation = animation
	sprite.frame = phase
	return true


## Whole pixels the figure shifts along its facing in `phase`: back in the anticipation, forward in the strike.
static func figure_shift(phase: int, heavy: bool) -> int:
	match phase:
		MeleeCombo.PHASE_ANTICIPATION:
			return -1
		MeleeCombo.PHASE_STRIKE:
			return 2 if heavy else 1
	return 0


## Which way the trail sweeps for a swing along `aim` (+1 clockwise on screen, -1 the other way), following the
## claw frames' hand: facing right it rakes from above to below (clockwise), so facing left (the mirror) the other
## way; facing down the right hand goes from the viewer's left to right and facing up from right to left (both
## anticlockwise), and the second swing of a chain mirrors those rows (the other hand), so it sweeps back.
static func sweep_sign(aim: Vector2, step: int) -> float:
	var vertical: bool = absf(aim.y) > absf(aim.x) + 0.0001  # a diagonal faces sideways, as PlayerMotion
	var base: float = 1.0 if not vertical and aim.x > 0.0 else -1.0
	return -base if vertical and step == 2 else base


## The trail's span now as [tail, head] shares of the sweep (0 to 1), or [] when none shows.
func trail_span() -> Array[float]:
	var phase: int = combo.phase()
	if phase == MeleeCombo.PHASE_STRIKE:
		var i: int = combo.step - 1
		return [0.0, clampf(_active_time / MeleeCombo.ACTIVE[i], 0.25, 1.0)]
	if phase == MeleeCombo.PHASE_FOLLOW:
		var i: int = combo.step - 1
		var since: float = combo.elapsed() - MeleeCombo.STARTUP[i] - MeleeCombo.ACTIVE[i]
		if since < TRAIL_LINGER:
			return [clampf(since / TRAIL_LINGER, 0.0, 1.0), 1.0]
	return []


func _physics_process(delta: float) -> void:
	# The reset timer runs between swings too; physics_step drives it while the player is attacking.
	if not combo.is_swinging() and _stepped_frame != Engine.get_physics_frames():
		combo.tick(delta)


func _begin_swing(aim: Vector2) -> void:
	_aim = aim if aim != Vector2.ZERO else Vector2.DOWN
	_hitbox.position = BODY_CENTRE
	_hitbox.rotation = _aim.angle()
	_hitbox.deactivate()
	swing_started.emit(combo.step, _aim)


## Three parallel claw streaks in front of Adrian (M14 F9), sweeping across the active window then catching up
## with their head (trail_span), the way the hand moves (sweep_sign); the heavy third is wider and crimson.
func _draw() -> void:
	var span: Array[float] = trail_span()
	if span.is_empty() or span[1] - span[0] <= 0.0:
		return
	var crimson: bool = combo.is_heavy()
	var half: float = deg_to_rad(75.0 if combo.is_heavy() else 55.0)
	var sign_way: float = sweep_sign(_aim, combo.step)
	var start: float = _aim.angle() - half * sign_way
	var tail: float = start + 2.0 * half * span[0] * sign_way
	var head: float = start + 2.0 * half * span[1] * sign_way
	var split: float = lerpf(tail, head, TAIL_SHARE) if span[0] <= 0.0 else tail
	for k: int in CLAW_RADII.size():
		var lead: Color = (HEAVY_EDGE if k == 1 else HEAVY_COLOUR) if crimson else (LIGHT_COLOUR if k == 1 else LIGHT_OUTER)
		if split != tail:
			draw_arc(TRAIL_CENTRE, CLAW_RADII[k], tail, split, 6, TAIL_COLOUR, 1.0)
		draw_arc(TRAIL_CENTRE, CLAW_RADII[k], split, head, 8, lead, 1.0)

class_name FeedingEmbrace
extends Node
## How feeding looks (M13 plan H6; owner decision Q-37, "mature but restrained"): a close embrace and a brief
## blood flash, no gore. A child of the player named "FeedingEmbrace"; the player starts it when a feeding
## begins. Presentation only: feeding's rules, timing, Health and its signals stay FeedingAbility's and Feedable's
## (the AudioDirector listens to those).
##
## - **The embrace:** Adrian's sprite (never his body: his feet, collision and reach stay put) draws in toward
##   the target, whole pixels at a time (`floor(v + 0.5)`, TDD §2.2), until his figure stands EMBRACE_GAP px
##   from the target's feet, over DRAW_IN_SECONDS, and holds there.
## - **The flash:** when he reaches it (the bite), the target's figure (its `Sprite`) is tinted Crimson 5 for
##   FLASH_SECONDS, a few frames. A palette colour on `self_modulate`, so the hit flash (the material) doesn't
##   fight it. Nothing left on the ground.
## - **The pose (M14, `adrian_feed.png`, `feed_<row>` in adrian_frames.tres):** frame 2 the grab (claws out) for
##   GRAB_SECONDS, frame 0 leaning in until the bite, frame 1 the bite (head bowed, no mouth, no blood: Q-37).
## - **M14 F4:** the draw-in is a snap; at the bite FeedMotes flicks a few crimson motes from the neck and draws a
##   thin stream of them into Adrian's chest while he drinks; when the drink finishes a ring of motes converges
##   into him (the gain). A cancel stops the stream at once; nothing is ever left on the ground.
## - **M14 §4C G4 (agent A2: "powerful, recognizably vampiric", vulnerable, a clean return of control):**
##   - the bite lands with a 1 px camera shake (WorldCamera.shake, so the player's shake setting applies);
##   - **the drink has a pulse:** from FIRST_GULP, every GULP_PERIOD, he shows the gulp (frame 3, the head sunk one
##     pixel more) for GULP_SECONDS and the target's figure jolts 1 px, in step with the feed sound's heartbeats;
##   - **the target drains:** from PALLOR_AT its figure is tinted Stone 5 (paler, greyer) until the drink ends;
##   - **the release** (FeedingAbility.release_seconds): when the drink finishes he lets go, his figure drawing back
##     to his feet over RELEASE_DRAW_BACK, in the release pose (frame 4: upright, head lifted, eyes lit crimson),
##     while the gain's motes gather into him. It ends with FeedingAbility's `released` (a sibling named
##     "Feeding"), or after RELEASE_FALLBACK when no feed is under way. A hit cuts it short.
## - **M14 §4D H5 (agent A2):** `bitten` at the bite and `gulped` at each gulp's start, at the target's feet, so the
##   AudioDirector plays the bite and the gulps on the frames they show (gameplay makes no audio calls); the drink's
##   end (FeedingAbility `finished`) also sends FeedMotes' restore pulse round Adrian, the visible Health cue.
## - **M14 §4G F1 (owner brief §4: "vulnerability and interruption", "victim reactions and contextual
##   presentation"):**
##   - **Interrupted:** a cancel the target notices (a blow on Adrian mid-drink) snaps the stream visibly: the
##     drawn-in strands whip away from the bite (ImpactBurst BREAK) as his figure snaps back, and `broken` goes out
##     (for a cue). A cancel nobody notices (a menu, a conversation, a transition) ends quietly, as before.
##   - **In context:** a staggered fighter seized mid-fight **struggles** in the grip (each gulp's jolt alternates
##     sides, STRUGGLE_PIXELS); an unaware guard taken from behind goes still, jolting only the one way. Same timing.
## Readable without audio: the embrace lasts exactly as long as the feed, and a cancel visibly breaks it. It runs
## on physics frames, in step with the feed (FeedingAbility counts it there).

## The bite landed (the flash), at the target's feet (global). M14 H5: the bite's cue.
signal bitten(at: Vector2)
## A gulp began (the gulp frame and the target's jolt), at the target's feet (global). M14 H5: a gulp's cue.
signal gulped(at: Vector2)
## §4G F1: a noticed cancel tore the feed off, at the target's neck (global).
signal broken(at: Vector2)

const EMBRACE_GAP := 6.0
const DRAW_IN_SECONDS := 0.08
## The grab pose shows this long from the press, then the lean until the bite.
const GRAB_SECONDS := 0.05
const FLASH_SECONDS := 0.1
## The drink's pulse (G4, `[PROPOSED]` by feel): the first gulp, the time between gulps, and how long each shows.
const FIRST_GULP := 0.3
const GULP_PERIOD := 0.22
const GULP_SECONDS := 0.09
## When the target starts to look drained, seconds into the feed.
const PALLOR_AT := 0.55
## Seconds for his figure to draw back to his feet in the release, and the release's end with no FeedingAbility.
const RELEASE_DRAW_BACK := 0.12
const RELEASE_FALLBACK := 0.3
## The bite's camera shake: whole pixels, seconds.
const BITE_SHAKE_PX := 1
const BITE_SHAKE_SECONDS := 0.1
## The pose sheet's frames: the lean, the bite, (F4) the grab, (G4) the gulp and the release.
const LEAN_FRAME := 0
const BITE_FRAME := 1
const GRAB_FRAME := 2
const GULP_FRAME := 3
const RELEASE_FRAME := 4
## Crimson 5 (Art Bible §3; the palette's brightest blood red, also the Senses rim's peak).
const FLASH_TINT := Color("#E04A5A")
## Stone 5 (Art Bible §3): the drained target.
const PALLOR_TINT := Color("#B4B8BF")
## §4G F1: a struggling target's jolt, px either way.
const STRUGGLE_PIXELS := 1
## The feeding pose's animations: POSE + "down" / "up" / "right".
const POSE := "feed_"

var _sprite: Node2D = null
var _rest: Vector2 = Vector2.ZERO
var _target: Feedable = null
var _target_visual: CanvasItem = null
var _target_tint: Color = Color.WHITE
var _target_rest: Vector2 = Vector2.ZERO
var _reach: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0
var _flashing: bool = false
var _bitten: bool = false
var _jolted: bool = false
var _gulping: bool = false
var _releasing: bool = false
var _release_age: float = 0.0
var _motes: FeedMotes = null
var _feeding: FeedingAbility = null
## §4G F1: the target struggles (a staggered fighter), and the gulps so far (the struggle alternates by them).
var _struggles: bool = false
var _gulps: int = 0


func _ready() -> void:
	set_physics_process(false)
	_feeding = get_parent().get_node_or_null(^"Feeding") as FeedingAbility if get_parent() != null else null
	if _feeding != null:
		_feeding.released.connect(_on_released)


## Starts the embrace of `target` by the figure `sprite` (a child of the feeder, at its feet). Ends any
## embrace already under way. Nothing happens without both.
func begin(sprite: Node2D, target: Feedable) -> void:
	finish()
	if sprite == null or target == null or not target.is_being_fed():
		return
	_sprite = sprite
	_rest = sprite.position
	_target = target
	var feeder := sprite.get_parent() as Node2D
	var to: Vector2 = target.global_position - feeder.global_position if feeder != null else Vector2.ZERO
	_reach = to - to.normalized() * EMBRACE_GAP if to.length() > EMBRACE_GAP else Vector2.ZERO
	var visual: CanvasItem = target.get_parent().get_node_or_null(^"Sprite") as CanvasItem
	_target_visual = visual
	_target_tint = visual.self_modulate if visual != null else Color.WHITE
	_target_rest = (visual as Node2D).position if visual is Node2D else Vector2.ZERO
	_elapsed = 0.0
	_bitten = false
	_jolted = false
	_gulping = false
	_releasing = false
	_gulps = 0
	_struggles = struggles(target)
	var location: Node = feeder.get_parent() if feeder != null else null
	_motes = FeedMotes.attach(location if location != null else self, target, sprite) if sprite != null else null
	target.fed.connect(_on_fed)
	target.feeding_cancelled.connect(_on_feeding_ended)
	target.tree_exiting.connect(_on_target_leaving)
	set_physics_process(true)


## §4G F1: whether `target` fights the grip: an enemy seized while staggered (a feed won in a fight), not one
## taken unaware.
static func struggles(target: Feedable) -> bool:
	var enemy := target.get_parent() as Enemy if target != null else null
	return enemy != null and enemy.get_state() == EnemyBrain.State.STAGGERED


## §4G F1: whether this embrace's target struggles.
func is_struggling() -> bool:
	return _target != null and _struggles


## True from the grab until the release ends.
func is_embracing() -> bool:
	return _target != null or _releasing


func is_releasing() -> bool:
	return _releasing


func is_flashing() -> bool:
	return _flashing


## Whether the target's figure shows the drained tint now.
func is_draining() -> bool:
	return _target != null and is_instance_valid(_target_visual) and _target_visual.self_modulate == PALLOR_TINT


## Shows the feeding pose on `sprite` facing `facing` (left is the right row mirrored). False when no embrace runs
## or the frames have no pose (the caller shows the idle instead).
func show_figure(sprite: AnimatedSprite2D, facing: Vector2i) -> bool:
	if not is_embracing() or sprite.sprite_frames == null:
		return false
	var row: String = "up" if facing == Vector2i.UP else ("down" if facing == Vector2i.DOWN else "right")
	var animation := StringName(POSE + row)
	if not sprite.sprite_frames.has_animation(animation):
		return false
	var count: int = sprite.sprite_frames.get_frame_count(animation)
	sprite.self_modulate = Color.WHITE
	sprite.flip_h = facing == Vector2i.LEFT
	sprite.offset = Vector2(PlayerAnimator.SPRITE_OFFSET_X.get(facing, -16.0), PlayerAnimator.SPRITE_OFFSET_Y)
	sprite.stop()
	sprite.animation = animation
	if _releasing:
		sprite.frame = RELEASE_FRAME if count > RELEASE_FRAME else LEAN_FRAME
	else:
		sprite.frame = pose_frame(_elapsed, count)
	return true


## The pose's frame `elapsed` seconds into the drink, for a sheet of `frame_count` frames (one without the grab,
## M14's two-frame sheet, leans in from the start; one without the gulp holds the bite).
static func pose_frame(elapsed: float, frame_count: int) -> int:
	if elapsed >= DRAW_IN_SECONDS:
		return GULP_FRAME if frame_count > GULP_FRAME and is_gulp(elapsed) else BITE_FRAME
	if elapsed < GRAB_SECONDS and frame_count > GRAB_FRAME:
		return GRAB_FRAME
	return LEAN_FRAME


## Whether `elapsed` seconds into the drink falls in a gulp.
static func is_gulp(elapsed: float) -> bool:
	if elapsed < FIRST_GULP:
		return false
	return fmod(elapsed - FIRST_GULP, GULP_PERIOD) < GULP_SECONDS


## The feed's motes while it runs, or null (tests, captures).
func get_motes() -> FeedMotes:
	return _motes if is_instance_valid(_motes) else null


## Puts the figure back on its feet and the target's look back; idempotent.
func finish() -> void:
	set_physics_process(false)
	_releasing = false
	_restore_target()
	if is_instance_valid(_motes):
		_motes.stop_stream()  # motes already on their way still arrive
	_motes = null
	_disconnect_target()
	if is_instance_valid(_sprite):
		_sprite.position = _rest
	_sprite = null
	_target = null
	_target_visual = null


func _physics_process(delta: float) -> void:
	if _releasing:
		_step_release(delta)
		return
	if not is_instance_valid(_target) or not is_instance_valid(_sprite) or not _target.is_being_fed():
		finish()
		return
	_elapsed += delta
	_place_figure(clampf(_elapsed / DRAW_IN_SECONDS, 0.0, 1.0))
	_set_flash(_elapsed >= DRAW_IN_SECONDS and _elapsed < DRAW_IN_SECONDS + FLASH_SECONDS)
	if _elapsed >= DRAW_IN_SECONDS and not _bitten:
		_bitten = true
		_shake()
		if is_instance_valid(_motes):
			_motes.bite()
			_motes.start_stream()
		bitten.emit(_target.global_position)
	var gulp: bool = is_gulp(_elapsed)
	if gulp and not _gulping:
		_gulps += 1
		gulped.emit(_target.global_position)
	_gulping = gulp
	_set_jolt(gulp)
	if not _flashing and _elapsed >= PALLOR_AT and is_instance_valid(_target_visual):
		_target_visual.self_modulate = PALLOR_TINT


func _step_release(delta: float) -> void:
	_release_age += delta
	if is_instance_valid(_sprite):
		_place_figure(1.0 - clampf(_release_age / RELEASE_DRAW_BACK, 0.0, 1.0))
	# Its end is FeedingAbility's `released`; without a feed under way (none, or a target finished from outside)
	# it ends by itself.
	if (_feeding == null or not _feeding.is_busy()) and _release_age >= RELEASE_FALLBACK:
		finish()


## His figure `amount` (0 at his feet, 1 at the embrace) of the way to the target, on whole pixels.
func _place_figure(amount: float) -> void:
	var drawn: Vector2 = _reach * amount
	_sprite.position = _rest + Vector2(floorf(drawn.x + 0.5), floorf(drawn.y + 0.5))


func _set_flash(on: bool) -> void:
	if on == _flashing:
		return
	_flashing = on
	if is_instance_valid(_target_visual):
		_target_visual.self_modulate = FLASH_TINT if on else _target_tint


## The target's figure jolts 1 px sideways during a gulp (whole pixels; back at its rest otherwise).
func _set_jolt(on: bool) -> void:
	if on == _jolted or not is_instance_valid(_target_visual) or not (_target_visual is Node2D):
		return
	_jolted = on
	var side: float = -1.0 if _struggles and _gulps % 2 == 0 else 1.0  # §4G F1: a fighter wrenches both ways
	(_target_visual as Node2D).position = _target_rest + (Vector2(side * STRUGGLE_PIXELS, 0.0) if on else Vector2.ZERO)


func _restore_target() -> void:
	_flashing = false
	_jolted = false
	if is_instance_valid(_target_visual):
		_target_visual.self_modulate = _target_tint
		if _target_visual is Node2D:
			(_target_visual as Node2D).position = _target_rest


func _shake() -> void:
	var camera: Camera2D = _sprite.get_viewport().get_camera_2d() if is_instance_valid(_sprite) else null
	if camera != null and camera.has_method(&"shake"):
		camera.call(&"shake", BITE_SHAKE_PX, BITE_SHAKE_SECONDS)


func _disconnect_target() -> void:
	if not is_instance_valid(_target):
		return
	if _target.fed.is_connected(_on_fed):
		_target.fed.disconnect(_on_fed)
	if _target.feeding_cancelled.is_connected(_on_feeding_ended):
		_target.feeding_cancelled.disconnect(_on_feeding_ended)
	if _target.tree_exiting.is_connected(_on_target_leaving):
		_target.tree_exiting.disconnect(_on_target_leaving)


func _on_feeding_ended(feeder: Node2D) -> void:
	if is_instance_valid(_target) and _target.last_cancel_noticed():
		_break(feeder)
	finish()


## §4G F1: the stream snaps where the bite was (only once he had bitten; before it nothing was drawn in).
func _break(feeder: Node2D) -> void:
	if not _bitten or not is_instance_valid(_sprite):
		return
	var neck: Vector2 = _target.global_position + FeedMotes.NECK
	var away: Vector2 = _target.global_position - feeder.global_position if is_instance_valid(feeder) else Vector2.RIGHT
	var location: Node = _sprite.get_parent().get_parent() if _sprite.get_parent() != null else null
	ImpactBurst.spawn(location if location != null else self, neck, away, ImpactBurst.Kind.BREAK)
	broken.emit(neck)


func _on_target_leaving() -> void:
	if not _releasing:
		finish()


## The drink finished: the gain's motes converge into him and the release begins (he lets go).
func _on_fed(_feeder: Node2D) -> void:
	if is_instance_valid(_motes):
		_motes.stop_stream()
		_motes.gather()
		_motes.pulse()
	_motes = null
	_restore_target()
	_disconnect_target()
	_target = null
	_target_visual = null
	if not is_instance_valid(_sprite):
		finish()
		return
	_releasing = true
	_release_age = 0.0


func _on_released() -> void:
	if _releasing or _target != null:
		finish()

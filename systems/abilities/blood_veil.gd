class_name BloodVeil
extends Node2D
## Blood Veil (M14 plan E1, owner R18; replaces the M8 dash and teleport): a child of the player named
## "BloodVeil", on the `dash` input action (the id is kept; the player sees "Blood Veil"). BloodVeilRules holds
## the rules; this node holds the side effects:
## - **Dissolve, travel, reform** (agent A2's frames, `veil_dissolve_<row>` and `veil_reform_<row>` in
##   adrian_frames.tres): his own sprite shows FIGURE_FRAMES by the travel's progress (a quick dissolve on frames
##   0, 2 and 4, the cloud boiling between dissolve 4 and reform 0 at CLOUD_FPS, the reform on frames 1-4 at the
##   end), while he travels to the destination BloodVeilRules found (a cast of the feet against walls only, ending
##   on free floor). A VeilMist puff is left at the start and every PUFF_SPACING px of the path. No input lock
##   beyond the travel: he is in IDLE the step it ends.
## - **The flowing mist (M14 §4C G4, agent A2):** a VeilTrail streams black-and-crimson motes behind him along the
##   path (a burst as he comes apart, a stream every few px, drifting back and up), and as the reform frames begin
##   GATHER_AT of the way along, the mist converges into where he reforms. The travel is `duration` 0.3 s (it was
##   0.22: long enough to read as mist gliding and re-forming, not a dash; the press still dissolves him that
##   frame, so it stays responsive). The cue is one synthesised take (`veil_flow.wav`): the dissolve's hiss, the
##   flow and the reform's soft thump.
## - **Through enemies and NPCs, never walls:** while mist the body masks only `world` (the path is already clear
##   of walls); after the reform it keeps not masking enemies and NPCs until the feet are clear of them, so he is
##   never stuck inside someone who stepped onto the spot.
## - **Invulnerable** while mist and for `arrival_grace` after the reform (`Health.set_invulnerable`).
## - **Free, limited by a short cooldown** (owner, M14 plan §4B F2; since §4C G3 Adrian has no Blood meter at all):
##   the cooldown is `cooldown_seconds` (2.5 s, `[PROPOSED]`) from the reform, shown as a faint ring at his feet that
##   fills, then pulses once when the veil is ready again. The press buffer keeps it responsive in a fight.
## - **AbilityStatus** (the lead's contract, plan E13): in the group `player_ability`, `get_status()` for the
##   ability bar, and `use_refused(reason)` for a press that can't veil: at once for a wall or a long
##   cooldown; for a press kept by the buffer (the cooldown's last moment, Adrian busy) only if it expires unused.
## - **The defensive window, seen (M14 §4G F1; owner brief §4 "a brief defensive window"):** when an enemy's live
##   strike reaches his Hurtbox while the veil makes him invulnerable (the travel or its arrival grace), the mist
##   visibly parts around the blow (ImpactBurst EVADE at his chest) and `evaded` goes out, once per strike. Until
##   then a dodged blow passed with no sign it had been dodged.

## He dissolved at `from` and will reform at `to` (global pixels). The audio cue's signal.
signal veiled(from: Vector2, to: Vector2)
## He reformed at `at` (global pixels).
signal reformed(at: Vector2)
## M14 §4G F1: a blow passed through the mist (or the grace after it) at `at` (global pixels) and did nothing.
signal evaded(at: Vector2)
## A press that couldn't veil (AbilityStatus.REASON_*).
signal use_refused(reason: StringName)

const INVULNERABILITY := &"blood_veil"
## What the destination must not overlap: walls, NPCs and enemies (the player body's own mask).
const BLOCKING := CombatLayers.PLAYER_BODY_MASK
## The body's mask while mist and until the feet are clear after the reform.
const MIST_MASK := CombatLayers.WORLD
## What the feet must be clear of before the body collides with people again.
const PEOPLE := CombatLayers.ENEMY | CombatLayers.NPC
## The figure by the travel's progress: [shown until this progress, sheet ("d" dissolve, "r" reform, "c" the
## boiling cloud), frame]. [PROPOSED] by feel, fractions of the travel (0.3 s since G4: dissolve about 0.07 s,
## cloud about 0.1 s, reform about 0.14 s).
const FIGURE_FRAMES: Array[Array] = [
	[0.1, "d", 0], [0.22, "d", 2], [0.55, "c", 4], [0.68, "r", 1], [0.8, "r", 2], [0.9, "r", 3], [1.01, "r", 4],
]
const CLOUD_FPS := 15.0
const DISSOLVE := "veil_dissolve_"
const REFORM := "veil_reform_"
## A mist puff every this many px along the path (A2: 16-24), at the feet.
const PUFF_SPACING := 20.0
## The mist starts gathering into the reform at this fraction of the travel (the cloud's end in FIGURE_FRAMES).
const GATHER_AT := 0.55
## Seconds the ready pulse shows when the cooldown ends.
const READY_PULSE := 0.25
## The cooldown ring: an ellipse of RING_POINTS whole pixels around the feet.
const RING_RADIUS := Vector2(7.0, 3.0)
const RING_POINTS := 16
## Palette (Art Bible §3): Crimson 3 for the filling ring (Crimson 2 vanished on the dark floor in the M14
## capture), Crimson 4 for the pulse.
const RING_COLOUR := Color("#8C1A2B")
const PULSE_COLOUR := Color("#B8293D")
## §4G F1: where a dodged blow parts the mist, above his feet (his chest).
const EVADE_AT := Vector2(0.0, -12.0)

@export var distance: float = 72.0
@export var duration: float = 0.3
@export var min_duration: float = 0.1
@export var cooldown_seconds: float = 2.5
@export var min_distance: float = 4.0
@export var buffer_seconds: float = 0.15
@export var arrival_grace: float = 0.1
## Its place on the ability bar.
@export var hud_order: int = 2

var rules := BloodVeilRules.new()

var _body: CharacterBody2D
var _feet: CollisionShape2D
var _health: Health
var _sprite: AnimatedSprite2D
var _ghosting: bool = false
var _puff_from: Vector2 = Vector2.ZERO
var _trail: VeilTrail = null
var _gathered: bool = false
## Why a kept press will be refused if the buffer runs out unused (REASON_NONE: nothing pending).
var _pending: StringName = AbilityStatus.REASON_NONE
var _grace_left: float = 0.0
var _pulse_left: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	_body = get_parent() as CharacterBody2D
	_feet = _body.get_node_or_null(^"FeetShape") as CollisionShape2D
	_health = _body.get_node_or_null(^"Health") as Health
	_sprite = _body.get_node_or_null(^"Sprite") as AnimatedSprite2D
	var hurtbox := _body.get_node_or_null(^"Hurtbox") as Hurtbox
	if hurtbox != null:
		hurtbox.evaded.connect(_on_evaded)
	add_to_group(AbilityStatus.GROUP)
	_sync_tuning()


## A press of the veil's action, `can_act` when Adrian's state allows a veil now. It is kept for `buffer_seconds`
## (the player tries it every frame) unless it could never start in time: then it is refused at once.
func press(can_act: bool = true, aim: Vector2 = Vector2.ZERO) -> void:
	rules.press()
	_pending = AbilityStatus.REASON_BUSY
	if not can_act:
		return
	var reason: StringName = refusal_reason(aim)
	if reason == AbilityStatus.REASON_COOLDOWN and rules.cooldown.remaining() <= buffer_seconds:
		_pending = reason  # it may still veil when the cooldown ends
	elif reason != AbilityStatus.REASON_NONE:
		_refuse(reason)


## Why a veil along `aim` can't start now, or REASON_NONE.
func refusal_reason(aim: Vector2) -> StringName:
	if not rules.can_start():
		return AbilityStatus.REASON_COOLDOWN
	if not BloodVeilRules.has_destination(find_destination(aim)):
		return AbilityStatus.REASON_BLOCKED
	return AbilityStatus.REASON_NONE


## What the ability bar shows (AbilityStatus contract).
func get_status() -> AbilityStatus:
	var status := AbilityStatus.new()
	status.id = &"blood_veil"
	status.display_name = tr("Blood Veil")
	status.action = &"dash"
	status.cooldown_total = cooldown_seconds
	status.cooldown_left = rules.cooldown.remaining()
	status.active = rules.is_travelling()
	status.summary = tr("Dissolve into mist and reform a short way off, through enemies but not walls; unharmed while mist. Free; a short cooldown.")
	if rules.is_travelling() or not rules.cooldown.is_ready():
		status.unavailable_reason = AbilityStatus.REASON_COOLDOWN
	elif _body.has_method(&"is_input_enabled") and not bool(_body.call(&"is_input_enabled")):
		status.unavailable_reason = AbilityStatus.REASON_BUSY
	return status


func is_pressed() -> bool:
	return rules.is_pressed()


func is_travelling() -> bool:
	return rules.is_travelling()


func is_ready() -> bool:
	return rules.can_start()


## Where a veil along `aim` would end now, or BloodVeilRules.NONE.
func find_destination(aim: Vector2) -> Vector2:
	if aim == Vector2.ZERO or _feet == null:
		return BloodVeilRules.NONE
	var start: Vector2 = _body.global_position
	var reach: float = BodyQuery.free_distance(_body, _feet, aim.normalized() * distance, CombatLayers.WORLD)
	var is_free := func(spot: Vector2) -> bool:
		return not BodyQuery.overlaps(_body, _feet, spot - start, BLOCKING)
	return BloodVeilRules.destination(start, aim, reach, min_distance, is_free)


## Dissolves along `aim` if a press is waiting, the cooldown is over and there is free floor to reach. True when
## the travel began.
func try_start(aim: Vector2) -> bool:
	_sync_tuning()
	if not rules.is_pressed() or not rules.can_start():
		return false
	var from: Vector2 = _body.global_position
	var to: Vector2 = find_destination(aim)
	if not BloodVeilRules.has_destination(to):
		return false
	rules.start(from, to, distance)
	_pending = AbilityStatus.REASON_NONE
	_end_invulnerability()
	if _health != null:
		_health.set_invulnerable(INVULNERABILITY, true)
	_body.collision_mask = MIST_MASK
	_ghosting = true
	_pulse_left = 0.0
	_puff(from)
	_start_trail(from, rules.target())
	veiled.emit(from, rules.target())
	return true


## One physics step of the travel: where the body is now (global). Reforms in the step that ends it.
func travel_step(delta: float) -> Vector2:
	var at: Vector2 = rules.step(delta)
	if at.distance_to(_puff_from) >= PUFF_SPACING:
		_puff(_puff_from + (at - _puff_from).normalized() * PUFF_SPACING)
	if is_instance_valid(_trail):
		_trail.follow(at)
		if not _gathered and (rules.progress() >= GATHER_AT or not rules.is_travelling()):
			_gathered = true
			var left: float = (1.0 - rules.progress()) * rules.travel_seconds() if rules.is_travelling() else 0.0
			_trail.gather(rules.target(), left + VeilTrail.GATHER_OVERRUN)
	if not rules.is_travelling():
		_reform()
	return at


## Shows the veil's figure on `sprite` for the travel's progress, facing `facing`. False when no travel runs or
## the frames have no veil animations (the caller shows the walk instead).
func show_figure(sprite: AnimatedSprite2D, facing: Vector2i) -> bool:
	if not rules.is_travelling() or sprite.sprite_frames == null:
		return false
	var row: String = "up" if facing == Vector2i.UP else ("down" if facing == Vector2i.DOWN else "right")
	var shown: Array = figure_frame(rules.progress(), _time)
	var animation := StringName((DISSOLVE if shown[0] == "d" else REFORM) + row)
	if not sprite.sprite_frames.has_animation(animation):
		return false
	sprite.self_modulate = Color.WHITE
	sprite.flip_h = facing == Vector2i.LEFT
	sprite.offset = Vector2(PlayerAnimator.SPRITE_OFFSET_X.get(facing, -16.0), PlayerAnimator.SPRITE_OFFSET_Y)
	sprite.stop()
	sprite.animation = animation
	sprite.frame = shown[1] as int
	return true


## The sheet ("d" or "r") and frame for `progress` (0 to 1) of a travel, `time` seconds into the scene (the
## cloud's boil alternates dissolve 4 and reform 0).
static func figure_frame(progress: float, time: float) -> Array:
	for entry: Array in FIGURE_FRAMES:
		if progress < float(entry[0]):
			if entry[1] == "c":
				return ["d", 4] if floori(time * CLOUD_FPS) % 2 == 0 else ["r", 0]
			return [entry[1], entry[2]]
	return ["r", 4]


## Ends a travel at once where he is (a block, a placement, death), with no grace.
func cancel() -> void:
	_release_trail()
	rules.cancel()
	_pending = AbilityStatus.REASON_NONE
	_end_invulnerability()


func _physics_process(delta: float) -> void:
	_time += delta
	var was_ready: bool = rules.cooldown.is_ready()
	rules.tick(delta)
	if _pending != AbilityStatus.REASON_NONE and not rules.is_pressed() and not rules.is_travelling():
		_refuse(_expiry_reason())  # the kept press ran out unused
	if not was_ready and rules.cooldown.is_ready() and not rules.is_travelling():
		_pulse_left = READY_PULSE
	elif _pulse_left > 0.0:
		_pulse_left = maxf(0.0, _pulse_left - delta)
	if _grace_left > 0.0:
		_grace_left -= delta
		if _grace_left <= 0.0:
			_end_invulnerability()
	if _ghosting and not rules.is_travelling():
		if _feet == null or not BodyQuery.overlaps(_body, _feet, Vector2.ZERO, PEOPLE):
			_ghosting = false
			_body.collision_mask = CombatLayers.PLAYER_BODY_MASK
	queue_redraw()


func _reform() -> void:
	if _health != null and arrival_grace > 0.0:
		_grace_left = arrival_grace
	else:
		_end_invulnerability()
	_release_trail()
	reformed.emit(rules.target())


## Whether the veil is what makes him invulnerable now (the travel or its arrival grace).
func is_shielding() -> bool:
	return _health != null and INVULNERABILITY in _health.invulnerable_reasons()


func _on_evaded(info: DamageInfo) -> void:
	if not is_shielding():
		return
	var at: Vector2 = _body.global_position + EVADE_AT
	var location: Node = _body.get_parent()
	if location != null:
		ImpactBurst.spawn(location, at, info.direction if info != null else Vector2.ZERO, ImpactBurst.Kind.EVADE)
	evaded.emit(BloodVeilRules.whole_pixels(at))


func _end_invulnerability() -> void:
	_grace_left = 0.0
	if _health != null:
		_health.set_invulnerable(INVULNERABILITY, false)


## Why a kept press ran out: what still stands in the way, else why it was kept (Adrian busy).
func _expiry_reason() -> StringName:
	if not rules.can_start():
		return AbilityStatus.REASON_COOLDOWN
	return _pending


func _refuse(reason: StringName) -> void:
	rules.clear_press()
	_pending = AbilityStatus.REASON_NONE
	use_refused.emit(reason)


## A mist puff at `at` (global feet), left in the location.
func _puff(at: Vector2) -> void:
	_puff_from = at
	var location: Node = _body.get_parent()
	if location != null:
		VeilMist.spawn(location, at)


## The flowing mist of a veil from `from` to `to` (global feet), in the location.
func _start_trail(from: Vector2, to: Vector2) -> void:
	_release_trail()
	var location: Node = _body.get_parent()
	if location == null:
		return
	_trail = VeilTrail.spawn(location)
	_trail.burst(from, to - from)
	_gathered = false


## The mist under way, or null (tests, captures).
func get_trail() -> VeilTrail:
	return _trail if is_instance_valid(_trail) else null


func _release_trail() -> void:
	if is_instance_valid(_trail):
		_trail.release()
	_trail = null


func _sync_tuning() -> void:
	rules.duration = duration
	rules.min_duration = min_duration
	rules.buffer_seconds = buffer_seconds
	rules.cooldown.seconds = cooldown_seconds


## How many of the cooldown ring's RING_POINTS show now: filling while the cooldown runs, all of them during the
## ready pulse, none otherwise.
func ring_points() -> int:
	if rules.is_travelling():
		return 0
	if not rules.cooldown.is_ready():
		var filled: float = 1.0 - rules.cooldown.remaining() / maxf(rules.cooldown.seconds, 0.001)
		return clampi(floori(filled * RING_POINTS), 0, RING_POINTS)
	return RING_POINTS if _pulse_left > 0.0 else 0


func ring_colour() -> Color:
	return PULSE_COLOUR if rules.cooldown.is_ready() else RING_COLOUR


func _draw() -> void:
	var colour: Color = ring_colour()
	for i: int in ring_points():
		var angle: float = PI * 0.5 + TAU * float(i) / RING_POINTS  # from the front, clockwise
		var at := Vector2(cos(angle) * RING_RADIUS.x, sin(angle) * RING_RADIUS.y)
		draw_rect(Rect2(BloodVeilRules.whole_pixels(at), Vector2.ONE), colour)

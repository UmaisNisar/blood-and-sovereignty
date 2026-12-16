class_name Player
extends CharacterBody2D
## Adrian in the world: 8-direction movement with keyboard or stick, 4-direction facing, animation chosen
## by state and facing, and (M8) combat. TDD §9 "Player"; M4 plan D6; M8 plan D5–D7, D14. The movement
## rules are in PlayerMotion; interaction is the child Interactor's; combat is in child components (Melee,
## BloodVeil, Feeding, FeedingEmbrace, TakedownCue) and their pure rules (M14 §4C G2: Blood Bolt, Blood Frenzy and
## Predatory Grasp were removed from play; the ABILITY state stays in the enum so the state ids stay stable). This
## script is the state machine that runs them, and the glue to Health and the EventBus. M14 (plan E1): Blood Veil
## replaced the dash and the M8 teleport;
## it keeps the dash's input action (`dash`) and state (DASH), so the ids other systems read stay stable.
## The node's origin is at Adrian's feet (Art Bible §5.1), so y-sorting under a location's `Sorted` node
## works by feet. Member of the group GROUP.

## INTERACTING: control is held elsewhere (an inspect notice, a scene transition); no movement, idle pose.
## The combat states (M8) are appended so the M4 values stay. DASH is Blood Veil's travel (M14). DEAD holds
## until revive().
enum State { IDLE, MOVE, INTERACTING, DASH, ATTACK, ABILITY, FEED, HURT, DEAD }

## Allowed state changes. INTERACTING always hands control back through IDLE; DEAD only leaves to IDLE.
## Any live state can be blocked (INTERACTING) or die.
const TRANSITIONS: Dictionary[State, Array] = {
	State.IDLE: [State.MOVE, State.INTERACTING, State.DASH, State.ATTACK, State.ABILITY, State.FEED,
			State.HURT, State.DEAD],
	State.MOVE: [State.IDLE, State.INTERACTING, State.DASH, State.ATTACK, State.ABILITY, State.FEED,
			State.HURT, State.DEAD],
	State.INTERACTING: [State.IDLE, State.DEAD],
	State.DASH: [State.IDLE, State.INTERACTING, State.DEAD],
	State.ATTACK: [State.IDLE, State.INTERACTING, State.DASH, State.HURT, State.DEAD],
	State.ABILITY: [State.IDLE, State.INTERACTING, State.HURT, State.DEAD],
	State.FEED: [State.IDLE, State.INTERACTING, State.HURT, State.DEAD],
	State.HURT: [State.IDLE, State.INTERACTING, State.DEAD],
	State.DEAD: [State.IDLE],
}
## The states in which movement input steers and combat actions may start.
const FREE_STATES: Array[State] = [State.IDLE, State.MOVE]

const GROUP := &"player"
const ATTACK_ACTION := &"attack"
const DASH_ACTION := &"dash"
const FEED_ACTION := &"feed"
## M14 QA (S4): how long a feed pressed during a swing is kept for the moment the swing ends.
const FEED_KEEP_MSEC := 400
## The input block held while dead (M8 plan D10).
const DEAD_BLOCK := &"dead"
## Health's invulnerability reason while any other block is held (M8 plan D14).
const BLOCKED := &"blocked"

## Top speed in px/s. 56 px/s, the speed of the owner-approved M3 scene with this walk cycle (M4 plan,
## lead decision). For reference: the feet are 9 px apart at each contact frame and there are two steps
## per 6-frame cycle at 10 fps, so a skate-free walk would be 30 px/s, which crosses the screen in about
## 21 s and plays sluggishly. The planted feet slide a little at 56; a longer-stride walk or a run cycle
## would remove that. Tuned by eye in the owner's play check.
@export var max_speed: float = 56.0
## px/s². Reaches the 56 px/s top speed in 0.075 s (about 4 frames at 60 fps): responsive, without a
## visible pop.
@export var acceleration: float = 750.0
## px/s². Stops from 56 px/s in 0.05 s (3 frames), sliding about 1.4 px.
@export var deceleration: float = 1120.0
## See PlayerMotion.facing_hysteresis_degrees.
@export_range(0.0, 44.0) var facing_hysteresis_degrees: float = 15.0
## Seconds of hitstun after a hit (M8 plan D5); the knockback decelerates at `deceleration`.
@export var hurt_seconds: float = 0.2

## The way the player faces: one of Vector2i.DOWN, UP, LEFT, RIGHT.
var facing: Vector2i = Vector2i.DOWN

## Why control is currently blocked, for example &"transition" or &"inspect". Several can hold at once;
## control returns only when all are released.
var _input_blocks: Dictionary[StringName, bool] = {}
var _motion: PlayerMotion = PlayerMotion.new()
var _state: State = State.IDLE
## Until when (Time.get_ticks_msec) a feed pressed during a swing still counts; 0: none kept.
var _feed_kept_until_msec: int = 0
var _aim: Vector2 = Vector2.DOWN
## Time left in ABILITY or HURT.
var _action_left: float = 0.0

@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _feet: CollisionShape2D = $FeetShape
@onready var _health: Health = $Health
@onready var _melee: PlayerMelee = $Melee
@onready var _veil: BloodVeil = $BloodVeil
@onready var _feeding: FeedingAbility = $Feeding
## M13 (Q-37): how feeding looks; it ends itself with the feeding.
@onready var _embrace: FeedingEmbrace = $FeedingEmbrace


func _enter_tree() -> void:
	add_to_group(GROUP)
	if is_node_ready():
		_send_health()  # a later arrival (a location change re-parents the player)


func _ready() -> void:
	_health.changed.connect(func(_current: int, _maximum: int) -> void: _send_health())
	_health.damaged.connect(_on_damaged)
	_health.died.connect(_on_died)
	_melee.swing_started.connect(_on_swing_started)
	_refresh_blocked()
	_update_animation()
	_send_health()


func _physics_process(delta: float) -> void:
	_sync_tuning()
	var input_on: bool = is_input_enabled()
	var direction: Vector2 = _motion.direction_from(PlayerMotion.read_raw_input()) if input_on else Vector2.ZERO
	_aim = PlayerAim.aim_for(direction, facing)
	if input_on:
		_read_combat_input()
	if _state == State.DASH:
		# The veil places the body itself along a path already clear of walls: no slide, no depenetration.
		velocity = Vector2.ZERO
		global_position = _veil.travel_step(delta)
	else:
		if _state in FREE_STATES or _state == State.INTERACTING:
			facing = _motion.facing_for(direction, facing)
			velocity = _motion.step_velocity(velocity, direction, delta)
		else:
			velocity = _motion.step_velocity(velocity, Vector2.ZERO, delta)
		move_and_slide()
	_step_action(delta, input_on)
	if _state in FREE_STATES or _state == State.INTERACTING:
		var moving: bool = direction != Vector2.ZERO or velocity != Vector2.ZERO
		_set_state(next_state(_state, input_on, moving))
	_update_animation()


## Puts the player's feet at `feet_position` (in the parent's coordinates), facing `new_facing`, idle and
## with no leftover velocity. Used by SceneRouter on arrival. A running action stops; DEAD stays DEAD.
func place_at(feet_position: Vector2, new_facing: Vector2i) -> void:
	position = feet_position
	facing = new_facing
	velocity = Vector2.ZERO
	if _state != State.DEAD:
		_interrupt(false)
		_set_state(next_state(_state, is_input_enabled(), false))
	_update_animation()


## Blocks movement, interaction and combat for `reason`; the player stops at once and shows the idle pose
## (or stays DEAD), and is invulnerable while any block but DEAD_BLOCK is held (M8 plan D14).
func block_input(reason: StringName) -> void:
	_input_blocks[reason] = true
	velocity = Vector2.ZERO
	if _state != State.DEAD:
		_interrupt(false)
		_set_state(State.INTERACTING)
	_refresh_blocked()
	_update_animation()


## Releases the block held for `reason`. Releasing a reason that isn't held does nothing.
func unblock_input(reason: StringName) -> void:
	_input_blocks.erase(reason)
	_refresh_blocked()


func is_input_enabled() -> bool:
	return _input_blocks.is_empty()


## The current state (read-only; for tests and debug display).
func get_state() -> State:
	return _state


func get_health() -> Health:
	return _health


func get_feet_shape() -> CollisionShape2D:
	return _feet


## The unit aim of attacks and abilities: the held movement direction (8 ways), otherwise the facing.
func get_aim() -> Vector2:
	return _aim


func is_dead() -> bool:
	return _state == State.DEAD or (_health != null and _health.is_dead())


## Whether enemies may notice, chase and hit him (M8 plan D14): alive and not blocked.
func is_targetable() -> bool:
	return not is_dead() and is_input_enabled()


## Full Health and the DEAD_BLOCK released; from DEAD, back to IDLE with the normal look (Main's respawn).
func revive() -> void:
	_health.restore_full()
	_input_blocks.erase(DEAD_BLOCK)
	_refresh_blocked()
	if _state == State.DEAD:
		velocity = Vector2.ZERO
		_set_state(State.IDLE)
	_update_animation()


## The state to be in next, for the non-combat states. A wanted state that isn't an allowed change from
## `current` (INTERACTING to MOVE) passes through IDLE for one frame.
static func next_state(current: State, input_enabled: bool, moving: bool) -> State:
	var wanted: State = State.IDLE
	if not input_enabled:
		wanted = State.INTERACTING
	elif moving:
		wanted = State.MOVE
	if wanted == current or wanted in TRANSITIONS[current]:
		return wanted
	return State.IDLE


func _set_state(new_state: State) -> void:
	if new_state == _state:
		return
	assert(new_state in TRANSITIONS[_state], "Player: no transition %s -> %s" % [_state, new_state])
	_state = new_state


## Starts at most one action per frame, in priority order: Blood Veil (also out of a swing; a press is kept for
## a moment, so one made during another action or at the end of the cooldown still counts), attack (buffered
## during a swing), feeding.
func _read_combat_input() -> void:
	var free: bool = _state in FREE_STATES
	var can_veil: bool = free or _state == State.ATTACK
	if not free and _state != State.ATTACK:
		_refuse_busy()
	if Input.is_action_just_pressed(DASH_ACTION):
		_veil.press(can_veil, _aim)
	if can_veil and _veil.is_pressed() and _veil.try_start(_aim):
		_melee.cancel()
		_face(_aim)
		_set_state(State.DASH)
	elif _state == State.ATTACK and Input.is_action_just_pressed(ATTACK_ACTION):
		_melee.press(_aim)
	elif not free:
		# M14 QA (S4): a feed pressed during a swing is kept for a moment and taken when the swing ends, so F at the
		# end of a combo is never lost.
		if _state == State.ATTACK and Input.is_action_just_pressed(FEED_ACTION):
			_feed_kept_until_msec = Time.get_ticks_msec() + FEED_KEEP_MSEC
		return
	elif Input.is_action_just_pressed(ATTACK_ACTION):
		_melee.press(_aim)
		_set_state(State.ATTACK)
	elif _take_feed_press() and _feeding.begin(self, _health):
		velocity = Vector2.ZERO
		_face(_feeding.get_target().global_position - global_position)
		_set_state(State.FEED)
		_embrace.begin(_sprite, _feeding.get_target())


## A feed press this frame, or one kept from the end of a swing (FEED_KEEP_MSEC); taking it clears the kept one.
func _take_feed_press() -> bool:
	var kept: bool = Time.get_ticks_msec() < _feed_kept_until_msec
	_feed_kept_until_msec = 0
	return kept or Input.is_action_just_pressed(FEED_ACTION)


## Advances the running action and returns to IDLE when it ends.
## M14 (AbilityStatus contract): a press of feeding, which needs Adrian free, while he is hurt, veiled or already
## feeding, is refused as busy (in a swing it is simply not taken, as before).
func _refuse_busy() -> void:
	if Input.is_action_just_pressed(FEED_ACTION) and _state != State.FEED:
		_feeding.use_refused.emit(AbilityStatus.REASON_BUSY)


func _step_action(delta: float, _input_on: bool) -> void:
	var done: bool = false
	match _state:
		State.DASH:
			done = not _veil.is_travelling()
		State.ATTACK:
			done = not _melee.physics_step(delta, _aim)
		State.FEED:
			# M14 F4: one press commits to the short feed; a hit or an input block still ends it.
			velocity = Vector2.ZERO
			done = _feeding.step(delta, global_position) != FeedingAbility.Result.RUNNING
		State.ABILITY, State.HURT:
			_action_left -= delta
			done = _action_left <= 0.0
	if done:
		_set_state(State.IDLE)


## Stops every running action: the swing, the veil (and a buffered press), the feeding. `noticed` false when the cause is outside the
## fight (an input block, a placement), so a target fed on doesn't take the cancel as being noticed.
func _interrupt(noticed: bool = true) -> void:
	if not is_node_ready():
		return  # nothing can be running before _ready
	_melee.cancel()
	_veil.cancel()
	_feeding.cancel(noticed)


func _on_swing_started(_step_number: int, aim: Vector2) -> void:
	_face(aim)


func _on_damaged(info: DamageInfo, _taken: int) -> void:
	if _state == State.DEAD or not (_state == State.HURT or State.HURT in TRANSITIONS[_state]):
		return
	_interrupt()
	velocity = info.direction * info.knockback
	_action_left = hurt_seconds
	_set_state(State.HURT)


func _on_died(_info: DamageInfo) -> void:
	if _state == State.DEAD:
		return
	_interrupt()
	_set_state(State.DEAD)
	_input_blocks[DEAD_BLOCK] = true
	_refresh_blocked()
	_update_animation()
	EventBus.player_died.emit()


func _refresh_blocked() -> void:
	if _health == null:
		return
	var blocked: bool = false
	for reason: StringName in _input_blocks:
		blocked = blocked or reason != DEAD_BLOCK
	_health.set_invulnerable(BLOCKED, blocked)


func _send_health() -> void:
	EventBus.player_health_changed.emit(_health.current, _health.maximum)


## Faces the 4-way direction nearest `direction` (no hysteresis: an action turns him at once).
func _face(direction: Vector2) -> void:
	facing = _motion.facing_for(direction, Vector2i.ZERO) if direction != Vector2.ZERO else facing


func _sync_tuning() -> void:
	_motion.max_speed = max_speed
	_motion.acceleration = acceleration
	_motion.deceleration = deceleration
	_motion.facing_hysteresis_degrees = facing_hysteresis_degrees
	_motion.dead_zone = PlayerMotion.input_map_dead_zone()


## Blood Veil's frames while it travels (DASH); walk in MOVE (and DASH if the frames have no veil); idle otherwise.
func _update_animation() -> void:
	if _sprite == null:
		return  # place_at or block_input before the node entered the tree; _ready catches up.
	if _state == State.DASH and _veil.show_figure(_sprite, facing):
		return  # the veil's dissolve, cloud and reform frames
	if _state == State.FEED and _embrace.show_figure(_sprite, facing):
		return  # M14: the feeding pose
	if _state == State.ATTACK and _melee.show_figure(_sprite, facing):
		return  # M14 F9: the claw-slash frames, by the swing's phase
	PlayerAnimator.update(_sprite, _state == State.MOVE or _state == State.DASH, facing, _state == State.DEAD)

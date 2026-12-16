class_name Enemy
extends CharacterBody2D
## A demo melee enemy (M8 plan D11; TDD §9 "Enemies"): the **brawler**, a human greybox figure with no family
## and no name (D1, demo and non-canon). `brawler.tscn` is this script as it is; `guard.tscn` extends it with a
## stealth front-end (`Guard`, D12). Origin at the feet, like the player and the NPCs.
##
## The decisions live in `EnemyBrain` (pure, table-tested); this node perceives, feeds the brain and applies
## what it decides: movement, the strike hitbox, the look, the Senses tell, feeding and defeat.
##
## Built from `brawler.tscn`: a body on layer `enemy` with mask `world | player | enemy` and a feet capsule
## like the NPCs'; `Sprite` (the greybox pose, drawn by EnemyLook), `Telegraph`, `Health` (50), `Hurtbox`
## (hit by `player_hit`, flashes the sprite), `AttackHitbox` (`enemy_hit`, 15 damage) and `Feedable`.
##
## - **Wind-up** (Art Bible §7): a raised-arm pose plus a 1 px outline of the strike area, readable without
##   Enhanced Senses. With Senses on, the wind-up and a stagger also get the approved crimson rim (D6),
##   through EnemyVisuals.
## - **The strike** goes one of four ways (toward the player when the wind-up began) and is one swing, so it
##   hits a hurtbox once.
## - **The player** is the node in group `&"player"`. While `is_targetable()` is false (D14) the enemy
##   doesn't aggro or attack. A player without that method counts as targetable.
## - **Line of sight** is a ray between the two feet against `world` only (D3).
## - **Defeated:** the lying pose; body, hurtbox and hitbox off; out of every group but BODY_GROUP (M14 G8: a body a
##   guard can find); `defeated` sent once. It stays until its location reloads: nothing about enemies is saved (D9).
## - **Noise (M14 G8):** a hit it takes, its fall in a fight and a cancelled feed's cry carry `hit_noise_radius`,
##   `fall_noise_radius` and `cry_noise_radius` to the guards (EnemyNoise). A feed that finishes is silent: the
##   stealth takedown stays quiet.
## - **Staying down (M14, anti-farming):** with `absent_when_flag` set and held by GameState when it enters the
##   tree, it is freed at once: it never thinks, perceives, joins `enemies` or stays in the feedable group. A flag
##   set while the scene runs changes nothing (it is already defeated or fed). A checkpoint load restores the flags,
##   so enemies come back exactly as they were at the save (fail forward).
## - **Hit reaction (M14 F9):** every hit it survives flinches it (EnemyVisuals.flinch along the blow: the framed
##   `interrupted` jolt over an idle or walking figure, else a 2 px recoil), on top of the knockback it always had.
## - **Feeding amount (M14):** `feed_health_gain` passes to its Feedable; -1 keeps its default. (G3: Adrian has no
##   Blood any more, so `feed_blood_gain` is gone.)
## - **Stance (M14 plan E10):** each frame its EnemyStance (from the brain; a guard adds its alert) goes to
##   EnemyVisuals (posture) and, for a brawler, to its AwarenessRing (the reach it notices Adrian within, and the
##   "?" / "!" glyph). Presentation only: what it notices is unchanged.

## - **§4G F1 (owner brief §4, combat feel):** each hit it takes says what it did (`DamageInfo.outcome`: a flinch, a
##   heavy hit's interruption, the stagger, the kill) before `EventBus.hit_landed` goes out, so the feedback differs
##   by outcome. After its strike, the opening (the brain's RECOVER) shows as the spent strike (EnemyVisuals.OPEN,
##   with the Senses tell); the wind-up's last moment and the strike's contact show on the telegraph. It goes down
##   two ways (EnemyFallLook): **killed**, thrown along the killing blow; **drained** by a feed, sagging where it
##   stood, pale and breathing (incapacitated, not dead). `fell` marks the landing; `get_down_kind` tells F4's
##   guards which body they found.

## Sent once, when it is defeated (0 Health or fed on).
signal defeated
## §4G F1: its body reached the ground after a defeat: `drained` true for a feed's victim, false for a death.
signal fell(drained: bool)
## The applied state changed (tests, presentation).
signal state_changed(state: EnemyBrain.State)

const GROUP := &"enemies"
## M14 G8: a defeated enemy lying where it fell, until its location reloads (what GuardAwareness looks for).
const BODY_GROUP := &"enemy_bodies"
## D13: in the fight. The debug combat clock counts while this group is not empty.
const ENGAGED_GROUP := &"enemies_engaged"
const PLAYER_GROUP := &"player"
## The centre of the feet capsule: rays start and end here.
const FEET_CENTRE := Vector2(0.0, -3.0)
## The strike area: a STRIKE_SIZE square, STRIKE_REACH px from the chest along the strike's direction.
const STRIKE_ANCHOR := Vector2(0.0, -8.0)
const STRIKE_REACH := 14.0
const STRIKE_SIZE := Vector2i(16, 16)
## §4G F1: how it went down (get_down_kind).
const DOWN_NONE := &""
const DOWN_DEAD := &"dead"
const DOWN_DRAINED := &"drained"

## The consequence feeding on it applies (`csq_…`, D7); passed to the Feedable. Empty: nothing recorded.
@export var feed_consequence: StringName = &""
## M14: while GameState holds this flag (`flag_…`), the enemy is absent: freed as it enters the tree. Set by the
## world builder; keep the name stable. Empty: always present.
@export var absent_when_flag: StringName = &""
## M14: the Health feeding on it gives (its Feedable's health_gain); -1 keeps the default.
@export var feed_health_gain: int = -1
## The consequence a defeat in combat applies (`csq_…`, M9 review W1), through GameState.apply_consequence.
## Not applied when it is fed on: feeding records feed_consequence instead. Empty: nothing recorded.
@export var defeat_consequence: StringName = &""
## px/s, chasing and going home (Adrian walks at 56).
@export var speed: float = 40.0
@export var aggro_range: float = 96.0
## How far from home it follows before giving up and going back.
@export var leash_range: float = 200.0
## Feet to feet: closer than this, it winds up.
@export var attack_range: float = 18.0
@export var wind_up_seconds: float = 0.55
@export var strike_seconds: float = 0.1
## The punish window after a strike.
@export var recover_seconds: float = 0.6
## The hitstun of a heavy hit.
@export var hurt_seconds: float = 0.25
@export var stagger_seconds: float = 2.5
## The first hit that leaves this much Health or less staggers it.
@export var stagger_health: int = 15
## px/s² a knockback slows by.
@export var knockback_deceleration: float = 900.0
## M14 G8: how far (px, feet to feet; a wall halves it) a hit it takes, its fall in a fight and a cancelled feed's
## cry carry to the guards. 0: silent.
@export var hit_noise_radius: float = 96.0
@export var fall_noise_radius: float = 80.0
@export var cry_noise_radius: float = 128.0
## Greybox colours, from the palette (Art Bible §3), unlike the NPCs' greys: Skin start 3 head and hands,
## Wood 3 body.
@export var head_colour: Color = Color("#A06A4A")
@export var body_colour: Color = Color("#6B4636")
@export var hand_colour: Color = Color("#A06A4A")
## Optional art (M13 plan H7): idle and walk by facing, like Adrian's `adrian_frames.tres` (EnemyVisuals,
## ActorFrames). Null: the greybox figure in the colours above, exactly as before. Set by the world builder.
@export var frames: SpriteFrames = null

## The way it faces (unit). The sprite is flipped when it faces left.
var facing: Vector2 = Vector2.DOWN

var _brain: EnemyBrain = EnemyBrain.new()
## The state applied to the node (the brain's, once _sync_state ran).
var _state: EnemyBrain.State = EnemyBrain.State.IDLE
var _home: Vector2 = Vector2.ZERO
var _push: Vector2 = Vector2.ZERO
var _strike_dir: Vector2 = Vector2.RIGHT
var _defeated: bool = false
var _visuals: EnemyVisuals
var _awareness: AwarenessRing = null
var _absent: bool = false
## H6: the direction of the last blow it took (the stagger's knock-back).
var _last_blow: Vector2 = Vector2.ZERO
## §4G F1: a feed finished on it (its defeat is the drained fall, not a death); who fed (the fall leans to him).
var _drained: bool = false
var _feeder: Node2D = null

@onready var _health: Health = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _hitbox: Hitbox = $AttackHitbox
@onready var _feedable: Feedable = $Feedable
@onready var _feet: CollisionShape2D = $FeetShape


func _enter_tree() -> void:
	if not absent_when_flag.is_empty() and GameState.has_flag(absent_when_flag):
		_absent = true
		process_mode = Node.PROCESS_MODE_DISABLED
		visible = false
		queue_free()


func _ready() -> void:
	if _absent:
		_feedable.retire()  # out of the feedable group before anything can look for it
		return
	add_to_group(GROUP)
	_home = global_position
	_visuals = EnemyVisuals.new(self, $Sprite as Sprite2D, $Telegraph as StrikeTelegraph, head_colour, body_colour,
			hand_colour, frames)
	_feedable.consequence = feed_consequence
	if feed_health_gain >= 0:
		_feedable.health_gain = feed_health_gain
	_hurtbox.hit_received.connect(_on_hit_received)
	_health.died.connect(_on_died)
	_feedable.feeding_started.connect(_on_feeding_started.unbind(1))
	_feedable.feeding_cancelled.connect(_on_feeding_cancelled.unbind(1))
	_feedable.fed.connect(_on_fed)
	_sync_tuning()
	_awareness = _build_awareness()


func _exit_tree() -> void:
	if _visuals != null:
		_visuals.clear_tell()


func _physics_process(delta: float) -> void:
	if _defeated:
		if _visuals.animate_down(delta):  # §4G F1: the fall runs on after the defeat
			if not _drained and get_parent() != null:
				ImpactBurst.spawn(get_parent(), global_position, _last_blow, ImpactBurst.Kind.DUST)
			fell.emit(_drained)
		return
	_sync_tuning()
	var player := find_player()
	var targetable := is_target(player)
	var distance: float = global_position.distance_to(player.global_position) if player != null else INF
	_sense(player, targetable, distance, delta)
	if _defeated:
		return
	var seen := EnemyBrain.Perception.make(targetable, _notices(player, targetable, distance), distance,
			global_position.distance_to(_home))
	_brain.tick(delta, seen)
	_sync_state()
	if _state == EnemyBrain.State.STAGGERED:
		_visuals.set_stagger_time(maxf(0.0, stagger_seconds - _brain.time_left()), _brain.time_left())
	elif _state == EnemyBrain.State.RECOVER:
		_visuals.set_open_time(maxf(0.0, recover_seconds - _brain.time_left()), _brain.time_left())
	elif _state == EnemyBrain.State.WIND_UP:
		_visuals.set_wind_up_left(_brain.time_left())
	var stance := get_stance()
	_visuals.set_stance(stance)
	if _awareness != null:
		_awareness.show_state(stance, aggro_range, distance)
	_move(delta, player, targetable)
	_feedable.available = not _defeated and (_feedable.is_being_fed() or _can_be_fed(player))


func get_state() -> EnemyBrain.State:
	return _state


## Freed for its `absent_when_flag` (M14): it never acts.
func is_absent() -> bool:
	return _absent


func is_defeated() -> bool:
	return _defeated


func is_engaged() -> bool:
	return not _defeated and _brain.is_engaged()


## Joins the fight (a guard's alarm, D12): aware, engaged and chasing.
func engage() -> void:
	if _defeated:
		return
	_brain.engage()
	_sync_state()


func get_brain() -> EnemyBrain:
	return _brain


func get_health() -> Health:
	return _health


func get_feedable() -> Feedable:
	return _feedable


func get_hurtbox() -> Hurtbox:
	return _hurtbox


func get_hitbox() -> Hitbox:
	return _hitbox


func get_sprite() -> Sprite2D:
	return _visuals.sprite


func get_telegraph() -> StrikeTelegraph:
	return _visuals.telegraph


func get_visuals() -> EnemyVisuals:
	return _visuals


## How it reads now (M14): calm, suspicious or alert.
func get_stance() -> EnemyStance.Stance:
	return EnemyStance.for_state(_state)


## The brawler's awareness ring, or null (a guard).
func get_awareness() -> AwarenessRing:
	return _awareness


## Where it returns to (global).
func get_home() -> Vector2:
	return _home


## The area the current or last strike covers, relative to the feet.
func get_strike_area() -> Rect2i:
	return Rect2i(Vector2i(_hitbox.position) - STRIKE_SIZE / 2, STRIKE_SIZE)


## The player (group `&"player"`), or null.
func find_player() -> Node2D:
	return get_tree().get_first_node_in_group(PLAYER_GROUP) as Node2D


## D14: the player exists and can be aggroed on and attacked now.
static func is_target(player: Node2D) -> bool:
	if player == null or not player.is_inside_tree():
		return false
	return not player.has_method(&"is_targetable") or bool(player.call(&"is_targetable"))


## A clear ray between the feet of this enemy and `target`, against `world` only.
func has_line_of_sight(target: Node2D) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position + FEET_CENTRE,
			target.global_position + FEET_CENTRE, CombatLayers.WORLD)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


# --- Hooks a variant overrides (the guard) --------------------------------------------------------------

## Before the brain thinks: a guard updates its sight and alert here.
func _sense(_player: Node2D, _targetable: bool, _distance: float, _delta: float) -> void:
	pass


## The aggro trigger while idle: the brawler's is range plus line of sight (the ray only when in range).
func _notices(player: Node2D, targetable: bool, distance: float) -> bool:
	var line := targetable and distance <= aggro_range and has_line_of_sight(player)
	return _brain.notices(targetable, distance, line)


## Feedable now, apart from an ongoing feeding (D7).
func _can_be_fed(_player: Node2D) -> bool:
	return _brain.is_feedable()


## The velocity while idle: the brawler stands; a guard patrols.
func _idle_velocity(_delta: float) -> Vector2:
	return Vector2.ZERO


func _on_state_changed(_old: EnemyBrain.State, _new: EnemyBrain.State) -> void:
	pass


## What shows its awareness: a brawler's ring (M14). A guard has its sight cone and glyph instead.
func _build_awareness() -> AwarenessRing:
	var ring := AwarenessRing.new()
	ring.name = "Awareness"
	ring.radius = aggro_range
	add_child(ring)
	return ring


func _on_defeated() -> void:
	pass


# --- Applying the brain --------------------------------------------------------------------------------

func _sync_tuning() -> void:
	_brain.aggro_range = aggro_range
	_brain.leash_range = leash_range
	_brain.attack_range = attack_range
	_brain.wind_up_seconds = wind_up_seconds
	_brain.strike_seconds = strike_seconds
	_brain.recover_seconds = recover_seconds
	_brain.hurt_seconds = hurt_seconds
	_brain.stagger_seconds = stagger_seconds
	_brain.stagger_health = stagger_health


## Applies the brain's state if it changed: leave the old one, enter the new one, follow the engaged group.
func _sync_state() -> void:
	var next := _brain.get_state()
	if next != _state:
		var old := _state
		_exit_state(old)
		_state = next
		_enter_state(next)
		state_changed.emit(next)
		_on_state_changed(old, next)
	if is_engaged():
		add_to_group(ENGAGED_GROUP)
	elif is_in_group(ENGAGED_GROUP):
		remove_from_group(ENGAGED_GROUP)


func _enter_state(state: EnemyBrain.State) -> void:
	match state:
		EnemyBrain.State.WIND_UP:
			var player := find_player()
			_strike_dir = EnemyBrain.strike_direction(player.global_position - global_position if player != null
					else facing)
			_face(_strike_dir)
			_hitbox.position = STRIKE_ANCHOR + _strike_dir * STRIKE_REACH
			_visuals.show_telegraph(get_strike_area())
			_visuals.show_pose(EnemyLook.WIND_UP, true)
		EnemyBrain.State.ATTACK:
			_visuals.show_strike(get_strike_area(), _strike_dir)  # §4G F1: the contact, on the telegraph
			_visuals.show_pose(EnemyLook.STRIKE)
			_hitbox.activate(_strike_dir)
		EnemyBrain.State.RECOVER:
			_visuals.set_open_time(0.0, recover_seconds)  # §4G F1: the punishable opening reads in the body
			_visuals.show_pose(EnemyVisuals.OPEN, true)
		EnemyBrain.State.STAGGERED:
			_visuals.begin_stagger(_last_blow)  # H6: knocked back along the blow, reeling, then recovering
			_visuals.set_stagger_time(0.0, stagger_seconds)
			_visuals.show_pose(EnemyLook.STAGGERED, true)
		EnemyBrain.State.DEFEATED:
			_defeat()
		_:
			_visuals.show_pose(EnemyLook.IDLE)


func _exit_state(state: EnemyBrain.State) -> void:
	match state:
		EnemyBrain.State.WIND_UP:
			_visuals.hide_telegraph()
		EnemyBrain.State.ATTACK:
			_hitbox.deactivate()
			_visuals.hide_telegraph()


func _move(delta: float, player: Node2D, targetable: bool) -> void:
	var want := Vector2.ZERO
	if _brain.is_frozen():
		_push = Vector2.ZERO
	else:
		match _state:
			EnemyBrain.State.CHASE:
				if targetable:
					want = _toward(player.global_position, delta)
			EnemyBrain.State.RETURN:
				want = _toward(_home, delta)
			EnemyBrain.State.IDLE:
				want = _idle_velocity(delta)
		_push = _push.move_toward(Vector2.ZERO, knockback_deceleration * delta)
	if want != Vector2.ZERO:
		_face(want)
	velocity = want + _push
	move_and_slide()
	_visuals.animate(delta, want != Vector2.ZERO)


## Walks toward `target` at `speed`, never past it.
func _toward(target: Vector2, delta: float) -> Vector2:
	var to := target - global_position
	if to.length() < 0.01:
		return Vector2.ZERO
	return to.normalized() * minf(speed, to.length() / delta)


func _face(direction: Vector2) -> void:
	facing = direction.normalized()
	_visuals.face(facing)


func _defeat() -> void:
	if _defeated:
		return
	_defeated = true
	_visuals.clear_tell()
	_visuals.hide_telegraph()
	_hitbox.deactivate()
	_hitbox.set_deferred(&"monitorable", false)
	_hurtbox.set_deferred(&"monitoring", false)
	_feet.set_deferred(&"disabled", true)
	set_deferred(&"collision_layer", 0)
	set_deferred(&"collision_mask", 0)
	velocity = Vector2.ZERO
	_push = Vector2.ZERO
	_feedable.retire()
	remove_from_group(GROUP)
	add_to_group(BODY_GROUP)
	if is_in_group(ENGAGED_GROUP):
		remove_from_group(ENGAGED_GROUP)
	if _drained:
		var toward: Vector2 = _feeder.global_position - global_position if is_instance_valid(_feeder) else Vector2.ZERO
		_visuals.begin_fall(EnemyFallLook.Kind.DRAIN, toward)
	else:
		_visuals.begin_fall(EnemyFallLook.Kind.DEATH, _last_blow)
	_visuals.show_pose(EnemyLook.DEFEATED)
	if _awareness != null:
		_awareness.shut()
	_on_defeated()
	defeated.emit()


func _on_hit_received(info: DamageInfo) -> void:
	if _defeated:
		info.outcome = DamageInfo.OUTCOME_KILL  # Health's `died` came first: this was the killing blow
		return
	if not _brain.is_frozen():
		_push = info.direction * info.knockback
	_last_blow = info.direction
	EnemyNoise.broadcast(self, global_position, hit_noise_radius, GuardAlert.Cause.NOISE)
	var before: EnemyBrain.State = _brain.get_state()
	_brain.on_hit(info.heavy, _health.current)
	_sync_state()
	info.outcome = hit_outcome(before, _state)
	if not _defeated:
		_visuals.flinch(info.direction)  # M14 F9: the hit reaction (a wind-up or stagger keeps its own pose)


## §4G F1: what a survived hit did, from the state before it and after: the stagger it broke into, a heavy hit's
## interruption (HURT), else a flinch.
static func hit_outcome(before: EnemyBrain.State, after: EnemyBrain.State) -> StringName:
	if after == EnemyBrain.State.STAGGERED and before != EnemyBrain.State.STAGGERED:
		return DamageInfo.OUTCOME_STAGGER
	if after == EnemyBrain.State.HURT:
		return DamageInfo.OUTCOME_HURT
	return DamageInfo.OUTCOME_FLINCH


## §4G F1 (a hook for the guards, F4): how it went down: DOWN_DEAD (killed), DOWN_DRAINED (a feed's victim,
## incapacitated) or DOWN_NONE (still up).
func get_down_kind() -> StringName:
	if not _defeated:
		return DOWN_NONE
	return DOWN_DRAINED if _drained else DOWN_DEAD


func _on_died(info: DamageInfo = null) -> void:
	if info != null and info.direction != Vector2.ZERO:
		_last_blow = info.direction  # the fall goes along the killing blow
	_brain.defeat()
	_sync_state()
	EnemyNoise.broadcast(self, global_position, fall_noise_radius, GuardAlert.Cause.NOISE)
	if not defeat_consequence.is_empty():
		GameState.apply_consequence(defeat_consequence, StringName(name))


func _on_feeding_started() -> void:
	_brain.on_feeding_started()
	velocity = Vector2.ZERO
	_push = Vector2.ZERO


func _on_feeding_cancelled() -> void:
	_brain.on_feeding_cancelled(_feedable.last_cancel_noticed())
	_sync_state()
	if _feedable.last_cancel_noticed():
		EnemyNoise.broadcast(self, global_position, cry_noise_radius, GuardAlert.Cause.NOISE)


func _on_fed(feeder: Node2D = null) -> void:
	_drained = true
	_feeder = feeder
	_brain.on_fed()
	_sync_state()

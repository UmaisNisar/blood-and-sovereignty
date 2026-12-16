class_name NpcWitness
extends Node
## What its parent Npc perceives of violence, and how it reacts (M14 addendum 4, H4; plan §4D "Witnessing"). On a plain
## figure (a Node2D such as the hold's captives, Bram among them) it perceives and sets the flag for `character_id`
## but has no reaction to play.
## Grounded in what this person could know, never omniscient:
## - **A fight:** a blow landing (`EventBus.hit_landed`, which every Hurtbox sends: the same blows that make the
##   guards' fight noise, EnemyNoise) within `hearing_radius` with a clear line of sight against `world`.
## - **A body:** a defeated enemy lying in view (`Enemy.BODY_GROUP`, what the guards look for) within `sight_radius`
##   with a clear line of sight, checked every `poll_seconds`; each body once.
## Bars it can see through (the hold's pen) are left out of the ray (`see_through`, their collision bodies).
## Nothing is perceived while the Npc is hidden (absent, or fled) or in a conversation.
##
## **Reaction:** it holds its NpcRoutine, turns to the point, startles (Npc.STARTLE: the frames' `startle_<facing>`,
## or a hop), then steps `back_off_pixels` away (when the way is clear) and stares at it for `stare_seconds` before
## its routine goes on. Nobody flees out of sight: a vanish at the end of a run would be the H1 problem again, and no
## townsperson stands where a fight would reach them twice.
##
## **Story:** on perceiving one, it sets `flag_seen_fight_<character id>` or `flag_seen_body_<character id>`, which
## N's lines read (§4D contract) — only when that flag is in the flag registry (the visited flags' rule,
## GuidanceDirector): an unregistered flag would be state no line can read and the lints can't see.

signal witnessed(kind: StringName, point: Vector2)

const FIGHT := &"fight"
const BODY := &"body"
const FIGHT_FLAG_PREFIX := "flag_seen_fight_"
const BODY_FLAG_PREFIX := "flag_seen_body_"
## The centre of the feet capsule, where sight rays start and end (as the enemies').
const FEET_CENTRE := Vector2(0.0, -3.0)
enum Phase { NONE, STARTLE, BACK_OFF, STARE }

@export var hearing_radius: float = 160.0
@export var sight_radius: float = 128.0
@export var see_through: Array[NodePath] = []
@export var stare_seconds: float = 4.0
@export var back_off_pixels: float = 12.0
## The character the flags are for. Empty: the parent Npc's character.
@export var character_id: StringName = &""
@export var poll_seconds: float = 0.25

## Injected by tests; unset: the flag registry (IdRegistry.FLAGS_PATH).
var flag_registry: IdRegistry = null

var _phase: Phase = Phase.NONE
var _phase_left: float = 0.0
var _point: Vector2 = Vector2.ZERO
var _poll_left: float = 0.0
var _bodies_seen: Dictionary[int, bool] = {}
## M14 review: where the NPC stood before it first backed off (local position), so it returns there after staring
## rather than drifting further with every reaction. Unset (null) while it is in place.
var _stood_at: Variant = null


func _ready() -> void:
	if _eyes() == null:
		push_warning("NpcWitness '%s' is not on a Node2D." % get_path())
		set_process(false)
		return
	EventBus.hit_landed.connect(_on_hit_landed)


func _exit_tree() -> void:
	if EventBus.hit_landed.is_connected(_on_hit_landed):
		EventBus.hit_landed.disconnect(_on_hit_landed)


func _enter_tree() -> void:
	if is_node_ready() and _eyes() != null and not EventBus.hit_landed.is_connected(_on_hit_landed):
		EventBus.hit_landed.connect(_on_hit_landed)


## True while it reacts (startle, back off, stare).
func is_reacting() -> bool:
	return _phase != Phase.NONE


## True when its parent could perceive `point` (global feet) within `radius` now.
func can_perceive(point: Vector2, radius: float) -> bool:
	var eyes := _eyes()
	var npc := _npc()
	if eyes == null or not (npc.is_staying() if npc != null else eyes.is_visible_in_tree()):
		return false
	if npc != null and npc.get_hook() != null and npc.get_hook().is_talking():
		return false
	if eyes.global_position.distance_to(point) > radius:
		return false
	return _clear_between(eyes, eyes.global_position, point)


## Perceived `kind` (FIGHT or BODY) at global `point`: the flag, the signal and the reaction.
func witness(kind: StringName, point: Vector2) -> void:
	_set_flag(kind)
	witnessed.emit(kind, point)
	var npc := _npc()
	if npc == null:
		return
	var routine := _routine()
	if routine != null:
		routine.hold(NpcRoutine.REACTION)
	npc.stop_route()
	npc.face_towards(point)
	_point = point
	if _phase == Phase.NONE:
		_phase = Phase.STARTLE
		_phase_left = npc.play_action(Npc.STARTLE)
	elif _phase == Phase.STARE:
		_phase_left = stare_seconds  # something new: it keeps staring, at that


func _on_hit_landed(_info: DamageInfo, hurtbox: Hurtbox) -> void:
	if hurtbox == null or not hurtbox.is_inside_tree():
		return
	var point: Vector2 = hurtbox.global_position
	if can_perceive(point, hearing_radius):
		witness(FIGHT, point)


func _process(delta: float) -> void:
	_poll_left -= delta
	if _poll_left <= 0.0:
		_poll_left = poll_seconds
		_look_for_bodies()
	if _phase != Phase.NONE:
		_step_reaction(delta)


func _look_for_bodies() -> void:
	for body: Node in get_tree().get_nodes_in_group(Enemy.BODY_GROUP):
		var id: int = body.get_instance_id()
		if _bodies_seen.has(id) or not body is Node2D:
			continue
		var at: Vector2 = (body as Node2D).global_position
		if can_perceive(at, sight_radius):
			_bodies_seen[id] = true
			witness(BODY, at)


func _step_reaction(delta: float) -> void:
	var npc := _npc()
	if npc == null:
		return
	match _phase:
		Phase.STARTLE:
			_phase_left -= delta
			if _phase_left > 0.0:
				return
			_phase = Phase.BACK_OFF
			var away: Vector2 = (npc.global_position - _point).normalized() * back_off_pixels
			if away.length() > 0.0 and _clear_between(npc, npc.global_position, npc.global_position + away):
				if _stood_at == null:
					_stood_at = npc.position
				npc.walk_route(PackedVector2Array([npc.position + away]))
		Phase.BACK_OFF:
			if not npc.is_on_route():
				if npc.get_hook() == null or not npc.get_hook().is_talking():  # never turn away mid-talk
					npc.face_towards(_point)
				_phase = Phase.STARE
				_phase_left = stare_seconds
		Phase.STARE:
			_phase_left -= delta
			if _phase_left <= 0.0:
				_phase = Phase.NONE
				var routine := _routine()
				if routine != null:
					routine.release(NpcRoutine.REACTION)
				elif _stood_at != null:
					npc.walk_route(PackedVector2Array([_stood_at as Vector2]))  # back to where it stood
				_stood_at = null


func _set_flag(kind: StringName) -> void:
	var npc := _npc()
	var who: StringName = character_id
	if who.is_empty() and npc != null and npc.character != null:
		who = npc.character.id
	if who.is_empty():
		return
	var id := StringName((FIGHT_FLAG_PREFIX if kind == FIGHT else BODY_FLAG_PREFIX) + String(who))
	var registry := _flags()
	if registry != null and registry.has(id) and not GameState.has_flag(id):
		GameState.set_flag(id)


func _flags() -> IdRegistry:
	if flag_registry == null and ResourceLoader.exists(IdRegistry.FLAGS_PATH):
		flag_registry = load(IdRegistry.FLAGS_PATH) as IdRegistry
	return flag_registry


func _clear_between(eyes: Node2D, from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from + FEET_CENTRE, to + FEET_CENTRE, CombatLayers.WORLD)
	var excluded: Array[RID] = []
	for path: NodePath in see_through:
		var body := get_node_or_null(path) as CollisionObject2D
		if body != null:
			excluded.append(body.get_rid())
	query.exclude = excluded
	return eyes.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _routine() -> NpcRoutine:
	var npc := _npc()
	if npc == null:
		return null
	for child: Node in npc.get_children():
		if child is NpcRoutine:
			return child as NpcRoutine
	return null


func _npc() -> Npc:
	return get_parent() as Npc


func _eyes() -> Node2D:
	return get_parent() as Node2D

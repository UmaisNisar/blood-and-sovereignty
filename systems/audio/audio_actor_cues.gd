class_name AudioActorCues
extends RefCounted
## The AudioDirector's sound effects for things in the world (M12 plan G1): it is handed every node that enters
## the tree and connects to the signals actors already send, so no gameplay script knows about audio.
##
## - **Adrian:** a swing (`PlayerMelee.swing_started`: light, or heavy on the combo's third step with an
##   effort vocalisation), his Health's `damaged` (hurt + a hurt vocalisation; nothing on the killing hit,
##   where `EventBus.player_died` plays the death), Blood Veil's `veiled` (M14), and feeding
##   (`Feedable.feeding_started`, the seize; M14 §4D H5: FeedingEmbrace's `bitten` and `gulped`, and
##   FeedingAbility's `finished`, the restoration, each on the frame it shows).
## - **Hits:** `EventBus.hit_landed`: the melee impact, at the hit (M14 §4G F1: the heavy impact for a heavy, staggering
##   or killing hit, `is_heavy_impact`). **§4G F1 also:** an enemy entering ATTACK (its strike), `Enemy.fell` for a
##   death (not a drained body), `BloodVeil.evaded` (the mist parting) and `FeedingEmbrace.broken` (a torn-off feed).
## - **Enemies:** Health `damaged` (hurt) and `died` (death: a combat death only; a fed-on enemy is quiet
##   apart from the feeding), `state_changed` to WIND_UP (the wind-up cue at the enemy; also visible since
##   M8), a guard's `alert_changed` rising to suspicious or alarmed (also shown by its glyph and cone).
## - **Interactables:** `interacted` plays the interaction click at the object, except where a more specific
##   cue follows: a Door (the door sound once its transition really starts), an Inspectable (the inspect cue,
##   from `EventBus.inspect_requested`) and a SavePoint (the save cue, from `EventBus.save_point_used`). An
##   inspect notice opened by something that already clicked this frame (a facility slot) adds no second cue.
##
## - **Adrian's abilities (M14 §4A; §4C G2 removed Bolt, Frenzy and Grasp and their cues):** every node with the
##   AbilityStatus `use_refused(reason)` signal plays the soft refusal, never positional.
##
## Each node is connected once, however often it re-enters the tree (the player is re-parented on every
## location change); `forget_freed()` drops the record of freed ones.

## Plays a sound: `func(id: StringName, position: Variant) -> void` (position null: not positional).
var play: Callable = Callable()

## Instance id → true, for every node already connected.
var _attached: Dictionary[int, bool] = {}
## Guard instance id → its last alert, so calming down (to "?" or to nothing) is quiet.
var _alerts: Dictionary[int, int] = {}
## The process frame of the last interaction click and of the last door used.
var _click_frame: int = -1
var _door_frame: int = -1


## Connects `node` if it is something that makes a sound. Safe to call again for the same node.
func attach(node: Node) -> void:
	if node == null or _attached.has(node.get_instance_id()):
		return
	var refusable: bool = node.has_signal(&"use_refused")
	if refusable:
		node.connect(&"use_refused", _on_use_refused)
	if node is Health:
		_attach_health(node as Health)
	elif node is PlayerMelee:
		(node as PlayerMelee).swing_started.connect(_on_swing_started.bind(node))
	elif node is BloodVeil:
		(node as BloodVeil).veiled.connect(_on_veiled)
		(node as BloodVeil).evaded.connect(_on_feed_moment.bind(AudioIds.VEIL_EVADE))  # §4G F1: the mist parting
	elif node is Feedable:
		(node as Feedable).feeding_started.connect(_on_feeding_started.bind(node))
	elif node is FeedingEmbrace:
		(node as FeedingEmbrace).bitten.connect(_on_feed_moment.bind(AudioIds.FEED_BITE))
		(node as FeedingEmbrace).gulped.connect(_on_feed_moment.bind(AudioIds.FEED_GULP))
		(node as FeedingEmbrace).broken.connect(_on_feed_moment.bind(AudioIds.FEED_BREAK))  # §4G F1: the snapped stream
	elif node is FeedingAbility:
		(node as FeedingAbility).finished.connect(_on_feed_finished.bind(node))
	elif node is Enemy:
		(node as Enemy).state_changed.connect(_on_enemy_state_changed.bind(node))
		(node as Enemy).fell.connect(_on_enemy_fell.bind(node))  # §4G F1: a killed body landing
		if node is Guard:
			_alerts[node.get_instance_id()] = GuardAlert.Alert.UNAWARE
			(node as Guard).alert_changed.connect(_on_alert_changed.bind(node))
			(node as Guard).called_out.connect(_on_called_out.bind(node))
	elif node is Interactable:
		(node as Interactable).interacted.connect(_on_interacted.bind(node))
	elif not refusable:
		return
	_attached[node.get_instance_id()] = true


## Forgets nodes that have been freed (called on every location change).
func forget_freed() -> void:
	for id: int in _attached.keys():
		if not is_instance_id_valid(id):
			_attached.erase(id)
			_alerts.erase(id)


func is_attached(node: Node) -> bool:
	return node != null and _attached.has(node.get_instance_id())


## EventBus.hit_landed.
func on_hit_landed(info: DamageInfo, _hurtbox: Hurtbox) -> void:
	if info == null:
		return
	_play(AudioIds.HIT_HEAVY if is_heavy_impact(info) else AudioIds.HIT, info.position)


## §4G F1: a hit that lands with the heavy impact: a heavy blow, or one that staggers or kills (DamageInfo.outcome).
## Hits on Adrian carry no outcome and aren't heavy, so they keep the ordinary impact.
static func is_heavy_impact(info: DamageInfo) -> bool:
	return info.heavy or info.outcome in [DamageInfo.OUTCOME_STAGGER, DamageInfo.OUTCOME_KILL]


## EventBus.player_died, at the player's feet (`position`; null when unknown).
func on_player_died(position: Variant) -> void:
	_play(AudioIds.PLAYER_DEATH, position)


## EventBus.inspect_requested: the inspect cue, unless an interaction already clicked this frame.
func on_inspect_requested(_lines: PackedStringArray) -> void:
	if _click_frame != Engine.get_process_frames():
		_play(AudioIds.INSPECT)


## SceneRouter.transition_started: the door sound only when a door started this transition (not an edge exit,
## a respawn, a load or the forced retreat).
func on_transition_started() -> void:
	if _door_frame == Engine.get_process_frames():
		_door_frame = -1
		_play(AudioIds.DOOR)


func _attach_health(health: Health) -> void:
	var parent := health.get_parent()
	if parent is Player:
		health.damaged.connect(_on_player_damaged.bind(health))
	elif parent is Enemy:
		health.damaged.connect(_on_enemy_damaged.bind(health))
		health.died.connect(_on_enemy_died)


func _on_swing_started(step: int, _aim: Vector2, melee: PlayerMelee) -> void:
	if step >= MeleeCombo.STEPS:
		_play(AudioIds.SWING_HEAVY, melee.global_position)
		_play(AudioIds.VOX_EFFORT, melee.global_position)
	else:
		_play(AudioIds.SWING_LIGHT, melee.global_position)


func _on_player_damaged(info: DamageInfo, _taken: int, health: Health) -> void:
	if health.is_dead():
		return
	var where: Variant = info.position if info != null else null
	_play(AudioIds.PLAYER_HURT, where)
	_play(AudioIds.VOX_HURT, where)


func _on_enemy_damaged(info: DamageInfo, _taken: int, health: Health) -> void:
	if not health.is_dead():
		_play(AudioIds.ENEMY_HURT, info.position if info != null else null)


func _on_enemy_died(info: DamageInfo) -> void:
	_play(AudioIds.ENEMY_DEATH, info.position if info != null else null)


func _on_veiled(_from: Vector2, to: Vector2) -> void:
	_play(AudioIds.BLOOD_VEIL, to)


func _on_use_refused(_reason: StringName) -> void:
	_play(AudioIds.ABILITY_REFUSED)


func _on_feeding_started(_feeder: Node2D, feedable: Feedable) -> void:
	_play(AudioIds.FEED, feedable.global_position)


func _on_feed_moment(at: Vector2, id: StringName) -> void:
	_play(id, at)


func _on_feed_finished(_target: Feedable, _health: int, feeding: FeedingAbility) -> void:
	var adrian := feeding.get_parent() as Node2D
	_play(AudioIds.FEED_RESTORE, adrian.global_position if adrian != null else null)


## §4G F1: a body reached the ground: the fall's thud for a death; a drained body sinks silently (the takedown stays
## quiet, M14 G8).
func _on_enemy_fell(drained: bool, enemy: Enemy) -> void:
	if not drained:
		_play(AudioIds.ENEMY_FALL, enemy.global_position)


func _on_enemy_state_changed(state: EnemyBrain.State, enemy: Enemy) -> void:
	if state == EnemyBrain.State.WIND_UP:
		_play(AudioIds.ENEMY_WINDUP, enemy.global_position)
	elif state == EnemyBrain.State.ATTACK:
		_play(AudioIds.ENEMY_STRIKE, enemy.global_position)  # §4G F1: with the telegraph's slash
	elif state == EnemyBrain.State.STAGGERED:
		_play(AudioIds.ENEMY_STAGGER, enemy.global_position)  # M14 §4D H6 (agent E); the body shows it too


func _on_alert_changed(state: GuardAlert.Alert, guard: Guard) -> void:
	var id := guard.get_instance_id()
	var before: int = _alerts.get(id, GuardAlert.Alert.UNAWARE)
	_alerts[id] = state
	# M14 G8 (agent E): every change plays but going quiet (unaware) and calming from the alarm; INVESTIGATING is
	# appended to the enum, so the order is no longer a severity. A guard setting off to a body plays its call instead.
	if state == before or state == GuardAlert.Alert.UNAWARE or before == GuardAlert.Alert.ALARMED:
		return
	var cue: StringName = AudioIds.GUARD_SUSPICIOUS
	if state == GuardAlert.Alert.ALARMED:
		cue = AudioIds.GUARD_ALARMED
	elif state == GuardAlert.Alert.INVESTIGATING:
		if guard.get_alert_rules().get_cause() == GuardAlert.Cause.BODY:
			return
		cue = AudioIds.GUARD_INVESTIGATE
	_play(cue, guard.global_position)


## M14 G8: a guard found a body and calls his comrades (also shown by his "??" and his walk to it).
func _on_called_out(_point: Vector2, _reached: int, guard: Guard) -> void:
	_play(AudioIds.GUARD_CALL, guard.global_position)


func _on_interacted(_actor: Node2D, interactable: Interactable) -> void:
	if interactable is Door:
		_door_frame = Engine.get_process_frames()
	elif interactable is Inspectable or interactable is SavePoint:
		return
	else:
		_click_frame = Engine.get_process_frames()
		_play(AudioIds.INTERACT, interactable.global_position)


func _play(id: StringName, position: Variant = null) -> void:
	if play.is_valid():
		play.call(id, position)

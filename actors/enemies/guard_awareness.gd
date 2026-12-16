class_name GuardAwareness
extends RefCounted
## What a guard perceives besides Adrian (M14 plan §4C G8): its comrades' bodies and its patrol partner; since §4G (F4)
## also violence it witnesses (a comrade in a fight or being fed on). Owned by its
## Guard, which asks each physics frame and turns what it finds into GuardAlert stimuli. Only what it could perceive:
##
## - **A body** (an enemy downed in this scene, in group `Enemy.BODY_GROUP` until the location reloads) is seen when it
##   lies inside the guard's sight cone with a clear ray against `world`, the test for Adrian. Each body is news once
##   per guard; a comrade's call about it makes it known too, so the news never echoes back and forth.
## - **A patrol partner** (another guard with the same `patrol_pair`) is seen in the cone with a clear ray, or heard
##   within PARTNER_NEAR. The guard remembers where it last saw him; after `overdue` seconds without him it goes there
##   to check (once, until it sees him again). A partner absent on load (its down flag) is no partner: nothing about
##   a fight survives a reload, so a reloaded guard knows nothing.

## Within this (feet to feet) a partner is noticed whatever way the guard faces (footsteps, a word in passing).
const PARTNER_NEAR := 32.0
## M14 §4G: the brain states that look like violence to a bystander (RETURN and IDLE don't).
const VIOLENT_STATES: Array[EnemyBrain.State] = [EnemyBrain.State.CHASE, EnemyBrain.State.WIND_UP,
		EnemyBrain.State.ATTACK, EnemyBrain.State.RECOVER, EnemyBrain.State.HURT, EnemyBrain.State.STAGGERED]

var _guard: Guard = null
var _known: Dictionary[int, bool] = {}
var _partners: Array[int] = []
var _partner_unseen: float = 0.0
var _partner_last_seen: Vector2 = Vector2.ZERO
var _partner_checked: bool = false


func _init(guard: Guard) -> void:
	_guard = guard


## Finds the guards that share `pair` (call once every guard of the location is in the tree).
func find_partners(pair: StringName) -> void:
	_partners.clear()
	if pair.is_empty():
		return
	for node: Node in _guard.get_tree().get_nodes_in_group(Enemy.GROUP):
		var other := node as Guard
		if other != null and other != _guard and other.patrol_pair == pair:
			_partners.append(other.get_instance_id())
	if not _partners.is_empty():
		var first := instance_from_id(_partners[0]) as Guard
		_partner_last_seen = first.global_position


func has_partner() -> bool:
	return not _partners.is_empty()


## The partners still in the scene (live or down; one freed by a reload is gone).
func partners() -> Array[Guard]:
	var found: Array[Guard] = []
	for id: int in _partners:
		var other := instance_from_id(id) as Guard
		if other != null and is_instance_valid(other) and other.is_inside_tree():
			found.append(other)
	return found


## Records `body` as already known (seen, or reported by a comrade).
func know(body: Node) -> void:
	if body != null:
		_known[body.get_instance_id()] = true


func knows(body: Node) -> bool:
	return body != null and _known.has(body.get_instance_id())


## The first body it doesn't know yet that lies in its cone with a clear ray, or null.
func body_in_view() -> Enemy:
	for node: Node in _guard.get_tree().get_nodes_in_group(Enemy.BODY_GROUP):
		var body := node as Enemy
		if body == null or body == _guard or knows(body):
			continue
		if _guard.get_sight_cone().covers(body.global_position + Enemy.FEET_CENTRE) \
				and EnemyNoise.clear_between(_guard, _guard.global_position, body.global_position):
			return body
	return null


## M14 §4G (F4): the first comrade it can see in violence: in a fight (chasing, winding up, striking, recovering, hit
## or staggered) or being fed on, inside its cone with a clear ray. What it sees is the comrade, never Adrian himself:
## the point it gets is where the comrade is. Null when there is none.
func violence_in_view() -> Enemy:
	for node: Node in _guard.get_tree().get_nodes_in_group(Enemy.GROUP):
		var other := node as Enemy
		if other == null or other == _guard or other.is_defeated() or other.is_absent() or not in_violence(other):
			continue
		if _guard.get_sight_cone().covers(other.global_position + Enemy.FEET_CENTRE) \
				and EnemyNoise.clear_between(_guard, _guard.global_position, other.global_position):
			return other
	return null


## Whether `other` is in violence a bystander could see: fighting (not walking home after it) or being fed on.
static func in_violence(other: Enemy) -> bool:
	if other.get_feedable() != null and other.get_feedable().is_being_fed():
		return true
	return other.is_engaged() and other.get_state() in VIOLENT_STATES


## One frame of minding the partner. True when a live partner is perceived now.
func tick_partner(delta: float) -> bool:
	if _partners.is_empty():
		return false
	for other: Guard in partners():
		if other.is_defeated():
			continue
		var near: bool = _guard.global_position.distance_to(other.global_position) <= PARTNER_NEAR
		if near or (_guard.get_sight_cone().covers(other.global_position + Enemy.FEET_CENTRE)
				and EnemyNoise.clear_between(_guard, _guard.global_position, other.global_position)):
			_partner_unseen = 0.0
			_partner_last_seen = other.global_position
			_partner_checked = false
			return true
	_partner_unseen += delta
	return false


## Seconds since it last perceived a partner.
func partner_unseen_time() -> float:
	return _partner_unseen


## Where it last perceived a partner (his start until then).
func partner_last_seen() -> Vector2:
	return _partner_last_seen


## True (once, until it sees him again) when a partner is overdue by `overdue` seconds and it doesn't already know
## where he lies: time to go and check.
func partner_overdue(overdue: float) -> bool:
	if _partners.is_empty() or _partner_checked or _partner_unseen < overdue:
		return false
	for other: Guard in partners():
		if knows(other):
			return false
	_partner_checked = true
	return true

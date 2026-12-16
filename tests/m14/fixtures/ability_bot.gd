extends RefCounted
## A greedy fighting bot for the M14 ability tests (test harness, not game code): one `step()` per physics frame,
## through the real input actions (held for two frames, as Fixtures.tap) and the abilities' own methods. In order:
## feed when an enemy is open in reach; swing at the nearest enemy that isn't open when it is close; else walk (8
## ways) toward an open enemy or the nearest one. Feeding can be switched off, so the same bot is a plain "masher" too.
## It records every feeding (`fed`). (Grasp, Frenzy and the Blood ledger went with M14 §4C, G2 and G3.)

const MOVES: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const RELEASED: Array[StringName] = [&"feed", &"attack", &"move_left", &"move_right", &"move_up", &"move_down"]
const SWING_REACH := 24.0

var use_feed: bool = true
## Frames between decisions: 1 is frame-perfect; about 12 (0.2 s) is closer to a person's reactions. Held keys stay
## held between decisions.
var reaction_frames: int = 1
## The encounter fought: only enemies whose name starts with this (empty: every enemy here). M14 F5: a location may hold
## several separate encounters (the hold's keepers, the warehouse crew); a scenario names the one it is about.
var only_named: String = ""

var player: Player
var feeding: FeedingAbility
var fed: Array[Feedable] = []
var lowest_health: int = 0

var _tree: SceneTree
var _wait: int = 0


func _init(adrian: Player) -> void:
	player = adrian
	_tree = adrian.get_tree()
	feeding = adrian.get_node(^"Feeding") as FeedingAbility
	feeding.finished.connect(_on_fed)
	lowest_health = adrian.get_health().current


func dispose() -> void:
	for action: StringName in RELEASED:
		Input.action_release(action)


## The enemies of this encounter (`only_named`) still up, in the player's location.
func standing() -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node: Node in _tree.get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy != null and not enemy.is_defeated() and String(enemy.name).begins_with(only_named):
			found.append(enemy)
	return found


## One physics frame (two after a press).
func step() -> void:
	lowest_health = mini(lowest_health, player.get_health().current)
	var state := player.get_state()
	if state == Player.State.FEED or player.is_dead() or _wait > 0:
		_wait -= 1
		await _tree.physics_frame
		return
	_wait = reaction_frames - 1
	for action: StringName in RELEASED:
		Input.action_release(action)
	var open := _nearest(true)
	var fighting := _nearest(false)
	var pressed: bool = false
	if not (state in Player.FREE_STATES) or (open == null and fighting == null):
		pass
	elif use_feed and feeding.find_target(player.global_position) != null:
		Input.action_press(&"feed")
		pressed = true
	elif use_feed and open != null:
		_walk(_to(open))
	elif fighting != null and _to(fighting).length() <= SWING_REACH:
		player.facing = _four_way(_to(fighting))
		Input.action_press(&"attack")
		pressed = true
	elif fighting != null:
		_walk(_to(fighting))
	await _tree.physics_frame
	if pressed:
		await _tree.physics_frame


func _nearest(open: bool) -> Enemy:
	var best: Enemy = null
	for enemy: Enemy in standing():
		if enemy.get_feedable().can_feed() != open:
			continue
		if best == null or _to(enemy).length() < _to(best).length():
			best = enemy
	return best


func _to(enemy: Enemy) -> Vector2:
	return enemy.global_position - player.global_position


static func _four_way(to: Vector2) -> Vector2i:
	if absf(to.x) >= absf(to.y):
		return Vector2i.RIGHT if to.x > 0.0 else Vector2i.LEFT
	return Vector2i.DOWN if to.y > 0.0 else Vector2i.UP


func _walk(to: Vector2) -> void:
	if absf(to.x) > 2.0:
		Input.action_press(&"move_right" if to.x > 0.0 else &"move_left")
	if absf(to.y) > 2.0:
		Input.action_press(&"move_down" if to.y > 0.0 else &"move_up")


func _on_fed(target: Feedable, _health: int) -> void:
	fed.append(target)

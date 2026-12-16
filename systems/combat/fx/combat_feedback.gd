class_name CombatFeedback
extends Node
## Combat feedback (Art Bible §8.3; M8 plan D5, D15): one node in Main that follows `EventBus.hit_landed`, so
## no actor needs a reference to it. For each hit:
## - **hit flash:** the hurtbox's `get_flash_visual()` flashes Bone 3 (a hit on an enemy) or Crimson 5 (a
##   hit on the player) for FLASH_SECONDS, then gets its own material back (HitFlash);
## - **hit-stop** on a hit the player lands (D5: "on a landed player hit"): HIT_STOP_SECONDS, or
##   HEAVY_HIT_STOP_SECONDS for a heavy hit (HitStop);
## - **screen shake** through the camera's whole-pixel shake: on hits to the player, and a smaller one on
##   heavy hits on enemies (WorldCamera.shake; nothing when shake is off);
## - **particles:** a few 1×1 sparks at `info.position` (HitSparks), Crimson 4 on the player, Bone 2 on an
##   enemy.
## - **M14 F9, Adrian's claws** (a MELEE hit on an enemy): a ClawImpact rake across the body (CLAW_BODY above the
##   feet) and CLAW_FLECKS (HEAVY_CLAW_FLECKS on the heavy third) Crimson 4 flecks with the sparks. Restrained: a
##   few pixels, gone within 0.3 s, nothing on the ground (Q-37).
##
## - **M14 §4G F1, four readable outcomes** (`DamageInfo.outcome`, set by the enemy): a flinch keeps the F9 rake and
##   sparks; a heavy hit adds its crimson rake and small shake; **the stagger** stops time longer
##   (STAGGER_HIT_STOP_SECONDS), shakes a pixel and bursts a broken ring (ImpactBurst STAGGER); **the kill** stops
##   longest, shakes two pixels, throws KILL_FLECKS flecks and the kill streaks (ImpactBurst KILL). **Direction:** the
##   rake, flecks and bursts sit on the struck side (struck_point), and fly along the blow, away from Adrian.
##
## A hit is "on the player" when the hurtbox listens for enemy hits (`hit_mask` has ENEMY_HIT, the contract's
## player hurtbox). Flash and hit-stop are timed in real time (`now_usec`) and run while the tree is paused,
## so they always finish. Hit-stop ends at once, restoring the time_scale it replaced, when a menu opens, when
## the tree is paused and when this node leaves the tree; flashes are restored when it leaves the tree.

const GROUP := &"combat_feedback"
const FLASH_SECONDS := 0.08
const HIT_STOP_SECONDS := 0.05
const HEAVY_HIT_STOP_SECONDS := 0.08
const PLAYER_SHAKE_PX := 2
const PLAYER_SHAKE_SECONDS := 0.2
const HEAVY_SHAKE_PX := 1
const HEAVY_SHAKE_SECONDS := 0.12
const PLAYER_SPARKS := 6
const ENEMY_SPARKS := 4
const HEAVY_SPARKS := 6
## Palette (Art Bible §3.1): Bone 3, Crimson 5, Crimson 4, Bone 2.
const ENEMY_FLASH := Color("#F6F0E2")
const PLAYER_FLASH := Color("#E04A5A")
const PLAYER_SPARK := Color("#B8293D")
const ENEMY_SPARK := Color("#E8DCC4")
## M14 F9: the claw rake's height above the enemy's feet (its hurtbox's middle) and the crimson flecks.
const CLAW_BODY := Vector2(0.0, -14.0)
const CLAW_FLECKS := 2
const HEAVY_CLAW_FLECKS := 3
## M14 §4G F1: the claws land on the struck side, this many px from the body's middle toward Adrian; the stagger and
## the kill (`DamageInfo.outcome`) stop time longer, shake, throw more flecks and leave their own ImpactBurst.
const STRUCK_SIDE := 4.0
const STAGGER_HIT_STOP_SECONDS := 0.1
const KILL_HIT_STOP_SECONDS := 0.12
const STAGGER_SHAKE_PX := 1
const STAGGER_SHAKE_SECONDS := 0.14
const KILL_SHAKE_PX := 2
const KILL_SHAKE_SECONDS := 0.16
const KILL_FLECKS := 5

## The camera that shakes. Empty or not found: the viewport's current Camera2D, if it has `shake`.
@export var camera_path: NodePath = ^"../World/WorldCamera"

## Returns the time in microseconds. Unset: Time.get_ticks_usec (real time). Tests replace it.
var now_usec: Callable = Callable()

var hit_stop: HitStop = HitStop.new()
var flash: HitFlash = HitFlash.new()


func _enter_tree() -> void:
	add_to_group(GROUP)
	EventBus.hit_landed.connect(on_hit_landed)
	EventBus.menu_opened.connect(_on_menu_opened)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	EventBus.hit_landed.disconnect(on_hit_landed)
	EventBus.menu_opened.disconnect(_on_menu_opened)
	hit_stop.end()
	flash.restore_all()


func _process(_delta: float) -> void:
	update()


## Ends what has run out (and hit-stop at once while the tree is paused).
func update() -> void:
	var now := _now()
	if is_inside_tree() and get_tree().paused:
		hit_stop.end()
	hit_stop.update(now)
	flash.update(now)


func on_hit_landed(info: DamageInfo, hurtbox: Hurtbox) -> void:
	if info == null:
		return
	var on_player := is_player_hurtbox(hurtbox)
	var now := _now()
	if hurtbox != null and is_instance_valid(hurtbox):
		flash.start(hurtbox.get_flash_visual(), PLAYER_FLASH if on_player else ENEMY_FLASH, FLASH_SECONDS, now)
	if not on_player and not get_tree().paused:
		hit_stop.begin(hit_stop_seconds(info), now)
	var camera := get_camera()
	if camera != null:
		if on_player:
			camera.call(&"shake", PLAYER_SHAKE_PX, PLAYER_SHAKE_SECONDS)
		elif info.outcome == DamageInfo.OUTCOME_KILL:
			camera.call(&"shake", KILL_SHAKE_PX, KILL_SHAKE_SECONDS)
		elif info.outcome == DamageInfo.OUTCOME_STAGGER:
			camera.call(&"shake", STAGGER_SHAKE_PX, STAGGER_SHAKE_SECONDS)
		elif info.heavy:
			camera.call(&"shake", HEAVY_SHAKE_PX, HEAVY_SHAKE_SECONDS)
	var count: int = PLAYER_SPARKS if on_player else (HEAVY_SPARKS if info.heavy else ENEMY_SPARKS)
	HitSparks.spawn(self, info.position, PLAYER_SPARK if on_player else ENEMY_SPARK, count, info.direction)
	if on_player:
		return
	var struck: Vector2 = struck_point(info)
	if info.kind == DamageInfo.MELEE:
		ClawImpact.spawn(self, struck, info.direction, info.heavy)
		var flecks: int = KILL_FLECKS if info.outcome == DamageInfo.OUTCOME_KILL \
				else (HEAVY_CLAW_FLECKS if info.heavy else CLAW_FLECKS)
		HitSparks.spawn(self, struck, PLAYER_SPARK, flecks, info.direction)
	if info.outcome == DamageInfo.OUTCOME_STAGGER:
		ImpactBurst.spawn(self, struck, info.direction, ImpactBurst.Kind.STAGGER)
	elif info.outcome == DamageInfo.OUTCOME_KILL:
		ImpactBurst.spawn(self, struck, info.direction, ImpactBurst.Kind.KILL)


## M14 §4G F1: where a blow on an enemy lands: the body's middle, STRUCK_SIDE px back toward the attacker.
static func struck_point(info: DamageInfo) -> Vector2:
	return info.position + CLAW_BODY - info.direction * STRUCK_SIDE


## M14 §4G F1: the hit-stop for a hit Adrian lands: longest for the kill, then the stagger, then a heavy hit.
static func hit_stop_seconds(info: DamageInfo) -> float:
	match info.outcome:
		DamageInfo.OUTCOME_KILL:
			return KILL_HIT_STOP_SECONDS
		DamageInfo.OUTCOME_STAGGER:
			return STAGGER_HIT_STOP_SECONDS
	return HEAVY_HIT_STOP_SECONDS if info.heavy else HIT_STOP_SECONDS


## Whether `hurtbox` is the player's: it listens for the enemies' hits.
static func is_player_hurtbox(hurtbox: Hurtbox) -> bool:
	return hurtbox != null and is_instance_valid(hurtbox) and (hurtbox.hit_mask & CombatLayers.ENEMY_HIT) != 0


## The camera that shakes, or null.
func get_camera() -> Node:
	var camera: Node = get_node_or_null(camera_path) if not camera_path.is_empty() else null
	if camera == null and is_inside_tree():
		camera = get_viewport().get_camera_2d()
	return camera if camera != null and camera.has_method(&"shake") else null


func _on_menu_opened(_menu_id: StringName) -> void:
	hit_stop.end()


func _now() -> int:
	return int(now_usec.call()) if now_usec.is_valid() else Time.get_ticks_usec()

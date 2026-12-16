class_name ClawImpact
extends Node2D
## Where Adrian's claws land (M14 plan §4B F9; Art Bible §8.3's code-drawn hit effects): three short parallel rake
## marks across the hit, at right angles to the blow and tilted, drawn as whole pixels of one palette colour at a
## time: FLASH_COLOUR (Bone 3; Crimson 5 on the heavy third) for FLASH_SECONDS, then Crimson 4 until LIFE, then gone.
## CombatFeedback spawns it for melee hits on enemies, with two or three Crimson 4 flecks (HitSparks): restrained,
## nothing left on the ground (Q-37). Unshaded, so it reads in a dark room; game time, so hit-stop holds it.

const LIFE := 0.1
const FLASH_SECONDS := 0.05
## Each mark's length in px (light, heavy) and the gap between marks.
const LENGTH := 5
const HEAVY_LENGTH := 7
const GAP := 2
## The marks' tilt from the perpendicular, so they read as a rake, not a bar.
const TILT := 0.5
const Z_INDEX := 100
## Palette (Art Bible §3): Bone 3, Crimson 5, Crimson 4.
const FLASH_COLOUR := Color("#F6F0E2")
const HEAVY_FLASH := Color("#E04A5A")
const AFTER_COLOUR := Color("#B8293D")

var heavy: bool = false
var direction: Vector2 = Vector2.RIGHT
var _age: float = 0.0


## A rake at `at` (global) for a blow along `blow` (unit; ZERO: from the left).
static func spawn(parent: Node, at: Vector2, blow: Vector2, is_heavy: bool) -> ClawImpact:
	var impact := ClawImpact.new()
	impact.heavy = is_heavy
	impact.direction = blow.normalized() if blow != Vector2.ZERO else Vector2.RIGHT
	parent.add_child(impact)
	impact.global_position = PixelCamera.px(at)
	return impact


func _ready() -> void:
	z_index = Z_INDEX
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _age >= LIFE:
		return
	var colour: Color = (HEAVY_FLASH if heavy else FLASH_COLOUR) if _age < FLASH_SECONDS else AFTER_COLOUR
	for at: Vector2 in pixels():
		draw_rect(Rect2(at, Vector2.ONE), colour)


## The marks' pixels relative to the node, whole pixels, no repeats (tests).
func pixels() -> PackedVector2Array:
	var along: Vector2 = direction.orthogonal().rotated(TILT)
	var length: int = HEAVY_LENGTH if heavy else LENGTH
	var drawn := PackedVector2Array()
	for k: int in [-1, 0, 1]:
		var centre: Vector2 = direction * float(k * GAP)
		for step: int in length:
			var at: Vector2 = centre + along * (float(step) - (length - 1) * 0.5)
			var snapped_at: Vector2 = (at + Vector2(0.5, 0.5)).floor()
			if not drawn.has(snapped_at):
				drawn.append(snapped_at)
	return drawn

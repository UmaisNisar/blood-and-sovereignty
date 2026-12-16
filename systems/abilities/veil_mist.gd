class_name VeilMist
extends Sprite2D
## One puff of Blood Veil's trail (M14 plan E1): agent A2's `assets/vfx/veil_mist.png`, four 16×16 frames played
## once at FPS (dense with a crimson core, opening, tufts lifting, motes), centred LIFT px above the feet, then
## freed. BloodVeil leaves one where he dissolves and one every BloodVeil.PUFF_SPACING px of the path. Added to
## the location, so it stays where it was left.

const SHEET: Texture2D = preload("res://assets/vfx/veil_mist.png")
const FRAMES := 4
const FPS := 12.0
const LIFT := 6.0

var _age: float = 0.0


## A puff at `feet_global` under `parent`.
static func spawn(parent: Node, feet_global: Vector2) -> VeilMist:
	var made := VeilMist.new()
	made.name = "VeilMist"
	made.texture = SHEET
	made.hframes = FRAMES
	made.centered = true
	parent.add_child(made)
	made.global_position = BloodVeilRules.whole_pixels(feet_global - Vector2(0.0, LIFT))
	return made


func _physics_process(delta: float) -> void:
	_age += delta
	var shown: int = floori(_age * FPS)
	if shown >= FRAMES:
		queue_free()
		return
	frame = shown

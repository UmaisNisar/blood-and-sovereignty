class_name FireplaceFire
extends Node2D
## M14 (plan E11, R7): the HQ's live fireplace: agent A1's animated sheet (`slice_fireplace_anim.png`, 64 x 64
## frames in one row, about 10 fps; art_source/environment/M14_ATLAS_NOTES.md "The fireplace") and a warm light that
## pulses with the flames. Placed by the world builder under Sorted with its origin at the fireplace's feet (bottom
## centre, against the back wall), so it sorts like a prop. Its `FireLight` child is the light; the fire sound is tied
## to this node (`Sorted/FireplaceFire` in loc_demo_hq, agent U).
##
## Built as two sprites playing in step (A1's instruction): the frames lit normally, and the same frames through
## `prop_glow.gdshader`, which keeps only the Candle 4-6 pixels (flames, embers, the candles) bright under the night
## tint (Art Bible §8.1). The light's energy follows how much fire each frame shows (FRAME_FIRE, counted from the
## sheet), on energy only, within `amount` (Art Bible §8.1, §11.2: 6–8 %). Nothing random: a frame always looks and
## lights the same.

const GLOW_SHADER: Shader = preload("res://world/props/prop_glow.gdshader")
const CELL := Vector2i(64, 64)
## The Candle 4-6 pixels in each frame of the sheet (counted from slice_fireplace_anim.png): the light follows them.
const FRAME_FIRE: Array[int] = [152, 149, 164, 152, 159, 153]

## The animation sheet: frames of CELL in one row.
@export var sheet: Texture2D = null
@export var fps: float = 10.0
## The light's energy at rest and how far it moves with the flames (fraction of `energy`).
@export var energy: float = 1.5
@export_range(0.0, 0.1, 0.005) var amount: float = 0.08

var _sprites: Array[AnimatedSprite2D] = []
var _light: PointLight2D = null


func _ready() -> void:
	_light = get_node_or_null(^"FireLight") as PointLight2D
	if sheet == null:
		push_warning("FireplaceFire '%s' has no sheet; nothing to show." % name)
		return
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", fps)
	frames.set_animation_loop(&"default", true)
	var count: int = floori(sheet.get_width() / float(CELL.x))
	for i: int in count:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(i * CELL.x, 0, CELL.x, CELL.y)
		frames.add_frame(&"default", frame)
	for glow: bool in [false, true]:
		var sprite := AnimatedSprite2D.new()
		sprite.name = "Glow" if glow else "Fire"
		sprite.sprite_frames = frames
		sprite.centered = false
		sprite.offset = Vector2(-CELL.x / 2.0, -CELL.y)
		if glow:
			var glow_material := ShaderMaterial.new()
			glow_material.shader = GLOW_SHADER
			sprite.material = glow_material
		add_child(sprite)
		_sprites.append(sprite)
	# The fire plays; the glow never runs on its own clock, it shows whatever frame the fire shows.
	_sprites[1].animation = &"default"
	_sprites[0].play(&"default")
	_sprites[0].frame_changed.connect(_on_frame_changed)
	_on_frame_changed()


## The current frame (0-based), or -1 without a sheet.
func get_frame() -> int:
	return _sprites[0].frame if not _sprites.is_empty() else -1


## -1..1: how much fire the current frame shows against the sheet's range.
func intensity() -> float:
	var frame: int = get_frame()
	if frame < 0:
		return 0.0
	var lowest: int = FRAME_FIRE.min()
	var highest: int = FRAME_FIRE.max()
	var value: int = FRAME_FIRE[frame % FRAME_FIRE.size()]
	return clampf((value - (lowest + highest) / 2.0) / maxf(1.0, (highest - lowest) / 2.0), -1.0, 1.0)


func _on_frame_changed() -> void:
	if _sprites.size() > 1:
		_sprites[1].frame = _sprites[0].frame
	if _light != null:
		_light.energy = energy * (1.0 + amount * intensity())

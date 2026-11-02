extends Node
## Disposable M3 art test: Enhanced Senses and interactable highlights (Art Bible §4.3, §8.3).
## Not game architecture.
## - A full-screen colour-transform shader on a CanvasLayer above the world dims and cools it.
## - Each interactable gets a 1 px crimson rim built from its own frame's alpha, on a CanvasLayer above
##   the shader layer that follows the world camera, pulsing slowly. Clues also shed a few 1x1 particles.
## - With Senses off, every interactable shows a slowly blinking 1 px warm glint instead.
## Set [member strength] (0 = off, 1 = fully on) every frame; this node does the rest.

const ArtLocation := preload("res://tests/art_scene/art_location.gd")
const SENSES_SHADER: Shader = preload("res://tests/art_scene/senses.gdshader")

const CRIMSON_4 := Color("#B8293D")
const CRIMSON_5 := Color("#E04A5A")
const CANDLE_5 := Color("#FFD27A")
const SHADER_LAYER := 5
const RIM_LAYER := 6
const GLINT_PERIOD := 2.6  ## seconds between glints
const GLINT_ON := 0.35  ## seconds each glint stays lit


class Item:
	var sprite: Sprite2D
	var rim: Sprite2D
	var glint: Sprite2D
	var particles: CPUParticles2D
	var phase: float


var strength: float = 0.0

var _t: float = 0.0
var _items: Array[Item] = []
var _screen: ColorRect
var _screen_material: ShaderMaterial
var _rim_layer: CanvasLayer


func _ready() -> void:
	var shader_layer := CanvasLayer.new()
	shader_layer.name = "SensesShaderLayer"
	shader_layer.layer = SHADER_LAYER
	add_child(shader_layer)
	_screen_material = ShaderMaterial.new()
	_screen_material.shader = SENSES_SHADER
	_screen = ColorRect.new()
	_screen.name = "SensesScreen"
	_screen.material = _screen_material
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.visible = false
	shader_layer.add_child(_screen)
	_rim_layer = CanvasLayer.new()
	_rim_layer.name = "SensesRimLayer"
	_rim_layer.layer = RIM_LAYER
	_rim_layer.follow_viewport_enabled = true  # world coordinates, tracks the camera
	add_child(_rim_layer)


## Registers a location's interactables (its clues also get particles). Call once per location.
func add_items(interactables: Array[Sprite2D], clues: Array[Sprite2D]) -> void:
	for sprite: Sprite2D in interactables:
		var frame: Image = ArtLocation.frame_image(sprite.texture, sprite.flip_h)
		var item := Item.new()
		item.sprite = sprite
		item.phase = float(_items.size()) * 0.9
		item.rim = Sprite2D.new()
		item.rim.name = "%sRim" % sprite.name
		item.rim.texture = ImageTexture.create_from_image(_outline(frame))
		item.rim.centered = false
		item.rim.offset = sprite.offset - Vector2.ONE
		item.rim.position = sprite.global_position
		item.rim.visible = false
		_rim_layer.add_child(item.rim)
		item.glint = _make_glint(frame, sprite)
		if sprite in clues:
			item.particles = _make_particles(sprite)
		_items.append(item)


func _process(delta: float) -> void:
	_t += delta
	_screen.visible = strength > 0.001
	_screen_material.set_shader_parameter("strength", strength)
	for item: Item in _items:
		var shown: bool = item.sprite.is_visible_in_tree()
		item.rim.visible = shown and strength > 0.001
		# Opaque at full strength; the pulse brightens Crimson 4 toward Crimson 5 rather than fading it,
		# so the rim never sinks to the value of the object's own edge pixels.
		var pulse: float = 0.5 + 0.5 * sin(_t * 2.2 + item.phase)
		item.rim.modulate = Color(CRIMSON_4.lerp(CRIMSON_5, 0.6 * pulse), strength)
		var glint_phase: float = fposmod(_t + item.phase, GLINT_PERIOD)
		item.glint.visible = strength < 0.05 and glint_phase < GLINT_ON
		if item.particles != null:
			item.particles.visible = shown
			item.particles.emitting = shown and strength > 0.5


## A 1 px 4-neighbour outline around the frame's opaque pixels, on a canvas 1 px larger on every side.
func _outline(frame: Image) -> Image:
	var w: int = frame.get_width()
	var h: int = frame.get_height()
	var out := Image.create_empty(w + 2, h + 2, false, Image.FORMAT_RGBA8)
	for y: int in h + 2:
		for x: int in w + 2:
			if _opaque(frame, x - 1, y - 1):
				continue
			if _opaque(frame, x, y - 1) or _opaque(frame, x - 2, y - 1) or _opaque(frame, x - 1, y) \
					or _opaque(frame, x - 1, y - 2):
				out.set_pixel(x, y, Color.WHITE)  # tinted by the rim's modulate
	return out


func _opaque(frame: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < frame.get_width() and y < frame.get_height() and frame.get_pixel(x, y).a > 0.0


## One warm pixel on the object's top edge (its topmost row, rightmost opaque pixel), unshaded.
func _make_glint(frame: Image, sprite: Sprite2D) -> Sprite2D:
	var spot := Vector2i.ZERO
	var found: bool = false
	for y: int in frame.get_height():
		for x: int in range(frame.get_width() - 1, -1, -1):
			if frame.get_pixel(x, y).a > 0.0:
				spot = Vector2i(x, y)
				found = true
				break
		if found:
			break
	var img := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, CANDLE_5)
	var glint := Sprite2D.new()
	glint.name = "Glint"
	glint.texture = ImageTexture.create_from_image(img)
	glint.centered = false
	glint.position = sprite.offset + Vector2(spot)
	glint.material = ArtLocation.unshaded_material()
	glint.visible = false
	sprite.add_child(glint)
	return glint


## A few 1x1 crimson particles rising from the clue (no texture: CPUParticles2D draws 1x1 squares).
func _make_particles(sprite: Sprite2D) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.name = "%sParticles" % sprite.name
	particles.position = sprite.global_position + Vector2(0.0, -6.0)
	particles.amount = 6
	particles.lifetime = 1.8
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(6.0, 2.0)
	particles.direction = Vector2(0.0, -1.0)
	particles.spread = 8.0
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = 5.0
	particles.initial_velocity_max = 9.0
	particles.color = CRIMSON_5
	particles.use_fixed_seed = true  # identical particles on every run, so captures are deterministic
	particles.seed = 1888 + _items.size()
	particles.emitting = false
	_rim_layer.add_child(particles)
	return particles

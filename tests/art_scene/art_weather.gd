extends Node2D
## Disposable M3 art test: per-location weather (Art Bible §8.2). Not game architecture.
## - Rain: 1 px streaks at one consistent angle in two depth layers plus 1-2 px ground splashes, all
##   drawn by this one canvas item from fixed pools. Drops are anchored in the world and wrapped into
##   the view, and every one is drawn on a whole pixel.
## - Fog: tiling quantised noise sprites (3 alpha steps) that scroll in whole pixels.
## Rain and fog are unshaded: they are atmosphere, not surfaces, so the night tint and lights skip them.

const NIGHT_6 := Color("#5A7096")
const NIGHT_7 := Color("#8397B8")
const SLOPE := -0.25  ## px sideways per px down: the one rain angle
const VIEW := Vector2(640.0, 360.0)
const MARGIN := 16.0
const FAR_COUNT := 70
const NEAR_COUNT := 120
const FAR_LENGTH := 3
const NEAR_LENGTH := 7
const FAR_SPEED := 230.0
const NEAR_SPEED := 380.0
const SPLASH_POOL := 40
const SPLASH_RATE := 50.0  ## splashes per second across the view
const SPLASH_LIFE := 0.15

var _rain: bool = false
var _rng := RandomNumberGenerator.new()
var _far: PackedVector2Array = []
var _near: PackedVector2Array = []
var _far_tex: ImageTexture
var _near_tex: ImageTexture
var _splash_pos: PackedVector2Array = []
var _splash_age: PackedFloat32Array = []
var _splash_debt: float = 0.0
var _ground: Rect2
var _view_origin: Vector2 = Vector2.ZERO
var _fogs: Array[Sprite2D] = []
var _fog_speed: Array[float] = []
var _fog_scroll: Array[float] = []


func _ready() -> void:
	material = _unshaded()


## Turns rain on. Splashes land only inside `ground` (local px).
func setup_rain(ground: Rect2) -> void:
	_rain = true
	_ground = ground
	_rng.seed = 2601
	var size := VIEW + Vector2(MARGIN, MARGIN) * 2.0
	for i: int in FAR_COUNT:
		_far.append(Vector2(_rng.randf() * size.x, _rng.randf() * size.y))
	for i: int in NEAR_COUNT:
		_near.append(Vector2(_rng.randf() * size.x, _rng.randf() * size.y))
	_far_tex = _streak(FAR_LENGTH, Color(NIGHT_6, 0.45))
	_near_tex = _streak(NEAR_LENGTH, Color(NIGHT_7, 0.38))
	_splash_pos.resize(SPLASH_POOL)
	_splash_age.resize(SPLASH_POOL)
	_splash_age.fill(SPLASH_LIFE)


## Adds a fog sprite over `rect` (local px). `thicker_down` fades the fog in from the top of the rect,
## for the band that sits over the canal.
func add_fog(rect: Rect2, opacity: float, speed: float, thicker_down: bool, noise_seed: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.014
	noise.fractal_octaves = 2
	var h: int = int(rect.size.y) if thicker_down else 128
	var source: Image = noise.get_seamless_image(256, h)
	var img := Image.create_empty(256, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		var ramp: float = clampf(float(y) / (h * 0.55), 0.0, 1.0) if thicker_down else 1.0
		for x: int in 256:
			var v: float = source.get_pixel(x, y).r * (0.55 + 0.45 * ramp) if thicker_down else source.get_pixel(x, y).r
			var level: float = 0.0
			if v >= 0.64:
				level = 1.0
			elif v >= 0.5:
				level = 0.5
			img.set_pixel(x, y, Color(NIGHT_7, level))
	var fog := Sprite2D.new()
	fog.name = "Fog%d" % _fogs.size()
	fog.texture = ImageTexture.create_from_image(img)
	fog.centered = false
	fog.position = rect.position
	fog.region_enabled = true
	fog.region_rect = Rect2(Vector2.ZERO, rect.size)
	fog.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fog.modulate = Color(1, 1, 1, opacity)
	fog.material = _unshaded()
	fog.show_behind_parent = true  # under the rain this node draws
	add_child(fog)
	_fogs.append(fog)
	_fog_speed.append(speed)
	_fog_scroll.append(0.0)


func _process(delta: float) -> void:
	for i: int in _fogs.size():
		_fog_scroll[i] += _fog_speed[i] * delta
		_fogs[i].region_rect.position.x = floorf(_fog_scroll[i] + 0.5)
	if not _rain:
		return
	_view_origin = get_global_transform_with_canvas().affine_inverse() * Vector2.ZERO
	var far_step := Vector2(SLOPE, 1.0) * FAR_SPEED * delta
	var near_step := Vector2(SLOPE, 1.0) * NEAR_SPEED * delta
	for i: int in _far.size():
		_far[i] += far_step
	for i: int in _near.size():
		_near[i] += near_step
	for i: int in SPLASH_POOL:
		_splash_age[i] += delta
	_splash_debt += SPLASH_RATE * delta
	while _splash_debt >= 1.0:
		_splash_debt -= 1.0
		_spawn_splash()
	queue_redraw()


func _draw() -> void:
	if not _rain:
		return
	_draw_drops(_far, _far_tex)
	_draw_drops(_near, _near_tex)
	var splash := Color(NIGHT_7, 0.55)
	for i: int in SPLASH_POOL:
		var age: float = _splash_age[i]
		if age >= SPLASH_LIFE:
			continue
		if age < SPLASH_LIFE * 0.4:
			draw_rect(Rect2(_splash_pos[i], Vector2.ONE), splash)
		else:  # the drop spreads into two pixels either side
			draw_rect(Rect2(_splash_pos[i] + Vector2(-1.0, 0.0), Vector2.ONE), splash)
			draw_rect(Rect2(_splash_pos[i] + Vector2(1.0, 0.0), Vector2.ONE), splash)


func _draw_drops(drops: PackedVector2Array, tex: ImageTexture) -> void:
	var base := _view_origin - Vector2(MARGIN, MARGIN)
	var size := VIEW + Vector2(MARGIN, MARGIN) * 2.0
	for p: Vector2 in drops:
		var q := base + Vector2(fposmod(p.x - base.x, size.x), fposmod(p.y - base.y, size.y))
		draw_texture(tex, (q + Vector2(0.5, 0.5)).floor())


func _spawn_splash() -> void:
	var view := Rect2(_view_origin, VIEW).intersection(_ground)
	if view.size.x < 2.0 or view.size.y < 2.0:
		return
	for i: int in SPLASH_POOL:
		if _splash_age[i] >= SPLASH_LIFE:
			_splash_age[i] = 0.0
			_splash_pos[i] = (view.position + Vector2(_rng.randf() * view.size.x, _rng.randf() * view.size.y)).floor()
			return


## A 1 px streak, `length` px tall, leaning at SLOPE (top right to bottom left, the way it falls).
func _streak(length: int, color: Color) -> ImageTexture:
	var width: int = floori((length - 1) * absf(SLOPE)) + 1
	var img := Image.create_empty(width, length, false, Image.FORMAT_RGBA8)
	for i: int in length:
		img.set_pixel(floori((length - 1 - i) * absf(SLOPE)), i, color)
	return ImageTexture.create_from_image(img)


static func _unshaded() -> CanvasItemMaterial:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return mat

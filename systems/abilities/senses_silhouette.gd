class_name SensesSilhouette
extends RefCounted
## One sensed figure (M14 plan E12): a mirror of a character's or enemy's sprite on the Enhanced Senses rim layer,
## drawn as the 1 px inner edge of its opaque pixels in one colour (`senses_silhouette.gdshader`). Unlike
## SensesRim, which reads a still clue once, it copies the sprite's frame every update, so it follows an animated
## figure; and it is never hidden by a character's body (it is drawn on one). The rim layer sits above the
## world, so the edge shows through props and walls: what makes "sensing" an enemy behind cover.
##
## Reads a Sprite2D (texture, region, sheet frame, flips, offset) or an AnimatedSprite2D (its current frame).

const SHADER: Shader = preload("res://systems/abilities/senses_silhouette.gdshader")

var source: CanvasItem
var mirror: Sprite2D
var colour: Color = Color.WHITE


## A silhouette of `figure` on `layer`, or null when `figure` isn't a Sprite2D or an AnimatedSprite2D.
static func create(figure: CanvasItem, layer: CanvasLayer, tint: Color) -> SensesSilhouette:
	if not (figure is Sprite2D or figure is AnimatedSprite2D):
		return null
	var made := SensesSilhouette.new()
	made.source = figure
	made.colour = tint
	made.mirror = Sprite2D.new()
	made.mirror.name = "%sSilhouette" % figure.name
	made.mirror.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material := ShaderMaterial.new()
	material.shader = SHADER
	made.mirror.material = material
	made.mirror.visible = false
	layer.add_child(made.mirror)
	return made


## One frame at `alpha` (Senses' strength times any fade): copies the figure's frame and place. Hidden while
## the figure is hidden or `alpha` is about 0.
func update(alpha: float) -> void:
	if not is_instance_valid(source) or not is_instance_valid(mirror):
		return
	var shown: bool = alpha > SensesRim.VISIBLE_STRENGTH and source.is_visible_in_tree()
	mirror.visible = shown
	if not shown:
		return
	_copy_frame()
	mirror.global_transform = source.get_global_transform()
	(mirror.material as ShaderMaterial).set_shader_parameter(&"colour", Color(colour, colour.a * alpha))


func is_shown() -> bool:
	return is_instance_valid(mirror) and mirror.visible


func free_nodes() -> void:
	if is_instance_valid(mirror):
		mirror.queue_free()


func _copy_frame() -> void:
	if source is Sprite2D:
		var sprite := source as Sprite2D
		mirror.texture = sprite.texture
		mirror.hframes = sprite.hframes
		mirror.vframes = sprite.vframes
		mirror.frame = sprite.frame
		mirror.region_enabled = sprite.region_enabled
		mirror.region_rect = sprite.region_rect
		mirror.centered = sprite.centered
		mirror.offset = sprite.offset
		mirror.flip_h = sprite.flip_h
		mirror.flip_v = sprite.flip_v
	else:
		var animated := source as AnimatedSprite2D
		var frames: SpriteFrames = animated.sprite_frames
		var has_frame: bool = frames != null and frames.has_animation(animated.animation) \
				and animated.frame < frames.get_frame_count(animated.animation)
		mirror.texture = frames.get_frame_texture(animated.animation, animated.frame) if has_frame else null
		mirror.hframes = 1
		mirror.vframes = 1
		mirror.region_enabled = false
		mirror.centered = animated.centered
		mirror.offset = animated.offset
		mirror.flip_h = animated.flip_h
		mirror.flip_v = animated.flip_v

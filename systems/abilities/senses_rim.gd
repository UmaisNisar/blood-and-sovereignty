class_name SensesRim
extends RefCounted
## One clue's Enhanced Senses highlight (M7 plan D6; Art Bible §8.3, ported from the approved M3 test
## `tests/art_scene/art_senses.gd`): a 1 px opaque crimson rim built from the visual's own alpha, pulsing from
## Crimson 4 toward Crimson 5, and a few 1×1 crimson particles. Both live on EnhancedSenses' rim layer, above
## the dimmed world and below the UI, and follow the visual each frame.
##
## While a character's body overlaps the clue's drawn pixels (their bounding box), the rim and particles are
## hidden: they sit above the whole world, so they would otherwise be drawn over a person standing on the clue
## (M7 lead decision; EnhancedSenses gathers the bodies). Rectangles only, so the result is deterministic.
##
## Visuals it can read: a Prop (the M3 atlas cell it draws) or a Sprite2D (its texture, region and frame,
## flips applied). Built once: a Sprite2D that later changes frame keeps the first frame's rim.

const CRIMSON_4 := Color("#B8293D")
const CRIMSON_5 := Color("#E04A5A")
## What a rim marks (M14 plan E12): a clue or piece of evidence (crimson, the M7 look) or an interactable that
## matters to the story (Candle 5 toward Candle 6, the M3 "interactable" glint colour, so it reads apart from
## evidence; Art Bible §8.3).
## M14 §4G F1 adds three for the investigation marks (world/components/senses_*.gd; appended, so saved scenes keep
## their numbers): SUSPICIOUS (Candle 3 toward Candle 4, amber: "look closer"), DISTURBANCE (Bone 1 toward Bone 3,
## pale: something moved, forced or dropped) and LEAD (Bone 3 toward Crimson 5: it bears on a lead Adrian is
## following). Each mark also carries a shape (a glyph, a pip, scratches), never colour alone (Art Bible §9).
enum Kind { CLUE, KEY, SUSPICIOUS, DISTURBANCE, LEAD }
## Each kind's pulse: from the first colour toward the second.
const COLOURS: Dictionary[Kind, Array] = {
	Kind.CLUE: [CRIMSON_4, CRIMSON_5],
	Kind.KEY: [Color("#FFD27A"), Color("#FFF1C9")],
	Kind.SUSPICIOUS: [Color("#C9741F"), Color("#F0A033")],
	Kind.DISTURBANCE: [Color("#B9AE98"), Color("#F6F0E2")],
	Kind.LEAD: [Color("#F6F0E2"), CRIMSON_5],
}
## The pulse and the particles, exactly as M3 measured them.
const PULSE_SPEED := 2.2
const PULSE_REACH := 0.6
const PHASE_STEP := 0.9
const PARTICLE_OFFSET := Vector2(0.0, -6.0)
## Below this strength Senses counts as off: nothing is drawn.
const VISIBLE_STRENGTH := 0.001
## Particles emit only while Senses is mostly on.
const EMIT_STRENGTH := 0.5

var visual: CanvasItem
var rim: Sprite2D
var particles: CPUParticles2D = null
## Where the frame's top-left pixel sits relative to the visual's origin.
var origin: Vector2 = Vector2.ZERO
## The bounding box of the frame's opaque pixels, relative to the visual's origin. Empty: nothing to cover.
var drawn_rect: Rect2 = Rect2()
var phase: float = 0.0
var kind: Kind = Kind.CLUE


## A rim for `visual` on `layer`, or null (with a warning) when `visual` isn't a Prop or a Sprite2D with a
## readable texture. `index` staggers the pulse and seeds the particles, as M3 did.
static func create(source: CanvasItem, layer: CanvasLayer, index: int, with_particles: bool,
		rim_kind: Kind = Kind.CLUE) -> SensesRim:
	var frame: Image = frame_image(source)
	if frame == null:
		push_warning("SensesRim: %s is not a Prop or a Sprite2D with a readable texture; no rim." % source.name)
		return null
	var made := SensesRim.new()
	made.visual = source
	made.kind = rim_kind
	made.origin = frame_origin(source)
	var used: Rect2i = frame.get_used_rect()
	made.drawn_rect = Rect2(made.origin + Vector2(used.position), Vector2(used.size)) if used.has_area() else Rect2()
	made.phase = float(index) * PHASE_STEP
	made.rim = Sprite2D.new()
	made.rim.name = "%sRim" % source.name
	made.rim.texture = ImageTexture.create_from_image(outline(frame))
	made.rim.centered = false
	made.rim.visible = false
	layer.add_child(made.rim)
	if with_particles:
		made.particles = _make_particles(index, COLOURS[rim_kind][1] as Color)
		layer.add_child(made.particles)
	made.follow()
	return made


## The visual's current frame as RGBA8, flips applied; null when it can't be read.
static func frame_image(source: CanvasItem) -> Image:
	if source is Prop:
		var prop := source as Prop
		return _rgba(prop.texture().get_image()).get_region(prop.cell_region())
	var sprite := source as Sprite2D
	if sprite == null or sprite.texture == null:
		return null
	var whole: Image = sprite.texture.get_image()
	if whole == null:
		return null
	var image: Image = _rgba(whole)
	var base := Rect2(Vector2.ZERO, Vector2(image.get_size()))
	if sprite.region_enabled:
		base = sprite.region_rect
	var cell: Vector2 = base.size / Vector2(sprite.hframes, sprite.vframes)
	var frame := Rect2i(Rect2(base.position + Vector2(sprite.frame_coords) * cell, cell))
	image = image.get_region(frame)
	if sprite.flip_h:
		image.flip_x()
	if sprite.flip_v:
		image.flip_y()
	return image


## Where the frame's top-left pixel is drawn, relative to the visual's origin.
static func frame_origin(source: CanvasItem) -> Vector2:
	if source is Prop:
		return (source as Prop).draw_rect_local().position
	var sprite := source as Sprite2D
	return sprite.get_rect().position if sprite != null else Vector2.ZERO


## A 1 px 4-neighbour outline around the frame's opaque pixels, on a canvas 1 px larger on every side. White,
## so the rim's modulate gives it its colour.
static func outline(frame: Image) -> Image:
	var w: int = frame.get_width()
	var h: int = frame.get_height()
	var out := Image.create_empty(w + 2, h + 2, false, Image.FORMAT_RGBA8)
	for y: int in h + 2:
		for x: int in w + 2:
			if _opaque(frame, x - 1, y - 1):
				continue
			if _opaque(frame, x, y - 1) or _opaque(frame, x - 2, y - 1) or _opaque(frame, x - 1, y) \
					or _opaque(frame, x - 1, y - 2):
				out.set_pixel(x, y, Color.WHITE)
	return out


## Moves the rim and particles onto the visual (whole pixels: floor(v + 0.5), TDD §2.2). The rim takes the
## visual's rotation and scale too (M14: the quay's drag marks are rotated decals; until then a rotated clue's
## rim stood unrotated beside it).
func follow() -> void:
	var xform: Transform2D = visual.get_global_transform()
	var at: Vector2 = xform * (origin - Vector2.ONE)
	rim.position = Vector2(floorf(at.x + 0.5), floorf(at.y + 0.5))
	rim.rotation = xform.get_rotation()
	rim.scale = xform.get_scale()
	if particles != null:
		particles.position = visual.get_global_transform().origin + PARTICLE_OFFSET


## The clue's drawn pixels in world coordinates (their bounding box, if the visual is rotated).
func world_rect() -> Rect2:
	return visual.get_global_transform() * drawn_rect


## True when one of `bodies` (world rectangles) overlaps the clue's drawn pixels. Touching edges don't count.
func is_covered(bodies: Array[Rect2]) -> bool:
	if not drawn_rect.has_area():
		return false
	var mine: Rect2 = world_rect()
	for body: Rect2 in bodies:
		if mine.intersects(body):
			return true
	return false


## One frame of the highlight at Senses `strength` (0 off, 1 fully on), `time` seconds in. `bodies` are the
## characters' body rectangles in world coordinates; one over the clue hides the rim and particles.
func update(time: float, strength: float, bodies: Array[Rect2] = [] as Array[Rect2]) -> void:
	follow()
	var shown: bool = visual.is_visible_in_tree() and not is_covered(bodies)
	rim.visible = shown and strength > VISIBLE_STRENGTH
	# Opaque at full strength; the pulse brightens Crimson 4 toward Crimson 5 rather than fading it, so the rim
	# never sinks to the value of the object's own edge pixels (M3).
	var pulse: float = 0.5 + 0.5 * sin(time * PULSE_SPEED + phase)
	var low: Color = COLOURS[kind][0]
	rim.modulate = Color(low.lerp(COLOURS[kind][1] as Color, PULSE_REACH * pulse), strength)
	if particles != null:
		particles.visible = shown and strength > VISIBLE_STRENGTH
		particles.emitting = shown and strength > EMIT_STRENGTH


func free_nodes() -> void:
	if is_instance_valid(rim):
		rim.queue_free()
	if particles != null and is_instance_valid(particles):
		particles.queue_free()


## A few 1×1 crimson particles rising from the clue (no texture: CPUParticles2D draws 1×1 squares). A fixed
## seed per clue, so captures are the same on every run (M3).
static func _make_particles(index: int, colour: Color = CRIMSON_5) -> CPUParticles2D:
	var made := CPUParticles2D.new()
	made.name = "SensesParticles%d" % index
	made.amount = 6
	made.lifetime = 1.8
	made.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	made.emission_rect_extents = Vector2(6.0, 2.0)
	made.direction = Vector2(0.0, -1.0)
	made.spread = 8.0
	made.gravity = Vector2.ZERO
	made.initial_velocity_min = 5.0
	made.initial_velocity_max = 9.0
	made.color = colour
	made.use_fixed_seed = true
	made.seed = 1888 + index
	made.emitting = false
	made.visible = false
	return made


static func _opaque(frame: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < frame.get_width() and y < frame.get_height() and frame.get_pixel(x, y).a > 0.0


## An uncompressed RGBA8 copy, so get_pixel and get_region behave the same for every import setting.
static func _rgba(image: Image) -> Image:
	var copy: Image = image.duplicate()
	if copy.is_compressed():
		copy.decompress()
	copy.convert(Image.FORMAT_RGBA8)
	return copy

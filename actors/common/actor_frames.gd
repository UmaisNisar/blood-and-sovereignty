class_name ActorFrames
extends RefCounted
## Plays a `SpriteFrames`' idle and walk animations on a plain `Sprite2D`, chosen by facing as Adrian's are
## (PlayerAnimator): rows `down`, `up` and `right`, left being the right row mirrored (M13 plan H7). Enemies,
## guards and NPCs with `frames` set use it; without frames they keep their greybox look.
##
## Why a Sprite2D and not an AnimatedSprite2D: everything that reads the figure keeps working unchanged. The
## Senses rim (SensesRim) reads a Sprite2D's texture, the hit flash swaps the sprite's material, and the
## enemy's node layout (`Sprite`) stays the same. Each frame's texture (an AtlasTexture of the sheet) is put on
## the sprite as the animation advances.
##
## Animation names, as in `actors/player/adrian_frames.tres`: `idle_<row>` and `walk_<row>`. An enemy's frames
## may also carry pose animations, `<pose>_<row>` or `<pose>` (`wind_up`, `strike`, `staggered`, `defeated`);
## EnemyVisuals uses them when present and otherwise draws the pose from the idle frame. A row-less pose is
## drawn facing right and mirrored by the last left or right facing (side_flip).

const ROW_DOWN := &"down"
const ROW_UP := &"up"
const ROW_SIDE := &"right"
## Facing hysteresis around the diagonals, tan(45° + 15°): a chase near 45° doesn't flicker between rows
## (Adrian's facing uses the same 15°, PlayerMotion.facing_hysteresis_degrees).
const ROW_HYSTERESIS := 1.732
const GAITS: Array[String] = ["walk", "patrol", "run"]

var frames: SpriteFrames
var row: StringName = ROW_DOWN
## True when facing left: the right row, mirrored.
var flip: bool = false
## The last left or right facing (true: left), kept through up and down facings: the mirror of a pose drawn
## facing right only (`<pose>` with no row, e.g. the enemies' react sheet).
var side_flip: bool = false
## The animation playing, or empty when none is (a held fallback pose).
var animation: StringName = &""
var frame: int = 0
var _elapsed: float = 0.0


func _init(source: SpriteFrames) -> void:
	frames = source


## Faces `direction`: the side row when it is mostly horizontal, otherwise down or up. A zero direction keeps
## the facing. Only the side row is ever mirrored.
func face(direction: Vector2) -> void:
	if direction.length() < 0.01:
		return
	if absf(direction.x) > 0.01:
		side_flip = direction.x < 0.0
	var side: bool = absf(direction.x) > absf(direction.y) * ROW_HYSTERESIS
	if row == ROW_SIDE:
		side = absf(direction.x) * ROW_HYSTERESIS >= absf(direction.y)
	if side:
		row = ROW_SIDE
		flip = direction.x < 0.0
	else:
		row = ROW_UP if direction.y < 0.0 else ROW_DOWN
		flip = false


## The animation for `base` in the current row (`<base>_<row>`, else `<base>`), or empty when the frames
## have neither.
func resolve(base: StringName) -> StringName:
	var in_row := StringName("%s_%s" % [base, row])
	if frames.has_animation(in_row) and frames.get_frame_count(in_row) > 0:
		return in_row
	if frames.has_animation(base) and frames.get_frame_count(base) > 0:
		return base
	return &""


## Whether `animation_name` is shown mirrored: a row animation by the facing, a row-less one by side_flip.
func flip_for(animation_name: StringName) -> bool:
	return flip if String(animation_name).ends_with("_" + String(row)) else side_flip


## Plays `animation_name` from its first frame, unless it is already playing. Turning while walking keeps the
## stride's frame and progress, as Adrian's walk does; so does changing gait (M14: `walk`, `patrol` and `run`
## share their six frames' meaning), so a patrol breaking into a run has no hitch.
func play(animation_name: StringName) -> void:
	if animation_name == animation:
		return
	var keep_stride: bool = is_gait(animation_name) and is_gait(animation)
	animation = animation_name
	if keep_stride:
		frame = mini(frame, frames.get_frame_count(animation_name) - 1)
	else:
		frame = 0
		_elapsed = 0.0


## A walking cycle: `walk`, `patrol` or `run`, in any row.
static func is_gait(animation_name: StringName) -> bool:
	for gait: String in GAITS:
		if String(animation_name).begins_with(gait):
			return true
	return false


## Holds no animation (a fallback pose shows a fixed frame); the next play() starts from the first frame.
func stop() -> void:
	animation = &""
	frame = 0
	_elapsed = 0.0


## Advances the playing animation by `delta` seconds, at the frames' own speed and per-frame durations.
## A looping animation wraps; another holds its last frame.
func advance(delta: float) -> void:
	if animation.is_empty():
		return
	var speed: float = frames.get_animation_speed(animation)
	var count: int = frames.get_frame_count(animation)
	if speed <= 0.0 or count <= 1:
		return
	_elapsed += delta
	var length: float = frames.get_frame_duration(animation, frame) / speed
	while _elapsed >= length:
		if frame == count - 1 and not frames.get_animation_loop(animation):
			_elapsed = 0.0
			return
		_elapsed -= length
		frame = (frame + 1) % count
		length = frames.get_frame_duration(animation, frame) / speed


## The texture of the frame showing now, or null when nothing is playing.
func texture() -> Texture2D:
	if animation.is_empty():
		return null
	return frames.get_frame_texture(animation, frame)


## The first frame of `base` in the current row (`idle` for the fallback poses), or null.
func first_texture(base: StringName) -> Texture2D:
	var found: StringName = resolve(base)
	return frames.get_frame_texture(found, 0) if not found.is_empty() else null


## `texture` lying on the ground (the fallback defeated pose): turned a quarter so the head points away from
## the facing (as the greybox figure falls backwards), mirrored first when facing left. Whole pixels only: a
## quarter turn never resamples.
static func lying_image(texture: Texture2D, facing_left: bool) -> Image:
	var image: Image = texture.get_image().duplicate()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	if facing_left:
		image.flip_x()
	image.rotate_90(CLOCKWISE if facing_left else COUNTERCLOCKWISE)
	return image

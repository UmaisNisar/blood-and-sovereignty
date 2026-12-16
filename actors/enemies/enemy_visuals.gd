class_name EnemyVisuals
extends RefCounted
## What an `Enemy` shows (M8 plan D6, D15; Art Bible §7, §8.3): its greybox pose (EnemyLook), the strike
## telegraph, the left/right flip and the Enhanced Senses tell. Split from Enemy so the node keeps to
## perceiving and applying its brain.
##
## The Senses rim (SensesRim) reads the sprite's texture **once**, when it is registered, so a tell is
## registered after the pose's texture is set, and removed when the tell ends. Without an EnhancedSenses node
## in the tree (tests, tools) nothing is registered.
##
## **Sprite frames (M13 plan H7):** with `frames` (the enemy's export) the figure is the frames' art, played
## on the same Sprite2D by ActorFrames: idle or walk in the row of its facing, left mirrored. Without frames
## nothing changes: the greybox poses and the flip exactly as in M8. A framed enemy's poses are the frames'
## own pose animations when it has them (ActorFrames), and otherwise drawn from the facing row's first idle
## frame, whole pixels only: the wind-up rears up FALLBACK_RISE px, the strike lunges FALLBACK_LUNGE px along
## the facing, the stagger is EnemyStaggerLook's (below), and the defeated figure lies on the
## ground (a quarter turn). The telegraph outline (the wind-up's shape tell) is the same either way. The rim
## always reads the texture showing; when that changes during a tell (an animated pose), the tell is
## registered again on the new frame with its pulse phase kept.
##
## **Stances (M14 plan E10, owner R19):** a framed enemy's idle and walk follow its EnemyStance: the stance's own
## animation when the frames have it (`patrol`, `look`, `suspicious`, `run`, `alert`: EnemyStance.ANIMATIONS; the
## Sable guard's and keeper's frames have all of them since M14), otherwise placeholders on the M13 frames: a
## suspicious figure standing leans LEAN px toward what it faces, an alert one walks and breathes ALERT_GAIT
## times faster. The greybox look has no stances. **The takedown rim:** while
## TakedownCue says Adrian could take this enemy down, a 1 px rim built from the figure showing (SensesRim's
## outline) pulses between Crimson 3 and Crimson 4 over it, in the world (not the Senses layer).
##
## **The stagger (M14 plan §4D H6):** the staggered pose (the frames' `staggered`, else the hunched greybox or the
## first idle frame) is moved and leaned by EnemyStaggerLook over the stagger window: knocked back along the blow,
## reeling off balance, then recovering in its last moments. Enemy feeds it the brain's stagger timer
## (set_stagger_time) and the blow (begin_stagger). It is never the lying figure, and leaving the stagger puts the
## normal pose back exactly.
##
## **M14 §4G F1 (owner brief §4: telegraphs, punishable openings, recoil, death distinct from incapacitation):**
## - **The opening** (OPEN, the brain's RECOVER after a strike): the spent strike held, the figure still thrown
##   FALLBACK_LUNGE px along it and leaned OPEN_LEAN px into it, one px low, easing back upright over the window; the
##   greybox shows its strike pose (the arm still out). With Senses on it carries the tell, like a wind-up.
## - **The strike's contact:** the telegraph's slash (StrikeTelegraph.show_slash) while the strike is out.
## - **The recoil:** a framed flinch also jolts the figure FLINCH_FRAMED_PIXELS along the blow.
## - **Going down** (begin_fall, then animate_down each frame while defeated): EnemyFallLook's two falls, a death
##   thrown along the killing blow or a feed's victim sagging where he stood, ending on the lying figure (head along
##   the blow, or toward Adrian). The drained body is drawn in EnemyFallLook's pale drained palette (QA S3: readable at
##   1×; a texture, so the embrace's `self_modulate` flash and the hit flash's material never fight it) and breathes.

const FALLBACK_RISE := 2
const FALLBACK_LUNGE := 2
const LEAN := 1
const ALERT_GAIT := 1.5
const RIM_DARK := Color("#8C1A2B")
const RIM_LIGHT := Color("#B8293D")
const RIM_PULSE_SPEED := 4.0
## The flinch (M14: a hit it survives): A2's `interrupted_<row>` frames (the jolt,
## then recovering; 8 fps, frame 1 held) for FLINCH_FRAMED_SECONDS when the frames have them, over an idle or
## walking figure only (a wind-up or stagger keeps its pose); otherwise the placeholder: the figure jolts
## FLINCH_PIXELS whole pixels for FLINCH_SECONDS.
const FLINCH_ANIMATION := &"interrupted"
const FLINCH_FRAMED_SECONDS := 0.3
const FLINCH_PIXELS := 2
const FLINCH_SECONDS := 0.15
## §4G F1: the framed flinch's recoil along the blow, px.
const FLINCH_FRAMED_PIXELS := 1
## §4G F1: the opening after a strike (the brain's RECOVER): not an EnemyLook pose, the spent strike.
const OPEN := &"open"
const OPEN_LEAN := 2

var sprite: Sprite2D
var telegraph: StrikeTelegraph
## The node the rim is registered under (the enemy).
var _owner: Node
var _looks: Dictionary = {}
var _tell: bool = false
## The framed look, or null for the greybox.
var _frames: ActorFrames = null
var _pose: StringName = EnemyLook.IDLE
var _walking: bool = false
## The fallback defeated figure, made once per frame and facing.
var _lying: ImageTexture = null
var _lying_key: Array = []
var _stance: EnemyStance.Stance = EnemyStance.Stance.CALM
var _rim: Sprite2D = null
var _rim_key: Array = []
var _time: float = 0.0
var _flinch_left: float = 0.0
var _flinch_shift: Vector2 = Vector2.ZERO
## True while the flinch shows A2's frames rather than the jolt.
var _flinch_framed: bool = false
## H6: the blow that staggered it, and the stagger window's elapsed and remaining seconds.
var _stagger_blow: Vector2 = Vector2.ZERO
var _stagger_elapsed: float = 0.0
var _stagger_left: float = 1.0
var _stagger_cache: Dictionary = {}
var _stagger_pose: Dictionary = {}
## §4G F1: the opening's elapsed and remaining seconds; the fall under way (-1: none) and its pose.
var _open_elapsed: float = 0.0
var _open_left: float = 1.0
var _fall_kind: EnemyFallLook.Kind = EnemyFallLook.Kind.DEATH
var _fall_toward: Vector2 = Vector2.ZERO
var _fall_elapsed: float = -1.0
var _fall_pose: Dictionary = {}
var _landed: bool = false
var _drained_cache: Dictionary = {}


func _init(owner_node: Node, figure: Sprite2D, strike_telegraph: StrikeTelegraph, head: Color, body: Color,
		hands: Color, frames: SpriteFrames = null) -> void:
	_owner = owner_node
	sprite = figure
	telegraph = strike_telegraph
	_looks = EnemyLook.textures(head, body, hands)
	if frames != null:
		_frames = ActorFrames.new(frames)
	sprite.centered = false
	sprite.offset = -Vector2(EnemyLook.FEET)
	telegraph.visible = false
	show_pose(EnemyLook.IDLE)


## The greybox texture of `pose` (shown only without frames).
func texture(pose: StringName) -> Texture2D:
	return _looks[pose]


func has_frames() -> bool:
	return _frames != null


## The framed look's player (row, animation, frame), or null for the greybox.
func get_frames() -> ActorFrames:
	return _frames


func get_pose() -> StringName:
	return _pose


## Shows `pose`. `tell` registers the Senses rim on it; otherwise any rim is removed.
func show_pose(pose: StringName, tell: bool = false) -> void:
	_pose = pose
	if pose != EnemyLook.DEFEATED:
		sprite.modulate = Color.WHITE
	if pose == EnemyLook.STAGGERED:
		_show_stagger()
	elif pose == OPEN:
		_show_leaned(_open_base(), _open_offset(), _open_lean())
	elif pose == EnemyLook.DEFEATED and _fall_elapsed >= 0.0:
		_show_fall()
	elif _frames == null:
		sprite.texture = _looks[pose]
		sprite.offset = -Vector2(EnemyLook.FEET)
	else:
		_show_framed()
	_set_tell(tell)


## H6: the stagger begins, from a blow along `blow` (ZERO: straight back from the facing).
func begin_stagger(blow: Vector2) -> void:
	_stagger_blow = blow
	_stagger_elapsed = 0.0
	_stagger_left = 1.0


## H6: how far into the stagger window it is (`elapsed`) and how long is left (`left`), from the brain's timer.
func set_stagger_time(elapsed: float, left: float) -> void:
	_stagger_elapsed = elapsed
	_stagger_left = left


## H6: the stagger pose showing now ({phase, offset, lean}, EnemyStaggerLook.pose), or empty when not staggered.
func get_stagger_pose() -> Dictionary:
	return _stagger_pose if _pose == EnemyLook.STAGGERED else {}


## §4G F1: how far into the opening after a strike it is, and how long is left (the brain's RECOVER timer).
func set_open_time(elapsed: float, left: float) -> void:
	_open_elapsed = elapsed
	_open_left = left
	if _pose == OPEN:
		_show_leaned(_open_base(), _open_offset(), _open_lean())


## §4G F1: the opening's figure offset now (whole px along the facing, eased back over the window) and lean.
func get_open_offset() -> Vector2:
	return _open_offset() if _pose == OPEN else Vector2.ZERO


## §4G F1: it goes down now, `kind` (EnemyFallLook.Kind) toward `toward` (the killing blow, or Adrian for a feed).
## Call before show_pose(DEFEATED).
func begin_fall(kind: EnemyFallLook.Kind, toward: Vector2) -> void:
	_fall_kind = kind
	_fall_toward = toward
	_fall_elapsed = 0.0
	_landed = false
	_flinch_left = 0.0
	sprite.position = Vector2.ZERO


## §4G F1: one frame of the fall (and, once down, the drained body's breath). True on the frame it lands.
func animate_down(delta: float) -> bool:
	if _fall_elapsed < 0.0 or _pose != EnemyLook.DEFEATED:
		return false
	_fall_elapsed += delta
	var was_down: bool = _landed
	_show_fall()
	return _landed and not was_down


## §4G F1: the fall's pose now (EnemyFallLook.pose), or empty when not going down.
func get_fall_pose() -> Dictionary:
	return _fall_pose if _pose == EnemyLook.DEFEATED and _fall_elapsed >= 0.0 else {}


## §4G F1: still on its way down (the lying figure not yet showing).
func is_falling() -> bool:
	return _pose == EnemyLook.DEFEATED and _fall_elapsed >= 0.0 and not _landed


func get_fall_kind() -> EnemyFallLook.Kind:
	return _fall_kind


## One physics frame of the framed look: idle or walk (`walking`: it moved this frame), advanced by `delta`;
## and of the takedown rim. The greybox look only updates the rim.
func animate(delta: float, walking: bool) -> void:
	_time += delta
	if _flinch_left > 0.0:
		_flinch_left = maxf(0.0, _flinch_left - delta)
		sprite.position = _flinch_shift if _flinch_left > 0.0 else Vector2.ZERO
	if _pose == EnemyLook.STAGGERED:
		if _show_stagger() and _tell:
			_refresh_tell()
	elif _pose == OPEN:
		pass  # set_open_time shows it, from the brain's timer
	elif _frames != null:
		_walking = walking
		var changed: bool = _show_framed()  # starts this frame's animation
		var shown: String = String(_frames.animation)
		var own_alert: bool = shown.begins_with("alert") or shown.begins_with("run") or shown.begins_with("interrupted")
		_frames.advance(delta * (ALERT_GAIT if _stance == EnemyStance.Stance.ALERT and not own_alert else 1.0))
		changed = _show_framed() or changed
		if changed and _tell:
			_refresh_tell()
	_update_rim()


## Jolts the figure FLINCH_PIXELS along `direction` (the nearest of the four ways) for FLINCH_SECONDS.
func flinch(direction: Vector2) -> void:
	if _pose == EnemyLook.STAGGERED:
		return  # H6: the stagger is its own, bigger reaction
	if _pose == OPEN:
		_flinch_framed = false  # §4G F1: the opening keeps its spent pose; only the jolt
	var way: Vector2 = EnemyBrain.strike_direction(direction) if direction != Vector2.ZERO else Vector2.UP
	_flinch_framed = _frames != null and _pose != OPEN and not _frames.resolve(FLINCH_ANIMATION).is_empty()
	if _flinch_framed:
		_flinch_shift = way * FLINCH_FRAMED_PIXELS  # §4G F1: the recoil goes away from the blow too
		_flinch_left = FLINCH_FRAMED_SECONDS
		sprite.position = _flinch_shift
		_frames.stop()  # the flinch starts from its first frame
		if _show_framed() and _tell:
			_refresh_tell()
		return
	_flinch_shift = way * FLINCH_PIXELS
	_flinch_left = FLINCH_SECONDS
	sprite.position = _flinch_shift


## The frames' flinch animation showing now (empty when not flinching in frames).
func flinch_animation() -> StringName:
	return _frames.animation if _flinch_framed and _flinch_left > 0.0 and _frames != null else &""


func is_flinching() -> bool:
	return _flinch_left > 0.0


func get_stance() -> EnemyStance.Stance:
	return _stance


## The stance the idle and walk follow (framed enemies; shown from the next animate()).
func set_stance(stance: EnemyStance.Stance) -> void:
	_stance = stance


## Shows or hides the takedown rim.
func set_takedown(on: bool) -> void:
	if on and _rim == null:
		_rim = Sprite2D.new()
		_rim.name = "TakedownRim"
		_rim.centered = false
		sprite.add_child(_rim)
	if _rim != null:
		_rim.visible = on
		_update_rim()


func is_takedown_shown() -> bool:
	return _rim != null and _rim.visible and _rim.texture != null


## The rim follows the figure showing (rebuilt when its frame, flip or placement changes) and pulses.
func _update_rim() -> void:
	if _rim == null or not _rim.visible:
		return
	var key: Array = [sprite.texture, sprite.flip_h, sprite.offset, sprite.region_enabled, sprite.region_rect]
	if key != _rim_key:
		_rim_key = key
		var frame: Image = SensesRim.frame_image(sprite)
		_rim.texture = ImageTexture.create_from_image(SensesRim.outline(frame)) if frame != null else null
		_rim.position = SensesRim.frame_origin(sprite) - Vector2.ONE
	_rim.modulate = RIM_DARK.lerp(RIM_LIGHT, 0.5 + 0.5 * sin(_time * RIM_PULSE_SPEED))


## The wind-up's own tell: the 1 px outline of `area` (relative to the feet).
func show_telegraph(area: Rect2i) -> void:
	telegraph.show_outline(area)


## §4G F1: the wind-up's seconds left, for the telegraph's last-moment look.
func set_wind_up_left(seconds: float) -> void:
	telegraph.time_left = seconds


## §4G F1: the strike is out: the telegraph's slash across `area` along `direction` (it stays visible).
func show_strike(area: Rect2i, direction: Vector2) -> void:
	telegraph.show_slash(area, direction)


func hide_telegraph() -> void:
	telegraph.visible = false


## Flips the figure to face left or right; a straight up or down facing keeps the last flip. Framed: the row
## of the facing too (ActorFrames.face).
func face(direction: Vector2) -> void:
	if _frames != null:
		_frames.face(direction)
		if _pose == OPEN:
			_show_leaned(_open_base(), _open_offset(), _open_lean())
			return
		var changed: bool = _show_stagger() if _pose == EnemyLook.STAGGERED else _show_framed()
		if changed and _tell:
			_refresh_tell()
		return
	if absf(direction.x) > 0.01:
		sprite.flip_h = direction.x < 0.0


## Removes the tell (defeat, leaving the tree).
func clear_tell() -> void:
	_set_tell(false)


## Puts the framed look of the current pose on the sprite. True when what the sprite shows changed.
func _show_framed() -> bool:
	var own: StringName = _resolve_framed()
	if not own.is_empty():
		_frames.play(own)
		var lean: bool = _pose == EnemyLook.IDLE and _stance == EnemyStance.Stance.SUSPICIOUS and not _walking \
				and not String(own).begins_with("suspicious")
		return _put(_frames.texture(), _frames.flip_for(own), _along_facing(LEAN) if lean else Vector2.ZERO, 0)
	_frames.stop()
	var still: Texture2D = _frames.first_texture(&"idle")
	if still == null:
		return _put(_looks[_pose], sprite.flip_h, Vector2.ZERO, 0)  # frames without idle: the greybox pose
	match _pose:
		EnemyLook.WIND_UP:
			return _put(still, _frames.flip, Vector2(0, -FALLBACK_RISE), 0)
		EnemyLook.STRIKE:
			return _put(still, _frames.flip, _lunge(), 0)
		EnemyLook.DEFEATED:
			return _put(_lying_texture(still), false, Vector2.ZERO, 0, true)
	return _put(still, _frames.flip, Vector2.ZERO, 0)


## H6: the staggered body: its pose's texture, leaned and moved by EnemyStaggerLook. True when what shows changed.
func _show_stagger() -> bool:
	var base: Texture2D = _looks[EnemyLook.STAGGERED]
	var flip: bool = sprite.flip_h
	if _frames != null:
		var own: StringName = _frames.resolve(EnemyLook.STAGGERED)
		if not own.is_empty():
			_frames.play(own)
			base = _frames.texture()
			flip = _frames.flip_for(own)
		elif _frames.first_texture(&"idle") != null:
			_frames.stop()
			base = _frames.first_texture(&"idle")
			flip = _frames.flip
	var facing := Vector2(-1.0 if flip else 1.0, 0.0)
	_stagger_pose = EnemyStaggerLook.pose(_stagger_elapsed, _stagger_left, _stagger_blow, facing)
	return _put_leaned(base, flip, _stagger_pose["offset"] as Vector2, _stagger_pose["lean"] as int)


## `base` leaned `lean` px at the top row (+ right on screen), mirrored by `flip`, moved by `shift`, the feet on the
## origin; the leaned textures are cached. True when what shows changed.
func _put_leaned(base: Texture2D, flip: bool, shift: Vector2, lean: int) -> bool:
	var key: Array = [base, -lean if flip else lean]
	if not _stagger_cache.has(key):
		_stagger_cache[key] = ImageTexture.create_from_image(EnemyStaggerLook.leaned(base.get_image(), key[1],
				EnemyLook.FEET.y))
	var shown: ImageTexture = _stagger_cache[key]
	var offset: Vector2 = -Vector2(EnemyLook.FEET) + shift
	var changed: bool = sprite.texture != shown or sprite.offset != offset or sprite.flip_h != flip \
			or sprite.region_enabled
	sprite.texture = shown
	sprite.flip_h = flip
	sprite.offset = offset
	sprite.region_enabled = false
	sprite.region_rect = Rect2()
	return changed


## §4G F1: the opening's figure: [texture, flip] of the spent strike (the greybox's strike pose, else the facing's
## first idle frame).
func _open_base() -> Array:
	if _frames == null:
		return [_looks[EnemyLook.STRIKE], sprite.flip_h]
	var still: Texture2D = _frames.first_texture(&"idle")
	return [still if still != null else _looks[EnemyLook.STRIKE], _frames.flip]


## §4G F1: thrown FALLBACK_LUNGE px along the facing and a px low, easing back over the window.
func _open_offset() -> Vector2:
	var hold: float = clampf(_open_left / maxf(_open_elapsed + _open_left, 0.001), 0.0, 1.0)
	var along: Vector2 = _along_facing(FALLBACK_LUNGE) if _frames != null else Vector2(
			-FALLBACK_LUNGE if sprite.flip_h else FALLBACK_LUNGE, 0)
	var lunge: Vector2 = along * hold
	return Vector2(floorf(lunge.x + 0.5), floorf(lunge.y + 0.5) + (1.0 if hold > 0.3 else 0.0))


## §4G F1: leaned into the spent strike (px at the top row, + toward the facing), straightening as it recovers.
func _open_lean() -> int:
	var hold: float = clampf(_open_left / maxf(_open_elapsed + _open_left, 0.001), 0.0, 1.0)
	return floori(OPEN_LEAN * hold + 0.5)


func _show_leaned(base: Array, shift: Vector2, lean_forward: int) -> bool:
	var flip: bool = base[1]
	if _frames != null:
		_frames.stop()
	return _put_leaned(base[0] as Texture2D, flip, shift, lean_forward if not flip else -lean_forward)


## §4G F1: the fall's frame now: the standing figure leaned and lowered, then the lying one with its head along
## the fall, pale and breathing when drained. True when what shows changed.
func _show_fall() -> bool:
	var flip: bool = _frames.flip if _frames != null else sprite.flip_h
	var facing := Vector2(-1.0 if flip else 1.0, 0.0)
	_fall_pose = EnemyFallLook.pose(_fall_kind, _fall_elapsed, _fall_toward, facing)
	_landed = _fall_pose["landed"]
	sprite.modulate = Color.WHITE
	if _frames != null:
		_frames.stop()
	var shift: Vector2 = _fall_pose["offset"]
	if not _fall_pose["lying"]:
		var standing: Texture2D = _frames.first_texture(&"idle") if _frames != null else _looks[EnemyLook.IDLE]
		if standing == null:
			standing = _looks[EnemyLook.IDLE]
		return _put_leaned(_drained(standing), flip, shift, _fall_pose["lean"] as int)
	var lying: Texture2D = _looks[EnemyLook.DEFEATED]
	if _frames != null:
		var own: Texture2D = _frames.first_texture(EnemyLook.DEFEATED)
		var still: Texture2D = _frames.first_texture(&"idle")
		lying = own if own != null else (_lying_texture(still) if still != null else lying)
	# The lying figures' heads are on their left: mirrored, the head points right.
	var head_right: bool = _fall_pose["head_right"]
	var changed: bool = _put(_drained(lying), head_right, Vector2.ZERO, 0, true)
	var offset: Vector2 = sprite.offset + shift
	changed = changed or sprite.offset != offset
	sprite.offset = offset
	return changed


## QA S3: `base` in the drained palette (EnemyFallLook.drained_image) for a feed's victim, cached; else `base` itself.
func _drained(base: Texture2D) -> Texture2D:
	if _fall_kind != EnemyFallLook.Kind.DRAIN or base == null:
		return base
	if not _drained_cache.has(base):
		_drained_cache[base] = ImageTexture.create_from_image(EnemyFallLook.drained_image(base.get_image()))
	return _drained_cache[base]


## Whether the drained palette shows now (a feed's victim going or gone down).
func is_drained_look() -> bool:
	return _pose == EnemyLook.DEFEATED and _fall_elapsed >= 0.0 and _fall_kind == EnemyFallLook.Kind.DRAIN


func _lying_texture(still: Texture2D) -> ImageTexture:
	var key: Array = [still, _frames.flip]
	if _lying == null or _lying_key != key:
		_lying = ImageTexture.create_from_image(ActorFrames.lying_image(still, _frames.flip))
		_lying_key = key
	return _lying


## The animation for the pose now: for IDLE, the stance's own animation when the frames have one, else idle or
## walk; for another pose, its own. Empty when the frames have none.
func _resolve_framed() -> StringName:
	if _pose != EnemyLook.IDLE:
		return _frames.resolve(_pose)
	if _flinch_framed and _flinch_left > 0.0:
		return _frames.resolve(FLINCH_ANIMATION)
	for base: StringName in EnemyStance.animations(_stance, _walking):
		var own: StringName = _frames.resolve(base)
		if not own.is_empty():
			return own
	return &""


## The strike's lunge, along the facing.
func _lunge() -> Vector2:
	return _along_facing(FALLBACK_LUNGE)


## `pixels` whole pixels along the framed facing.
func _along_facing(pixels: int) -> Vector2:
	match _frames.row:
		ActorFrames.ROW_UP:
			return Vector2(0, -pixels)
		ActorFrames.ROW_DOWN:
			return Vector2(0, pixels)
	return Vector2(-pixels if _frames.flip else pixels, 0)


## Shows `shown` with the feet on the origin, moved by `shift`, its bottom `crop` rows cut (the stagger).
## `lying`: the figure's lowest opaque row sits on the feet row. True when anything changed.
func _put(shown: Texture2D, flip: bool, shift: Vector2, crop: int, lying: bool = false) -> bool:
	var offset: Vector2 = -Vector2(EnemyLook.FEET) + shift
	if lying:
		var used: Rect2i = shown.get_image().get_used_rect()
		offset = Vector2(-EnemyLook.FEET.x, -used.end.y)
	var size: Vector2 = shown.get_size()
	var region := Rect2(Vector2.ZERO, Vector2(size.x, size.y - crop))
	var changed: bool = sprite.texture != shown or sprite.flip_h != flip or sprite.offset != offset \
			or sprite.region_enabled != (crop > 0) or (crop > 0 and sprite.region_rect != region)
	sprite.texture = shown
	sprite.flip_h = flip
	sprite.offset = offset
	sprite.region_enabled = crop > 0
	sprite.region_rect = region if crop > 0 else Rect2()
	return changed


func _set_tell(on: bool) -> void:
	var senses: EnhancedSenses = null
	if is_instance_valid(_owner) and _owner.is_inside_tree():
		senses = EnhancedSenses.find(_owner.get_tree())
	if senses == null:
		_tell = false
		return
	if on:
		var visuals: Array[CanvasItem] = [sprite]
		senses.add_highlight(_owner, visuals, false, false)
	elif _tell:
		senses.remove_highlight(_owner)
	_tell = on


## Registers the tell again on the frame showing now (the rim reads a texture once), keeping its pulse phase
## so the pulse doesn't jump.
func _refresh_tell() -> void:
	if not is_instance_valid(_owner) or not _owner.is_inside_tree():
		return
	var senses: EnhancedSenses = EnhancedSenses.find(_owner.get_tree())
	if senses == null:
		return
	var old: Array[SensesRim] = senses.get_rims(_owner)
	var phase: float = old[0].phase if not old.is_empty() else 0.0
	var visuals: Array[CanvasItem] = [sprite]
	senses.add_highlight(_owner, visuals, false, false)
	for rim: SensesRim in senses.get_rims(_owner):
		rim.phase = phase

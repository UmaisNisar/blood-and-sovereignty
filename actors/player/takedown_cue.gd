class_name TakedownCue
extends Node2D
## The stealth takedown cue (M14 plan E10, owner R19): a child of the player named "TakedownCue". When pressing
## `feed` now would feed on an enemy that is still unaware (a guard from behind; GDD §8.4, M8 plan D7), that
## enemy gets a subtle crimson rim (EnemyVisuals.set_takedown), agent A2's takedown glint above its head (a
## crimson plus that flares: a shape, so the cue never rests on colour alone, Art Bible §9) and the feed prompt
## with its key above that ("[F] Feed", or the gamepad's button after the pad is used). `EventBus.takedown_available` is sent
## once per opportunity, so the hints can teach it the first time.
##
## The target is exactly the one feeding would pick (FeedingAbility.find_target: the nearest available
## Feedable in reach), so the cue never promises a takedown that the button wouldn't do. A staggered enemy is
## fed on in the fight, not taken down: no cue. Only while Adrian is free to act (IDLE or MOVE, not blocked).

const FEED_ACTION := &"feed"
## Above the enemy's feet: the glint over its head (A2: about 36 px), the prompt above the glint. (An aware
## enemy's "?" / "!" sits where the glint is, but never shows with it.)
const GLINT_LIFT := 36
const GLINT: Texture2D = preload("res://assets/vfx/takedown_glint.png")
const GLINT_FPS := 4.0
const PROMPT_LIFT := 60
const PROMPT_SIZE := Vector2i(56, 14)

var _player: Player
var _feeding: FeedingAbility
var _target: Enemy = null
var _label: Label
var _glint: Sprite2D
var _time: float = 0.0
var _device: InputGlyphs.Device = InputGlyphs.Device.KEYBOARD


func _ready() -> void:
	_player = get_parent() as Player
	_feeding = _player.get_node_or_null(^"Feeding") as FeedingAbility
	top_level = true
	z_index = 2
	_label = Label.new()
	_label.name = "Prompt"
	PixelUi.style_label(_label, PixelUi.BONE_2)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.size = Vector2(PROMPT_SIZE)
	_label.position = Vector2(-PROMPT_SIZE.x / 2.0, -PROMPT_LIFT)
	_label.visible = false
	add_child(_label)
	_glint = Sprite2D.new()
	_glint.name = "Glint"
	_glint.texture = GLINT
	_glint.hframes = 2
	_glint.position = Vector2(0, -GLINT_LIFT)
	_glint.visible = false
	add_child(_glint)


func _exit_tree() -> void:
	_set_target(null)


func _input(event: InputEvent) -> void:
	_device = InputGlyphs.device_for_event(event, _device)


func _physics_process(delta: float) -> void:
	if _target != null and not is_instance_valid(_target):
		_target = null  # freed with its location
	_set_target(find_takedown())
	_label.visible = _target != null
	_glint.visible = _target != null
	_time = _time + delta if _target != null else 0.0
	_glint.frame = floori(_time * GLINT_FPS) % 2
	if _target != null:
		global_position = _target.global_position
		_label.text = InputGlyphs.prompt_text(FEED_ACTION, _device, tr("Feed"))


## The enemy a press of `feed` would take down now, or null.
func find_takedown() -> Enemy:
	if _feeding == null or not _player.is_inside_tree() or not _player.is_input_enabled() \
			or not (_player.get_state() in Player.FREE_STATES):
		return null
	var feedable: Feedable = _feeding.find_target(_player.global_position)
	var enemy: Enemy = feedable.get_parent() as Enemy if feedable != null else null
	return enemy if enemy != null and is_takedown(enemy) else null


## The enemy shown with the cue now, or null.
func get_target() -> Enemy:
	return _target


func get_prompt() -> Label:
	return _label


func get_glint() -> Sprite2D:
	return _glint


## An unaware enemy that can be fed on: a takedown, not a feeding in the fight.
static func is_takedown(enemy: Enemy) -> bool:
	return not enemy.is_defeated() and not enemy.get_brain().is_aware() \
			and enemy.get_state() != EnemyBrain.State.STAGGERED and enemy.get_feedable().can_feed()


func _set_target(next: Enemy) -> void:
	if next == _target:
		return
	if is_instance_valid(_target) and _target.get_visuals() != null:
		_target.get_visuals().set_takedown(false)
	_target = next
	if _target != null:
		_target.get_visuals().set_takedown(true)
		EventBus.takedown_available.emit(_target)

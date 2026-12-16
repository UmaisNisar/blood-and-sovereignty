class_name EnhancedSenses
extends Node
## Enhanced Senses, the investigation mode (M7 plan D6; GDD §9; Art Bible §8.3 "as built and measured in
## M3"). One node in Main. The `senses` action toggles it while the player is free: no conversation, inspect
## notice or menu up, and no location transition (it tracks those through the EventBus, as the pause menu
## does, and refuses in a frame in which one of them closed).
##
## **Free (owner, M14 plan §4B F2, replacing M8 plan D6's drain of 1 Blood a second):** no Blood cost, no drain
## and no time limit (since §4C G3 Adrian has no Blood meter). It stays on until the player toggles it off;
## nothing turns it off for a resource or a timer.
##
## **On until the player turns it off (M14 plan §4C G4, lead decision on QA's finding):** a menu or a conversation
## opening only *suspends* the look (it fades out and back in by itself when they close), and a location change
## keeps it on: the look drops at once (the screen is black), the new location's reveals read `is_active()` as they
## become ready, and it fades back in after the transition. Only the player's toggle, Adrian's death and a load
## (`SaveManager.load_finished`, which resets the state) turn it off. An inspect notice neither suspends it nor
## lets it toggle. SensesDrain is gone.
##
## **The activation (G4):** turning it on sends a SensesPulse ripple out from Adrian's feet to `enemy_radius`; the
## world's dimming (the shader's reveal uniforms), the clue rims and the enemy outlines spread with it. Once per
## activation: resuming after a suspension or a door doesn't ripple.
##
## The look is the approved M3 one, ported from `tests/art_scene/`:
## - the world dims and cools toward the Night ramp through a full-screen shader on CanvasLayer 5
##   (SHADER_LAYER). It reads what is drawn below it (the world, layer 0), so the UI (layer 10) and the
##   transition fade (layer 20) are never dimmed;
## - every registered clue (SensesHighlight, SensesReveal) gets a 1 px crimson rim and a few particles on
##   CanvasLayer 6 (RIM_LAYER), which follows the camera, above the dimmed world and below the UI.
##
## A clue's rim and particles are hidden while a character's body overlaps the clue's drawn pixels, so they
## are never drawn over a person (M7 lead decision). Characters are the CollisionObject2Ds on the `player` or
## `npc` physics layer (TDD §4.4) that are in the tree and visible (an absent NPC has its layers zeroed and is
## hidden by its PresenceCondition); each one's body is `character_body` around its feet. Plain rectangle
## overlap, so the result is the same on every run.
##
## It fades in and out over `fade_seconds`. `EventBus.senses_changed` is sent
## once per change of `is_active()` (a suspension isn't one). It processes while the tree is paused, so a fade
## started by a menu opening completes.
##
## **M14 (plan E12, E13; agent B3):**
## - nearby enemies are outlined through walls in their stance colour, within `enemy_radius` (SensesFigures);
## - clues are rimmed by kind: evidence crimson, an interactable that matters Candle 5 (SensesRim.Kind); an
##   important character's figure is outlined live (`add_figure`). Trails (SensesTrail) and contextual lines
##   (SensesNote) draw themselves on the rim layer, reading `get_strength()`;
## - the ability bar's contract (AbilityStatus): group `player_ability`, `get_status()` (free since F2; no Blood
##   meter since §4C G3), `use_refused(reason)` (never sent since F2: no press is refused for a resource; a press while a
##   conversation, notice or menu is up was meant for it), `hud_order`.

## AbilityStatus contract. Since M14 F2 nothing refuses a press for a resource, so it isn't sent; a press while a
## conversation, notice or menu is up was meant for it, so it says nothing.
@warning_ignore("unused_signal")
signal use_refused(reason: StringName)

const ACTION := &"senses"
## The node finds itself through this group; components use `find()`.
const GROUP := &"enhanced_senses"
const SHADER: Shader = preload("res://systems/abilities/enhanced_senses.gdshader")
const SHADER_LAYER := 5
const RIM_LAYER := 6
## Physics layers 2 `player` and 3 `npc` (TDD §4.4): what counts as a character.
const CHARACTER_LAYERS := (1 << 1) | (1 << 2)
## The blocker names for what isn't a menu (menus use their menu id).
const DIALOGUE := &"dialogue"
const INSPECT := &"inspect"
## Held from Adrian's death until he respawns (M8 review): no Senses while he is down.
const DEAD := &"dead"
## Held only while a load turns it off.
const LOAD := &"load"

## Seconds to fade fully in or out.
@export_range(0.0, 1.0, 0.05) var fade_seconds: float = 0.25
## A character's body relative to its feet: Adrian's and the greybox NPCs' 12×32 (Art Bible §9).
@export var character_body: Rect2 = Rect2(-6, -32, 12, 32)
## Its place on the ability bar (AbilityStatus contract; plan E13).
@export var hud_order: int = 1
## px from Adrian's feet within which enemies are outlined, through walls (M14, decision B3-1).
@export_range(0.0, 400.0, 1.0) var enemy_radius: float = 128.0
## The last px of that radius over which an enemy's outline fades out.
@export_range(0.0, 64.0, 1.0) var enemy_fade_band: float = 16.0
## M14 §4G F1 (QA S4; owner brief §4 "do not reveal … locations Adrian has not discovered"): px from Adrian's feet
## within which a clue's rim (SensesHighlight, SensesReveal) shows, the same reach as the enemy outlines. A component
## may set its own `reach` (0: no limit). Character outlines and combat tells are not limited. With no Adrian in the
## tree (tools, unit fixtures) there is no limit.
@export_range(0.0, 400.0, 1.0) var clue_reach: float = 128.0

## Returns whether a location transition is running; tests replace it. Unset means SceneRouter's.
var transition_check: Callable = Callable()

var _active: bool = false
var _strength: float = 0.0
var _time: float = 0.0
## What is up that refuses a toggle: menu ids, DIALOGUE, INSPECT.
var _blockers: Dictionary[StringName, bool] = {}
## The last frame in which a blocker closed; a press in that frame was meant for it.
var _unblocked_frame: int = -1
var _screen: ColorRect
var _material: ShaderMaterial
var _rim_layer: CanvasLayer
## Each registered component and its rims.
var _highlights: Dictionary[Node, Array] = {}
## Components registered with occluded_by_characters false (enemy tells).
var _unoccluded: Dictionary[Node, bool] = {}
var _rims_made: int = 0
## Every CollisionObject2D seen entering the tree; filtered by layer and visibility each frame.
var _bodies: Array[CollisionObject2D] = []
var _figures: SensesFigures
var _pulse: SensesPulse


## The EnhancedSenses node in `tree`, or null.
static func find(tree: SceneTree) -> EnhancedSenses:
	return tree.get_first_node_in_group(GROUP) as EnhancedSenses if tree != null else null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	var shader_layer := CanvasLayer.new()
	shader_layer.name = "SensesShaderLayer"
	shader_layer.layer = SHADER_LAYER
	add_child(shader_layer)
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_screen = ColorRect.new()
	_screen.name = "SensesScreen"
	_screen.material = _material
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	shader_layer.add_child(_screen)
	_rim_layer = CanvasLayer.new()
	_rim_layer.name = "SensesRimLayer"
	_rim_layer.layer = RIM_LAYER
	_rim_layer.follow_viewport_enabled = true  # world coordinates: tracks the camera
	add_child(_rim_layer)
	_figures = SensesFigures.new(_rim_layer)
	# The ripple has its own layer, the rim layer's twin, so the rim layer holds only rims and outlines.
	var pulse_layer := CanvasLayer.new()
	pulse_layer.name = "SensesPulseLayer"
	pulse_layer.layer = RIM_LAYER
	pulse_layer.follow_viewport_enabled = true
	add_child(pulse_layer)
	_pulse = SensesPulse.new()
	_pulse.name = "SensesPulse"
	pulse_layer.add_child(_pulse)
	add_to_group(AbilityStatus.GROUP)
	_apply_strength()
	EventBus.menu_opened.connect(_on_blocker_opened)
	EventBus.menu_closed.connect(_unblock)
	EventBus.dialogue_started.connect(_on_blocker_opened.bind(DIALOGUE).unbind(1))
	EventBus.dialogue_ended.connect(_unblock.bind(DIALOGUE).unbind(1))
	EventBus.inspect_requested.connect(_block.bind(INSPECT).unbind(1))
	EventBus.inspect_closed.connect(_unblock.bind(INSPECT))
	EventBus.player_died.connect(_on_died)
	SaveManager.load_finished.connect(_on_load_finished)
	EventBus.player_respawned.connect(_unblock.bind(DEAD))
	SceneRouter.location_changed.connect(_on_location_changed)
	get_tree().node_added.connect(_on_node_added)
	for node: Node in get_tree().root.find_children("*", "CollisionObject2D", true, false):
		_on_node_added(node)
	# Components that were ready before this node.
	for node: Node in get_tree().get_nodes_in_group(SensesHighlight.GROUP):
		(node as SensesHighlight).attach_to_senses()


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	if _active:
		_active = false
		EventBus.senses_changed.emit(false)


func _unhandled_input(event: InputEvent) -> void:
	if not InputMap.has_action(ACTION) or event.is_echo() or not event.is_action_pressed(ACTION):
		return
	if toggle():
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	var target: float = 1.0 if _active and not is_suspended() else 0.0
	if fade_seconds <= 0.0:
		_strength = target
	else:
		_strength = move_toward(_strength, target, delta / fade_seconds)
	_apply_strength()


## Whether `senses` would toggle now: nothing up, nothing closed this frame, no transition.
func can_toggle() -> bool:
	if not _blockers.is_empty() or Engine.get_process_frames() == _unblocked_frame:
		return false
	return not (bool(transition_check.call()) if transition_check.is_valid() else SceneRouter.is_transitioning())


## The player's toggle. Refused (false) only when `can_toggle()` is false: never for a resource (M14 F2).
func toggle() -> bool:
	if not can_toggle():
		return false
	set_active(not _active)
	return true


## Turns Senses on or off without the player checks (the toggle and the automatic turn-offs use it).
## `instant` skips the fade. Sends `senses_changed` only when the state changes.
func set_active(on: bool, instant: bool = false) -> void:
	if instant:
		_strength = 1.0 if on else 0.0
		_apply_strength()
	if on == _active:
		return
	_active = on
	if on and not instant:
		_pulse.radius = enemy_radius
		_pulse.fire(_adrian_feet())
	EventBus.senses_changed.emit(on)


func is_active() -> bool:
	return _active


## Whether the look is held off while Senses stays on: a menu or a conversation is up, or a transition runs.
func is_suspended() -> bool:
	for reason: StringName in _blockers:
		if reason != INSPECT and reason != DEAD:
			return true
	return bool(transition_check.call()) if transition_check.is_valid() else SceneRouter.is_transitioning()


## The activation ripple (tests, captures).
func get_pulse() -> SensesPulse:
	return _pulse


## How far the look is faded in: 0 off, 1 fully on.
func get_strength() -> float:
	return _strength


func get_shader_layer() -> CanvasLayer:
	return _screen.get_parent() as CanvasLayer


func get_rim_layer() -> CanvasLayer:
	return _rim_layer


## Registers `component`'s visuals for the rim. Called by SensesHighlight; registering again replaces them.
## `occluded_by_characters` false (M8 review: an enemy's attack tell and stagger, D6) keeps the rim showing
## while a character covers it: a tell exists to be seen at striking range, where Adrian always stands close.
## Clues keep the M7 rule (a rim never drawn over a person).
## `kind` (M14) picks the rim's colours: SensesRim.Kind.CLUE (crimson) or KEY (an interactable that matters).
func add_highlight(component: Node, visuals: Array[CanvasItem], with_particles: bool,
		occluded_by_characters: bool = true, kind: SensesRim.Kind = SensesRim.Kind.CLUE) -> void:
	remove_highlight(component)
	if not occluded_by_characters:
		_unoccluded[component] = true
	var rims: Array[SensesRim] = []
	for visual: CanvasItem in visuals:
		var rim := SensesRim.create(visual, _rim_layer, _rims_made, with_particles, kind)
		_rims_made += 1
		if rim != null:
			rim.update(_time, _strength)
			rims.append(rim)
	_highlights[component] = rims


func remove_highlight(component: Node) -> void:
	_unoccluded.erase(component)
	if not _highlights.has(component):
		return
	for rim: SensesRim in _highlights[component]:
		rim.free_nodes()
	_highlights.erase(component)


## Outlines a character's `figure` (its Sprite2D) live in `tint` while Senses is on (M14; SensesFigures).
func add_figure(component: Node, figure: CanvasItem, tint: Color) -> void:
	_figures.add(component, figure, tint)


func remove_figure(component: Node) -> void:
	_figures.remove(component)


## The outlines of nearby enemies and registered characters (tests, captures).
func get_figures() -> SensesFigures:
	return _figures


## What the ability bar shows (AbilityStatus contract, plan E13). Free since M14 F2: no cost, no drain.
func get_status() -> AbilityStatus:
	var status := AbilityStatus.new()
	status.id = &"enhanced_senses"
	status.display_name = tr("Enhanced Senses")
	status.action = ACTION
	status.active = _active
	status.summary = tr("Sharpen every sense: nearby enemies, blood trails, hidden ways and what matters stand out. Free; stays on until you turn it off.")
	var transitioning: bool = bool(transition_check.call()) if transition_check.is_valid() 			else SceneRouter.is_transitioning()
	if not _blockers.is_empty() or transitioning:
		status.unavailable_reason = AbilityStatus.REASON_BUSY
	return status


## The body rectangle, in world coordinates, of every character in the tree now.
func character_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for i: int in range(_bodies.size() - 1, -1, -1):
		var body: CollisionObject2D = _bodies[i]
		if not is_instance_valid(body):
			_bodies.remove_at(i)
		elif body.is_inside_tree() and body.collision_layer & CHARACTER_LAYERS != 0 and body.is_visible_in_tree():
			rects.append(Rect2(body.global_position + character_body.position, character_body.size))
	return rects


## The rims of `component` (tests and captures).
func get_rims(component: Node) -> Array[SensesRim]:
	var rims: Array[SensesRim] = []
	if _highlights.has(component):
		rims.assign(_highlights[component])
	return rims


func _apply_strength() -> void:
	if _screen == null:
		return
	_screen.visible = _strength > SensesRim.VISIBLE_STRENGTH
	_material.set_shader_parameter(&"strength", _strength)
	_apply_reveal()
	var bodies: Array[Rect2] = []
	if _strength > SensesRim.VISIBLE_STRENGTH:
		bodies = character_rects()
	var adrian := get_tree().get_first_node_in_group(&"player") as Node2D
	for component: Node in _highlights.keys():
		if not is_instance_valid(component):
			_highlights.erase(component)
			_unoccluded.erase(component)
			continue
		var covering: Array[Rect2] = bodies
		if _unoccluded.has(component):
			covering = [] as Array[Rect2]
		var reach: float = reach_of(component)
		for rim: SensesRim in _highlights[component]:
			if is_instance_valid(rim.visual):
				var near: bool = reach <= 0.0 or adrian == null \
						or adrian.global_position.distance_to(rim.world_rect().get_center()) <= reach
				rim.update(_time, _strength if _revealed(rim.visual) and near else 0.0, covering)
			else:
				rim.free_nodes()
	_figures.radius = minf(enemy_radius, _pulse.current_radius()) if _pulse != null else enemy_radius
	_figures.fade_band = enemy_fade_band
	_figures.update(get_tree(), _strength)


func _on_node_added(node: Node) -> void:
	if node is CollisionObject2D and not _bodies.has(node):
		_bodies.append(node as CollisionObject2D)


## A menu or a conversation: blocks the toggle and suspends the look (is_suspended); Senses stays on.
func _on_blocker_opened(reason: StringName) -> void:
	_block(reason)


func _on_died() -> void:
	_block(DEAD)
	set_active(false)


## A load resets the state: off at once, no ripple, and quietly (held by LOAD while it turns off, so the
## AudioDirector, which reads `can_toggle()`, takes it as automatic, not the player's).
func _on_load_finished(_slot: int, error: Error) -> void:
	if error != OK:
		return
	_blockers[LOAD] = true
	set_active(false, true)
	_blockers.erase(LOAD)


## Stays on: the look drops at once (the screen is black) and fades back in once the transition is over.
func _on_location_changed(_location_id: StringName) -> void:
	_strength = 0.0
	_apply_strength()
	character_rects()  # drops the bodies freed with the old location


## M14 §4G F1 (QA S4): the reach of `component`'s rims, px from Adrian's feet (0: no limit). A clue (SensesHighlight or
## SensesReveal) uses its own `reach` when set (>= 0), else `clue_reach`; anything else (an enemy's tell, a mark that
## gates itself) is not limited here.
func reach_of(component: Node) -> float:
	if not component is SensesHighlight:
		return 0.0
	var own: float = (component as SensesHighlight).reach
	return own if own >= 0.0 else clue_reach


## Adrian's feet (global), else the middle of the view.
func _adrian_feet() -> Vector2:
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player != null:
		return player.global_position
	return get_viewport().get_canvas_transform().affine_inverse() * (get_viewport().get_visible_rect().size * 0.5)


## Whether the ripple has passed `visual` (always, when none runs or it has no position).
func _revealed(visual: CanvasItem) -> bool:
	var node := visual as Node2D
	return _pulse == null or node == null or _pulse.reached(node.global_position)


## The shader's ripple gate: the dimming reaches only as far as the ripple, measured like the ring.
func _apply_reveal() -> void:
	if _pulse == null or not _pulse.is_running():
		_material.set_shader_parameter(&"reveal_radius", -1.0)
		return
	var centre: Vector2 = get_viewport().get_canvas_transform() * _pulse.origin()
	_material.set_shader_parameter(&"reveal_centre", centre)
	_material.set_shader_parameter(&"reveal_radius", _pulse.current_radius())
	_material.set_shader_parameter(&"reveal_flatten", SensesPulse.FLATTEN)
	_material.set_shader_parameter(&"reveal_outer", _pulse.outer_reveal())


func _block(reason: StringName) -> void:
	_blockers[reason] = true


func _unblock(reason: StringName) -> void:
	_blockers.erase(reason)
	_unblocked_frame = Engine.get_process_frames()

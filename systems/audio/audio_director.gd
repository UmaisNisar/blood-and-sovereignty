class_name AudioDirector
extends Node
## Decides what plays when (M12 plan G1, G4): one node in Main that listens to signals the game already sends
## and asks the `Audio` autoload for ids. No gameplay script calls it, and it changes no game state.
##
## - **Music** (MusicRules): the dawn report open (`dawn_reported` until `menu_closed` of the report) →
##   `mus_dawn` until the sting ends (`audio.music_finished`), then the location's music; any enemy in `Enemy.ENGAGED_GROUP`, held MusicRules.COMBAT_RELEASE_SECONDS after the last one
##   leaves → `mus_combat` (fast fades in); otherwise the location's music.
## - **Location** (`router.location_changed`): its LocationAudioData from `audio.content` gives the music, the
##   ambience layers and the footstep surface. A location with none stops the music and the ambience.
##   `amb_fire` plays only while a fire is visible there (M14 E9: `fire_visible()`, re-checked every frame while
##   the profile lists it, so a fireplace that appears, hides or goes starts or fades the crackle). A
##   FireplaceFire (the HQ's animated fire, `world/props/fireplace_fire.gd`) joins AudioIds.FIRE_SOURCE_GROUP as
##   it enters the tree, like the actors the cues connect to, so the world script makes no audio call.
## - **Ducking:** while a dialogue or a menu is open (not the dawn report, whose music is its point).
## - **Footsteps:** Adrian (the `player` group) is watched every physics frame: a footstep each stride walked in
##   MOVE (FootstepCadence; none while still, veiled (DASH), dead or interacting) on the location's surface. (M14:
##   the dash's cue on entering DASH is gone with the dash; Blood Veil's cue comes from its `veiled` signal, in
##   AudioActorCues, so a veil plays one sound.)
## - **One-shot cues:** the night and the world (leaving the HQ, first light, the forced retreat, pick-ups,
##   building, saving, Senses) are AudioWorldCues'; actors' sounds (combat, abilities, enemies, guards,
##   interactables, doors) are AudioActorCues'. The director connects their signals.
##
## Dependencies are explicit (set them before the node enters the tree; unset means the autoload): `audio`,
## `router`, `night_cycle`, `game_state`, `headquarters`, `loading_check` and `player`. Time is driven by
## `update(delta)` (from _process) and `physics_update()` (from _physics_process), which tests call directly.

const GROUP := &"audio_director"
const AudioManagerScript := preload("res://systems/audio/audio_manager.gd")
## Footstep ids per surface (AudioIds.SURFACES); an unknown surface is stone.
const STEP_FOR_SURFACE: Dictionary[StringName, StringName] = {
	AudioIds.SURFACE_STONE: AudioIds.STEP_STONE,
	AudioIds.SURFACE_WOOD: AudioIds.STEP_WOOD,
}
## Adrian's walk speed when the watched player has no `max_speed` (Player's default).
const DEFAULT_WALK_SPEED := 56.0

## The `Audio` autoload unless a test injects a stand-in (an AudioManagerScript, e.g. one that records).
var audio: AudioManagerScript = null
## SceneRouter unless injected: signals `location_changed(id)` and `transition_started`.
var router: Node = null
## NightCycle unless injected: signals `phase_changed`, `first_light`, `clock_changed`, `dawn_reported`;
## methods `get_phase()` and `get_location()`.
var night_cycle: Node = null
## GameState unless injected: signal `changed`, method `to_save_data()` (its "items").
var game_state: Node = null
## Headquarters unless injected: signal `changed`, method `built_facilities()`.
var headquarters: Node = null
## `func() -> bool`, true while a save is being loaded (state then changes without new events). Unset:
## SaveManager.is_busy.
var loading_check: Callable = Callable()
## The player watched for footsteps: anything with `get_state()` (Player.State) and, optionally,
## `max_speed`. Unset: the first node in Player.GROUP, looked up each physics frame.
var player: Node2D = null

var actor_cues := AudioActorCues.new()
var world_cues := AudioWorldCues.new()

var _location: LocationAudioData = null
var _music: StringName = &""
var _ambience: Array[StringName] = []
var _dawn_open: bool = false
## The dawn sting has ended while this report is open.
var _dawn_done: bool = false
var _engaged: bool = false
var _release_left: float = 0.0
var _dialogues: Dictionary[StringName, bool] = {}
var _menus: Dictionary[StringName, bool] = {}
var _ducked: bool = false
var _cadence := FootstepCadence.new()
var _walk_speed: float = -1.0
## Whether the current location's fire was visible when its ambience was last applied.
var _fire_seen: bool = false


func _enter_tree() -> void:
	add_to_group(GROUP)
	_resolve_dependencies()
	actor_cues.play = _play
	world_cues.play = _play
	world_cues.loading_check = loading_check
	world_cues.night_cycle = night_cycle
	world_cues.game_state = game_state
	world_cues.headquarters = headquarters
	world_cues.senses_off_check = _senses_off_is_the_players
	for link: Array in _links():
		_link(link[0], link[1], link[2])
	for node: Node in get_tree().root.find_children("*", "", true, false):
		_on_node_added(node)
	world_cues.start()


func _exit_tree() -> void:
	actor_cues.play = Callable()  # out of the tree, silent: actors stay connected, so re-entering costs nothing
	world_cues.play = Callable()
	for link: Array in _links():
		if not is_instance_valid(link[0]):
			continue  # a source freed first (a test's stand-in): its connections went with it
		var source: Object = link[0]
		if source.is_connected(link[1], link[2]):
			source.disconnect(link[1], link[2])


func _process(delta: float) -> void:
	update(delta)


func _physics_process(_delta: float) -> void:
	physics_update()


## Advances the combat hold by `delta` seconds and applies the music it implies.
func update(delta: float) -> void:
	_engaged = is_inside_tree() and get_tree().get_first_node_in_group(Enemy.ENGAGED_GROUP) != null
	_release_left = MusicRules.step_release(_engaged, _release_left, delta)
	_apply_music()
	if _location != null and AudioIds.AMB_FIRE in _location.ambience and fire_visible() != _fire_seen:
		_apply_ambience()


## One look at Adrian: a footstep each stride walked.
func physics_update() -> void:
	var body := _watched_player()
	if body == null:
		_cadence.reset()
		return
	var state: int = int(body.call(&"get_state")) if body.has_method(&"get_state") else Player.State.IDLE
	var speed_value: Variant = body.get(&"max_speed")
	var speed: float = float(speed_value) if speed_value is float or speed_value is int else DEFAULT_WALK_SPEED
	if speed != _walk_speed:
		_walk_speed = speed
		_cadence.stride = FootstepCadence.stride_for(speed)
	if _cadence.update(body.global_position, state == Player.State.MOVE):
		_play(STEP_FOR_SURFACE.get(surface(), AudioIds.STEP_STONE), body.global_position)


## The music id last requested (&"" for none).
func current_music() -> StringName:
	return _music


## The current location's footstep surface (stone when it has no audio profile).
func surface() -> StringName:
	return _location.surface if _location != null else AudioIds.SURFACE_STONE


func is_in_combat() -> bool:
	return MusicRules.in_combat(_engaged, _release_left)


## Whether a visible fire is in the current location: a node in AudioIds.FIRE_SOURCE_GROUP that is in the tree,
## visible (a CanvasItem; PresenceCondition hides an absent one) and not inside a location being freed (the old
## location is still in the tree, queued for deletion, when the new one is announced).
func fire_visible() -> bool:
	if not is_inside_tree():
		return false
	for node: Node in get_tree().get_nodes_in_group(AudioIds.FIRE_SOURCE_GROUP):
		var item := node as CanvasItem
		if (item == null or item.is_visible_in_tree()) and not _is_leaving(node):
			return true
	return false


func _apply_music() -> void:
	if audio == null:
		return
	var location_music: StringName = _location.music if _location != null else &""
	var want: StringName = MusicRules.desired(location_music, _dawn_open, is_in_combat(), _dawn_done)
	if want == _music:
		return
	var fast: bool = MusicRules.is_fast(_music, want)
	_music = want
	if want.is_empty():
		audio.stop_music(fast)
	else:
		audio.play_music(want, fast)


func _on_location_changed(location_id: StringName) -> void:
	var content: AudioContent = audio.content if audio != null else null
	_location = content.find_location(location_id) if content != null else null
	if _location == null and content != null:
		push_warning("AudioDirector: location '%s' has no LocationAudioData; silence." % location_id)
	# The enemies of the old location are gone with it: no hold carries combat music into the new one.
	_release_left = 0.0
	_engaged = false
	_cadence.reset()
	actor_cues.forget_freed()
	_apply_music()
	_apply_ambience()


## The location's layers, `amb_fire` only while its fire is visible.
func _apply_ambience() -> void:
	_fire_seen = fire_visible()
	var layers: Array[StringName] = []
	if _location != null:
		for id: StringName in _location.ambience:
			if id != AudioIds.AMB_FIRE or _fire_seen:
				layers.append(id)
	if layers != _ambience and audio != null:
		_ambience = layers
		audio.set_ambience(layers.duplicate())


## Whether `node` is a fire the crackle may come from: in AudioIds.FIRE_SOURCE_GROUP, or a FireplaceFire.
static func is_fire_source(node: Node) -> bool:
	return node is FireplaceFire or node.is_in_group(AudioIds.FIRE_SOURCE_GROUP)


## Every node entering the tree: the actors' cues connect, and a FireplaceFire joins the fire group.
func _on_node_added(node: Node) -> void:
	actor_cues.attach(node)
	if node is FireplaceFire and not node.is_in_group(AudioIds.FIRE_SOURCE_GROUP):
		node.add_to_group(AudioIds.FIRE_SOURCE_GROUP)


static func _is_leaving(node: Node) -> bool:
	var at: Node = node
	while at != null:
		if at.is_queued_for_deletion():
			return true
		at = at.get_parent()
	return false


func _on_dawn_reported(_report: RefCounted) -> void:
	_dawn_open = true
	_dawn_done = false
	_apply_music()


## The dawn sting doesn't loop: when it ends with the report still open, the location's music fades in from
## the silence it left (Audio has already cleared it).
func _on_music_finished(id: StringName) -> void:
	if id == AudioIds.MUS_DAWN and _dawn_open:
		_dawn_done = true
		_apply_music()

func _on_dialogue_started(character_id: StringName) -> void:
	_dialogues[character_id] = true
	_refresh_duck()


func _on_dialogue_ended(character_id: StringName) -> void:
	_dialogues.erase(character_id)
	_refresh_duck()


func _on_menu_opened(menu_id: StringName) -> void:
	if menu_id != DawnReportScreen.MENU_ID:
		_menus[menu_id] = true
		_refresh_duck()


func _on_menu_closed(menu_id: StringName) -> void:
	if menu_id == DawnReportScreen.MENU_ID:
		_dawn_open = false
		_dawn_done = false
		_apply_music()
	_menus.erase(menu_id)
	_refresh_duck()


func _refresh_duck() -> void:
	var want: bool = not _dialogues.is_empty() or not _menus.is_empty()
	if want != _ducked and audio != null:
		_ducked = want
		audio.set_ducked(want)


func _on_player_died() -> void:
	var body := _watched_player()
	actor_cues.on_player_died(body.global_position if body != null else null)


func _play(id: StringName, position: Variant = null) -> void:
	if audio != null:
		audio.play_sfx(id, position)


## Whether a Senses turn-off now is one the player hears: his own toggle or Blood running out. EnhancedSenses
## also turns itself off when a menu, a conversation, an inspect notice or death blocks it, and on a location
## change (a door, a load, a respawn); at that moment its own `can_toggle()` is false (the blocker is already
## recorded, or the router is transitioning), so the turn-off is quiet. Its own rule, read at the moment of the
## signal, so it doesn't depend on which listener hears a menu opening first. No Senses node: heard.
func _senses_off_is_the_players() -> bool:
	if not is_inside_tree():
		return false
	var senses := EnhancedSenses.find(get_tree())
	return senses == null or senses.can_toggle()


func _watched_player() -> Node2D:
	if is_instance_valid(player):
		return player if player.is_inside_tree() else null
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(Player.GROUP) as Node2D


func _resolve_dependencies() -> void:
	if audio == null:
		audio = get_node_or_null(^"/root/Audio") as AudioManagerScript
	if router == null:
		router = get_node_or_null(^"/root/SceneRouter")
	if night_cycle == null:
		night_cycle = get_node_or_null(^"/root/NightCycle")
	if game_state == null:
		game_state = get_node_or_null(^"/root/GameState")
	if headquarters == null:
		headquarters = get_node_or_null(^"/root/Headquarters")
	if not loading_check.is_valid():
		var saves: Node = get_node_or_null(^"/root/SaveManager")
		if saves != null and saves.has_method(&"is_busy"):
			loading_check = Callable(saves, &"is_busy")


## Every connection the director makes, as [source, signal, callable] (made on entering the tree, undone on
## leaving it).
func _links() -> Array[Array]:
	return [[router, &"location_changed", _on_location_changed], [audio, &"music_finished", _on_music_finished],
			[router, &"transition_started", actor_cues.on_transition_started],
			[night_cycle, &"phase_changed", world_cues.on_phase_changed],
			[night_cycle, &"first_light", world_cues.on_first_light],
			[night_cycle, &"clock_changed", world_cues.on_clock_changed],
			[night_cycle, &"dawn_reported", _on_dawn_reported],
			[game_state, &"changed", world_cues.on_items_changed],
			[headquarters, &"changed", world_cues.on_facilities_changed],
			[EventBus, &"dialogue_started", _on_dialogue_started], [EventBus, &"dialogue_ended", _on_dialogue_ended],
			[EventBus, &"menu_opened", _on_menu_opened], [EventBus, &"menu_closed", _on_menu_closed],
			[EventBus, &"hit_landed", actor_cues.on_hit_landed], [EventBus, &"player_died", _on_player_died],
			[EventBus, &"inspect_requested", actor_cues.on_inspect_requested],
			[EventBus, &"save_point_used", world_cues.on_save_point_used],
			[EventBus, &"senses_changed", world_cues.on_senses_changed],
			[get_tree(), &"node_added", _on_node_added]]


func _link(source: Object, signal_name: StringName, callable: Callable) -> void:
	if is_instance_valid(source) and source.has_signal(signal_name) and not source.is_connected(signal_name, callable):
		source.connect(signal_name, callable)

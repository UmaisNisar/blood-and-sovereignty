extends GdUnitTestSuite
## The AudioDirector in the real main scene (M12 plan G1, G7): core/main/main.tscn with the real SceneRouter,
## player, enemies and autoloads, and a recording Audio injected into Main's AudioDirector before it enters the
## tree (tests/m12/fixtures/director_fake_audio.gd) with test content for the demo locations. A location
## change asks for the location's music and ambience; an engaged brawler brings combat music (fast); the real
## player walking makes footsteps on the location's surface, and none standing still. Waits are bounded frame
## loops on a condition, never fixed sleeps. Saves: user://test_saves/m12_director (nothing here saves).

const FakeAudio := preload("res://tests/m12/fixtures/director_fake_audio.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const SAVE_DIR := "user://test_saves/m12_director"
const STREET := &"loc_demo_street"
const ARENA := &"loc_demo_arena"
const TIMEOUT_MS := 4000
const MAX_FRAMES := 300

var _audio: FakeAudio
var _main: Node
var _saved_fades: Array[float] = []
var _saved_dir: String = ""


func before_test() -> void:
	_saved_fades = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds]
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	_saved_dir = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	_audio = auto_free(FakeAudio.new()) as FakeAudio
	var content := AudioContent.new()
	content.locations.append(_profile(STREET, AudioIds.MUS_TOWN, [AudioIds.AMB_RAIN], AudioIds.SURFACE_STONE))
	content.locations.append(_profile(ARENA, AudioIds.MUS_TOWN, [AudioIds.AMB_HARBOUR], AudioIds.SURFACE_STONE))
	_audio.content = content


func after_test() -> void:
	Input.action_release(&"move_right")
	if is_instance_valid(_main):
		_main.free()
	_main = null
	SceneRouter.setup(null, null, null, null)
	SceneRouter.fade_out_seconds = _saved_fades[0]
	SceneRouter.fade_in_seconds = _saved_fades[1]
	SceneRouter.first_fade_in_seconds = _saved_fades[2]
	SaveManager.save_dir = _saved_dir
	GameState.reset()


static func _profile(id: StringName, music: StringName, ambience: Array[StringName], surface: StringName) \
		-> LocationAudioData:
	var data := LocationAudioData.new()
	data.location_id = id
	data.music = music
	data.ambience = ambience
	data.surface = surface
	return data


func _boot(location: StringName, spawn: StringName) -> AudioDirector:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_main.set(&"start_location", location)
	_main.set(&"start_spawn", spawn)
	var director := _main.get_node(^"AudioDirector") as AudioDirector
	director.audio = _audio
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)
	return director


func _until(done: Callable) -> bool:
	for _frame: int in MAX_FRAMES:
		if done.call():
			return true
		await get_tree().physics_frame
	return bool(done.call())


func test_main_has_one_audio_director_using_the_audio_autoload_by_default() -> void:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	var director := _main.get_node_or_null(^"AudioDirector") as AudioDirector
	assert_object(director).is_not_null()
	assert_object(director.audio).is_null()  # resolved on entering the tree
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)
	assert_object(director.audio).is_same(get_node(^"/root/Audio"))
	assert_array(get_tree().get_nodes_in_group(AudioDirector.GROUP)).is_equal([director])


func test_arriving_asks_for_the_locations_music_and_ambience() -> void:
	var director: AudioDirector = await _boot(STREET, &"start")
	assert_array(_audio.of_kind("music")).is_equal([["music", AudioIds.MUS_TOWN, false]])
	assert_array(_audio.of_kind("ambience")).is_equal([["ambience", [AudioIds.AMB_RAIN]]])
	assert_str(String(director.current_music())).is_equal(String(AudioIds.MUS_TOWN))


func test_an_engaged_brawler_brings_combat_music_fast() -> void:
	await _boot(ARENA, &"from_yard")
	assert_array(_audio.of_kind("music")).is_equal([["music", AudioIds.MUS_TOWN, false]])
	var brawler: Enemy = null
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		brawler = node as Enemy
	assert_object(brawler).is_not_null()
	brawler.engage()
	assert_bool(brawler.is_in_group(Enemy.ENGAGED_GROUP)).is_true()
	var combat := func() -> bool: return _audio.of_kind("music").has(["music", AudioIds.MUS_COMBAT, true])
	assert_bool(await _until(combat)).override_failure_message(str(_audio.calls)).is_true()


func test_the_real_player_walking_makes_footsteps_and_standing_makes_none() -> void:
	await _boot(STREET, &"start")
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	assert_object(player).is_not_null()
	_audio.clear()
	Input.action_press(&"move_right")
	var two_steps := func() -> bool: return _audio.sfx_ids().count(AudioIds.STEP_STONE) >= 2
	assert_bool(await _until(two_steps)).override_failure_message(str(_audio.calls)).is_true()
	assert_int(player.get_state()).is_equal(Player.State.MOVE)
	Input.action_release(&"move_right")
	assert_bool(await _until(func() -> bool: return player.get_state() == Player.State.IDLE)).is_true()
	_audio.clear()
	for _frame: int in 60:
		await get_tree().physics_frame
	assert_array(_audio.sfx_ids()).is_empty()

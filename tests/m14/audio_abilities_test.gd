extends GdUnitTestSuite
## M14 plan §4A, agent U: the sounds of Adrian's ability set, through the AudioDirector's actor cues on the real
## player and brawler scenes (as tests/m12/director_actor_cues_test.gd: actors under a disabled node, their own
## signals sent as the abilities send them, a recording Audio): the soft refusal for every ability's refused press,
## rate-limited by the real content. The content: the refusal resolves to quiet files distinct from the wind-up's,
## and the cues of the abilities §4C (G2) removed (Blood Frenzy, Predatory Grasp, the Blood Bolt) have no content.

const FakeAudio := preload("res://tests/m12/fixtures/director_fake_audio.gd")
const FakeWorld := preload("res://tests/m12/fixtures/director_fake_world.gd")
const Core := preload("res://tests/m12/core_fixtures.gd")
const PLAYER_SCENE := preload("res://actors/player/player.tscn")
const BRAWLER_SCENE := preload("res://actors/enemies/brawler.tscn")

var _audio: FakeAudio
var _director: AudioDirector
var _world: Node2D
var _player: Player


func before_test() -> void:
	_audio = auto_free(FakeAudio.new()) as FakeAudio
	_director = AudioDirector.new()
	_director.audio = _audio
	for source: String in ["router", "night_cycle", "game_state", "headquarters"]:
		_director.set(source, auto_free(FakeWorld.new()))
	_director.loading_check = func() -> bool: return false
	add_child(auto_free(_director) as AudioDirector)
	_director.set_process(false)
	_director.set_physics_process(false)
	_world = auto_free(Node2D.new()) as Node2D
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_world)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(40, 40)
	_world.add_child(_player)
	_audio.clear()


func _brawler(at: Vector2) -> Enemy:
	var brawler := BRAWLER_SCENE.instantiate() as Enemy
	brawler.position = at
	_world.add_child(brawler)
	_audio.clear()
	return brawler


func test_every_abilitys_refused_press_plays_the_soft_refusal_never_positional() -> void:
	var refusing: Array[Node] = []
	for node: Node in _player.find_children("*", "", true, false):
		if node.has_signal(&"use_refused"):
			refusing.append(node)
	# Blood Veil and Feeding, and Enhanced Senses if it sits on the player (M14 §4C: the three abilities).
	assert_int(refusing.size()).is_greater_equal(2)
	for node: Node in refusing:
		node.emit_signal(&"use_refused", AbilityStatus.REASON_BUSY)
	assert_int(_audio.calls.size()).is_equal(refusing.size())
	for call: Array in _audio.calls:
		assert_array(call).is_equal(["sfx", AudioIds.ABILITY_REFUSED, null])
	_director.actor_cues.attach(refusing[0])  # again: still one connection
	refusing[0].emit_signal(&"use_refused", AbilityStatus.REASON_COOLDOWN)
	assert_int(_audio.calls.size()).is_equal(refusing.size() + 1)


func test_the_refusal_is_rate_limited_by_its_content() -> void:
	var real := load(AudioContent.PATH) as AudioContent
	var content := AudioContent.new()
	content.sounds.append(real.find_sound(AudioIds.ABILITY_REFUSED))
	var audio := Core.manager(self, content)
	var heard: Array[StringName] = []
	audio.sfx_played.connect(func(id: StringName) -> void: heard.append(id))
	for _i: int in 6:  # six presses in 0.3 s (a mashed key)
		audio.play_sfx(AudioIds.ABILITY_REFUSED)
		Core.run(audio, 0.05)
	assert_int(heard.size()).is_equal(1)
	Core.run(audio, 0.5)
	audio.play_sfx(AudioIds.ABILITY_REFUSED)
	assert_int(heard.size()).is_equal(2)
	audio.free()


func test_every_new_ability_id_has_quiet_content_apart_from_the_wind_up() -> void:
	var content := load(AudioContent.PATH) as AudioContent
	var ids: Array[StringName] = [AudioIds.ABILITY_REFUSED]
	var windup: Array[String] = []
	for stream: AudioStream in content.find_sound(AudioIds.ENEMY_WINDUP).streams:
		windup.append(stream.resource_path)
	for id: StringName in ids:
		var sound := content.find_sound(id)
		assert_object(sound).override_failure_message("no sound %s" % id).is_not_null()
		assert_bool(sound.streams.is_empty()).is_false()
		for stream: AudioStream in sound.streams:
			assert_bool(stream.resource_path in windup).override_failure_message(String(id)).is_false()
	var refused := content.find_sound(AudioIds.ABILITY_REFUSED)
	assert_bool(refused.positional).is_false()
	assert_int(refused.max_voices).is_equal(1)
	assert_int(refused.min_interval_ms).is_greater_equal(300)
	assert_float(refused.volume_db).is_less(content.find_sound(AudioIds.UI_CONFIRM).volume_db)
	# The removed abilities' cues (M14 §4C, G2) are gone from the ids and the content.
	for removed: StringName in [&"sfx_blood_bolt_cast", &"sfx_blood_bolt_hit", &"sfx_frenzy_start", &"sfx_frenzy_end",
			&"sfx_grasp_reach", &"sfx_grasp_pull", &"sfx_grasp_resist", &"sfx_bolt_interrupt"]:
		assert_bool(removed in AudioIds.SFX_IDS).override_failure_message(String(removed)).is_false()
		assert_object(content.find_sound(removed)).override_failure_message(String(removed)).is_null()

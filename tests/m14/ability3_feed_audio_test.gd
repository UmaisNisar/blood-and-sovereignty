extends GdUnitTestSuite
## Feeding's sound against its animation (M14 §4D H5, agent A2), with the real player scene and the AudioDirector's
## real AudioActorCues (its `play` recorded): the seize at the press, the bite on the flash's frame (0.08 s), a gulp
## on each gulp frame (0.30, 0.52, 0.74 s), the restoration on the drink's end (0.85 s), each cue on the same
## physics frame as the signal that shows it; every take is long enough to cover its moment and no take outlasts the
## feed by more than its tail; a hit in the drink silences the cues still to come. The visible counterparts: the
## restore pulse on Adrian and the HUD heart's two beats.

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")
const CONTENT := "res://content/audio/audio_content.tres"
const STEP := 1.0 / 60.0

var _f: Fixtures
var _cues: AudioActorCues
## [id, physics frame] per cue played.
var _played: Array[Array] = []
## Signal name -> the physics frames it was sent on.
var _sent: Dictionary[String, Array] = {}


func before_test() -> void:
	_f = Fixtures.new(self)
	_played.clear()
	_sent.clear()
	_cues = AudioActorCues.new()
	_cues.play = func(id: StringName, _at: Variant) -> void: _played.append([id, Engine.get_physics_frames()])


func after_test() -> void:
	_f.clear()
	for child: Node in get_children():
		if child is FeedMotes:
			child.free()


func _feed_scene() -> Array:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var prey := _f.feedable(Vector2(112, 100))
	var figure := Sprite2D.new()
	figure.name = "Sprite"
	prey.get_parent().add_child(figure)
	for node: Node in [adrian, prey] + adrian.find_children("*", "", true, false):
		_cues.attach(node)
	var embrace := adrian.get_node(^"FeedingEmbrace") as FeedingEmbrace
	var feeding := adrian.get_node(^"Feeding") as FeedingAbility
	prey.feeding_started.connect(func(_by: Node2D) -> void: _mark("started"))
	embrace.bitten.connect(func(_at: Vector2) -> void: _mark("bitten"))
	embrace.gulped.connect(func(_at: Vector2) -> void: _mark("gulped"))
	feeding.finished.connect(func(_t: Feedable, _h: int) -> void: _mark("finished"))
	return [adrian, prey]


func _mark(signal_name: String) -> void:
	if not _sent.has(signal_name):
		_sent[signal_name] = []
	_sent[signal_name].append(Engine.get_physics_frames())


func _frames_of(id: StringName) -> Array[int]:
	var frames: Array[int] = []
	for entry: Array in _played:
		if entry[0] == id:
			frames.append(entry[1] as int)
	return frames


func test_each_cue_starts_on_the_frame_its_moment_shows() -> void:
	var made: Array = _feed_scene()
	var adrian := made[0] as Player
	await _f.frames(2)
	await _f.tap(&"feed")
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.FEED, 120)
	assert_array(_frames_of(AudioIds.FEED)).is_equal(_sent["started"])
	assert_array(_frames_of(AudioIds.FEED_BITE)).is_equal(_sent["bitten"])
	assert_array(_frames_of(AudioIds.FEED_GULP)).is_equal(_sent["gulped"])
	assert_array(_frames_of(AudioIds.FEED_RESTORE)).is_equal(_sent["finished"])
	# Against the animation's own timing, from the press (the seize), within a frame.
	var start: int = _sent["started"][0]
	var at := func(frame: int) -> float: return (frame - start) * STEP
	assert_float(at.call(_sent["bitten"][0])).is_equal_approx(FeedingEmbrace.DRAW_IN_SECONDS, STEP * 1.5)
	var gulps: Array = _sent["gulped"]
	assert_int(gulps.size()).is_equal(3)
	for i: int in gulps.size():
		var expected: float = FeedingEmbrace.FIRST_GULP + FeedingEmbrace.GULP_PERIOD * i
		assert_float(at.call(gulps[i])).is_equal_approx(expected, STEP * 1.5)
	var feeding := adrian.get_node(^"Feeding") as FeedingAbility
	assert_float(at.call(_sent["finished"][0])).is_equal_approx(feeding.feed_seconds, STEP * 1.5)


func test_the_takes_cover_their_moments_and_end_with_the_feed() -> void:
	var content := load(CONTENT) as AudioContent
	var feeding := FeedingAbility.new()
	var length := func(id: StringName) -> float:
		var sound := content.find_sound(id) as SoundData
		var longest: float = 0.0
		for stream: AudioStream in sound.streams:
			longest = maxf(longest, stream.get_length())
		return longest
	# The seize lasts past the bite; a gulp past the next gulp (they overlap as a pulse, two voices); the
	# restoration covers the release and ends within half a second after it (the satisfying end, not a drone).
	assert_float(length.call(AudioIds.FEED)).is_greater(FeedingEmbrace.DRAW_IN_SECONDS)
	assert_float(length.call(AudioIds.FEED_BITE)).is_between(0.15, 0.4)
	assert_float(length.call(AudioIds.FEED_GULP)).is_between(FeedingEmbrace.GULP_PERIOD, 0.5)
	assert_float(length.call(AudioIds.FEED_RESTORE)).is_between(feeding.release_seconds, feeding.release_seconds + 0.6)
	assert_int((content.find_sound(AudioIds.FEED_GULP) as SoundData).max_voices).is_greater_equal(2)
	feeding.free()


func test_a_hit_in_the_drink_silences_the_cues_still_to_come() -> void:
	var made: Array = _feed_scene()
	var adrian := made[0] as Player
	await _f.frames(2)
	await _f.tap(&"feed")
	await _f.until(func() -> bool: return _sent.has("gulped"), 40)
	_f.enemy_hit(Rect2(90, 80, 12, 24), 10, Vector2.LEFT)
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.HURT, 10)
	await _f.frames(60)
	assert_int(_frames_of(AudioIds.FEED_GULP).size()).override_failure_message("gulps after the hit").is_equal(1)
	assert_array(_frames_of(AudioIds.FEED_RESTORE)).is_empty()


func test_the_restore_shows_on_adrian_and_on_the_hud_heart() -> void:
	var made: Array = _feed_scene()
	var adrian := made[0] as Player
	var embrace := adrian.get_node(^"FeedingEmbrace") as FeedingEmbrace
	adrian.get_health().debug_set_current(50)
	await _f.frames(2)
	await _f.tap(&"feed")
	var motes: FeedMotes = embrace.get_motes()
	await _f.until(func() -> bool: return _sent.has("finished"), 90)
	await _f.until(func() -> bool: return is_instance_valid(motes) and motes.is_pulsing(), 30)
	assert_bool(is_instance_valid(motes) and motes.is_pulsing()).override_failure_message("no pulse on Adrian").is_true()
	for at: Vector2 in motes.drawn_positions():
		assert_object(at).is_equal(at.floor())
	# The HUD heart: two crimson beats across the restore pulse, none outside them.
	assert_float(Hud.heart_beat(0.06)).is_greater(0.5)
	assert_float(Hud.heart_beat(0.16)).is_equal(0.0)
	assert_float(Hud.heart_beat(0.26)).is_greater(0.3)
	assert_float(Hud.heart_beat(0.6)).is_equal(0.0)

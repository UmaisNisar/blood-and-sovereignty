extends GdUnitTestSuite
## QA M12: combat, ability and guard audio in the real game (core/main/main.tscn, the real arena and corridor
## enemies, the real player and abilities), played with injected keys (tests/m12/qa_driver_m12.gd). What is
## checked is what the game asked the `Audio` autoload to play and Audio's fade state (headless: no sound).
## - Scenario 4: an engaged brawler brings `mus_combat` with the fast fades; its wind-up plays
##   `sfx_enemy_windup` in the same physics frame (±1) as its telegraph (the M8 visible tell) appears, and the
##   telegraph is already visible when the cue is played; Adrian's hurt (+ vocalisation), light and heavy swings
##   (+ effort), hits, the enemy's hurt and death; after the last enemy goes, the combat music is held for the
##   release, then the arena's music comes back with the normal fades. Every frame: one track, no cut (scenario 2).
## - Scenario 6: Blood Veil (M14), Senses on and off, feeding (the Blood Bolt's cues until M14 §4C) (and no death cry for a
##   fed-on enemy).
## - Scenario 5 (and 11): the corridor guard's suspicious and alarmed cues, each with the guard's "?" / "!" glyph
##   already showing when it plays.
## Enemies are never moved; Adrian is placed beside them between steps (as QA M8 did). Saves:
## user://test_saves/qa_m12_combat; settings: user://test_settings/qa_m12_combat.cfg.

const Session := preload("res://tests/m12/qa_session_m12.gd")
const Driver := preload("res://tests/m12/qa_driver_m12.gd")
const S := EnemyBrain.State
const A := GuardAlert.Alert
const SAVE_DIR := "user://test_saves/qa_m12_combat"
const SETTINGS := "user://test_settings/qa_m12_combat.cfg"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = (await _s.start_m12(self, SAVE_DIR, SETTINGS)) as Driver
	_ok(_d.error.is_empty())


func after_test() -> void:
	await _s.stop()


func test_a_brawler_fight_combat_music_windup_with_its_telegraph_swings_hits_hurt_death_and_calm_returns() -> void:
	_ok(await _d.street_to_arena())
	_ok(await _d.wait_music(AudioIds.MUS_TOWN))
	var near := _d.enemy("Brawler")
	var mark: int = _d.sfx.size()
	var sample_mark: int = _d.samples.size()

	# Engaged: combat music, fast fades (out 0.4 s from full, in 0.6 s).
	_d.player().place_at(near.global_position + Vector2(60, 0), Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return not _d.engaged().is_empty(), "the brawler to engage"))
	_ok(await _d.wait_until(func() -> bool: return Audio.current_music() == AudioIds.MUS_COMBAT, "combat music", 500))
	var asked_frame: int = _request_frame(AudioIds.MUS_COMBAT)

	# Its wind-up: the cue and the telegraph together.
	_ok(await _d.wait_state(near, S.WIND_UP, 6000))
	_ok(await _d.wait_sfx(AudioIds.ENEMY_WINDUP, mark, "the wind-up cue", 500))
	await _d.physics_frames(2)
	_assert_windups_match_telegraphs()

	# Adrian takes the strike: hurt + vocalisation.
	_ok(await _d.wait_until(func() -> bool: return _d.health().current < 100, "the strike to land", 4000))
	_ok(await _d.wait_sfx(AudioIds.PLAYER_HURT, mark, "the hurt cue", 500))
	assert_int(_d.count(AudioIds.VOX_HURT, mark)).is_greater_equal(1)
	_ok(await _d.wait_music(AudioIds.MUS_COMBAT, 3000))
	var out_seconds: float = _seconds_between(asked_frame, _first_frame_on(AudioIds.MUS_COMBAT, sample_mark))
	var in_seconds: float = _seconds_between(_first_frame_on(AudioIds.MUS_COMBAT, sample_mark),
			_first_full_frame(AudioIds.MUS_COMBAT, sample_mark))
	print("QA_M12 combat music: requested at frame %d, town faded out in %.2f s, combat faded in over %.2f s"
			% [asked_frame, out_seconds, in_seconds])
	assert_float(out_seconds).is_between(Audio.MUSIC_FADE_OUT_FAST * 0.8, Audio.MUSIC_FADE_OUT_FAST * 1.5)
	assert_float(in_seconds).is_between(Audio.MUSIC_FADE_IN_FAST * 0.8, Audio.MUSIC_FADE_IN_FAST * 1.5)

	# The fight: light swings, the heavy third (+ effort), hits, its hurt, then its death.
	for chain: int in 8:
		if near.is_defeated():
			break
		await _chain(near, Vector2i.LEFT)  # a chain its strike interrupts is simply tried again
	assert_bool(near.is_defeated()).override_failure_message("the brawler survived 8 chains").is_true()
	await _d.physics_frames(2)
	var played: Array[StringName] = _d.sfx_ids(mark)
	print("QA_M12 fight cues: %s" % [_summary(played)])
	for id: StringName in [AudioIds.SWING_LIGHT, AudioIds.SWING_HEAVY, AudioIds.VOX_EFFORT, AudioIds.HIT,
			AudioIds.ENEMY_HURT, AudioIds.ENEMY_DEATH]:
		assert_bool(played.has(id)).override_failure_message("%s never played: %s" % [id, _summary(played)]).is_true()
	assert_int(_d.count(AudioIds.ENEMY_DEATH, mark)).is_equal(1)
	assert_int(_d.count(AudioIds.SWING_HEAVY, mark)).is_equal(_d.count(AudioIds.VOX_EFFORT, mark))
	_assert_windups_match_telegraphs()

	# Calm returns: combat held for the release after the last enemy left the fight, then the arena's own music
	# with the normal fades.
	_ok(await _d.wait_until(func() -> bool: return _d.engaged().is_empty(), "nobody engaged", 2000))
	var calm_ms: int = Time.get_ticks_msec()
	var calm_mark: int = _d.samples.size()
	await _d.physics_frames(60)
	assert_str(String(Audio.current_music())).override_failure_message("combat music not held for the release") \
			.is_equal(String(AudioIds.MUS_COMBAT))
	_ok(await _d.wait_until(func() -> bool: return Audio.current_music() == AudioIds.MUS_TOWN, "the town music back", 6000))
	var held_seconds: float = (Time.get_ticks_msec() - calm_ms) / 1000.0
	var back_frame: int = _request_frame(AudioIds.MUS_TOWN)
	_ok(await _d.wait_music(AudioIds.MUS_TOWN, 6000))
	var back_out: float = _seconds_between(back_frame, _first_frame_on(AudioIds.MUS_TOWN, calm_mark))
	var back_in: float = _seconds_between(_first_frame_on(AudioIds.MUS_TOWN, calm_mark),
			_first_full_frame(AudioIds.MUS_TOWN, calm_mark))
	print("QA_M12 calm: held %.2f s after the last enemy, combat faded out in %.2f s, town in over %.2f s"
			% [held_seconds, back_out, back_in])
	assert_float(held_seconds).is_between(MusicRules.COMBAT_RELEASE_SECONDS * 0.9, MusicRules.COMBAT_RELEASE_SECONDS + 1.0)
	assert_float(back_out).is_between(Audio.MUSIC_FADE_OUT * 0.8, Audio.MUSIC_FADE_OUT * 1.5)
	assert_float(back_in).is_between(Audio.MUSIC_FADE_IN * 0.8, Audio.MUSIC_FADE_IN * 1.5)
	print("QA_M12 audible tracks through the fight: %s" % [_d.audible_tracks(sample_mark)])
	assert_array(_d.audible_tracks(sample_mark)).is_equal([AudioIds.MUS_TOWN, AudioIds.MUS_COMBAT, AudioIds.MUS_TOWN])
	assert_array(Array(_d.music_violations())).is_empty()


func test_abilities_blood_veil_senses_and_feeding_play_their_cues() -> void:
	_ok(await _d.street_to_arena())
	var far := _d.enemy("Brawler2")  # (480, 296)
	# Senses on and off.
	var mark: int = _d.sfx.size()
	await _d.tap(Driver.KEY_SENSES)
	_ok(await _d.wait_sfx(AudioIds.SENSES_ON, mark, "senses on", 1000))
	await _d.physics_frames(10)
	await _d.tap(Driver.KEY_SENSES)
	_ok(await _d.wait_sfx(AudioIds.SENSES_OFF, mark, "senses off", 1000))
	# Blood Veil (M14 E1: it replaced Shadow Step and the dash), in the open, away from the brawlers: one cue.
	_d.player().place_at(Vector2(320, 200), Vector2i.RIGHT)
	await _d.physics_frames(4)
	mark = _d.sfx.size()
	await _d.tap(Driver.KEY_DASH)
	_ok(await _d.wait_sfx(AudioIds.BLOOD_VEIL, mark, "the Blood Veil cue", 1000))
	await _d.physics_frames(30)
	assert_int(_d.count(AudioIds.BLOOD_VEIL, mark)).is_equal(1)
	# (M14 §4C, G2: the Blood Bolt and its cast and hit cues are gone.)
	# Stagger it with a swing, then feed: the feeding cue, and no death cry for a fed-on enemy.
	_ok(await _combo_until(far, func() -> bool: return far.get_state() == S.STAGGERED, Vector2i.RIGHT))
	await _d.physics_frames(2)
	_ok(await _walk_into_reach(far))
	mark = _d.sfx.size()
	_ok(await _d.feed_on(far))
	print("QA_M12 feeding cues: %s" % [_summary(_d.sfx_ids(mark))])
	assert_int(_d.count(AudioIds.FEED, mark)).is_equal(1)
	assert_int(_d.count(AudioIds.ENEMY_DEATH, mark)).is_equal(0)
	_assert_windups_match_telegraphs(false)
	assert_array(Array(_d.music_violations())).is_empty()


func test_the_corridor_guard_cues_suspicion_and_alarm_with_its_glyph_showing() -> void:
	_ok(await _d.street_to_yard())
	_ok(await _d.yard_to_corridor())
	var guard := _d.guard()
	_ok(await _d.wait_until(func() -> bool: return guard.global_position.x >= 700.0, "the guard walking east", 6000))
	var mark: int = _d.sfx.size()
	_d.player().place_at(guard.global_position + Vector2(50, 0), Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return guard.get_alert() == A.SUSPICIOUS, "suspicious", 1000))
	_ok(await _d.wait_sfx(AudioIds.GUARD_SUSPICIOUS, mark, "the suspicious cue", 500))
	_ok(await _d.wait_until(func() -> bool: return guard.get_alert() == A.ALARMED, "alarmed", 3000))
	_ok(await _d.wait_sfx(AudioIds.GUARD_ALARMED, mark, "the alarmed cue", 500))
	print("QA_M12 guard cues with the glyph at that moment: %s" % [_d.guard_cues])
	assert_array(_d.guard_cues).is_equal([[AudioIds.GUARD_SUSPICIOUS, "?"], [AudioIds.GUARD_ALARMED, "!"]])
	assert_bool(guard.get_glyph().is_visible_in_tree()).is_true()
	# The alarm starts a fight: combat music.
	_ok(await _d.wait_until(func() -> bool: return Audio.current_music() == AudioIds.MUS_COMBAT, "combat music", 2000))
	_ok(await _d.wait_state(guard, S.WIND_UP, 6000))
	await _d.physics_frames(2)
	_assert_windups_match_telegraphs()
	assert_array(Array(_d.music_violations())).is_empty()


# --- Helpers --------------------------------------------------------------------------------------------

## Every wind-up cue had its enemy's telegraph visible at that moment, and every telegraph that appeared had a
## wind-up cue within one physics frame (scenario 4's "same frame, ± 1"; scenario 11's visual counterpart).
func _assert_windups_match_telegraphs(required: bool = true) -> void:
	print("QA_M12 wind-ups: cues %s, telegraphs seen %s" % [_d.windups_heard, _d.telegraphs_seen])
	if required:
		assert_int(_d.windups_heard.size()).override_failure_message("no wind-up cue").is_greater(0)
	for heard: Array in _d.windups_heard:
		assert_bool((heard[1] as Array).is_empty()).override_failure_message(
				"a wind-up cue at physics frame %d with no telegraph visible" % heard[0]).is_false()
	for seen: Array in _d.telegraphs_seen:
		var matched: bool = false
		for heard: Array in _d.windups_heard:
			matched = matched or (absi(int(heard[0]) - int(seen[0])) <= 1 and (heard[1] as Array).has(seen[1]))
		assert_bool(matched).override_failure_message("%s's telegraph at physics frame %d had no wind-up cue within 1 frame"
				% [seen[1], seen[0]]).is_true()


func _request_frame(id: StringName) -> int:
	for i: int in range(_d.music_requests.size() - 1, -1, -1):
		if _d.music_requests[i][0] == id:
			return int(_d.music_requests[i][1])
	return -1


## The first sampled frame since `from` with `id` on the player.
func _first_frame_on(id: StringName, from: int) -> int:
	for i: int in range(from, _d.samples.size()):
		if _d.samples[i][1] == id:
			return int(_d.samples[i][0])
	return -1


## The first sampled frame, after `id` was last loaded, at full gain.
func _first_full_frame(id: StringName, from: int) -> int:
	var on: int = _first_frame_on(id, from)
	for i: int in range(from, _d.samples.size()):
		if int(_d.samples[i][0]) >= on and _d.samples[i][1] == id and float(_d.samples[i][2]) >= 1.0:
			return int(_d.samples[i][0])
	return -1


## Seconds of sampled frame deltas from frame `a` (exclusive) to frame `b` (inclusive).
func _seconds_between(a: int, b: int) -> float:
	var total: float = 0.0
	for sample: Array in _d.samples:
		if int(sample[0]) > a and int(sample[0]) <= b:
			total += float(sample[4])
	return total


static func _summary(ids: Array[StringName]) -> Dictionary:
	var counts: Dictionary = {}
	for id: StringName in ids:
		counts[id] = int(counts.get(id, 0)) + 1
	return counts


## As QA M8: stands beside `target` and attacks with real K presses, one per swing, until `done` or 9 swings.
func _combo_until(target: Enemy, done: Callable, side: Vector2i) -> bool:
	for i: int in 9:
		if bool(done.call()):
			return true
		if _d.gap(target) > 16.0:
			_d.player().place_at(target.global_position - Vector2(side) * 14.0, side)
			await _d.physics_frames(1)
		await _d.tap(Driver.KEY_ATTACK)
		await _d.wait_until(func() -> bool: return not _d.melee().combo.is_swinging() or bool(done.call()),
				"the swing to end", 2000)
	return bool(done.call()) or _d.fail("%s: not done after 9 swings (Health %d, state %s)" % [target.name,
			target.get_health().current, S.keys()[target.get_state()]])


## As QA M8's full chain: in the target's punish window, 14 px beside it, one K press per swing, each buffered
## during the one before, so the third is the heavy swing. True once the chain ended (or the target was defeated);
## false when a swing never came (a strike interrupted it): the caller tries again.
func _chain(target: Enemy, side: Vector2i) -> bool:
	await _d.wait_until(func() -> bool: return not _d.melee().combo.is_swinging(), "the last swing to end", 2000)
	await _d.physics_frames(30)  # past the combo's reset window: the next press starts a new chain at step 1
	# Its punish window (after its strike) or a stagger, so its next strike doesn't interrupt the chain (QA M8).
	var open := func() -> bool: return target.is_defeated() or target.get_state() in [S.RECOVER, S.STAGGERED]
	await _d.wait_until(open, "the brawler's punish window", 6000)
	for step: int in 3:
		if target.is_defeated():
			return true
		if _d.gap(target) > 16.0:
			_d.player().place_at(target.global_position - Vector2(side) * 14.0, side)
			await _d.physics_frames(1)
		if not await _d.wait_until(func() -> bool: return _d.melee().combo.step == step, "swing %d" % step, 1000):
			return false
		await _d.physics_frames(4)
		await _d.tap(Driver.KEY_ATTACK)
	return await _d.wait_until(func() -> bool: return not _d.melee().combo.is_swinging() or target.is_defeated(),
			"the chain to end", 3000)


func _walk_into_reach(target: Enemy) -> bool:
	if _d.gap(target) <= 16.0:
		return true
	var toward: Vector2 = target.global_position - _d.player().global_position
	var code: Key = KEY_D if toward.x > 0.0 else KEY_A
	return await _d.hold_key_until(code, func() -> bool: return _d.gap(target) <= 16.0, "reach of %s" % target.name,
			3000)


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error if _d != null else "no driver").is_true()

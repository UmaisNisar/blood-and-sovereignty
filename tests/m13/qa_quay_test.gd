extends GdUnitTestSuite
## QA M13, scenario 4 (stealth and combat), in the real game from the title (the packet, the board, the quay door):
## - the timed crossing: from the gate, waiting for both quay guards to walk away, then the real player body walks
##   the gate-to-cargo-door path with held keys and goes in; neither guard ever leaves UNAWARE (the gap works for a
##   real body with real collision, not only in world_slice_stealth_test's simulation);
## - the stealth feed: each quay guard fed on from behind while it walks: a takedown that records nothing (no fight
##   flag, Q-59), and the grate records `sneak`;
## - the hatch by Senses: the drag marks can't be used without Senses; with them (Q), "Look" finds the hatch and the
##   hatch door appears and leads in (Hanne's tip is the branch runs' way);
## - seen: in a guard's cone, "?" then "!", both guards engage (the alarm reaches the other), the fight flag on a
##   combat death, the grate records `fight`;
## - the hold: two keepers (Adrian invulnerable: a bot that only swings dies to two keepers, observed once; the
##   fight's difficulty is M14's feel review, not a defect): every wind-up shows the raised-arm pose and the strike
##   area's telegraph, and `sfx_enemy_windup` is requested with the telegraph showing; one keeper staggered and fed
##   on (the embrace and the brief crimson flash), the other fought down; both lie in the defeated pose with no node
##   added to the location (no blood pool).
## Saves: user://test_saves/m13_qa/quay; settings: user://test_settings/m13_qa/quay.cfg.

const Session := preload("res://tests/m13/qa_session_m13.gd")
const Driver := preload("res://tests/m13/qa_driver_m13.gd")
const S := EnemyBrain.State
const A := GuardAlert.Alert
const SAVE_DIR := "user://test_saves/m13_qa/quay"
const SETTINGS := "user://test_settings/m13_qa/quay.cfg"
const QUEST := &"quest_slice_factors_books"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_title(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))
	_ok(await _d.read_packet())
	_ok(await _d.plan_warehouse())
	_ok(await _d.hq_to_docks())


func after_test() -> void:
	await _s.stop()


func test_a_timed_crossing_takes_the_real_body_past_both_guards_unseen() -> void:
	var started: int = Time.get_ticks_msec()
	var passed: bool = false
	for attempt: int in 2:
		passed = await _d.sneak_across()
		if passed:
			break
	assert_bool(passed).override_failure_message(_d.error).is_true()
	print("QA_M13 timed crossing: in the warehouse after %.1f s (wait included); guards' highest alert %s; feet %s"
			% [(Time.get_ticks_msec() - started) / 1000.0, _d.guard_alerts, _d.player().global_position])
	assert_str(String(_d.here())).is_equal(String(Driver.WAREHOUSE))
	# M14 (F5): once inside, the watch also sees the warehouse crew; none may notice him.
	assert_bool(_d.guard_alerts.has("QuayGuard") and _d.guard_alerts.has("QuayGuard2")).is_true()
	for name: String in _d.guard_alerts:
		assert_int(_d.guard_alerts[name]).override_failure_message("%s noticed him" % name).is_equal(A.UNAWARE)
	assert_bool(GameState.has_flag(&"flag_slice_quay_fight")).is_false()


func test_stealth_feeds_from_behind_record_nothing_and_the_grate_records_sneak() -> void:
	_d.watch_guards()
	var fed: PackedStringArray = []
	for i: int in 2:
		var standing := _d.guards()
		if standing.is_empty():
			break
		var target: Guard = standing[0]
		_ok(await _d.wait_until(func() -> bool: return target.velocity.length() > 1.0, "%s walking" % target.name, 3000))
		# A player walks from one guard to the other; the harness places him, so wait as long as the walk takes at
		# least: until the last feed's sound (1.1 s, one voice at a time) has ended.
		_ok(await _d.wait_until(func() -> bool: return Audio.active_voices(AudioIds.FEED) == 0, "the feed sound", 3000))
		var marks: int = _d.sfx.size()
		var starts: Array[int] = []
		var on_start := func(_feeder: Node2D) -> void: starts.append(Time.get_ticks_msec())
		target.get_feedable().feeding_started.connect(on_start)
		var began: int = Time.get_ticks_msec()
		_ok(await _d.feed_from_behind(target))
		fed.append("%s (feeding_started %d at +%s ms, feed cue %d, death cry %d, %d ms)" % [target.name, starts.size(),
				starts.map(func(t: int) -> int: return t - began), _d.count(AudioIds.FEED, marks),
				_d.count(AudioIds.ENEMY_DEATH, marks), Time.get_ticks_msec() - began])
		assert_int(_d.count(AudioIds.FEED, marks)).override_failure_message("no feed cue on %s" % target.name) \
				.is_equal(starts.size())
		assert_bool(target.is_defeated()).is_true()
		assert_bool(GameState.has_flag(&"flag_slice_quay_fight")).override_failure_message("a feed counted as a fight") \
				.is_false()
	print("QA_M13 stealth feeds: %s; highest alerts %s" % [fed, _d.guard_alerts])
	assert_int(fed.size()).is_equal(2)
	assert_array(_d.guards()).is_empty()
	_ok(await _d.docks_to_front_door())
	_ok(await _d.free_and_find())
	assert_str(String(Quests.approach(QUEST))).is_equal("sneak")


func test_the_drag_marks_need_senses_and_open_the_hatch() -> void:
	var marks := _d.node("InspectDragMarks") as Inspectable
	assert_bool(_d.present("DoorToHatch")).is_false()
	_d.player().place_at(marks.global_position + Vector2(0, -20), Vector2i.DOWN)
	await _d.physics_frames(4)
	assert_bool(_d.interactor().target == marks).override_failure_message("usable without Senses").is_false()
	await _d.press(Driver.KEY_SENSES)
	_ok(_d.senses().is_active())
	var pages := await _d.inspect("InspectDragMarks")
	print("QA_M13 drag marks (Senses): %s" % [pages])
	assert_str(pages[0]).starts_with("Drag marks. Someone scrubbed")
	assert_bool(GameState.has_flag(&"flag_slice_found_hatch")).is_true()
	await _d.press(Driver.KEY_SENSES)
	_ok(await _d.wait_until(func() -> bool: return _d.present("DoorToHatch"), "the hatch door", 1000))
	_ok(await _d.docks_to_hatch())
	assert_object(_d.player().global_position).is_equal(Driver.WAREHOUSE_HATCH)


func test_seen_by_a_guard_both_engage_and_a_combat_death_records_the_fight() -> void:
	var mark: int = _d.sfx.size()
	_ok(await _d.get_seen())
	print("QA_M13 seen: guard cues with every guard's glyph %s, engaged %d" % [_d.alert_cues, _d.engaged().size()])
	var showed: Array[String] = []
	for cue: Array in _d.alert_cues:
		var glyphs: Dictionary = cue[1]
		var wanted: String = "!" if cue[0] == AudioIds.GUARD_ALARMED else "?"
		showed.append(wanted if wanted in glyphs.values() else "none")
	assert_bool(showed.has("!")).override_failure_message("no '!' with the alarm cue: %s" % [_d.alert_cues]).is_true()
	assert_bool(showed.has("none")).override_failure_message("a cue with no glyph: %s" % [_d.alert_cues]).is_false()
	# The two yard guards (by name: M14 F5 added guards elsewhere); every enemy engaged is fought and must die.
	var yard_engaged := func() -> bool:
		var names: Array = _d.engaged().map(func(n: Node) -> String: return String(n.name))
		return "QuayGuard" in names and "QuayGuard2" in names
	_ok(await _d.wait_until(yard_engaged, "both guards engaged", 3000))
	var joined: int = _d.engaged().size()
	_d.set_invulnerable(true)
	_ok(await _d.defeat_all())
	assert_bool(GameState.has_flag(&"flag_slice_quay_fight")).is_true()
	assert_int(_d.count(AudioIds.ENEMY_DEATH, mark)).is_equal(joined)
	_ok(await _d.docks_to_front_door())
	_ok(await _d.free_and_find())
	assert_str(String(Quests.approach(QUEST))).is_equal("fight")


func test_the_hold_fight_shows_its_tells_feeds_with_an_embrace_and_leaves_no_blood() -> void:
	_ok(await _d.hanne_tip())
	_ok(await _d.docks_to_hatch())
	_d.set_invulnerable(true)
	var location := SceneRouter.current_location()
	var names_before: Dictionary[int, bool] = {}
	for each: Node in location.find_children("*", "", true, false):
		names_before[each.get_instance_id()] = true
	var nodes_before: int = names_before.size()
	var keepers := _d.keepers()
	assert_int(keepers.size()).is_equal(2)
	var poses: Array[String] = []
	var seen_windup_pose: Array[bool] = [false]
	var watch := func() -> void:
		for k: Enemy in keepers:
			if is_instance_valid(k) and k.get_state() == S.WIND_UP:
				if k.get_visuals().get_pose() == EnemyLook.WIND_UP and k.get_telegraph().visible:
					seen_windup_pose[0] = true
				elif poses.size() < 5:
					poses.append("%s wind-up with pose %s, telegraph %s" % [k.name, k.get_visuals().get_pose(),
							k.get_telegraph().visible])
	get_tree().physics_frame.connect(watch)
	var mark: int = _d.sfx.size()
	# The west keeper: staggered by the heavy third, then fed on.
	var west: Enemy = keepers[0]
	_ok(await _combo_until(west, func() -> bool: return west.get_state() == S.STAGGERED))
	if west.get_state() == S.STAGGERED and _d.gap(west) > 14.0:
		_d.player().place_at(west.global_position + Vector2(-12, 0), Vector2i.RIGHT)
	var embrace := _d.player().get_node(^"FeedingEmbrace") as FeedingEmbrace
	var seen: Array[bool] = [false, false]
	var look := func() -> void:
		seen[0] = seen[0] or embrace.is_embracing()
		seen[1] = seen[1] or embrace.is_flashing()
	get_tree().physics_frame.connect(look)
	var fed: bool = await _d.feed_on(west)
	get_tree().physics_frame.disconnect(look)
	_ok(fed)
	# The east keeper: fought down.
	var east: Enemy = keepers[1]
	_ok(await _d.defeat(east, 16))
	get_tree().physics_frame.disconnect(watch)
	await _d.physics_frames(4)
	print("QA_M13 hold fight: deaths %d, Health %d, embrace %s, flash %s, wind-up cues %s, telegraphs %s, odd poses %s"
			% [_d.deaths, _d.health().current, seen[0], seen[1], _d.windups_heard.size(), _d.telegraphs_seen.size(),
			poses])
	assert_int(_d.deaths).override_failure_message("Adrian died in the hold").is_equal(0)
	assert_bool(seen[0]).override_failure_message("no embrace while feeding").is_true()
	assert_bool(seen[1]).override_failure_message("no crimson flash while feeding").is_true()
	assert_bool(seen_windup_pose[0]).override_failure_message("never the wind-up pose with its telegraph").is_true()
	assert_array(poses).is_empty()
	assert_int(_d.count(AudioIds.ENEMY_WINDUP, mark)).is_greater(0)
	for heard: Array in _d.windups_heard:
		assert_bool((heard[1] as Array).is_empty()).override_failure_message("a wind-up cue with no telegraph").is_false()
	assert_int(_d.count(AudioIds.FEED, mark)).is_equal(1)
	for k: Enemy in keepers:
		assert_bool(k.is_defeated()).is_true()
		assert_str(String(k.get_visuals().get_pose())).is_equal(String(EnemyLook.DEFEATED))
	assert_bool(GameState.has_flag(&"flag_slice_keeper_west_down")).is_true()
	assert_bool(GameState.has_flag(&"flag_slice_keeper_east_down")).is_true()
	var after := location.find_children("*", "", true, false)
	var added := PackedStringArray()
	for each: Node in after:
		if not names_before.has(each.get_instance_id()):
			added.append(String(each.get_path()))
	print("QA_M13 hold nodes: %d before, %d after; nodes added by the fight: %s" % [nodes_before, after.size(), added])
	assert_array(Array(added)).override_failure_message("the fight left nodes behind: %s" % [added]).is_empty()
	assert_bool(_d.present("Grate")).is_true()


## Attack chains until `done` (or the target is defeated): QA M12's _combo_until.
func _combo_until(target: Enemy, done: Callable) -> bool:
	for chain: int in 10:
		if bool(done.call()) or target.is_defeated():
			return true
		await _d.chain_attack(target)
		if bool(done.call()):
			return true
	return bool(done.call()) or _d.fail("%s never reached the wanted state" % target.name)


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()

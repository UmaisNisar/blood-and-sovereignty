extends GdUnitTestSuite
## QA M14 addendum 4 (plan §4D, the owner's H1, H3, H4, H5, H6 and H7), in the real game from the title, through the
## real keys and the real content:
## - H1: after her scene at the HQ, Hanne walks to the quay door, it opens and closes, and she never pops out of sight
##   away from it.
## - H3: the lamplighter introduces himself once, acknowledges a later talk and ends a quick repeat; the reunion on
##   the quay is told once, also after a bench save, a restart and Continue.
## - H4: a real fight beside the fishwife sets her flag_seen_fight_ and she startles; the lamplighter, out of earshot,
##   learns nothing; the keepers' fight in the hold is seen by Bram.
## - H5: a takedown feed plays its four cues in order: seize, bite, gulps, restore at the drink's end.
## - H6: a staggered guard stands, sways and recovers (never the lying pose) and the stagger cue plays once.
## - H7: walking into the Factor's office starts `factor_entrance` once, within a moment, with control back after; going
##   out and in again, and a save and Continue, don't replay it; with the Factor already deceived (a save from before
##   the scene existed) it doesn't fire.
## Saves: user://test_saves/m14_qa/qa4_living; settings: user://test_settings/m14_qa/qa4_living.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/qa4_living"
const SETTINGS := "user://test_settings/m14_qa/qa4_living.cfg"
const S := EnemyBrain.State
const QUAY_DOOR := Vector2(328, 48)
const MET := &"flag_slice_factor_met"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))


func after_test() -> void:
	await _s.stop()


func test_h1_hanne_walks_out_through_the_quay_door() -> void:
	_ok(await _d.talk("ContactPacket", ["A man with two sets of books"]))
	var hanne := _d.node("HanneHq") as Node2D
	var door := _d.node("DoorToQuay") as Door
	var door_events: Array[String] = []
	door.npc_opened.connect(func() -> void: door_events.append("opened"))
	door.npc_closed.connect(func() -> void: door_events.append("closed"))
	var track: Array[Vector2] = []
	var sample := func() -> void:
		if is_instance_valid(hanne) and hanne.is_visible_in_tree():
			track.append(hanne.global_position)
	get_tree().physics_frame.connect(sample)
	_ok(await _d.hear_hanne())
	var gone := await _d.wait_until(func() -> bool: return not hanne.is_visible_in_tree(), "Hanne to leave", 20000)
	await _d.physics_frames(30)
	get_tree().physics_frame.disconnect(sample)
	var biggest: float = 0.0
	for i: int in range(1, track.size()):
		biggest = maxf(biggest, track[i].distance_to(track[i - 1]))
	var last: Vector2 = track[track.size() - 1] if not track.is_empty() else Vector2(-1, -1)
	print("QA4 H1 Hanne: left %s after %d visible frames, last seen at %s (door %s), largest step %.1f px, door %s" % [
			gone, track.size(), last, QUAY_DOOR, biggest, door_events])
	assert_bool(gone).is_true()
	assert_float(biggest).override_failure_message("she jumped %.1f px in a frame" % biggest).is_less(4.0)
	assert_float(last.distance_to(QUAY_DOOR)).override_failure_message("she vanished away from the door").is_less(20.0)
	assert_array(door_events).is_equal(["opened", "closed"])
	assert_bool(_d.player().is_input_enabled()).is_true()


func test_h3_the_lamplighter_remembers_and_ends_a_pestering() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	var first := PackedStringArray()
	var second := PackedStringArray()
	var later := PackedStringArray()
	_ok(await _d.talk("Lamplighter", [], first))
	_ok(await _d.talk("Lamplighter", [], second))
	await _d.physics_frames(int((NpcTalkMemory.RECENT_SECONDS + 1.0) * 60.0))
	_ok(await _d.talk("Lamplighter", [], later))
	print("QA4 H3 lamplighter: first %s | at once %s | later %s" % [first, second, later])
	assert_str("\n".join(first)).contains("Matthias Pell")
	assert_str("\n".join(second)).contains("having words")
	assert_str("\n".join(second)).not_contains("Matthias Pell")
	assert_str("\n".join(later)).not_contains("Matthias Pell")
	assert_str("\n".join(later)).not_contains("having words")
	assert_bool("\n".join(later).contains("Back again") or "\n".join(later).contains("Third time")).is_true()


func test_h3_the_reunion_is_told_once_also_after_a_save_and_continue() -> void:
	_ok(await _d.night_to_warehouse(false))
	_ok(await _d.free_and_find())
	_ok(await _d.warehouse_to_hatch())
	var first := PackedStringArray()
	_ok(await _d.talk("Hanne", [], first))
	var again := PackedStringArray()
	await _d.physics_frames(int((NpcTalkMemory.RECENT_SECONDS + 1.0) * 60.0))
	_ok(await _d.talk("Hanne", [], again))
	_ok(await _d.reach(Driver.DOCKS_BENCH, &"SavePoint"))
	await _d.press(KEY_E)
	_ok(await _d.wait_until(_d.save_menu().is_open, "the bench's save menu"))
	_ok(await _d.save_to_slot(2))
	_ok(await _d.close_save_menu())
	var title: TitleScreen = await _s.restart_to_title()
	await _d.frames(2)
	_ok(await _d.continue_game(title))
	await _d.physics_frames(10)
	var loaded := PackedStringArray()
	_ok(await _d.talk("Hanne", [], loaded))
	print("QA4 H3 reunion: first %s | again %s | after Continue %s" % [first, again, loaded])
	assert_str("\n".join(first)).contains("All six of us got home")
	assert_bool(GameState.has_flag(&"flag_slice_reunion_seen")).is_true()
	assert_str("\n".join(again)).not_contains("All six of us got home")
	assert_str("\n".join(loaded)).not_contains("All six of us got home")


func test_h4_a_fight_beside_the_fishwife_is_witnessed_and_the_lamplighter_hears_nothing() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	_d.set_invulnerable(true)
	var fishwife := _d.node("Fishwife") as Npc
	var actions: Array[StringName] = []
	var watch := func() -> void:
		if fishwife.is_acting() and (actions.is_empty() or actions[actions.size() - 1] != fishwife.get_action()):
			actions.append(fishwife.get_action())
	get_tree().physics_frame.connect(watch)
	_ok(await _d.get_seen())
	# The fight comes to the fishwife's corner: the engaged guard and Adrian 60 px from her, in the open.
	var guard: Guard = _d.guards()[0]
	guard.global_position = fishwife.global_position + Vector2(60, 0)
	_d.player().place_at(guard.global_position + Vector2(14, 0), Vector2i.LEFT)
	var seen := func() -> bool: return GameState.has_flag(&"flag_seen_fight_char_slice_fishwife")
	for i: int in 4:
		if seen.call():
			break
		await _d.chain_attack(guard)
	await _d.physics_frames(30)
	get_tree().physics_frame.disconnect(watch)
	print("QA4 H4 quay: fishwife saw the fight %s, actions %s; lamplighter flags fight %s body %s" % [seen.call(),
			actions, GameState.has_flag(&"flag_seen_fight_char_slice_lamplighter"),
			GameState.has_flag(&"flag_seen_body_char_slice_lamplighter")])
	assert_bool(seen.call()).is_true()
	var startled: bool = actions.any(func(a: StringName) -> bool: return String(a).begins_with(String(Npc.STARTLE)))
	assert_bool(startled).override_failure_message("no startle: %s" % [actions]).is_true()
	assert_bool(GameState.has_flag(&"flag_seen_fight_char_slice_lamplighter")).is_false()


func test_h4_bram_sees_the_keepers_fight() -> void:
	_ok(await _d.night_to_warehouse(false))
	assert_bool(GameState.has_flag(&"flag_seen_fight_char_slice_bram")).is_false()
	_d.set_invulnerable(true)
	_ok(await _d.defeat_all())
	await _d.physics_frames(30)
	print("QA4 H4 hold: Bram saw the fight %s" % GameState.has_flag(&"flag_seen_fight_char_slice_bram"))
	assert_bool(GameState.has_flag(&"flag_seen_fight_char_slice_bram")).is_true()


func test_h5_a_feed_plays_its_four_cues_in_order_with_the_animation() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	_ok(await _d.wait_until(func() -> bool:
		return _d.guards().any(func(g: Guard) -> bool: return g.velocity.length() > 1.0), "a walking guard", 8000))
	var walker: Guard = _d.guards().filter(func(g: Guard) -> bool: return g.velocity.length() > 1.0)[0]
	var mark: int = _d.sfx.size()
	_ok(await _d.feed_from_behind(walker))
	await _d.physics_frames(30)
	var cues: Array = []
	var start: int = -1
	for entry: Array in _d.sfx.slice(mark):
		if String(entry[0]).begins_with("sfx_feed"):
			if start < 0:
				start = int(entry[2])
			cues.append([entry[0], (int(entry[2]) - start) / 60.0])
	print("QA4 H5 feed cues [id, s after the seize]: %s (feed %.2f s, release %.2f s)" % [cues,
			_d.feeding().feed_seconds, _d.feeding().release_seconds])
	var ids: Array = cues.map(func(c: Array) -> StringName: return c[0])
	assert_array(ids).is_not_empty()
	assert_str(String(ids[0])).is_equal(String(AudioIds.FEED))
	assert_int(ids.count(AudioIds.FEED_BITE)).is_equal(1)
	assert_int(ids.count(AudioIds.FEED_GULP)).is_greater_equal(1)
	assert_int(ids.count(AudioIds.FEED_RESTORE)).is_equal(1)
	assert_int(ids.find(AudioIds.FEED_BITE)).is_less(ids.find(AudioIds.FEED_GULP))
	assert_int(ids.rfind(AudioIds.FEED_GULP)).is_less(ids.find(AudioIds.FEED_RESTORE))
	var restore_at: float = float(cues[ids.find(AudioIds.FEED_RESTORE)][1])
	assert_float(restore_at).is_between(_d.feeding().feed_seconds - 0.1, _d.feeding().feed_seconds + 0.1)


func test_h6_a_staggered_guard_sways_and_recovers_without_lying_down() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	_d.set_invulnerable(true)
	_ok(await _d.get_seen())
	var target: Guard = _d.guards()[0]
	var mark: int = _d.sfx.size()
	for chain: int in 10:
		if target.get_state() == S.STAGGERED or target.is_defeated():
			break
		await _d.chain_attack(target)
	assert_int(target.get_state()).override_failure_message("never staggered").is_equal(S.STAGGERED)
	var poses: Array[StringName] = []
	var phases: Array[String] = []
	var staggered_frames: int = 0
	while target.get_state() == S.STAGGERED and staggered_frames < 600:
		var pose: StringName = target.get_visuals().get_pose()
		if poses.is_empty() or poses[poses.size() - 1] != pose:
			poses.append(pose)
		var phase := str(target.get_visuals().get_stagger_pose().get("phase", ""))
		if phases.is_empty() or phases[phases.size() - 1] != phase:
			phases.append(phase)
		staggered_frames += 1
		await get_tree().physics_frame
	await _d.physics_frames(6)
	print("QA4 H6 stagger: %d frames, poses %s, phases %s, then state %s pose %s, defeated %s, cues %d" % [
			staggered_frames, poses, phases, S.keys()[target.get_state()], target.get_visuals().get_pose(),
			target.is_defeated(), _d.count(AudioIds.ENEMY_STAGGER, mark)])
	assert_bool(EnemyLook.DEFEATED in poses).override_failure_message("the lying pose in the stagger").is_false()
	assert_array(poses).is_equal([EnemyLook.STAGGERED])
	assert_int(phases.size()).is_greater_equal(2)
	assert_bool(target.is_defeated()).is_false()
	assert_int(target.get_state()).is_not_equal(S.STAGGERED)
	assert_str(String(target.get_visuals().get_pose())).is_not_equal(String(EnemyLook.DEFEATED))
	assert_int(_d.count(AudioIds.ENEMY_STAGGER, mark)).is_equal(1)


func test_h7_the_factor_s_entrance_plays_once_and_never_again_after_a_load() -> void:
	_ok(await _d.night_to_warehouse(false))
	_ok(await _d.free_and_find())
	assert_bool(GameState.has_flag(MET)).is_false()
	var first := await _walk_into_the_office()
	print("QA4 H7 first entry: %s" % [first])
	assert_bool(bool(first["box"])).override_failure_message("no scene on entering: %s" % [first]).is_true()
	assert_float(float(first["seconds"])).is_less(1.5)
	assert_str(String(first["title_line"])).contains("carrying a seven")
	_ok(await _d.converse(["Count your losses"]))
	assert_bool(GameState.has_flag(MET)).is_true()
	assert_bool(_d.player().is_input_enabled()).is_true()
	# Out and in again: no replay.
	_d.player().place_at((_d.node("FactorEntrance") as Node2D).global_position + Vector2(-60, 0), Vector2i.LEFT)
	await _d.physics_frames(30)
	var again := await _walk_into_the_office()
	print("QA4 H7 second entry: %s" % [again])
	assert_bool(bool(again["box"])).override_failure_message("replayed on re-entry").is_false()
	# Save, restart, Continue, back into the office: no replay.
	_ok(await _d.warehouse_to_hatch())
	_ok(await _d.reach(Driver.DOCKS_BENCH, &"SavePoint"))
	await _d.press(KEY_E)
	_ok(await _d.wait_until(_d.save_menu().is_open, "the bench's save menu"))
	_ok(await _d.save_to_slot(2))
	_ok(await _d.close_save_menu())
	var title: TitleScreen = await _s.restart_to_title()
	await _d.frames(2)
	_ok(await _d.continue_game(title))
	await _d.physics_frames(10)
	_ok(await _d.docks_to_hatch())
	var loaded := await _walk_into_the_office()
	print("QA4 H7 after Continue: %s" % [loaded])
	assert_bool(bool(loaded["box"])).override_failure_message("replayed after a load").is_false()


func test_h7_no_entrance_once_the_factor_is_deceived() -> void:
	_ok(await _d.night_to_warehouse(false))
	_ok(await _d.free_and_find())
	# A save from before the scene existed: the Factor deceived, the met flag never set.
	GameState.set_flag(&"flag_slice_factor_deceived")
	assert_bool(GameState.has_flag(MET)).is_false()
	var entry := await _walk_into_the_office()
	print("QA4 H7 deceived: %s, refusal '%s'" % [entry, (_d.node("FactorEntrance") as NpcEntranceTrigger).refusal()])
	assert_bool(bool(entry["box"])).override_failure_message("the entrance fired after the deceit").is_false()


## Review S2 (lead): the ledger planted in Draven's watch box (the frame) before Adrian ever reaches the office: the
## night with the Factor is settled, so walking in starts nothing.
func test_h7_no_entrance_after_the_frame_is_planted() -> void:
	_ok(await _d.night_to_warehouse(false))
	_ok(await _d.free_and_find())
	_ok(await _d.warehouse_to_hatch())
	_ok(await _d.plant_ledger())
	print("QA4 H7 frame: outcome '%s'" % Quests.outcome(Driver.QUEST_SLICE))
	_ok(await _d.docks_to_hatch())
	var entry := await _walk_into_the_office()
	print("QA4 H7 after the frame: %s, refusal '%s'" % [entry,
			(_d.node("FactorEntrance") as NpcEntranceTrigger).refusal()])
	assert_bool(bool(entry["box"])).override_failure_message("the entrance fired after the frame").is_false()


## Review S2 (lead): blackmail settled in the entrance's own talk; going out and in again replays nothing.
func test_h7_blackmail_in_the_entrance_then_no_replay() -> void:
	_ok(await _d.night_to_warehouse(false))
	_ok(await _d.free_and_find())
	var first := await _walk_into_the_office()
	assert_bool(bool(first["box"])).is_true()
	_ok(await _d.converse(["You can't afford me", "Every buyer's name", "Those are my terms"]))
	assert_str(String(Quests.outcome(Driver.QUEST_SLICE))).is_equal("blackmail")
	_d.player().place_at((_d.node("FactorEntrance") as Node2D).global_position + Vector2(-60, 0), Vector2i.LEFT)
	await _d.physics_frames(30)
	var again := await _walk_into_the_office()
	print("QA4 H7 after blackmail: %s" % [again])
	assert_bool(bool(again["box"])).override_failure_message("replayed after the blackmail").is_false()


## Walks Adrian east through the office doorway with the real key; what followed within 2.5 s.
func _walk_into_the_office() -> Dictionary:
	var trigger := _d.node("FactorEntrance") as NpcEntranceTrigger
	_d.player().place_at(trigger.global_position + Vector2(-28, 0), Vector2i.RIGHT)
	await _d.physics_frames(4)
	var start: int = Time.get_ticks_msec()
	var held_input: bool = false
	_d.key(KEY_D, true)
	for i: int in 150:
		await get_tree().physics_frame
		held_input = held_input or not _d.player().is_input_enabled()
		if trigger.is_playing() or _d.box().is_open():
			break
	_d.key(KEY_D, false)
	var opened := await _d.wait_until(_d.box().is_open, "the entrance's conversation", 2500)
	_d.error = ""
	return {"box": opened, "seconds": (Time.get_ticks_msec() - start) / 1000.0, "held_input": held_input,
			"title_line": _d.box().get_text() if opened else "", "playing": trigger.is_playing()}


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()

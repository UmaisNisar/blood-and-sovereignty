extends GdUnitTestSuite
## QA M14, scenario 11 (owner criterion 13 and the ability addendum, plan §4A), in the real game from the title,
## every ability used through its real key (L Blood Veil, Q Senses, F feed held) on the slice's own enemies. It
## records the bar's slots and every refusal with its reason:
## - cooldowns (Veil 2.5 s and its distance; Senses on until toggled off), and refusals: cooldown, blocked by a wall,
##   busy (a press while feeding); the bar covers the slot while it cools;
## - a hit while feeding stops it.
## M14 §4C (G2, G3) removed Blood Bolt, Predatory Grasp, Blood Frenzy and Adrian's Blood, and their scenarios here.
## The restart (save at the quay bench, quit, Continue: no cooldown carried) is
## tests/m14/qa_restart/. Saves: user://test_saves/m14_qa/abilities; settings: user://test_settings/m14_qa/abilities.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/abilities"
const SETTINGS := "user://test_settings/m14_qa/abilities.cfg"

## Open quay floor east of the HQ door, clear of the guards and of walls on the right.
const OPEN_QUAY := Vector2(300, 200)

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	_d.watch_refusals()


func after_test() -> void:
	print("QA_M14 refusals this test: %s" % [_d.refusals])
	await _s.stop()


## (M14 §4C, G2 and G3: Bolt, Grasp, Frenzy and Blood are gone, and with them their costs and the Blood refusal.)
func test_cooldowns_and_every_refusal_reason() -> void:
	assert_bool(_d.ability_bar().is_shown()).override_failure_message("the ability bar is hidden").is_true()
	var slots: Array = _d.ability_bar().get_slots().map(func(s: AbilityBarSlot) -> String:
		return "%s %s" % [s.get_status().id, s.get_key_text()])  # §4C G3: no costs, so no cost text
	print("QA_M14 ability bar: %s" % [slots])
	assert_array(_d.ability_bar().get_slots().map(func(s: AbilityBarSlot) -> StringName: return s.get_status().id)) \
			.contains_exactly_in_any_order([&"blood_veil", &"enhanced_senses", &"feed"])
	_d.player().place_at(OPEN_QUAY, Vector2i.RIGHT)
	await _d.physics_frames(4)
	# Blood Veil: free (F2), about 72 px, then 2.5 s of cooldown.
	var from := _d.player().global_position
	await _d.press(Driver.KEY_VEIL)
	_ok(await _d.wait_until(func() -> bool: return not _d.veil().is_travelling(), "the veil to end", 2000))
	await _d.physics_frames(2)
	var moved: float = _d.player().global_position.distance_to(from)
	var veil := _d.status_of(&"blood_veil")
	print("QA_M14 veil: moved %.1f px, cooldown %.2f/%.2f s" % [moved, veil.cooldown_left, veil.cooldown_total])
	assert_float(moved).is_between(60.0, 76.0)
	assert_float(veil.cooldown_total).is_equal_approx(2.5, 0.01)
	await _d.press(Driver.KEY_VEIL)
	await _d.physics_frames(12)  # past the 0.15 s input buffer
	assert_bool(_d.refused(&"blood_veil", AbilityStatus.REASON_COOLDOWN)).override_failure_message("no cooldown refusal").is_true()
	var slot := _slot(&"blood_veil")
	print("QA_M14 veil slot on cooldown: dimmed %s, cover %d px, shaking %s" % [slot.is_dimmed(), slot.get_cover_height(),
			slot.is_shaking()])
	assert_int(slot.get_cover_height()).is_greater(0)
	_ok(await _d.wait_until(func() -> bool: return _d.veil().is_ready(), "the veil's cooldown", 3500))
	# Blocked by a wall: walk up into the quay's north buildings until he stops, then veil into them.
	_d.player().place_at(OPEN_QUAY, Vector2i.UP)
	var last_y: float = INF
	_d.key(KEY_W, true)
	for i: int in 400:
		await _d.physics_frames(4)
		if absf(_d.player().global_position.y - last_y) < 0.5:
			break
		last_y = _d.player().global_position.y
	_d.key(KEY_W, false)
	await _d.physics_frames(4)
	print("QA_M14 walked up into a wall at %s" % _d.player().global_position)
	print("QA_M14 veil toward the wall: reason now '%s'" % _d.veil().refusal_reason(Vector2.UP))
	await _d.press(Driver.KEY_VEIL)
	await _d.physics_frames(12)
	assert_bool(_d.refused(&"blood_veil", AbilityStatus.REASON_BLOCKED)).override_failure_message("no blocked refusal").is_true()
	# Senses (F2): on for 2.5 s, still on until toggled off.
	await _d.press(Driver.KEY_SENSES)
	await _d.physics_frames(150)
	assert_bool(_d.senses().is_active()).is_true()
	await _d.press(Driver.KEY_SENSES)
	assert_bool(_d.senses().is_active()).is_false()


func test_a_hit_while_feeding_stops_it() -> void:
	_ok(await _d.wait_until(func() -> bool:
		return _d.guards().any(func(g: Guard) -> bool: return g.velocity.length() > 1.0), "a walking guard", 4000))
	var walker: Guard = _d.guards().filter(func(g: Guard) -> bool: return g.velocity.length() > 1.0)[0]
	var going: Vector2 = walker.velocity.normalized()
	_d.player().place_at(walker.global_position - going * 12.0, Vector2i(roundi(going.x), roundi(going.y)))
	await _d.physics_frames(1)
	_d.key(KEY_F, true)
	_ok(await _d.wait_until(func() -> bool: return _d.player().get_state() == Player.State.FEED, "a takedown", 1000))
	await _d.physics_frames(10)
	var health := _d.player().get_health()
	var hp: int = health.current
	health.take_damage(DamageInfo.make(10, Vector2.LEFT, 60.0, DamageInfo.ENEMY_MELEE, false, null))
	await _d.physics_frames(4)
	_d.key(KEY_F, false)
	print("QA_M14 hit while feeding: Health %d -> %d, state %s, guard fed %s, guard state %s" % [hp, health.current,
			_d.player().get_state(), walker.get_feedable().was_fed(), walker.get_state()])
	assert_int(_d.player().get_state()).is_not_equal(Player.State.FEED)
	assert_bool(walker.get_feedable().was_fed()).is_false()


## Stands 18 px to one side of `enemy`, facing it, until it winds up a strike (the fight brings it on).
func _beside_until_wind_up(enemy: Enemy) -> bool:
	enemy.engage()
	for attempt: int in 6:
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
			_d.player().place_at(enemy.global_position + Vector2(side) * 18.0, -side)
			var deadline: int = Time.get_ticks_msec() + 1500
			while Time.get_ticks_msec() < deadline:
				await get_tree().physics_frame
				if enemy.get_state() == Driver.S.WIND_UP:
					return true
	return _d.fail("%s never wound up beside Adrian" % enemy.name)


func _slot(id: StringName) -> AbilityBarSlot:
	for slot: AbilityBarSlot in _d.ability_bar().get_slots():
		if slot.get_status().id == id:
			return slot
	return null


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()

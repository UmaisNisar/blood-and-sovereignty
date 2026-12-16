extends GdUnitTestSuite
## QA M14, scenario 4 (owner criterion 4: stealth and combat understandable), in the real game from the title.
## - The quay guards: every physics frame, each guard's stance, cone colour and glyph; seen in his cone, he goes
##   calm → suspicious → alert and the cone's colour and glyph follow (with the stance's own colours).
## - The hold keepers: the awareness ring fades in as Adrian comes near (calm colour), goes once the keeper is in
##   the fight ("!").
## - The takedown cue: shown (crimson rim target, glint, "[F] Feed" prompt) only right behind an unaware guard in
##   reach; not far behind, not in front, not once he is alert.
## - The hints: the guard, takedown, combat and staggered hints are offered at their moments, show once, and are
##   not offered again in the same save (their flag_hint_… flags).
## Saves: user://test_saves/m14_qa/stealth; settings: user://test_settings/m14_qa/stealth.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/stealth"
const SETTINGS := "user://test_settings/m14_qa/stealth.cfg"
const ST := EnemyStance.Stance

var _s: Session = null
var _d: Driver = null
## Per enemy name: the distinct [stance, colour html, glyph text] seen, in order.
var _seen: Dictionary[String, Array] = {}


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))
	_ok(await _d.read_packet() and await _d.plan_warehouse())
	_d.watch_cards()
	_seen.clear()
	get_tree().physics_frame.connect(_sample)


func after_test() -> void:
	if get_tree().physics_frame.is_connected(_sample):
		get_tree().physics_frame.disconnect(_sample)
	await _s.stop()


func test_a_guard_goes_calm_suspicious_alert_and_his_cone_and_glyph_follow() -> void:
	_ok(await _d.hq_to_docks())
	await _d.physics_frames(10)
	var g: Guard = _d.guards()[0]
	assert_int(g.get_stance()).is_equal(ST.CALM)
	_ok(await _d.get_seen())
	await _d.physics_frames(10)
	var path: Array = _seen.get(String(g.name), [])
	print("QA_M14 %s stance path [stance, cone colour, glyph]: %s" % [g.name, path])
	var stances: Array = path.map(func(e: Array) -> int: return e[0])
	assert_array(stances).contains([ST.CALM, ST.SUSPICIOUS, ST.ALERT])
	assert_int(stances.find(ST.SUSPICIOUS)).is_less(stances.find(ST.ALERT))
	for entry: Array in path:
		assert_str(String(entry[1])).override_failure_message("cone colour for %s" % [entry]) \
				.is_equal(EnemyStance.COLOURS[entry[0]].to_html(false))
	var glyphs: Array = path.map(func(e: Array) -> String: return e[2])
	assert_array(glyphs).contains(["?", "!"])
	# The guard hint was offered on sight, the combat hint on the fight (the director polls every 0.25 s).
	await _d.wait_until(func() -> bool: return _offered().has(&"hint_combat"), "the combat hint", 3000)
	_d.error = ""
	var offered := _offered()
	print("QA_M14 hints offered or shown after the alarm: %s" % [offered])
	assert_array(offered).contains([&"hint_guard_seen", &"hint_combat"])


func test_a_keepers_ring_shows_as_adrian_nears_and_goes_in_the_fight() -> void:
	_ok(await _d.hq_to_docks() and await _d.hanne_tip() and await _d.docks_to_hatch())
	var keeper := _d.node("KeeperWest") as Enemy
	var ring := keeper.get_awareness()
	assert_object(ring).is_not_null()
	# Far: hidden. Just outside its reach (line of sight clear or not): faded in, calm.
	var dir := Vector2.RIGHT
	_d.player().place_at(keeper.global_position + dir * (keeper.aggro_range + 140.0), Vector2i.LEFT)
	await _d.physics_frames(6)
	var far: float = ring.strength
	_d.player().place_at(keeper.global_position + dir * (keeper.aggro_range + 14.0), Vector2i.LEFT)
	await _d.physics_frames(6)
	var near: float = ring.strength
	print("QA_M14 keeper ring: far %.2f, near %.2f, stance %s, colour %s, visible %s, keeper state %s" % [far, near,
			ring.stance, EnemyStance.COLOURS[ring.stance].to_html(false), ring.is_visible_in_tree(), keeper.get_state()])
	assert_float(far).is_equal(0.0)
	assert_float(near).is_greater(0.5)
	assert_int(ring.stance).is_equal(ST.CALM)
	assert_bool(ring.is_visible_in_tree()).is_true()
	# In reach: it notices him; the ring gives way to the "!".
	_d.player().place_at(keeper.global_position + dir * 40.0, Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return keeper.get_stance() == ST.ALERT, "the keeper to notice", 4000))
	await _d.physics_frames(4)
	print("QA_M14 keeper alert: ring strength %.2f, glyph '%s'" % [ring.strength, ring.get_glyph().text])
	assert_float(ring.strength).is_equal(0.0)
	assert_str(ring.get_glyph().text).is_equal("!")


func test_the_takedown_cue_shows_only_right_behind_an_unaware_guard() -> void:
	_ok(await _d.hq_to_docks())
	var cue := _d.takedown_cue()
	var holder: Array[Guard] = []
	_ok(await _d.wait_until(func() -> bool:
		for each: Guard in _d.guards():
			if each.velocity.length() > 1.0:
				holder.append(each)
				return true
		return false, "a walking guard", 4000))
	var g: Guard = holder[0]
	var going: Vector2 = g.velocity.normalized()
	var side := Vector2i(roundi(going.x), roundi(going.y))
	# Right behind, in reach.
	_d.player().place_at(g.global_position - going * 12.0, side)
	await _d.physics_frames(2)
	var behind_target: Enemy = cue.call(&"get_target")
	var prompt := cue.call(&"get_prompt") as Label
	var glint := cue.call(&"get_glint") as Sprite2D
	print("QA_M14 takedown behind %s: target %s, prompt '%s' %s, glint %s, guard alert %s" % [g.name,
			behind_target.name if behind_target else "none", prompt.text, prompt.visible, glint.visible, g.get_alert()])
	assert_object(behind_target).is_same(g)
	assert_bool(prompt.visible and glint.visible).is_true()
	assert_str(prompt.text).contains("Feed")
	assert_str(prompt.text).contains("F")
	# Far behind: no cue.
	_d.player().place_at(g.global_position - going * 60.0, side)
	await _d.physics_frames(2)
	var far_target: Enemy = cue.call(&"get_target")
	assert_object(far_target).override_failure_message("cue 60 px behind").is_null()
	await _d.physics_frames(30)
	# The takedown hint was offered on the opportunity.
	assert_array(_offered()).contains([&"hint_takedown"])
	# Alert: no cue, even right behind.
	_ok(await _d.get_seen())
	var alerted: Guard = _d.guards()[0]
	var away := Vector2.from_angle(alerted.get_sight_cone().global_rotation)
	_d.player().place_at(alerted.global_position - away * 12.0, Vector2i(roundi(away.x), roundi(away.y)))
	await _d.physics_frames(2)
	var alert_target: Enemy = cue.call(&"get_target")
	print("QA_M14 takedown behind an alert guard (%s): target %s" % [alerted.get_alert(),
			alert_target.name if alert_target else "none"])
	assert_object(alert_target).is_null()


func test_the_guard_hints_show_once_per_save() -> void:
	_ok(await _d.hq_to_docks())
	await _d.physics_frames(30)
	assert_array(_offered()).override_failure_message("guard hint offered with no guard on screen") 			.not_contains([&"hint_guard_seen"])
	# Outside the fence at the gate: the guards are on screen, he is out of their cones.
	_d.player().place_at(Driver.GATE_WAIT, Vector2i.UP)
	await _d.physics_frames(30)
	assert_array(_offered()).contains([&"hint_guard_seen"])
	_ok(await _d.wait_until(func() -> bool: return _d.hint_count(&"hint_guard_seen") > 0, "the guard hint", 90000))
	assert_bool(GameState.has_flag(&"flag_hint_guard_seen")).is_true()
	# Home and back: the guards are on screen again; the hint is not offered again.
	_ok(await _d.docks_to_hq() and await _d.hq_to_docks())
	_d.player().place_at(Driver.GATE_WAIT, Vector2i.UP)
	await _d.physics_frames(60)
	print("QA_M14 hints after returning: shown %s, queued %s" % [_d.hint_keys(), _d.queued_hints()])
	assert_int(_d.hint_count(&"hint_guard_seen")).is_equal(1)
	assert_bool(_d.queued_hints().has(&"hint_guard_seen")).is_false()


## Offered: shown already, showing, or waiting on the card.
func _offered() -> Array[StringName]:
	var keys: Array[StringName] = _d.hint_keys()
	keys.append_array(_d.queued_hints())
	if _d.hint_card().get_current_key() != &"":
		keys.append(_d.hint_card().get_current_key())
	return keys


func _sample() -> void:
	if _d == null or _d.main == null or SceneRouter.current_location() == null:
		return
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy == null:
			continue
		var colour := ""
		var glyph := ""
		if enemy is Guard:
			colour = (enemy as Guard).get_sight_cone().get_colour().to_html(false)
			glyph = (enemy as Guard).get_glyph().text
		elif enemy.get_awareness() != null:
			colour = EnemyStance.COLOURS[enemy.get_awareness().stance].to_html(false)
			glyph = enemy.get_awareness().get_glyph().text
		var entry: Array = [enemy.get_stance(), colour, glyph]
		var path: Array = _seen.get(String(enemy.name), [])
		if path.is_empty() or path.back() != entry:
			path.append(entry)
		_seen[String(enemy.name)] = path


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()

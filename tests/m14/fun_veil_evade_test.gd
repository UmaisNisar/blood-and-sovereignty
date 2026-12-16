extends GdUnitTestSuite
## M14 §4G F1 (owner brief §4, Blood Veil: "provide a brief defensive window"): with the real player scene, a live
## enemy strike that reaches Adrian while he is mist is seen to miss: the mist parts (ImpactBurst EVADE at his chest)
## and BloodVeil sends `evaded`, once per strike however many frames it overlaps; the same strike lands normally once
## the veil's grace is over, and a strike while he is not veiled is never an evade. The Hurtbox reports the evade
## (`evaded`) without taking the swing.

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")

var _f: Fixtures


func before_test() -> void:
	_f = Fixtures.new(self)


func after_test() -> void:
	_f.clear()
	for child: Node in get_children():
		if child is ImpactBurst:
			child.free()


func _evades() -> Array[Node]:
	return get_children().filter(func(n: Node) -> bool:
			return n is ImpactBurst and (n as ImpactBurst).kind == ImpactBurst.Kind.EVADE)


func test_a_strike_through_the_mist_parts_it_once_then_lands_after_the_grace() -> void:
	var adrian := _f.player()
	var veil := adrian.get_node(^"BloodVeil") as BloodVeil
	var seen: Array[Vector2] = []
	var parted: Array[int] = []
	veil.evaded.connect(func(at: Vector2) -> void:
		seen.append(at)
		parted.append(_evades().size()))
	await _f.frames(2)
	await _f.tap(&"dash")
	assert_bool(veil.is_shielding()).is_true()
	var hit := _f.enemy_hit(Rect2(90, 70, 100, 40))
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.DASH, 30)
	assert_int(seen.size()).override_failure_message("one evade per strike, not one per frame").is_equal(1)
	assert_array(parted).override_failure_message("the mist parts where the blow went").is_equal([1])
	assert_bool(_evades().is_empty()).override_failure_message("and closes again: nothing lingers").is_true()
	assert_int(adrian.get_health().current).is_equal(100)
	await _f.until(func() -> bool: return adrian.get_health().current < 100, 20)
	assert_int(adrian.get_health().current).override_failure_message("the same strike lands after the grace") \
			.is_equal(85)
	assert_int(seen.size()).is_equal(1)
	hit.deactivate()


func test_a_strike_on_him_unveiled_is_never_an_evade() -> void:
	var adrian := _f.player()
	var veil := adrian.get_node(^"BloodVeil") as BloodVeil
	var seen: Array[Vector2] = []
	veil.evaded.connect(func(at: Vector2) -> void: seen.append(at))
	await _f.frames(2)
	var hit := _f.enemy_hit(Rect2(80, 70, 40, 40))
	await _f.until(func() -> bool: return adrian.get_health().current < 100, 10)
	assert_int(adrian.get_health().current).is_equal(85)
	assert_array(seen).is_empty()
	assert_array(_evades()).is_empty()
	hit.deactivate()


func test_another_invulnerability_is_reported_by_the_hurtbox_but_is_not_the_veils() -> void:
	var adrian := _f.player()
	var veil := adrian.get_node(^"BloodVeil") as BloodVeil
	var hurtbox := adrian.get_node(^"Hurtbox") as Hurtbox
	var reported: Array[DamageInfo] = []
	hurtbox.evaded.connect(func(info: DamageInfo) -> void: reported.append(info))
	var seen: Array[Vector2] = []
	veil.evaded.connect(func(at: Vector2) -> void: seen.append(at))
	adrian.get_health().set_invulnerable(&"respawn", true)
	await _f.frames(2)
	var hit := _f.enemy_hit(Rect2(80, 70, 40, 40))
	await _f.frames(6)
	assert_int(reported.size()).is_equal(1)
	assert_int(reported[0].amount).is_equal(15)
	assert_array(seen).override_failure_message("not the veil's window").is_empty()
	assert_int(adrian.get_health().current).is_equal(100)
	hit.deactivate()
	adrian.get_health().set_invulnerable(&"respawn", false)

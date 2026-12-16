extends GdUnitTestSuite
## Health (M8 plan D2, §4): full on entering the tree; take_damage() takes no more than is left and sends
## `changed`, `damaged` and (once, at 0) `died`; nothing is taken while dead, invulnerable (per reason) or
## for an amount that isn't above 0; heal() clamps and never revives; restore_full() does, and keeps the
## invulnerability; a new maximum clamps the current value.

var _health: Health
## Every signal, in order: ["changed", current, maximum], ["damaged", amount, taken], ["died", amount].
var _seen: Array[Array] = []


func before_test() -> void:
	_seen.clear()
	_health = auto_free(Health.new()) as Health
	_health.maximum = 50
	add_child(_health)
	_health.changed.connect(func(current: int, maximum: int) -> void: _seen.append(["changed", current, maximum]))
	_health.damaged.connect(func(info: DamageInfo, taken: int) -> void: _seen.append(["damaged", info.amount, taken]))
	_health.died.connect(func(info: DamageInfo) -> void: _seen.append(["died", info.amount]))


static func _hit(amount: int) -> DamageInfo:
	return DamageInfo.make(amount, Vector2.RIGHT, 100.0, DamageInfo.MELEE)


func test_it_starts_full() -> void:
	assert_int(_health.current).is_equal(50)
	assert_bool(_health.is_dead()).is_false()
	assert_bool(_health.is_invulnerable()).is_false()


func test_damage_takes_what_is_left_and_dies_once() -> void:
	assert_int(_health.take_damage(_hit(20))).is_equal(20)
	assert_int(_health.take_damage(_hit(45))).is_equal(30)
	assert_int(_health.take_damage(_hit(10))).is_equal(0)

	assert_int(_health.current).is_equal(0)
	assert_bool(_health.is_dead()).is_true()
	assert_array(_seen).is_equal([["changed", 30, 50], ["damaged", 20, 20], ["changed", 0, 50],
			["damaged", 45, 30], ["died", 45]])


func test_nothing_is_taken_for_no_hit_or_an_amount_not_above_0() -> void:
	assert_int(_health.take_damage(null)).is_equal(0)
	assert_int(_health.take_damage(_hit(0))).is_equal(0)
	assert_int(_health.take_damage(_hit(-5))).is_equal(0)

	assert_int(_health.current).is_equal(50)
	assert_array(_seen).is_empty()


func test_invulnerability_is_held_per_reason() -> void:
	_health.set_invulnerable(&"dash", true)
	_health.set_invulnerable(&"blocked", true)
	_health.set_invulnerable(&"dash", true)
	assert_array(_health.invulnerable_reasons()).contains_exactly_in_any_order([&"dash", &"blocked"])
	assert_int(_health.take_damage(_hit(10))).is_equal(0)

	_health.set_invulnerable(&"dash", false)
	assert_bool(_health.is_invulnerable()).is_true()
	assert_int(_health.take_damage(_hit(10))).is_equal(0)

	_health.set_invulnerable(&"blocked", false)
	_health.set_invulnerable(&"never_held", false)
	assert_bool(_health.is_invulnerable()).is_false()
	assert_int(_health.take_damage(_hit(10))).is_equal(10)
	assert_array(_seen).is_equal([["changed", 40, 50], ["damaged", 10, 10]])


func test_heal_clamps_and_never_revives() -> void:
	_health.take_damage(_hit(30))
	_seen.clear()

	assert_int(_health.heal(25)).is_equal(25)
	assert_int(_health.heal(25)).is_equal(5)
	assert_int(_health.heal(25)).is_equal(0)
	assert_int(_health.heal(0)).is_equal(0)
	assert_int(_health.heal(-3)).is_equal(0)
	assert_array(_seen).is_equal([["changed", 45, 50], ["changed", 50, 50]])

	_health.take_damage(_hit(50))
	_seen.clear()
	assert_int(_health.heal(10)).is_equal(0)
	assert_bool(_health.is_dead()).is_true()
	assert_array(_seen).is_empty()


func test_restore_full_revives_and_keeps_invulnerability() -> void:
	_health.take_damage(_hit(50))
	_health.set_invulnerable(&"respawn", true)
	_seen.clear()

	_health.restore_full()
	_health.restore_full()

	assert_int(_health.current).is_equal(50)
	assert_bool(_health.is_dead()).is_false()
	assert_bool(_health.is_invulnerable()).is_true()
	assert_array(_seen).is_equal([["changed", 50, 50]])
	# Dying again after a revive sends died again.
	_health.set_invulnerable(&"respawn", false)
	_health.take_damage(_hit(60))
	assert_array(_seen.back()).is_equal(["died", 60])


func test_a_new_maximum_clamps_the_current_value() -> void:
	_health.maximum = 30
	assert_int(_health.current).is_equal(30)
	_health.maximum = 80
	assert_int(_health.current).is_equal(30)
	_health.maximum = 0
	assert_int(_health.maximum).is_equal(1)
	assert_int(_health.current).is_equal(1)
	assert_array(_seen).is_equal([["changed", 30, 30], ["changed", 30, 80], ["changed", 1, 1]])

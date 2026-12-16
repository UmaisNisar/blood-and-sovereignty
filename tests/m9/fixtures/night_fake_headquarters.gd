extends "res://systems/headquarters/headquarters.gd"
## A stand-in for the Headquarters autoload in tests/m9/night_* and dawn_*, so NightCycle's dawn can be tested
## without agent C1's implementation. Its members are prefixed `fake_` so they can't clash with C1's. The
## three resources clamp to 0 … their maximum and return the change actually made; the intel bonus is
## whatever the test sets. Every change call is recorded.

var fake_money: int = START_MONEY
var fake_blood_reserve: int = START_BLOOD_RESERVE
var fake_notoriety: int = START_NOTORIETY
var fake_intel: int = 0
## Every change call, as [method, delta asked].
var fake_calls: Array[Array] = []


func get_money() -> int:
	return fake_money


func get_blood_reserve() -> int:
	return fake_blood_reserve


func get_notoriety() -> int:
	return fake_notoriety


func change_money(delta: int) -> int:
	fake_calls.append([&"change_money", delta])
	var before := fake_money
	fake_money = clampi(fake_money + delta, 0, MAX_MONEY)
	return fake_money - before


func change_blood_reserve(delta: int) -> int:
	fake_calls.append([&"change_blood_reserve", delta])
	var before := fake_blood_reserve
	fake_blood_reserve = clampi(fake_blood_reserve + delta, 0, MAX_BLOOD_RESERVE)
	return fake_blood_reserve - before


func change_notoriety(delta: int) -> int:
	fake_calls.append([&"change_notoriety", delta])
	var before := fake_notoriety
	fake_notoriety = clampi(fake_notoriety + delta, 0, MAX_NOTORIETY)
	return fake_notoriety - before


func intel_bonus() -> int:
	return fake_intel

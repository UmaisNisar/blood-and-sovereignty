extends GdUnitTestSuite
## M14 QA (S2, F5's NightCycle): when dawn begins the next dusk, last night's plan is already cleared. The guidance
## tracker hears `phase_changed` and read the stale plan as tonight's ("Tonight: The Sable warehouse…" on night 2).

const World := preload("res://tests/m14/fixtures/fun_city_world.gd")

var _w: World = null
var _seen: Array[String] = []


func before_test() -> void:
	_w = World.new()
	_w.install()
	_seen.clear()


func after_test() -> void:
	if NightCycle.phase_changed.is_connected(_on_phase):
		NightCycle.phase_changed.disconnect(_on_phase)
	_w.restore()


func test_the_plan_is_cleared_before_dusk_begins() -> void:
	_w.apply([&"csq_slice_intel_read", &"csq_slice_briefed"])
	assert_int(NightCycle.plan(&"op_slice_warehouse")).is_equal(OK)
	NightCycle.begin_night()
	NightCycle.phase_changed.connect(_on_phase)
	NightCycle.run_dawn(false)
	assert_array(_seen).is_equal(["dawn:op_slice_warehouse", "dusk:"])


func _on_phase(phase: StringName) -> void:
	_seen.append("%s:%s" % [phase, NightCycle.planned_operation()])

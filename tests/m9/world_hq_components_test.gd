extends GdUnitTestSuite
## The HQ's four world components (M9 plan D4, D5, D10, D16) with stubbed NightCycle and Headquarters, then
## with the real autoloads, then with them absent (each reports once and stays disabled or hidden).
## - OperationsBoardStation: "Plan" at dusk, "Look" otherwise; using it sends operations_board_requested.
## - FacilitySlot: "Build" at dusk while not built, sending facility_slot_used; otherwise an inspect line (the
##   description once built, the wait-for-dusk line before).
## - FacilityVisual: shown, and solid, only while its facility is built; follows Headquarters.changed.
## - HqBed: "Sleep", usable only at night; using it calls end_night().

const MAP_ROOM := &"facility_map_room"


class StubNightCycle extends "res://systems/operations/night_cycle.gd":
	var phase: StringName = NightPhase.DUSK
	var ended: int = 0

	func get_phase() -> StringName:
		return phase

	func set_phase(value: StringName) -> void:
		phase = value
		phase_changed.emit(value)

	func end_night() -> bool:
		ended += 1
		return true


class StubHeadquarters extends "res://systems/headquarters/headquarters.gd":
	var built: Array[StringName] = []

	func has_facility(id: StringName) -> bool:
		return id in built

	func find_facility(id: StringName) -> FacilityData:
		return (load(FacilityRegistry.PATH) as FacilityRegistry).find(id)

	func build(id: StringName) -> void:
		built.append(id)
		changed.emit()


var _night: StubNightCycle
var _hq: StubHeadquarters
var _boards: int = 0
var _slots: Array[StringName] = []
var _inspects: Array[PackedStringArray] = []
## Autoload nodes renamed by a test, restored in after_test: [node, original name].
var _hidden: Array[Array] = []


func before_test() -> void:
	_night = StubNightCycle.new()
	_hq = StubHeadquarters.new()
	_boards = 0
	_slots = []
	_inspects = []
	EventBus.operations_board_requested.connect(_on_board)
	EventBus.facility_slot_used.connect(_on_slot)
	EventBus.inspect_requested.connect(_on_inspect)


func after_test() -> void:
	EventBus.operations_board_requested.disconnect(_on_board)
	EventBus.facility_slot_used.disconnect(_on_slot)
	EventBus.inspect_requested.disconnect(_on_inspect)
	for entry: Array in _hidden:
		(entry[0] as Node).name = entry[1]
	_hidden = []
	_night.free()
	_hq.free()


func test_the_board_plans_at_dusk_and_is_looked_at_otherwise() -> void:
	var board := _add(OperationsBoardStation.new()) as OperationsBoardStation
	assert_str(board.verb).is_equal("Plan")
	_night.set_phase(NightPhase.NIGHT)
	assert_str(board.verb).is_equal("Look")
	board.interact(auto_free(Node2D.new()))
	_night.set_phase(NightPhase.DUSK)
	assert_str(board.verb).is_equal("Plan")
	board.interact(auto_free(Node2D.new()))
	assert_int(_boards).is_equal(2)
	assert_array(_inspects).is_empty()


func test_the_slot_builds_at_dusk_until_built_then_shows_the_description() -> void:
	var slot := _add(_slot()) as FacilitySlot
	assert_str(slot.verb).is_equal("Build")
	slot.interact(auto_free(Node2D.new()))
	assert_array(_slots).is_equal([MAP_ROOM])
	_hq.build(MAP_ROOM)
	assert_str(slot.verb).is_equal("Inspect")
	slot.interact(auto_free(Node2D.new()))
	assert_array(_slots).is_equal([MAP_ROOM])
	var description: String = (load(FacilityRegistry.PATH) as FacilityRegistry).find(MAP_ROOM).description
	assert_array(_inspects).is_equal([PackedStringArray([description])])


func test_the_slot_says_building_waits_for_dusk_at_night() -> void:
	_night.phase = NightPhase.NIGHT
	var slot := _add(_slot()) as FacilitySlot
	assert_str(slot.verb).is_equal("Inspect")
	slot.interact(auto_free(Node2D.new()))
	_night.set_phase(NightPhase.DAWN)
	slot.interact(auto_free(Node2D.new()))
	assert_array(_slots).is_empty()
	assert_array(_inspects).is_equal([PackedStringArray([FacilitySlot.WAIT_LINE]),
			PackedStringArray([FacilitySlot.WAIT_LINE])])
	_night.set_phase(NightPhase.DUSK)
	assert_str(slot.verb).is_equal("Build")


func test_the_visual_shows_and_blocks_only_once_built() -> void:
	var visual := FacilityVisual.new()
	visual.facility_id = MAP_ROOM
	visual.headquarters = _hq
	_add(visual)
	var shape := visual.get_node(^"Body").get_child(0) as CollisionShape2D
	await get_tree().process_frame
	assert_bool(visual.visible).is_false()
	assert_bool(shape.disabled).is_true()
	_hq.build(MAP_ROOM)
	await get_tree().process_frame
	assert_bool(visual.visible).is_true()
	assert_bool(shape.disabled).is_false()
	assert_int(shape.get_parent().get(&"collision_layer")).is_equal(1)


func test_the_bed_is_for_sleeping_at_night_only() -> void:
	_night.phase = NightPhase.DUSK
	var bed := _add(HqBed.new()) as HqBed
	assert_str(bed.verb).is_equal("Sleep")
	assert_bool(bed.can_interact()).is_false()
	bed.interact(auto_free(Node2D.new()))
	_night.phase = NightPhase.DAWN
	assert_bool(bed.can_interact()).is_false()
	_night.phase = NightPhase.NIGHT
	assert_bool(bed.can_interact()).is_true()
	bed.interact(auto_free(Node2D.new()))
	assert_int(_night.ended).is_equal(1)


func test_with_the_real_autoloads_each_finds_them_and_follows_the_phase() -> void:
	var board := _add(OperationsBoardStation.new(), false) as OperationsBoardStation
	var slot := FacilitySlot.new()
	slot.facility_id = MAP_ROOM
	_add(slot, false)
	var bed := _add(HqBed.new(), false) as HqBed
	var dusk: bool = NightCycle.get_phase() == NightPhase.DUSK
	assert_bool(board.enabled and slot.enabled and bed.enabled).is_true()
	assert_object(board.night_cycle).is_same(NightCycle)
	assert_object(slot.headquarters).is_same(Headquarters)
	assert_str(board.verb).is_equal("Plan" if dusk else "Look")
	assert_str(slot.verb).is_equal("Build" if dusk and not Headquarters.has_facility(MAP_ROOM) else "Inspect")
	assert_bool(bed.can_interact()).is_equal(NightCycle.get_phase() == NightPhase.NIGHT)


func test_without_the_autoloads_each_reports_once_and_stays_disabled() -> void:
	_hide(&"NightCycle")
	_hide(&"Headquarters")
	await assert_error(func() -> void: _add(OperationsBoardStation.new(), false)) \
			.is_push_warning("OperationsBoardStation 'OperationsBoardStation': there is no NightCycle; disabled.")
	await assert_error(func() -> void: _add(HqBed.new(), false)) \
			.is_push_warning("HqBed 'HqBed': there is no NightCycle; disabled.")
	var slot := FacilitySlot.new()
	slot.facility_id = MAP_ROOM
	await assert_error(func() -> void: _add(slot, false)) \
			.is_push_warning("FacilitySlot 'FacilitySlot': no NightCycle or Headquarters; disabled.")
	var visual := FacilityVisual.new()
	visual.facility_id = MAP_ROOM
	await assert_error(func() -> void: _add(visual, false)) \
			.is_push_warning("FacilityVisual 'FacilityVisual': there is no Headquarters; hidden.")
	for node: Node in get_children():
		if node is Interactable:
			assert_bool((node as Interactable).enabled).override_failure_message(node.name).is_false()
			assert_bool((node as Interactable).can_interact()).override_failure_message(node.name).is_false()
			(node as Interactable).interact(auto_free(Node2D.new()))
	assert_bool(visual.visible).is_false()
	assert_int(_boards).is_equal(0)
	assert_array(_slots).is_empty()
	assert_array(_inspects).is_empty()


# --- Helpers --------------------------------------------------------------------------------------------

func _slot() -> FacilitySlot:
	var slot := FacilitySlot.new()
	slot.facility_id = MAP_ROOM
	return slot


## Adds `node` under this suite (freed after the test), with the stubs unless `stubbed` is false.
func _add(node: Node, stubbed: bool = true) -> Node:
	node.name = (node.get_script() as Script).get_global_name()
	if stubbed:
		if &"night_cycle" in node:
			node.set(&"night_cycle", _night)
		if &"headquarters" in node:
			node.set(&"headquarters", _hq)
	add_child(auto_free(node))
	return node


func _hide(autoload: StringName) -> void:
	var node := get_tree().root.get_node(NodePath(String(autoload)))
	_hidden.append([node, node.name])
	node.name = String(autoload) + "_HiddenByTest"


func _on_board() -> void:
	_boards += 1


func _on_slot(facility_id: StringName) -> void:
	_slots.append(facility_id)


func _on_inspect(lines: PackedStringArray) -> void:
	_inspects.append(lines)

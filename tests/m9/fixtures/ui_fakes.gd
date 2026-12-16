extends RefCounted
## Stand-ins for the M9 UI tests (agent C4): a NightCycle and a Headquarters with the contract's methods and
## signals (systems/operations/night_cycle.gd, systems/headquarters/headquarters.gd), holding plain values the
## test sets, plus demo operations and a facility made in code. No autoload is touched.

## A full night: the real NightCycle's (M13 retuned it), so the fakes and the screens agree.
const NIGHT_SECONDS := preload("res://systems/operations/night_cycle.gd").NIGHT_SECONDS


class FakeNightCycle:
	extends Node
	signal phase_changed(phase: StringName)
	signal clock_changed(seconds_left: int, total: int, running: bool)
	signal first_light
	signal plan_changed
	signal dawn_reported(report: DawnReport)

	var phase: StringName = NightPhase.DUSK
	var running: bool = false
	var seconds_left: int = NIGHT_SECONDS
	var lit: bool = false
	var offered: Array[OperationData] = []
	var operation_registry: OperationRegistry = OperationRegistry.new()
	var expectations: Dictionary[StringName, StringName] = {}
	var planned: StringName = &""
	var assigned: StringName = &""
	var calls: PackedStringArray = []

	func get_phase() -> StringName:
		return phase

	func is_clock_running() -> bool:
		return running

	func get_seconds_left() -> int:
		return seconds_left

	func is_first_light() -> bool:
		return lit

	func available_operations() -> Array[OperationData]:
		return offered.duplicate()

	func plan(id: StringName) -> Error:
		calls.append("plan %s" % id)
		var found: OperationData = null
		for operation: OperationData in offered:
			if operation.id == id:
				found = operation
		if phase != NightPhase.DUSK or found == null:
			return ERR_UNAVAILABLE
		if found.is_playable():
			planned = id
		else:
			assigned = id
		plan_changed.emit()
		return OK

	func clear_plan(playable: bool) -> void:
		calls.append("clear %s" % playable)
		if playable:
			planned = &""
		else:
			assigned = &""
		plan_changed.emit()

	func planned_operation() -> StringName:
		return planned

	func planned_assignment() -> StringName:
		return assigned

	func expectation(id: StringName) -> StringName:
		return expectations.get(id, OperationResult.FAILURE)

	func debug_set_seconds_left(seconds: int) -> void:
		calls.append("seconds %d" % seconds)
		seconds_left = seconds

	func debug_force_dawn() -> void:
		calls.append("force dawn")

	## Moves to night with the clock running, as begin_night() would.
	func start_night() -> void:
		phase = NightPhase.NIGHT
		running = true
		seconds_left = NIGHT_SECONDS
		phase_changed.emit(phase)
		clock_changed.emit(seconds_left, NIGHT_SECONDS, true)

	func tick(seconds: int) -> void:
		seconds_left = seconds
		clock_changed.emit(seconds_left, NIGHT_SECONDS, running)


class FakeHeadquarters:
	extends Node
	signal changed

	var money: int = 30
	var blood_reserve: int = 20
	var notoriety: int = 0
	var facilities: Array[StringName] = []
	var registry: FacilityRegistry = FacilityRegistry.new()
	var calls: PackedStringArray = []

	func get_money() -> int:
		return money

	func get_blood_reserve() -> int:
		return blood_reserve

	func get_notoriety() -> int:
		return notoriety

	func can_afford(amount: int) -> bool:
		return money >= amount

	func has_facility(id: StringName) -> bool:
		return id in facilities

	func find_facility(id: StringName) -> FacilityData:
		return registry.find(id)

	func build_facility(id: StringName) -> Error:
		calls.append("build %s" % id)
		var facility := registry.find(id)
		if facility == null:
			return ERR_DOES_NOT_EXIST
		if has_facility(id):
			return ERR_ALREADY_EXISTS
		if money < facility.cost:
			return ERR_UNAVAILABLE
		money -= facility.cost
		facilities.append(id)
		changed.emit()
		return OK

	func set_money(value: int) -> void:
		money = clampi(value, 0, 99999)
		changed.emit()

	func set_blood_reserve(value: int) -> void:
		blood_reserve = clampi(value, 0, 100)
		changed.emit()

	func set_notoriety(value: int) -> void:
		notoriety = clampi(value, 0, 100)
		changed.emit()

	func debug_set_facility(id: StringName, built: bool) -> void:
		facilities.erase(id)
		if built:
			facilities.append(id)
		changed.emit()


static func operation(id: StringName, title: String, template: OperationData.Template,
		location_id: StringName = &"", briefing: String = "A short briefing.") -> OperationData:
	var made := OperationData.new()
	made.id = id
	made.title = title
	made.template = template
	made.location_id = location_id
	made.briefing = briefing
	return made


## Two playable operations and three assignments, the M9 demo's shape (plan D15).
static func demo_operations() -> Array[OperationData]:
	return [
		operation(&"op_t_seal", "The broken seal", OperationData.Template.INVESTIGATION, &"loc_t_street",
				"Find out who broke the seal on the letter."),
		operation(&"op_t_guard", "A quiet guard", OperationData.Template.INFILTRATION, &"loc_t_corridor",
				"Get past the guard in the corridor, or deal with him."),
		operation(&"op_t_rumour", "Spread a rumour", OperationData.Template.ASSIGNMENT),
		operation(&"op_t_ledger", "Copy a ledger", OperationData.Template.ASSIGNMENT),
		operation(&"op_t_vault", "Watch the vault", OperationData.Template.ASSIGNMENT),
	]


static func locations() -> LocationRegistry:
	var registry := LocationRegistry.new()
	registry.names = {&"loc_t_street": "The street", &"loc_t_corridor": "The corridor"}
	return registry


static func map_room() -> FacilityData:
	var made := FacilityData.new()
	made.id = &"facility_map_room"
	made.display_name = "Map room"
	made.description = "A table of maps and notes. Your contacts plan better."
	made.cost = 40
	made.intel_bonus = 1
	return made

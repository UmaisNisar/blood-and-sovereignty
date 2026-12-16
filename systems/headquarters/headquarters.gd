extends Node
## The HQ's faction resources and facilities (GDD §11, §11.1; M9 plan D9, D10): the autoload `Headquarters`.
## Money, the HQ's Blood reserve and notoriety, and the facilities built. Saved as the `headquarters`
## section (version 4). Not Adrian's Blood (M8's `Vitals`, removed in M14 §4C: he has no Blood meter now): the
## reserve never refills him in M9 (plan D1).
##
## Notoriety is internal: release UI never shows it as a number (GDD §1A.5). Money and the Blood reserve are
## resources and are shown as numbers. Changes come from operation outcomes at dawn (NightCycle), building a
## facility, the save loader, the debug menu and tests, never from dialogue or a consequence bundle (Q-53).
## No class_name: an autoload's script must not declare its autoload name.
##
## The facility registry is content, not state: reset() keeps it. With no registry file (or one that isn't
## a FacilityRegistry) the problem is reported once and every facility is unknown; nothing crashes.
##
## CONTRACT (lead, M9 plan §4). Owned by agent C1, who implements every body below.

## Anything here changed (money, reserve, notoriety, facilities). Sent once per call that changed something.
signal changed

## A new game's values. The 3 → 4 migration writes these as literals (plan D13).
const START_MONEY := 30
const START_BLOOD_RESERVE := 20
const START_NOTORIETY := 0
const MAX_MONEY := 99999
const MAX_BLOOD_RESERVE := 100
const MAX_NOTORIETY := 100

const KEY_MONEY := "money"
const KEY_BLOOD_RESERVE := "blood_reserve"
const KEY_NOTORIETY := "notoriety"
const KEY_FACILITIES := "facilities"

## Injected by tests; loaded from FacilityRegistry.PATH on first use otherwise. Content: reset() keeps it.
var facility_registry: FacilityRegistry = null
## M14 §4G (F5): the safehouses' content (CityContent.safehouses). Injected by tests; loaded from CityContent.PATH on
## first use otherwise. `world_view` (a `func() -> WorldView`) stands in for GameState.world_view in tests.
var city: CityContent = null
var world_view: Callable = Callable()
var _city_checked: bool = false

## Where facility_registry is loaded from when nothing was injected. Tests point it at a missing file.
var _registry_path: String = FacilityRegistry.PATH:
	set(value):
		_registry_path = value
		_reported_missing = false
var _reported_missing: bool = false
var _money: int = START_MONEY
var _blood_reserve: int = START_BLOOD_RESERVE
var _notoriety: int = START_NOTORIETY
## The built facilities' ids, kept sorted and without repeats.
var _facilities: Array[StringName] = []


func get_money() -> int:
	return _money


func get_blood_reserve() -> int:
	return _blood_reserve


func get_notoriety() -> int:
	return _notoriety


func can_afford(amount: int) -> bool:
	return amount <= _money


## Adds `delta` (negative spends), clamped to 0 … MAX_MONEY. Returns the change actually made.
func change_money(delta: int) -> int:
	var made := _clamped_delta(_money, delta, MAX_MONEY)
	_set_all(_money + made, _blood_reserve, _notoriety, _facilities)
	return made


## Adds `delta`, clamped to 0 … MAX_BLOOD_RESERVE. Returns the change actually made.
func change_blood_reserve(delta: int) -> int:
	var made := _clamped_delta(_blood_reserve, delta, MAX_BLOOD_RESERVE)
	_set_all(_money, _blood_reserve + made, _notoriety, _facilities)
	return made


## Adds `delta`, clamped to 0 … MAX_NOTORIETY. Returns the change actually made.
func change_notoriety(delta: int) -> int:
	var made := _clamped_delta(_notoriety, delta, MAX_NOTORIETY)
	_set_all(_money, _blood_reserve, _notoriety + made, _facilities)
	return made


func has_facility(id: StringName) -> bool:
	return _facilities.has(id)


## The built facilities' ids, sorted.
func built_facilities() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(_facilities)
	return ids


## Builds `id` if it is in the registry, not built yet and affordable: spends its cost. OK, or
## ERR_DOES_NOT_EXIST (unknown), ERR_ALREADY_EXISTS (built), ERR_UNAVAILABLE (can't afford). The caller
## checks the phase (facilities are built at dusk, plan D10).
func build_facility(id: StringName) -> Error:
	var facility := find_facility(id)
	if facility == null:
		return ERR_DOES_NOT_EXIST
	if has_facility(id):
		return ERR_ALREADY_EXISTS
	# A cost below 0 is authoring damage (FacilityData: above 0); it never pays the player.
	var cost := maxi(facility.cost, 0)
	if not can_afford(cost):
		return ERR_UNAVAILABLE
	_set_all(_money - cost, _blood_reserve, _notoriety, _with_facility(id, true))
	return OK


## The sum of the built facilities' `intel_bonus` (OperationResolver's intel input).
func intel_bonus() -> int:
	var total := 0
	for id: StringName in _facilities:
		var facility := find_facility(id)
		if facility != null:
			total += facility.intel_bonus
	return total


## M14 §4G contract (F5 implements; the map reads it): the map places (MapPlaceData ids) Adrian holds as safehouses,
## in content order: each CityContent safehouse whose story conditions hold now (a contact's arrangement, so it holds
## from the moment it is made, not from a dawn). Derived, never saved: a save from before M14 §4G simply has none.
func safehouses() -> Array[StringName]:
	var held: Array[StringName] = []
	for safehouse: SafehouseData in _held_safehouses():
		held.append(safehouse.place)
	return held


func is_safehouse(place: StringName) -> bool:
	return place in safehouses()


## M14 §4G (F5): the districts with a safehouse Adrian holds (an informant there is sheltered instead of exposed).
func safehouse_districts() -> Array[StringName]:
	var districts: Array[StringName] = []
	for safehouse: SafehouseData in _held_safehouses():
		if not safehouse.district.is_empty() and not districts.has(safehouse.district):
			districts.append(safehouse.district)
	return districts


## M14 §4G (F5): what a held safehouse gives, in a line (the map's info panel), or empty.
func safehouse_note(place: StringName) -> String:
	for safehouse: SafehouseData in _held_safehouses():
		if safehouse.place == place:
			return safehouse.note
	return ""


func _held_safehouses() -> Array[SafehouseData]:
	var held: Array[SafehouseData] = []
	var content := _city()
	if content == null or content.safehouses.is_empty():
		return held
	var view: WorldView = world_view.call() as WorldView if world_view.is_valid() else GameState.world_view()
	for safehouse: SafehouseData in content.safehouses:
		if safehouse != null and not safehouse.place.is_empty() \
				and ConditionEvaluator.all_met(safehouse.conditions, view):
			held.append(safehouse)
	return held


func _city() -> CityContent:
	if city == null and not _city_checked:
		_city_checked = true
		city = CityContent.load_default()
	return city


## The registry entry for `id`, or null.
func find_facility(id: StringName) -> FacilityData:
	var registry := _get_registry()
	return registry.find(id) if registry != null else null


## For the debug menu and tests, never content: set a value directly (clamped), or add or remove a facility
## without paying.
func set_money(value: int) -> void:
	_set_all(clampi(value, 0, MAX_MONEY), _blood_reserve, _notoriety, _facilities)


func set_blood_reserve(value: int) -> void:
	_set_all(_money, clampi(value, 0, MAX_BLOOD_RESERVE), _notoriety, _facilities)


func set_notoriety(value: int) -> void:
	_set_all(_money, _blood_reserve, clampi(value, 0, MAX_NOTORIETY), _facilities)


## Only a facility in the registry can be added: an unknown one would make every later save unloadable.
func debug_set_facility(id: StringName, built: bool) -> void:
	if built and find_facility(id) == null:
		push_error("Headquarters.debug_set_facility(%s): not in the facility registry; nothing changed." % id)
		return
	_set_all(_money, _blood_reserve, _notoriety, _with_facility(id, built))


## Back to a new game's values. GameState.reset() calls it.
func reset() -> void:
	var none: Array[StringName] = []
	_set_all(START_MONEY, START_BLOOD_RESERVE, START_NOTORIETY, none)


## TDD §6.3. The `headquarters` section: {money, blood_reserve, notoriety, facilities: sorted ids}.
func to_save_data() -> Dictionary:
	var facilities: Array = []
	for id: StringName in _facilities:
		facilities.append(String(id))
	return {
		KEY_MONEY: _money,
		KEY_BLOOD_RESERVE: _blood_reserve,
		KEY_NOTORIETY: _notoriety,
		KEY_FACILITIES: facilities,
	}


## "" when `data` is a valid section, or why not. Changes nothing. Strict, like Vitals': unknown keys, a
## missing key, a value that is not a whole number in range, or an unknown or repeated facility is refused.
func validate_save_data(data: Dictionary) -> String:
	var limits: Dictionary[String, int] = {
		KEY_MONEY: MAX_MONEY,
		KEY_BLOOD_RESERVE: MAX_BLOOD_RESERVE,
		KEY_NOTORIETY: MAX_NOTORIETY,
	}
	for key: Variant in data:
		if not (key is String and (limits.has(key) or key == KEY_FACILITIES)):
			return "unknown key '%s'" % str(key)
	for key: String in limits:
		if not data.has(key):
			return "no %s" % key
		if not SaveEnvelope.is_whole_number(data[key], 0, limits[key]):
			return "%s is not a whole number from 0 to %d" % [key, limits[key]]
	if not data.has(KEY_FACILITIES):
		return "no facilities"
	if not data[KEY_FACILITIES] is Array:
		return "facilities is not a list"
	var seen: Array[StringName] = []
	for entry: Variant in data[KEY_FACILITIES]:
		if not entry is String or find_facility(StringName(entry)) == null:
			return "facilities holds %s, which is not a known facility" % JSON.stringify(entry)
		if seen.has(StringName(entry)):
			return "facilities holds '%s' more than once" % entry
		seen.append(StringName(entry))
	return ""


## Resets, then loads `data`. A section validate_save_data() refuses is reported and changes nothing.
## Every value is replaced at once, so `changed` is sent once (or not at all when nothing differs).
func load_save_data(data: Dictionary) -> void:
	var problem := validate_save_data(data)
	if not problem.is_empty():
		push_error("Headquarters.load_save_data(): %s; nothing changed." % problem)
		return
	var facilities: Array[StringName] = []
	for entry: Variant in data[KEY_FACILITIES]:
		facilities.append(StringName(entry))
	_set_all(int(data[KEY_MONEY]), int(data[KEY_BLOOD_RESERVE]), int(data[KEY_NOTORIETY]), facilities)


func _get_registry() -> FacilityRegistry:
	if facility_registry != null:
		return facility_registry
	if ResourceLoader.exists(_registry_path):
		facility_registry = load(_registry_path) as FacilityRegistry
		if facility_registry != null:
			return facility_registry
		_report_missing("Headquarters: '%s' is not a FacilityRegistry; no facility is known." % _registry_path)
	else:
		_report_missing("Headquarters: no facility registry at '%s'; no facility is known." % _registry_path)
	return null


func _report_missing(message: String) -> void:
	if not _reported_missing:
		_reported_missing = true
		push_error(message)


## The part of `delta` that keeps `current` within 0 … `maximum`, without overflow whatever `delta` is.
static func _clamped_delta(current: int, delta: int, maximum: int) -> int:
	return clampi(delta, -current, maximum - current)


## The facility list with `id` added (`built`) or removed.
func _with_facility(id: StringName, built: bool) -> Array[StringName]:
	var facilities: Array[StringName] = []
	facilities.assign(_facilities)
	if built and not facilities.has(id):
		facilities.append(id)
	elif not built:
		facilities.erase(id)
	return facilities


## Every change goes through here, so `changed` is sent exactly once when anything differs, and never when
## nothing does. The facilities are stored sorted (by their text, so a save is always written the same way).
func _set_all(money: int, blood_reserve: int, notoriety: int, facilities: Array[StringName]) -> void:
	var sorted: Array[StringName] = []
	sorted.assign(facilities)
	sorted.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	if money == _money and blood_reserve == _blood_reserve and notoriety == _notoriety and sorted == _facilities:
		return
	_money = money
	_blood_reserve = blood_reserve
	_notoriety = notoriety
	_facilities = sorted
	changed.emit()

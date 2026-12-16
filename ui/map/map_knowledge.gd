class_name MapKnowledge
extends RefCounted
## What Adrian knows of Gravenholm (M14 plan E8; GDD §12.4.8, Q-51): the pure rules behind the map, in words only.
## - **Who holds a district,** as he knows it: confirmed (he saw it himself, the district's `confirm_flag`, or his
##   intelligence on that family is reliable or excellent), rumoured (limited intelligence, and street rumour has
##   reached him: `rumoured` or `rumour_flag`) or unknown (no family is named). Read from `Factions.intel_tier`
##   only; never a family attribute, relation or number.
## - **Places:** shown once known: always (no `known_flag`), after their story flag, after Adrian visited the
##   location (`flag_visited_<location_id>`, set by the GuidanceDirector) or while a mission sends him there.
## - **Missions:** per place, the first open objective of an active story quest that the map points there, and the
##   planned operation's title at the place of its location (missions_from).
## - **Leads** (M14 §4G, F3): the same for active quests of kind QuestData.LEAD (leads_from), kept apart from the
##   missions; a lead never sets the destination ring. A place a lead points at is known as heard of.
## - **His people and safehouses** (§4G): the districts where his informants listen (MapSources.people_from, from
##   `Roster.informant_district`) and the places he holds as safehouses (`Headquarters.safehouses`).
## - **District changes** (§4G): `Factions.district_holder` replaces the authored holder. The new holder is only as
##   known as his intelligence on that family (confirmed at reliable or better), else rumoured when the change has a
##   line for him (`Factions.district_note`), else unknown. Authored rumour and confirm flags speak of the authored
##   holder only.
## An objective's place is the map's `objective_places` entry, else its own `ObjectiveData.map_place`.
## Reads state only through the callables and objects it is given, so tests need no autoload.

const CONFIRMED := &"confirmed"
const RUMOURED := &"rumoured"
const UNKNOWN := &"unknown"
const STATES: Array[StringName] = [CONFIRMED, RUMOURED, UNKNOWN]
const STATE_WORDS: Dictionary[StringName, String] = {
	CONFIRMED: "Confirmed", RUMOURED: "Rumoured", UNKNOWN: "Unknown",
}
## The info panel's line on who holds a district: the state word first, so colour is never the only cue.
const HOLDS := "%s: %s holds it."
const HAS_A_HAND := "%s: contested ground. %s has a hand in its institutions."
const NO_ONE_KNOWN := "Unknown: no one can say who holds it."
const OBJECTIVE_LINE := "Mission: %s"
const OPERATION_LINE := "Tonight's operation: %s"
const LEAD_LINE := "Lead: %s"
const VISITED_PREFIX := "flag_visited_"
## Navigation: a target counts as "in that direction" within this many units across per unit along (about 63°).
const STEP_SPREAD := 2.0

var data: MapData = null
## (flag: StringName) -> bool
var has_flag: Callable = Callable()
## (family: StringName) -> StringName (a Politics tier)
var intel_tier: Callable = Callable()
## (family: StringName) -> String
var family_name: Callable = Callable()
## Place id → mission lines, already words (missions_from).
var missions: Dictionary[StringName, PackedStringArray] = {}
## Place id → lead lines, already words (leads_from).
var leads: Dictionary[StringName, PackedStringArray] = {}
## District id → the names of Adrian's people listening there (MapSources.people_from).
var informants: Dictionary[StringName, PackedStringArray] = {}
## The places on the map Adrian holds as safehouses (MapSources.safehouses_from).
var safehouses: Array[StringName] = []
## District id → who holds it after the dawn's changes (Factions.district_holder), only where that is set.
var holders: Dictionary[StringName, StringName] = {}
## District id → the line on how it changed (Factions.district_note), only where that is set.
var notes: Dictionary[StringName, String] = {}
## The one place the map rings as "go here" (destination_from), or empty.
var destination: StringName = &""
## Where Adrian is (G1, `locate`): the known place of his current location, else empty; and the district he is in
## (that place's, else the location's district), else empty. Never an undiscovered place.
var here_place: StringName = &""
var here_district: StringName = &""


func _init(map_data: MapData = null, flag_check: Callable = Callable(), tier_reader: Callable = Callable(),
		name_reader: Callable = Callable()) -> void:
	data = map_data
	has_flag = flag_check
	intel_tier = tier_reader
	family_name = name_reader


## The flag the GuidanceDirector sets the first time Adrian arrives at `location_id`.
static func visited_flag(location_id: StringName) -> StringName:
	return StringName(VISITED_PREFIX + String(location_id))


## CONFIRMED, RUMOURED or UNKNOWN: who holds `district`, as Adrian knows it.
func holder_state(district: MapDistrictData) -> StringName:
	var family: StringName = holder_of(district)
	if family.is_empty():
		return UNKNOWN
	var changed: bool = is_changed(district)
	if not changed and _flag(district.confirm_flag):
		return CONFIRMED
	var tier: StringName = StringName(intel_tier.call(family)) if intel_tier.is_valid() else Politics.LIMITED
	if tier == Politics.RELIABLE or tier == Politics.EXCELLENT:
		return CONFIRMED
	if changed:
		return RUMOURED if not notes.get(district.id, "").is_empty() else UNKNOWN
	if district.rumoured or _flag(district.rumour_flag):
		return RUMOURED
	return UNKNOWN


## Who holds `district` in the world now: the dawn's holder when Factions set one, else the authored family. This is
## not what the map shows (shown_family).
func holder_of(district: MapDistrictData) -> StringName:
	return holders.get(district.id, district.family) if district != null else &""


## Whether the dawn put a different family in `district` than the authored one.
func is_changed(district: MapDistrictData) -> bool:
	return district != null and holders.has(district.id) and holders[district.id] != district.family


## Contested ground is the authored holder's hand in it; a new holder holds it outright.
func is_contested(district: MapDistrictData) -> bool:
	return district != null and district.contested and not is_changed(district)


## The family the map may name or tint for `district`: empty while unknown.
func shown_family(district: MapDistrictData) -> StringName:
	return &"" if holder_state(district) == UNKNOWN else holder_of(district)


## The info panel's line on who holds `district`, translated. Unknown names no family.
func holder_line(district: MapDistrictData) -> String:
	var state: StringName = holder_state(district)
	if state == UNKNOWN:
		return tr(NO_ONE_KNOWN)
	var family: String = String(family_name.call(holder_of(district))) if family_name.is_valid() \
			else String(holder_of(district))
	return tr(HAS_A_HAND if is_contested(district) else HOLDS) % [tr(STATE_WORDS[state]), family]


func is_place_known(place: MapPlaceData) -> bool:
	if place == null:
		return false
	if missions.has(place.id) or leads.has(place.id) or place.id in safehouses or is_visited(place):
		return true
	return place.known_flag.is_empty() or _flag(place.known_flag)


func is_visited(place: MapPlaceData) -> bool:
	return place != null and not place.location_id.is_empty() and _flag(visited_flag(place.location_id))


## The known places, in content order; only those in `district_id` unless it is empty.
func known_places(district_id: StringName = &"") -> Array[MapPlaceData]:
	var found: Array[MapPlaceData] = []
	if data == null:
		return found
	for place: MapPlaceData in data.places:
		if is_place_known(place) and (district_id.is_empty() or place.district == district_id):
			found.append(place)
	return found


func mission_lines(place_id: StringName) -> PackedStringArray:
	return missions.get(place_id, PackedStringArray())


func lead_lines(place_id: StringName) -> PackedStringArray:
	return leads.get(place_id, PackedStringArray())


## The known places in `district_id` a mission sends Adrian to.
func mission_places(district_id: StringName) -> Array[MapPlaceData]:
	var found: Array[MapPlaceData] = []
	for place: MapPlaceData in known_places(district_id):
		if missions.has(place.id):
			found.append(place)
	return found


## Every selectable target and its point in map pixels: the districts' anchors, then the known places.
func targets() -> Dictionary[StringName, Vector2]:
	var points: Dictionary[StringName, Vector2] = {}
	if data == null:
		return points
	for district: MapDistrictData in data.districts:
		points[district.id] = district.anchor
	for place: MapPlaceData in known_places():
		points[place.id] = place.position
	return points


## The mission lines per place: the first open objective of each active quest that the map points at the place
## (the next step there; the others follow as they are done), then the planned operation's title at the place
## of its location. `quests` needs status() and is_objective_done();
## `cycle` planned_operation(). Translated.
static func missions_from(map_data: MapData, quests: Object, quest_registry: QuestRegistry, cycle: Object,
		operation_registry: OperationRegistry) -> Dictionary[StringName, PackedStringArray]:
	var found: Dictionary[StringName, PackedStringArray] = {}
	if map_data == null:
		return found
	if quests != null and quest_registry != null:
		for quest: QuestData in quest_registry.quests:
			if quest == null or quest.kind == QuestData.LEAD \
					or StringName(quests.call(&"status", quest.id)) != QuestStatus.ACTIVE:
				continue
			_add_objectives(found, map_data, quests, quest, OBJECTIVE_LINE)
	if cycle != null and cycle.has_method(&"planned_operation") and operation_registry != null:
		var operation: OperationData = operation_registry.find(StringName(cycle.call(&"planned_operation")))
		var place: MapPlaceData = map_data.place_for_location(operation.location_id) if operation != null else null
		if place != null:
			_add(found, place.id, String(TranslationServer.translate(OPERATION_LINE))
					% String(TranslationServer.translate(operation.title)))
	return found


## The lead lines per place (§4G): for each active quest of kind QuestData.LEAD, its first open objective the map
## points somewhere, and only that one, so a lead has one tag (QA S4); "Lead: …".
static func leads_from(map_data: MapData, quests: Object, quest_registry: QuestRegistry) \
		-> Dictionary[StringName, PackedStringArray]:
	var found: Dictionary[StringName, PackedStringArray] = {}
	if map_data == null or quests == null or quest_registry == null:
		return found
	for quest: QuestData in quest_registry.quests:
		if quest != null and quest.kind == QuestData.LEAD \
				and StringName(quests.call(&"status", quest.id)) == QuestStatus.ACTIVE:
			_add_objectives(found, map_data, quests, quest, LEAD_LINE, true)
	return found


## The place an objective points at: the map's own table first, else the objective's `map_place`.
static func objective_place(map_data: MapData, quest: QuestData, objective: ObjectiveData) -> StringName:
	var place_id: StringName = map_data.objective_places.get(MapData.objective_key(quest.id, objective.id), &"")
	return place_id if not place_id.is_empty() else objective.map_place


## Where Adrian should go next (F6, one ring only): the planned operation's place, else the place of the first open
## objective, in quest order, that the map points somewhere. Never home: it has its own mark. Empty when neither.
static func destination_from(map_data: MapData, quests: Object, quest_registry: QuestRegistry, cycle: Object,
		operation_registry: OperationRegistry) -> StringName:
	if map_data == null:
		return &""
	if cycle != null and cycle.has_method(&"planned_operation") and operation_registry != null:
		var operation: OperationData = operation_registry.find(StringName(cycle.call(&"planned_operation")))
		var place: MapPlaceData = map_data.place_for_location(operation.location_id) if operation != null else null
		if place != null and not place.home:
			return place.id
	if quests == null or quest_registry == null:
		return &""
	for quest: QuestData in quest_registry.quests:
		if quest == null or quest.kind == QuestData.LEAD \
				or StringName(quests.call(&"status", quest.id)) != QuestStatus.ACTIVE:
			continue
		for objective: ObjectiveData in quest.objectives:
			if bool(quests.call(&"is_objective_done", quest.id, objective.id)):
				continue
			var place: MapPlaceData = map_data.find_place(objective_place(map_data, quest, objective))
			if place == null:
				continue
			if place.home and objective.optional:
				continue  # M14 review: an optional errand at home doesn't hide the mission's ring
			return &"" if place.home else place.id
	return &""


## Sets here_place and here_district for game location `location_id` (G1): its place on the map when Adrian knows
## that place; else the district it stands in (the unknown place's, or MapData.location_districts), which is
## common knowledge and reveals nothing; else nothing.
func locate(location_id: StringName) -> void:
	here_place = &""
	here_district = &""
	if data == null or location_id.is_empty():
		return
	var place: MapPlaceData = data.place_for_location(location_id)
	if place != null and is_place_known(place):
		here_place = place.id
	var district_id: StringName = place.district if place != null \
			else data.location_districts.get(location_id, &"")
	if data.find_district(district_id) != null:
		here_district = district_id


## The target that says where Adrian is: his place, else his district, else empty.
func here() -> StringName:
	return here_place if not here_place.is_empty() else here_district


## The target nearest `current` in `direction` (a unit vector), or `current` when there is none that way.
static func step(points: Dictionary[StringName, Vector2], current: StringName, direction: Vector2) -> StringName:
	if not points.has(current):
		return current
	var from: Vector2 = points[current]
	var best: StringName = current
	var best_score: float = INF
	for id: StringName in points:
		var offset: Vector2 = points[id] - from
		var along: float = offset.dot(direction)
		var across: float = absf(offset.cross(direction))
		if id == current or along <= 0.0 or across > along * STEP_SPREAD:
			continue
		var score: float = along + across * 2.0
		if score < best_score:
			best = id
			best_score = score
	return best


## For each open objective of `quest` the map points somewhere, the first per place: `line` with its description.
## `first_only`: only the first such objective (a lead).
static func _add_objectives(found: Dictionary[StringName, PackedStringArray], map_data: MapData, quests: Object,
		quest: QuestData, line: String, first_only: bool = false) -> void:
	for objective: ObjectiveData in quest.objectives:
		var place_id: StringName = objective_place(map_data, quest, objective)
		if place_id.is_empty() or (found.has(place_id) and not first_only) or map_data.find_place(place_id) == null \
				or bool(quests.call(&"is_objective_done", quest.id, objective.id)):
			continue
		_add(found, place_id, String(TranslationServer.translate(line))
				% String(TranslationServer.translate(objective.description)))
		if first_only:
			return


static func _add(found: Dictionary[StringName, PackedStringArray], place_id: StringName, line: String) -> void:
	var lines: PackedStringArray = found.get(place_id, PackedStringArray())
	lines.append(line)
	found[place_id] = lines


## True when the story flag `id` is set (M14 §4E: MapMarks asks whether a place's "seen on a visit" flag holds yet).
func flag_set(id: StringName) -> bool:
	return _flag(id)


func _flag(id: StringName) -> bool:
	return not id.is_empty() and has_flag.is_valid() and bool(has_flag.call(id))

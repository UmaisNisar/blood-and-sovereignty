class_name MapSources
extends RefCounted
## Where the Gravenholm map reads the game from (split out of gravenholm_map.gd in M14 §4G, F3, to keep that file
## near its size aim): each source is the map's injected one (tests) or the autoload of the same name, and `read`
## builds MapKnowledge from them: the flags, intelligence tiers and family names; the missions and the destination;
## the leads; Adrian's people and safehouses; the dawn's district changes; and where he is. Nothing here changes
## game state.


## What Adrian knows now, read from `map`'s sources.
static func read(map: GravenholmMap) -> MapKnowledge:
	var map_data: MapData = map.data if map.data != null else load(MapData.PATH) as MapData
	map.data = map_data
	var source: Node = node(map, map.factions, ^"/root/Factions")
	var state: Node = node(map, map.game_state, ^"/root/GameState")
	var knowledge := MapKnowledge.new(map_data,
			func(flag: StringName) -> bool: return state != null and bool(state.call(&"has_flag", flag)),
			func(family: StringName) -> StringName:
				return StringName(source.call(&"intel_tier", family)) if source != null else Politics.LIMITED,
			func(family: StringName) -> String:
				return String(source.call(&"family_name", family)) if source != null else String(family))
	var quests: Node = node(map, map.quests, ^"/root/Quests")
	var cycle: Node = node(map, map.night_cycle, ^"/root/NightCycle")
	var quest_registry: QuestRegistry = _quest_registry(map, quests)
	var operation_registry: OperationRegistry = _operation_registry(map, cycle)
	knowledge.missions = MapKnowledge.missions_from(map_data, quests, quest_registry, cycle, operation_registry)
	knowledge.destination = MapKnowledge.destination_from(map_data, quests, quest_registry, cycle, operation_registry)
	knowledge.leads = MapKnowledge.leads_from(map_data, quests, quest_registry)
	knowledge.informants = people_from(map_data, node(map, map.roster, ^"/root/Roster"))
	knowledge.safehouses = safehouses_from(map_data, node(map, map.headquarters, ^"/root/Headquarters"))
	read_changes(knowledge, source)
	knowledge.locate(current_location(map))
	return knowledge


## The injected node, else the autoload at `path`.
static func node(map: Node, injected: Node, path: NodePath) -> Node:
	return injected if injected != null else map.get_node_or_null(path)


## The game location Adrian is in: the map's `location_source`, else SceneRouter's current location (`router`: a
## stand-in for tests). A location already freed (QA S2: a scene change between tests) counts as none.
static func current_location(map: GravenholmMap, router: Node = null) -> StringName:
	if map.location_source.is_valid():
		return StringName(map.location_source.call())
	if router == null:
		router = map.get_node_or_null(^"/root/SceneRouter")
	var found: Variant = router.call(&"current_location") if router != null else null
	if not is_instance_valid(found):
		return &""
	var current := found as Node
	return StringName(current.get(&"location_id")) if current != null else &""


static func _quest_registry(map: GravenholmMap, quests: Node) -> QuestRegistry:
	if map.quest_registry != null:
		return map.quest_registry
	var found: Variant = quests.get(&"registry") if quests != null else null
	return found as QuestRegistry if found is QuestRegistry else load(QuestRegistry.PATH) as QuestRegistry


static func _operation_registry(map: GravenholmMap, cycle: Node) -> OperationRegistry:
	if map.operation_registry != null:
		return map.operation_registry
	var found: Variant = cycle.get(&"operation_registry") if cycle != null else null
	return found as OperationRegistry if found is OperationRegistry \
			else load(OperationRegistry.PATH) as OperationRegistry


## District id → the display names of the recruits listening there. `roster` needs informant_district(),
## display_name() and a `recruit_registry` (else the one at RecruitRegistry.PATH); without informant_district, none.
static func people_from(map_data: MapData, roster: Object) -> Dictionary[StringName, PackedStringArray]:
	var found: Dictionary[StringName, PackedStringArray] = {}
	if map_data == null or roster == null or not roster.has_method(&"informant_district"):
		return found
	var registry: RecruitRegistry = roster.get(&"recruit_registry") as RecruitRegistry
	if registry == null and ResourceLoader.exists(RecruitRegistry.PATH):
		registry = load(RecruitRegistry.PATH) as RecruitRegistry
	if registry == null:
		return found
	for recruit: RecruitData in registry.recruits:
		if recruit == null:
			continue
		var district: StringName = StringName(roster.call(&"informant_district", recruit.id))
		if not district.is_empty() and map_data.find_district(district) != null:
			var names: PackedStringArray = found.get(district, PackedStringArray())
			names.append(String(roster.call(&"display_name", recruit.id)))
			found[district] = names
	return found


## The safehouses (`headquarters.safehouses()`) that are places on the map.
static func safehouses_from(map_data: MapData, headquarters: Object) -> Array[StringName]:
	var found: Array[StringName] = []
	if map_data == null or headquarters == null or not headquarters.has_method(&"safehouses"):
		return found
	for id: Variant in headquarters.call(&"safehouses"):
		var place_id := StringName(id)
		if map_data.find_place(place_id) != null and not place_id in found:
			found.append(place_id)
	return found


## Reads the dawn's holders and notes into `knowledge` from `factions` (district_holder, district_note), where set.
static func read_changes(knowledge: MapKnowledge, factions: Object) -> void:
	knowledge.holders.clear()
	knowledge.notes.clear()
	if knowledge.data == null or factions == null:
		return
	for district: MapDistrictData in knowledge.data.districts:
		var holder: StringName = StringName(factions.call(&"district_holder", district.id)) \
				if factions.has_method(&"district_holder") else &""
		if not holder.is_empty():
			knowledge.holders[district.id] = holder
		var note: String = String(factions.call(&"district_note", district.id)) \
				if factions.has_method(&"district_note") else ""
		if not note.is_empty():
			knowledge.notes[district.id] = note

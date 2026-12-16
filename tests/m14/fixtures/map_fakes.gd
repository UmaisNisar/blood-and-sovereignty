extends RefCounted
## Stand-ins for the M14 map tests (agent M): GameState's flags, Quests' status and objectives, and a small
## map made in code. Nothing here touches an autoload.


class FakeState:
	extends Node
	signal changed

	var flags: Dictionary[StringName, bool] = {}

	func has_flag(id: StringName) -> bool:
		return flags.get(id, false)


class FakeQuests:
	extends Node
	signal changed

	var registry: QuestRegistry = QuestRegistry.new()
	var statuses: Dictionary[StringName, StringName] = {}
	## "quest:objective" → done.
	var done: Dictionary[String, bool] = {}

	func status(quest_id: StringName) -> StringName:
		return statuses.get(quest_id, QuestStatus.INACTIVE)

	func is_objective_done(quest_id: StringName, objective_id: StringName) -> bool:
		return done.get("%s:%s" % [quest_id, objective_id], false)


## Two districts side by side (west: Sable's, rumoured from the start, confirmed by `flag_seen_west`; east:
## Morvane's, unknown at limited intelligence, rumoured after `flag_heard_east`) and four places: home (always
## known, a location), a building (always known), a warehouse (a location, known only once visited) and a shed
## (known after `flag_shed`). A quest's two objectives point at the warehouse and home.
static func data() -> MapData:
	var made := MapData.new()
	made.size = Vector2i(200, 100)
	made.districts.append(district(&"dist_west", "The West", Rect2(0, 0, 100, 100), Politics.SABLE, true,
			&"", &"flag_seen_west"))
	made.districts.append(district(&"dist_east", "The East", Rect2(100, 0, 100, 100), Politics.MORVANE, false,
			&"flag_heard_east", &""))
	made.places.append(place(&"place_home", "Home", &"dist_west", Vector2(20, 80), &"loc_home", &"", true))
	made.places.append(place(&"place_church", "The church", &"dist_east", Vector2(150, 30), &"", &"", false))
	made.places.append(place(&"place_warehouse", "The warehouse", &"dist_west", Vector2(70, 40), &"loc_warehouse",
			&"flag_visited_loc_warehouse", false))
	made.places.append(place(&"place_shed", "The shed", &"dist_east", Vector2(170, 80), &"", &"flag_shed", false))
	made.objective_places[MapData.objective_key(&"quest_test", &"obj_free")] = &"place_warehouse"
	made.objective_places[MapData.objective_key(&"quest_test", &"obj_report")] = &"place_home"
	return made


static func district(id: StringName, display_name: String, box: Rect2, family: StringName, rumoured: bool,
		rumour_flag: StringName, confirm_flag: StringName) -> MapDistrictData:
	var made := MapDistrictData.new()
	made.id = id
	made.display_name = display_name
	made.description = "A plain test district."
	made.polygon = PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end,
			Vector2(box.position.x, box.end.y)])
	made.anchor = box.get_center()
	made.family = family
	made.rumoured = rumoured
	made.rumour_flag = rumour_flag
	made.confirm_flag = confirm_flag
	return made


static func place(id: StringName, display_name: String, district_id: StringName, position: Vector2,
		location_id: StringName, known_flag: StringName, home: bool) -> MapPlaceData:
	var made := MapPlaceData.new()
	made.id = id
	made.display_name = display_name
	made.description = "A plain test place."
	made.district = district_id
	made.position = position
	made.location_id = location_id
	made.known_flag = known_flag
	made.home = home
	return made


## A quest `quest_test` with the objectives `obj_free` ("Free them.") and `obj_report` ("Report home.").
static func quest() -> QuestData:
	var made := QuestData.new()
	made.id = &"quest_test"
	for pair: Array in [[&"obj_free", "Free them."], [&"obj_report", "Report home."]]:
		var objective := ObjectiveData.new()
		objective.id = pair[0]
		objective.description = pair[1]
		made.objectives.append(objective)
	return made


## An operation `op_test` titled "The raid", played at `loc_warehouse`.
static func operation() -> OperationData:
	var made := OperationData.new()
	made.id = &"op_test"
	made.title = "The raid"
	made.location_id = &"loc_warehouse"
	return made

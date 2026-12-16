class_name MapData
extends Resource
## The Gravenholm map's content (M14 plan E8; addendum 2, F6): its size, the town plan and district mask, the
## greybox water (test data), the districts and places, and which places the slice's objectives point at.
## Authored in content/world/gravenholm_map.tres, read-only at run time (TDD §5.4).

const PATH := "res://content/world/gravenholm_map.tres"

## The map in map pixels: the view (GravenholmMap.VIEW_SIZE) shows it whole at 1:1, never panned or scaled.
@export var size: Vector2i = Vector2i(400, 224)
## The town map (art_source/map/compose_gravenholm.py), drawn at the map's origin at 1:1. Null: plain parchment
## and the greybox water.
@export var illustration: Texture2D = null
## The district mask: one flat colour per district (MapDistrictData.mask_colour) on the map's pixel grid,
## transparent over the sea and the harbour. MapOverlay builds boundaries, washes and hit-testing from it. Null:
## the districts are drawn from their polygons (test data).
@export var mask: Texture2D = null
## Harbour and canals for the greybox placeholder, in map pixels.
@export var water: Array[PackedVector2Array] = []
@export var districts: Array[MapDistrictData] = []
@export var places: Array[MapPlaceData] = []
## "quest_id:objective_id" → the place id it sends Adrian to. Marked while the quest is active and the
## objective not done.
@export var objective_places: Dictionary[StringName, StringName] = {}
## G1 (addendum 3): the district a game location stands in when no place on the map is that location (a back yard,
## an interior with no building of its own): location id → district id. The player marker falls back to it.
@export var location_districts: Dictionary[StringName, StringName] = {}


func find_district(id: StringName) -> MapDistrictData:
	for district: MapDistrictData in districts:
		if district != null and district.id == id:
			return district
	return null


func find_place(id: StringName) -> MapPlaceData:
	for place: MapPlaceData in places:
		if place != null and place.id == id:
			return place
	return null


## The first place that is the game location `location_id`, or null.
func place_for_location(location_id: StringName) -> MapPlaceData:
	for place: MapPlaceData in places:
		if place != null and not location_id.is_empty() and place.location_id == location_id:
			return place
	return null


static func objective_key(quest_id: StringName, objective_id: StringName) -> StringName:
	return StringName("%s:%s" % [quest_id, objective_id])

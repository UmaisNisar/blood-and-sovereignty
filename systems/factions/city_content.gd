class_name CityContent
extends Resource
## Lowtown's living side (M14 §4G, F5; owner brief OB-2026-11-11 gameplay fun §6): what the informants, the town's
## dawn changes and the safehouses read. Authored content, read-only at run time (TDD §5.4), hand-edited (no builder).
## Everything in content/factions/city_content.tres is `[PROPOSED]` for the owner's review.
## - `posts`: where a recruit can be sent to listen (Roster.assign_informant), with the risks in words.
## - `reports`: what an informant brings back at dawn (Roster.run_informant_dawn).
## - `districts`: how a district reads after a dawn (Factions.district_holder and district_note, the report's "The town").
## - `safehouses`: the places Adrian holds (Headquarters.safehouses), from story conditions only.

const PATH := "res://content/factions/city_content.tres"

@export var posts: Array[InformantPostData] = []
@export var reports: Array[InformantReportData] = []
@export var districts: Array[DistrictChangeData] = []
@export var safehouses: Array[SafehouseData] = []
## M14 QA (S3): one-time "The town" lines for a lead's or a night event's outcome (DawnNoticeData).
@export var notices: Array[DawnNoticeData] = []


func find_post(district: StringName) -> InformantPostData:
	for post: InformantPostData in posts:
		if post != null and post.district == district and not district.is_empty():
			return post
	return null


func find_change(id: StringName) -> DistrictChangeData:
	for change: DistrictChangeData in districts:
		if change != null and change.id == id and not id.is_empty():
			return change
	return null


func find_safehouse(place: StringName) -> SafehouseData:
	for safehouse: SafehouseData in safehouses:
		if safehouse != null and safehouse.place == place and not place.is_empty():
			return safehouse
	return null


## Every district a change is authored for, in content order, each once.
func changed_districts() -> Array[StringName]:
	var found: Array[StringName] = []
	for change: DistrictChangeData in districts:
		if change != null and not change.district.is_empty() and not found.has(change.district):
			found.append(change.district)
	return found


## Loads PATH, or null when it isn't there (the caller reports it).
static func load_default() -> CityContent:
	return load(PATH) as CityContent if ResourceLoader.exists(PATH) else null

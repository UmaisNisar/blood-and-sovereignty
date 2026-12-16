class_name RosterInformants
extends RefCounted
## The roster's view of the informant contract (M14 §4G, F3; split out of roster_panel.gd): where someone listens,
## why a district is closed to them, and the district chooser's rows, in words. Every answer is the Roster's
## (`informant_district`, `informant_problem`); a Roster without the contract has no informants and no closed
## districts. The districts are the map's (MapData), in its order. Nothing here changes state: only the panel calls
## `Roster.assign_informant`, once the player chose.

const RECALL := "Bring {them} home"
const LISTENING_WORD := "Listening"
const CLOSED_WORD := "Closed"
const NO_DISTRICT := "No district is open to {them} now."
const ALREADY_HERE := "Already listening here."

## `func() -> Node`: the Roster (or a stand-in).
var roster: Callable = Callable()
## The map's districts; unset: MapData.PATH.
var map_data: MapData = null
## `func(text: String, id: StringName) -> String`: the text translated with `id`'s name and pronouns filled (the
## panel's RosterWords.say). Unset: translated only.
var say: Callable = Callable()


func _init(roster_source: Callable = Callable(), data: MapData = null, words: Callable = Callable()) -> void:
	roster = roster_source
	map_data = data
	say = words


## The district `id` listens in, or empty.
func district_of(id: StringName) -> StringName:
	var source: Node = _roster()
	return StringName(source.call(&"informant_district", id)) if source != null \
			and source.has_method(&"informant_district") and not id.is_empty() else &""


## Why `id` can't go to `district` now (the Roster's words), or empty.
func problem(id: StringName, district: StringName) -> String:
	var source: Node = _roster()
	return String(source.call(&"informant_problem", id, district)) if source != null \
			and source.has_method(&"informant_problem") else ""


## Why `id` can't be sent anywhere now, or empty when a district (or a recall) is open: the Roster's words when every
## district gives the same reason, else NO_DISTRICT (translated and named).
func listen_reason(id: StringName) -> String:
	if not district_of(id).is_empty():
		return ""
	var reasons := PackedStringArray()
	for district: StringName in districts():
		var why: String = problem(id, district)
		if why.is_empty():
			return ""
		if not why in reasons:
			reasons.append(why)
	return reasons[0] if reasons.size() == 1 else _say(NO_DISTRICT, id)


## The chooser's rows for `id`: every district, then "" (bring them home) while they listen somewhere.
func choices_for(id: StringName) -> Array[StringName]:
	var found: Array[StringName] = districts()
	if not district_of(id).is_empty():
		found.append(&"")
	return found


## Where the chooser's cursor starts: the first row that can be taken (an open district, else "Bring them home"),
## else the top. Never the row where they already listen (review S4: interact there did nothing).
func first_choice(id: StringName, choices: Array[StringName]) -> int:
	for i: int in choices.size():
		if is_open(id, choices[i]):
			return i
	return 0


## Why row `district` can't be taken now, untranslated: "Already listening here." on their current post, else the
## Roster's reason; empty when it can be taken.
func why_not(id: StringName, district: StringName) -> String:
	if is_open(id, district):
		return ""
	if not district.is_empty() and district == district_of(id):
		return ALREADY_HERE
	return problem(id, district)


## Whether `id` can be sent to `district` now ("" : brought home, while they listen somewhere).
func is_open(id: StringName, district: StringName) -> bool:
	if district.is_empty():
		return not district_of(id).is_empty()
	return district != district_of(id) and problem(id, district).is_empty()


## What the chooser says under the rows for `district`: why it can't be taken (why_not), else its risk, said before
## posting (`informant_risk`, when the Roster has it). Translated.
func detail(id: StringName, district: StringName) -> String:
	if district.is_empty():
		return ""
	if not is_open(id, district):
		var why: String = why_not(id, district)
		return TranslationServer.translate(why) if not why.is_empty() else ""
	var source: Node = _roster()
	return String(source.call(&"informant_risk", id, district)) \
			if source != null and source.has_method(&"informant_risk") else ""


## What the post at `district` is for (`informant_purpose`, when the Roster has it), or empty.
func purpose(district: StringName) -> String:
	var source: Node = _roster()
	return String(source.call(&"informant_purpose", district)) if not district.is_empty() and source != null \
			and source.has_method(&"informant_purpose") else ""


## A row's name: the district's, or "Bring her home" (named for `id`). Translated.
func choice_name(id: StringName, district: StringName) -> String:
	return _say(RECALL, id) if district.is_empty() else district_name(district)


func _say(text: String, id: StringName) -> String:
	return String(say.call(text, id)) if say.is_valid() else TranslationServer.translate(text)


## A row's status word: "Listening" where they are, "Closed" where they can't go, else empty. Translated.
func choice_status(id: StringName, district: StringName) -> String:
	if not district.is_empty() and district == district_of(id):
		return TranslationServer.translate(LISTENING_WORD)
	return "" if is_open(id, district) else TranslationServer.translate(CLOSED_WORD)


## The map's district ids, in its order.
func districts() -> Array[StringName]:
	var found: Array[StringName] = []
	var data: MapData = _map()
	for district: MapDistrictData in data.districts if data != null else []:
		found.append(district.id)
	return found


## The district's name ("The Lowtown Docks"), translated, or its id when the map doesn't have it.
func district_name(district: StringName) -> String:
	var found: MapDistrictData = _map().find_district(district) if _map() != null else null
	return TranslationServer.translate(found.display_name) if found != null else String(district)


## "The Lowtown Docks" inside a sentence: "the Lowtown Docks" (as MapInfo does).
static func in_sentence(display_name: String) -> String:
	return "the " + display_name.substr(4) if display_name.begins_with("The ") else display_name


func _map() -> MapData:
	if map_data == null and ResourceLoader.exists(MapData.PATH):
		map_data = load(MapData.PATH) as MapData
	return map_data


func _roster() -> Node:
	return roster.call() as Node if roster.is_valid() else null

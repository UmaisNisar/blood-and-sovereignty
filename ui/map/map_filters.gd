class_name MapFilters
extends RefCounted
## The Gravenholm map's information filters (M14 §4G, F3): the categories the legend names, each of which the player
## can hide or show again, and the words that explain each mark when its legend entry has the focus.
## - **Missions:** the destination ring and the places a mission needs.
## - **Leads:** the lead tags.
## - **Places:** the place markers (inked, dotted). Home and Adrian's own place stay whatever the filter.
## - **Territory:** the family seals and the faint bands. The dotted boundaries and the names stay (common knowledge).
## - **Your people:** the eyes where his informants listen, and his safehouses.
## "You are here" is in the legend too but is never hidden.
## A hidden category hides its marks and the places that only it would show, so the cursor never stops on something
## the map doesn't draw. The choice lasts while the game runs (shared by the chart table and the journal), never
## saved: it is how the player reads the map, not game state.

const HERE := &"here"
const MISSIONS := &"missions"
const LEADS := &"leads"
const PLACES := &"places"
const TERRITORY := &"territory"
const PEOPLE := &"people"
## The legend's order, left to right.
const CATEGORIES: Array[StringName] = [HERE, MISSIONS, LEADS, PLACES, TERRITORY, PEOPLE]
const WORDS: Dictionary[StringName, String] = {
	HERE: "You", MISSIONS: "Missions", LEADS: "Leads", PLACES: "Places", TERRITORY: "Territory",
	PEOPLE: "Your people",
}
## The info column while a legend entry has the focus: its heading, then what its marks mean. Words only.
const TITLES: Dictionary[StringName, String] = {
	HERE: "You are here", MISSIONS: "Missions", LEADS: "Leads", PLACES: "Places", TERRITORY: "Territory",
	PEOPLE: "Your people",
}
const EXPLAIN: Dictionary[StringName, PackedStringArray] = {
	HERE: ["The blue pin is where you are: on your building, or by the district's name when the map doesn't mark it."],
	MISSIONS: ["The crimson ring with a pennant is where tonight's work sends you.",
			"Select a place to read what a mission wants there."],
	LEADS: ["A dark tag with a question mark: something you heard that may be worth following.",
			"It points where the lead starts. Your journal says what would move it on."],
	PLACES: ["A solid diamond: a place you have seen.", "A dotted diamond: a place you have only heard of.",
			"The candle diamond is home."],
	TERRITORY: ["A filled seal by a district's name: you are sure who holds it.",
			"A hollow seal: only a rumour.", "No seal: no one can say.",
			"A faint band of the family's colour runs inside the district's edge."],
	PEOPLE: ["An eye by a district's name: one of your people listens there.",
			"A small lit house: a safehouse you hold."],
}
const SHOWN := "Shown on the map."
const HIDDEN := "Hidden from the map."
const ALWAYS := "Always shown."
const SHOW_WORD := "Show"
const HIDE_WORD := "Hide"

static var _hidden: Dictionary[StringName, bool] = {}


static func is_shown(category: StringName) -> bool:
	return not _hidden.get(category, false)


## Whether the player may hide `category` (everything but "You are here").
static func can_toggle(category: StringName) -> bool:
	return category in CATEGORIES and category != HERE


## Hides a shown category or shows a hidden one; false (and no change) for one that can't be hidden.
static func toggle(category: StringName) -> bool:
	if not can_toggle(category):
		return false
	if is_shown(category):
		_hidden[category] = true
	else:
		_hidden.erase(category)
	return true


## Everything shown again (tests).
static func reset() -> void:
	_hidden.clear()


## Whether the map draws `place` (and the cursor stops on it): home and where Adrian is always; else when any category
## that shows it is on: its mission, its lead, its safehouse, or Places.
static func place_shown(knowledge: MapKnowledge, place: MapPlaceData) -> bool:
	if place.home or place.id == knowledge.here_place:
		return true
	if is_shown(MISSIONS) and (knowledge.missions.has(place.id) or knowledge.destination == place.id):
		return true
	if is_shown(LEADS) and knowledge.leads.has(place.id):
		return true
	if is_shown(PEOPLE) and place.id in knowledge.safehouses:
		return true
	return is_shown(PLACES)


## "Show" or "Hide" for the key hint while `category` has the focus, or empty when it can't be hidden.
static func accept_word(category: StringName) -> String:
	if not can_toggle(category):
		return ""
	return HIDE_WORD if is_shown(category) else SHOW_WORD


## The info column's lines for `category`: [heading, the meaning lines..., shown or hidden]. Untranslated.
static func explanation(category: StringName) -> PackedStringArray:
	var lines := PackedStringArray([TITLES.get(category, "")])
	lines.append_array(EXPLAIN.get(category, PackedStringArray()))
	lines.append(ALWAYS if not can_toggle(category) else (SHOWN if is_shown(category) else HIDDEN))
	return lines

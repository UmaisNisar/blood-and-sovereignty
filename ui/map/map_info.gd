class_name MapInfo
extends RefCounted
## The Gravenholm map's info column, in words only (M14 plan E8; F6, F10; split out of gravenholm_map.gd in addendum
## 3): what Adrian knows of the selection, styled by role (PixelUi on the HQ's dark chart table, PaperInk when the map
## lies in the notebook).
## - a **place**: its name, district and description, "You are here." when it is where he is (G1), whether he has
##   been there, and what a mission wants there;
## - a **district**: its name, "You are here." or "You are in this district." when he is in it (G1), who holds it as
##   he knows it (confirmed, rumoured or unknown: MapKnowledge), and while a family is named his intelligence on it
##   in words and the first thing he knows of it (`Factions.assessment`); its character, the buildings he knows
##   there, and whether a mission waits there.
## M14 §4G (F3): a place also says what a lead points at there and whether it is his safehouse; a district says how
## it changed at dawn (Factions.district_note), which of his people listen there, and whether a lead points there.
## While a legend entry has the focus, build_legend says what its marks mean (MapFilters).
## Never a number, an attribute, a relation, or a place or family he hasn't learned (Q-51).

const PLACES_LINE := "Known buildings: %s."
const VISITED := "Visited."
const NOT_VISITED := "Not visited yet."
## A district only says a mission waits there (the ring shows where); each place says what it wants.
const MISSIONS_HERE := "A mission waits here."
const INTEL_LINE := "%s on %s."
const HERE := "You are here."
const IN_DISTRICT := "You are in this district."
const SAFEHOUSE := "Your safehouse."
const LISTENS := "%s listens here for you."
const LEADS_HERE := "A lead points here."


## Refills `lines` for `selected`. `factions`: the Factions source (or null); `paper`: ink for paper.
static func build(lines: VBoxContainer, knowledge: MapKnowledge, selected: StringName, factions: Node, width: int,
		paper: bool) -> void:
	for child: Node in lines.get_children():
		lines.remove_child(child)
		child.queue_free()
	var map_data: MapData = knowledge.data
	var place: MapPlaceData = map_data.find_place(selected) if map_data != null else null
	var district: MapDistrictData = map_data.find_district(place.district if place != null else selected) \
			if map_data != null else null
	if place != null:
		_line(lines, _t(place.display_name), PixelUi.Role.PRIMARY, width, paper)
		if district != null:
			_line(lines, _t(district.display_name), PixelUi.Role.SECONDARY, width, paper, PixelUi.FONT_SMALL)
		if place.id == knowledge.here_place:
			_line(lines, _t(HERE), PixelUi.Role.STORY, width, paper)
		_line(lines, _t(place.description), PixelUi.Role.BODY, width, paper)
		if not place.location_id.is_empty():
			_line(lines, _t(VISITED if knowledge.is_visited(place) else NOT_VISITED), PixelUi.Role.SECONDARY, width,
					paper, PixelUi.FONT_SMALL)
		if place.id in knowledge.safehouses:
			_line(lines, _t(SAFEHOUSE), PixelUi.Role.COMPLETED, width, paper)
		for text: String in knowledge.mission_lines(place.id):
			_line(lines, text, PixelUi.Role.STORY, width, paper)
		for text: String in knowledge.lead_lines(place.id):
			_line(lines, text, PixelUi.Role.INTERACTIVE, width, paper)
	elif district != null:
		_line(lines, _t(district.display_name), PixelUi.Role.PRIMARY, width, paper)
		if district.id == knowledge.here_district:
			_line(lines, _t(HERE if knowledge.here_place.is_empty() else IN_DISTRICT), PixelUi.Role.STORY, width, paper)
		_line(lines, knowledge.holder_line(district), PixelUi.Role.BODY, width, paper)
		if knowledge.notes.has(district.id):
			_line(lines, _t(knowledge.notes[district.id]), PixelUi.Role.BODY, width, paper)
		_intelligence(lines, knowledge.shown_family(district), factions, width, paper)
		for name: String in knowledge.informants.get(district.id, PackedStringArray()):
			_line(lines, _t(LISTENS) % name, PixelUi.Role.COMPLETED, width, paper)
		_line(lines, _t(district.description), PixelUi.Role.SECONDARY, width, paper, PixelUi.FONT_SMALL)
		var names := PackedStringArray()
		for each: MapPlaceData in knowledge.known_places(district.id):
			var name: String = _t(each.display_name)
			names.append("the " + name.substr(4) if name.begins_with("The ") else name)
		if not names.is_empty():
			_line(lines, _t(PLACES_LINE) % "; ".join(names), PixelUi.Role.SECONDARY, width, paper, PixelUi.FONT_SMALL)
		if not knowledge.mission_places(district.id).is_empty():
			_line(lines, _t(MISSIONS_HERE), PixelUi.Role.STORY, width, paper)
		if knowledge.known_places(district.id).any(func(each: MapPlaceData) -> bool:
				return knowledge.leads.has(each.id)):
			_line(lines, _t(LEADS_HERE), PixelUi.Role.INTERACTIVE, width, paper)


## Refills `lines` with what legend entry `category` means (MapFilters.explanation): its heading, its marks, and
## whether it is shown.
static func build_legend(lines: VBoxContainer, category: StringName, width: int, paper: bool) -> void:
	for child: Node in lines.get_children():
		lines.remove_child(child)
		child.queue_free()
	var texts: PackedStringArray = MapFilters.explanation(category)
	for i: int in texts.size():
		var role: PixelUi.Role = PixelUi.Role.PRIMARY if i == 0 else (PixelUi.Role.SECONDARY \
				if i == texts.size() - 1 else PixelUi.Role.BODY)
		_line(lines, _t(texts[i]), role, width, paper, PixelUi.FONT_SMALL if i == texts.size() - 1 \
				else PixelUi.FONT_BODY)


## While a family is named: "Limited intelligence on House Sable." and the first phrase Adrian has on it, both
## words from Factions (intel_tier, assessment), never a number.
static func _intelligence(lines: VBoxContainer, family: StringName, factions: Node, width: int, paper: bool) -> void:
	if family.is_empty() or factions == null:
		return
	var tier: StringName = StringName(factions.call(&"intel_tier", family))
	_line(lines, _t(INTEL_LINE) % [_t(PoliticsScreen.TIER_WORDS.get(tier,
			PoliticsScreen.TIER_WORDS[Politics.LIMITED])), String(factions.call(&"family_name", family))],
			PixelUi.Role.SECONDARY, width, paper, PixelUi.FONT_SMALL)
	var phrases: PackedStringArray = factions.call(&"assessment", family) if factions.has_method(&"assessment") \
			else PackedStringArray()
	if not phrases.is_empty():
		_line(lines, _t(phrases[0]), PixelUi.Role.BODY, width, paper)


## One wrapped line: headings in the heading size, captions (`size` FONT_SMALL) small.
static func _line(lines: VBoxContainer, text: String, role: PixelUi.Role, width: int, paper: bool,
		size: int = PixelUi.FONT_BODY) -> void:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width, 0)
	var font_size: int = PixelUi.FONT_HEADING if role == PixelUi.Role.PRIMARY else size
	if paper:
		PaperInk.style_role(label, role, font_size)
	else:
		PixelUi.style_role(label, role, font_size)
	label.add_theme_constant_override(&"line_spacing", JournalView.LINE_SPACING)
	lines.add_child(label)


static func _t(text: String) -> String:
	return String(TranslationServer.translate(text)) if not text.is_empty() else ""

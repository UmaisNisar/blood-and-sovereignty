class_name JournalView
extends RefCounted
## The journal's Objectives tab and the row and line builders every tab shares (M7 plan D8; M14 plan E2; M14 §4B
## F7). Words only: quest titles, status words, summaries, objective descriptions; never numbers or approach names.
## Content text goes through the translation server like the UI words. Text is styled by role in paper ink
## (PaperInk: the notebook's pages, addendum 3 G5), and every
## line wraps (F10): nothing is cut off with an ellipsis.
##
## The Objectives tab is a **case sheet** written on the notebook's left page: the chosen quest's title underlined
## in red ink, its status with a row of progress marks (one ink box per main objective, filled when done, hollow
## when not: shape, not colour alone), the next step set off by a red-ink margin rule, the main objectives, the
## optional ones under their own heading, then the context (the quest's purpose and tonight's planned operation).
## The ledger on the right page lists every case by status (Active, Completed, Failed), to choose another. The
## builders below are the journal's own; the HQ screens share only `scroll_theme` (dark), LINE_SPACING and texts.

## Wrapped lines sit 15 px apart, as the M6 rows: the 17 px font line pulled up by 2.
const LINE_SPACING := -2
## A gap between blocks.
const GAP := 6
## Indented lines (a briefing under its heading).
const INDENT := 8
## Scroll bars of the dark HQ screens (scroll_theme): a 3 px Bone 1 grabber on a Night 1 track, space always
## reserved (so content never shifts). The notebook uses PaperInk.scroll_theme.
const NIGHT_1 := Color("#0B0E1A")
const SCROLL_WIDTH := 3
## The next step's rule and the title's underline: red ink.
const ACCENT := PaperInk.RED_INK
const MARK_SIZE := Vector2(5, 5)

## An objective's mark: done or not (a glyph, never colour alone). Not "[ ]": the placeholder font's narrow
## space collapses it to "[]" (QA S4).
const DONE := "[x] "
const NOT_DONE := "[-] "
## The next step's lead word (M14 plan E2).
const NEXT := "Next:"
const OBJECTIVES := "Objectives"
const OPTIONAL := "Optional"
## The status sections of the quest list, in order, with their words.
const SECTIONS: Array[StringName] = [QuestStatus.ACTIVE, QuestStatus.COMPLETED, QuestStatus.FAILED]
const STATUS_WORDS: Dictionary[StringName, String] = {
	QuestStatus.ACTIVE: "Active",
	QuestStatus.COMPLETED: "Completed",
	QuestStatus.FAILED: "Failed",
}
const STATUS_ROLES: Dictionary[StringName, PixelUi.Role] = {
	QuestStatus.ACTIVE: PixelUi.Role.SECONDARY,
	QuestStatus.COMPLETED: PixelUi.Role.COMPLETED,
	QuestStatus.FAILED: PixelUi.Role.WARNING,
}


## The listed quest ids: active, then completed, then failed, each in registry order; missions first, then (M14 §4G)
## the leads in the same order, apart from them (JournalLeadView).
static func order(registry: QuestRegistry, quests: Node) -> Array[StringName]:
	var listed: Array[StringName] = []
	if registry == null or quests == null:
		return listed
	for leads: bool in [false, true]:
		for section: StringName in SECTIONS:
			for quest: QuestData in registry.quests:
				if quest != null and quest.is_lead() == leads \
						and StringName(quests.call(&"status", quest.id)) == section:
					listed.append(quest.id)
	return listed


## Fills `list` (the ledger) with a heading per non-empty section and a row per quest (M14 §4G: the leads' sections
## under their own headings, after the missions'), then `streets` (the quay's mood, JournalLeadView) when given.
## Returns each quest's [cursor, text, resting role].
static func build_quest_list(list: VBoxContainer, registry: QuestRegistry, quests: Node,
		listed: Array[StringName], streets: String = "") -> Dictionary[StringName, Array]:
	clear_list(list)
	var rows: Dictionary[StringName, Array] = {}
	if listed.is_empty():
		add_header(list, _t("Nothing yet."))
		JournalLeadView.add_streets(list, streets)
		return rows
	var section: String = ""
	for quest_id: StringName in listed:
		var quest: QuestData = registry.find(quest_id)
		var status: StringName = StringName(quests.call(&"status", quest_id))
		var heading: String = JournalLeadView.section_word(status) if quest.is_lead() else STATUS_WORDS[status]
		if heading != section:
			section = heading
			if list.get_child_count() > 0:
				list.add_child(make_gap())
			add_header(list, _t(heading))
		var resting: PixelUi.Role = PixelUi.Role.BODY if status == QuestStatus.ACTIVE else PixelUi.Role.OPTIONAL
		rows[quest_id] = add_choice_row(list, _t(quest.title), resting)
	JournalLeadView.add_streets(list, streets)
	return rows


## Fills `list` with `quest`'s mission sheet (see the class notes). With no quest: `tonight` (tonight's planned
## operation and its briefing), else `fallback` (what to do now, in words).
static func build_details(list: VBoxContainer, quest: QuestData, quests: Node, tonight: PackedStringArray,
		fallback: String) -> void:
	if quest != null and quest.is_lead():
		JournalLeadView.build_details(list, quest, quests)
		return
	clear_list(list)
	if quest == null:
		_tonight(list, tonight, false)
		if tonight.is_empty():
			add_line(list, fallback if not fallback.is_empty() else _t("Nothing to do yet."), PixelUi.Role.BODY)
		return
	add_line(list, _t(quest.title), PixelUi.Role.PRIMARY, 0, PixelUi.FONT_TITLE)
	add_underline(list)
	var status: StringName = StringName(quests.call(&"status", quest.id))
	var recorded: ApproachData = quest.find_approach(StringName(quests.call(&"approach", quest.id)))
	var main: Array[Array] = []
	var optional: Array[Array] = []
	for objective: ObjectiveData in quest.objectives:
		if objective == null:
			continue
		var done: bool = bool(quests.call(&"is_objective_done", quest.id, objective.id))
		if not shows_objective(quest, objective.id, recorded, done, status == QuestStatus.ACTIVE):
			continue
		if objective.optional:
			optional.append([objective, done])
		else:
			main.append([objective, done])
	_status_row(list, status, main)
	if status == QuestStatus.ACTIVE:
		var next: ObjectiveData = GuidanceSteps.next_objective(quest, quests)
		if next != null:
			list.add_child(make_gap())
			_next_step(list, "%s %s" % [_t(NEXT), _t(next.description)])
	_objectives(list, _t(OBJECTIVES), main, PixelUi.Role.BODY)
	_objectives(list, _t(OPTIONAL), optional, PixelUi.Role.OPTIONAL)
	if not quest.summary.strip_edges().is_empty():
		list.add_child(make_gap())
		add_line(list, _t(quest.summary), PixelUi.Role.SECONDARY)
	if status == QuestStatus.ACTIVE:
		_tonight(list, tonight, true)


## Whether the journal lists objective `objective_id` (M7 review and lead decision):
## - the quest's common objectives (in no approach's list) and any `done` objective: always;
## - an approach's open objectives: while the quest is `active` and no approach is `recorded` (the player's
##   options), or when that approach is the `recorded` one. Once a route is recorded, and on a completed or
##   failed quest, the open objectives of routes not taken are hidden.
## Nothing names an approach either way.
static func shows_objective(quest: QuestData, objective_id: StringName, recorded: ApproachData, done: bool,
		active: bool) -> bool:
	if done:
		return true
	var in_a_route: bool = false
	for approach: ApproachData in quest.approaches:
		if approach != null and objective_id in approach.objectives:
			in_a_route = true
	if not in_a_route:
		return true
	if recorded != null:
		return objective_id in recorded.objectives
	return active


## The status word, then one ink box per main objective (filled in Moss ink when done, a hollow Stone box when
## not): progress without numbers.
static func _status_row(list: VBoxContainer, status: StringName, main: Array[Array]) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 2)
	list.add_child(row)
	var word := make_label(_t(STATUS_WORDS.get(status, "")), STATUS_ROLES.get(status, PixelUi.Role.SECONDARY),
			PixelUi.FONT_SMALL, false)
	row.add_child(word)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(4, 0)
	row.add_child(spacer)
	for i: int in main.size():
		var entry: Array = main[i]
		var done: bool = bool(entry[1])
		var mark := Panel.new()
		mark.name = "Progress%d" % i
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.custom_minimum_size = MARK_SIZE
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var box := StyleBoxFlat.new()
		box.anti_aliasing = false
		box.draw_center = done
		box.bg_color = PaperInk.role_color(PixelUi.Role.COMPLETED)
		box.set_border_width_all(1)
		box.border_color = PaperInk.role_color(PixelUi.Role.COMPLETED if done else PixelUi.Role.UNAVAILABLE)
		mark.add_theme_stylebox_override(&"panel", box)
		row.add_child(mark)


## The next step: a 2 px red-ink rule in the margin, then the step in the Story ink.
static func _next_step(list: VBoxContainer, text: String) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 5)
	list.add_child(row)
	var rule := ColorRect.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size = Vector2(2, 0)
	rule.color = ACCENT
	row.add_child(rule)
	var label := make_label(text, PixelUi.Role.STORY, PixelUi.FONT_BODY, true)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)


## A heading and the objectives under it (done ones in Moss), or nothing when there are none.
static func _objectives(list: VBoxContainer, heading: String, entries: Array[Array], open_role: PixelUi.Role) -> void:
	if entries.is_empty():
		return
	list.add_child(make_gap())
	add_header(list, heading)
	for entry: Array in entries:
		var done: bool = bool(entry[1])
		add_line(list, (DONE if done else NOT_DONE) + _t((entry[0] as ObjectiveData).description),
				PixelUi.Role.COMPLETED if done else open_role)


## Tonight's operation: its line ("Tonight: title, place"), then its briefing indented. `as_context`: smaller,
## after the objectives; otherwise it is the page's lead.
static func _tonight(list: VBoxContainer, tonight: PackedStringArray, as_context: bool) -> void:
	if tonight.is_empty():
		return
	if as_context:
		list.add_child(make_gap())
	for i: int in tonight.size():
		if i == 0:
			add_line(list, tonight[i], PixelUi.Role.STORY if as_context else PixelUi.Role.PRIMARY)
		else:
			add_line(list, tonight[i], PixelUi.Role.SECONDARY if as_context else PixelUi.Role.BODY, INDENT)


# --- Shared builders ----------------------------------------------------------------------------------------

## Every non-empty label text under `root`, top to bottom.
static func texts(root: Node) -> PackedStringArray:
	var found := PackedStringArray()
	for node: Node in root.find_children("*", "Label", true, false):
		if not node.is_queued_for_deletion() and not (node as Label).text.is_empty():
			found.append((node as Label).text)
	return found


## Thin palette scroll bars whose space is always reserved.
static func scroll_theme() -> Theme:
	var built := Theme.new()
	var track := StyleBoxFlat.new()
	track.bg_color = NIGHT_1
	track.anti_aliasing = false
	track.content_margin_left = SCROLL_WIDTH
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = PixelUi.BONE_1
	grabber.anti_aliasing = false
	grabber.content_margin_left = SCROLL_WIDTH
	grabber.content_margin_top = MenuStyle.ROW_PITCH
	for style: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		built.set_stylebox(style, &"VScrollBar", grabber)
	built.set_stylebox(&"scroll", &"VScrollBar", track)
	built.set_stylebox(&"scroll_focus", &"VScrollBar", track)
	built.set_constant(&"separation", &"VBoxContainer", 0)
	return built


static func _t(text: String) -> String:
	return String(TranslationServer.translate(text)) if not text.is_empty() else ""


## A label styled by `role` at `font_size`; wrapping when `wrap` (it then fills its container's width).
static func make_label(text: String, role: PixelUi.Role, font_size: int = PixelUi.FONT_BODY,
		wrap: bool = true) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	PaperInk.style_role(label, role, font_size)
	label.add_theme_constant_override(&"line_spacing", LINE_SPACING)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## A wrapped line in `list`, indented by `indent`.
static func add_line(list: VBoxContainer, text: String, role: PixelUi.Role, indent: int = 0,
		font_size: int = PixelUi.FONT_BODY) -> Label:
	var label := make_label(text, role, font_size, true)
	if indent > 0:
		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override(&"margin_left", indent)
		margin.add_child(label)
		list.add_child(margin)
	else:
		list.add_child(label)
	return label


## A short red-ink underline under the line just added (a title), as a pen rules it.
static func add_underline(list: VBoxContainer, width: int = 48) -> void:
	var rule := ColorRect.new()
	rule.name = "Underline"
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.color = ACCENT
	rule.custom_minimum_size = Vector2(width, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	list.add_child(rule)
	list.add_child(make_gap(3))


## A section's heading: small, brown ink, on its own line.
static func add_header(list: VBoxContainer, text: String) -> Label:
	return add_line(list, text, PixelUi.Role.SECONDARY, 0, PixelUi.FONT_SMALL)


## A choosable row: a `>` cursor, an optional `lead` control (an icon, a "new" mark), and its wrapping text.
## Returns [cursor, text, resting role] for `mark_row`.
static func add_choice_row(list: VBoxContainer, text: String, resting: PixelUi.Role,
		lead: Control = null) -> Array:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 0)
	list.add_child(row)
	var cursor := make_label("", PixelUi.Role.PRIMARY, PixelUi.FONT_BODY, false)
	cursor.name = "Cursor"
	cursor.custom_minimum_size = Vector2(MenuStyle.CURSOR_WIDTH, 0)
	cursor.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(cursor)
	if lead != null:
		lead.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(lead)
	var label := make_label(text, resting, PixelUi.FONT_BODY, true)
	label.name = "Text"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return [cursor, label, resting]


## Marks a row from `add_choice_row` chosen (a `>` and Role.PRIMARY) or not (its resting role). `cursor_shown`
## false keeps the text bright but drops the `>` (the reading pane has the input).
static func mark_row(row: Array, chosen: bool, cursor_shown: bool = true) -> void:
	(row[0] as Label).text = MenuStyle.CURSOR if chosen and cursor_shown else ""
	var role: PixelUi.Role = PixelUi.Role.PRIMARY if chosen else row[2]
	(row[1] as Label).add_theme_color_override(&"font_color", PaperInk.role_color(role))


static func make_gap(height: int = GAP) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, height)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


static func clear_list(list: Node) -> void:
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()

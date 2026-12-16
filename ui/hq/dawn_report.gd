class_name DawnReportScreen
extends HqScreen
## The dawn report (M9 plan D12, D16; GDD §8.2, §12.1 "Observe consequences"; M14 addendum 3, G12: "should feel
## like Adrian reviewing the night's events"): opened by `NightCycle.dawn_reported(report)`, menu id
## `dawn_report`. A fixed 440x300 box: "Dawn" over a quiet rule, then the night's account, scrolling inside it (up
## and down), as a hierarchy rather than a list:
##
## 1. **The night:** "Dawn ends night 3." (Primary), and the forced retreat when the sun sent Adrian home (Q-09).
## 2. **Important** (Warning heading), only when there is something: a failed dawn autosave, a rise in harm to
##    the town (the political report's harm lines).
## 3. **Tonight's operations:** each one's title (Primary) and its result as a word in its own role (Completed,
##    Story, Warning), then its report text, indented (Body); an assignment's `{who}` becomes whoever went.
##    "Nothing was planned for the night." (Optional) when empty.
## 4. **Blame and consequences** (attribution), 5. **The families** (their events and recoveries), 6. **Rumours**
##    (Secondary: hearsay), from `report.politics` (PoliticsReport, by kind); when it is missing, every political
##    line under "The families", in order.
## 6a. **The town** (M14 §4G, F5): how the districts changed at this dawn (the report's `town_lines`), after the families.
## 6b. **Your informants** (M14 §4G, F5): what they heard, and a sheltered informant's line; their warnings and
##     exposures go under "Important" instead, so a danger is never missed.
## 7. **Your people:** the roster's changes (names, no numbers).
## 8. **The HQ:** the money and Blood reserve changes as signed numbers (resources), and notoriety **in words only**
##    (GDD §1A.5), all small and Secondary: supporting detail.
## 9. **Next:** what to do now (at dusk: plan the coming night).
##
## Each section is a small heading with a short crimson accent; sections without lines are left out. Never a
## political number (Q-51): the political lines are words, as Factions wrote them. `interact`, `cancel` or `pause`
## closes it, and the player has control again, at dusk. No dates or times (Q-18): only the night number.

const MENU_ID := &"dawn_report"
const RESULT_WORDS: Dictionary[StringName, String] = {
	OperationResult.SUCCESS: "Success",
	OperationResult.PARTIAL: "Partial success",
	OperationResult.FAILURE: "Failure",
}
const RESULT_ROLES: Dictionary[StringName, PixelUi.Role] = {
	OperationResult.SUCCESS: PixelUi.Role.COMPLETED,
	OperationResult.PARTIAL: PixelUi.Role.STORY,
	OperationResult.FAILURE: PixelUi.Role.WARNING,
}
## Section spacing and the indent of supporting detail.
const GAP := 8
const INDENT := 8
## The next step after every dawn (the night cycle always moves on to dusk). `[PROPOSED]` wording.
const NEXT_STEP := "Dusk will come. Plan the coming night at the operations board."

var _report: DawnReport = null

@onready var _title: Label = $Box/Title
@onready var _scroll: ScrollContainer = $Box/Scroll
@onready var _list: VBoxContainer = $Box/Scroll/List
@onready var _hint: Label = $Box/Hint


func _ready() -> void:
	super()
	theme = JournalView.scroll_theme()
	_list.add_theme_constant_override(&"separation", 1)
	PixelUi.style_role(_title, PixelUi.Role.PRIMARY, PixelUi.FONT_TITLE)
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL)
	var cycle: Node = _cycle()
	if cycle != null and cycle.has_signal(&"dawn_reported"):
		cycle.connect(&"dawn_reported", show_report)


## Shows `report` and opens. A second report while open replaces the first.
func show_report(report: DawnReport) -> void:
	_report = report if report != null else DawnReport.new()
	_title.text = tr("Dawn")
	_build()
	_scroll.scroll_vertical = 0
	if not _open:
		_show_screen()


func get_report() -> DawnReport:
	return _report


## The report's texts, top to bottom, headings included (tests, captures).
func get_lines() -> PackedStringArray:
	return HqText.texts(_list)


## The section headings shown, in order.
func get_headings() -> PackedStringArray:
	var found := PackedStringArray()
	for node: Node in _list.get_children():
		if node.is_in_group(&"dawn_heading") and not node.is_queued_for_deletion():
			found.append(HqText.texts(node)[0])
	return found


## The texts of the section under `heading` (empty when it isn't shown).
func get_section(heading: String) -> PackedStringArray:
	var found := PackedStringArray()
	var inside: bool = false
	for node: Node in _list.get_children():
		if node.is_queued_for_deletion():
			continue
		if node.is_in_group(&"dawn_heading"):
			inside = HqText.texts(node)[0] == heading
		elif inside:
			if node is Label and not (node as Label).text.is_empty():
				found.append((node as Label).text)
			found.append_array(HqText.texts(node))
	return found


func get_hint() -> String:
	return _hint.text


static func result_word(result: StringName) -> String:
	return RESULT_WORDS.get(result, RESULT_WORDS[OperationResult.FAILURE])


## The notoriety change in words. Never the number (GDD §1A.5).
static func notoriety_words(change: int) -> String:
	if change > 0:
		return "Your notoriety has risen."
	if change < 0:
		return "Your notoriety has fallen."
	return "Your notoriety is unchanged."


func _menu_id() -> StringName:
	return MENU_ID


func _on_action(action: StringName) -> void:
	match action:
		MenuInput.UP, MenuInput.DOWN:
			_scroll.scroll_vertical += (-1 if action == MenuInput.UP else 1) * MenuStyle.ROW_PITCH
		MenuInput.ACCEPT, MenuInput.BACK:
			close()


func _refresh_hint() -> void:
	if _hint != null:
		_hint.text = InputGlyphs.prompt_text(MenuInput.ACCEPT, _keys.device, tr("Continue"))


func _build() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_line(tr("Dawn ends the opening night.") if _report.night <= 0 else tr("Dawn ends night %d.") % _report.night,
			PixelUi.Role.PRIMARY)
	if _report.forced_retreat:
		_line(tr("The sun forced you back to the HQ."), PixelUi.Role.STORY)
	var politics: PoliticsReport = _report.politics
	var important := PackedStringArray()
	if _report.autosave_error != OK:
		important.append(tr("The dawn autosave failed. Save at a save point to keep this night."))
	if politics != null:
		important.append_array(_translated(politics.harm_lines))
	important.append_array(_translated(_report.informant_warnings))
	_section(tr("Important"), important, PixelUi.Role.BODY, PixelUi.Role.WARNING)
	_operations()
	if politics != null:
		_section(tr("Blame and consequences"), _translated(politics.attribution_lines))
		var families := _translated(politics.event_lines)
		families.append_array(_translated(politics.recovery_lines))
		_section(tr("The families"), families)
		_section(tr("The town"), _translated(_report.town_lines))
		_section(tr("Rumours"), _translated(politics.rumours), PixelUi.Role.SECONDARY)
	else:
		_section(tr("The families"), _translated(_report.political_lines))
		_section(tr("The town"), _translated(_report.town_lines))
	_section(tr("Your informants"), _translated(_report.informant_lines))
	_section(tr("Your people"), _translated(_report.roster_lines))
	_resources()
	_section(tr("Next"), PackedStringArray([tr(NEXT_STEP)]), PixelUi.Role.SECONDARY)


func _operations() -> void:
	_heading(tr("Tonight's operations"), PixelUi.Role.STORY)
	if _report.entries.is_empty():
		_line(tr("Nothing was planned for the night."), PixelUi.Role.OPTIONAL)
		return
	for i: int in _report.entries.size():
		var entry: Dictionary = _report.entries[i]
		if i > 0:
			_list.add_child(HqText.gap(4))
		var result := StringName(entry.get("result", &""))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override(&"separation", 6)
		var title := HqText.label(tr(String(entry.get("title", ""))), PixelUi.Role.PRIMARY, PixelUi.FONT_BODY, false)
		title.clip_text = true
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		var word := HqText.label(tr(result_word(result)), RESULT_ROLES.get(result, PixelUi.Role.WARNING),
				PixelUi.FONT_SMALL, false)
		word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(word)
		_list.add_child(row)
		var text: String = String(entry.get("text", ""))
		if not text.is_empty():
			_line(tr(text).replace(DawnReport.WHO, tr(_report.assignee_name)), PixelUi.Role.BODY, INDENT)


func _resources() -> void:
	_heading(tr("The HQ"), PixelUi.Role.SECONDARY)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 16)
	var changes: Array[String] = [_change(tr("Money"), _report.money_change)]
	# M14 (H8): the Blood reserve only when it moved tonight or something can use or change it (ReserveUse).
	if _report.blood_reserve_change != 0 or ReserveUse.in_play(_hq(), get_node_or_null(^"/root/Roster"), _cycle()):
		changes.append(_change(tr("Blood reserve"), _report.blood_reserve_change))
	for text: String in changes:
		row.add_child(HqText.label(text, PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL, false))
	_list.add_child(row)
	_line(tr(notoriety_words(_report.notoriety_change)), PixelUi.Role.SECONDARY, 0, PixelUi.FONT_SMALL)


## A heading and its lines; nothing when `lines` is empty.
func _section(heading: String, lines: PackedStringArray, role: PixelUi.Role = PixelUi.Role.BODY,
		heading_role: PixelUi.Role = PixelUi.Role.STORY) -> void:
	if lines.is_empty():
		return
	_heading(heading, heading_role)
	for text: String in lines:
		_line(text, role)


func _heading(text: String, role: PixelUi.Role) -> void:
	_list.add_child(HqText.gap(GAP))
	var row := HqText.heading(text, role)
	row.add_to_group(&"dawn_heading")
	_list.add_child(row)
	_list.add_child(HqText.gap(1))


func _line(text: String, role: PixelUi.Role, indent: int = 0, font_size: int = PixelUi.FONT_BODY) -> void:
	var label := HqText.label(text, role, font_size)
	label.custom_minimum_size = Vector2(_scroll.size.x - JournalView.SCROLL_WIDTH - 2 - indent, 0)
	_list.add_child(HqText.indent(label, indent) if indent > 0 else label)


func _change(word: String, value: int) -> String:
	return "%s %s" % [word, HqScreen.signed(value)] if value != 0 else "%s %s" % [word, tr("unchanged")]


func _translated(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for text: String in lines:
		out.append(tr(text))
	return out

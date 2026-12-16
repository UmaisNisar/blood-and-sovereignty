class_name PoliticsScreen
extends HqScreen
## The politics screen at the HQ's map table (M11 plan F10; GDD §1A.5, §12.4.8): opened by
## `EventBus.politics_requested`, menu id `politics`, and only while Adrian is at the HQ. A fixed 400×280 box
## whose column scrolls inside it. For each of the four families, in Politics.FAMILIES order:
## - a heading: the family's name (`Factions.family_name`) and Adrian's intelligence on it in words
##   ("Limited intelligence", "Reliable intelligence", "Excellent intelligence");
## - what he knows, the lines of `Factions.assessment(family)`, each translated; "Nothing certain is known."
##   when there are none.
## Nothing else is read from Factions: **no attribute, relation, reputation or harm number, no bar or meter**
## (Q-51, Q-43, Q-48, GDD §1A.5). Raw values are the debug menu's (DebugFactionsSection).
## `move_up`/`move_down` scroll one row; `move_left`/`move_right` jump to the previous or next family, whose
## heading carries the cursor (it follows the view once its heading scrolls out); `cancel` or `pause`
## closes it. Nothing here changes political state. While it is open it redraws when Factions changes.

const MENU_ID := &"politics"
const NightCycleScript := preload("res://systems/operations/night_cycle.gd")
const TIER_WORDS: Dictionary[StringName, String] = {
	Politics.LIMITED: "Limited intelligence",
	Politics.RELIABLE: "Reliable intelligence",
	Politics.EXCELLENT: "Excellent intelligence",
}
const NOTHING_KNOWN := "Nothing certain is known."
const GAP := 6
const TIER_WIDTH := 150

## Injected by tests. Unset: the `Factions` autoload.
var factions: Node = null

## One heading row per family, in FAMILIES order: {"row": Control, "cursor": Label, "name": Label}.
var _headings: Array[Dictionary] = []
var _current: int = 0

@onready var _title: Label = $Box/Title
@onready var _scroll: ScrollContainer = $Box/Scroll
@onready var _list: VBoxContainer = $Box/Scroll/List
@onready var _hint: Label = $Box/Hint


func _ready() -> void:
	super()
	theme = JournalView.scroll_theme()
	PixelUi.style_role(_title, PixelUi.Role.PRIMARY, PixelUi.FONT_HEADING)
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY)
	EventBus.politics_requested.connect(open)


## Whether it may open now: only at the HQ (NightCycle's location is NightCycle.HQ_LOCATION).
func can_open() -> bool:
	var cycle: Node = _cycle()
	return cycle != null and cycle.has_method(&"get_location") \
			and StringName(cycle.call(&"get_location")) == NightCycleScript.HQ_LOCATION


## Opens on the first family, scrolled to the top. Ignored while open, or away from the HQ.
func open() -> void:
	if _open or not can_open():
		return
	_current = 0
	_connect_factions(true)
	refresh()
	_scroll.scroll_vertical = 0
	_show_screen()


## Reads every family's name, tier and assessment again and redraws, keeping the current family.
func refresh() -> void:
	_title.text = tr("Map table")
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_headings.clear()
	var source: Node = _factions()
	for family: StringName in Politics.FAMILIES:
		if not _headings.is_empty():
			_gap()
		_heading(family, source)
		var lines: PackedStringArray = assessment_lines(family)
		if lines.is_empty():
			_line(tr(NOTHING_KNOWN), PixelUi.BONE_1)
		for text: String in lines:
			_line(tr(text), PixelUi.BONE_1)
	_current = clampi(_current, 0, _headings.size() - 1)
	_mark()


## Adrian's tier on `family` in words, untranslated.
func tier_words(family: StringName) -> String:
	var source: Node = _factions()
	var tier: StringName = StringName(source.call(&"intel_tier", family)) if source != null else Politics.LIMITED
	return TIER_WORDS.get(tier, TIER_WORDS[Politics.LIMITED])


## The family's assessment lines as Factions gives them (empty without Factions).
func assessment_lines(family: StringName) -> PackedStringArray:
	var source: Node = _factions()
	return PackedStringArray(source.call(&"assessment", family)) if source != null else PackedStringArray()


## The family whose heading carries the cursor.
func get_current_family() -> StringName:
	return Politics.FAMILIES[_current]


## Every line of the column, top to bottom; a heading reads "Name: Tier" (tests, captures).
func get_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for node: Node in _list.get_children():
		if node.is_queued_for_deletion():
			continue
		if node.has_meta(&"family"):
			var labels: Array[Node] = node.find_children("*", "Label", false, false)
			lines.append("%s: %s" % [(labels[1] as Label).text, (labels[2] as Label).text])
		elif node is Label and not (node as Label).text.is_empty():
			lines.append((node as Label).text)
	return lines


func get_hint() -> String:
	return _hint.text


func get_scroll() -> ScrollContainer:
	return _scroll


## Moves the cursor to the family `step` away (clamped) and scrolls its heading to the top of the view.
func jump(step: int) -> void:
	_current = clampi(_current + step, 0, _headings.size() - 1)
	_scroll.scroll_vertical = int((_headings[_current]["row"] as Control).position.y)
	_mark()


func _menu_id() -> StringName:
	return MENU_ID


func _on_action(action: StringName) -> void:
	match action:
		MenuInput.UP, MenuInput.DOWN:
			_scroll.scroll_vertical += (-1 if action == MenuInput.UP else 1) * MenuStyle.ROW_PITCH
			_follow_scroll()
		LEFT, RIGHT:
			jump(-1 if action == LEFT else 1)
		MenuInput.BACK:
			close()


func _ui_cursor() -> Variant:
	return _current


func _on_closing() -> void:
	_connect_factions(false)


func _refresh_hint() -> void:
	if _hint == null:
		return
	var keys := PackedStringArray()
	for side: StringName in [LEFT, RIGHT]:
		var binding: String = InputGlyphs.binding_text(side, _keys.device)
		if not binding.is_empty() and not binding in keys:  # a stick is one glyph for both sides: "(LS)"
			keys.append(binding)
	keys.append(tr("Family"))
	_hint.text = "%s  %s" % [" ".join(keys), InputGlyphs.prompt_text(MenuInput.CANCEL, _keys.device, tr("Back"))]


## After a scroll: the cursor stays while its heading is still in view, else goes to the last family whose
## heading is at or above the top of the view.
func _follow_scroll() -> void:
	var top: int = _scroll.scroll_vertical
	var y: int = int((_headings[_current]["row"] as Control).position.y)
	if y >= top and y + MenuStyle.LABEL_HEIGHT <= top + int(_scroll.size.y):
		return
	_current = 0
	for i: int in _headings.size():
		if int((_headings[i]["row"] as Control).position.y) <= top:
			_current = i
	_mark()


func _mark() -> void:
	for i: int in _headings.size():
		MenuStyle.mark(_headings[i]["cursor"] as Label, _headings[i]["name"] as Label, i == _current)


## The heading row: cursor, name on the left, the tier on the right. One row high; nothing in it resizes.
func _heading(family: StringName, source: Node) -> void:
	var width: float = _row_width()
	var row := Control.new()
	row.name = String(family)
	row.set_meta(&"family", family)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.custom_minimum_size = Vector2(width, MenuStyle.LABEL_HEIGHT)
	_list.add_child(row)
	var cursor := MenuStyle.label(row, "Cursor", Rect2(0, 0, MenuStyle.CURSOR_WIDTH, MenuStyle.LABEL_HEIGHT),
			PixelUi.BONE_2)
	var family_name: String = String(source.call(&"family_name", family)) if source != null else String(family)
	var name_label := MenuStyle.label(row, "Name", Rect2(MenuStyle.CURSOR_WIDTH, 0,
			width - MenuStyle.CURSOR_WIDTH - TIER_WIDTH, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_1)
	name_label.text = family_name
	var tier := MenuStyle.label(row, "Tier", Rect2(width - TIER_WIDTH, 0, TIER_WIDTH, MenuStyle.LABEL_HEIGHT),
			PixelUi.BONE_2, HORIZONTAL_ALIGNMENT_RIGHT)
	tier.text = tr(tier_words(family))
	_headings.append({"row": row, "cursor": cursor, "name": name_label})


func _line(text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(_row_width() - MenuStyle.CURSOR_WIDTH, 0)
	label.size_flags_horizontal = Control.SIZE_SHRINK_END
	PixelUi.style_label(label, color)
	label.add_theme_constant_override(&"line_spacing", JournalView.LINE_SPACING)
	_list.add_child(label)


func _gap() -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, GAP)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_child(gap)


func _row_width() -> float:
	return _scroll.size.x - JournalView.SCROLL_WIDTH - 2


func _factions() -> Node:
	return factions if factions != null else get_node_or_null(^"/root/Factions")


func _connect_factions(on: bool) -> void:
	var source: Node = _factions()
	if source == null or not source.has_signal(&"changed"):
		return
	if on and not source.is_connected(&"changed", refresh):
		source.connect(&"changed", refresh)
	elif not on and source.is_connected(&"changed", refresh):
		source.disconnect(&"changed", refresh)

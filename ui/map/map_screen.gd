class_name MapScreen
extends HqScreen
## The HQ chart table's map screen (M14 plan E8, owner R20): opened by `EventBus.map_requested` (MapTable, verb
## "Study"), menu id `map`, only while Adrian is at the HQ. A fixed 592×296 box: the title, the GravenholmMap
## (CONTEXT_HQ) and the key hint. Directions move the map's selection; `interact` opens the family reports, the
## M11 politics screen (`EventBus.politics_requested`), on top of the map, which stays in place, dimmed, and takes
## no input until the reports close; `cancel` or `pause` closes the map. Nothing here changes game state.
## It sits before PoliticsScreen under UI, so the reports draw over it and get each press first.
## M14 §4G (F3): while the map's legend has the focus (GravenholmMap's filters), `interact` hides or shows the focused
## category instead, and the hint says "Hide" or "Show"; the reports wait until the focus is back on the map.

const MENU_ID := &"map"
const NightCycleScript := preload("res://systems/operations/night_cycle.gd")
const TITLE := "Gravenholm"
const REPORTS_WORD := "Family reports"

var _reports_open: bool = false

@onready var _box: Control = $Box
@onready var _title: Label = $Box/Title
@onready var _map: GravenholmMap = $Box/Map
@onready var _hint: Label = $Box/Hint


func _ready() -> void:
	super()
	PixelUi.style_role(_title, PixelUi.Role.PRIMARY, PixelUi.FONT_HEADING)
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY)
	EventBus.map_requested.connect(open)
	EventBus.menu_opened.connect(_on_menu_opened)
	EventBus.menu_closed.connect(_on_menu_closed)
	_map.selection_changed.connect(func(_id: StringName) -> void: _refresh_hint())


func _unhandled_input(event: InputEvent) -> void:
	if not _reports_open:
		super(event)


## Whether it may open now: only at the HQ (NightCycle's location is NightCycle.HQ_LOCATION).
func can_open() -> bool:
	var cycle: Node = _cycle()
	return cycle != null and cycle.has_method(&"get_location") \
			and StringName(cycle.call(&"get_location")) == NightCycleScript.HQ_LOCATION


## Opens on the map's default selection. Ignored while open, or away from the HQ.
func open() -> void:
	if _open or not can_open():
		return
	_title.text = tr(TITLE)
	_map.open_for(GravenholmMap.CONTEXT_HQ)
	_show_screen()


func get_map() -> GravenholmMap:
	return _map


func get_hint() -> String:
	return _hint.text


func is_showing_reports() -> bool:
	return _reports_open


func _menu_id() -> StringName:
	return MENU_ID


func _on_action(action: StringName) -> void:
	match action:
		MenuInput.ACCEPT:
			if not _map.handle_action(action):
				EventBus.politics_requested.emit()
			_refresh_hint()
		MenuInput.BACK:
			close()
		_:
			_map.handle_action(action)


func _ui_cursor() -> Variant:
	return _map.get_cursor()


func _refresh_hint() -> void:
	if _hint == null:
		return
	var accept: String = _map.accept_word() if not _map.get_legend_focus().is_empty() else tr(REPORTS_WORD)
	_hint.text = "%s  %s%s" % [GravenholmMap.move_hint(_keys.device),
			InputGlyphs.prompt_text(MenuInput.ACCEPT, _keys.device, accept) + "  " if not accept.is_empty() else "",
			InputGlyphs.prompt_text(MenuInput.CANCEL, _keys.device, tr("Back"))]


func _on_menu_opened(menu_id: StringName) -> void:
	if _open and menu_id == PoliticsScreen.MENU_ID:
		_reports_open = true
		MenuStyle.dim(_box, true)


func _on_menu_closed(menu_id: StringName) -> void:
	if menu_id == PoliticsScreen.MENU_ID and _reports_open:
		_reports_open = false
		MenuStyle.dim(_box, false)
		_keys.reset()
		_opened_frame = Engine.get_process_frames()  # the press that closed the reports is not the map's


func _on_closing() -> void:
	_reports_open = false
	MenuStyle.dim(_box, false)

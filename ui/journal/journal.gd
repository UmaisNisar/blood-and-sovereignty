class_name Journal
extends Control
## The journal (M7 plan D8; M14 plan E2, R1, R3, R12, R13, R20). `journal` (J, Tab, gamepad Back) opens it when
## nothing else has the player's attention: no menu, conversation, inspect notice or location transition (tracked
## through the EventBus, as the pause menu does). It pauses the tree while open, with menu id `journal`;
## `journal`, `cancel` or `pause` closes it (`cancel`/`pause` in a reading pane go back to its list first). Same-
## frame guards as the M6 menus: it never opens in a frame in which something that blocks it closed, and ignores
## the opening frame.
##
## Adrian's own notebook (M14 addendum 3, G5): a leather-bound notebook lying open, 600×320, centred; it never
## resizes. Aged paper, dark ink by role (PaperInk), sparse red-ink marks, five paper index tabs along the top
## (left and right choose; the current one joins its page), a subtle page turn between sections (NotebookFrame)
## and the key line on the cover. Each section has its own spread (JournalLayout), fixed while it shows; long text
## scrolls inside its page (F10):
## - **Objectives, a case sheet** (M14 §4G: missions, then the leads apart, JournalLeadView): the chosen quest written out (title, status and progress marks, the **next
##   step**, main and optional objectives, its purpose and tonight's operation; JournalView) on the left page, the
##   ledger of every case by status on the right. With no quest: tonight's operation, or what to do now.
## - **Notes:** the index of the documents Adrian has read, new ones ringed in red ink, on the left page; the chosen
##   one itself pinned over the right page on the document page (DocumentPage), the same presentation as reading it
##   in the world. Choosing a note shows it: there is no "Read" step. `interact` turns its pages when it has more
##   than one (back to the first after the last); with one page it does nothing and the key line doesn't offer
##   it. A note counts as read after `read_after_seconds` on show, or once a page is turned: its registered
##   `flag_read_<item_id>` is set then.
## - **Pocket:** the register of the evidence and keys he holds, with their icons, and the chosen one's label.
## - **Abilities:** hosts the ability page (JournalPageHost, `ui/hud/ability_page.tscn`), an entry per ability; up
##   and down choose one (the page's `handle_action`), with no focus step.
## - **Map:** hosts the map of Gravenholm, opened with `open_for(&"journal")`; `interact` hands it the arrows and
##   `interact` (its `handle_action(action) -> bool`) until `cancel` hands them back.
## Hosted pages show a placeholder until their scene exists. Up and down choose a row. On Objectives and Pocket,
## `interact` moves into the reading pane only when it is longer than its page (up and down then scroll it; the key
## line says "Scroll"), and back out. Words only (GDD §1A, §12.4.8). Refreshes on `Quests.changed`,
## `GameState.changed` and the night's plan while open; sounds (M12) through UiSounds.

const MENU_ID := &"journal"
const ACTION := &"journal"
const LEFT := &"move_left"
const RIGHT := &"move_right"
## The `journal` press: closes from anywhere (`cancel`/`pause` step back first).
const CLOSE := &"close"
const BOX_SIZE := Vector2(600, 320)
const OBJECTIVES := &"objectives"
const NOTES := JournalItemsView.NOTES
const POCKET := JournalItemsView.POCKET
const ABILITIES := &"abilities"
const MAP := &"map"
const TABS: Array[StringName] = [OBJECTIVES, NOTES, POCKET, ABILITIES, MAP]
const TAB_WORDS: Dictionary[StringName, String] = {OBJECTIVES: "Objectives", NOTES: "Notes", POCKET: "Pocket",
		ABILITIES: "Abilities", MAP: "Map"}

## Injected by tests. Unset: the `Quests` autoload. Needs `status(id)`, `approach(id)`,
## `is_objective_done(id, objective)`, a `registry` property and a `changed` signal.
var quests: Node = null
## Injected by tests. Unset: `quests.registry`, else loaded from QuestRegistry.PATH.
var quest_registry: QuestRegistry = null
## Injected by tests. Unset: loaded from ItemRegistry.PATH.
var item_registry: ItemRegistry = null
## Injected by tests. Unset: the `NightCycle` autoload (tonight's planned operation).
var night_cycle: Node = null
## Injected by tests. Unset: SceneRouter's (place names).
var location_registry: LocationRegistry = null
## Injected by tests. Unset: loaded from IdRegistry.FLAGS_PATH (which notes can be marked read).
var flag_registry: IdRegistry = null
## How long a note must be on show before moving off it counts as reading it (M14 review: passing through Notes
## on the way to another tab must not clear the "new" mark). Entering its page always counts. Tests may set 0.
var read_after_seconds: float = 1.0
## Returns whether a location transition is running; tests replace it. Unset means SceneRouter's.
var transition_check: Callable = Callable()
var ui_sounds := UiSounds.new(func() -> Variant: return [_tab, _selected, _in_details, _map_focused,
		_ability_card()])

var _keys := MenuInput.new()
var _open: bool = false
var _opened_frame: int = -1
var _unblocked_frame: int = -1
var _paused_tree: bool = false
var _blockers: Dictionary[StringName, bool] = {}
var _tab: StringName = OBJECTIVES
## The current tab's listed ids, in display order, and the chosen one.
var _listed: Array[StringName] = []
var _selected: StringName = &""
var _in_details: bool = false
## Row of each listed id: [cursor, text, resting role] (JournalView.add_choice_row).
var _rows: Dictionary[StringName, Array] = {}
var _tab_labels: Dictionary[StringName, Label] = {}
var _map_focused: bool = false
## The reading pane was longer than its page at the last check (the key line follows it).
var _overflowing: bool = false
var _reading: JournalNoteReading = null

@onready var _box: Control = $Box
@onready var _frame: NotebookFrame = $Box/Frame
@onready var _document: DocumentPage = $Box/Document
@onready var _title: Label = $Box/Title
@onready var _hint: Label = $Box/Hint
@onready var _underline: ColorRect = $Box/TabUnderline
@onready var _quest_scroll: ScrollContainer = $Box/QuestScroll
@onready var _quest_list: VBoxContainer = $Box/QuestScroll/List
@onready var _detail_scroll: ScrollContainer = $Box/DetailScroll
@onready var _detail_list: VBoxContainer = $Box/DetailScroll/List
@onready var _map_host: JournalPageHost = $Box/MapHost
@onready var _abilities_host: JournalPageHost = $Box/AbilitiesHost


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = PaperInk.scroll_theme()
	_reading = JournalNoteReading.new(_document)
	_detail_scroll.get_v_scroll_bar().changed.connect(_on_detail_range_changed)
	PixelUi.style_role(_title, PixelUi.Role.SECONDARY, PixelUi.FONT_HEADING)
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL)
	for label: Label in [_title, _hint]:
		label.clip_text = false
		label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_tab_labels = JournalLayout.make_tabs(_box, TABS)
	EventBus.menu_opened.connect(_on_menu_opened)
	EventBus.menu_closed.connect(_on_menu_closed)
	EventBus.dialogue_started.connect(_block.bind(&"dialogue").unbind(1))
	EventBus.dialogue_ended.connect(_unblock.bind(&"dialogue").unbind(1))
	EventBus.inspect_requested.connect(_block.bind(&"inspect").unbind(1))
	EventBus.inspect_closed.connect(_unblock.bind(&"inspect"))
	visible = false


func _exit_tree() -> void:
	if _open:
		close()


func _input(event: InputEvent) -> void:
	if _keys.track_device(event) and _open:
		_refresh_hint()
		if _tab == ABILITIES:  # The page names the keys or buttons of the device in use.
			_abilities_host.show_page(MENU_ID, _keys.device)
		if _tab == NOTES and _document.visible:  # Tokens in a document follow the device; it keeps the page.
			_document.set_device(_keys.device)
		elif _tab == NOTES or _tab == POCKET:
			var place: int = _detail_scroll.scroll_vertical
			_build_details()
			_detail_scroll.set_deferred(&"scroll_vertical", place)


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		if InputMap.has_action(ACTION) and event.is_action_pressed(ACTION) and not event.is_echo() and can_open():
			get_viewport().set_input_as_handled()
			open()
		return
	var action: StringName = _action_of(event)
	if action.is_empty():
		return
	get_viewport().set_input_as_handled()
	if _keys.is_repeat(event, action) or Engine.get_process_frames() == _opened_frame:
		return
	ui_sounds.run(MenuInput.BACK if action == CLOSE else action, _on_action.bind(action).unbind(1))


func _on_action(action: StringName) -> void:
	if _map_focused and action != CLOSE:
		if action == MenuInput.BACK or not _map_host.handle(action):
			_set_map_focus(action != MenuInput.BACK)
		else:
			_refresh_hint()  # M14 §4G (QA): the legend's "Hide"/"Show" follows its focus
		return
	match action:
		MenuInput.UP, MenuInput.DOWN:
			if _tab == ABILITIES:
				_abilities_host.handle(action)
			else:
				_step(-1 if action == MenuInput.UP else 1)
		MenuInput.ACCEPT:
			if _tab == MAP:
				_set_map_focus(true)
			elif _tab == NOTES and _reading.turn():
				_leave_note()
				_refresh_hint()
			elif _page_host() == null and (_in_details or _detail_overflows()):
				_set_details(not _in_details)
		LEFT, RIGHT:
			set_tab(TABS[clampi(TABS.find(_tab) + (-1 if action == LEFT else 1), 0, TABS.size() - 1)])
		MenuInput.BACK:
			if _in_details:
				_set_details(false)
			else:
				close()
		CLOSE:
			close()


## Whether `journal` would open it now.
func can_open() -> bool:
	if _open or not _blockers.is_empty() or Engine.get_process_frames() == _unblocked_frame:
		return false
	return not (bool(transition_check.call()) if transition_check.is_valid() else SceneRouter.is_transitioning())


## Opens on the Objectives tab's first quest and pauses the tree. Use `can_open` first; this doesn't check.
func open() -> void:
	if _open:
		return
	_open = true
	_opened_frame = Engine.get_process_frames()
	_keys.reset()
	_tab = OBJECTIVES
	_selected = &""
	_in_details = false
	_map_focused = false
	JournalSources.connect_sources(self, true)
	refresh()
	visible = true
	ui_sounds.opened()
	_paused_tree = not get_tree().paused
	get_tree().paused = true
	EventBus.menu_opened.emit(MENU_ID)


func close() -> void:
	if not _open:
		return
	_open = false
	_leave_note()
	_reading.clear()
	visible = false
	_map_focused = false
	JournalSources.connect_sources(self, false)
	_unblocked_frame = Engine.get_process_frames()
	if _paused_tree:
		get_tree().paused = false
	_paused_tree = false
	EventBus.menu_closed.emit(MENU_ID)


func is_open() -> bool:
	return _open


func get_tab() -> StringName:
	return _tab


## Shows `tab` (one of TABS) on its first row, out of any reading pane.
func set_tab(tab: StringName) -> void:
	if not tab in TABS or tab == _tab:
		return
	_leave_note()
	_reading.clear()
	_tab = tab
	_selected = &""
	_in_details = false
	_map_focused = false
	refresh()
	_frame.turn(TABS.find(_tab), TABS.size(), [_quest_scroll, _detail_scroll, _document, _map_host, _abilities_host])


## The current tab's listed ids in display order.
func get_listed() -> Array[StringName]:
	return _listed.duplicate()


func get_selected() -> StringName:
	return _selected


func is_in_details() -> bool:
	return _in_details


func is_map_focused() -> bool:
	return _map_focused


## The Map tab's host: agent M's map once it exists, else a placeholder line.
func get_map_host() -> JournalPageHost:
	return _map_host


## The Abilities tab's host: the ability page once it exists, else a placeholder line.
func get_abilities_host() -> JournalPageHost:
	return _abilities_host


## Whether a hosted page (the map) has the arrows.
func is_page_focused() -> bool:
	return _map_focused


func get_hint() -> String:
	return _hint.text


## Every line of text in the list pane, then the reading pane, top to bottom (tests).
func get_quest_texts() -> PackedStringArray:
	return JournalView.texts(_quest_list)


## On Notes, the document page's title, found line and page on show.
func get_detail_texts() -> PackedStringArray:
	if _tab == NOTES and _document.visible:
		return _document.get_texts()
	return JournalView.texts(_detail_list)


## The document page Notes show their note on.
func get_document_page() -> DocumentPage:
	return _document

func get_frame() -> NotebookFrame:
	return _frame


func get_map_texts() -> PackedStringArray:
	return JournalView.texts(_map_host)


func get_abilities_texts() -> PackedStringArray:
	return JournalView.texts(_abilities_host)


## Re-reads the current tab's source and redraws it, keeping the chosen row when it is still listed.
func refresh() -> void:
	_title.text = tr("Journal")
	JournalLayout.mark_tabs(_tab_labels, TAB_WORDS, TABS, _tab, _underline)
	JournalLayout.place(_tab, _quest_scroll, _detail_scroll)
	_frame.set_tab(TABS.find(_tab), TABS.size())
	var host: JournalPageHost = _page_host()
	var hosted: bool = host != null
	_quest_scroll.visible = not hosted
	_detail_scroll.visible = not hosted
	_document.visible = false
	_map_host.visible = _tab == MAP
	_abilities_host.visible = _tab == ABILITIES
	if hosted:
		_listed = []
		_rows = {}
		host.show_page(MENU_ID, _keys.device)
	else:
		_listed = _list_ids()
		if not _selected in _listed:
			_selected = _listed[0] if not _listed.is_empty() else &""
		if _tab == OBJECTIVES:
			_rows = JournalView.build_quest_list(_quest_list, _quest_registry(), _quests(), _listed,
					GuardWariness.words(GuardWariness.LOWTOWN))  # M14 §4G: leads apart, then the quay's mood
		else:
			_rows = JournalItemsView.build_list(_quest_list, _item_registry(), _listed, _tab, _flags())
		_mark_rows()
		_build_details()
	_refresh_hint()


func _list_ids() -> Array[StringName]:
	if _tab == OBJECTIVES:
		return JournalView.order(_quest_registry(), _quests())
	return JournalItemsView.listed(_item_registry(), _tab, GameState.has_item)


func _step(direction: int) -> void:
	if _page_host() != null:
		return
	if _in_details:
		_detail_scroll.scroll_vertical += direction * MenuStyle.ROW_PITCH
		return
	var index: int = _listed.find(_selected)
	if index < 0:
		return
	var next: int = clampi(index + direction, 0, _listed.size() - 1)
	if next == index:
		return
	_leave_note()  # may redraw the tab (GameState.changed); the choice below then moves on
	_selected = _listed[next]
	_mark_rows()
	_build_details()
	_refresh_hint()  # the key line follows the chosen note (a page to turn or not)


func _set_details(details: bool) -> void:
	_in_details = details
	if details:
		_leave_note()
	_mark_rows()
	_refresh_hint()


## Marks the note on show read (Notes only; its flag must be registered). Setting it sends GameState.changed,
## which redraws the open journal.
func _leave_note() -> void:
	if _tab == NOTES and _reading.looked(read_after_seconds):
		JournalItemsView.mark_read(_reading.shown, _flags())


## The `>` marks the chosen row while the list has the input; in the reading pane it goes away and the chosen
## title stays bright.
func _mark_rows() -> void:
	for id: StringName in _rows:
		JournalView.mark_row(_rows[id], id == _selected, not _in_details)
	_scroll_to_selected.call_deferred()


## Brings the chosen row into view. Deferred: the list's layout settles at the end of the frame, and a refresh
## in between may have replaced the row.
func _scroll_to_selected() -> void:
	if not _rows.has(_selected):
		return
	var row := (_rows[_selected][1] as Label).get_parent() as Control  # the row's HBox
	if is_instance_valid(row) and not row.is_queued_for_deletion() and _quest_scroll.is_ancestor_of(row):
		_quest_scroll.ensure_control_visible(row)


func _build_details() -> void:
	if _tab == OBJECTIVES:
		var registry: QuestRegistry = _quest_registry()
		var quest: QuestData = registry.find(_selected) if registry != null and _selected != &"" else null
		var cycle: Node = _cycle()
		var fallback: String = GuidanceSteps.tracker_line(registry, _quests(), cycle,
				GuidanceSteps.operations_of(cycle),
				GuidanceSteps.place_name.bind(location_registry), GameState.world_view()) if quest == null else ""
		JournalView.build_details(_detail_list, quest, _quests(), GuidanceSteps.tonight_lines(cycle, location_registry), fallback)
	else:
		var items: ItemRegistry = _item_registry()
		var item: ItemData = items.find(_selected) if items != null and _selected != &"" else null
		if _tab == NOTES and item != null:
			_detail_scroll.visible = false
			_reading.show(item, _keys.device)
			return
		_reading.clear()
		JournalItemsView.build_details(_detail_list, item, _tab, _keys.device)
	_detail_scroll.scroll_vertical = 0


## The current tab's page host (Map, Abilities), or null on the other tabs.
func _page_host() -> JournalPageHost:
	match _tab:
		MAP:
			return _map_host
		ABILITIES:
			return _abilities_host
	return null


func _set_map_focus(focused: bool) -> void:
	_map_focused = focused and _tab == MAP and _map_host.is_interactive()
	_refresh_hint()


func _refresh_hint() -> void:
	_hint.text = JournalHint.text(_keys, _tab, _map_host if _tab == MAP else null, _map_focused, _in_details,
			_document if _tab == NOTES and _document.visible else null,
			_page_host() == null and _tab != NOTES and _detail_overflows())


## The reading pane's scroll range changed (its layout settled): the key line follows whether it is longer than
## its page.
func _on_detail_range_changed() -> void:
	var over: bool = _detail_overflows()
	if _open and over != _overflowing:
		_overflowing = over
		_refresh_hint()


## Whether the reading pane (Objectives, Pocket) is longer than its page.
func _detail_overflows() -> bool:
	return _detail_scroll.visible and _detail_scroll.get_v_scroll_bar().max_value > _detail_scroll.size.y + 0.5



func _action_of(event: InputEvent) -> StringName:
	if InputMap.has_action(ACTION) and event.is_action_pressed(ACTION, true):
		return CLOSE
	var action: StringName = _keys.pressed_action(event)
	if not action.is_empty():
		return action
	for side: StringName in [LEFT, RIGHT]:
		if InputMap.has_action(side) and event.is_action_pressed(side, true):
			return side
	return &""


## The ability page's chosen card (for the move sound), or -1.
func _ability_card() -> int:
	var page: Control = _abilities_host.get_page() if is_instance_valid(_abilities_host) else null
	return int(page.call(&"get_selected")) if page != null and page.has_method(&"get_selected") else -1


func _on_phase_changed(_phase: StringName) -> void:
	_on_source_changed()


func _on_source_changed() -> void:
	if _open:
		refresh()


func _quests() -> Node:
	return JournalSources.quests(self)


func _cycle() -> Node:
	return JournalSources.cycle(self)


func _quest_registry() -> QuestRegistry:
	return JournalSources.quest_registry(self)


func _item_registry() -> ItemRegistry:
	return JournalSources.item_registry(self)


func _flags() -> IdRegistry:
	return JournalSources.flags(self)


func _on_menu_opened(menu_id: StringName) -> void:
	if menu_id != MENU_ID:
		_block(menu_id)


func _on_menu_closed(menu_id: StringName) -> void:
	if menu_id != MENU_ID:
		_unblock(menu_id)


func _block(reason: StringName) -> void:
	_blockers[reason] = true


func _unblock(reason: StringName) -> void:
	_blockers.erase(reason)
	_unblocked_frame = Engine.get_process_frames()

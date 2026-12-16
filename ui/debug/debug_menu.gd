class_name DebugMenu
extends Panel
## The debug menu (TDD §11, M6 plan D8, M7 plan D9): debug builds only, toggled by the `debug_menu` action
## (F1). A fixed 608×328 panel with six pages, chosen by the buttons in the title row; every list scrolls
## inside it:
## - World: three columns.
##   - Flags: every id in the flag registry with its state; a press toggles it through GameState.
##   - Jump: every registered location and each of its spawn points (read once, by instancing the scene and
##     freeing it); a press closes the menu and calls `SceneRouter.go_to`.
##   - Items: every item in the item registry, given or taken with a press (DebugItems); a typed id only when
##     the registry is missing or empty.
## - Quests: every registered quest's state and its controls (DebugQuestSection), applied through
##   `GameState.apply_effects`.
## - Combat (M8): the combat clock, the player's Health and invulnerability, screen shake and the hitbox
##   overlay (DebugCombatSection).
## - Night (M9): the phase, night and clock (set, force dawn), money, the Blood reserve and notoriety as numbers,
##   the Map room, and the HQ screen timer (DebugNightSection).
## - Roster (M10): each recruit's state, loyalty as a number (debug only), consent, a failed turning and the
##   nights left, with state and loyalty controls (DebugRosterSection).
## - Factions (M11): the family simulation's raw numbers (debug only) and its controls, through the Factions
##   debug API (DebugFactionsSection).
## While open it holds the player's `menu_debug` block through `EventBus.menu_opened`/`menu_closed`. It
## won't open during a transition (and closes when one starts), nor while a conversation, an inspect notice
## or another menu is up: like the pause menu, it tracks those through their EventBus signals. A release
## build frees it in `_ready`. No save-anywhere (TDD §6.2). UI sounds (M12, UiSounds): open, back when the
## player closes it, move when the focus moves inside it, confirm on `ui_accept`.

const MENU_ID := &"debug"
const TOGGLE_ACTION := &"debug_menu"
## Closes the menu too (Esc), and is consumed so the pause menu doesn't also open.
const CANCEL_ACTION := &"cancel"
## Godot's built-in text-editing action, so typing in the id field isn't read as `cancel`.
const TEXT_BACKSPACE_ACTION := &"ui_text_backspace"
const CHECKED := "[x] "
const UNCHECKED := "[-] "
enum Page { WORLD, QUESTS, COMBAT, NIGHT, ROSTER, FACTIONS }
## The World page's nodes, shown or hidden together.
const WORLD_NODES: Array[NodePath] = [^"FlagHeader", ^"FlagScroll", ^"JumpHeader", ^"JumpScroll", ^"ItemHeader",
		^"ItemScroll", ^"ItemId", ^"AddItem", ^"RemoveItem"]

## Injected by tests. Unset: `OS.is_debug_build`. Must return a bool.
var debug_build_check: Callable = Callable()
## Injected by tests before `_ready`. Unset: the SceneRouter autoload. Needs `go_to(location_id, spawn_id)`,
## `is_transitioning()` and the `transition_started` signal.
var router: Node = null
## Injected by tests. Unset: loaded from IdRegistry.FLAGS_PATH, SceneRouter.REGISTRY_PATH and ItemRegistry.PATH.
var flag_registry: IdRegistry = null
var location_registry: LocationRegistry = null
var item_registry: ItemRegistry = null
## Injected by tests before the first open; see DebugQuestSection.
var quest_registry: QuestRegistry = null
var quests: Node = null
var effects_target: Object = null
var ui_sounds := UiSounds.new()

var _open: bool = false
var _page: Page = Page.WORLD
## [location_id, spawn_id] pairs, read on first open.
var _jumps: Array[Array] = []
var _jumps_read: bool = false
var _items: DebugItems = null
## What else has the player's attention now: &"dialogue", &"inspect", or a menu's `&"menu_<id>"`.
var _blockers: Dictionary[StringName, bool] = {}

@onready var _title: Label = $Title
@onready var _hint: Label = $Hint
@onready var _flag_list: VBoxContainer = $FlagScroll/List
@onready var _jump_list: VBoxContainer = $JumpScroll/List
@onready var _quest_section: DebugQuestSection = $QuestSection
@onready var _combat_section: DebugCombatSection = $CombatSection
@onready var _night_section: DebugNightSection = $NightSection
@onready var _roster_section: DebugRosterSection = $RosterSection
@onready var _factions_section: DebugFactionsSection = $FactionsSection
@onready var _status: Label = $Status


func _ready() -> void:
	visible = false
	if not _is_debug_build():
		set_process_input(false)
		queue_free()
		return
	theme = DebugTheme.build()
	PixelUi.style_label(_title, PixelUi.BONE_2)
	for path: NodePath in [^"Hint", ^"FlagHeader", ^"JumpHeader", ^"ItemHeader", ^"Status"]:
		PixelUi.style_label(get_node(path) as Label, PixelUi.BONE_1)
	_items = DebugItems.new(self)
	($WorldPage as Button).pressed.connect(show_page.bind(Page.WORLD))
	($QuestPage as Button).pressed.connect(show_page.bind(Page.QUESTS))
	($CombatPage as Button).pressed.connect(show_page.bind(Page.COMBAT))
	($NightPage as Button).pressed.connect(show_page.bind(Page.NIGHT))
	($RosterPage as Button).pressed.connect(show_page.bind(Page.ROSTER))
	($FactionsPage as Button).pressed.connect(show_page.bind(Page.FACTIONS))
	_quest_section.status_label = _status
	_combat_section.status_label = _status
	_night_section.status_label = _status
	_roster_section.status_label = _status
	_factions_section.status_label = _status
	var keys := PackedStringArray()
	for action: StringName in [TOGGLE_ACTION, CANCEL_ACTION]:
		var binding := InputGlyphs.binding_text(action, InputGlyphs.Device.KEYBOARD)
		if not binding.is_empty():
			keys.append(binding)
	_hint.text = "%s close" % " ".join(keys) if not keys.is_empty() else ""
	_get_router().connect(&"transition_started", _on_transition_started)
	GameState.changed.connect(_on_state_changed)
	EventBus.dialogue_started.connect(_block.bind(&"dialogue").unbind(1))
	EventBus.dialogue_ended.connect(_unblock.bind(&"dialogue").unbind(1))
	EventBus.inspect_requested.connect(_block.bind(&"inspect").unbind(1))
	EventBus.inspect_closed.connect(_unblock.bind(&"inspect"))
	EventBus.menu_opened.connect(_on_menu_opened)
	EventBus.menu_closed.connect(_on_menu_closed)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	_show_page_nodes()


func _exit_tree() -> void:
	if _open:
		close()


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if InputMap.has_action(TOGGLE_ACTION) and event.is_action_pressed(TOGGLE_ACTION):
		if _open:
			ui_sounds.backed()
		toggle()
		get_viewport().set_input_as_handled()
	elif _open and InputMap.has_action(CANCEL_ACTION) and event.is_action_pressed(CANCEL_ACTION):
		# `cancel` includes Backspace: while the id field has focus, that edits the text instead.
		if _items.field_has_focus() and event.is_action(TEXT_BACKSPACE_ACTION):
			return
		ui_sounds.backed()
		close()
		get_viewport().set_input_as_handled()
	elif _open and event.is_action_pressed(&"ui_accept") and not _items.field_has_focus():
		ui_sounds.confirmed()


func toggle() -> void:
	if _open:
		close()
	else:
		open()


## Whether the menu may open now: no transition, conversation, inspect notice or other menu.
func can_open() -> bool:
	return _blockers.is_empty() and not bool(_get_router().call(&"is_transitioning"))


## Opens the menu on the page it was last on. Refused (false) when `can_open()` is false.
func open() -> bool:
	if _open:
		return true
	if not can_open():
		return false
	_open = true
	_status.text = ""
	if item_registry != null:
		_items.registry = item_registry
	_items.setup()
	_show_page_nodes()
	_build_flags()
	_build_jumps()
	_quest_section.quests = quests
	_quest_section.registry = quest_registry
	_quest_section.effects_target = effects_target
	_quest_section.build()
	_refresh_state()
	visible = true
	ui_sounds.opened()
	_focus_page()
	EventBus.menu_opened.emit(MENU_ID)
	return true


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()
	EventBus.menu_closed.emit(MENU_ID)


func is_open() -> bool:
	return _open


func show_page(page: Page) -> void:
	_page = page
	_show_page_nodes()
	if _open:
		_quest_section.refresh()
		_combat_section.refresh()
		_night_section.refresh()
		_roster_section.refresh()
		_factions_section.refresh()
		_focus_page()


func get_page() -> Page:
	return _page


func get_quest_section() -> DebugQuestSection:
	return _quest_section


func get_combat_section() -> DebugCombatSection:
	return _combat_section


func get_night_section() -> DebugNightSection:
	return _night_section


func get_roster_section() -> DebugRosterSection:
	return _roster_section


func get_factions_section() -> DebugFactionsSection:
	return _factions_section


func toggle_flag(flag_id: StringName) -> void:
	if GameState.has_flag(flag_id):
		GameState.clear_flag(flag_id)
		_status.text = "Cleared %s" % flag_id
	else:
		GameState.set_flag(flag_id)
		_status.text = "Set %s" % flag_id


## Closes the menu and travels to `spawn_id` in `location_id`. Refused (false) during a transition.
func jump(location_id: StringName, spawn_id: StringName) -> bool:
	if bool(_get_router().call(&"is_transitioning")):
		_status.text = "A transition is running."
		return false
	close()
	_get_router().call(&"go_to", location_id, spawn_id)
	return true


## [location_id, spawn_id] for every spawn point of every registered location.
func get_jumps() -> Array[Array]:
	_build_jumps()
	return _jumps.duplicate()


func add_item(text: String) -> bool:
	return _items.add(text)


func remove_item(text: String) -> bool:
	return _items.remove(text)


## The held item ids, sorted.
func held_items() -> PackedStringArray:
	return _items.held()


## Whether the item column lists the item registry (true) or takes typed ids (false). Set on the first open.
func items_from_registry() -> bool:
	return _items.uses_registry()


func _build_flags() -> void:
	if _flag_list.get_child_count() > 0:
		return
	var registry := flag_registry
	if registry == null and ResourceLoader.exists(IdRegistry.FLAGS_PATH):
		registry = load(IdRegistry.FLAGS_PATH) as IdRegistry
	if registry == null:
		DebugLists.add_note(_flag_list, "No flag registry.")
		return
	for flag_id: StringName in registry.ids:
		var button := DebugLists.add_button(_flag_list, "", toggle_flag.bind(flag_id))
		button.set_meta(&"flag", flag_id)


func _build_jumps() -> void:
	if _jumps_read:
		return
	_jumps_read = true
	var registry := location_registry
	if registry == null and ResourceLoader.exists(SceneRouter.REGISTRY_PATH):
		registry = load(SceneRouter.REGISTRY_PATH) as LocationRegistry
	if registry == null:
		DebugLists.add_note(_jump_list, "No location registry.")
		return
	for entry: Array in DebugLists.read_jumps(registry):
		if entry[1] == &"":
			DebugLists.add_note(_jump_list, entry[2])
		else:
			_jumps.append([entry[0], entry[1]])
			DebugLists.add_button(_jump_list, entry[2], jump.bind(entry[0], entry[1]))


## Re-reads the flags' states, the items and the quests.
func _refresh_state() -> void:
	_refresh_flags()
	_items.refresh()
	_quest_section.refresh()
	_combat_section.refresh()
	_night_section.refresh()
	_roster_section.refresh()
	_factions_section.refresh()


func _refresh_flags() -> void:
	if not _open:
		return
	for child: Node in _flag_list.get_children():
		if child.has_meta(&"flag"):
			var flag_id: StringName = child.get_meta(&"flag")
			(child as Button).text = (CHECKED if GameState.has_flag(flag_id) else UNCHECKED) + String(flag_id)


func _show_page_nodes() -> void:
	for path: NodePath in WORLD_NODES:
		var node := get_node(path) as Control
		node.visible = _page == Page.WORLD and not (_items.uses_registry() and path in [^"ItemId", ^"AddItem",
				^"RemoveItem"])
	_quest_section.visible = _page == Page.QUESTS
	_combat_section.visible = _page == Page.COMBAT
	_night_section.visible = _page == Page.NIGHT
	_roster_section.visible = _page == Page.ROSTER
	_factions_section.visible = _page == Page.FACTIONS
	($WorldPage as Button).text = ("> " if _page == Page.WORLD else "") + "World"
	($QuestPage as Button).text = ("> " if _page == Page.QUESTS else "") + "Quests"
	($CombatPage as Button).text = ("> " if _page == Page.COMBAT else "") + "Combat"
	($NightPage as Button).text = ("> " if _page == Page.NIGHT else "") + "Night"
	($RosterPage as Button).text = ("> " if _page == Page.ROSTER else "") + "Roster"
	($FactionsPage as Button).text = ("> " if _page == Page.FACTIONS else "") + "Factions"


func _focus_page() -> void:
	var sections: Dictionary[Page, Node] = {Page.WORLD: _flag_list, Page.QUESTS: _quest_section,
			Page.COMBAT: _combat_section, Page.NIGHT: _night_section, Page.ROSTER: _roster_section,
			Page.FACTIONS: _factions_section}
	var list: Node = sections[_page]
	for child: Node in list.find_children("*", "Button", true, false):
		(child as Button).grab_focus()
		return


func _on_menu_opened(menu_id: StringName) -> void:
	if menu_id != MENU_ID:
		_block(Interactor.menu_block(menu_id))


func _on_menu_closed(menu_id: StringName) -> void:
	if menu_id != MENU_ID:
		_unblock(Interactor.menu_block(menu_id))


func _block(reason: StringName) -> void:
	_blockers[reason] = true


func _unblock(reason: StringName) -> void:
	_blockers.erase(reason)


func _on_state_changed() -> void:
	_refresh_flags()
	_items.queue_refresh()
	_quest_section.refresh()


func _on_focus_changed(control: Control) -> void:
	if _open and is_ancestor_of(control):
		ui_sounds.moved()


func _on_transition_started() -> void:
	close()


func _get_router() -> Node:
	return router if router != null else SceneRouter


func _is_debug_build() -> bool:
	return bool(debug_build_check.call()) if debug_build_check.is_valid() else OS.is_debug_build()
